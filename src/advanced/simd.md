# Safe SIMD and Low-Level Programming

Blood's `simd<T, N>` vectors hold `N` lanes of type `T`, and their arithmetic and comparison operators work lane by lane. The important part for this chapter is what they do not require: there is no `unsafe` keyword around a vector load, lane extraction, or mask operation. Loads and stores check their bounds, lane extraction checks its index, and arithmetic keeps the same checked behavior as scalars. The type and the operations make the vector shape explicit while Blood keeps ordinary safety rules in force.

We'll count lowercase ASCII bytes with a 16-lane `u8` vector and compare it against a scalar loop. We'll handle a partial final chunk with `load_tail`, turn a comparison into a mask, count matching lanes with `popcount`, and compare checked, wrapping, and saturating arithmetic. Then we'll deliberately cross three safety boundaries—an out-of-bounds load, a checked lane overflow, and an out-of-range lane index—to see the traps, and inspect loop obligations and generated code with `blood profile`.

## A package and a scalar reference

The example package is pinned like the rest of the book:

```blood
{{#include ../../examples/simd-lab/package.blood}}
```

From the repository root, enter the example directory for the commands in this chapter:

```sh
cd examples/simd-lab
```

The scalar function gives us the reference result:

```blood
pub fn count_lower_scalar(data: [u8]) -> u64 {
    let count = 0u64
    for byte in data {
        if byte >= 'a' && byte <= 'z' {
            count += 1
        }
    }
    count
}
```

This loop defines the answer for every possible byte slice, including empty input and every tail length. Owned strings and slices pass to `[u8]` by borrowing, so a caller can run both implementations over the same data without cloning it.

## Express the loop with a 16-lane vector

`std.simd.u8x16` is the companion namespace for `simd<u8, 16>`. It provides construction, loads and stores, comparisons, masks, reductions, and arithmetic helpers for that exact shape. The vector implementation keeps the same scalar loop idea, processing 16 bytes at a time:

```blood
pub fn count_lower(data: [u8]) -> u64 {
    let count = 0u64
    let i = 0u64
    while i < data.len() {
        let chunk = std.simd.u8x16.load_tail(data, i, 0u8)
        let mask = std.simd.u8x16.in_range(chunk, 'a', 'z')
        count += mask.bitmask().popcount().to_u64()
        i += 16
    }
    count
}
```

A few pieces deserve attention:

- `load_tail(data, i, 0u8)` reads up to 16 bytes starting at `i`. When fewer than 16 remain, it pads the missing lanes with `0u8` rather than reading past the slice. Its `requires at <= bytes.len()` precondition guarantees that `i` is a valid starting offset. Because `0u8` is outside `'a'..='z'`, padded lanes never count as lowercase.
- `in_range(chunk, 'a', 'z')` returns `simd<bool, 16>`, one Boolean lane per byte. It uses wrapping subtraction internally, so the range test is a lane-wise comparison rather than a branch per byte.
- `mask.bitmask()` packs the 16 Boolean lanes into the low bits of a `u32`. `popcount()` then counts how many lane bits are set. Adding the raw bitmask would be wrong: a full match has bitmask value `0xffff`, not 16 matches. The tests make that distinction concrete.
- The scalar loop and vector loop must agree for every tail length. A comment claiming they agree isn't enough here; the tests compare the two implementations over empty input, lengths 1, 16, 17, 52, and a mixed-case sample.

## Bounds checks remain in force

The vector load API distinguishes ordinary loads from the tail helper. `std.simd.u8x16.load(data, at)` promises to read 16 bytes at `at`; if `at + 16 > data.len()`, it traps `bounds_check`. `load_slice` does the same for an element-typed slice, and `store`/`store_slice` check the destination before writing. Lane extraction checks its index just as array indexing does.

The example keeps an intentional out-of-bounds entry point:

```blood
pub fn oob_main() {
    let data: Vec<u8> = b"short"
    let at = std.num.parse_u64("0") ?? 1
    let _ = std.simd.u8x16.load(data, at)
}
```

Run it:

```sh
blood run simdlab.oob_main
```

This output is abridged to the trap line:

```text
blood trap: bounds_check in simdlab:simdlab.oob_main at main.blood:28
```

The process exits with status **101**. The five-byte buffer is too short for a 16-byte load at offset zero; `load_tail` would have padded the missing lanes, but `load` correctly refuses. For runtime-derived offsets, establish the range in the surrounding protocol or use `load_tail` only when its `at <= len` precondition is known to hold.

Checked arithmetic applies to vectors too. The example's `overflow_main` adds `1u8` to every lane of a vector filled with `255u8`:

```blood
pub fn overflow_main() {
    let a = std.simd.u8x16.splat(255u8)
    let b = std.simd.u8x16.splat(1u8)
    let _ = a + b
}
```

```sh
blood run simdlab.overflow_main
```

This output is abridged to the trap line:

```text
blood trap: integer_overflow in simdlab:simdlab.overflow_main at main.blood:64
```

It also exits with status **101**. If modular lane arithmetic is the intended operation, write `std.simd.u8x16.wrapping_add(a, b)` or place the operation under `@overflow(wrap)` deliberately. Checked vector addition does not silently wrap just because it runs several lanes at once, and integer lane division still traps on zero.

Saturating arithmetic is a third, explicit choice. The example's fourth test checks `std.simd.u8x16.sat_add` and `sat_sub`: adding `10` to every lane of `250` clamps each lane to `255`, and subtracting `10` from `5` clamps to `0`. Neither operation traps or wraps; the helper name states the intended result. Choose among checked operators (`+` and friends), `wrapping_add`/`wrapping_sub` or `@overflow(wrap)`, and `sat_add`/`sat_sub` according to the domain, and keep a scalar or lane-by-lane test for the boundary values.

Lane extraction is checked too. `std.simd.u8x16.lane(v, i)` returns lane `i` only for `i < 16`; otherwise it traps. The example keeps this deliberately out-of-range entry point:

```blood
pub fn lane_oob_main() {
    let v = std.simd.u8x16.splat(7u8)
    let i = std.num.parse_u64("16") ?? 0
    let _ = std.simd.u8x16.lane(v, i)
}
```

Running `blood run simdlab.lane_oob_main` exits with status **101** and this abridged trap line:

```text
blood trap: bounds_check in simdlab:simdlab.lane_oob_main at main.blood:93: index 16 out of bounds for len 16
```

The diagnostic includes the failed index and lane count. Use `to_array()` when you need every lane as an array; keep runtime lane indices inside the vector width.

## Read bounds information and generated code

`blood profile` helps separate what the compiler proved from what remains a runtime check. The `--prove` option reports loop obligations before machine code is generated; `--fn SUBSTR --asm` shows the machine instructions for a selected function.

From the example directory:

```sh
blood profile simdlab.count_lower --prove
```

On the checked host, this output is abridged to the loop lines and summary; it reported both loop additions proved:

```text
[LOOP] PROVED  int_add  main.blood:19:9
[LOOP] PROVED  int_add  main.blood:20:9
2 proved, 0 checked (100.0% loop-proved)
```

The checker could prove both the `count += ...` addition and the `i += 16` increment in this loop shape, so this version emits no separate overflow branch for either addition. That is proof for these obligations, not a guarantee that checks disappeared everywhere: bounds, overflow, and other checks remain wherever the compiler cannot prove the obligation. "Vectorized" still does not mean "unchecked".

```sh
blood profile simdlab.count_lower --fn count_lower --asm
```

On the checked macOS arm64 host, this showed NEON instructions such as `cmhs.16b`, `cnt.8b`, and `addv.8b` without a separate overflow branch around those two additions; the function still contains loop-bound and tail-handling branches. The exact instructions and branch placement are target- and version-dependent; other targets or loop shapes may use different vector widths, scalar code, or retained checks. The source semantics remain the same. For a portable baseline, keep the vector width supported by your target profile and compare actual generated code with `--asm` rather than assuming one instruction sequence.

For exact signatures and the full set of vector companions, inspect the pinned library rather than memorizing an inventory:

```sh
blood map --sig std/simd.blood
```

The declarations show the shape-specific namespaces: `std.simd.u8x16`, `std.simd.u8x32`, `std.simd.u8x64`, signed integer shapes, float shapes, and their corresponding `boolx16`, `boolx32`, and `boolx64` mask helpers. A source file can use any available shape; the namespace must match the vector type. Operations such as comparison, masking, selection, saturating addition, and reductions keep the lane type explicit.

## Complete example and observed output

The complete `main.blood` includes both implementations, the three deliberate trap entry points, `main`, and four passing tests:

```blood
{{#include ../../examples/simd-lab/main.blood}}
```

The second test builds a vector from an array, asks which lanes are in `65..=90`, and combines the mask with `select` to keep matching lanes and replace the rest with zero. `from_array` and `to_array` convert between `simd<u8, 16>` and `[u8; 16]`; both observations are useful when checking a small vector by hand. The `select` helper works for every vector shape and mask width, while `in_range` is a convenience provided by the byte companions. The third test calls `std.simd.u8x16.wrapping_add` and a helper annotated `@overflow(wrap)`, checking that both wrap every lane of `255 + 1` to zero while `overflow_main` still traps without wrapping. The fourth test checks `sat_add` and `sat_sub` clamping at `255` and `0`.

With `examples/simd-lab` as your working directory, run the ordinary checks and the program:

```sh
blood check
blood lint
blood test
blood run
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
simd 13, scalar 13
```

The sample `Blood SIMD checks aBcDz!` contains 13 lowercase bytes in both paths. The tests keep vector behavior tied to a scalar reference rather than treating an unfamiliar lane result as trusted.

## Safe doesn't mean free

The checks have a cost and a purpose. The language does not expose an `unsafe` block for SIMD; the standard vector operations are safe APIs, and raw pointer access is a separate boundary governed by `std.Unsafe` and FFI declarations. Within the safe SIMD API:

- Prefer `load_tail` when a slice may end mid-vector, and keep its offset precondition true.
- Keep vector and scalar implementations checked against each other, including empty input and non-multiple-of-width tails.
- Choose checked arithmetic, explicit `wrapping_add`/`wrapping_sub` or `@overflow(wrap)`, or `sat_add`/`sat_sub` for the intended domain behavior; do not rely on accidental wrapping.
- Keep runtime lane indices below the vector width; `lane` traps on out-of-range indices instead of reading neighboring storage.
- Measure before optimizing. The [Performance](../performance/measurement.md) chapters take up workloads, profiles, and comparisons; a longer vector or one more instruction is not automatically a win.

The SIMD rules and API here come from the pinned [`std.simd` source](https://github.com/anomalyco/blood/blob/v0.0.28/std/simd.blood), its [differential and boundary tests](https://github.com/anomalyco/blood/blob/v0.0.28/std/simd_tests.blood), and the [LLVM SIMD codegen tests](https://github.com/anomalyco/blood/blob/v0.0.28/compiler/llvm/llvm_simd_tests.blood). The live commands remain the quickest check for a pinned toolchain:

```sh
blood guide perf
blood map --sig std/simd.blood
```

## Exercises

1. Add an uppercase counter using `std.simd.u8x32` and a scalar reference. Test empty input, lengths 31, 32, and 33, and a mixed-case string. Why is `u8x32.in_range(chunk, 65, 90)` a different shape from the 16-lane mask in the example?
2. Change the padding argument in `count_lower` from `0u8` to `'a'`. Predict the test result for the 17-byte sample before running it, then explain why padding lanes must lie outside the range being counted. Restore `0u8`.
3. Replace the `load_tail` loop with a loop that uses `load` only while `i + 16 <= data.len()` and handles the remaining bytes with a scalar loop. Compare the test results and the `blood profile simdlab.count_lower --prove` summary with the original version.
4. Remove `@overflow(wrap)` from `wrap_lane_add` and rerun the test. What happens to the call? Compare calling `wrapping_add` directly with annotating a helper `@overflow(wrap)` for both vector lanes and scalar operations.
5. Change `lane_oob_main` to parse `15`, `16`, and `17`. Which call returns a lane value, which traps at the boundary, and how do the trap messages for `16` and `17` compare?
