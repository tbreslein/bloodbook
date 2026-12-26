# Effects and Services

The tests in the previous chapter used fixed inputs and ordinary functions. Many useful programs are less self-contained: they read files, write output, inspect the environment, or ask for the time. We could hide those operations inside helpers, but then a function's signature would no longer tell us what running it might do.

Blood makes those dependencies explicit with **services**. In this chapter, we'll build a note store that saves text with a timestamp. Its helpers will declare the filesystem and clock authority they need, `main` will select live implementations, and tests will select an in-memory filesystem and a fixed clock. The note-saving code will stay the same in both cases.

## Creating the package

Create a package named `notedesk` and pin it to Blood v0.0.22:

```sh
blood new notedesk
cd notedesk
blood toolchain use 0.0.22
```

The manifest selects `notedesk.main` as the entry point:

```blood
{{#include ../../examples/notedesk/package.blood}}
```

Keep the generated `namespace notedesk` line in `main.blood`. We'll replace the rest as we build the example.

## Declare the services a function uses

Our first helper gets the current wall-clock time and writes one line containing that timestamp and the note's text:

```blood
pub fn save_note(path: str, text: str) needs { std.sys.Fs, std.sys.Clock } fails { std.sys.IoError } {
    let saved_at = std.time.wall_ns()
    std.sys.write_text(path, "$saved_at:$text")?
}
```

The `needs` row lists two services:

- `std.sys.Fs` is the filesystem service. The `std.sys.write_text` helper uses it to replace a file with text.
- `std.sys.Clock` is the clock service. `std.time.wall_ns` uses it to read wall-clock time in nanoseconds.

These are requirements on the function's environment, not extra arguments that we pass to `save_note`. Its callers still supply only `path` and `text`. The signature tells the compiler that the body must have authority for both services; a root will choose their implementations later.

The `fails` row serves a different purpose. Writing a file can fail with `std.sys.IoError`, and `?` propagates that outcome to the caller. Reading the clock through `wall_ns` does not add a declared failure here. A missing file and a missing service provider are therefore different problems: one is a typed runtime outcome, while the other is a wiring problem that prevents the program from being accepted.

Our second helper reads the complete note:

```blood
pub fn load_note(path: str) -> str needs { std.sys.Fs } fails { std.sys.IoError, std.Malformed } {
    std.sys.Fs.read_text(path)?
}
```

This function needs only `Fs`; it doesn't read the clock. `Fs.read_text` can fail with `IoError`, and it also validates the file as UTF-8, which can fail with `std.Malformed`. Both error types remain visible even though the provider will change in tests.

A useful way to read these signatures is:

- `needs` answers **which service operations may this code use?**
- `fails` answers **which typed error outcomes may escape from it?**

Neither clause duplicates the other. A replacement filesystem can make file operations deterministic without making every operation succeed, and a function can declare a failure type without needing any service at all.

## Services define operations; layers implement them

A **service** definition names a set of operations. A **layer** is an implementation that can provide one or more services. We can inspect the standard definitions instead of guessing their syntax or behavior.

For example, the `Clock` service declaration begins with this line:

```blood
pub shareable service std.sys.Clock default std.sys.Clock.Live {
```

The `default` clause names the live layer that an automatically wired `main` can use. We don't need the `shareable` modifier to understand the wiring in this chapter; the important boundary is between the service's operations and a layer that implements them. Service operations are signatures rather than bodies. The excerpt relevant to our timestamp helper is:

```blood
fn wall() -> std.time.Timestamp;
```

`Clock.Fixed` is one layer that implements `Clock`. Its declaration begins:

```blood
pub layer std.sys.Clock.Fixed: std.sys.Clock {
```

The colon identifies the service the layer provides. Within that layer, the `wall` operation has this body:

```blood
fn wall() -> std.time.Timestamp {
    std.time.Timestamp { ns: 0 }
}
```

This implementation returns the Unix epoch, so the fixed layer makes our saved timestamp exactly `0`.

You can inspect these definitions and their documentation with the pinned toolchain:

```sh
blood show std.sys.Clock
blood show std.sys.Clock.Fixed
blood show --docs std.sys.Fs
blood show std.sys.MemFs
```

The same service-and-layer forms are available for application-specific boundaries. We don't need a custom service for this small package, though: `Fs` and `Clock` already express the two dependencies we want to replace.

## Provide live services at the program root

Here is the live entry point:

```blood
pub fn main() fails { std.sys.IoError, std.Malformed } {
    provide { std.sys.Host } {
        save_note("note.txt", "Read the guide")?
        let note = load_note("note.txt")?
        std.sys.Stdio.write_out("$note\n")?
    }
}
```

A `provide` block selects layers for a lexical body. `std.sys.Host` is a roots-only, lazy aggregate of the standard live machine layers. Inside this block, it supplies the live `Fs`, `Clock`, and `Stdio` services used by our three operations. `main` doesn't repeat those services in its own `needs` row because it provides them here. The helpers still declare exactly what each one uses.

This division gives the root and the helpers different jobs:

- Helpers declare service authority with `needs`; they don't choose a live or test implementation.
- A root such as `main` or a test uses `provide` to select implementations for its body.
- The compiler checks that the selected providers satisfy the calls in that body, including calls through helpers.

`Host` is convenient for a program root, but it isn't required. For this program, we could instead put `std.sys.SystemFs`, `std.sys.Clock.Live`, and `std.sys.SystemStdio` in the same `provide` list. Those are the individual live layers for the three services we use. Choosing `Host` keeps a larger application's root short; choosing individual layers makes that root's provider list narrower. Neither choice lets a helper omit its own `needs` declarations.

The standard `Fs`, `Clock`, and `Stdio` services also have defaults that a suitable `main` can build automatically, so a simple `main` with those services in `needs` can run without an explicit `provide`. We'll keep `Host` explicit here to make the live-versus-test comparison visible. In v0.0.22, automatic default construction is limited to layers that need no parameters, failing setup, or layer setup and cleanup steps; tests use `provide` when selecting their implementations.

Let's run the live program:

```sh
blood run
```

One run produced this output:

```text
1798234877473247000:Read the guide
```

Your timestamp will differ because this is the live wall clock. The command also creates or replaces `note.txt` in the package directory. That side effect is appropriate for the live entry point, but it would make a round-trip test depend on the host filesystem and the time at which it happened to run.

## Replace the live layers in tests

A test is another root where we can wire services. Our first test provides two replacement layers:

```blood
test "a saved note round trips with a fixed timestamp" {
    provide { std.sys.MemFs, std.sys.Clock.Fixed } {
        save_note("/note.txt", "Read the guide")?
        assert load_note("/note.txt")? == "0:Read the guide"
    }
}
```

`std.sys.MemFs` provides `Fs` with an in-memory filesystem. The test writes and reads `/note.txt` without creating that file on the host. `Clock.Fixed` supplies the zero timestamp we inspected above. The same `save_note` and `load_note` functions therefore produce an exact, repeatable expectation.

Each `provide` of `MemFs` owns fresh state. The second test checks that directly with two consecutive blocks: the first writes `/note.txt`, while the second observes that the same path is absent. Separate tests also receive separate state when each one has its own `provide`; they don't share a hidden global memory filesystem.

The third test checks that replacement hasn't erased ordinary failures. It reads a missing path and catches the resulting `IoError`, asserting that its `kind` is `.NotFound`. The catch also accounts for `Malformed`, since that is part of `load_note`'s failure row. Mapping either an unexpected successful read or an unexpected error to `IoKind.Invalid` makes the final equality assertion fail rather than silently accepting the wrong outcome.

Here is the complete `main.blood`, including all three tests:

```blood
{{#include ../../examples/notedesk/main.blood}}
```

The tests use `?` just as those in the previous chapter did. An unexpected filesystem or UTF-8 failure ends the test and is reported as a test failure. The test whose purpose is to inspect `NotFound` catches it instead, so that expected outcome becomes an ordinary value to assert.

Run the complete checks:

```sh
blood check
blood lint
blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0
```

These tests are deterministic because every external input to the note helpers is controlled: the filesystem starts empty, the clock returns zero, and the path and text are fixed. We didn't change the functions under test or add a test-only branch to them. Only the root wiring changed.

## Two ways to get `service_wiring`

The compiler checks both sides of this arrangement. First, let's leave the root providers in place and remove only `std.sys.Clock` from `save_note`'s signature:

```blood
pub fn save_note(path: str, text: str) needs { std.sys.Fs } fails { std.sys.IoError } {
```

Run `blood check`. This diagnostic is abridged to the refusal and error count, omitting the source frame and hint:

```text
[check] rejected service_wiring: this call needs `std.sys.Clock`, which the enclosing definition does not hold — write `needs { std.sys.Clock }` on it, or provide it at the root (notedesk.save_note) at main.blood:4:20 (expr 1)
error: 1 definition(s) refused
```

The diagnostic points to `std.time.wall_ns()`. A provider at the root doesn't let us hide this operation from the helper's signature, so restore `std.sys.Clock` to its `needs` row.

Now make the opposite mistake. Keep the corrected helper, but in the first test change its provider list to only the filesystem:

```blood
provide { std.sys.MemFs } {
```

Run `blood check` again. This time the refusal names the test root. The output is also abridged, omitting the source frame and hint:

```text
[check] rejected service_wiring: this call needs `std.sys.Clock`, which the enclosing definition does not hold — write `needs { std.sys.Clock }` on it, or provide it at the root (notedesk.a saved note round trips with a fixed timestamp) at main.blood:22:9 (expr 4)
error: 1 definition(s) refused
```

The helper honestly declares its dependency, but this root hasn't supplied it. Restore `std.sys.Clock.Fixed` to the provider list and run `blood check` and `blood test` again to confirm that the package is back to three passing tests.

A related diagnostic, `missing_provider`, applies to dependencies between layers. If a selected layer itself declares `needs { S }`, either provide a layer for `S` in the same `provide` block or declare and satisfy that need one level out. Blood resolves the dependencies within one `provide`; we don't need to nest blocks merely to control their initialization order. Our flat `MemFs` and `Clock.Fixed` selections don't add this extra case, but it's useful to distinguish the two messages:

- `service_wiring` means a call's service authority or a body's selected provider is missing.
- `missing_provider` means a layer's own service dependency hasn't been wired.

In both cases, adding a `fails` row would not help. These are compile-time wiring errors, not recoverable I/O failures.

## Keep the capability boundary honest

Services give us a practical boundary between a decision and the environment in which it executes. The note helpers own the format and the sequence of saving and loading. The roots own the choice of filesystem and clock. That boundary is useful only if we remember what it does and doesn't establish:

- `needs { std.sys.Fs }` grants authority over the filesystem service, not just the one method a function currently calls. Use the service that matches the actual dependency.
- A broad provider such as `Host` doesn't remove the helpers' declarations. Their signatures remain the local inventory of service authority.
- `MemFs` and `Clock.Fixed` replace behavior, not the note logic. They make these tests independent of host files and the current time.
- Passing these tests doesn't establish host-specific durability, permissions, path behavior, or real timing. `MemFs` is not the machine's filesystem, and the fixed clock doesn't wait.
- Replacement layers can still produce typed failures. Decide whether each failure should propagate, be caught, or become an expected assertion just as you would with live providers.

This is enough wiring for many small programs and tests. Declare services close to the operations that use them, provide implementations at a root, and use focused replacements when a test needs controlled state. More elaborate layers can carry state or depend on other layers, but the basic mental model remains the same: `needs` declares authority, `provide` selects implementations, and `fails` describes outcomes.

## Exercises

1. Replace the `Host` layer in `main` with `std.sys.SystemFs`, `std.sys.Clock.Live`, and `std.sys.SystemStdio`. Predict the output, then run the program. Restore `Host` afterward.
2. In the round-trip test, replace `std.sys.Clock.Fixed` with `std.sys.Clock.Test`. Confirm that a fresh test clock also begins at zero, then use `blood show --docs std.sys.Clock.Test` to investigate how it can be advanced.
3. Change the round-trip test's expected timestamp from `0` to `1` and run only that test. Observe the equality failure, then restore the expectation.
4. Replace `std.sys.MemFs` in the missing-note test with `std.sys.Fs.Empty`. Predict whether the missing-path assertion still holds, and check it. Why wouldn't `std.sys.Fs.Empty` be a suitable replacement for the round-trip test?
