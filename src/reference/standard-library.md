# Standard Library

This chapter orients you within **Blood v0.0.30**'s standard library. It groups the core types and modules by the problems they solve and calls out ownership, failure, service, and security boundaries. It is not a signature inventory or a catalog of every first-party package.

The [Language Reference](language.md) covers the corresponding syntax and language rules. The Guide's checked programs show complete uses; the pinned tools remain the source for exact current APIs.

## Inspect the pinned library

Start with the compact standard-library card, then narrow the question to a module or definition:

```sh
blood guide std
blood map --sig std/vec.blood
blood map --sig std.tasks.par_map
blood show --docs std.Vec.get_view
blood show --docs std.sys.Host
```

- `blood guide std` summarizes the everyday types, conversions, JSON, and system services.
- `blood map --sig PATH` lists exported signatures by source file. A symbol or quoted glob narrows the search, as in `blood map --sig 'std.sync.*'`.
- `blood show --docs SYMBOL` shows one definition's exact signature and documentation. Plain `blood show TYPE` also includes fields or variants and attributes such as `@prelude`.

Other focused cards include `blood guide bytes`, `ownership`, `effects`, `concurrency`, `testing`, `perf`, `ffi`, `naming`, and `traps`. Use `blood guide list` for the current set. Before adding a first-party package, you can preview its public signatures offline with `blood pkg show verify`. After adding `verify`, use `blood map --sig 'verify.*'` to inspect the project's dependency.

## Names, modules, and the prelude

Blood has no general import declaration. Most library names stay qualified, such as `std.text.join`, `std.json.encode`, `std.sys.Fs`, and `std.tasks.par_map`. Items marked `@prelude` are available without their `std.` prefix.

Common prelude names include:

| Group | Names available bare |
| --- | --- |
| Owners and outcomes | `Vec`, `Map`, `Set`, `Box`, `Option`, `Result`, `Ordering` |
| Comparison and construction | `Eq`, `Ord`, `Hash`, `Show`, `Default` |
| Structural capabilities | `Copy`, `Clone`, `Discard`, `Portable`, `Shareable` |
| Common failures | `NotFound`, `Malformed` |

Write other names explicitly, including `std.Overflow`, `std.OrderedMap`, `std.SecureMap`, and `std.Json`. There is no `std.collections` facade: collection implementations live under paths such as `std/vec.blood` and `std/map/`. The companion namespaces `bind`, `cli`, and `ws` are also written without a `std.` prefix; `abi` is a separate first-party package.

### Read ownership from the API

[Naming and API Conventions](naming.md) is the canonical reference for the shared lookup and conversion vocabulary. Use it alongside the exact signature, which determines the actual borrow, copy, ownership transfer, and failure behavior.

The checked [`readinglog`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/readinglog/main.blood) and [`labelpress`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/labelpress/main.blood) examples exercise these choices. See [Ownership and Views](../guide/ownership.md) for parameter modes, views, and indexing, and [Text, Bytes, and Slices](../guide/text-and-bytes.md) for copying and consuming conversions.

## Collections and outcomes

### `Vec`, `Map`, `Set`, and related owners

Choose a collection from the access pattern rather than from its method count:

| Type | Role and important boundary |
| --- | --- |
| `Vec<T>` | Owned, ordered, growable sequence, including duplicates. Borrow with indexing, a slice, or `get_view`; append with `push`; use `try_pop` or `try_remove` for optional removal. `pop` and `remove` have failure- or order-specific variants, so inspect the selected signature. |
| `Map<K, V>` | Owned key-to-value table. Keys need `Eq + Hash`; insertion moves the key and value. Replacing a value keeps the key's position. Iteration follows insertion order until ordinary `remove` moves the final entry into the hole; `shift_remove` preserves relative order. |
| `Set<T>` | Unique membership backed by `Map<T, ()>`. `insert` reports whether the item was newly added; `items_view` borrows the entries. Its order and hashing boundaries follow `Map`. |
| `std.OrderedMap<K, V>` | A qualified, non-prelude map for code that requires insertion order even across removal. It is not the same operation as `Map.shift_remove`; compare their documentation and representation tradeoffs for the workload. |
| `Box<T>` | One owned value behind one heap handle, useful for recursive struct storage. It does not imply shared ownership. |

`Option<T>` represents presence as `.Some(value)` or `.None`. Use pattern matching, `if ... is`, `let ... else`, `??`, or a consuming helper such as `unwrap_or` according to whether the value is inspected or consumed.

`Result<T, E>` keeps `.Ok { value }` or `.Err { error }` as ordinary data. It is useful when outcomes are stored, returned through another data structure, or joined from tasks. A function whose own operation simply fails normally declares `fails { E }` instead of returning `Result`; `try call()` bridges one failing call into a `Result` when that representation is needed.

The checked [`stockroom`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/stockroom/main.blood) example covers collection order, membership, safe lookup, and removal. [`ferrydesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/ferrydesk/main.blood) contrasts `Option`, typed failures, fallbacks, and `Result`. See [Collections and Iteration](../guide/collections-and-iteration.md) and [Failures and Error Handling](../guide/failures.md).

### Unseeded hashing is a security boundary

`Map` and `OrderedMap` document a fast deterministic **unseeded** hash and warn against hostile keys; `Set` wraps `Map<T, ()>` and shares that boundary. Use `std.SecureMap<K, V>` for an untrusted-key workload: it is a keyed hash map intended to resist algorithmic hash flooding. Its ordinary constructors need `std.sys.Random` and can fail with `std.sys.IoError`, so obtaining the key is an explicit service boundary rather than hidden global state.

`SecureMap` is not prelude and uses `Eq + SipHash` for ordinary lookups rather than `Map`'s `Eq + Hash` bound. Do not silently substitute one for the other in generic code without checking its bounds and constructors. The unaudited-cryptography warning below also applies when assessing any production security claim.

## Text, bytes, and paths

| Representation or module | Use |
| --- | --- |
| `str` / `view str` | Owned or borrowed valid UTF-8 text. `len()` counts bytes; `chars()` visits Unicode scalar values. String slices use byte offsets and must end on UTF-8 boundaries. |
| `std.text` | Text search, splitting, joining, conversion, comparison, and display helpers. Strict decoding fails with `Malformed`; `from_utf8_lossy` explicitly replaces malformed subsequences with `U+FFFD`. |
| `[u8]` / `mut [u8]` | Borrowed raw bytes, with no UTF-8 invariant. Suitable input for code that can read from an array, vector, string, or byte buffer without owning it. |
| `Vec<u8>` | General owned growable bytes, with the ordinary vector API and byte-specific helpers. |
| `std.bytes.Bytes` | Dedicated owned output/input buffer with byte views, appends, cursor operations, and ownership-transferring conversions. `std.bytes.Reader` supports bounded scanning; byte-specific `Vec<u8>` pushes build endian-aware buffers. |
| `std.path` | Pure path manipulation plus filesystem-backed resolution. `OsPath` preserves lossless operating-system path bytes where UTF-8 `str` is not sufficient. |

Treat text validation separately from slicing. A `str` already promises valid UTF-8, so cutting through a scalar value traps. Arbitrary bytes instead need an explicit strict or lossy decoding decision. `std.bytes.validate_utf8` checks without allocating when no new string is required.

Paths and process arguments can also be non-UTF-8. The `_os` filesystem operations and `OsPath` preserve that boundary; `cli.RawOperand` additionally records whether an operand occurred after a literal `--`, allowing a command to distinguish standard input from a file literally named `-`.

The checked [`labelpress`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/labelpress/main.blood) example covers UTF-8 boundaries, byte slices, `Bytes`, strict decoding, and conversion ownership. [`taskleaf`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/taskleaf/cli.blood) shows ordinary UTF-8 argument handling at an application boundary.

## Numbers, conversion, and parsing

`std.num` provides generic operations such as `min`, `max`, and `clamp`, plus decimal and floating-point parsing. Scalar companion namespaces such as `std.u64` and `std.f64` hold constants and width-specific operations.

For example, `std.num.parse_u64(text) -> u64 fails { std.Malformed, std.Overflow }` accepts decimal text with an optional leading `+`; spaces and underscores are not implicitly ignored. `parse_i64` also accepts `-`, while `parse_f64` has its own `Malformed` failure contract. Parsing is a runtime validation boundary, not a cast.

Blood has no `as` conversion. Use the explicit operation whose edge behavior you need:

- Numeric `to_*` methods convert directly. Integer conversions that do not fit wrap rather than trap; validate or clamp first when a different rule is required.
- Floating-point-to-integer conversion saturates at the destination limits, truncates toward zero, and maps NaN to zero. Explicit `to_*_sat` names make that saturation visible where provided.
- `checked_*` arithmetic reports outcomes such as `std.Overflow` and `std.DivByZero` through `fails` instead of relying on a trap.
- `saturating_*` clamps arithmetic to the scalar range; `wrapping_*` deliberately uses modular arithmetic. These are different domain decisions, not interchangeable spellings.

The checked [`scorecard`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/scorecard/main.blood) and [`qualitydesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/qualitydesk/main.blood) examples cover parsing and explicit conversion at validation boundaries. `blood guide traps` summarizes the current conversion and arithmetic edge behavior.

## JSON and structured data

`std.Json` is the trait behind typed JSON encoding and decoding. Derive it on a suitable struct or enum, then use:

- `std.json.encode(value)` to produce owned JSON text;
- `std.json.decode<T>(text)` to produce a `T` or fail with `std.json.Bad`, retaining the location, expected shape, and encountered token;
- field and variant attributes such as `@std.Json(rename: ...)` and `omit_empty` when the wire shape differs from the Blood declaration.

Use `blood show --docs std.Json std.json.Attrs` for derivation rules and options, and `blood show --expanded TYPE` to inspect a concrete type's generated implementation.

Two other representations answer different needs. `std.json.Value` holds arbitrary JSON when the whole shape is not known in advance. `std.json.Cursor` navigates and validates JSON over borrowed bytes without heap allocation or copying. Neither replaces a typed domain model when the application knows its required fields.

Derived `Show` is for people and diagnostics, not a stable wire format. Use JSON when JSON is the interchange contract, and test both successful round trips and malformed input.

The checked [`profilecard`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/profilecard/main.blood) example covers derived JSON, renamed and omitted fields, round trips, and located failures. [`taskleaf`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/taskleaf/store.blood) persists a `Vec` of derived values and distinguishes malformed data from a missing file. See [Compile-Time Derivation](../guide/derive.md) and [Building a Complete Application](../guide/complete-application.md).

## Comparison, hashing, and display traits

| Trait or type | Purpose |
| --- | --- |
| `Eq` | Equality through `==` and `!=`. |
| `Ord` / `Ordering` | Comparison through `cmp`, `unordered`, and the ordering operators; results are `.Less`, `.Equal`, or `.Greater`. |
| `Hash` | Structural hashing for ordinary collections, not cryptographic hashing or a hostile-key defense. |
| `Show` | Human-readable text for interpolation and diagnostics, not a serialization format. |

See [Generics, Traits, and Refinement Types](../guide/generics-and-refinements.md) for implementations and [Compile-Time Derivation](../guide/derive.md) for derived behavior. The checked [`qualitydesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/qualitydesk/main.blood) and [`profilecard`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/profilecard/main.blood) examples exercise these traits in complete programs.

## Machine and operating-system services

Most portable host interaction goes through `std.sys` services. Helpers declare the authority they use with `needs`; roots select live or replacement layers with `provide`; package `caps` limit which live providers a package may select. A missing provider is a compile-time wiring problem, while an operation's `fails` row describes runtime outcomes.

| Boundary | Standard modules and role |
| --- | --- |
| Filesystem | `std.sys.Fs` provides whole-file and descriptor operations, metadata, directories, atomic replacement, and explicit durable-writing choices. `std.sys.MemFs` is a common deterministic replacement. Atomic replacement, durability, and concurrent-writer behavior are separate guarantees; inspect the selected write operation. |
| Environment and arguments | `std.sys.Env` supplies variables and command-line arguments, including byte-preserving forms. `Env.Test` and `Env.TestControl` support controlled tests. `std.os.args()` is a convenience over this service. |
| Standard streams | `std.sys.Stdio` reads standard input and writes standard output/error. `Stdio.Capture` and its control service expose independent captured streams in tests. |
| Time | `std.sys.Clock` supplies monotonic time, wall time, local-zone information, and sleeping. `std.time` contains `Duration`, `Instant`, `Timestamp`, calendar conversion, formatting, and parsing. `Clock.Fixed`, `Clock.Test`, and `std.tasks.SimClock` serve different deterministic-testing needs. |
| Processes | `std.sys.Process` and `std.sys.Command` cover process information and command execution. This is distinct authority from reading `Env` or writing `Stdio`; a test layer can avoid launching real children. |
| Randomness and networking | `std.sys.Random` supplies operating-system random bytes and has deterministic replacements. `std.sys.Net` and related socket/poll services make network authority explicit instead of hiding it in data-only modules. |
| Aggregate host | `std.sys.Host` is a roots-only lazy aggregate of the standard live machine layers. It is convenient at `main`, but narrower providers make a smaller authority choice and are often clearer in tests. |

`std.os` is the lower-level companion. It includes raw descriptors, target information, argument/environment helpers, and the `std.os.Libc` extern service. `Libc` is **not** supplied by `Host`; using it requires the package's FFI declaration and crosses a native-code trust boundary. Prefer a `std.sys` service when it expresses the operation, both to keep authority narrow and to permit replacement in tests.

Target support remains part of the contract. For example, v0.0.30 WASI provides `std.sys.Stdio`, not the entire `Host` surface, and `PoolTasks` runs inline on single-threaded `wasm32`. See [Effects and Services](../guide/effects.md), [Packages and Application Structure](../guide/packages.md), and [UI and Platform Targets](../guide/ui-and-targets.md). The checked [`notedesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/notedesk/main.blood), [`taskleaf`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/taskleaf/main.blood), and [`targetprobe`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/targetprobe/main.blood) programs exercise service replacement, a complete host workflow, and target-specific builds respectively.

## Tasks and synchronization

`std.tasks` provides structured concurrency, while `std.sync` provides communication and shared-state primitives:

| API | Role and ownership/effect boundary |
| --- | --- |
| `std.tasks.Tasks` | Scheduler service required by task helpers. Provide `PoolTasks` for native worker threads, or `Tasks.Deterministic` with VM fibers for deterministic scheduling tests. |
| `scope`, `fork`, `Task<T, E>` | A scope joins its work on exit. A task handle is linear: consume it with `join`, `join_ok`, or `cancel` rather than dropping its outcome. `all`, `race`, `race_ok`, and `with_timeout` also cancel and join according to their documented rules. |
| `par_map` and related helpers | Apply independent work through the scheduler. `par_map` preserves input result order. Its signature does not spell out capture rules: the documentation separately requires captures every thread may read and only `shareable` services, so inspect `blood show --docs std.tasks.par_map` rather than inferring those rules from `T: ?Discard`. |
| `std.sync.Channel<T>` / `Sink<T>` | Linear thread-safe FIFO ownership and shareable producer handles. Producers close inputs, receivers drain to closure, and owners consume or release the channel. Cancellation and bounded capacity affect blocking protocols. |
| `std.sync.Mutex<T>` | Linear mutual exclusion with callback-based access through `with`. The callback scopes the exclusive borrow; failure unlocks rather than leaking the lock. |
| `std.sync.Shared<T>` | Explicit linear atomic-reference-counted ownership for state that must outlive a lexical scope. Use `share()` at the documented fork boundary and the matching consuming `release*` operation. |
| `std.sync.Atomic<T>` | Inline atomic integer or Boolean cells with explicit memory orderings. Atomics do not by themselves establish a higher-level multi-step invariant. |

Native `PoolTasks` and deterministic VM execution answer different testing questions. Native deterministic forks run inline, so scheduler-sensitive race and virtual-time tests belong on the VM with `Tasks.Deterministic` and `SimClock`. A timeout is a backstop, not a repair for a channel or lock protocol that cannot make progress.

The checked [`wordworks`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/wordworks/main.blood) package and its native/VM test files cover parallel mapping, scoped tasks, channels, races, cancellation, and virtual time. See [Structured Concurrency](../guide/concurrency.md) and `blood guide concurrency` for the lifecycle rules.

## Testing and verification support

The language's `test` blocks and `assert` form the everyday testing surface. Standard-library support adds:

- `std.test.Asserts` and assertion helpers for code that runs through an explicit assertion service;
- `std.r#test.TempDir`, a linear temporary-directory owner that must be closed, quietly closed, or deliberately kept;
- replacement layers such as `std.sys.MemFs`, `Env.Test`, `Stdio.Capture`, `Clock.Fixed`, `Clock.Test`, and `Random.Fixed`, each with fresh state per `provide` where documented;
- `std.Tape` for seeded input generation, replay, and VM shrinking;
- `dbg(expr)` for returning a value while printing diagnostic context during investigation.

The `verify` package is a separate test dependency, not part of `std`. It builds property testing and finite-model exploration on `std.Tape` and the test runner. Sampled properties, bounded searches, and exhaustive proofs of a finite model are different verdicts; do not turn one into a stronger claim.

The checked [`scorecard`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/scorecard/main_tests.blood), [`notedesk`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/notedesk/main.blood), and [`taskleaf`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/taskleaf/cli_tests.blood) examples cover ordinary tests and replacement services. [`airlock`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/airlock/main_tests.blood) covers `verify` properties and models. See [Testing Fundamentals](../guide/testing.md), [Effects and Services](../guide/effects.md), and [Property Testing and Model Checking](../guide/verification.md).

## Measurement and performance support

`std.perf` supports measurement rather than promising that one API is universally faster:

- `std.perf.now_ns()` reads a monotonic clock for timing spans, not wall-clock time.
- `heap_allocs()`, `heap_bytes()`, and `buffer_copies()` report per-thread counters that can expose allocation and copying behavior in a controlled workload.
- `std.perf.Bencher` drives public `bench_*` functions through `blood bench`; `blood profile` investigates time, allocation, callers, generated code, and static checks.

Use `black_box` on a scalar result when a benchmark must keep computation observable. The `bench_*` entry-point form does not permit `needs`. Compare one controlled change at a time on the same machine and check output across compared runs. `@budget` can enforce step, allocation, or copy limits, but it is a verification mechanism rather than a general optimization switch.

`blood guide perf` is the current command and benchmarking reference. This chapter makes no performance claim without a workload and measurement; the collection and conversion notes above identify possible costs to measure, not rankings to assume.

## Companion namespaces and first-party boundaries

Several names encountered beside `std` deserve separate orientation:

| Name | Availability and role |
| --- | --- |
| `bind` | Ships with the standard distribution as an unqualified companion namespace. `@derive(bind.Pack)` supplies canonical positional binary packing and unpacking. `bind.Reader` tracks cursor position, nesting depth, and shared budgets; its documentation says to discard a reader after `Malformed`. This is a binary format, not JSON or an FFI layout. |
| `cli` | Ships with the standard distribution for declarative command-line parsing. `cli.Command` supports derived commands and `cli.Spec` shares command metadata across parsing, help, and errors. `parse_self` needs `Env` and `Process`; `run` needs those plus `Stdio`. `RawOperand` preserves raw path bytes and whether an operand followed a literal `--`. |
| `ws` | Contains JSON-capable workspace/tooling diagnostic and VM trace types such as `Diagnostic`, `FileSpan`, `Stage`, and `TraceStep`. Here `ws` means the workspace wire format, **not WebSockets**. |
| `abi` | A first-party package, not an always-available standard namespace. After adding it, `@derive(abi.C)` and related helpers generate C declarations and headers from Blood ABI shapes. See `blood guide ffi` and the package documentation for the other supported header targets. |

The same inspection workflow applies after the relevant package is present: `blood map --sig 'bind.*'`, `blood show --docs cli.Command`, or `blood show --docs ws.Diagnostic`. For `abi`, add the dependency before mapping its API. Other formats, protocols, UI toolkits, databases, and verification libraries remain package choices; [Packages and Application Structure](../guide/packages.md) explains dependency and authority boundaries without turning this chapter into a package catalog.

## Security and trust checklist

The library makes several boundaries explicit, but none of them is a blanket production-readiness claim:

- **Hostile collection keys:** ordinary `Map`, `Set`, and `OrderedMap` are unseeded. Choose `SecureMap` deliberately and account for its random-service requirement.
- **Cryptography and TLS:** v0.0.30 cryptography is early pre-alpha and unaudited, including `std.crypto`, BLAKE3 in `std.hash`, the first-party cryptographic packages, TLS, and dependents such as `jwt`. Do not use them in production. Ordinary `Hash` is a collection hash, not a cryptographic substitute.
- **Native and FFI code:** `std.os.Libc`, C sources, callbacks, and native dependencies cross a trust boundary. Package capability and FFI declarations make authority review visible; they do not sandbox native code from the process's rights.
- **Service replacement:** `MemFs`, fixed clocks, captured streams, and deterministic schedulers make tests repeatable. Passing those tests does not establish host permissions, durability, timing, networking, or parallel behavior.
- **Untrusted representations:** validate UTF-8, numeric input, JSON, binary messages, and raw paths at their boundaries. Preserve typed failures and input limits instead of converting every failure into a default.
- **Human-readable output:** `Show` is not a security or serialization boundary. Choose the actual wire format and escaping rules required by the consumer.

Blood remains pre-alpha. Use the pinned documentation and focused experiments for current behavior, and treat security-sensitive deployment claims as outside what this standard-library orientation establishes.
