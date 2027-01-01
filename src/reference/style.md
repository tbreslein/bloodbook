# Style and Idioms

Good everyday style makes Blood's ownership, control flow, and state choices easier to see. These are useful defaults, not formatting dogma: keep an explicit form when it communicates a boundary or makes a difficult case clearer. `blood guide style` is the compact companion to this chapter.

Except for the one fragment marked invalid, the snippets below are checked declarations or local-body excerpts from the [`styleguide`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/styleguide/main.blood) package for Blood v0.0.30. The [Language Reference](language.md) gives the underlying rules.

## Let bindings and tail results stay direct

| Prefer | Avoid unless it adds information |
| --- | --- |
| Plain `let` when the initializer or use fixes the type | Repeating binder types, generic arguments, and numeric suffixes |
| A tail expression for the ordinary result | `return` at the normal end of a function |
| One statement per line, ordinarily without `;` | Several semicolon-separated actions on one line |

**Avoid — valid, but dense:**

```blood
{{#include ../../examples/styleguide/main.blood:dense}}
```

**Prefer:**

```blood
{{#include ../../examples/styleguide/main.blood:tail}}
```

The second version leaves out a type that `len()` already determines, separates the two actions, and leaves the result at the tail. Blood v0.0.30 accepts semicolons and the explicit `return`, but they add punctuation without clarifying this function. Keep `return` for an actual early exit; it remains useful when later work should be skipped.

Inference does not mean removing every local annotation. Empty collections and unconstrained numeric literals need a cue, and public signatures should continue to state their types:

```blood
{{#include ../../examples/styleguide/styleguide_tests.blood:inference_cues}}
```

**Invalid in v0.0.30 as a standalone binding without an element-type cue:**

```blood
let values = [1, 2, 3]
```

The compiler rejects this with `untyped_literal`. A binding such as `let values: Vec<u64> = [1, 2, 3]` fixes both the collection and element types. In another context, an expected parameter type or a suffix such as `0u8` may supply the missing information. Use inference to remove repetition, not to obscure a boundary.

## Make exclusive states explicit, then match concisely

Two Boolean fields can represent combinations that the domain does not allow.

**Avoid when the states are mutually exclusive:**

```blood
{{#include ../../examples/styleguide/main.blood:flags}}
```

This contradictory value is accepted, so every consumer must decide what it means:

```blood
{{#include ../../examples/styleguide/styleguide_tests.blood:contradictory_flags}}
```

**Prefer one variant per meaningful state:**

```blood
{{#include ../../examples/styleguide/main.blood:state}}
```

The enum makes “open and locked at once” unrepresentable, moving that rule from repeated checks into the data model. Do not replace independent facts with an enum merely because they are Booleans; a door's `open` and `alarm_enabled` flags may genuinely vary independently. Enums help when exactly one alternative should exist.

Once the expected enum type is known, leading-dot variants avoid repeating its name.

**Avoid — valid, but repetitive:**

```blood
{{#include ../../examples/styleguide/main.blood:state_qualified}}
```

**Prefer:**

```blood
{{#include ../../examples/styleguide/main.blood:state_concise}}
```

Naming every variant keeps the `match` exhaustive, so adding a variant makes this function visible to the compiler. For one interesting case and a shared fallback, `if selected is .Some(value)` is smaller than a two-arm `match`; use a full `match` when each alternative deserves distinct treatment. Qualify a variant when no expected type determines it, and use `match move value` when the point is to consume an owned payload.

## Borrow for a read; clone or move deliberately

| What the code needs | Idiom | Consequence |
| --- | --- | --- |
| Read an element for now | Indexing or `get_view` | Borrows the lender; a live view can delay conflicting mutation. |
| Keep an independent owner | `.clone()` or `get_cloned` | Duplicates the value, with no continuing borrow. |
| Hand over the final owner | `move` | Transfers ownership; the old binding cannot be used until reassigned. |

Start with a borrow when it expresses the whole operation. Clone when two independent owners are a requirement, not merely to silence a borrow diagnostic; move when the caller is finished with its owner. The checked [`readinglog`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/readinglog/main.blood) example exercises these choices, and [Ownership and Views](../guide/ownership.md) explains last uses and returned views.

## Use comprehensions for one collection pipeline

**Avoid — an explicit loop for a single filter and transform:**

```blood
{{#include ../../examples/styleguide/main.blood:names_loop}}
```

**Prefer:**

```blood
{{#include ../../examples/styleguide/main.blood:names_comprehension}}
```

The comprehension states directly which elements belong in the result and how each is transformed. The `.clone()` remains necessary: `entries` is borrowed, while the new `Vec<str>` must own its names. Removing the loop scaffolding does not remove ownership costs.

An explicit loop is often clearer when the body updates several accumulators, changes elements in place, exits early, or has nontrivial failure handling. Choose the form that exposes the actual workflow rather than compressing every loop into one expression.

## Make visibility and file boundaries intentional

| Prefer | Avoid |
| --- | --- |
| Explicit `pub` for exports and `priv` for implementation details | Relying on bare items being public in v0.0.30 |
| Files grouped by responsibility within one package and namespace | A manifest for every folder |
| A new package for a real dependency, capability, FFI, or optional-dependency boundary | Splitting packages only to shorten files |

Write the intended boundary at each declaration. Use files to group related definitions and internal folders as those groups grow; reserve another `package.blood` for a separate API, dependency, or authority boundary. [Packages and Application Structure](../guide/packages.md) provides checked file-layout examples and the exact v0.0.30 visibility rules.

## Tie cleanup to structured exits

Use `defer` when cleanup must happen on every structured exit and `errdefer` when only failure needs it. In this checked example, `Scratch` is linear, so every path must consume it exactly once:

```blood
{{#include ../../examples/styleguide/main.blood:cleanup_types}}
```

```blood
{{#include ../../examples/styleguide/main.blood:cleanup}}
```

The success path closes `scratch` explicitly and records `closed temporary`, `worked`, then `finished`. The failure path runs the `errdefer` close and then the `defer`, recording `closed temporary` and `finished`. The failure-only action does not also run on success. Deferred actions run in reverse registration order on fallthrough, `return`, `?`, `fail`, `break`, and `continue`; `errdefer` cannot itself fail.

For one owner on a straight-line path, an explicit final close may be simpler. Deferred cleanup earns its place when early exits would otherwise duplicate or miss cleanup. In v0.0.30, traps skip deferred actions, so these forms are not a trap-recovery mechanism.

## Choose fluent configuration and callbacks where they clarify scope

A fluent chain is useful when several named changes should read as one configured value:

```blood
{{#include ../../examples/styleguide/styleguide_tests.blood:fluent}}
```

`VerdictConfig` is `Copy`, so these `with_*` steps borrow the receiver and leave `base` reusable. An owning configuration receiver normally takes `move` instead; read the signature rather than assuming every fluent step has the same ownership behavior.

For one field, struct update can be more direct:

```blood
{{#include ../../examples/styleguide/styleguide_tests.blood:one_change}}
```

Prefer whichever form makes the changed fields and ownership easiest to see. A chain is not an improvement if it only hides an ordinary record construction.

Callbacks answer a different problem: an API can bracket a body with shared setup and completion. This helper takes the builder first, its option next, and the callback last:

```blood
{{#include ../../examples/styleguide/main.blood:section_helper}}
```

**Avoid when the bracketing should belong to the helper:**

```blood
{{#include ../../examples/styleguide/styleguide_tests.blood:manual_section}}
```

**Prefer the scoped call:**

```blood
{{#include ../../examples/styleguide/styleguide_tests.blood:callback_section}}
```

The callback form keeps the heading and footer around the body and lets the helper own that sequence. It is useful for scoped mutation, traversal, and builder APIs. For a single value or fixed straight-line sequence, direct calls or a value record are usually clearer; a callback for every operation would add ceremony rather than structure.

## Checked companion

The complete package, including all valid “avoid” forms and the tests for cleanup, configuration, and callbacks, is available as [`examples/styleguide`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/styleguide/package.blood). Its focused checks are:

```sh
cd examples/styleguide
blood check
blood lint
blood test
blood run
```
