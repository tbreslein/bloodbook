# Naming and API Conventions

A Blood name is a short contract with its caller. The central rule is **one meaning, one word; one word, one promise**: reuse a word for the same idea, and do not make it promise borrowing in one API and consumption in another. `blood guide naming` is the compact companion to this chapter.

Names are the quick guide, not the whole contract. The signature still determines ownership, failure, and required services; use `blood map --sig` or `blood show --docs` when those details matter.

## Paths and casing

| Name | Convention | Example |
| --- | --- | --- |
| Files, functions, and fields | `snake_case` | `parse_row`, `retry_count` |
| Types and enum variants | `UpperCamel` | `Request`, `Open` |
| Application folders and package names | `kebab-case` | `image-cache` |
| Test files | `*_tests.blood` | `namingguide_tests.blood` |

The qualified path is already part of the name. Write `csv.parse_row`, `sql.Error`, and `noise.Basis`; repeating the package or owner in the final component is stutter. Library namespaces use dotted, snake_case paths such as `ui.desktop`. [Packages and Application Structure](../guide/packages.md) covers the corresponding file and manifest layout.

## Borrow, copy, consume, or construct

| Prefix or name | Promise to the caller |
| --- | --- |
| `as_*` | Borrow the receiver to read the same data another way by default; the result may be a view or an `Option` from a tagged value. |
| `to_*` | Borrow the receiver and return an owned value, normally by copying. |
| `into_*` | Consume the receiver, often so its storage can be reused. |
| `from_*` | Construct or validate a value from the supplied input. |
| `clone` | Make an independent owner explicitly. |

For example, `Bytes.to_str()` borrows and copies, while `Bytes.into_str(move bytes)` consumes the buffer. Both declare failure in `fails`; the conversion prefix does not hide it.

`to_*`, `into_*`, and `from_*` may all declare `fails`. Do not add `try_from_*` merely to signal validation. A failed consuming conversion must either dispose of the input's ownership or return a `Result` that still holds the input.

Legacy copying `as_str` and `as_str_view` are exceptions to that default and are being retired. Confirm an unfamiliar conversion's signature rather than inferring ownership from its spelling alone. [Ownership and Views](../guide/ownership.md) explains the underlying borrow, clone, and move rules.

## Mutation, removal, and lifecycle

| Name | What it tells you |
| --- | --- |
| `sort()` | Sort the receiver in place. Clone first only if the original order must survive. |
| `trim()` | Return an owned copy; this is a current exception to the usual in-place mutation verb pattern. |
| `with_*` | Return a configured receiver: borrow a `Copy` receiver, or consume an owning one. |
| `with_capacity` | Construct with reserved capacity; here `with_` is not a configuration step. |
| `timeout()` | Read a property with a bare noun, not `get_timeout()`. |
| `take()` | Move out a value and leave a default or empty slot. |
| `pop()` | Shorten a collection by removing its last element. |
| `remove(k)` | Remove the selected element or entry. |
| `finish` | Complete a builder. |
| `close` | Release a handle or finish its lifecycle. |

Most `close` operations consume their handle, as `std.os.close(move fd)` does. `std.sync.Channel.close(ch)` deliberately borrows instead: live sinks observe `Closed` while the owner can still drain buffered items. Read the lifecycle signature before assuming that one spelling always implies the same ownership mode.

### Removal names state their order guarantee

```blood
{{#include ../../examples/namingguide/namingguide_tests.blood:removal}}
```

Both calls return `Bo`. `remove` shifts every later name down and preserves their order. `swap_remove` moves the last name into the gap, so `Dee` now precedes `Cam`; the longer name signals the guarantee being given up. Both operations mutate their vector and fail with `NotFound` for an invalid index.

## Lookup, failure, and predicates

For map-style lookup, the suffix separates absence from ownership:

| Call | Miss | Hit |
| --- | --- | --- |
| `m.get(k)` | Fail with `NotFound` | Return an owned clone |
| `m.get_view(k)` | `.None` | `.Some` containing a borrow |
| `m.get_cloned(k)` | `.None` | `.Some` containing an owned clone |
| `m.lookup(k)` | `.None` | `.Some` containing an owned clone |

`m.get(k) ?? fallback` supplies a default on a miss, but still clones on a hit. Use a view when a borrow is enough, and make cloning visible when the result must own its value.

Reserve `try_*` for an immediate non-blocking or non-growing attempt, such as `try_send` or `Vec.try_push`. It is not a general marker for “this can fail.” Recoverable failures belong in `fails`, and required services belong in `needs`.

Questions use predicate forms such as `contains(x)`, `has_body()`, `is_open()`, and `is_empty()`. Use `len()` for an element count and spell out `capacity()` rather than `cap()`.

## Options, configuration, context, and errors

| Name | Role |
| --- | --- |
| `Options` | Defaulted choices for one call or operation |
| `Config` | Longer-lived settings |
| `Context` | Request-scoped information, not a hiding place for ambient services |
| `Error` | A typed recoverable failure |

Spell out `Options`, `Config`, and `Context` in new names rather than `Opts`, `Cfg`, or `Ctx`, and prefer `Control` and `Error` over `Ctrl` and `Err` suffixes. Capabilities that a function needs should remain visible in `needs`, not become undocumented fields in a context object. The `banned_knob_name` lexicon rule checks these suffixes on public and private type, service, and trait declarations.

Use `Owner.Companion` when a helper belongs to one type: `Record.Kind` and `Client.Request` are clearer than unrelated top-level names. An error owned by one type can likewise be `Owner.Error`. Package-level errors stay bare within their path—`sql.Error`, not `SqlErr` or `SQLError`. When several error types share field variants, use a field such as `kind: Error.Kind`.

## Services and layers

Name a service after the capability, without stutter: `service Fs`, not `service FsService`. A layer belongs under its service and adds the implementation or behavior:

| Name | Meaning |
| --- | --- |
| `std.sys.Net.Live` | The live networking layer |
| `std.sys.Dns.Memory` | The in-memory DNS layer |
| `std.sys.Clock.Fixed` | A clock with fixed behavior for deterministic tests |

Thus `provide { std.sys.Clock.Fixed }` names both the service being supplied and the selected behavior. [Effects and Services](../guide/effects.md) explains how `needs` and `provide` wire those capabilities.

## Modifiers and `_into` destinations

Put representation before encoding. In `std.bytes.load_u32_le`, `load` is the verb, `u32` is the representation, and `_le` selects little-endian encoding.

Keep the two uses of “into” distinct:

- `into_*` consumes the receiver, as in `Bytes.into_str(move bytes)`.
- `_into` writes into a destination supplied by the caller, as in `std.json.encode_pretty_into(value, options, mut out)`.

In `std.json.encode_pretty_into`, the final `mut out` parameter is the caller-supplied destination; the live inspection below exposes that contract directly.

## Let the lexicon lint check declaration names

The checked companion enables vocabulary checks in `blood-lint.json`:

```json
{{#include ../../examples/namingguide/blood-lint.json}}
```

Changing `RequestOptions` to the abbreviated name below produces a real finding:

```diff
- pub struct RequestOptions {
+ pub struct RequestOpts {
```

The exact Blood v0.0.28 output is:

```text
main.blood:3:1: advice lint[banned_knob_name] (namingguide.RequestOpts): public struct `namingguide.RequestOpts` ends with `Opts`; spell out `Options` | fix: rename `namingguide.RequestOpts` to end with `Options` instead of `Opts`
```

The checked source uses `RequestOptions`, so its ordinary lint run is clean. The lint can enforce parts of the vocabulary; ownership, order, and lifecycle promises still need signatures, documentation, and tests.

## Checked companion

The [`examples/namingguide`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/namingguide/package.blood) package contains the removal example, the clean public name, and the lint configuration. Its focused checks are:

```sh
cd examples/namingguide
blood check
blood lint
blood test
blood run
```

For live API details, inspect only the operations under discussion rather than treating this chapter as a signature inventory:

```sh
blood map --sig std.Map.get std.Map.get_view std.Map.get_cloned \
    std.bytes.Bytes.to_str std.bytes.Bytes.into_str
blood show --docs std.Vec.remove std.Vec.swap_remove \
    std.json.encode_pretty_into std.text.trim
```
