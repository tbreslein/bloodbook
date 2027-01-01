# Language Reference

This chapter is a lookup-oriented map of **Blood v0.0.30**. It is independent documentation, not a normative language specification or a stability promise. Blood is pre-alpha, and several rules below are explicitly current behavior rather than permanent guarantees.

The Guide teaches these ideas in sequence; this chapter keeps their forms and boundaries together. For exact standard-library signatures, inspect the pinned toolchain instead of treating this chapter as an API inventory. Short snippets are local-body or declaration fragments unless they form a complete test; the checked packages at the end and focused probes in `scripts/check.sh` cover complete forms.

| Question | Command |
| --- | --- |
| What is the compact syntax card? | `blood guide language` |
| What are the ownership, effect, or trap rules? | `blood guide ownership`, `blood guide effects`, `blood guide traps` |
| What definitions and signatures does a file or package export? | `blood map --sig` |
| What is one definition's exact signature and documentation? | `blood show --docs SYMBOL` |
| What does derivation generate for a type? | `blood show --expanded TYPE` |

## Source files, namespaces, and visibility

Each `.blood` source file belongs to one package. A `namespace` declaration applies from that line to the next `namespace` declaration or the end of the file. Sibling files can repeat a namespace and thereby contribute to the same package API.

```blood
namespace shop.cart

// An ordinary comment runs to the end of this line.

/// Documentation for the following definition.
pub const MAX_LINES: u64 = 100
```

Blood has no `use` or `import` declaration. Write a qualified name such as `shelfmath.describe`, or use a bare name made available by `@prelude`, such as `Vec`, `Option`, `Result`, `Map`, `Eq`, or `Copy`. Paths use dots, never `::`. Items marked `@prelude` are the exception to qualified lookup, not a general import mechanism.

Only `//` and `///` comments are accepted. `///` above a definition is its documentation and can be inspected with `blood show --docs`; `/* ... */` is refused. Ordinary statements normally omit semicolons. Required operation signatures in traits and services end in `;`.

### Visibility in v0.0.30

| Form | Current meaning |
| --- | --- |
| `pub` | Exports an item or field to other packages. |
| `priv` | Hides an item or field from other packages. |
| No visibility marker | Ordinary top-level definitions are public in v0.0.30. Write `pub` or `priv` explicitly on those definitions. |

Leave visibility off `impl` methods and `layer` operations. Blood rejects `pub impl` and rejects `priv impl` when the implementation head is entirely public. An implementation that mentions a private declaration in its head or bounds is hidden from other packages.

A private free function can be called by short name from sibling files in the same package and namespace. A private method stays in its defining file. For a private struct field, plain reads are permitted within the declaring package, but construction, struct update, destructuring, mutation, and mutable borrows belong at the type's home. Declaring the same namespace in another package does not make that package the type's home.

Files, packages, and workspaces are different boundaries. See [Packages and Application Structure](../guide/packages.md) for manifests, dependencies, entry points, and capability ceilings.

## Type forms and literals

### Primitive and borrowing forms

| Type form | Meaning |
| --- | --- |
| `()` | Unit, the value of a block or function with no other result. Bare `return` and `break` also produce unit. |
| `bool` | `true` or `false`. |
| `i8`, `i16`, `i32`, `i64` | Signed integers of the named bit width. |
| `u8`, `u16`, `u32`, `u64` | Unsigned integers of the named bit width. There is no `usize`. |
| `f16`, `f32`, `f64` | Floating-point numbers; `f32` and `f64` are the everyday choices covered in the Guide. |
| `str` | An owning UTF-8 string value. |
| `view str` | Borrowed UTF-8 text. |
| `view T` | A read-only view of a `T`. |
| `[T]` | A borrowed slice of `T`; this is already a view, not an owner. |
| `mut [T]` | An exclusive, writable borrowed slice. |

A `str` owns its contents, while a string slice such as `name[0..3]` produces `view str`. String offsets are byte offsets, and both ends of a string slice must be UTF-8 boundaries. See [Text, Bytes, and Slices](../guide/text-and-bytes.md).

### Compound and library types

| Type form | Meaning and access |
| --- | --- |
| `(A, B)` | A tuple. Construct `(a, b)` and read positional fields as `.0`, `.1`, and so on. |
| `[T; N]` | A fixed-size array of exactly `N` elements. |
| `Vec<T>` | An owned, growable sequence. `[]` is a vector literal when its element type is known. |
| `Box<T>` | One owned `T` behind one heap handle. It is useful for recursive struct storage. |
| `Option<T>` | The standard `.Some(value)` or `.None` enum. |
| `Result<T, E>` | The standard `.Ok(value)` or `.Err(error)` outcome enum. |
| `Map<K, V>`, `Set<T>` | Standard associative and unique-membership collections. |

These library types do not each imply new language syntax. Their exact operations belong to `blood map` and `blood show`; [Collections and Iteration](../guide/collections-and-iteration.md) teaches the everyday collection choices.

Closure types use arrows. `A -> B` takes one read-borrowed `A` and returns `B`; `() -> R`, `(A, B) -> R`, `(mut T) -> R`, and `(move T) -> R` cover other parameter lists and modes. Arrows are right-associative. Optional callback clauses follow the return type in the order `from { ... }`, then `fails E`.

### Literal forms

| Form | Example | Note |
| --- | --- | --- |
| Integer | `42`, `42u64` | A suffix or surrounding type can resolve the literal. Otherwise the compiler may report `untyped_literal`. |
| Floating point | `0.5`, `0.25f32` | The expected type or suffix selects the floating-point type. |
| Boolean | `true`, `false` | Conditions require `bool`, not a general truthiness conversion. |
| String | `"hello\n"` | UTF-8 text with escapes and interpolation. |
| Raw string | `r"a\nb"`, `r#"a "quoted" value"#` | Verbatim text without escapes or interpolation. |
| Interpolation | `"$name"`, `"${user.name}"`, `"${n + 1}"` | The interpolated type needs `Show`. Use braces for more than a bare variable; `$$` writes a dollar sign. |
| Byte string | `b"TAG:Ada"` | A fixed `[u8; N]` array, not UTF-8 `str` and not an interpolated string. |
| ASCII character | `let comma: u8 = ','` | A character literal takes the integer type of its slot. There is no separate `char` type or `b','` form. |
| Array or vector | `[1, 2, 3]`, `[]` | The destination and elements determine which type is being constructed. |
| Tuple and unit | `(4, "four")`, `()` | Tuple fields are positional. |

There is no `as` cast. Numeric conversion methods such as `to_u64()` and `to_i64()` make conversions explicit; consult `blood guide traps` for their narrowing and floating-point boundary behavior.

## Structs, enums, and methods

A struct has every declared field at once. An enum has exactly one variant, with only that variant's payload.

```blood
pub struct Line {
    pub sku: str,
    pub qty: u64 = 1,
}

@derive(Copy, Eq)
pub enum Status {
    Open,
    Routed(u64),
    Paid { at: u64 },
}

let line = Line { sku: "book" }
let routed: Status = .Routed(12)
let paid: Status = .Paid(7)
```

### Construction rules

- `Line { sku: "book" }` supplies required fields and uses defaults for omitted fields.
- `Line { sku, qty: 2 }` uses field shorthand for `sku: sku`.
- `Line { qty: 2, ..old }` takes remaining fields from `old`. Fields that are not `Copy` move; deriving `Copy` on the struct changes that behavior only when all fields support it.
- `Status.Routed(12)` is a qualified positional variant. `.Routed(12)` works when the expected enum type is known.
- A unit variant is `.Open` or `Status.Open`, without parentheses or braces.
- A variant with one named field also accepts positional construction and patterns: `.Paid(7)` is equivalent to `.Paid { at: 7 }`. Multi-field named variants use braces.
- A bare expression such as `Some(x)` is not an enum constructor. Use `.Some(x)` with expected type context or `Option.Some(x)` without it.

A struct cannot contain itself inline. Break recursive struct storage with `Vec` or `Box`; enums can represent recursive alternatives directly through their owned variant cells.

### Methods and companion functions

A function whose qualified name starts with a type and whose first parameter has that type is a method:

```blood
pub fn Line.total(line: Line) -> u64 {
    line.qty * 3
}
```

Call it as `line.total()` or by its qualified function name. The dot receiver is the first argument. Names such as `Type.new`, `Type.with_capacity`, `Type.from_*`, and `Type.open` are companion-function conventions, not a separate constructor syntax.

See [Structs, Enums, and Pattern Matching](../guide/structs-and-enums.md) for a complete checked data model.

## Functions, parameters, and contracts

The signature order is parameters, return type, service requirements, and failures:

```blood
pub fn operation(x: T, mut y: U, move z: V) -> R needs { S } fails { E } {
    // Body
}
```

The return arrow is omitted for a unit-returning function. A tail expression supplies the result; `return value` leaves early. `return` without a value returns `()`.

### Parameter and call-site modes

| Declaration | Access granted to the callee | Ordinary free-function call |
| --- | --- | --- |
| `x: T` | Read borrow | `operation(x)` |
| `mut x: T` | Exclusive borrow; the caller keeps ownership | `operation(mut x)` |
| `move x: T` | Ownership transfer | `operation(move x)` for a non-`Copy` local |

A dot call supplies a mutable receiver automatically: `entries.push(item)`, not `entries.push(mut entries, item)`. This exception applies only to the receiver. Other `mut` arguments stay explicit.

For a `move` parameter, the caller gives up the owner. A `Copy` argument can instead be used normally because the original remains usable. When both owners are needed, clone explicitly rather than relying on a hidden copy.

Local `let` bindings are mutable until borrowed; there is no `let mut` declaration:

```blood
let total: u64 = 0
total += 1
```

### Function contracts

Free functions can add entry and exit contracts after their other clauses:

```blood
pub fn decrement(n: u64) -> u64 requires n > 0 ensures { r => r < n } {
    n - 1
}
```

`requires` states a caller precondition. `ensures { r => ... }` states a postcondition on the result. These are pure Boolean clauses, not a general static proof system. Some violations can be rejected statically; a violated contract at runtime traps with `requires_violation` or `ensures_violation`. They are distinct from a refined type, whose invariant belongs to every value of that type.

A runnable `main` is public, parameterless, and non-generic. It returns unit or a `u8` process status. Package selection and capabilities are covered in [Packages and Application Structure](../guide/packages.md).

## Typed failures and traps

A signature's `needs` and `fails` rows answer different questions:

- `needs { S }` declares service authority the body requires from its environment.
- `fails { E }` declares typed error values that may escape through normal failure control flow.

Neither row subsumes the other. A function can fail without using a service, and a service operation can be infallible. Failure types are structs or enums that satisfy `Discard`, because unwinding may drop them. The `needs` row is the authority half of the service model; [Services, layers, and `provide`](#services-layers-and-provide) explains how roots satisfy it.

### Failure operators

| Form | Meaning |
| --- | --- |
| `fail Error { ... }` or `fail .Variant { ... }` | Leave the current function with a declared failure. Leading-dot construction uses an unambiguous failure type from the signature. |
| `call()?` | Yield the successful value or propagate the failure. The caller must handle it or declare it. |
| `call() ?? fallback` | Yield the successful value or discard the failure and use `fallback`. It also supplies a fallback for `.None`. |
| `try call()` | Convert one failure type into `Result<T, E>`. With an expected type of `Option<T>`, map one or more concrete failure types to `.None`. |
| `try { ... } catch { ... }` | Run a success path, handle selected failures by pattern, and repropagate the rest when needed. |

On an `Option`- or `Result`-shaped expression, `?` can also early-return `.None` or `.Err(error)` when the enclosing function returns that enum. Tests infer their failure rows, so a test may use `?` without writing `fails`.

A `catch` must cover every failure or end with a fallback such as `_ => ?` or `_ => value`. `|` joins alternative patterns. In v0.0.30, an enum error's variant must be qualified in a catch arm, as in `BookingError.UnknownDeck { .. }`; do not assume the leading-dot shorthand from an ordinary `match` applies there.

### Recoverable failure is not a trap

A declared failure follows type-checked control flow and can be handled with `?`, `??`, or `catch`. A **trap** stops the current execution path because an operation's requirements were violated. It is not an error variant, and `try`/`catch` does not recover it.

| Current trap source | Examples | Deliberate alternative |
| --- | --- | --- |
| Checked arithmetic | Overflow in `+`, `-`, `*`, or unary `-`; invalid `MIN / -1` and `MIN % -1` | Checked or wrapping numeric operations chosen for the domain |
| Division and shifts | Division by zero; a shift count at or beyond the integer width | Validate inputs; use explicit wrapping operations where appropriate |
| Indexing and slicing | Out-of-range `values[i]` or invalid slice bounds | `get_view`, `get_cloned`, `get`, or explicit bounds checks |
| Text slicing | An endpoint inside a UTF-8 scalar value | Character-boundary checks and character-aware iteration |
| Contracts | Failed `requires` or `ensures` | Establish preconditions; validate recoverable input before the call |
| Runtime budgets | Exceeded step, allocation, or buffer-copy budget | Adjust the workload or an intentional `@budget` limit |

Default integer overflow checks remain enabled in development and release builds. `@overflow(wrap)` changes selected arithmetic behavior explicitly; it does not make division by zero safe.

Floating-point `*` and `+` are never fused: `a * b + c` rounds twice. Call `std.f32.fma` or `std.f64.fma` when the expression needs a single rounding.

In v0.0.30, a built program exits with status 101 on a trap and status 1 on an uncaught declared failure. A native test run reports either as a failed test with status 1. Traps skip deferred cleanup; structured failure propagation does not. These exit codes and cleanup details are pinned-version behavior, not a cross-version API promise.

See [Failures and Error Handling](../guide/failures.md) for recovery boundaries and `blood guide traps` for the current trap inventory.

## Expressions and control flow

Blocks and control-flow forms can produce values through their tail expressions. The common forms are:

| Form | Shape and result |
| --- | --- |
| `if` / `else` | `if condition { a } else { b }`; value-producing branches must agree on a type. |
| `while` | `while condition { ... }`; also accepts `while expression is Pattern { ... }`. |
| `for` | `for x in start..end { ... }` or `start..=end`; also iterates collections and views. |
| `for` with fallback | A following `else { value }` supplies the fallback when a search finds nothing; `break value` exits with the found result. |
| Stateful `loop` | `loop (state: T = initial) { ... continue(next) ... break result ... }`. |
| `match` | Exhaustively selects an arm by pattern and optional guard. |
| Comprehension | `[expression for x in xs if condition]` collects transformed values. |
| Assignment | `=`, plus `+=`, `-=`, `*=`, `/=`, `%=`, `|=`, `&=`, `^=`, `<<=`, and `>>=` on locals and mutable places. |

A `for` loop's source mode follows parameter borrowing:

```blood
for x in xs { }       // Borrow each element.
for x in mut xs { }   // Change elements in place.
for x in move xs { }  // Consume a Vec and take each element.
```

A stateful loop makes every next state explicit. Every path must end in `continue(...)` with all state values or leave the loop with `break`, `return`, `fail`, or a non-unit tail expression.

`break value` makes that value the loop's result; bare `break` yields unit. A loop that can only continue forever, with no `break` or `return`, is refused. Blood does not guarantee tail calls, so explicit loops are the reliable form for unbounded iteration.

Direct indexing borrows and traps on invalid bounds. Range forms include `a..b`, `a..=b` for iteration and `base[a..b]`, `base[a..]`, or `base[..b]` for slicing. A half-open slice excludes its upper endpoint.

### Closures

Closure literals go directly into compatible callback arguments. A stored function value (`fn(T) -> R`) cannot capture.

```blood
let heavy = weights.filter { weight => weight >= 7 }
let doubled = apply(2, { x => x * 2 })
let answer = call_zero({ => 42 })
let also_answer = call_zero() { 42 }
```

A zero-argument trailing closure follows `callee() { ... }`. In ordinary argument position, write `{ => expression }`; `{ expression }` is an eager block, not a zero-argument closure.

Parameter modes normally come from the expected callback type, with explicit forms available when needed:

```blood
values.sort_by { a, b => a.name.cmp(b.name) }
values.sort_by { (a: Row, b: Row) -> Ordering => a.name.cmp(b.name) }
```

Callback parameters default to read borrows. `mut` and `move` binders make other modes explicit. A closure literal cannot declare its own failure set, but a compatible callback type can forward `fails E`, allowing the enclosing function to handle or declare failures from the body. Inside an `if`, `while`, `match`, or `for` header, parenthesize a trailing-closure call so its brace cannot be confused with the control-flow body.

## Patterns

The same core pattern vocabulary appears in `match`, `if ... is`, `while ... is`, and `let ... else`.

```blood
match status {
    .Open => "open",
    .Routed(route) if route >= 10 => "long route",
    .Routed(_) => "route",
    .Paid { at } => "paid at $at",
}
```

| Pattern or form | Purpose |
| --- | --- |
| `.Variant`, `.Variant(x)`, `.Variant { field }` | Match a variant and optionally bind its payload. Qualified variant patterns are also accepted. |
| `_` | Match anything without binding it. |
| `Row { field, .. }` | Bind selected fields and ignore the rest. |
| `pattern_a | pattern_b` | Match either alternative. |
| `pattern if condition` | Add a read-only guard; the arm applies only when both pattern and guard succeed. |
| `(a, b)` | Destructure a tuple. |
| Literal or constant | Match a particular value. |

In a struct or variant pattern, a braced field shorthand such as `{ CONST }` always binds a local named `CONST`; it does not match a constant or unit variant with that name. Write `{ CONST: CONST }` to match the existing constant instead. This applies in `match`, `is`, `let`, `catch`, and `quote` patterns.

A `match` must be exhaustive. Naming every variant keeps future additions visible; a final `_ => ...` handles everything not named earlier. Guards must be pure and read-only: they cannot assign, mutate, move, defer, fail, or call operations requiring services.

Use `if value is .Some(x)` when one successful case and a shared fallback are enough. `if value is .Some(x) && x > 0` makes the bound `x` available to the guard and true branch. `is` binds more tightly than `??`, so parenthesize a fallback expression before testing it.

Use `let ... else` when a failed pattern should leave the current path:

```blood
let .Some(value) = optional else {
    return
}
```

For an owned value whose payload should be consumed, `match move value { ... }` makes that ownership transfer explicit. Blood v0.0.30 has no range or slice patterns; use ordinary comparisons, guards, or explicit slicing logic instead.

## Generics, traits, and refinement types

### Generic definitions and inference

A type parameter appears in angle brackets, with trait bounds after `:`:

```blood
pub fn larger<T: Ord>(move a: T, move b: T) -> T { if a >= b { a } else { b } }
pub struct Reading<T> { pub id: u64, pub value: T }
```

Blood infers type arguments from arguments and expected result types. Write `no_reading<u64>()` only when context cannot determine the argument. Type arguments follow the function name directly; there is no `::<T>` form.

Unmarked `<T>` has an implicit `Discard` bound on a `fn`, `trait`, or `impl` header. `<T: ?Discard>` relaxes it for code that can handle linear values and must then account for consuming them. A `struct`, `enum`, or refined `type` header has no implicit `Discard` bound; write `<T: Discard>` on a data type only when that restriction is part of its contract.

### Traits and implementations

A trait declares required operations, using `Self` for the implementing type. An `impl` supplies them:

```blood
pub trait Acceptable {
    fn acceptable(value: Self) -> bool;
}
impl Acceptable for u64 {
    fn acceptable(value: u64) -> bool { value >= 60 && value <= 100 }
}
```

A bound such as `<T: Acceptable>` makes the trait's operations available in generic code. Implementations for different concrete types can coexist.

`==` and `!=` dispatch through `std.Eq`; `<`, `<=`, `>`, and `>=` dispatch through `std.Ord`. These are Blood's only operator traits. Arithmetic and bitwise operators remain built in and are not overloadable.

There are **no trait objects in v0.0.30**: the compiler rejects `dyn Trait`. Use a generic parameter with a trait bound, a closed enum of alternatives, or a service with replaceable layers, depending on whether the variation belongs in a type, data model, or runtime environment.

### Refined types

A refinement attaches an invariant to a base type:

```blood
pub type Percent = u64 where self <= 100
```

`Percent.check(raw)` returns `Option<Percent>` for runtime validation. Direct construction such as `Percent(raw)` requires the invariant and traps if it is violated. A simple invalid literal may instead be rejected statically as `contract_violation_static`.

Widening a refined value to its base type does not recheck it. Narrowing a base value requires proof or a checked constructor. A refined type does not automatically inherit the base type's trait implementations, and `@derive` is not supported directly on a refined `type` in v0.0.30; write the required implementations explicitly.

See [Generics, Traits, and Refinement Types](../guide/generics-and-refinements.md) for the distinction between Boolean validation, type invariants, and function contracts.

## Ownership, views, and origins

Blood's ownership rule is **one writer or many readers**. A read view may coexist with other readers; mutation and moving require no conflicting live view. Loans normally end at the view holder's last use rather than at the end of its lexical block.

### Ownership categories

| Declaration or type | Rule |
| --- | --- |
| `@derive(Copy)` on a struct or enum | Ordinary use copies the value when its fields support `Copy`. |
| `linear struct` or `linear enum` | The value must be consumed exactly once. |
| Any other ordinary owning type | Affine: move it or make an explicit independent `.clone()`. |

`.clone()` duplicates an owner. `.to_owned()` turns suitable views into owners, and a slice can use `.to_vec()`. `Copy`, `Clone`, `Discard`, and the other structural capabilities are decided from a type's parts; `.clone()` is built in and is not a trait to derive or implement manually.

### Views and holders

An **owner** releases its contents. A **view** reads storage owned elsewhere. A **holder** is a local, field, collection, or return value that holds a view. Moving a view into another holder does not move or clone the underlying owner.

Common view-producing operations include indexing, `get_view`, range slicing, and `view_of()`. By contrast, `get_cloned` and the standard `Vec.get` return owned values. Direct indexing still traps on invalid bounds; choosing a view does not make an invalid index safe.

Views do not keep their lenders alive. A view of a local owner cannot escape that owner's scope, and a conflicting write must wait until every holder that can still read the view has reached its last use.

### Returned origins with `from`

A function that returns a view of a parameter records the possible source in a `from` clause:

```blood
pub fn entry_tag(entry: str) -> view str from { entry } {
    entry[0..4]
}
```

The caller must keep `entry` alive while using the returned view. Multiple possible inputs can be listed as `from { a, b }`. This clause records an origin ceiling; it does not extend a lender's lifetime or turn the view into an owner. Blood needs no separate lifetime-annotation syntax for these relationships.

Return an owned clone when the result must outlive its lender:

```blood
pub fn owned_tag(entry: str) -> str {
    entry[0..4].clone()
}
```

### Linear cleanup and structured exits

`defer action` registers cleanup for ordinary block fallthrough, `return`, `?`, `fail`, `break`, and `continue`. Multiple deferred actions run in reverse registration order. `errdefer action` runs only on failure and cannot itself fail. Traps skip deferred actions in v0.0.30.

Linear values make consumption mandatory rather than optional; dropping them is not a substitute for their consuming release operation. Generic code that accepts them uses `?Discard` and must return or consume each value on every path. See [Ownership and Views](../guide/ownership.md) and [Structured Concurrency](../guide/concurrency.md) for checked ownership and cleanup examples.

## Services, layers, and `provide`

A **service** declares operations. A **layer** implements one or more services. A **bundle** groups layers under one name. The `needs { ... }` rows introduced in [Typed failures and traps](#typed-failures-and-traps) declare the authority these definitions satisfy. This focused example uses all three declaration forms:

```blood
pub service Greeter default Greeter.Plain {
    fn greet(name: str) -> str;
}

pub layer Greeter.Plain: Greeter {
    fn greet(name: str) -> str {
        "hello $name"
    }
}

pub bundle Quiet = { Greeter.Plain }

pub fn greeting(name: str) -> str needs { Greeter } {
    Greeter.greet(name)
}

test "uses the selected layer" {
    provide { Quiet } {
        assert greeting("Blood") == "hello Blood"
    }
}
```

Service operations are signatures ending in `;`; layer operations provide bodies. A layer operation may narrow or omit the service operation's failures, never widen them.

A `provide { LayerA, LayerB } { ... }` block selects implementations for a lexical body. Roots such as `main` and tests normally choose providers there, while helpers declare their requirements with `needs`. A root does not repeat services it provides itself in its own `needs` row. Root providers do not let a helper omit its own declaration.

Write a single-service layer bare in the provider list; `Service = Layer` is available when disambiguation is needed. Within one `provide`, layer dependencies are ordered for construction, and stateful layers are dropped in reverse construction order. A service may name a `default` layer that a suitable `main` can construct automatically. In v0.0.30 this automatic path is limited to defaults without parameters, failing setup, or layer setup and cleanup steps; tests select their implementations explicitly with `provide`.

Missing authority or a missing provider is a compile-time wiring error, not a recoverable failure. Package `caps` separately limit which providers a package may select. See [Effects and Services](../guide/effects.md) for live and replacement layers and [Packages and Application Structure](../guide/packages.md) for the capability boundary.

## Derivation and key attributes

### `@derive`

`@derive(...)` asks the compiler to generate implementations from a declaration:

| Derived name | Result |
| --- | --- |
| `Eq` | Field-by-field equality; enum tags participate. |
| `Ord` | Lexicographic ordering; enum variant position participates. |
| `Hash` | Hashing from fields in order, with the enum variant position included. |
| `Show` | Human-readable text for interpolation and diagnostics. |
| `Default` | A default value from field defaults, or an enum variant marked `@std.Default(default)`. |
| `Copy` | Marks a struct or enum as bitwise-copyable when its parts support that structural capability. |
| `std.Json` | JSON encoding and decoding implementations for `std.json`. |

Every participating field or payload must support the requested derived behavior. `Copy` is a structural marker, not permission to copy an arbitrary owner. Do not write `@derive(Clone)` or a manual `impl std.Clone`; cloning is built in and structurally determined. Other structural marker traits likewise do not accept handwritten implementations.

Derivation is compile-time code generation. Use `blood show --expanded TYPE` to inspect the resulting implementations; generated variable names and exact expansion text are implementation details, not stable APIs. Custom derivers use the `@deriver(...)` registration and `std.meta` APIs, which are a separate metaprogramming topic.

### Attributes commonly encountered in source

| Attribute | Purpose and boundary |
| --- | --- |
| `@derive(...)` | Generate the implementations described above. Package-specific derivers also exist; inspect their trait documentation. |
| `@std.Json(rename: "wireName")`, `@std.Json(omit_empty)` | Configure JSON derivation on a type, variant, or field. Inspect all current options with `blood show std.json.Attrs`. |
| `@std.Default(default)` | Select the variant used by derived `Default` on an enum. |
| `@timeout(ms: 5000)` | Bound a test's execution time. It does not repair a blocked protocol. |
| `@overflow(wrap)` / `@overflow(trap)` | Select wrapping or checked arithmetic for a function. Wrapping affects `+`, `-`, `*`, unary `-`, and shift-count masking; division and remainder remain checked. `trap` is the default. |
| `@budget(max_steps: ..., max_heap_allocs: ..., max_buffer_copies: ...)` | Enforce a budget. A violation is a compile-time error in `const` and a runtime trap in `fn`. |
| `@inline`, `@inline(always)`, `@inline(never)`, `@cold` | Optimization controls or hints, not changes to language semantics. |
| `@repr(C)`, `@repr(transparent)` | Select an FFI representation where supported. These do not by themselves authorize native code. |
| `@export("external_name")` | Export a function through the C ABI, subject to the package's FFI declaration and export restrictions. |

Attribute targets and arguments are attribute-specific. Use `blood guide perf` for budgets and optimization, `blood guide ffi` for representations and exports, and `blood show --docs` for a deriver's accepted options rather than transferring one attribute's syntax to another.

## Checked companions

The complete programs behind this reference remain in the checked example packages rather than being duplicated here:

| Topic | Guide | Example source |
| --- | --- | --- |
| Values, signatures, and loops | [Values, Functions, and Control Flow](../guide/values-and-control-flow.md) | [`numberlab`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/numberlab/main.blood) |
| Structs, enums, methods, and patterns | [Structs, Enums, and Pattern Matching](../guide/structs-and-enums.md) | [`parceldesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/parceldesk/main.blood) |
| Typed failures and recovery | [Failures and Error Handling](../guide/failures.md) | [`ferrydesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/ferrydesk/main.blood) |
| Ownership, views, and origins | [Ownership and Views](../guide/ownership.md) | [`readinglog`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/readinglog/main.blood) |
| Generics, traits, and refinements | [Generics, Traits, and Refinement Types](../guide/generics-and-refinements.md) | [`qualitydesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/qualitydesk/main.blood) |
| Services and providers | [Effects and Services](../guide/effects.md) | [`notedesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/notedesk/main.blood) |
| Derivation and JSON field attributes | [Compile-Time Derivation](../guide/derive.md) | [`profilecard`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/profilecard/main.blood) |
