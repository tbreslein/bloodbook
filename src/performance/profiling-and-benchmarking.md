# Profiling and Benchmarking

The previous chapter established the workload, its answer, and deterministic allocation counts for `perflab`. Timing and profiling answer different questions than those counters. `blood bench` compares repeated runs of named benchmark functions and reports time statistics and checksummed results. `blood profile` investigates one executable entry point: sampled time, allocation sites, static checks, callers, or generated machine code.

We'll use the same `perflab` package—`sum_split` versus `sum_streaming` on the 16-number sample—and inspect it with both tools. The numbers below were observed on one checked macOS arm64 host with Blood v0.0.28. They illustrate the commands and the kind of evidence they produce; rerun them on your machine rather than copying them as universal results.

## Write benchmarks as public functions

A benchmark is a public function with a fixed shape:

```blood
pub fn bench_sum_split(mut b: std.perf.Bencher) -> u64 {
    let result = 0u64
    while b.step() {
        result = sum_split(SAMPLE)
    }
    result
}

pub fn bench_sum_streaming(mut b: std.perf.Bencher) -> u64 {
    let result = 0u64
    while b.step() {
        result = sum_streaming(SAMPLE)
    }
    result
}
```

The rules for `bench_*` functions are part of the command contract: the function is public, takes `mut b: std.perf.Bencher`, returns `u64`, and has no `needs`, `fails`, `requires`, or type parameters. `b.step()` runs the iteration loop until the bench harness has enough samples; the returned value is the benchmark's observable result. Each benchmark returns the last computed sum, so its checksum stays `1360` across runs even when the harness auto-calibrates different iteration counts; the unit tests already check the workload result. Any matched benchmark declaring `needs` is refused before running.

From the repository root, enter the example directory and run every benchmark in the package:

```sh
cd examples/perf-lab
blood bench --samples 7
```

On the checked host, one run printed:

```text
name                         median ns/iter  p95 ns/iter  peak RSS
------------------------------------------------------------------
perflab.bench_sum_split               152.3        154.1   1.5 MiB
perflab.bench_sum_streaming           37.68        38.73   1.4 MiB
bench: 2 benchmarks (-O3)
```

The table separates the central estimate from the tail (`p95`) and reports peak RSS. It is not a promise that `sum_streaming` is always about 4.0 times faster; it is one measured comparison of these functions on the sample with this compiler, target, and machine. The allocation counts from the previous chapter explain *why* the split implementation does more work: it allocates 592 bytes in two allocations per call, while `sum_streaming` allocates none. That explanation and the timing observation reinforce each other, but neither replaces the other.

`blood bench` can emit JSON and save a named baseline:

```sh
blood bench --samples 3 --json
blood bench --samples 3 --save perf-base
blood bench --samples 3 --compare perf-base
```

On the checked host, `--save perf-base` reported a `saved baseline:` path ending in `<project>/.blood/bench/perf-base.jsonl`; saved benchmarks live under `.blood/bench/`. `--compare REF` checks the benchmark checksums and reports changes. The pinned performance guide documents that a comparison exits with status 2 when measured instructions, allocations, or copies rise, so a faster-looking result that silently changed the returned value does not pass as an improvement. Use the same machine, compiler flags, workload, and benchmark shape for both sides; differing sample counts or unrelated machine load can make a comparison inconclusive rather than a regression.

## Investigate one executable entry point

`blood bench` measures selected functions. `blood profile` runs one entry point and reports where its work goes. The `perflab` package provides two tiny entries for this purpose:

```blood
pub fn baseline_main() -> u8 {
    if sum_split(SAMPLE).black_box() == 0 { 1u8 } else { 0u8 }
}

pub fn streaming_main() -> u8 {
    if sum_streaming(SAMPLE).black_box() == 0 { 1u8 } else { 0u8 }
}
```

The entries return `u8` because a program entry must return unit or a `u8` status. `black_box` keeps the computed sum observable.

### Allocation profile

```sh
blood profile perflab.baseline_main --alloc
```

This output is abridged to the allocation summary and allocation sites:

```text
ALLOC: allocs 2  bytes 592B (296.0 B/alloc)  buf-copies 0  runtime-sites=2  static-relocs=15
  392B  1x  elem=24B  std.split_single_byte (std/text/split.blood:92)  <- std.text.split  [via perflab.sum_split]
  200B  1x  elem=24B  std.split_single_byte (std/text/split.blood:71)  <- std.text.split
```

The sites name the two allocation points and the call path that reaches them. Compare with the streaming entry:

```sh
blood profile perflab.streaming_main --alloc
```

Abridged to its allocation summary:

```text
ALLOC: allocs 0  bytes 0B  buf-copies 0  runtime-sites=0  static-relocs=15
```

`--heap-live` reports what is still live at exit, complementing `--alloc`; `--lines` samples where time goes, and `--callers SUBSTR` answers who calls a function. On a tiny entry such as `perflab.baseline_main`, `--lines` can report `0 samples captured` and suggest a longer workload or `--sampler`; use `blood bench` for timing a short loop and reserve sampling for workloads long enough to collect samples. `--against CMD` runs the program and a rival command in pairs, which is useful when comparing separate executables. `blood profile` checks stdout across runs and baselines; if the program's output legitimately varies, use `--no-checksum` and decide how you will validate the result another way.

### Inspect static checks and generated code

`--static --fn SUBSTR` reports static findings and machine-code size for a selected function, while `--fn SUBSTR --asm` prints its assembly. `--prove` reports loop proof obligations before code generation (demonstrated in [Safe SIMD](../advanced/simd.md#read-bounds-information-and-generated-code)). These views are diagnostic observations, not a replacement for a workload: a smaller function or fewer instructions is useful only if the measured path and correctness stay intact.

## Saved comparisons and repeatability

A saved baseline is useful only if both runs answer the same question. Keep the following fixed before comparing:

- The source workload and input bytes; changing the input changes the benchmark.
- The target profile, compiler flags (`--release`, optimization, LTO), and CPU baseline.
- The number and shape of benchmark functions; adding a benchmark changes the summary.
- The machine, power/thermal state, and concurrent load; interleave baseline and change where possible.

`blood profile --save TAG` and `--compare TAG` store and compare profiling observations such as time, instructions, allocations, and copies; saved profiles live under `.blood/profile/`. The same warning applies: a comparison reports a difference in the measured environment, not a proof that the change generalizes. Inspect checksums, RSS, and profile sites before interpreting a delta, and prefer a repeatable benchmark or deterministic counter when the claim can be expressed that way. The live command set and details are in `blood guide perf`; the help output is the authority for the pinned version:

```sh
blood bench -h
blood profile -h
blood guide perf
```

The measurement primitives and benchmark harness are implemented in the pinned [`std.perf` source](https://github.com/anomalyco/blood/blob/v0.0.28/std/perf.blood) and exercised by its [tests](https://github.com/anomalyco/blood/blob/v0.0.28/std/perf_tests.blood).

## Exercises

1. Run `blood bench --samples 3` and then `--samples 9` on `perflab`. Compare the medians, `p95`, and peak RSS. Which values move most with sample count, and why does `--samples` not change the allocation counts?
2. Save a benchmark baseline with `--save perf-base`. Add a per-iteration allocation to `bench_sum_streaming` (for example by cloning `SAMPLE` inside the loop), run `--compare perf-base`, and inspect the exit status and reported fields. Restore the benchmark afterward.
3. Run `blood profile perflab.baseline_main --lines` and `--alloc`. Which question does each profile answer, and which one would you use to confirm that a parser stopped allocating?
4. Add a third `bench_*` function that calls `sum_streaming` twice per step. Run `blood bench --json` and locate its checksum and per-iteration statistics. Find the exact signature restriction for `bench_*` in `blood bench -h` and `blood guide perf`.
