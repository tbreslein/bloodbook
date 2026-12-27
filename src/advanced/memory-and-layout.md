# Memory and Data Layout

The ownership chapter established what borrows, moves, and clones mean. Here we'll look at the values those operations manipulate: buffer handles, inline text, heap-owned cells, and padded data layouts. The important distinction is between the **size of a value itself** and the storage that value owns or refers to.

We'll measure representations with `std.mem.size_of` and `std.mem.align_of`, then use ownership experiments to check what those measurements do—and do not—tell us. All numeric results in this chapter come from Blood v0.0.25 on a 64-bit native target. Layout is target-dependent, and Blood is pre-alpha; these are checked facts about the pinned toolchain, not a permanent ABI promise.

## A small layout laboratory

The example package is `layoutlab`, pinned like the rest of the book:

```blood
{{#include ../../examples/memory-and-layout/package.blood}}
```

Blood provides two intrinsics through `std.mem`:

```blood
std.mem.size_of<Vec<u8>>()
std.mem.align_of<Vec<u8>>()
```

`size_of<T>()` is the storage size of one `T` value in bytes. `align_of<T>()` is its required alignment in bytes. Both are `u64` values and can be used in runtime or constant expressions. They describe the target for which the program is compiled; they don't consult a running allocator.

Our first test checks the central buffer representations:

```blood
assert std.mem.size_of<buf<u8>>() == 24
assert std.mem.align_of<buf<u8>>() == 8
assert std.mem.size_of<Vec<u8>>() == 24
assert std.mem.size_of<Vec<str>>() == 24
assert std.mem.size_of<Box<u64>>() == 8
assert std.mem.size_of<Box<Spaced>>() == 8
assert std.mem.size_of<str>() == 24
```

The same test also checks alignment 8 for `buf<u8>`, `Vec<u8>`, `Box<u64>`, and `str`. Changing the element type doesn't change the `Vec` handle's size, and changing the boxed type doesn't change the native `Box` handle's size. Neither measurement includes heap storage owned by the value.

## `buf<T>` and `Vec<T>`: a handle, not the elements

On a 64-bit target, `buf<T>` is a 24-byte logical triple:

| Word | Role |
| --- | --- |
| `ptr` | Pointer to the buffer storage. |
| `len` | Current length. |
| `cap` | Current capacity. |

Three 8-byte words account for the 24 bytes. This is the buffer value's representation; the elements are elsewhere unless the buffer is empty. The pointer, length, and capacity are not three extra allocations, and `size_of<buf<T>>()` says nothing about the allocation's byte size.

The standard library defines `Vec<T>` as a wrapper around one such buffer:

```blood
pub struct std.Vec<T> {
    items: buf<T>,
}
```

That explains the measured 24-byte vector value. A `Vec<str>` still has a 24-byte handle even though each `str` element also occupies 24 bytes. The vector's allocation contains the element values; any heap storage owned by those strings is additional again.

This handle representation doesn't introduce shared ownership. Ordinary vectors and buffers have no hidden reference count and no copy-on-write ownership regime: moving transfers the sole owner, while `.clone()` explicitly creates an independent one. Explicit concurrency handles such as `Shared`, `Channel`/`Sink`, and `Waker` are the atomic-reference-counting exception; they don't add reference counting to ordinary buffers.

## `Box<T>` is a smaller owning handle

`Box<T>` owns one `T` on the heap. Its v0.0.25 standard-library source is also expressed in terms of a one-item `buf<T>`, but its native representation is specialized: on the 64-bit target measured here, `Box<T>` is an **8-byte handle**.

That distinction matters. We can't determine a built-in type's machine layout merely by adding up the fields shown in its Blood source. The representation rules for `Box<T>` produce an 8-byte value, while an ordinary `buf<T>` value is 24 bytes. The box still uniquely owns its contents: moving transfers that owner, and `.clone()` deep-copies the boxed value into a fresh allocation rather than introducing hidden sharing.

## `str`: 24 bytes, with up to 23 bytes inline

An owned `str` also measures 24 bytes with alignment 8 on this target, but not every string is a pointer to a separate heap allocation. Blood stores strings of at most **23 UTF-8 bytes inline** in the string value. The threshold is a byte count, not a Unicode scalar-value count.

Longer text can be heap-owned or static. Borrowed text adds another non-owning case. The 24-byte size covers the string representation and its inline storage; it doesn't mean every string performs a 24-byte heap allocation.

We can expose the inline/heap-owned clone distinction without inspecting addresses or guessing allocator behavior. The example first constructs owned text through `Bytes`, outside a restricted helper:

```blood
priv fn owned_text(input: str) -> str fails { std.Malformed } {
    let bytes = std.bytes.Bytes.new()
    bytes.push_str(input)
    std.bytes.Bytes.into_str(move bytes)?
}

@budget(max_heap_allocs: 0)
priv fn clone_without_heap(input: str) -> str {
    input.clone()
}
```

The budget applies to `clone_without_heap`, not to `owned_text`. Thus construction is allowed to allocate, while the clone under examination must perform no heap allocations. This test passes for a 23-byte owned string and for a static string longer than the inline threshold:

```blood
let short = owned_text("abcdefghijklmnopqrstuvw")?
assert short.len() == 23
let short_duplicate = clone_without_heap(short)
assert short_duplicate == short

let static_duplicate = clone_without_heap("this static text is longer than twenty-three bytes")
assert static_duplicate == "this static text is longer than twenty-three bytes"
```

Cloning inline text needs no new text allocation. Cloning static text doesn't need to turn it into a heap-owned string. In both cases the resulting `str` still has the same value semantics; “no heap allocation” doesn't mean that the 24-byte value itself is never copied.

### The 24-byte clone crosses the boundary

Change only the input to the 24-letter string `abcdefghijklmnopqrstuvwx`, and call the same restricted helper. The complete package keeps that experiment as a separate entry point. From the repository root, run:

```sh
cd examples/memory-and-layout
blood run layoutlab.long_clone_main
```

It exits with status 101. The output here is abridged to the trap:

```text
blood trap: heap_budget_exceeded in <std.rt> (expr 0)
```

For this v0.0.25 experiment, cloning the 24-byte heap-owned string requests heap storage and violates the zero-allocation budget. The 23-byte and static cases above passed under the same restriction. This is a controlled representation experiment, not an assertion about allocation counts for every possible string constructor, append, capacity, or optimization.

The ordinary, unrestricted clone still works and creates independent text:

```blood
let original = owned_text("abcdefghijklmnopqrstuvwx")?
let duplicate = original.clone()
duplicate.push("!")
assert original == "abcdefghijklmnopqrstuvwx"
assert duplicate == "abcdefghijklmnopqrstuvwx!"
```

## Static and borrowed text are not freed in place

The ownership guide gives two more representation rules for v0.0.25:

- Static text has `cap == 0` and is never freed in place.
- Borrowed text is never freed in place either.

These cases explain why a string value need not become a heap owner merely because it is long. A static literal can refer to static storage for the whole program. A read borrow can refer to a caller's text without acquiring responsibility for that storage. Cleanup must respect those cases rather than treating every string pointer as a heap allocation.

The `cap == 0` marker is part of Blood's representation semantics, not a field-reading technique we need in ordinary code. Our tests observe the public consequences: long static text clones without a heap allocation, while the 24-byte heap-owned clone allocates. We haven't read raw string words or inferred the representation from addresses.

A `view str` or byte slice doesn't own or prolong its lender's buffer. Keep the lender alive for every view use, and clone the viewed contents when an independent owner must outlive that loan.

## Recursive enums own headerless cells

A recursive enum needs indirection: a value cannot contain an infinite sequence of progressively larger inline values. Blood permits direct enum recursion by placing recursive payloads in uniquely owned cells. In v0.0.25 these cells are **headerless**: they don't carry a reference-count header, and they aren't shared owners behind the scenes.

Our expression type has a base case and a recursive case:

```blood
pub enum Expr {
    Number { value: i64 },
    Add { left: Expr, right: Expr },
}
```

On the 64-bit target used here, `size_of<Expr>()` is 16 and `align_of<Expr>()` is 8. That 16 bytes is the enum value, not the complete expression tree. The nested cells and their contents are additional storage. This measurement is specific to this enum and target; don't turn it into a general size rule for recursive enums.

Cloning an expression deep-copies its nested cells. The test clones a tree, consumes the original, and then still obtains 6 from the duplicate:

```blood
let duplicate = original.clone()
assert consume_expression(move original) == 6
assert duplicate.evaluate() == 6
```

Unique ownership and the absence of hidden reference counting are what make a deep clone necessary when both owners must remain. The small test checks that the nested values survive the original owner's consumption and cleanup; it doesn't prove an asymptotic property by itself.

The pinned implementation makes recursive-cell `.clone()` **stackless** by using an iterative work list rather than consuming one native call-stack frame per recursive cell. “Stackless” is not “allocation-free”: sufficiently deep clone work lists can spill to heap storage. It also says nothing about our recursive `Expr.evaluate` method, which is ordinary recursive code rather than the built-in clone operation.

## Alignment and padding are part of layout

So far we've measured built-in handles. User-defined data adds another question: where each field sits, and what padding is required before or after it.

The example uses two `@repr(C)` structs containing the same field types in different orders:

```blood
@repr(C)
@derive(Copy)
pub struct Spaced {
    tag: u8,
    count: u64,
    kind: u8,
}

@repr(C)
@derive(Copy)
pub struct Grouped {
    tag: u8,
    kind: u8,
    count: u64,
}
```

Both have alignment 8, but `Spaced` measures 24 bytes while `Grouped` measures 16. In `Spaced`, seven bytes of padding are needed after `tag` before the 8-aligned `count`; `kind` then occupies one byte and seven bytes of tail padding round up the complete value. In `Grouped`, the two bytes `tag` and `kind` come first, followed by six bytes of padding and the aligned `count`. Their sizes include that padding.

The example deliberately uses `@repr(C)`, so these are C-layout consequences rather than guesses about the offsets of an ordinary default-representation Blood struct. Deriving `Copy` affects value behavior, not this size calculation.

Use this information when a representation boundary makes layout significant. It is not a general instruction to reorder every struct for performance. In particular:

- Don't assume default-representation field offsets from the C example.
- Don't treat padding bytes as application data or serialize a raw struct as a portable file format.
- `@repr(C)` doesn't turn `str`, `Vec<T>`, or another owning Blood value into a C type with C ownership rules.
- Size and alignment alone don't define parameter passing, return conventions, or ownership across a foreign boundary.

The FFI chapter will take up explicit C representations and calls. Here, the useful habit is to measure the actual target and keep handle size, element storage, alignment, and ownership as separate questions.

## Complete source and observed output

Here is the complete example, including the passing tests and the intentional `long_clone_main` failure entry:

```blood
{{#include ../../examples/memory-and-layout/main.blood}}
```

Run the ordinary checks and the empty `main` from the repository root:

```sh
cd examples/memory-and-layout
blood check
blood lint
blood test
blood run
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0
```

`blood run` succeeds without output. The measurements live in the tests rather than a second set of printed expectations. The test names separate built-in sizes, C layout, inline/static cloning, independent string cloning, and recursive enum cloning. The book's check script also runs `layoutlab.long_clone_main` after these positive checks and requires its exit status and complete `heap_budget_exceeded` trap line.

## What is checked, documented, and still open

It's worth keeping the three kinds of claim separate:

| Kind | What this chapter establishes |
| --- | --- |
| **Checked by the example** | The reported 64-bit sizes and alignments; the two C struct sizes; no-allocation clones for 23-byte owned and long static text; the 24-byte clone trap; independent string cloning; nested expression cloning and evaluation. |
| **Documented for v0.0.25** | The logical `ptr`/`len`/`cap` buffer representation; inline string threshold; no hidden reference counts or CoW for ordinary owners; static and borrowed cleanup rules; uniquely owned, headerless recursive cells and stackless deep cloning; atomic-RC exceptions. |
| **Not inferred** | Stable layouts on other targets or future versions, a universal size for recursive enums, allocator addresses or reuse, capacity-growth details, foreign calling conventions, or a performance ranking. |

The representation facts come from the pinned [ownership guide](https://github.com/anomalyco/blood/blob/v0.0.25/docs/guide/ownership.md) and [bytes guide](https://github.com/anomalyco/blood/blob/v0.0.25/docs/guide/bytes.md), the [`Box<T>` source and documentation](https://github.com/anomalyco/blood/blob/v0.0.25/std/mem/box.blood), and the [iterative recursive-cell clone implementation](https://github.com/anomalyco/blood/blob/v0.0.25/compiler/llvm/llvm_type_glue/enums_closures_runtime.blood). Live inspection remains the best way to check a different pinned version:

```sh
blood guide ownership
blood guide bytes
blood show std.Vec std.Box
blood map --sig std/mem.blood
```

These ownership and layout rules describe checked Blood code; they aren't a license to reconstruct owning values from arbitrary integer words or raw pointers. A foreign or unsafe boundary needs its own validation and ABI rules.

## Exercises

1. Add `std.mem.size_of<Vec<Box<Spaced>>>()` and `std.mem.size_of<Box<Vec<Spaced>>>()` assertions. Predict both results before running the tests, then explain why neither result includes the nested heap storage.
2. Add a `u16` field to `Spaced` and `Grouped`. Predict the new C-layout sizes and alignments, run the tests, and account for any new interior or tail padding.
3. Change the restricted clone experiment to use a 23-byte string containing multibyte UTF-8 scalar values. Which matters for the inline threshold: `len()`, `chars()` count, or display width? Keep construction outside the zero-allocation helper so the experiment still isolates cloning.
