# Testing Fundamentals

We've already used tests to check individual language features. In this chapter, we'll look at the testing workflow itself: where tests live, how Blood finds them, how to run only the ones we need, and how to make a failure useful.

We'll build a small scorecard with one inline test and two tests in a sibling test file. The examples use ordinary deterministic tests on the native engine. That's the best place to start: give the function known inputs, assert the intended result, and use the test runner's output to investigate anything unexpected.

## Creating the package

Create a new package and pin it to Blood v0.0.25:

```sh
blood new scorecard
cd scorecard
blood toolchain use 0.0.25
```

The manifest selects `scorecard.main` as the entry point:

```blood
{{#include ../../examples/scorecard/package.blood}}
```

Keep the generated `namespace scorecard` line in `main.blood` and replace the rest of the file with the functions below. We'll add its test in the next section and the sibling test file afterward.

## A function with boundaries worth testing

Our scorecard converts a numeric score to a label. The interesting cases are the boundaries between labels, not just an ordinary value somewhere inside each range:

```blood
pub fn band(score: u64) -> str {
    if score >= 90 {
        "distinction"
    } else if score >= 50 {
        "pass"
    } else {
        "retry"
    }
}
```

A second function parses text from a caller. `std.num.parse_u64` can fail with `std.Malformed` or `std.Overflow`, so `parse_score` declares those failures and propagates them with `?`:

```blood
pub fn parse_score(text: str) -> u64 fails { std.Malformed, std.Overflow } {
    std.num.parse_u64(text)?
}
```

The `main` function parses two known values and prints their bands:

```blood
pub fn main() needs { std.sys.Stdio } fails { std.Malformed, std.Overflow, std.sys.IoError } {
    let high = parse_score("90")?
    let low = parse_score("42")?
    std.sys.Stdio.write_out("$high: ${band(high)}\n")?
    std.sys.Stdio.write_out("$low: ${band(low)}\n")?
}
```

Keeping the band calculation separate from output lets us test its rules directly. We don't need to run `main` or capture its output for each score.

## An inline test and its name

A **test block** contains a name and ordinary Blood code. Put this block at the end of `main.blood`, beside the functions it tests:

```blood
test "band boundaries" {
    assert band(49) == "retry"
    assert band(50) == "pass"
    assert band(89) == "pass"
    assert band(90) == "distinction"
}
```

Each `assert` requires its condition to be true. These four assertions cover both sides of both boundaries: 49 and 50, then 89 and 90. A test containing only `band(50)` and `band(90)` would check the accepted values but not the values immediately below them.

The test's short name is `band boundaries`. Blood qualifies it with the namespace, so its full name is `scorecard.band boundaries`. We'll use that full name for focused runs later.

Here is the complete `main.blood`, including the inline test:

```blood
{{#include ../../examples/scorecard/main.blood}}
```

Run the tests:

```sh
blood test
```

```text
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

Blood discovers the inline test automatically; we didn't register it in the manifest or call it from `main`. After we add the two sibling-file tests below, the same command will select all three.

### An assertion failure shows the differing values

Let's make one boundary deliberately wrong. Change only the first condition in `band`:

```blood
if score >= 91 {
```

Now a score of 90 takes the `pass` branch, while our test still expects `distinction`. Run only this test by using its full name:

```sh
blood test 'scorecard.band boundaries'
```

The following output is abridged to the comparison and summary:

```text
"pass" != "distinction"

listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The command exits with status 1. The left side is the value produced by `band(90)`, and the right side is the expected value. That comparison gives us a concrete place to investigate. The test name identifies the rule, and the differing strings show how the implementation and expectation disagree.

An assertion can't decide which side is wrong. Here we intended 90 to remain the lower boundary for `distinction`, so the implementation is wrong. If the desired rule had changed to 91 instead, we would update the test after checking that decision against the program's requirements.

Restore the original condition before continuing:

```blood
if score >= 90 {
```

Equality assertions are especially informative because Blood can print both values. Other conditions still fail the test, but may not explain as much by themselves. Prefer a direct assertion about the value or rule you care about, and give each test a name that makes its purpose clear.

## Move a group of tests into a sibling file

Inline tests work well for a small check next to a function. As the tests grow, they can obscure the implementation. Blood also discovers files whose names end in `_tests.blood`, so we can keep a larger group beside the source without mixing the two kinds of code.

Create `main_tests.blood` with this complete contents:

```blood
{{#include ../../examples/scorecard/main_tests.blood}}
```

The file repeats `namespace scorecard`. Its tests therefore use `band` and `parse_score` directly and receive the same `scorecard.` prefix in their full names. The `_tests.blood` suffix is what makes this a test file; `main_tests.blood` is the sibling of our `main.blood`.

This organization doesn't make the tests a separate program. They still exercise the package's definitions, and a plain `blood test` discovers both files. Inline tests remain useful for a few local examples. A sibling file is useful when test setup or several related cases would otherwise dominate the source file.

### A test can propagate a failure with `?`

The first sibling test calls `parse_score("90")`, which has a declared failure row, and independently checks the parsed number:

```blood
let score = parse_score("90")?
assert score == 90
```

A test is a root for failure propagation. We don't write a `fails` row on the test block. If `parse_score` succeeds, `?` yields its `u64` and the assertions run. If it fails, `?` ends the test and the runner reports the returned error as a test failure.

This is appropriate when the operation should succeed for the supplied input. We don't want to turn an unexpected parse failure into a default score and then continue as though the test had checked parsing. For a test whose purpose is to inspect an expected error, use `try` or `catch` as in the Failures and Error Handling chapter instead of propagating it.

### Inspect a value with `dbg`

The second sibling test uses `dbg` while checking another parsed value:

```blood
let score = dbg(parse_score("85")?)
assert score == 85
```

`dbg(expr)` evaluates `expr`, prints its value with the source location, and returns that value. We can therefore wrap `parse_score("85")?` without changing the type assigned to `score` or adding a separate temporary variable just for printing.

Passing-test output is normally hidden. Ask to see it and filter to this test with `-k dbg`:

```sh
blood test -k dbg --show-output
```

This output is abridged to the debug line and summary:

```text
main_tests.blood:9: 85

ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

The line and value make this useful when an assertion doesn't provide enough context. We can inspect an intermediate result, then remove the `dbg` call when the investigation is over. It isn't an assertion: printing 85 doesn't check that 85 is correct, so the following assertions still do the actual verification.

## Check the complete example

Our package now has one inline test and two sibling-file tests. Let's check, lint, and test all of them:

```sh
blood check
blood lint
blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=3 executed=2 passed=3 failed=0 skipped=0 refused=0 cached=1
```

These counters follow the chapter's command order. The earlier focused `dbg` run already passed, so Blood reuses that verdict as `cached=1`; it executes the other two tests here. In a fresh package that runs all three tests without that earlier focused run, the summary instead reports `executed=3` with no `cached` field.

Then run the program itself:

```sh
blood run
```

```text
90: distinction
42: retry
```

The tests exercise the calculation and parsing directly. Running `main` separately confirms the complete path from those functions to the program's output.

## Discover and list tests

As a package grows, we may want to see which tests exist before running them. Add `--list`:

```sh
blood test --list
```

```text
query-v2 test scope=workspace
scorecard.band boundaries (depth 0, Direct) native
scorecard.dbg returns the parsed score (depth 0, Direct) native
scorecard.valid scores propagate through the test (depth 0, Direct) native
ok listed=3 picked=3 executed=0 passed=0 failed=0 skipped=0 refused=0
```

The listing gives us the full names to use in focused commands. It also shows that these tests use the native engine. `listed=3` counts the printed tests, and `picked=3` says they match the current selection. `executed=0` is intentional: `--list` only discovers and selects; it doesn't run the tests.

Without `--list`, `listed=0` simply means we didn't ask for this inventory. It doesn't mean that no tests were found. The `picked`, `executed`, and result counters describe that part of the run.

### Filter by name

The `-k` option selects tests whose full names contain the given text:

```sh
blood test -k band --list
```

```text
query-v2 test scope=workspace
scorecard.band boundaries (depth 0, Direct) native
ok listed=1 picked=1 executed=0 passed=0 failed=0 skipped=0 refused=0
```

Remove `--list` to execute that selection. For an exact full-name filter, add `--exact`:

```sh
blood test -k 'scorecard.band boundaries' --exact
```

```text
ok listed=0 picked=1 executed=0 passed=1 failed=0 skipped=0 refused=0 cached=1
```

The complete run already passed this unchanged test, so this focused run reuses its verdict. We'll look at those counters again below.

We can also pass the full test name as a target, as we did for the intentional failure:

```sh
blood test 'scorecard.band boundaries'
```

That form is convenient when copying the `rerun:` command from a failure. Quote the name because it contains spaces.

### Select a source or test file

A target can also be a file. These commands have different scopes:

```sh
blood test main.blood --list
blood test main_tests.blood --list
```

The first selects the inline test in `main.blood` and the two tests in its sibling `main_tests.blood`. More generally, a non-test file target selects its sibling tests and tests in direct callers, so a change to an implementation can be checked through code that reaches it.

The second selects only the two tests defined in `main_tests.blood`. Use a file target when that is the scope you mean, a name filter when you want matching cases across the package, and no target when you want the whole workspace's tests.

## A filter with no matches is an error

A typo in a filter shouldn't look like a successful test run. Try a name that doesn't occur in any full test name:

```sh
blood test -k absent
echo $?
```

```text
query-v2 test scope=workspace
refused absent: no matching tests
listed=0 picked=0 executed=0 passed=0 failed=0 skipped=0 refused=1
2
```

No test ran, and the command exits with status 2 rather than 0. The `refused=1` counter records the selection problem. This distinction matters in scripts: an empty selection is not evidence that the program passed its tests.

Check the filter spelling or use `blood test --list` to find the intended full name. If you meant to select a file, check that its name and path are correct too.

## Focused runs and cached verdicts

Blood reuses passing test verdicts when the selected test and the code it depends on haven't changed. The exact-filter run above demonstrated this: `cached=1` says that Blood reused the passing verdict, while `executed=0` distinguishes it from a fresh execution. The test still counts as picked and passed.

A fresh focused run reports `executed=1` with no `cached` field; an immediate unchanged rerun can reuse that new verdict. After changing `band` or its test, the next focused run executes it again, as our intentional boundary failure did.

This makes a focused test useful during an edit: select the relevant behavior, read the fresh failure or passing result, and avoid repeatedly executing unchanged work. A cached result is only as meaningful as the test itself; it doesn't add coverage for a case we never wrote.

## Why `check` and `lint` are still finish gates

A focused test checks the selected tests and the code they reach. It doesn't necessarily check every definition in the package. To see why that matters, temporarily add this unused helper to `main.blood`:

```blood
pub fn unvalidated_helper() -> u64 {
    std.num.parse_u64("not a number")?
}
```

The helper propagates failures without declaring them. Nevertheless, our band test doesn't call it, so the focused test still passes. In the chapter's accumulated state, the earlier band runs have already cached that verdict:

```sh
blood test 'scorecard.band boundaries'
```

```text
ok listed=0 picked=1 executed=0 passed=1 failed=0 skipped=0 refused=0 cached=1
```

A fresh selection could execute the test instead of reusing it, but the helper still isn't checked by this selection.

Now check the whole package:

```sh
blood check
```

This diagnostic is abridged to the first refusal and final error count:

```text
[check] rejected unhandled_failure: `std.Overflow` is not handled here — add `std.Overflow` to this function's `fails { ... }` clause ...
error: 1 definition(s) refused
```

Remove `unvalidated_helper` after observing the refusal, then run `blood check` and `blood test` to confirm that the package is back to three passing tests. The experiment isn't a reason to avoid focused tests; it's a reminder of their scope. Fast feedback and a complete check answer different questions.

Use this division of labor:

- `blood test` executes selected behavior and incrementally reuses unchanged passing verdicts.
- `blood check` checks the whole package, including definitions no selected test reaches and the `main` entry point.
- `blood lint` checks for lint findings across the package, which are separate from whether assertions pass.

Run focused tests while investigating, then run `blood check`, `blood lint`, and the appropriate full test selection before calling the change finished. If program output matters, run the program as well; passing unit tests don't observe behavior they never call.

## Where to go next

The native tests in this chapter use fixed inputs and deterministic expectations. That's enough for many ordinary functions, and it keeps failures straightforward to reproduce.

Later chapters introduce services and replacement implementations for tests that need controlled effects. The verification chapters introduce generated inputs, seeds, fuzzing, VM execution, and model checking for behaviors that need broader exploration. Those tools build on the same basics used here: select a test, make its expectation clear, and preserve enough output to understand a failure.

## Exercises

1. Add an inline test named `single-digit scores retry` with assertions for 0 and 9. Use `blood test --list` to find its full name, then run only that test.
2. Move the inline `band boundaries` test into `main_tests.blood`. Predict the counts from `blood test main.blood --list` and `blood test main_tests.blood --list`, then check them. Keep whichever organization makes the package easier for you to read.
3. Change `parse_score("90")?` in the propagation test to `parse_score("ninety")?`. Run that test and observe how a propagated failure differs from an equality mismatch. Restore the valid input.
4. Wrap `parse_score("90")?` in `dbg` in the propagation test and run it with and without `--show-output`. Then remove the debug call and confirm that the assertion still tests the same behavior.
