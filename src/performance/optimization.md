# Optimization Case Studies

An optimization case study records a complete chain from a workload to a measured change. The question is not “which version looks faster?” but “what did we change, why did we expect it to matter, how did we preserve the answer, and what did the measurement show?”

This case study uses the `perflab` package from the previous two chapters. Its workload is the 16-number sample `"10,20,30,40,...,160"`, whose sum is `1360`. The baseline splits the string and parses each piece; the alternative streams the bytes and accumulates digits. The package, tests, and benchmark functions live in [`examples/perf-lab`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/perf-lab/main.blood).

## Step 1: Pin the workload and correctness check

The input and expected answer are fixed:

```blood
pub const SAMPLE: str = "10,20,30,40,50,60,70,80,90,100,110,120,130,140,150,160"
```

The tests compare `sum_split` and `sum_streaming` on empty input, single fields, lists, spaces, empty fields, trailing commas, leading zeros, and mixed invalid fields. The domain is comma-separated decimal fields that fit in `u64`; oversized fields are outside the contract. The benchmark and program checksum both observe the returned sum, so a change that alters the answer should fail before it can impress anyone with a timing number.

The baseline is simple:

```blood
pub fn sum_split(text: str) -> u64 {
    let total = 0u64
    for part in text.split(",") {
        let value = std.num.parse_u64(part) ?? 0
        total += value
    }
    total
}
```

## Step 2: Measure the baseline

Before changing code, record deterministic evidence and a timing baseline. From the repository root, enter the example directory and profile where the split allocation happens:

```sh
cd examples/perf-lab
blood profile perflab.baseline_main --alloc
```

Abridged to the allocation summary and sites:

```text
ALLOC: allocs 2  bytes 592B (296.0 B/alloc)  buf-copies 0  runtime-sites=2  static-relocs=15
  392B  1x  elem=24B  std.split_single_byte (std/text/split.blood:92)  <- std.text.split  [via perflab.sum_split]
  200B  1x  elem=24B  std.split_single_byte (std/text/split.blood:71)  <- std.text.split
```

The benchmark on the checked macOS arm64 host with Blood v0.0.25 and the default release build was:

```text
name                         median ns/iter  p95 ns/iter  peak RSS
------------------------------------------------------------------
perflab.bench_sum_split               155.5        156.1   1.6 MiB
perflab.bench_sum_streaming           37.69        37.88   1.4 MiB
bench: 2 benchmarks (-O3)
```

The checked package contains both implementations side by side so the tests and benchmarks can run without editing files. `bench_sum_streaming` is the comparison row from the same recorded run; in a live optimization you would apply the streaming change to the baseline workspace and rerun the same commands. The allocation counts (`2` allocations, `592` bytes, `0` buffer copies per call) are deterministic and reproducible. The timing numbers are a single run on one machine; rerunning may shift them. We'll use the two rows as the baseline and after observations from that controlled comparison, not as a promise for other machines.

## Step 3: Compare one controlled change

The profile points to the cost: `text.split(",")` creates a vector and owned `str` values for the fields (two heap allocations totaling 592 bytes per call in this profile). For a simple decimal list, we don't need those temporary owners. The controlled change is to replace the split loop with a byte streaming loop while keeping the input, output contract, tests, benchmark loop, compiler settings, and machine fixed.

The streaming implementation parses digits and flushes at commas:

```blood
pub fn sum_streaming(text: str) -> u64 {
    let bytes: [u8] = text
    let total = 0u64
    let current = 0u64
    let in_number = false
    let valid = true
    for byte in bytes {
        if byte >= '0' && byte <= '9' {
            current = current * 10u64 + (byte - '0').to_u64()
            in_number = true
        } else if byte == ',' {
            if valid && in_number {
                total += current
            }
            current = 0
            in_number = false
            valid = true
        } else {
            valid = false
        }
    }
    if valid && in_number {
        total += current
    }
    total
}
```

This is not a general-purpose replacement for `parse_u64`: it deliberately stays within the workload's domain. A production parser for untrusted input should return a typed failure for overflow or malformed fields, and tests should pin those cases. The controlled optimization is allowed to avoid allocations, not to change the answer for the supported inputs.

## Step 4: Recheck correctness and compare

The tests in the package verify that the streaming implementation keeps the same answers for the supported inputs; run them before accepting the measurement:

```sh
blood test
blood profile perflab.streaming_main --alloc
```

The allocation profile shows (abridged to its allocation summary):

```text
ALLOC: allocs 0  bytes 0B  buf-copies 0  runtime-sites=0  static-relocs=15
```

The tests still pass with the same expected sum `1360`. Comparing the two recorded rows from the single benchmark run on the checked host:

| Implementation | Heap allocations / call | Allocated bytes / call | Buffer copies / call | Median time / iter |
| --- | ---: | ---: | ---: | ---: |
| `sum_split` | 2 | 592 | 0 | 155.5 ns |
| `sum_streaming` | 0 | 0 | 0 | 37.69 ns |

On this workload and machine, removing the split allocations reduced both the deterministic allocation count and the measured median time (about 4.1× in this recorded run). The deterministic counters are the reproducible part; the time ratio is specific to this host, build, and run. A different input mix with many short fields, or a parser with more validation, could shift the balance.

## What the case study does not establish

Keep the conclusion scoped to the evidence:

- **Not a universal parser ranking.** The comparison covers one 16-field sample and a handful of test inputs. It does not rank all parsers or all input lengths.
- **Not a security or correctness proof.** The optimized parser intentionally excludes overflow and assumes the workload's field rules. Validate and use explicit failure types at a real trust boundary.
- **Not a claim about memory use in the large.** Peak RSS was reported, but the workload is small and the allocator's behavior is part of that number. Use `--alloc`, `--heap-live`, and representative data when memory is the question.
- **Not a compiler guarantee.** Instructions and timing depend on target, optimization flags, and CPU baseline. Re-profile after changes and inspect `--static`/`--asm` when the generated code is the question.
- **Not an end of analysis.** The next measurement might show that a different input or a larger application spends its time elsewhere. That is why the workload and the measurement command stay recorded with the result.

The same tools and benchmark suite can now be reused for the next controlled experiment: change one condition, run the tests and the same measurement, and keep or reject the change based on evidence. `blood guide perf` lists the current profiling, benchmarking, budget, and build options for the pinned toolchain.

The commands and rules here come from `blood guide perf`, the pinned [`std.perf` source](https://github.com/anomalyco/blood/blob/v0.0.25/std/perf.blood), and its [tests](https://github.com/anomalyco/blood/blob/v0.0.25/std/perf_tests.blood). The checked source for this case study is [`examples/perf-lab/main.blood`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/perf-lab/main.blood).

## Exercises

1. Re-run `blood bench --samples 9` three times and record the medians. Compute the range across runs. Which part of the comparison is more stable than the timing: the allocation counts or the speed ratio?
2. Add a larger input by repeating `SAMPLE` several times, update the expected sums, and compare both implementations with tests and `blood profile --alloc`. Does the no-allocation property still hold? What changes in the timing ratio?
3. Make `sum_streaming` accept an explicit failure type for overflowing a field instead of letting checked multiplication trap. Add tests for overflow and invalid input. How must a `bench_*` function handle the new failure result while remaining infallible, and how does the benchmark compare with the original streaming version?
4. Profile `perflab.streaming_main --fn sum_streaming --asm` and inspect the loop. Identify one checked operation you might try to move out of the loop; explain why removing it must not change the overflow behavior for every input in the contract.
