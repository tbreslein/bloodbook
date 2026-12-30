# UI and Platform Targets

The applications so far have treated the terminal as a place to print lines. A user interface needs a richer boundary: drawing is a function of state, input produces messages, and updating state determines what the next frame should show. Keeping those decisions separate from the host makes them testable without opening a window or taking control of our terminal.

The same separation helps when we change platforms. In this chapter we'll build **chapterdesk**, a small reading-goal terminal UI, and drive it with headless tests. We'll then use a second, deliberately tiny package to build and inspect native and WebAssembly artifacts. The second package keeps terminal-specific dependencies out of the target experiment; it is not a claim that the terminal packages support every WebAssembly target.

## Native windows and terminal cells

Blood has two first-party UI directions:

- **`pkg/ui`** describes native desktop windows and also has iOS and web hosts. Native desktop rendering uses the GPU. The dependency includes native code and callbacks, and a running desktop application needs the platform's windowing and rendering pieces. In particular, the v0.0.28 documentation lists Xcode Command Line Tools on macOS and Vulkan, `wgpu-native`, and several development libraries on Linux.
- **`pkg/tui`** describes retained frames made of terminal cells. It has layout, focus, controls, keyboard and mouse input, and a headless `TestApp`. The package has zero C sources and does not depend on `pkg/ui`'s desktop or GPU code. It builds on `pkg/terminal`, so a live terminal session still crosses an FFI boundary.

A terminal UI is not a native GUI with a different theme. It occupies rows and columns in a terminal rather than opening a GPU-backed window. Conversely, `pkg/ui` has its own fake-shell testing support; choosing `tui` here doesn't mean native GUI logic can only be tested with a display.

We'll use `tui` because it lets us focus on state, update, and draw logic with a small dependency stack and no GPU requirement. We won't claim to have opened a native `pkg/ui` window in this chapter. The checked evidence below is a headless terminal frame and a native terminal executable build.

## Create the package and approve its dependencies

Create the application and pin its toolchain:

```sh
blood new chapterdesk
cd chapterdesk
blood toolchain use 0.0.28
```

Ask for the official `tui` package with its environment capability and FFI permission:

```sh
blood pkg add tui --caps .Env --allow-ffi
```

In v0.0.28 this command stops for authority review instead of editing the manifest:

```text
pkg: authority approval required (no files modified)
  transitive dependency 'terminal' (via tui -> terminal) requires caps: [.Env], allow_ffi: true (ffi (0 c_sources, 0 libs))
    grants:   Grant { via: ["tui", "terminal"], source: .Blood, caps: [.Env], allow_ffi: true }
```

The direct `Dep` would grant `tui` its requested authority. The separate `Grant` covers the transitive `terminal` dependency; approving `tui` doesn't silently approve every package beneath it. The grant's `source: .Blood` matches `terminal`'s official package source.

Our own code also names `terminal` (`terminal.Event`, `terminal.KEY_ENTER`, and the live terminal host services) and `ui.tokens` (`ui.tokens.Theme.Dark`) directly. In v0.0.28 every package named directly in source must be a direct dependency rather than only a transitive one. Adding `terminal` directly gives it its authority through its own `Dep`, so it no longer needs a separate `Grant`; add `terminal` and `ui.tokens` first, then add `tui`:

```sh
blood pkg add terminal --caps .Env --allow-ffi
blood pkg add ui.tokens
blood pkg add tui --caps .Env --allow-ffi
```

Then include the local FFI declaration used by the live terminal root:

```blood
{{#include ../../examples/chapterdesk/package.blood}}
```

`ffi: Ffi {}` enables the root's native calls without naming additional C symbols. `allow_ffi: true` on the dependencies permits their native integration. These are trust decisions, not a sandbox around native code. They also don't contradict `tui`'s zero-C-source description: the package contains no C sources of its own, while its live terminal host still uses native calls.

Resolve and fetch the exact dependency contents:

```sh
blood pkg lock
blood pkg fetch
```

Both commands report six verified packages and note the two empty FFI declarations:

```text
pkg: 6 verified dependencies
  terminal: ffi (0 c_sources, 0 libs)
  tui: ffi (0 c_sources, 0 libs)
```

Keep `package.lock` with the application. It pins the official packages to the v0.0.28 tag's commit and records a content hash for each one. The direct dependencies appear with their ref pins; their transitive dependencies are pinned to the same commit and content. The book's checks repeat this resolution in fresh package caches rather than relying on packages already present on the machine.

## State, messages, and updates

Our application has one rule: the reader can add a chapter until reaching the goal, and reset returns the count to zero. Create `app.blood` with the application's state, messages, update rule, and drawing function:

```blood
{{#include ../../examples/chapterdesk/app.blood}}
```

`Msg` and `State` contain no terminal types. The `update` function receives exclusive access to the state and one message, then returns a `tui.Action` so the runtime knows whether to redraw. `Add` increments only below the goal; at or beyond the goal it returns `.None` and leaves the state unchanged. `Reset` clears the count and asks for a new frame.

Drawing describes the whole frame rather than manually positioning a cursor or printing escape sequences. The nested `col` and `row` blocks lay out children vertically and horizontally, with gaps measured in whole terminal cells. Each button has a stable key and a message to send when activated. `draw` only reads `state`; changing the count belongs to `update`. Keeping draw repeatable lets the runtime rebuild frames when focus, hover, size, or state changes. The `>=` comparison also avoids subtracting a larger `read` from a smaller `goal` if a caller constructs that state directly.

## Replace the generated entry point before testing

The generated `main.blood` still contains its own `greets` test. Replace that file now, before we add or run the UI tests, so it won't become a fifth test alongside the four in `app_tests.blood`. The live entry point creates the runtime, wake channel, and message inbox, then connects our `draw`, `update`, and a small `q` key handler to `tui.run`:

```blood
{{#include ../../examples/chapterdesk/main.blood}}
```

`main` selects the live host services. The application file doesn't know whether its frame is going to `TestApp` or this event loop. The starting size of 60 by 12 is only initial configuration; the live runtime follows the terminal's actual size.

Build the native executable with `blood build`. You can run `blood run` in your own terminal on a supported host, but the book's automated checks deliberately don't launch this interactive loop. They build it and test the same application logic headlessly. That distinction keeps the check free of display, terminal-ownership, and input-timing requirements.

## Drive the UI without a terminal

`tui.TestApp` owns an in-memory runtime. `new_mono` selects deterministic monochrome, ASCII-only terminal capabilities and gives us a 48-by-9 cell viewport. We can draw into it, inspect rows or the complete captured text, and route synthetic input through the same runtime used by a live application.

The first test constructs a zero-of-three state, draws it, and checks the title, progress, and remaining-count rows. The row numbers include the container's padding and empty gap rows. This is the captured frame, not a screenshot:

```text
 Reading goal

 Read 0 of 3 chapters

  Add chapter    Reset

 3 remaining; Enter adds, q quits
```

The first focusable control receives focus, so Enter activates **Add chapter**. `TestApp.press` returns an optional message index rather than changing our application state itself. If a message was produced, we read it from `app.rt.view.msgs`, pass it to our ordinary `update` function, and draw again:

```blood
let .Some(index) = app.press(terminal.KEY_ENTER, 0) else {
    assert false
    return
}
assert update(mut state, app.rt.view.msgs[index]) is .Redraw
app.draw { mut v => draw(state, mut v) }
assert state.read == 1
assert app.contains("Read 1 of 3 chapters")
assert app.contains("2 remaining")
```

Resolving the message index before rebuilding the frame matters: the next draw replaces the view's message storage. This test therefore covers more than an isolated increment. It checks focus, key routing, message production, the state transition, and the next frame while still requiring no terminal.

The remaining tests check that reset clears both state and displayed progress, and that adding at or beyond the goal returns `.None` without changing the count. The beyond-goal drawing case also ensures we never subtract a larger `read` value from a smaller `goal`. Here is the complete test file:

```blood
{{#include ../../examples/chapterdesk/app_tests.blood}}
```

Run the package gates with verdict reuse disabled so all four tests execute after our experiments:

```sh
blood check
blood lint app.blood main.blood app_tests.blood
BLOOD_NO_VERDICT_CACHE=1 blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
```

We name our three files for `lint` so the gate is explicit about our own source. With the v0.0.28 default rules, a bare `blood lint` also reports no findings for this package; naming the files keeps the check focused on the code we wrote while the full package gate remains available.

## A reset bug is visible in state and output

Tests that only inspect a frame can miss a state transition that will cause trouble later; tests that only inspect state can miss a missing redraw. Our reset test checks both. To see it fail, change only the reset assignment in `update`:

```blood
state.read = 1
```

Run that test without reusing its earlier verdict:

```sh
BLOOD_NO_VERDICT_CACHE=1 blood test 'chapterdesk.reset clears progress and redraws'
```

The command exits with status 1. This output is abridged to the comparison and summary:

```text
1 != 0

listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The failed assertion is `state.read == 0`. Starting from two completed chapters, our faulty reset leaves one. If we removed the state assertion but kept drawing afterward, the captured frame would also say `Read 1 of 3 chapters`; checking state first gives us the more direct explanation.

Restore `state.read = 0`, then run all four tests again. The book's check script performs this same sequence in a fresh copy: focused failure, restored source, four fresh passing tests, and a successful whole-package check.

## A small package for target experiments

UI code and platform code now meet at a useful boundary: application decisions can stay the same while the host changes. To investigate that host boundary without dragging terminal integration along, create a second package. `chapterdesk` and `targetprobe` are siblings, so return to the parent directory first rather than nesting the new package inside `chapterdesk`:

```sh
cd ..
blood new targetprobe
cd targetprobe
blood toolchain use 0.0.28
```

This package is intentionally small. Its manifest permits standard I/O and scheduling, and names the one function we export through the C ABI:

```blood
{{#include ../../examples/targetprobe/package.blood}}
```

The complete source has one scalar calculation and one `main`:

```blood
{{#include ../../examples/targetprobe/main.blood}}
```

`add` is an ordinary Blood function with two `u32` arguments. `@export("targetprobe_add")` gives it a stable external name, and the manifest's `ffi.symbols` entry authorizes that export. Its inline test still calls it as Blood code.

The `main` root selects only `SystemStdio` and `PoolTasks`. It prints the scheduler width and the result of `add`. We don't provide `std.sys.Host`: the WASI build below supports `std.sys.Stdio`, not the full collection of host filesystem, environment, and other operating-system services.

## Native execution and scheduler width

With no `--target`, Blood builds for the native host. For a deterministic demonstration, limit the native pool to two workers and select the generic CPU baseline:

```sh
BLOOD_THREADS=2 BLOOD_CPU=generic blood run
```

On the checked macOS arm64 host, this prints:

```text
task width: 2
20 + 22 = 42
```

`BLOOD_THREADS=2` is only a way to make this demonstration's native width predictable. It isn't required by the application, and it doesn't set a WebAssembly thread count.

The v0.0.28 `PoolTasks` documentation specifies different behavior on single-threaded `wasm32` targets: tasks run inline, `Tasks.width()` returns 1, and no OS threads are created. The `.Scheduler` capability still describes scheduler authority; it doesn't promise parallel workers on every target. Our native run observes width 2, while the single-threaded WebAssembly statement is documented behavior that we did not execute in a Wasm runtime.

## Build for WASI and freestanding WebAssembly

The two WebAssembly targets answer different questions:

| Selection | Artifact and host boundary |
| --- | --- |
| Native default | A host executable; this example can use native standard I/O and a native task pool. |
| `wasm32-wasip1` | A WASI executable rooted at `main`; in Blood v0.0.28 the available host system service is `std.sys.Stdio`. |
| `wasm32-unknown-unknown` | A freestanding module, here emitted as a `cdylib` rooted at `add`; there is no WASI startup or standard-I/O path in this artifact. |

WebAssembly linking needs Clang with `wasm32` support and `wasm-ld`. The book's development shell supplies `wasm-ld` through `BLOOD_WASM_LD`. On another machine, install a suitable LLVM/LLD toolchain or set `BLOOD_CC` and `BLOOD_WASM_LD` explicitly. In particular, the upstream target documentation notes that Apple Command Line Tools alone lack the needed WebAssembly support.

Build the WASI executable:

```sh
BLOOD_CPU=generic blood build targetprobe.main \
    --target wasm32-wasip1 -o targetprobe-wasi.wasm
```

Then build the freestanding module from the exported calculation rather than from `main`:

```sh
BLOOD_CPU=generic blood build targetprobe.add \
    --target wasm32-unknown-unknown --emit cdylib \
    -o targetprobe-unknown.wasm
```

Rooting the second build at `add` keeps the standard-I/O entry point out of that module. Both builds succeeded with Blood v0.0.28. With output paths shortened to the artifact names, the first produced:

```text
ok: built targetprobe.main -> targetprobe-wasi.wasm
```

The second produced:

```text
ok: built targetprobe -> targetprobe-unknown.wasm
```

`BLOOD_CPU=generic` omits the optional target CPU flag. That includes WebAssembly's default SIMD128 selection, so this is a compatibility choice, not a claim of better performance. Without `generic`, v0.0.28 enables SIMD128 along with its other default WebAssembly features. Choose the CPU baseline from the machines or engines you intend to support, and measure any performance change with the actual workload.

## Inspect the artifacts we actually produced

A successful command is useful, but inspecting the file confirms that we didn't merely create a native binary with a `.wasm` suffix. These commands use only ordinary file tools:

```sh
file targetprobe-wasi.wasm targetprobe-unknown.wasm
wc -c targetprobe-wasi.wasm targetprobe-unknown.wasm
od -An -tx1 -N8 targetprobe-wasi.wasm
od -An -tx1 -N8 targetprobe-unknown.wasm
```

On the checked host, with the generic CPU selection above, the results were:

```text
targetprobe-wasi.wasm:    WebAssembly (wasm) binary module version 0x1 (MVP)
targetprobe-unknown.wasm: WebAssembly (wasm) binary module version 0x1 (MVP)
  105719 targetprobe-wasi.wasm
    2477 targetprobe-unknown.wasm
  108196 total
 00 61 73 6d 01 00 00 00
 00 61 73 6d 01 00 00 00
```

The eight bytes are the WebAssembly magic and version. These sizes describe these two builds on this host, not a general size guarantee for Blood programs or other compiler and linker versions.

We can go one step further without a Wasm runtime. Search the artifact strings for target-specific names:

```sh
strings targetprobe-wasi.wasm | grep -E 'wasi_snapshot_preview1|fd_write|proc_exit' | sort -u
strings targetprobe-unknown.wasm | grep -E 'targetprobe_add|memory|wasi_snapshot_preview1' | sort -u
```

The checked artifacts contain:

```text
fd_write
proc_exit
wasi_snapshot_preview1
memory
targetprobe_add
```

The first three lines come from the WASI module and match its standard-I/O role. The last two come from the freestanding module; that module contains no `wasi_snapshot_preview1` string. The book's checks verify the build outputs, WebAssembly magic, nonempty artifacts, these names, and the absence of that WASI name from the freestanding module.

We still haven't executed either module. There is no claimed WASI output, browser screenshot, or measured JavaScript interoperability result here. Building and inspecting an artifact answers a different question from running it, and keeping those claims separate is especially useful on a machine without a configured Wasm runtime.

## Keep the JavaScript boundary explicit

Our freestanding export deliberately uses scalar values. That keeps its first host boundary small: JavaScript can call `targetprobe_add` with two numbers and receive the result without sharing a buffer.

Larger values need more care. At this level, three rules are enough:

- JavaScript numbers representing Blood `u32` values may appear signed; normalize with `>>> 0` when the unsigned interpretation matters. JavaScript represents a Blood `u64` at this boundary as a `BigInt`.
- Blood slices cross the C ABI as a pointer and length into exported linear memory. They don't become JavaScript-owned arrays automatically.
- A JavaScript typed-array view refers to the current memory buffer. Refresh that view after `memory.grow`; allocation and freeing must also have a clear owner on the two sides of the boundary.

The advanced WebAssembly chapter is the place for allocation helpers, exported buffers, imports, and a runnable JavaScript host. We don't need those mechanisms to understand the target choice or to verify the small scalar module built here.

## One boundary, two kinds of portability

Chapterdesk and targetprobe are small for the same reason. We can see the complete path from input to result without hiding the host's role:

1. `update` owns state transitions, and `draw` turns state into a description of a frame.
2. `TestApp` supplies an in-memory terminal host for deterministic UI tests.
3. `main` selects a live terminal or native scheduler only at the application root.
4. A target selects the available system services and artifact shape; it doesn't make arbitrary native dependencies portable.
5. Exported scalar code has a much smaller JavaScript boundary than code that shares linear-memory buffers.

That is the useful connection between UI structure and platform targets. Keep decisions where they can be tested, make effects and ownership visible at the boundary, and verify exactly as much of the host behavior as the available tools allow.

## Exercises

1. Start chapterdesk with one chapter already read. Predict the changed initial rows, update the test, and run it headlessly.
2. Add a test that presses Enter three times and then once more. Check both the final frame and the action returned by the last update.
3. Change the reset bug experiment so `Add` increments by two. Which existing test fails first, and what state does its comparison report? Restore the implementation afterward.
4. Build targetprobe for WASI without `BLOOD_CPU=generic`. Compare the artifact size with the generic build on your machine, without treating that one measurement as a performance result.

## Upstream references

The API and platform distinctions in this chapter were checked against the v0.0.28 [`pkg/tui` README](https://github.com/anomalyco/blood/blob/v0.0.28/pkg/tui/README.md), [`pkg/ui` README](https://github.com/anomalyco/blood/blob/v0.0.28/pkg/ui/README.md), [FFI and WebAssembly guide](https://github.com/anomalyco/blood/blob/v0.0.28/docs/guide/ffi.md), [target table](https://github.com/anomalyco/blood/blob/v0.0.28/docs/targets.md), and [CPU defaults](https://github.com/anomalyco/blood/blob/v0.0.28/docs/blood-defaults.md#cpu). Live commands and focused experiments remain the deciding evidence for the output shown above.
