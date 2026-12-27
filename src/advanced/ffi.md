# Foreign Function Interface

Blood checks ownership, failures, services, and lifetimes inside Blood code. C code does not see those rules. A foreign function can keep a pointer after a call returns, write through an alias, ignore an error code, or expect a different struct layout. **FFI** is the explicit boundary where we declare the native symbols we trust, the ABI shapes we exchange, and the functions C may call back into.

We'll use a small package named `ffilab`. Its C library computes a byte sum, calls a Blood callback with a context pointer, reads a NUL-terminated label, reports an `errno` failure, and returns a nullable string. Blood also exports a `fold` calculation and a checked byte increment that a separate C host calls through the generated C header; the host observes both the normal result and a trapped exported call. The example stays small enough to inspect both sides of the boundary.

## Declare the native boundary

The example package permits standard output, compiles one C source file, and lists the exact native symbols it uses:

```blood
{{#include ../../examples/ffi-lab/package.blood}}
```

The `ffi` block is a trust declaration, not a sandbox. `symbols` lists the C names allowed to cross this package's boundary, and `common: Link { c_sources: ["native.c"] }` compiles `native.c` and links it into the package. Here we list every name individually; a trailing `*` wildcard is also accepted by v0.0.25, but an exact list makes the trusted surface easier to audit. Changing either side of the interface requires updating both the C source and this declaration.

The C side is deliberately plain C11-compatible code:

```c
{{#include ../../examples/ffi-lab/native.c}}
```

`ffilab_sum` takes a byte pointer and a length. `ffilab_each` calls a supplied function once per byte, passing an opaque context pointer through unchanged. `ffilab_label_len` scans a NUL-terminated label. `ffilab_checked_sub` sets `errno` to `EINVAL` and returns `-1` when the mathematical result is negative or overflows `int64_t`, and `ffilab_maybe_label` returns either a static label pointer or a null pointer. None of these functions allocates or retains a caller-supplied pointer after returning.

## Import C functions as an extern service

Blood declares the C functions once as an `extern service`:

```blood
extern service Native {
    fn sum(bytes: [u8]) -> u64 = "ffilab_sum"
    fn each(bytes: [u8], visit: fn(u8, mut Tally), mut tally: Tally) = "ffilab_each"
    fn label_len(label: std.ffi.CStr) -> u64 = "ffilab_label_len"
    fn checked_sub(a: i64, b: i64) -> i64 fails { std.os.Errno } = "ffilab_checked_sub"
    fn maybe_label(present: i32) -> Option<std.ffi.CStr> = "ffilab_maybe_label"
}
```

The service declaration has no body: each operation names its C symbol after `=`. `Native` is then a service requirement like any other. Helpers declare `needs { Native }`, and a root (`main` or a test) supplies it with `provide { Native }`. The manifest's `ffi.symbols` entry authorizes the symbols; a test cannot conjure a C service the package did not declare.

### Slices become pointer and length

A Blood slice parameter crosses the C ABI as two arguments, pointer first and size second. Thus `sum(bytes: [u8]) -> u64` matches the C function `uint64_t ffilab_sum(const uint8_t *bytes, size_t len)`. A `mut [u8]` parameter does the same but promises exclusive access to the pointed-to bytes for the duration of the call. Fixed-width integers map to their matching `stdint.h` types, and scalar returns map back the same way.

For the callback, C receives a function pointer and passes its context pointer as the second argument. The example uses a `@repr(C)` context struct so its layout is fixed across the boundary:

```blood
@repr(C) @derive(Copy)
pub struct Tally {
    total: u64,
    count: u64,
}
```

`@repr(C)` fixes the context's C layout, and `@derive(Copy)` records that its fields are copyable. The callback's `mut tally: Tally` parameter maps to the context pointer C passes as `void *ctx`; writes to `tally.total` and `tally.count` go through that pointer, so `summarize` sees the updated `tally` after `Native.each` returns. The callback and context live for the duration of the call:

```blood
priv fn add_byte(byte: u8, mut tally: Tally) {
    tally.total += byte.to_u64()
    tally.count += 1
}

pub fn summarize(bytes: [u8]) -> (u64, u64) needs { Native } {
    let tally = Tally { total: 0, count: 0 }
    Native.each(bytes, add_byte, mut tally)
    (Native.sum(bytes), tally.count)
}
```

The C function must call the callback with arguments matching the Blood signature, and it must not retain the callback pointer or the context pointer after the call returns. A callback that runs later, off the expected thread, or after the context has been dropped is outside the lifetime Blood checked for this call.

### C strings need a NUL terminator

`std.ffi.CStr` represents a non-null `const char *`. A `c"..."` literal is static and needs no allocation:

```blood
assert Native.label_len(c"panel") == 5
```

For a runtime `str`, convert it inside an Arena scope:

```blood
provide { std.mem.Arena } {
    let label = std.ffi.CStr.from_str("runtime")?
    assert Native.label_len(label) == 7
}
```

`CStr.from_str` copies the bytes and appends a NUL, returning failure `std.Malformed` if the input contains an interior NUL. The copy belongs to the current Arena scope; the C function may read it during the call, but the `CStr` cannot escape that scope. In the complete tests we check that `"bad\0label"` is rejected at byte offset `3`.

### Errno failures and nullable C strings

Two more mappings appear in the same service. A C function declared `fails { std.os.Errno }` returns a signed integer; a negative result becomes a `std.os.Errno` failure carrying the current `errno`. The example tests both sides:

```blood
test "errno-returning C functions become typed failures" {
    provide { Native } {
        let good: Result<i64, std.os.Errno> = try Native.checked_sub(9, 4)
        assert good is .Ok(5)
        let bad: Result<i64, std.os.Errno> = try Native.checked_sub(4, 9)
        match bad {
            .Ok(_) => assert false,
            .Err(std.os.Errno { code }) => assert code == std.os.EINVAL,
        }
        let overflow: Result<i64, std.os.Errno> = try Native.checked_sub(std.i64.MAX, -1)
        match overflow {
            .Ok(_) => assert false,
            .Err(std.os.Errno { code }) => assert code == std.os.EINVAL,
        }
    }
}
```

The C contract chooses the sentinel (`-1` here) and sets `errno`; Blood converts that into the ordinary failure type, so callers use `try`, `?`, or `catch` just like any other failure. The C source checks both `a < b` and the positive-result overflow case before subtracting, reporting `EINVAL` for both, because signed overflow is undefined in C. C's convention is part of the interface you are declaring—if the C function returns negative values as valid results, it cannot use this mapping directly.

An `Option<std.ffi.CStr>` result maps a null pointer to `.None` and a non-null pointer to `.Some(cstr)`. The example's C function returns either `"present"` or `NULL`:

```blood
test "nullable C strings map to Option" {
    provide { Native } {
        let present = Native.maybe_label(1)
        assert present.is_some()
        let absent = Native.maybe_label(0)
        assert absent.is_none()
    }
}
```

The same `Option` rule applies to nullable pointer inputs and returns. Do not declare a C pointer as non-nullable if C can return or accept `NULL`: the non-nullable form treats null as a violated precondition and may trap at the boundary. Other C shapes remain available from the FFI guide: `std.ffi.Ptr<T>` and `MutPtr<T>` for raw pointers (whose read/write and arithmetic operations need `std.Unsafe`), `CSize` for `size_t`, `@ptr` slice parameters, and `@repr(transparent)` handles for C pointers. Prefer the narrowest shape that represents the C contract.

## Export Blood functions to C

The example also goes in the other direction:

```blood
@export("ffilab_fold")
pub fn fold(bytes: [u8], factor: u32) -> u64 {
    let total = 0u64
    for i in 0..bytes.len() {
        total += bytes[i].to_u64()
    }
    total * factor.to_u64()
}
```

`@export("ffilab_fold")` gives the function the C symbol `ffilab_fold`. The `@export` target must be non-generic, cannot declare `fails`, and may require only `extern service`s allowed by the export ABI; see `blood guide ffi` for the full service restrictions. Same-package tests can still call the exported function; other Blood code should share a plain `fn`. Here `fold` is pure Blood code, so it remains directly callable from the package's tests. The slice parameter again becomes a pointer and length in the generated header.

A second export shows the narrow ABI and trap behavior:

```blood
@export("ffilab_checked_u8")
pub fn checked_u8(value: u8) -> u8 {
    value + 1u8
}
```

The `u8` parameter and return use an unsigned byte in the generated C declaration. For `value = 255`, the checked `+ 1u8` traps instead of wrapping. On a native exported call, that trap ends the call and leaves a zero sentinel; the host checks `blood_last_trap_code()` and `blood_last_trap_msg()` immediately on the same thread. The example host calls `checked_u8(4)` successfully and then `checked_u8(255)` to observe the record.

From the repository root, enter the example directory, build a static library and C header, compile the single C host against them, and run it. These outputs are build artifacts and should not be committed:

```sh
cd examples/ffi-lab
mkdir -p build
blood build ffilab --emit staticlib --emit-header build/ffilab.h -o build/libffilab.a
cc -Ibuild host.c build/libffilab.a -pthread -ldl -o build/ffilab-host
build/ffilab-host
```

On the checked host the build and host produced:

```text
ok: built ffilab -> build/libffilab.a
594
5
0 1 1
```

The generated header contains the matching declarations:

```c
extern uint64_t ffilab_fold(const uint8_t *bytes_ptr, size_t bytes_len, uint32_t factor);
extern uint8_t ffilab_checked_u8(uint8_t value);
```

The C host is just an ordinary caller:

```c
{{#include ../../examples/ffi-lab/host.c}}
```

The `for` loop sums bytes `65 + 66 + 67 = 198`, and factor `3` gives `594`. The second line is `checked_u8(4) == 5`. The third line reports the trapped call: returned byte `0`, then `1` for a nonzero trap code, then `1` because the message contains `integer_overflow`. The host checks the trap record immediately after the call, before any other call can replace it.

A shared library is built with `--emit cdylib` instead; the generated header carries the runtime helpers for traps and thread registration. The full host rules—thread entry, trap behavior, multiple libraries with `--rt-prefix`, and linking—are documented in the pinned upstream [`examples/c-host/README.md`](https://github.com/anomalyco/blood/blob/v0.0.25/examples/c-host/README.md). This example verifies a successful exported call and a trapped exported call observed by the C host; it does not exercise multi-threaded host calls or `--rt-prefix` linking.

## Complete Blood source and observed output

The complete `main.blood` includes the imported service, the callback context, two exported functions, `main`, and five tests:

```blood
{{#include ../../examples/ffi-lab/main.blood}}
```

The `main` root provides both standard output and the native service. Still in `examples/ffi-lab`, run the ordinary checks and program:

```sh
blood check
blood lint
blood test
blood run
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0
sum 198 across 3 bytes
label length 5
folded 594
```

The first test checks slices, the callback count, and the sum directly. The second checks static and Arena-backed C strings and the invalid interior-NUL case. The third and fourth check the `errno` failure mapping and nullable C-string return. The fifth calls both exported functions directly as Blood code; the C build above exercises the actual exported C ABI, generated header, and trap record.

### The manifest refuses undeclared native access

The `ffi` block cannot be omitted silently. Copy the package to a scratch directory outside the repository, remove its `ffi` block from `package.blood`, and run `blood check` there. The diagnostic is abridged to its first refusal:

```text
[check] rejected service_wiring: cannot provide `ffilab.Native`: package does not declare capability `.Ffi` ...
hint: declare `ffi: .Some { value: Ffi { symbols: ["..."] } }` in `package.blood` ...
```

The package must authorize its own C declarations. Capabilities and FFI permissions are separate: adding a capability does not replace the `ffi` declaration, and an external dependency that reaches native code also needs `allow_ffi: true` or an appropriate root `Grant` in its manifest. These declarations are audit points for reviewing third-party packages, not a memory-safety guarantee. The original `examples/ffi-lab` package was not modified, so return to it for later experiments and discard the scratch copy.

## Safety responsibilities at the boundary

At a C boundary, Blood can check the types and lifetimes written in the declaration; it cannot check what the C implementation actually does.

- **Trust the symbols you list.** `ffi.symbols` authorizes C calls and exports. Every listed symbol is part of the package's trusted native surface, whether it comes from your own `c_sources` or a linked library. Keep the list exact and review dependency manifests before granting `allow_ffi: true`.
- **Use ABI-compatible shapes.** Pass fixed-width scalars, slices, C strings, nullable handles, or flat `@repr(C)` structs. Do not expect an owning `str`, `Vec`, or arbitrary Blood struct to have a C layout. `@repr(C)` and `@repr(transparent)` describe representation; they do not transfer ownership or make C obey Blood's borrow rules.
- **Respect buffer lifetimes.** Blood may release a buffer after its last use, even if C kept the address. A C call that only borrows a slice during its execution is safe; if C needs an address longer, keep the owner live for that block or use an explicit foreign-owned buffer. C string conversions live until their Arena scope ends, and callback context pointers are valid only for the call that received them.
- **Treat C callbacks as foreign code.** A callback can call back into Blood during the active call, as `ffilab_each` does. It must match the declared signature, receive a context whose layout matches `@repr(C)`, and not retain pointers after return. A C callback is not a Blood closure and carries no borrow checking or `fails` row of its own.
- **Check exported results where C can observe them.** Native library traps do not unwind normally into C; they return a sentinel and record the thread's trap code and message through `blood_last_trap_code()` and `blood_last_trap_msg()`. A host that ignores that record can mistake a failed call for a valid zero. The generated header and the pinned upstream [`examples/c-host/README.md`](https://github.com/anomalyco/blood/blob/v0.0.25/examples/c-host/README.md) define the supported host-facing protocol.

The upstream [FFI, C ABI and WebAssembly guide](https://github.com/anomalyco/blood/blob/v0.0.25/docs/guide/ffi.md), [target table](https://github.com/anomalyco/blood/blob/v0.0.25/docs/targets.md), and the pinned [C-library](https://github.com/anomalyco/blood/blob/v0.0.25/examples/c-library/README.md) and [C-host](https://github.com/anomalyco/blood/blob/v0.0.25/examples/c-host/README.md) examples are the direct references for these rules. Inspect the live guide and generated header when the pinned version changes:

```sh
blood guide ffi
blood guide traps
```

The whole native boundary remains pre-alpha and unaudited. An `ffi` declaration is permission to call native code in the same process, not a security boundary around untrusted C.

## Exercises

1. Add a C function `ffilab_count_byte(const uint8_t *bytes, size_t len, uint8_t wanted)` that counts matching bytes. Declare it in `Native`, add its symbol to `package.blood`, and test that bytes `b"ABCA"` contain two `'A'` bytes (`65u8`). Which error appears if you forget to add the symbol to the manifest?
2. Add a C function accepting `const char *label` that returns `0` when `label == NULL` and its length otherwise. Give its `label` parameter the type `Option<std.ffi.CStr>` and test both `Option.Some(c"panel")` and `Option.None`.
3. Change `host.c` to call `ffilab_fold` with `"AB"`, length `2`, and factor `4`. Rebuild the library and host, then predict and verify the printed value (`524`). Why must the header be regenerated with the library rather than hand-written independently?
4. Add an exported function that deliberately divides by zero, call it from `host.c`, and inspect the returned value, `blood_last_trap_code()`, and `blood_last_trap_msg()`. What happens if the host reads the trap record after making a different successful call first?
