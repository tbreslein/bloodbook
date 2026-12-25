# Getting Started

This chapter takes you from a Blood installation to a small project that you can run, test, inspect, and modify. The examples were tested with **Blood v0.0.22**.

Blood is early pre-alpha. Its language and tools can change without backward compatibility, so the version number matters when following examples.

## Installation

Blood v0.0.22 supports macOS 15 or newer on Apple Silicon and Linux on x86-64 or arm64. Linux installations need Clang 16 or newer; see the [versioned platform requirements](https://github.com/anomalyco/blood/blob/v0.0.22/README.md#get-started) for CPU and C-library details. Windows support is experimental.

On macOS and Linux, download the v0.0.22 installer and inspect it before running it:

```sh
curl -fsSLO https://github.com/anomalyco/blood/raw/v0.0.22/tools/install/install.sh
```

Once you are satisfied with its contents, install exactly v0.0.22:

```sh
sh install.sh --version 0.0.22
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

The final command should begin with `blood 0.0.22`. The installer verifies the release archive's checksum before installing it.

The `export` applies only to the current terminal. Add it to your shell's startup configuration if you want `blood` on your `PATH` in future terminals.

For Windows and alternative installation methods, follow the [v0.0.22 installation instructions](https://github.com/anomalyco/blood/blob/v0.0.22/README.md#get-started).

## Creating a project

Create a package named `hello` and enter its directory:

```sh
blood new hello
cd hello
```

This book uses Blood v0.0.22. Pin the project to that version so future Blood releases do not silently change the examples:

```sh
blood toolchain use 0.0.22
```

If that toolchain is not installed, Blood downloads it when needed unless automatic downloads have been disabled. You can also install it explicitly with `blood toolchain install 0.0.22`.

The generated project contains two important files:

- `package.blood` describes the package and selects its entry point.
- `main.blood` contains the program and its first test.

It also creates Git-related files and an `AGENTS.md` with instructions for coding agents.

## Reading the first program

After pinning the toolchain, `package.blood` looks like this:

```blood
{{#include ../../examples/getting-started/package.blood}}
```

The `entry` field tells `blood run` to start at the function `main` in the namespace `hello`. The `toolchain` field records the compiler version this package expects.

Open `main.blood`:

```blood
{{#include ../../examples/getting-started/main.blood}}
```

There is already quite a lot of Blood in these few lines:

- `namespace hello` puts the following definitions in the `hello` namespace.
- `pub fn greet() -> str` declares a public function returning a string. The final expression is returned without a `return` keyword or semicolon.
- `main` is the program's entry point.
- `needs { std.sys.Stdio }` says that `main` uses Blood's standard-I/O service.
- `fails { std.sys.IoError }` says that an I/O failure can escape from `main`.
- `std.sys.Stdio.write_out(greet())` writes the greeting without adding another newline.
- `?` propagates an I/O failure instead of ignoring it.
- `test "greets"` defines a test, and `assert` checks its expected behavior.

Later chapters explain failures, services, ownership, and tests in detail. For now, the important idea is that the signatures describe some of the function's requirements and possible outcomes.

## Check, test, and run

Ask Blood to check the whole package:

```sh
blood check
```

```text
ok: check
```

Run its tests:

```sh
blood test
```

```text
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

Then run the program:

```sh
blood run
```

```text
hello from hello
```

During ordinary editing, `blood test` is the fastest feedback loop because it checks the selected tests and the code they reach. A test does not necessarily reach every function or the program's `main`, so use `blood check` and `blood lint` before considering a change finished:

```sh
blood check
blood lint
```

```text
ok: check
ok: 0 lint findings
```

## Let a test catch a mistake

Change only the body of `greet`:

```blood
pub fn greet() -> str {
    "hello from Blood\n"
}
```

Run `blood test` again. The test now fails because the program and its test disagree. Blood prints the newline characters inside the strings literally; in this abridged output we show them as `\n` to make the difference easier to read:

```text
"hello from Blood\n" != "hello from hello\n"
listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The test's expectation is still the old greeting. Update it as well:

```blood
test "greets" {
    assert greet() == "hello from Blood\n"
}
```

Now `blood test` passes, and `blood run` prints:

```text
hello from Blood
```

This small cycle—change behavior, observe a precise failure, and update either the code or the expectation—is the basic workflow used throughout the book.

## Inspecting a package

Blood keeps project information in a store. Bind a new checkout to its store before using the query commands:

```sh
blood load .
```

You can then list the package's definitions and signatures:

```sh
blood map --sig
```

```text
main.blood:
  pub fn greet() -> str
  pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError }
```

To inspect one definition, use `blood show`:

```sh
blood show --docs hello.main
```

```text
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError }
```

These commands become more useful as a project grows. They also let you explore Blood's standard library and installed packages without guessing at names or signatures.

## Built-in guidance

The compiler includes compact reference cards that work offline:

```sh
blood guide
blood guide list
blood guide ownership
```

The first command prints a minimal project and the core language rules. The second lists every available topic. The third opens one topic directly.

These cards are deliberately dense. Use them to check current syntax and commands; this book will spend more time on the reasons behind the rules and on complete examples.

## The everyday workflow

For most changes in this book, the loop is:

1. Edit the code or its tests.
2. Run `blood test` for fast feedback.
3. Inspect definitions with `blood map` or `blood show` when needed.
4. Run `blood check` and `blood lint` when the change is complete.
5. Use `blood run` to observe the program itself.

## Exercises

1. Change the greeting again without updating its test. Predict the failure before running `blood test`.
2. Add a `farewell` function returning a different string, then write a test for it.
3. Run `blood map --sig` again and find your new function in the output.
4. Run `blood guide testing` and identify one test command or feature to try in the next project.
