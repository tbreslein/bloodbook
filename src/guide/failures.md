# Failures and Error Handling

An `Option` can tell us that a value is absent. Sometimes absence is all we need to know, as with a missing map key. At other times, a caller needs to know what went wrong: a ferry booking might have no passengers, too many passengers, too much weight, or an unknown deck.

In this chapter, we'll build a small ferry desk around those cases. We'll declare typed failures, raise them with `fail`, pass them to callers with `?`, and then choose where to recover. We'll also compare defaults, `Result` values, and `try`/`catch`, so recovery is a deliberate decision rather than something hidden in a helper.

## Creating the package

Create a new package and pin it to Blood v0.0.30:

```sh
blood new ferrydesk
cd ferrydesk
blood toolchain use 0.0.30
```

The manifest selects `ferrydesk.main` as the entry point:

```blood
{{#include ../../examples/ferrydesk/package.blood}}
```

We'll replace the generated `main.blood` as we build the example. The complete file, including its tests, appears later in the chapter.

## Recoverable failures are not traps

Some inputs can be rejected as part of a program's ordinary work. A customer can ask for a deck that doesn't exist, and a booking can exceed the ferry's weight limit. We want to report those cases, let a caller choose what to do, and keep the reason in the program's types.

Blood calls these **failures**. A function lists the error types it can produce in a `fails` clause. A failure follows an explicit control-flow path back to a caller; it isn't a string that might be mistaken for a successful result.

A failure is different from a **trap**. Checked arithmetic overflow, division by zero, and out-of-range indexing trap when the program violates an operation's requirements. They aren't error variants in a `fails` clause, and `try`/`catch` doesn't turn a trap into a recoverable declared failure. Use the validation techniques in this chapter when rejection is an expected outcome; don't use them to make an invalid index or division by zero safe.

## Error types carry useful context

Our ferry accepts at most 500 kg of cargo. Crossing that boundary has one clear cause, so a struct is a good fit:

```blood
@derive(Copy, Eq, Show)
pub struct Overloaded {
    kilograms: u64,
}
```

The `kilograms` field preserves the rejected weight. A caller can print it, compare it with the limit, or use it in another decision. `Copy` and `Eq` keep the value easy to use in these examples and tests, while `Show` allows it to be printed as an error value.

Other booking failures form a closed set of alternatives, so we'll use an enum:

```blood
@derive(Copy, Eq, Show)
pub enum BookingError {
    NoPassengers,
    TooManyPassengers { count: u64 },
    UnknownDeck { deck: u64 },
}
```

`NoPassengers` needs no extra data. The other two variants retain the count or deck that caused the failure. These variants are just as distinct as the delivery states we matched earlier, but now they describe unsuccessful outcomes.

A successful booking uses a separate struct:

```blood
@derive(Copy, Eq)
pub struct Booking {
    passengers: u64,
    kilograms: u64,
    deck: u64,
}
```

This separates the success and failure data. A caller never receives a half-filled `Booking` with an error code hidden in one of its fields.

## Declare and raise a failure

The load check returns the accepted weight or fails with `Overloaded`:

```blood
pub fn checked_load(kilograms: u64) -> u64 fails { Overloaded } {
    if kilograms > 500 {
        fail Overloaded { kilograms }
    }
    kilograms
}
```

The `fails { Overloaded }` clause is part of the function's signature. It tells both the compiler and the caller that the `u64` result isn't the only possible outcome.

The `fail` expression leaves the function with an error value. Here we name the struct explicitly and use field shorthand to store the parameter in `kilograms`. If the condition is false, execution continues to the tail expression and returns the weight normally.

The deck check fails with one variant of `BookingError`:

```blood
pub fn checked_deck(deck: u64) -> u64 fails { BookingError } {
    if deck == 1 || deck == 2 {
        deck
    } else {
        fail .UnknownDeck { deck }
    }
}
```

The leading-dot form works because this function's `fails` row identifies `BookingError` as the error type. `fail .UnknownDeck { deck }` constructs that variant and returns it as a failure. We could also write the error type explicitly; the short form is convenient when the signature supplies an unambiguous type.

## Propagate failures with `?`

A complete booking must satisfy several rules. We could handle every error inside `plan_booking`, but its job is to validate and construct a booking. We'll let its caller decide how to present or recover from a failure:

```blood
pub fn plan_booking(passengers: u64, kilograms: u64, deck: u64) -> Booking fails { Overloaded, BookingError } {
    if passengers == 0 {
        fail .NoPassengers
    }
    if passengers > 8 {
        fail .TooManyPassengers { count: passengers }
    }

    Booking {
        passengers,
        kilograms: checked_load(kilograms)?,
        deck: checked_deck(deck)?,
    }
}
```

The first two guards raise `BookingError` variants directly. The struct fields then use two new calls followed by `?`:

- If `checked_load` succeeds, `?` yields its `u64` value and initializes `kilograms`.
- If it fails, `?` immediately returns that `Overloaded` failure from `plan_booking`; no `Booking` is constructed.
- `checked_deck(deck)?` does the same for `BookingError`.

This is **propagation**. The helper's failure becomes the current function's failure without losing its type or fields. Consequently, `plan_booking` declares both `Overloaded` and `BookingError` in its own `fails` row.

On a successful path, all three checks finish and the function returns a complete `Booking`. On a failing path, the earliest failure leaves the function. Later validation and construction don't run.

### Leave a failure out of the signature

The `?` operator doesn't let us forget to declare a propagated failure. In `plan_booking`, change only the return clause to remove `Overloaded`:

```blood
pub fn plan_booking(passengers: u64, kilograms: u64, deck: u64) -> Booking fails { BookingError } {
```

Now run `blood check`. The first diagnostic is abridged here:

```text
[check] rejected unhandled_failure: `ferrydesk.Overloaded` is not handled here — add `ferrydesk.Overloaded` to this function's `fails { ... }` clause ...
```

The error points to `checked_load(kilograms)?`. Propagation moves the failure outward, so the signature must still account for it.

Restore `Overloaded` to the `fails` row. This check is useful while refactoring too: changing a helper's failures can reveal every caller that needs to make a new decision.

## Choose a fallback with `??`

Propagation is appropriate when the caller needs the error. Sometimes a local fallback is the actual rule instead.

Suppose we're drawing a capacity estimate rather than making a booking. For that estimate only, we cap an overweight input at the ferry's 500 kg limit:

```blood
pub fn capped_load(kilograms: u64) -> u64 {
    checked_load(kilograms) ?? 500
}
```

If `checked_load` succeeds, `??` yields its value. If it fails, `??` discards the `Overloaded` error and yields the fallback. Therefore `capped_load(240)` returns 240, while `capped_load(650)` returns 500. The function needs no `fails` clause because it handles the only failure its body can produce.

This operation is deliberately named as a cap. Using `?? 0` throughout `plan_booking` would be a very different decision: it would turn rejected cargo into an apparently valid weight and throw away the explanation. Choose `??` when the fallback really is the desired result, not merely to make a `fails` clause disappear.

The same operator supplies a fallback for `.None`:

```blood
let missing_deck: Option<u64> = .None
assert (missing_deck ?? 1) == 1
```

That similarity is useful, but the two input types answer different questions. `Option` says whether a value exists; a typed failure can say why an operation didn't succeed. If an unknown deck needs its own response, `BookingError.UnknownDeck { deck }` retains more information than `.None` would.

## Keep an outcome as data with `Result`

Both `?` and `??` produce the successful value on their success paths. Sometimes we instead want to store, return, or inspect the complete outcome. Wrapping one failing call in `try` converts it to a `Result`:

```blood
priv fn attempt_load(kilograms: u64) -> Result<u64, Overloaded> {
    try checked_load(kilograms)
}
```

`Result<u64, Overloaded>` has two named-field variants:

- `.Ok { value: u64 }` contains an accepted weight;
- `.Err { error: Overloaded }` contains the failure.

Unlike `capped_load`, `attempt_load` doesn't choose a fallback. Unlike `checked_load`, it returns the outcome as an ordinary enum value rather than declaring `fails`. Our tests compare both possibilities directly:

```blood
assert attempt_load(240) == .Ok { value: 240 }
assert attempt_load(650) == .Err { error: Overloaded { kilograms: 650 } }
```

A `Result` is useful when the outcome itself is the data we want to manipulate. For an ordinary operation whose caller should immediately propagate or handle its failure, a `fails` clause is more direct. The standard `Result` API also has methods such as `is_ok`, `is_err`, `ok`, and `err`; you can inspect their current signatures with `blood map --sig std/result.blood` rather than memorizing a list here.

Converting to `Result` with `try` requires one error type. Our `booking_note` below narrows `plan_booking`'s two error types down to one before we use `try` to inspect its result. If we only need to know whether the call succeeded, we can give `try` an expected type of `Option<T>`. It then maps one or more concrete error types to `.None`, losing the reason for failure.

## Recover selectively with `try` and `catch`

Our ferry desk should turn ordinary booking mistakes into useful messages. An unknown deck is different: we'll pass that failure to the caller because it may indicate a configuration problem rather than something to hide in a message. `try` followed by `catch` expresses both decisions:

```blood
pub fn booking_note(passengers: u64, kilograms: u64, deck: u64) -> str fails { BookingError } {
    try {
        let booking = plan_booking(passengers, kilograms, deck)?
        "deck ${booking.deck}: ${booking.passengers} passengers, ${booking.kilograms} kg"
    } catch {
        Overloaded { kilograms: rejected } => "overloaded: $rejected kg (limit 500)",
        BookingError.NoPassengers => "no passengers",
        BookingError.TooManyPassengers { count } => "too many passengers: $count",
        _ => ?,
    }
}
```

The `try` block contains the successful path. It propagates a failure out of the block with `?`, but the attached `catch` now has a chance to handle it. If every check succeeds, the interpolated string becomes the result of the whole expression.

Each catch arm matches an error pattern and produces the function's string result:

- `Overloaded { kilograms: rejected }` matches the struct and binds its `kilograms` field to the local name `rejected`.
- `BookingError.NoPassengers` matches the unit variant.
- `BookingError.TooManyPassengers { count }` matches another variant and extracts its count.

Catch arms for enum variants must name their error type in v0.0.30. Writing `.NoPassengers` here is not equivalent to the leading-dot patterns in an ordinary `match`; Blood rejects that catch pattern and suggests the qualified `BookingError.NoPassengers` form.

The final `_ => ?` repropagates every failure not handled above. In this function, only `BookingError.UnknownDeck` remains. That explains the signature: `booking_note` still declares `BookingError`, but it no longer declares `Overloaded`, because the first arm handles every overload.

This also shows the difference between the two uses of `try`. Without `catch`, `try checked_load(...)` keeps a `Result` as data. With `catch`, the arms choose recovery values or repropagation. Use explicit arms when different errors need different treatment; use `??` only when one fallback is appropriate for every failure.

## Completing and testing the ferry desk

The `main` function prints notes for a valid booking and three recovered failures, then shows the capacity fallback:

```blood
pub fn main() needs { std.sys.Stdio } fails { BookingError, std.sys.IoError } {
    std.sys.Stdio.write_out("${booking_note(2, 240, 1)?}\n")?
    std.sys.Stdio.write_out("${booking_note(2, 650, 1)?}\n")?
    std.sys.Stdio.write_out("${booking_note(0, 240, 1)?}\n")?
    std.sys.Stdio.write_out("${booking_note(9, 240, 1)?}\n")?
    std.sys.Stdio.write_out("capacity estimate: ${capped_load(650)} kg\n")?
}
```

There are two `?` operators in each of the first four output statements. The inner one propagates an unrecovered `BookingError` from `booking_note`; the outer one propagates an I/O failure from `write_out`. Our selected decks are valid, so those calls produce their notes and continue.

Here is the complete `main.blood`, including tests for successful values, defaults, `Result`, each propagated failure, and the repropagated unknown deck:

```blood
{{#include ../../examples/ferrydesk/main.blood}}
```

The tests use `?` for calls that should succeed. Inside a test, an unexpected failure fails the test without requiring a handwritten `fails` row. Other tests wrap a call in `try` and assert exactly which error variant and fields it produced. The final assertion confirms that `booking_note` hasn't swallowed `UnknownDeck`.

Let's check, lint, and test the finished package:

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

Then run it:

```sh
blood run
```

```text
deck 1: 2 passengers, 240 kg
overloaded: 650 kg (limit 500)
no passengers
too many passengers: 9
capacity estimate: 500 kg
```

The output makes the recovery boundary visible. The overload, missing-passenger, and excess-passenger failures became notes inside `booking_note`. The valid booking followed the normal path, and `capped_load` applied its independent fallback rule. An unknown deck would still propagate to `main`, just as its signature promises.

## Choosing how much to handle

We now have several related tools, each with a different job:

- `fail` creates a declared, typed failure.
- `?` propagates it without discarding its type or data.
- `??` replaces every failure from an expression with one fallback.
- `try` without `catch` turns one error type into a `Result` value.
- `try`/`catch` handles selected error patterns and can repropagate the rest.

A useful default is to propagate until you reach the code that knows the right recovery. That might be a fallback calculation, a `Result` stored for later, or a user-facing message. Handling everything at the lowest level can conceal information; declaring every failure at the top without ever making a decision can leave all the work to the caller. The `fails` signatures make those boundaries visible so we can choose them deliberately.

## Exercises

1. Add a `BookingError.TooLittleCargo` variant and fail when a booking has zero kilograms. Predict which existing `fails` rows need to change. Add a catch arm and test the new message.
2. Change `capped_load` to use `?? 0`. Predict the final output line, then restore the 500 kg fallback. Why is the name `capped_load` no longer accurate?
3. Replace `attempt_load(650)`'s expected `.Err` value with an incorrect weight. Run `blood test`, observe the comparison, and restore the correct expectation.
4. Remove the final `_ => ?` arm from `booking_note`. Read the compiler's response, then decide whether adding an explicit `BookingError.UnknownDeck { .. }` message would be a better product decision than repropagation. Test whichever behavior you choose.
