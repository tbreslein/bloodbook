# Getting Started

Let's install Blood and create a small project together. By the end of this chapter, we'll have checked, tested, run, inspected, and modified that project. We'll also make a test fail on purpose so we can see how Blood helps us find the mistake.

We'll use **Blood v0.0.30** throughout. Blood is early pre-alpha, and its language and tools can change without backward compatibility, so using the same version will make the examples much easier to follow.

## Installation

Blood v0.0.30 supports macOS 15 or newer on Apple Silicon and Linux on x86-64 or arm64. On macOS, install the Xcode Command Line Tools with Apple Clang 17 or newer, or use Clang 18 or newer. On Linux, you'll need Clang 16 or newer on x86-64 and Clang 18 or newer on arm64. See the [versioned platform requirements](https://github.com/anomalyco/blood/blob/v0.0.30/README.md#get-started) for the CPU and C-library details. Windows support is experimental.

On macOS and Linux, we'll start by downloading the v0.0.30 installer:

```sh
curl -fsSLO https://github.com/anomalyco/blood/raw/v0.0.30/tools/install/install.sh
```

Before running a downloaded script, take a moment to inspect it. Once you're satisfied with what it does, install Blood and put its binaries on your `PATH`:

```sh
sh install.sh --version 0.0.30
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

The installer verifies the release archive's checksum before installing it. The final command should print a version beginning with `blood 0.0.30`.

The `export` applies only to your current terminal. If you want `blood` to be available in future terminals, add that line to your shell's startup configuration as well.

For Windows and other installation methods, follow the [v0.0.30 installation instructions](https://github.com/anomalyco/blood/blob/v0.0.30/README.md#get-started).

## Creating a project

Now that Blood is installed, let's create a package named `hello`:

```sh
blood new hello
cd hello
```

The first command creates a new project. The second moves us into its directory.

We want this project to keep using the same compiler even when a newer Blood release is available. Pin it to our version now:

```sh
blood toolchain use 0.0.30
```

On macOS and Linux, Blood normally prompts before downloading a missing toolchain in an interactive terminal. You can also install it explicitly with `blood toolchain install 0.0.30`.

The generated project has two files we'll work with:

- `package.blood` describes the package and selects its entry point.
- `main.blood` contains the program and its first test.

Blood also creates Git-related files and an `AGENTS.md` with instructions for coding agents. We won't need to change those files in this chapter.

## Reading the first program

Open `package.blood`. After we've pinned the toolchain, it looks like this:

```blood
{{#include ../../examples/getting-started/package.blood}}
```

The `name` and `version` fields describe our package. The `entry` field tells `blood run` to start at the function `main` in the namespace `hello`, and `toolchain` records the compiler version we just selected.

Now open `main.blood`:

```blood
{{#include ../../examples/getting-started/main.blood}}
```

This program is short, but it introduces several ideas that we'll use throughout the book. Let's look at them one at a time.

The first line, `namespace hello`, puts the definitions that follow in the `hello` namespace. This is also the namespace we named in the package's `entry` field.

The `greet` function returns a `str`, Blood's string type:

```blood
pub fn greet() -> str {
    "hello from hello\n"
}
```

The `pub` keyword makes the function public. Its body contains one string expression, which becomes the return value. We don't need to write `return` or end the expression with a semicolon. The `\n` at the end of the string is a newline.

The `main` function is where our program starts:

```blood
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out(greet())?
}
```

Two clauses in its signature describe what this function can do. `needs { std.sys.Stdio }` says that it uses Blood's standard-I/O service. `fails { std.sys.IoError }` says that an I/O error can escape from the function.

The body calls `greet` and passes the resulting string to `std.sys.Stdio.write_out`, which writes it without adding another newline. The `?` at the end propagates an error if the write fails. We'll have much more to say about services and failures later; for now, it's enough to know that the signature tells us about both.

Finally, the generated file includes a test:

```blood
test "greets" {
    assert greet() == "hello from hello\n"
}
```

This test calls `greet` and checks that it returns exactly the text we expect, including the newline.

## Check, test, and run

With the project in place, let's ask Blood to check the whole package:

```sh
blood check
```

```text
ok: check
```

Next, run the test:

```sh
blood test
```

```text
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

The test passed, so let's run the program itself:

```sh
blood run
```

```text
hello from hello
```

These commands have different jobs. During ordinary editing, `blood test` gives us fast feedback by checking selected tests and the code they reach. A test doesn't necessarily reach every function or even `main`, though. Before calling a change finished, we should also run `blood check` and `blood lint`:

```sh
blood check
blood lint
```

```text
ok: check
ok: 0 lint findings
```

## Let a test catch a mistake

Our test passes, but we also want to see what happens when the program's behavior changes unexpectedly. Change only the body of `greet`:

```blood
pub fn greet() -> str {
    "hello from Blood\n"
}
```

We haven't changed the test yet, so it still expects the old greeting. Run `blood test` and see what happens.

The test fails because the two strings are different. Blood prints the newline characters inside them literally; in this abridged output, we've written them as `\n` to make the comparison easier to read:

```text
"hello from Blood\n" != "hello from hello\n"
listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

In this case, the new greeting is what we wanted. The program isn't wrong; the test's expectation is now out of date. Update the assertion to match:

```blood
test "greets" {
    assert greet() == "hello from Blood\n"
}
```

Now `blood test` passes again, and `blood run` prints our new greeting:

```text
hello from Blood
```

We'll use this small cycle throughout the book: make a change, observe the result, and then decide whether the code or our expectation needs to change. A failing test doesn't tell us which side is wrong, but it does give us a useful place to look.

## Inspecting a package

Blood keeps project information in a store. Before using its query commands in a new checkout, we need to bind the checkout to that store:

```sh
blood load .
```

Now we can list the package's definitions and signatures:

```sh
blood map --sig
```

```text
main.blood:
  pub fn hello.greet() -> str
  pub fn hello.main() needs { std.sys.Stdio } fails { std.sys.IoError }
```

To look at one definition more closely, use `blood show`:

```sh
blood show --docs hello.main
```

```text
pub fn hello.main() needs { std.sys.Stdio } fails { std.sys.IoError }
```

These commands become more useful as projects grow. They also let us explore Blood's standard library and installed packages without guessing at names or signatures.

## Built-in guidance

Blood includes compact reference cards that work offline. Try these commands:

```sh
blood guide
blood guide list
blood guide ownership
```

The first prints a minimal project and the core language rules. The second lists the available topics, and the third opens one topic directly.

The cards are compact by design, so they can feel dense when you're just starting out. Use them to check syntax and commands. In this book, we'll spend more time on why the rules matter and how they show up in complete programs.

## The everyday workflow

We now have the basic workflow we'll use for most changes:

1. Edit the code or its tests.
2. Run `blood test` for fast feedback.
3. Use `blood map` or `blood show` when we need to inspect a definition.
4. Run `blood check` and `blood lint` when the change is complete.
5. Run the program with `blood run` to observe its behavior ourselves.

## Exercises

If you'd like to experiment before moving on, try these:

1. Change the greeting again without updating its test. Predict the failure before you run `blood test`.
2. Add a `farewell` function that returns a different string, then write a test for it.
3. Run `blood map --sig` again and find your new function in the output.
4. Read `blood guide testing` and pick one test command or feature to try in the next project.
