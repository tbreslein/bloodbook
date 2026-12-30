# WebAssembly

WebAssembly packages the same Blood functions for a host outside the native operating-system process. The host can be a WASI runtime, a browser, or a JavaScript engine such as Node.js. It supplies imports, reads and writes the module's exported linear memory, and calls exported functions through the C ABI. Those boundaries are where most WebAssembly bugs appear: an unmentioned import, a stale typed-array view, a pointer used after it was freed, or an owning Blood value mistaken for a host-readable buffer.

We'll build a freestanding `wasmlab` module with four exports: a byte sum, a buffer filler, a function that calls a host log import, and a division function used to observe a trap at the JavaScript boundary. Then we'll instantiate it from a small JavaScript host, exchange buffers through the exported allocation helpers, and inspect the results. The chapter builds on the [Foreign Function Interface](ffi.md) rules; WebAssembly keeps the same ABI discipline and adds linear memory and JavaScript value conventions.

## A package that targets a JavaScript host

The package declares the imported host function, the exported Blood functions, and the WebAssembly link flags:

```blood
{{#include ../../examples/wasm-lab/package.blood}}
```

`host_log` is the only import. The four `wasmlab_*` names are exports. `--allow-undefined` lets the linker leave `host_log` as a module import for the host to supply, and `--export-memory` exports the module's linear memory under the name `memory`. Both flags belong in `common: Link { ld_flags: [...] }` in v0.0.28; there is no separate WebAssembly field in `Ffi`. That means this example is intentionally a freestanding-Wasm package, not a dual native/Wasm package: a native build would pass those linker flags to the native linker. Keep Wasm-only link configuration out of packages that also need native builds.

The Blood side declares the import with `extern service` and exports four non-generic functions:

```blood
extern service Host {
    fn log(value: u32) = "host_log"
}

@export("wasmlab_sum")
pub fn sum(bytes: [u8]) -> u64 {
    let total = 0u64
    for byte in bytes {
        total += byte.to_u64()
    }
    total
}

@export("wasmlab_fill")
pub fn fill(mut out: [u8], seed: u8) -> u32 {
    for i in 0..out.len() {
        out[i] = seed + i.to_u8()
    }
    out.len().to_u32()
}

@export("wasmlab_report")
pub fn report(value: u32) {
    provide { Host } {
        Host.log(value)
    }
}

@export("wasmlab_divide")
pub fn divide(a: u32, b: u32) -> u32 {
    a / b
}
```

A slice parameter crosses the Wasm C ABI as a pointer and a length, so `sum(bytes: [u8])` expects a host-written buffer plus its byte count. `mut out: [u8]` similarly points at a host-provided writable buffer. The host must not overlap a mutable slice with another live access for the duration of the call. Scalars use their fixed-width ABI types; `u64` returns and arguments correspond to JavaScript `BigInt`, while `u32` values can appear as JavaScript numbers and are normalized with `>>> 0` when unsigned interpretation matters.

`report` needs `Host`, so it wraps its call in `provide { Host }`. In the `main.blood` package there is a small empty `main` used only to declare the package entry; the module is built from an exported function root and has no WASI or native host standard-I/O setup.

## Build the freestanding module

From the repository root, build the example module for the freestanding target:

```sh
cd examples/wasm-lab
BLOOD_CPU=generic blood build wasmlab.sum \
    --target wasm32-unknown-unknown --emit cdylib -o wasmlab.wasm
```

On the checked host this reports:

```text
ok: built wasmlab -> wasmlab.wasm
```

`BLOOD_CPU=generic` omits optional CPU baseline features, including WebAssembly SIMD128, so the artifact does not require optional vector support. It is a compatibility choice, not a performance claim. Without it, v0.0.28 enables SIMD128 by default.

The generated module exports the Blood functions and the runtime helpers needed by a host:

```text
imports: env.host_log
exports: memory, __wasm_call_ctors, blood_alloc, blood_free,
         __blood_last_trap_ptr, wasmlab_sum, wasmlab_fill, wasmlab_report, wasmlab_divide
```

You can inspect that list from JavaScript with `WebAssembly.Module.imports` and `WebAssembly.Module.exports`. The import module is `env` in this build, so the host's import object supplies `env.host_log`.

## Drive it from JavaScript

The host is a Node.js ES module in the example package:

```js
{{#include ../../examples/wasm-lab/host.mjs}}
```

It performs the boundary steps explicitly:

1. It reads the module bytes, checks that `env.host_log` is the only import and that the exported names match the expected set, and instantiates the module with a matching import object.
2. It calls `__wasm_call_ctors()` once before using exported functions.
3. It allocates a 3-byte input buffer with `blood_alloc(size_bytes, alignment)`, here `blood_alloc(3, 16)`, normalizes the returned pointer with `>>> 0`, and writes `A`, `B`, and `C` through a `Uint8Array` view of `memory.buffer`.
4. It calls `wasmlab_sum(inputPtr, 3)`. The `u64` result is a JavaScript `BigInt`; interpolating it prints `198`.
5. It allocates a 4-byte output buffer, calls `wasmlab_fill(outputPtr, 4, 10)`, and reads back `[10, 11, 12, 13]` through a fresh view.
6. It calls `wasmlab_report(42)`, which invokes the imported `host_log` and appends `42` to the host's `logs` array.
7. It releases both buffers with `blood_free`.
8. It keeps a view of `memory.buffer`, allocates a larger buffer that forces `memory.grow`, and checks that the old view is detached while the memory grew.
9. It calls `wasmlab_divide(9, 3)`, then calls `wasmlab_divide(9, 0)` and catches the `WebAssembly.RuntimeError` (`unreachable`) raised by the trap.

Run the host from the example directory:

```sh
node host.mjs wasmlab.wasm
```

The output is:

```text
sum 198
fill 4 [10, 11, 12, 13]
logs [42]
grow 1 1
divide 3 1
```

The last two lines show two Wasm-specific boundaries. First, growing memory replaces the backing buffer, so the old `Uint8Array` view has length `0` (`grow 1 1`: memory grew, old view detached). Second, a trap in a freestanding Wasm export is visible to JavaScript as a `WebAssembly.RuntimeError` with message `unreachable`, not as the native sentinel-plus-trap-record convention (`divide 3 1`: valid quotient `3`, trap caught). The host must create new views after growth and catch runtime errors where a trapping call is possible. The pinned `blood guide ffi` documents that in v0.0.28 a trap also retires that instance: re-entering its exported functions or allocation helpers fails, so discard it and instantiate a fresh module if you need to continue. This example traps on its final call, so it never re-enters the retired instance.

`blood_alloc(size_bytes, alignment)` takes a byte size and an alignment and returns a pointer; it returns zero when allocation fails, and the example's `alloc` helper checks that and throws. `blood_free(pointer, size_bytes)` takes the pointer and the same byte length used for the allocation. `__wasm_call_ctors` must run before the first call when it is exported; the exported allocation helpers and the exported Blood functions are otherwise ordinary module exports.

The growth demonstration is concrete: a `Uint8Array` view of `memory.buffer` becomes detached (`length == 0`) after `memory.grow`, while `memory.buffer` points at the new storage. Recreate views after any allocation or call that may grow memory. A trap in a Wasm export terminates the WebAssembly call and surfaces as a JavaScript `RuntimeError` (`unreachable`); each host language/runtime may wrap that runtime error differently, so the JS host catches it explicitly. This is distinct from a native exported call, where the C ABI uses a zero sentinel and a thread-local trap record.

## Linear memory is the shared buffer

JavaScript's shared address space with the module is one `WebAssembly.Memory` buffer. A view such as `new Uint8Array(e.memory.buffer, ptr, len)` is only valid for that buffer object. When a Blood allocation or another call grows memory, `memory.buffer` is replaced and existing views become detached or stale. Create a fresh view after an allocation or any call that might grow memory; don't cache a view across calls.

Memory ownership crosses the boundary in two directions:

- The host uses the module's exported `blood_alloc`/`blood_free` helpers for buffers passed into Blood, and frees them after the calls that borrowed them finish.
- Blood's own owning values such as `str` and `Vec<T>` do not become JavaScript arrays or strings automatically. Pass a pointer and length into a buffer the host prepared, or copy data explicitly into host-managed storage through an export.
- A pointer passed to an export is borrowed for that call. If the host frees the buffer too early, Blood reads invalid memory; if Blood exports a pointer into temporary storage, the host must not retain it after that storage is released. The explicit allocation/free pairs in this example make ownership of both buffers visible on the host side.

The imported `host_log` follows the [FFI](ffi.md) rules in the other direction: its argument is a `u32`, and the host returns nothing. JavaScript supplies the function under the module's `env` import namespace. Treat imported host functions as foreign code at the boundary: validate values or state on the host side, and do not assume that a Wasm call can protect the host from a badly implemented host import.

## Target distinctions and limits

The two WebAssembly targets answer different questions:

| Target | Shape and available host services |
| --- | --- |
| Native default | Native executable or library; the full services provided by the selected native layers and package capabilities. |
| `wasm32-wasip1` | A WASI executable rooted at `main`. In v0.0.28 the available system service is `std.sys.Stdio`, not the full `std.sys.Host` surface. |
| `wasm32-unknown-unknown` | A freestanding module with no standard I/O path; imports are exactly the `extern service` symbols the package declares and the host supplies. |

The pinned concurrency guide documents that WebAssembly builds are single-threaded in v0.0.28: `Tasks.width()` is `1` and `PoolTasks` runs work inline rather than creating OS threads. The `.Scheduler` capability still expresses that a package uses the task API; it does not promise parallel workers on this target. WASI programs can use `std.sys.Stdio`; a freestanding module like `wasmlab` must receive every external effect through an explicit import. Neither target grants filesystem, environment, or network access unless the host supplies a service or import for it.

WebAssembly linking needs `wasm-ld` and Clang with the WebAssembly backend. The book's development shell provides `wasm-ld` and Node.js for the host example; on another machine install a matching LLVM/LLD toolchain and Node.js, or set `BLOOD_WASM_LD`/`BLOOD_CC` as described in the pinned target guide. The `BLOOD_CPU=generic` flag and the exported memory layout here describe the checked artifacts, not a stable ABI across Blood versions.

## Complete example and observed output

Putting the source files together, the Blood package is `package.blood` plus this complete `main.blood`:

```blood
{{#include ../../examples/wasm-lab/main.blood}}
```

The JavaScript host is the `host.mjs` file shown above. The book's check script runs `blood check`, `blood lint`, the freestanding WebAssembly build, and the Node host, pinning the host's import/export checks and five output lines. It does not run a native build for this package because the `common` link flags are WebAssembly-only. For the complete WebAssembly and FFI rules, inspect the pinned [FFI, C ABI and WebAssembly guide](https://github.com/anomalyco/blood/blob/v0.0.28/docs/guide/ffi.md), [build target table](https://github.com/anomalyco/blood/blob/v0.0.28/docs/targets.md), [CPU defaults](https://github.com/anomalyco/blood/blob/v0.0.28/docs/blood-defaults.md#cpu), and [concurrency guide](https://github.com/anomalyco/blood/blob/v0.0.28/docs/guide/concurrency.md), or run:

```sh
blood guide ffi
blood guide concurrency
```

The example verifies successful calls, the host import, memory growth/view detachment, and a caught runtime trap under Node.js; it does not claim behavior in a browser, a WASI runtime, or multi-threaded WebAssembly host. WebAssembly and FFI remain pre-alpha and unaudited: crossing the host boundary is a trust decision, not a security boundary around untrusted host code.

## Exercises

1. Add an exported `wasmlab_scale(mut out: [u8], factor: u8) -> u32` function that multiplies each byte by `factor` and returns the length. Add it to `ffi.symbols`, extend `host.mjs` with a buffer and a call (choose bytes and factor so each byte product fits in `u8`; the checked multiplication otherwise traps), rebuild the module, and rerun `node host.mjs wasmlab.wasm`.
2. Add a second host import `host_note(value: u32)` alongside `host_log`. Update the manifest symbols, the `Host` extern service, `report`, and the JavaScript import object, rebuild the module, and rerun the host so ordering the two calls produces two entries in `logs`.
3. Remove `--export-memory` from the package link flags, rebuild the module, and run the host. At which step does the host fail, and why does importing the module still succeed?
4. Move the large `growSize` allocation in `host.mjs` between creating the input `Uint8Array` view and writing its bytes. What happens when the script writes through the old view, and how does recreating the view from `memory.buffer` change the result?
