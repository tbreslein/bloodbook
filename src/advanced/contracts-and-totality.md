# Contracts and Totality

A type describes which values may flow through a program. A contract describes what must be true at a particular call boundary: what the caller must establish before a function runs, and what the function promises about its result. Blood checks these clauses at runtime, but it also restricts what can appear in them. That restriction—**totality**—keeps a contract check from introducing hidden effects, failures, or a computation the compiler cannot show will finish.

We'll use a small slot allocator with three valid slots, `0`, `1`, and `2`. Its example combines a refined type, single and multiple `requires`/`ensures` clauses, read-only clause restrictions, normal-return and failure paths, deliberate contract failures, and generic equality and ordering contracts whose concrete implementations decide whether specialization can proceed.

## A value invariant and a call contract

The example package is pinned to Blood v0.0.30:

```blood
{{#include ../../examples/contracts-and-totality/package.blood}}
```

Its refined type states the invariant for every valid slot:

```blood
pub type Slot = u64 where self < 3
```

`Slot` is a `u64` whose value is always below 3. `Slot.check(n)` validates runtime input and returns `Option<Slot>`: `.Some` for `0`, `1`, or `2`, and `.None` for `3` and above. Direct construction also enforces the rule and traps if it is violated, so `.check` is the recoverable boundary for untrusted input.

A contract is narrower than a type's invariant. A value can be a perfectly valid `Slot` and still fail a particular function's precondition. The transition function makes that distinction explicit:

```blood
pub fn next_slot(slot: u64) -> u64 requires slot < 2 ensures { r => r == slot + 1 } {
    slot + 1
}
```

`next_slot` takes and returns raw `u64` slot numbers rather than requiring `Slot` in its signature. Widening a `Slot` to its base `u64` is allowed. Slot `2` satisfies `Slot`'s `< 3` invariant, but it has no successor that would remain within the type's range. `requires slot < 2` is the caller's obligation, and `next_slot` refuses `2` at the boundary. `ensures { r => r == slot + 1 }` names the result `r` and promises its relationship to the argument. The `requires` check runs before the body; for a normal return, Blood saves the result and checks the `ensures` predicate against that saved `r`.

The passing tests exercise both valid inputs and the refinement boundary:

```blood
assert next_slot(0) == 1
assert next_slot(1) == 2

assert Slot.check(0).is_some()
assert Slot.check(2).is_some()
assert Slot.check(3).is_none()
```

Because the function accepts and returns plain `u64`, callers cannot assume its result is a refined `Slot`; its contract describes this transition, while `Slot` owns the general value invariant. The two tools do not substitute for one another.

## Seeing a contract fail

Both clauses are checked when the program runs. `requires_main` parses the literal `"2"` with `std.num.parse_u64` at runtime, so the compiler cannot reject the argument statically:

```blood
pub fn requires_main() {
    let slot = std.num.parse_u64("2") ?? 0
    let _ = next_slot(slot)
}
```

From the repository root, run it from the example package:

```sh
cd examples/contracts-and-totality
blood run contractlab.requires_main
```

This output is abridged to the blame and trap lines:

```text
blood blame: caller contractlab:contractlab.requires_main (expr 6)
blood trap: requires_violation in contractlab:contractlab.next_slot at main.blood:5
```

The process exits with status **101**. The `blood blame` line names the caller and expression; the `blood trap` line names the definition and source line whose `requires` failed. The body of `next_slot` never runs.

A postcondition catches a different mistake. `skipped_slot` has no precondition, but its body violates its postcondition by returning `slot + 2`:

```blood
// Kept as a separate entry point's deliberate postcondition bug.
pub fn skipped_slot(slot: u64) -> u64 ensures { r => r == slot + 1 } {
    slot + 2
}
```

`ensures_main` passes `1`, so the result is `3` rather than the promised `2`:

```blood
pub fn ensures_main() {
    let slot = std.num.parse_u64("1") ?? 0
    let _ = skipped_slot(slot)
}
```

```sh
blood run contractlab.ensures_main
```

This output is abridged to the blame and trap lines:

```text
blood blame: callee contractlab:contractlab.skipped_slot (expr 0)
blood trap: ensures_violation in contractlab:contractlab.skipped_slot at main.blood:10
```

This exits with status **101** as well. The body's result was computed, and then the postcondition rejected it.

These are traps, not declared failures. A `fails` row gives callers an error value they can propagate with `?` or handle with `catch`; a broken contract cannot be caught that way. When invalid input comes from outside the program, validate it before the call with a checked constructor such as `Slot.check` and report the invalid case through the normal failure model.

### Several clauses and failure paths

A function may write several `requires` and `ensures` clauses. The example's private `bounded_slot` combines a helper precondition, a direct bound, and two result conditions:

```blood
priv fn in_small_slots(slot: u64) -> bool {
    let found = false
    for i in 0..10 {
        if i == slot {
            found = true
        }
    }
    found
}

priv fn bounded_slot(slot: u64) -> u64 requires in_small_slots(slot) requires slot < 5 ensures { r => r == slot } ensures { r => r <= 4 } {
    slot
}
```

Both entry conditions must hold, and both result conditions are checked against the returned value. The helper `in_small_slots` is allowed in a contract because the totality analysis can show it terminates and is pure: it reads `slot`, uses local state, and runs a bounded `for` loop without changing the loop bounds. That is different from writing a loop or assignment directly in a contract clause, as the next section shows.

A postcondition describes **normal returns**, not declared failures. This private function always exits through `fail` and declares a postcondition it never satisfies on a normal return:

```blood
@derive(Copy)
pub struct SlotFailure {
    code: u64,
}

priv fn failing_slot(slot: u64) -> u64 fails { SlotFailure } ensures { r => r == 99 } {
    fail SlotFailure { code: slot }
}
```

The test `a failed call skips the postcondition` calls `try failing_slot(7)`, checks that the result is an error, and passes. No `ensures_violation` fires because no result `r` is returned. If a caller needs a guarantee about an error path, encode that in the error type or validate the failure value in the caller; do not rely on an `ensures` clause to inspect a failure.

### Contract clauses are read-only

The clause itself is deliberately a small read-only expression. A `requires` or `ensures` clause cannot contain an assignment, loop, closure, `assert`, `defer`, `fail`, `?`, move, or mutating call. Trying to hide state updates in a clause is refused as an unsupported contract construct:

```blood
pub fn mutated_rule(x: u64) -> u64 requires ({ let y = x; y = y + 1; y > 0 }) {
    x
}
```

Run `blood check` with that definition added to a copy of the package. The diagnostic is abridged to the refusal:

```text
[check] unsupported construct: requires: a `requires` or `ensures` rule only reads: it moves nothing, allows only integer-to-integer casts, and has no closure, loop, assignment, `mut`, `return`, `fail`, `?`, `defer`, `assert`, `.clone()`, new string or enum value built like `.Some(3)` ...
```

Calls from a clause must borrow their arguments and have no `needs` or `fails` row. A helper with a local variable and a bounded loop, such as `in_small_slots`, is still eligible; the restriction is on the predicate's purity and effects, not on using ordinary local computation inside a total helper. Failure to establish termination or an unsupported operation reaches the separate `totality_violation` diagnostic described below.

### When the violation is already known

Some constant violations never reach runtime. Temporarily append this test to `main.blood`:

```blood
test "literal precondition" {
    let _ = next_slot(3)
}
```

Run `blood check`. This diagnostic is abridged to the refusal and the source line:

```text
[check] rejected contract_violation_static: the arguments here always break a `requires` of the function called ...
    let _ = next_slot(3)
error: 1 definition(s) refused
```

The compiler can see that the literal argument breaks `next_slot`'s precondition, so it refuses the definition before producing a binary. Remove the temporary test before continuing. Static detection is an additional early warning for visible constants; it does not replace the runtime checks for values computed from input.

## Generic contracts defer the totality proof

Here is a contract on a generic equality operation:

```blood
pub fn matching_key<K: Eq>(a: K, b: K) -> u64 requires a == b ensures { r => r == 1 } {
    1
}
```

`matching_key` works for any type that implements `Eq`. The contract uses `==`, which dispatches to that trait's `eq` method; it isn't a built-in comparison that works on arbitrary bytes. Ordering uses the same dispatch pattern through `Ord`:

```blood
priv fn increasing_key<K: Ord>(a: K, b: K) -> u64 requires a < b ensures { r => r == 1 } {
    1
}
```

Our total concrete key is a small derived type. It derives both equality and ordering, so the same type can instantiate either contract:

```blood
@derive(Copy, Eq, Ord)
pub struct Key {
    id: u64,
}
```

The tests call `matching_key` with both `u64` and `Key`, and call `increasing_key` with an ordered pair of `u64` values and keys. In both cases the concrete equality and ordering operations are simple and deterministic, so the contracts can be checked safely.

At the generic definition itself, `blood check` only reads `Eq`'s signature. It doesn't yet know which concrete `Eq` implementation a caller will choose. A generic definition can therefore pass `blood check` even when some future specialization is unsuitable.

The example makes that distinction visible with a deliberately non-total implementation:

```blood
@derive(Copy)
pub struct StalledKey {
    id: u64,
}

impl Eq for StalledKey {
    fn eq(a: StalledKey, b: StalledKey) -> bool {
        StalledKey.eq(a, b)
    }
}

// Kept as a separate entry point's deliberate non-total specialization.
pub fn totality_main() {
    let _ = matching_key(StalledKey { id: 7 }, StalledKey { id: 7 })
}
```

`StalledKey.eq` calls itself with no base case. The generic definition still passes `blood check`, and the ordinary tests still pass because none of them use `StalledKey`. The specialization is refused when we try to run the entry that selects it:

```sh
blood run contractlab.totality_main
```

This output is abridged to the refusal and its source line; it exits with status **1**:

```text
[access] rejected totality_violation: a `requires`, `ensures` or `where` rule may only call functions the compiler can show always return ...
14 | pub fn matching_key<K: Eq>(a: K, b: K) -> u64 requires a == b ensures { r => r == 1 } {
error: 1 definition(s) refused
```

Building `contractlab.totality_main` refuses it for the same reason. The compiler does not run `StalledKey.eq` to discover the loop; it analyzes the concrete call graph and looks for a totality certificate. It cannot produce one for a self-recursive equality method, so it refuses to check the contract with it. A contract using `a < b` on `K: Ord` needs proofs for both concrete `cmp` and `unordered` operations. `scripts/check.sh` also keeps a specialization probe whose `cmp` returns `Ordering.Equal` but whose `unordered` recurses; that probe still refuses the contract, showing that a total `cmp` alone is not enough.

Totality applies to helper functions called from a contract as well. A clause's predicate must be pure, read-only, free of declared failures and service requirements, and shown to terminate. Inline integer comparisons and arithmetic qualify; a helper qualifies when the checker can prove the same properties for its body. Ordinary local computation and bounded loops inside a helper can qualify, as `in_small_slots` does, while recursion, `assert`, closures, unsupported calls such as `contains`, or other operations the proof cannot account for are refused. The compiler's totality diagnostic lists common reasons. This is a purity-and-termination restriction, not a static proof that the predicate's mathematical claim is true for every input.

## Complete example and observed output

Here is the complete `main.blood`, including the five passing tests and the three deliberate failure entry points:

```blood
{{#include ../../examples/contracts-and-totality/main.blood}}
```

From the repository root, run the ordinary checks and the default program in the example directory:

```sh
cd examples/contracts-and-totality
blood check
blood lint
blood test
blood run
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0
next slot: 2
matching keys: 1
slot 3: rejected
```

The default `main` takes valid transitions, a total `Key` equality, and a rejected runtime slot. The five tests cover the slot transition, the refinement boundary, generic equality and ordering, a failed call skipping its postcondition, and multiple clauses calling a total helper. The three additional entry points stay out of the main path: `requires_main` and `ensures_main` demonstrate runtime contract traps, while `totality_main` demonstrates a specialization refused before runtime. `scripts/check.sh` runs them on a fresh copy and pins their statuses and diagnostics.

## What is and is not proved

Three boundaries are worth keeping separate:

| Tool | What it establishes |
| --- | --- |
| `type Slot = u64 where self < 3` | Every value of that type satisfies the rule; `.check` validates runtime input. |
| `requires` / `ensures` | A particular call's precondition and its normal result's relation to the inputs. `ensures` does not describe failure exits. |
| Totality analysis | Contract clauses and helpers have no unproved effects, failures, or non-terminating calls. |

A definition that passes `blood check` does not thereby prove that arbitrary callers satisfy its `requires`; a runtime violation is still possible and traps. It also does not prove the postcondition holds for all future implementations—`ensures` is checked against each normal result. For generic contracts, the concrete proof is deferred until a build, run, or test selects the type arguments. Static contract rejection is a useful early path for visible constants such as `next_slot(3)`, not a general theorem prover. Keep contract expressions small and total so they remain checkable without turning them into a second program.

The checks in this chapter come from the pinned [language guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/guide/language.md), [traps guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/guide/traps.md), and the compiler's [contract rules](https://github.com/anomalyco/blood/blob/v0.0.30/compiler/check/contracts/requires.blood), [contract tests](https://github.com/anomalyco/blood/blob/v0.0.30/compiler/check/requires_tests.blood), [totality checks](https://github.com/anomalyco/blood/blob/v0.0.30/compiler/check/cfg_passes.blood), and [totality tests](https://github.com/anomalyco/blood/blob/v0.0.30/compiler/check/cfg_passes_tests.blood). For another pinned toolchain, inspect the corresponding live guidance:

```sh
blood guide language
blood guide traps
```

## Exercises

1. Append the `literal precondition` test from earlier and confirm the static refusal. Then replace `next_slot(3)` with a runtime-parsed value equal to `3` and explain why the static refusal disappears while the runtime trap remains.
2. Make `StalledKey.eq` total by comparing `a.id == b.id`. Predict which commands change their result: `blood check` and `blood test` should keep passing, while only `blood run contractlab.totality_main` changes from refusal to success. Then run `blood check`, `blood test`, and `blood run contractlab.totality_main` to verify.
3. Replace `requires slot < 2` in `next_slot` with a contract helper that builds a `Vec<u64>` of allowed slots and calls `.contains(slot)`. Which diagnostic does `blood check` produce, and how can the helper be rewritten using a total integer comparison?
4. Add a second call to `next_slot` in `ensures_main` with a valid argument after the failing `skipped_slot` call. Does the earlier trap prevent the second call from running?
5. Change `bounded_slot`'s second postcondition to `r <= 3` and call it with `4`. Which postcondition is violated, and which trap name appears? Restore the original clause afterward.
