# Generics, Traits, and Refinement Types

The note store in the previous chapter let us replace services without changing its saving and loading logic. This chapter is about two other ways to make code precise and reusable. **Generics** let one definition work with different types, while **traits** state the operations those types must provide. **Refinement types** then let a type carry a rule that every one of its values must satisfy.

We'll build a small quality desk for percentage readings. It will compare two readings, keep an identifier beside each value, and count the readings that meet an acceptance policy. A reading below 60 needs review, but a reading above 100 is something else entirely: it isn't a valid percentage. Separating those cases will lead us naturally from ordinary Boolean checks to a refined `Percent` type.

## Creating the package

Create a package named `qualitydesk` and pin it to Blood v0.0.28:

```sh
blood new qualitydesk
cd qualitydesk
blood toolchain use 0.0.28
```

The manifest selects `qualitydesk.main` as the entry point:

```blood
{{#include ../../examples/qualitydesk/package.blood}}
```

Keep the generated `namespace qualitydesk` line. We'll replace the rest of `main.blood` as we build the example; the complete file appears later in the chapter.

## One function for ordered values

Our first operation returns the larger of two values. We could write one version for unsigned integers and another for every ordered type we add later, but the decision is the same in each case. A generic function makes the varying type a parameter:

```blood
pub fn larger<T: Ord>(move a: T, move b: T) -> T {
    if a >= b {
        a
    } else {
        b
    }
}
```

The `<T>` introduces a **type parameter**. Both arguments have type `T`, and the result has that same type. We can't use two unrelated types here, such as a `u64` and a string, because they wouldn't give `T` one consistent value.

The `: Ord` is a **trait bound**. It says that this function accepts only types that implement `Ord`, Blood's ordering trait. The body needs that promise for `>=`: an unconstrained `T` could be a value with no meaningful ordering. The bound belongs in the signature because it's part of what callers and the compiler need to know about this function.

The `move` modes serve a different purpose. `larger` returns one of its inputs as an owned `T`, so a read borrow isn't enough. It takes both inputs, returns one, and drops the other. Our integer and percentage values are `Copy`, so the calls below can use ordinary argument syntax and keep using their original bindings afterward. For a non-`Copy` owner, the call would need explicit `move` arguments just as in the ownership chapter.

Here is inference at work:

```blood
assert larger(3u64, 2u64) == 3
```

The first argument fixes `T` as `u64`, the second agrees, and the assertion receives a `u64`. We don't need to write `larger<u64>(3, 2)`. When the arguments and expected result already determine the type, leaving out explicit type arguments is the usual style.

### Why `Discard` is already part of this signature

Blood also gives an unmarked type parameter on a function, trait, or `impl` an implicit `Discard` bound. A `Discard` value may be dropped when its scope ends. That is exactly what `larger` does with the input it doesn't return, so the default fits this function.

The spelling `<T: ?Discard>` relaxes that implicit requirement for generic code designed to handle linear resources. Such code must account for consuming those values correctly. That's a separate ownership topic; the everyday values in this chapter all support `Discard`, so we don't need `?Discard` here. `Discard` is structural and has no methods to implement ourselves.

## Keep the identifier beside any reading value

Comparing values is useful, but our quality desk also needs to know which sensor supplied each one. The identifier rule doesn't depend on whether the reading is an integer, a refined percentage, or another kind of measurement. A generic struct can express that relationship:

```blood
@derive(Copy, Eq)
pub struct Reading<T> {
    id: u64,
    value: T,
}
```

`Reading<T>` has one ordinary `u64` field and one field of the caller's chosen type. We'll keep these raw integer readings in the final package, so the starting version remains executable alongside the refined one:

```blood
let raw_readings: Vec<Reading<u64>> = [
    Reading { id: 1, value: 40 },
    Reading { id: 2, value: 85 },
    Reading { id: 3, value: 120 },
]
```

The vector annotation selects `u64` for `T`, so all three `value` fields receive that type. Inside each constructor, the expected field type also lets Blood infer the struct's type argument. This is a useful generic data type because the identifier and value genuinely belong together; we haven't added a type parameter merely to demonstrate the syntax.

The `@derive(Copy, Eq)` line asks Blood to generate copying and equality implementations, just as it did for earlier structs. Our tests will compare two `Reading<Percent>` values after `Percent` has equality. Copying and equality still depend on what the concrete fields support; the annotation doesn't make an arbitrary field acquire those capabilities.

There is one small difference from generic function headers. A plain `<T>` on a `struct`, `enum`, or refined `type` has **no implicit `Discard` bound**. The definition can therefore describe storage without deciding that every possible `T` may simply be dropped. You can write `<T: Discard>` on a data type when that restriction is part of its intended contract. Operations on the data can declare their own, more specific requirements instead.

## Describe the acceptance policy with a trait

Now suppose every reading at least 60 and at most 100 is acceptable. We could put that condition directly in a counting loop, but then the loop would know both how to traverse readings and the details of one acceptance policy. A small trait separates those decisions:

```blood
pub trait Acceptable {
    fn acceptable(value: Self) -> bool;
}
```

A trait contains operation signatures. `Self` means the type implementing the trait, so an implementation for `u64` receives a `u64`, while an implementation for another type receives that type. The semicolon after `acceptable` marks this as a required operation rather than a body.

For raw integer readings, the implementation is:

```blood
impl Acceptable for u64 {
    fn acceptable(value: u64) -> bool {
        value >= 60 && value <= 100
    }
}
```

The `impl ... for ...` header connects the trait to one concrete type. Its method supplies the body that the trait declaration omitted.

We can now count acceptable values without knowing their concrete type:

```blood
pub fn count_acceptable<T: Acceptable>(readings: Vec<Reading<T>>) -> u64 {
    let count = 0
    for reading in readings {
        if reading.value.acceptable() {
            count += 1
        }
    }
    count
}
```

The bound `T: Acceptable` makes the dot call available inside this generic function. `Vec<Reading<T>>` also connects the vector's element type to the trait bound: the compiler can infer `T` from the readings at a call site. With our raw values 40, 85, and 120, `count_acceptable(raw_readings)` returns 1. The ordinary Boolean policy rejects 120, but the value's type is still `u64`.

This version works, but its policy exposes a modeling problem. The expression `value <= 100` asks whether a number is a valid percentage, while `value >= 60` asks whether a valid reading meets our quality policy. An ordinary `bool` can answer either question, but it can't make the answer part of `value`'s type. A raw `u64` such as 120 can still travel through every other function that expects a percentage. We'll fix that after one last look at inference.

## When inference needs a type argument

A sensor can be offline, so we'll represent a pending result as no reading:

```blood
pub fn no_reading<T>() -> Option<Reading<T>> {
    .None
}
```

This function has no value argument from which to infer `T`. Here is the complete raw-reading test we'll use for the inference experiment:

```blood
test "return context or explicit arguments resolve empty readings" {
    let raw_from_context: Option<Reading<u64>> = no_reading()
    assert raw_from_context.is_none()

    let raw_explicit = no_reading<u64>()
    assert raw_explicit.is_none()
}
```

The annotation on `raw_from_context` supplies the element type, and Blood propagates that expected type back into the call. `raw_explicit` has no annotation, so we supply the type argument directly after the function name. Blood uses `no_reading<u64>()`, not a separate `::` operator before the type arguments. The complete package repeats both forms for `Percent` as well.

To see why one of these cues is necessary, change only the last assignment in the shown test:

```blood
let raw_explicit = no_reading()
```

The rest of the test stays exactly as shown. Run `blood check`. This diagnostic is abridged to the refusal, source line, and error count, without the location in our final file:

```text
[check] rejected type_mismatch: found `std.Option<qualitydesk.Reading<?0>>`; type variable ?0 is still open here; ...
    let raw_explicit = no_reading()
error: 1 definition(s) refused
```

`is_none()` works for an option of any element type, so it can't resolve the open variable either. Restore `no_reading<u64>()`, or add an explicit `Option<Reading<u64>>` annotation. Prefer inference when the surrounding code already makes the choice clear, and write the type argument when it doesn't.

## Make percentage validity part of the type

A percentage has a rule that should hold everywhere we use it, not only inside `Acceptable`. Blood expresses that rule with a refined type:

```blood
pub type Percent = u64 where self <= 100
```

`Percent` has `u64` as its base type. The `where` clause is its **refinement**: `self` is the candidate value, and every `Percent` must satisfy the predicate. Since `u64` is already nonnegative, this one upper bound gives us exactly the integers from 0 through 100.

Valid literals can use the expected refined type directly:

```blood
let low: Percent = 40
let high: Percent = 85
```

For refined readings, we use `Reading<Percent>` and give `Percent` its own narrower acceptance policy:

```blood
impl Acceptable for Percent {
    fn acceptable(value: Percent) -> bool {
        value >= 60
    }
}
```

This implementation sits alongside the `u64` implementation rather than replacing it: the two implementations handle different input types. Validity belongs to `Percent`; acceptance remains a policy that we can test and change independently. A value of 40 is a valid percentage that needs review, while 120 isn't a `Percent` at all. The raw implementation and its readings remain useful for comparison, and the final tests exercise both paths.

The core assessment function can now require the refined type in its signature:

```blood
pub fn assess(percent: Percent) -> str {
    if percent.acceptable() {
        "pass at ${percent.to_u64()}"
    } else {
        "review at ${percent.to_u64()}"
    }
}
```

No caller can pass an arbitrary runtime `u64` here without first establishing the refinement. The small `to_u64` method exposes the base value when we need ordinary integer operations or output:

```blood
pub fn Percent.to_u64(value: Percent) -> u64 {
    value
}
```

Returning `value` as `u64` widens it to its base type. Going in the other direction requires evidence that the rule holds; we'll use `.check` for runtime input shortly.

### Implement equality and ordering for `Percent`

Our generic `larger` still has an `Ord` bound, and `Acceptable` uses `>=`. A refined type doesn't automatically inherit the base type's trait implementations. In v0.0.28, `@derive` also isn't supported directly on a refined `type`, so we'll write the two implementations we need.

Equality delegates to the underlying integers:

```blood
impl Eq for Percent {
    fn eq(a: Percent, b: Percent) -> bool {
        a.to_u64() == b.to_u64()
    }
}
```

Ordering does the same through `cmp`:

```blood
impl Ord for Percent {
    fn cmp(a: Percent, b: Percent) -> Ordering {
        a.to_u64().cmp(b.to_u64())
    }

    fn unordered(value: Percent) -> bool {
        false
    }
}
```

`cmp` returns the standard `Ordering` value. `Ord` also requires `unordered`, which accounts for values such as floating-point NaN that don't participate in an ordinary total ordering. Every integer percentage has an order, so this implementation always returns `false`.

These aren't merely methods with convenient names. Blood dispatches `==` and `!=` through `Eq`, and `<`, `<=`, `>`, and `>=` through `Ord`. Our implementations therefore enable both `larger(low, high)` and direct assertions such as `low < high` and `low != high`.

`Eq` and `Ord` are Blood's only operator traits. Arithmetic operators remain built in; there is no arithmetic-overloading trait to add for `Percent`. When a calculation should operate on the base integer, make that conversion and its range implications explicit rather than expecting `+` to acquire a user-defined meaning.

### Check the bound itself

Let's confirm that the bound on `larger` does real work. Temporarily change only its header:

```blood
pub fn larger<T>(move a: T, move b: T) -> T {
```

Run `blood check`. The diagnostic is abridged to the refusal and expression:

```text
[check] rejected trait_impl: no impl of the required trait for `T` (qualitydesk.larger) ...
    if a >= b {
error: 1 definition(s) refused
```

The concrete `u64` and `Percent` calls both have ordering implementations, but the generic body must be valid for every `T` its signature allows. Removing the bound promises too much. Restore `<T: Ord>` before continuing.

## Validate runtime input with `.check`

Most interesting percentages won't be literals in our source. They'll arrive from a file, a network message, a sensor, or another runtime boundary. The compiler can't know those values in advance, so `Percent` provides a checked constructor:

```blood
pub fn assess_raw(raw: u64) -> str {
    if Percent.check(raw) is .Some(percent) {
        "1: ${assess(percent)}"
    } else {
        "1: invalid percentage $raw"
    }
}
```

For this numeric refinement, `Percent.check(raw)` returns an `Option<Percent>`. If `raw` satisfies the rule, the result is `.Some(percent)` and the bound value has type `Percent`. Otherwise, the result is `.None`. Our function handles both branches, so an invalid input produces an ordinary report rather than entering `assess`.

The tests check both ends of the valid range, then use `assess_raw` to cover the acceptance boundary and invalid input:

```blood
assert Percent.check(0) == .Some(0)
assert Percent.check(100) == .Some(100)

assert assess_raw(59) == "1: review at 59"
assert assess_raw(60) == "1: pass at 60"
assert assess_raw(101) == "1: invalid percentage 101"
```

This is different from writing only `raw <= 100`. That expression produces a `bool`; after inspecting it, we would still have a `u64`. A successful `.check` produces a value whose type carries the invariant into all subsequent calls. The `Acceptable` trait then answers a second, independent question about that valid value.

### Invalid literals fail before runtime

For a simple range rule like ours, v0.0.28 can also reject an invalid literal while checking the program. With `Percent` and `Percent.to_u64` defined above, temporarily add this complete test at the end of `main.blood`. It doesn't depend on `main` or any other test:

```blood
test "invalid literal" {
    let invalid: Percent = 101
    assert invalid.to_u64() == 101
}
```

Run `blood check`. This diagnostic is abridged to the refusal, source line, and error count; the exact location depends on where you appended the test:

```text
[check] rejected contract_violation_static (qualitydesk.invalid literal) ...
    let invalid: Percent = 101
error: 1 definition(s) refused
```

There is no test to run because the package was refused. Replace the invalid literal with 100 or remove the temporary test. Keep runtime `.check` calls for untrusted values: compile-time knowledge of a literal and runtime validation of input are complementary paths into the same refined type.

## Complete and test the quality desk

The complete `main.blood` puts the pieces in one package. Its four tests cover generic inference for two ordered types, raw and refined readings through both `Acceptable` implementations, expected-type and explicit inference for both `u64` and `Percent`, and valid and invalid refinement checks. The raw starting examples therefore remain executable alongside the final refined path:

```blood
{{#include ../../examples/qualitydesk/main.blood}}
```

Notice the route taken by runtime data. `assess_raw` receives a base `u64`, `.check` establishes the invariant, and `assess` receives a `Percent`. The generic `Reading<T>` and `count_acceptable<T>` then work with that refined value without repeating the range check. The program uses `no_reading<Percent>()` because its unannotated `pending` binding has no other type cue.

Let's check, lint, and test the package:

```sh
blood check
blood lint
blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
```

Then run it:

```sh
blood run
```

```text
winner: 85
accepted: 1 of 2
1: review at 59
1: pass at 60
1: invalid percentage 120
pending: no reading
```

The first two lines use the generic ordered function and acceptance policy. The next three distinguish a low valid reading, an acceptable valid reading, and an invalid percentage. The final line is the explicitly typed absent reading.

## Refinements are not function contracts

It's worth keeping three tools distinct:

- An ordinary Boolean validation expression answers **is this condition true right now?** It doesn't change the value's type.
- A refinement's `where` clause answers **what must always be true of a value of this type?** Checked construction establishes that invariant before the refined value travels through the program.
- `requires` and `ensures` contracts describe a function's preconditions and postconditions. They answer questions about a call and its result, rather than defining the values that belong to a type.

We'll study function contracts separately later. For this chapter, the important boundary is that `Percent` owns the validity rule, `Acceptable` owns the quality policy, and generic functions declare only the capabilities they need.

## Exercises

1. Add an assertion that `larger(7u64, 7u64) == 7`. Which branch does the current implementation take for equal values? Change `>=` to `>` and determine whether the observable result changes.
2. Change the acceptance threshold from 60 to 40 in both `Acceptable` implementations. Predict the new raw and refined counts in `generic readings share acceptance policies` and the new `assess_raw(59)` expectation in `runtime checks admit only valid percentages`. Which two lines of `blood run` output change? Run the tests and program to check both tests and both output lines, then restore both thresholds.
3. Add test assertions for `assess_raw(0)` and `assess_raw(100)`. Why do both values pass the refinement check even though one needs review?
