# Measurement First

Performance work starts with a question about a workload, not with a faster-looking implementation. We need a representative input, a result we can check, a baseline, and a measurement whose meaning we understand. A change that reduces one counter may leave another unchanged, and a change that looks faster in one sample may be noise or may not preserve the answer.

The shared `perflab` package for the next three chapters sums a comma-separated list of decimal integers. It has a straightforward baseline using `str.split` and a streaming implementation that reads bytes directly. We'll use it first to establish correctness and deterministic counters for allocations and copies, then to benchmark and profile the same workload.

## Define the workload and its answer

The example package is pinned to Blood v0.0.25:

```blood
{{#include ../../examples/perf-lab/package.blood}}
```

The input is a plain string of comma-separated nonnegative integers:

```blood
pub const SAMPLE: str = "10,20,30,40,50,60,70,80,90,100,110,120,130,140,150,160"
```

Its answer is `1360`. The workload is deliberately small enough to inspect and repeat, and the test suite adds empty input, a single field, regular and irregular comma lists, spaces, empty and trailing fields, leading zeros, mixed invalid fields, and the 16-field sample. The parsers agree on this comma-separated input domain when each numeric field fits in `u64`; oversized fields are outside the workload contract. For a real parser, overflow should become an explicit failure result rather than a fallback to zero.

The baseline implementation splits the string and parses each piece:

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

The `sum_split` result is easy to explain, but it allocates a vector and owned pieces of text for each call. The streaming implementation reads the same string as bytes and accumulates digits without splitting:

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

A malformed field containing a non-digit character contributes `0` in both versions, and an empty field contributes nothing; the tests make those shared cases explicit. The optimization does not get to change the answer for the inputs it claims to support. It also does not get to quietly change overflow behavior; that is why the contract excludes oversized fields here.

## Check correctness before timing

The example's first test feeds both functions the same samples and compares their results:

```blood
test "streaming and split sums agree across punctuation" {
    let samples: Vec<str> = [
        "",
        "1",
        "1,2,3",
        "10,20,30,40",
        " 7 , 8 ,9 ",
        "1,,3",
        "7,8,",
        "007,08,9",
        "1,2x,3",
        "100,200,300,400,500",
    ]
    for sample in samples {
        assert sum_split(sample) == sum_streaming(sample)
    }
}
```

The samples cover the empty string, a single field, a regular list, spaces, empty fields, trailing commas, leading zeros, and a mixed valid/invalid field. A performance change that breaks any of these is a regression, even if it is faster.

## Prefer deterministic counters where they answer the question

Wall-clock timing answers “how long did this run take?” Allocation and buffer-copy counters answer narrower, repeatable questions: “does this call allocate?” and “does it copy a buffer?” Those counts do not depend on other processes on the machine, so they make excellent correctness and regression checks.

The second test measures the allocation counter around each call. `black_box` keeps the value observable so the compiler cannot remove the workload:

```blood
test "streaming parser performs no heap allocations" {
    let before = std.perf.heap_allocs()
    let sum = sum_streaming(SAMPLE).black_box()
    let after = std.perf.heap_allocs()
    assert sum == 1360
    assert after == before

    let split_before = std.perf.heap_allocs()
    let split_sum = sum_split(SAMPLE).black_box()
    let split_after = std.perf.heap_allocs()
    assert split_sum == sum
    assert split_after > split_before
}
```

`std.perf.heap_allocs()` counts allocations this thread has made so far. `heap_bytes()` reports cumulative allocated bytes, and `buffer_copies()` counts buffer-copy operations. These counters are per-thread and cumulative; take a reading before the call and another after it to measure a span. `std.perf.now_ns()` is a monotonic clock for elapsed time, not wall-clock time and not a comparison against another machine. `std.perf.Span` packages those readings into one linear handle so a scope can be measured consistently and cannot be left half-open.

A third test uses `std.perf.Span.begin()` and `Span.end(move span)` to collect `elapsed_ns`, `allocs`, `heap_bytes`, and `buffer_copies` in one `SpanDelta`:

```blood
test "Span captures elapsed time, allocations, bytes, and copies" {
    let span = std.perf.Span.begin()
    let text: str = ""
    text.push("0123456789abcdefghijklmnopqrstuvwxyz")
    let cow: Vec<u64> = COPY_SEED
    cow[0] = 99u64
    let delta = std.perf.Span.end(move span)
    assert text.len() == 36
    assert cow.len() == 8 && cow[0] == 99u64
    assert delta.allocs >= 1u64
    assert delta.heap_bytes >= 64u64
    assert delta.buffer_copies >= 1u64
    assert delta.elapsed_ns <= std.perf.now_ns()
}
```

The allocated `str` exercises allocation and heap bytes; mutating a copy of the static `Vec<u64>` seed forces a buffer copy into writable storage, so `buffer_copies` becomes nonzero. The mutation is a controlled way to observe a copy counter, not an optimization recommendation. The test reads the elapsed time without relying on a wall-clock threshold.

The program also records the difference around each parser call and prints it:

```text
split 1360 allocs 2; stream 1360 allocs 0
```

From the repository root, enter the example directory and run the ordinary checks and program:

```sh
cd examples/perf-lab
blood check
blood lint
blood test
blood run
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0
split 1360 allocs 2; stream 1360 allocs 0
```

Use the right counter for the question. A function can allocate many small blocks while copying no bytes, or copy one large buffer with a single allocation. If the question is “does this parser allocate?”, an allocation count of zero answers it. If the question is “is it faster?”, you still need a workload and a timing or instruction comparison, because avoiding allocation does not guarantee that the remaining code is cheaper.

## Record a repeatable experiment

A useful performance record names the same pieces every time:

1. **Workload:** the exact input and repetition count (here, `SAMPLE` and the benchmark function's iterations).
2. **Correctness check:** the tests and checksum that stayed unchanged.
3. **Baseline and change:** one controlled difference at a time.
4. **Environment:** Blood version, target, CPU baseline, optimization settings, and thread count if relevant.
5. **Metric and result:** the measured quantity, including variance or repeated samples rather than one number.
6. **Interpretation and limits:** what the result does not establish.

For counters, a deterministic before/after assertion is stronger than a wall-clock threshold. For timing, run the baseline and the change on the same machine and interleave them, because background load and frequency changes affect one run at a time. The next chapter covers the `blood bench` and `blood profile` commands that automate those comparisons.

## Budgets are checks, not speedups

`@budget(max_steps: ..., max_heap_allocs: ..., max_buffer_copies: ...)` turns a measurement into an enforced boundary. On a `const` definition a violation is a compile-time error; on a runtime `fn` it traps with the corresponding budget name. Put an allocation-zero budget on a private test wrapper around the operation you're checking, not on a hot function where it would also prevent useful inlining:

```blood
@budget(max_heap_allocs: 0)
priv fn checked_streaming(text: str) -> u64 {
    sum_streaming(text)
}
```

The budget is a regression check, not an optimization. Removing a documented allocation without changing semantics is worthwhile; adding a budget to a function does not make it faster.

## Complete example source

The complete `main.blood` includes both parsers, the correctness, allocation, and `Span` tests, the printing `main`, the two profiling entries, and the benchmark functions used in the next chapters:

```blood
{{#include ../../examples/perf-lab/main.blood}}
```

## Sources and exercises

The measurement tools and rules come from `blood guide perf` and the pinned [`std.perf` source](https://github.com/anomalyco/blood/blob/v0.0.25/std/perf.blood) and [tests](https://github.com/anomalyco/blood/blob/v0.0.25/std/perf_tests.blood). For the live command set on another toolchain:

```sh
blood guide perf
blood map --sig std/perf.blood
```

1. Wrap each call to `sum_streaming` and `sum_split` in a warm-up loop and then time repeated calls with `std.perf.now_ns()`. Compute the average per call. Why does the allocation counter give a more stable regression check for this particular claim?
2. Add a valid input whose field is close to but within `std.u64.MAX` (for example `18446744073709551615`) and predict both results. Then try a field that overflows `u64` and explain why the workload contract excludes overflow instead of silently expanding the optimization.
3. Add the `@budget(max_heap_allocs: 0)` wrapper around `sum_streaming` and one around `sum_split`. Which one traps, and what does the trap tell you about the budget's placement?
