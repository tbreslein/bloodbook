# Common Traps and Current Gaps

This chapter is a symptom-first catalog for **Blood v0.0.28**. It separates three situations that need different responses: the compiler refuses a definition, an operation traps at runtime, or the current language has no requested feature. Blood is pre-alpha, so these are pinned-version observations rather than permanent language promises.

Start with the first diagnostic; later errors can be consequences of it. `blood guide traps` is the compact card, while `blood check` checks the whole package rather than only definitions reached by a test. The companion packages contain passing code; [`scripts/check.sh`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/scripts/check.sh) derives deliberate mistakes from them and adds focused probes for the behavior summarized here.

| Situation | What it means | Where to start |
| --- | --- | --- |
| **Compile-time refusal** | No definition runs. The diagnostic may come from loading, checking, or ownership analysis. | Fix the named rule or declaration; do not turn it into runtime input handling. |
| **Runtime trap** | An operation's requirements were violated. `try` and `catch` handle declared failures, not traps. | Validate at the boundary, establish the invariant, or choose an operation with a recoverable result. |
| **Current gap** | The requested spelling, API, or guarantee does not exist in v0.0.28. | Use the current form below rather than searching for a hidden compatibility feature. |

[Failures and Error Handling](../guide/failures.md) explains recoverable `fails`, `?`, `??`, and `catch`. The [Language Reference](language.md#typed-failures-and-traps) gives the full distinction between those failures and traps.

## Compiler refusals

### Syntax, names, and inference

| Symptom or diagnostic | What happened | Remedy |
| --- | --- | --- |
| `old_syntax` at `let mut` | Local `let` bindings are already mutable until borrowed. | Write `let remaining: u64 = limit`, then assign normally. Keep `mut` for parameter and call-site modes. |
| `untyped_literal` | A numeric or collection literal has no type cue, as in `let values = [1, 2, 3]`. | Add an expected type such as `let values: Vec<u64> = [1, 2, 3]`, or a suffix such as `5u64` where that resolves the expression. |
| `unbound_name` at `Some(x)` or `Ok(x)` | A bare variant constructor is not a function name. | Use `.Some(x)` when the enum type is known, or `Option.Some(x)` when it is not. Use `.None`, `.Ok(value)`, and `.Err(error)` likewise. Check variant capitalization too. |
| `dot_call` for an unknown method | The receiver has no method with that spelling. | Check the name with `blood map --sig` or `blood show --docs`; for `.iter()`, see [Current gaps](#current-gaps-and-their-current-forms). |
| `syntax_error` at `/* ... */` | Blood accepts only `//` and `///` comments. | Write one `//` comment per line, or `///` for documentation on the following definition. |
| `syntax_error` for a trailing closure in a control-flow header | The closure's brace and the `if`, `while`, `match`, or `for` body are ambiguous. | Parenthesize the call: `if (values.filter { x => x > 0 }).len() > 0 { ... }`. |
| `loop_arity_mismatch` | `continue(...)` does not supply every state value declared by `loop (...)`. | Pass every next value in declaration order. For `loop (i: u64 = 0, acc: u64 = 0)`, use `continue(i + 1, acc + i)`. |
| `infinite_loop_without_type` | A stateful loop has no reachable `break`, `return`, or other exit that determines a result. | Add the intended exit, or use a `while` loop when no result is needed. |

The `numberlab-invalid` and `styleguide-inference` script probes temporarily introduce `let mut` and an unconstrained literal into the otherwise passing [`numberlab`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/numberlab/main.blood) and [`styleguide`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/styleguide/styleguide_tests.blood) packages. [Mutable locals and `while`](../guide/values-and-control-flow.md#mutable-locals-and-while), [A stateful `loop` with a value](../guide/values-and-control-flow.md#a-stateful-loop-with-a-value), and [Closures](language.md#closures) develop the corresponding rules.

### Ownership, views, and regions

| Symptom or diagnostic | What happened | Remedy |
| --- | --- | --- |
| `use_after_move` | A non-`Copy` owner was read after `move` transferred it. | Borrow instead, clone before the move when two owners are required, or reassign the local before reading it again. |
| `moved_read_param` | A function moved a value out of a plain read-borrowed parameter, including returning it as an owner. | Declare `move parameter: T` and pass `move value`, or return/store `parameter.clone()` when the caller keeps its owner. |
| `convention_mismatch` at a free-function call | A declared `mut` or `move` argument was not marked at the call site. | Write `f(mut entries)` or `f(move draft)`. A dot receiver supplies `mut` automatically; other arguments do not. |
| `live_view` | Mutation or a move conflicts with a view that will be read again. | Finish the view's last use first, or clone when an independent owner is genuinely needed. |
| `view_escapes` | A view of a local owner would outlive that owner. | Keep the view inside the lender's scope, return a view of a borrowed parameter with the correct `from` clause, or return an owned `.clone()`. |
| `region_escape_return` | A slice or view leaves the `provide { std.mem.Arena }` block that supplies its storage. | Keep the scan inside the block, or return an owned value with `.to_owned()` or `.clone()`. An arena does not extend a view's lifetime. |
| `move_from_index` | Code attempted to move an element directly out of indexed storage. | Borrow or clone the element, or use `std.Vec.replace(mut values, i, move replacement)` / `std.Vec.take(mut values, i)` when the operation must move an element out. |

These are ownership errors, not requests to add clones everywhere. The borrow-first choice is usually the smallest correction; cloning buys an independent owner and has a real cost. The checked [`readinglog`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/readinglog/main.blood) package exercises the borrow, clone, and move alternatives. See [Two intentional ownership mistakes](../guide/ownership.md#two-intentional-ownership-mistakes), [A local view cannot escape](../guide/ownership.md#a-local-view-cannot-escape), and `blood guide ownership` for origins and region confinement.

### Failures, services, and contracts

| Symptom or diagnostic | What happened | Remedy |
| --- | --- | --- |
| `unhandled_failure` | `?`, `try`, or `fail` can produce an error the current signature or `catch` does not cover. | Handle that error, propagate it with `_ => ?`, or add its type to `fails { ... }`. Do not convert an invariant violation into a failure merely to avoid a trap. |
| `service_wiring` | A helper omitted required `needs`, a root did not select a provider, or package capabilities disallow the selected live layer. | Declare authority on each helper, `provide` layers at the root, and review `caps` separately. A root provider does not remove a helper's `needs` declaration. |
| `missing_provider` | A selected layer itself needs a service that the same provider stack does not supply. | Add its dependency to the `provide` stack, or declare the requirement one level up. |
| `contract_violation_static` | The compiler can already see that a refined value or contract is invalid. | Correct the value or establish the invariant; use `.check(raw)` when runtime input may be invalid. |
| `totality_violation` | A `requires`, `ensures`, or `where` rule reached a function the compiler cannot prove always returns. Recursion, loops, effects, and some concrete trait implementations can prevent that proof. | Keep contract expressions pure and visibly total. A generic definition may pass `blood check`, yet `build`, `run`, or `test` can still refuse a concrete specialization whose comparison or other called method is not provably total. |

The `notedesk-undeclared`, `notedesk-unprovided`, and `qualitydesk-literal` script probes derive service and static-contract refusals from the otherwise passing [`notedesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/notedesk/main.blood) and [`qualitydesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/qualitydesk/main.blood) packages. See [Two ways to get `service_wiring`](../guide/effects.md#two-ways-to-get-service_wiring), [Keep the capability boundary honest](../guide/effects.md#keep-the-capability-boundary-honest), and [Refinements are not function contracts](../guide/generics-and-refinements.md#refinements-are-not-function-contracts).

## Silent pattern binding

A braced field shorthand compiles as a binding rather than a refusal: in v0.0.28, `{ CONST }` in a struct or variant pattern always binds a local named `CONST`, even when a constant or unit variant has that name. Write `{ CONST: CONST }` when you mean to match the existing constant, or use a lowercase binding name. See [Patterns](language.md#patterns).

## Runtime traps and conversion surprises

A trap stops the current execution path. In v0.0.28, a built program exits **101** on a trap and **1** on an uncaught declared failure; a native test reports either as a failed test with status 1. These are current command-line behaviors, not a stable cross-version API.

| Symptom | Trap or report | Remedy |
| --- | --- | --- |
| `+`, `-`, `*`, or unary `-` exceeds the integer range | `integer_overflow` | Validate the domain, use `checked_*` for a typed failure, choose `saturating_*`, or explicitly select wrapping arithmetic. Release builds retain overflow checks. |
| Division by zero, signed `MIN / -1`, or `MIN % -1` | `division_by_zero`; signed overflow reports `integer_overflow` | Validate the divisor and signed boundary. `@overflow(wrap)` does not make these operations safe. |
| Shift count is at least the integer width | `shift_out_of_bounds` | Validate the count, or deliberately use `@overflow(wrap)` when masked shift counts are the intended semantics. |
| `values[i]` or a slice has invalid bounds | `bounds_check` | Check bounds, or use `get_view`, `get_cloned`, or `get` according to the ownership and absence behavior needed. |
| A string slice cuts through a UTF-8 scalar value | `utf8_boundary` | Use byte offsets that are character boundaries, `floor_char_boundary`, or character-aware iteration. A `str` is valid UTF-8; that does not make every byte offset a valid slice endpoint. |
| A function precondition or postcondition is false | `requires_violation` / `ensures_violation` | Establish the precondition, fix the implementation, or validate recoverable external input before calling. |
| An `assert` is false in a native test | `blood failure: assert failed`; the test fails | Correct the code or expectation. Assertions check invariants and tests; they are not a replacement for typed input-validation failures. |
| A numeric `to_*` conversion produces an unexpected value | No trap: conversions can wrap or saturate instead of rejecting the input | Validate or clamp before converting. See [Numbers, conversion, and parsing](standard-library.md#numbers-conversion-and-parsing) for the canonical conversion and checked-arithmetic rules. |
| A `@budget` limit is exceeded in a runtime `fn` | `step_budget_exceeded`, `heap_budget_exceeded`, or `buffer_copy_budget_exceeded` | Measure and adjust the workload or intentional limit. Put an allocation-checking budget on a test wrapper rather than a hot leaf; budgets also stop inlining. A `const` budget violation is a compile-time error instead. |

The `labelpress-bad-boundary` script probe temporarily appends the invalid-boundary test to the otherwise passing [`labelpress`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/labelpress/main.blood) package; that failing test is not in the package source. Contract traps have focused process-level checks beside the [Language Reference](language.md#function-contracts). For budget and overflow controls, see `blood guide perf`; for text boundaries, see [Text slices must stop on UTF-8 boundaries](../guide/text-and-bytes.md#text-slices-must-stop-on-utf-8-boundaries).

**Deferred cleanup does not run after a trap.** `defer` and `errdefer` run on their documented structured exits, including `return`, `?`, and `fail`, but a trap skips them. Keep operations that can trap outside a protocol that requires deferred cleanup to restore safety, and use recoverable failures where unwinding is part of the design. See `blood guide effects` and [Structured Concurrency](../guide/concurrency.md) for cleanup and task-lifecycle boundaries.

## Hidden copies and collection traps

| Symptom | Concise remedy |
| --- | --- |
| A lookup clones when only a read was intended, including behind `??` | Fallback handling does not change lookup ownership. Use a view for a temporary read or make the clone intentional; see [Lookup, failure, and predicates](naming.md#lookup-failure-and-predicates). |
| `Vec.slice` allocates, or `to_str().clone()` copies an already-owned result | Borrow with `values.view_of()[a..b]`, and drop the redundant clone after `to_str()`. See [Slices are views too](../guide/ownership.md#slices-are-views-too) and [Borrow, copy, consume, or construct](naming.md#borrow-copy-consume-or-construct). |
| A vector is unavailable after its iteration | The consuming loop transferred ownership. See [Expressions and control flow](language.md#expressions-and-control-flow) for source modes; clone only when two owners are required. |
| Removal changes subsequent order or shifts elements | Choose the operation whose order guarantee and cost fit the workload; see [Removal names state their order guarantee](naming.md#removal-names-state-their-order-guarantee) and [Choose the removal-order behavior](../guide/collections-and-iteration.md#choose-the-removal-order-behavior). |

The `stockroom-reordered` script probe temporarily replaces `shift_remove` with `remove` in the otherwise passing [`stockroom`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/stockroom/main.blood) package to pin the resulting test failure. [Borrowed, mutable, and consuming vector loops](../guide/collections-and-iteration.md#borrowed-mutable-and-consuming-vector-loops) provides the detailed iteration examples.

## Current gaps and their current forms

These are absences in v0.0.28, not feature switches to enable:

| Wanted feature | Current form |
| --- | --- |
| `import` or `use` declarations | Add package dependencies in `package.blood`. Qualify external names such as `std.text.trim(text)` unless `@prelude` supplies a bare name; same-package functions can still be called bare. |
| An `as` cast | Use an explicit conversion such as `value.to_u8()` or `value.to_u64()`; check its edge behavior in [Numbers, conversion, and parsing](standard-library.md#numbers-conversion-and-parsing). |
| `Map.iter()` or `Vec.iter()` | Iterate directly with `for x in values`, borrow `view_of()`, `keys_view()`, `values_view()`, or `items_view()`, or use `for_each`, `map`, `filter`, and `fold` where their signatures fit. |
| A capturing closure stored in a local or struct field | Pass a closure literal directly into a compatible callback argument. A stored function value (`fn(T) -> R`) cannot capture, and callbacks cannot declare their own failure set; a compatible callback type can forward `fails E`. |
| Guaranteed tail calls | Write an explicit `loop` with `continue(...)` for unbounded iteration. Do not rely on recursive tail position to bound stack use. |
| `String` and `Substring` types | Use owning `str`, borrowed `view str` or `[u8]`, and `std.bytes.Bytes` for an owned byte buffer. `String` is not an alias to add, and text slices are views rather than a separate `Substring` type. |

[Source files, namespaces, and visibility](language.md#source-files-namespaces-and-visibility), [Closures](language.md#closures), and [Text, bytes, and paths](standard-library.md#text-bytes-and-paths) give the corresponding language and library boundaries.

## Security and trust boundaries are not traps to test away

Security boundaries need their canonical warnings rather than a troubleshooting summary. See [Unseeded hashing is a security boundary](standard-library.md#unseeded-hashing-is-a-security-boundary), the [Security and trust checklist](standard-library.md#security-and-trust-checklist), and `blood guide ffi` for the current limitations and production-safety warnings.
