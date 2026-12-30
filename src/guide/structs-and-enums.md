# Structs, Enums, and Pattern Matching

So far, our functions have mostly worked with one number or string at a time. Real programs usually need to keep related facts together. They also need to represent choices: a parcel, for example, might be waiting for dispatch, traveling on a route, or delivered.

In this chapter, we'll build a small parcel desk. A **struct** will group the facts about a parcel, and an **enum** will represent its delivery state. We'll then add methods and use pattern matching to work with those states safely.

## Creating the package

Create a new package and pin it to Blood v0.0.28:

```sh
blood new parceldesk
cd parceldesk
blood toolchain use 0.0.28
```

The manifest selects `parceldesk.main` as the entry point:

```blood
{{#include ../../examples/parceldesk/package.blood}}
```

We'll replace the generated `main.blood` as we build the example. The complete file appears later in the chapter.

## One value with several delivery states

A parcel's delivery state isn't just a name. A routed parcel has a route number, and a delivered parcel has a delivery day. An enum lets each alternative carry the data that belongs to it:

```blood
@derive(Copy, Eq)
pub enum Delivery {
    Waiting,
    Routed(u64),
    Delivered { day: u64 },
}
```

The `enum` keyword defines a type whose value is exactly one of its **variants**. `Delivery` has three:

- `Waiting` is a unit variant. It carries no additional data.
- `Routed(u64)` is a tuple-like variant. Its one positional value is the route number.
- `Delivered { day: u64 }` is a named-field variant. Its field names the delivery day.

We can construct a variant by starting with the enum's name:

```blood
let waiting = Delivery.Waiting
let routed = Delivery.Routed(12)
let delivered = Delivery.Delivered { day: 4 }
```

When the surrounding type already tells Blood which enum we mean, we can use a **leading-dot variant** instead. These two bindings have the same type and values as the first two above:

```blood
let waiting: Delivery = .Waiting
let routed: Delivery = .Routed(12)
```

The leading dot is not a general abbreviation that works without context. Here, the `Delivery` annotation supplies the enum type. We'll see the same convenient form in struct defaults and field values, patterns, and assertions, where the expected type is also known.

The `@derive(Copy, Eq)` line asks Blood to provide two implementations for this type. `Copy` makes these small values freely copyable, and `Eq` lets us compare them with `==` and `!=`. That keeps our examples focused on data and matching rather than ownership. We'll look at derivation and ownership in their own later chapters.

### Why not store every possible field?

We could try to represent delivery with several independent fields: a Boolean for waiting, a route number, and a delivery day. But then what would it mean for the waiting flag to be true while the route is 12 and the day is 4? The representation would allow combinations that our program doesn't understand.

The enum rules out those combinations. A `Delivery` value cannot be both `Waiting` and `Routed`. A `Routed` value must contain a route number, while a `Waiting` value has no route or day to accidentally read. This is an important use of enums: **make invalid states unrepresentable** by giving each valid alternative exactly the data it needs.

The type doesn't decide our business rules for us. It won't tell us whether route zero or day zero is meaningful, for example. It does make the shape of each state explicit, so we don't have to reconcile unrelated fields ourselves.

## Grouping parcel data in a struct

Now we can define a parcel with an identifier, a weight, and a delivery state:

```blood
@derive(Copy)
pub struct Parcel {
    id: u64,
    weight_grams: u64 = 500,
    delivery: Delivery = .Waiting,
}
```

A struct gives a name to a group of fields. Unlike an enum value, a struct value has all of its fields at once. Every `Parcel` therefore has an `id`, a `weight_grams`, and a `delivery`.

The `= 500` and `= .Waiting` field defaults apply when we construct a parcel without specifying those fields. The expected type of `delivery` is `Delivery`, so `.Waiting` needs no enum prefix. We use `Copy` here for the same reason as with `Delivery`, and every field in this struct supports it. We don't need `Eq` for `Parcel` because our tests compare its fields and `Delivery` values rather than comparing whole parcels.

### Constructing values and reading fields

Let's construct a parcel with both defaults and inspect it in a test:

```blood
let standard = Parcel { id: 1 }
assert standard.id == 1
assert standard.weight_grams == 500
assert standard.delivery == .Waiting
```

`Parcel { id: 1 }` supplies the required `id` and leaves the other two fields at their defaults. A dot followed by a field name reads that field, as in `standard.weight_grams`. In the final assertion, the left side of `==` tells Blood that `.Waiting` is a `Delivery`.

When a local variable has the same name as a field, we can use field shorthand:

```blood
let id: u64 = 2
let heavy = Parcel { id, weight_grams: 2000 }
```

Writing `id` is equivalent to writing `id: id`. This parcel has a weight of 2000 grams and still receives the default `.Waiting` delivery state.

We can also base a new value on an existing struct with **update syntax**:

```blood
let routed = Parcel { id: 3, delivery: .Routed(12), ..heavy }
```

The fields before `..heavy` have their explicitly provided values. The remaining field, `weight_grams`, comes from `heavy`, so `routed.weight_grams` is 2000. Because `Parcel` is `Copy`, this example copies that field and we can continue using `heavy`. The complete test later in the chapter checks both values.

## Methods belong with a type

A function whose name starts with a type and whose first parameter has that type is a **method**. Here is a method for deciding whether a parcel is heavy:

```blood
priv fn Parcel.is_heavy(parcel: Parcel) -> bool {
    parcel.weight_grams >= 1000
}
```

The definition looks like an ordinary function with a qualified name. At the call site, we put the method after a parcel value:

```blood
assert !Parcel { id: 1 }.is_heavy()
assert Parcel { id: 2, weight_grams: 1000 }.is_heavy()
```

The parcel before the dot becomes the first argument. Inside the method, `parcel.weight_grams` uses the same field access we saw in the test. This method is `priv` because only our package and its tests use it.

Methods give operations a natural home beside the data they inspect. They don't hide the underlying representation: `is_heavy` is still a function with one `Parcel` parameter and a Boolean result.

## Ask about one variant with `if ... is`

Sometimes we care about only one enum variant. Our parcel desk considers routes numbered 10 and above to be long routes. We can express that rule with an `if ... is` pattern:

```blood
priv fn Parcel.needs_long_route(parcel: Parcel) -> bool {
    if parcel.delivery is .Routed(route) {
        route >= 10
    } else {
        false
    }
}
```

The pattern `.Routed(route)` does two jobs. It checks whether `parcel.delivery` is the `Routed` variant, and when it is, it binds the contained route number to `route`. The first branch can therefore compare that number with 10.

For `Waiting` or `Delivered`, the pattern doesn't match and the `else` branch returns `false`. Unlike a `match`, which we'll write next, an `if ... is` doesn't need to handle every variant explicitly. It's a good fit when one interesting case determines the answer and every other case shares a fallback.

## Handle every variant with `match`

Our program also needs a human-readable description of any delivery state. A `match` expression considers each variant:

```blood
pub fn Delivery.describe(delivery: Delivery) -> str {
    match delivery {
        .Waiting => "waiting",
        .Routed(route) if route >= 10 => "long route $route",
        .Routed(route) => "route $route",
        .Delivered { day } => "delivered on day $day",
    }
}
```

Blood examines the arms from top to bottom. Each pattern is checked against `delivery`, and the expression after the matching arm's `=>` becomes the value of the whole `match`. Since the `match` is the function's tail expression, that string is also the function's result.

The first arm matches the unit variant. The second introduces a **guard**, `if route >= 10`: the arm applies only when both the `.Routed(route)` pattern matches and the guard is true. A routed value below 10 falls through to the next, unguarded `.Routed(route)` arm. The general arm must come after the guarded one, or it would handle every route first.

The final arm uses a named-field pattern. `.Delivered { day }` binds the variant's `day` field, which we interpolate into the result. Just as with struct construction, the short field pattern means `day: day`.

Most importantly, the match is **exhaustive**: it accounts for every `Delivery` variant. The compiler checks this for us rather than leaving us to discover an unhandled state at runtime.

### Leave out a state on purpose

Let's see that check in action. Remove only the `.Waiting` arm from `describe`, leaving the two routed arms and the delivered arm. Now run:

```sh
blood check
```

Blood refuses the incomplete function. This diagnostic is abridged to the message, without its source location and code frame:

```text
[check] rejected non_exhaustive_match: no arm matches `Waiting`; add an arm for each, or a `_ =>` arm ...
```

The compiler identifies the variant we forgot. Restore the `.Waiting => "waiting"` arm to make the function exhaustive again. A `_ =>` wildcard arm could handle all remaining states, but listing the variants here is useful: if we later add another delivery state, Blood can point us to this decision instead of silently hiding it in a wildcard.

## Take one variant or leave early with `let ... else`

A `match` works well when every state deserves its own result. For a helper concerned with only one state, `let ... else` can make the early fallback more direct:

```blood
priv fn Delivery.delivery_note(delivery: Delivery) -> str {
    let .Delivered { day } = delivery else {
        return "not delivered yet"
    }
    "arrived on day $day"
}
```

The `let` pattern tries to bind `day` from a `Delivered` value. If the value is `Waiting` or `Routed`, execution enters the `else` block, which returns the fallback string. If the pattern matches, execution continues after the block and `day` is available in the tail expression.

This gives us three related tools with different shapes. Use `if ... is` to choose between one matching case and a shared alternative, `match` to account for every variant, and `let ... else` when a failed match should leave the current path early.

## Completing and testing the parcel desk

The `main` function creates one parcel in each delivery state and prints its description:

```blood
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    let waiting = Parcel { id: 1 }
    let routed = Parcel { id: 2, delivery: .Routed(12) }
    let delivered = Parcel { id: 3, delivery: .Delivered { day: 4 } }

    std.sys.Stdio.write_out("1: ${waiting.delivery.describe()}\n")?
    std.sys.Stdio.write_out("2: ${routed.delivery.describe()}\n")?
    std.sys.Stdio.write_out("3: ${delivered.delivery.describe()}\n")?
}
```

The standard-I/O service, `fails` clause, and `?` operator have the same roles as in our earlier programs. The new part is the path through each value: read its `delivery` field, then call the `describe` method on that enum value.

Here is the complete `main.blood`, including tests for the defaults, update syntax, methods, patterns, guard, and early fallback:

```blood
{{#include ../../examples/parceldesk/main.blood}}
```

The first test shows that omitted fields receive their defaults and that update syntax takes only the remaining fields from `heavy`. It also reads `heavy` afterward, which is valid because these values are `Copy`. The second test covers both outcomes of the heavy-parcel method and all three paths through `needs_long_route`: not routed, a short route, and a long route. The final test checks every `describe` arm and both outcomes of `delivery_note`.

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
1: waiting
2: long route 12
3: delivered on day 4
```

We now have a small data model and operations that work with it. The struct keeps a parcel's facts together, the enum keeps its delivery states distinct, and methods give their behavior clear names. Patterns let us extract exactly the data carried by a variant, while exhaustive matching makes a missing state a compile-time problem.

## Exercises

1. Add a `Returned { day: u64 }` variant to `Delivery`. Before running `blood check`, predict which function the compiler will reject. Add an arm describing the new state and a test for it.
2. Construct a new parcel from `routed` in `main`, changing only its delivery to `.Delivered { day: 5 }`. Which fields does update syntax retain?
3. Change the long-route boundary from 10 to 20 in both the method and the match guard. Which existing tests need new expectations, and which should continue to pass?
4. Rewrite `delivery_note` as a `match`. Compare the two versions: which one makes the early fallback easiest to see?
