# Command-Line Tools

The `blood` command is the entry point for Blood v0.0.28 projects. It creates and binds packages, checks and tests code, builds programs, inspects definitions, and manages dependencies and toolchains. This chapter organizes those commands by task; it doesn't reproduce every option or the tutorials in the Guide.

Start with the installed help when you need the exact flags for your toolchain:

```sh
blood --help
blood --help-all
blood test -h
blood profile -h
```

| Task | Command |
| --- | --- |
| Create an application, library, or workspace | `blood new PATH [--lib | --workspace]` |
| Bind and check a checkout | `blood load .` |
| Get fast behavioral feedback | `blood test` |
| Run whole-project finish gates | `blood check`, `blood lint`, and `blood build` for a binary |
| Observe a program | `blood run [-- ARGS...]` |
| Inspect structure or one definition | `blood map`, `blood show` |
| Manage dependencies | `blood pkg ...` |
| Manage compilers and caches | `blood toolchain ...`, `blood update`, `blood cache prune` |
| Read offline guidance | `blood guide [topic|list]` |
| Connect an editor | `blood lsp` |
| Measure the compiler or a program | `--self-profile`, `blood bench`, `blood profile` |

## Create and bind a project

```sh
blood new hello
cd hello
blood toolchain use 0.0.28
blood load .
```

| Form | Result or use |
| --- | --- |
| `blood new PATH` | Create an application package with a `main` entry point. |
| `blood new PATH --lib` | Create a library package without an application entry point. |
| `blood new PATH --workspace` | Create `workspace.blood`; add member packages separately. |
| `blood new PATH --name PKG` | Choose the package name instead of using the default derived from the path. |
| `blood load DIR` | Bind the package or workspace root to a store and check the checkout. |

For a workspace, run `blood load .` at the workspace root rather than loading a member directory. Ordinary store-backed commands can also establish and synchronize the default binding, so `load` isn't a command to repeat before every edit. It is useful when cloning a checkout, choosing a store explicitly, or asking for a whole-checkout check.

[Getting Started](../guide/getting-started.md) walks through application creation, and [Packages and Application Structure](../guide/packages.md) covers libraries, workspaces, manifests, and entry points.

### The store-backed workflow

Blood records project bindings, derived information, and test verdicts in a store under the project's `.blood` directory by default. Commands normally synchronize disk edits into the accepted checkout before querying it. You don't need to edit files inside `.blood` yourself.

| Option | Use and boundary |
| --- | --- |
| `--db DIR` | Use an explicit store instead of the default project store. Pass the same location to later commands that should share its state. |
| `--store-branch NAME` | Name the branch of the selected store. Keep the `--db` and branch pairing consistent; a store refuses an attempt to open it as another branch. |
| `--frozen` | Skip disk synchronization and query the accepted snapshot. In v0.0.28, a frozen test runs against that snapshot even when the checkout differs; run a non-frozen command to synchronize disk edits first. |

For example, these commands use a separate store and branch for explicit project checks:

```sh
blood --db .blood/review-store --store-branch review load .
blood --db .blood/review-store --store-branch review check
blood --db .blood/review-store --store-branch review map --sig
```

In v0.0.28, an explicit `blood test --store-branch ...` is refused with:

```text
test: --store-branch cannot be used with `test` because it tests a captured checkout on the default `main` store branch
```

Use a store on its ordinary default branch without `--store-branch` for tests in this version. Also distinguish `--store-branch` from `blood pkg add --branch`, which selects a dependency's Git branch.

## Check, lint, and test

| Command | Task and boundary |
| --- | --- |
| `blood test` | Inner loop: run selected tests and check the code they reach. A selection may skip `main` and unrelated definitions. |
| `blood check [PATH|SYM...]` | Finish gate for type, ownership, effect, and other static checks. |
| `blood lint [NAME|FILE...]` | Finish gate for soundness, style, and dead-code findings. |
| `blood lint --fix [--dry-run]` | Apply available fixes, or preview them with `--dry-run`. |
| `blood lint --dead --entry NAME` | Analyze dead code from a chosen entry. |
| `blood test --update` | Update test expectations where supported; this may alter sources, so don't use it as a read-only gate. |
| `blood build` | Compile and link the selected artifact; building doesn't run tests. |

Run the appropriate full test selection as well as `check` and `lint` before finishing; [Testing Fundamentals](../guide/testing.md) explains why these gates aren't interchangeable.

### Incremental test selection

| Command | Selection or result |
| --- | --- |
| `blood test` | Select the workspace's tests. |
| `blood test 'scorecard.band boundaries'` | Select a full test name; quote names containing spaces. |
| `blood test -k TEXT [--exact]` | Filter full names by substring, or require an exact match. |
| `blood test main.blood` | Select sibling `*_tests.blood` tests and tests in direct callers of a non-test file. |
| `blood test main_tests.blood` | Select only tests defined in that test file. |
| `blood test --all-reaching` | Widen incremental selection to all reaching tests. |
| `blood test --list` | Print the selection without executing it. |
| `blood test -k absent` | No matches is an error with status 2, not a successful empty run. |
| `BLOOD_NO_VERDICT_CACHE=1 blood test` | Execute without reusing cached passing verdicts. |

An unchanged cached test can report `executed=0` and `cached=1`; caching doesn't broaden coverage. See [Testing Fundamentals](../guide/testing.md) for the counters, selection examples, cache behavior, and finish-gate experiment. [Structured Concurrency](../guide/concurrency.md) and [Property Testing and Model Checking](../guide/verification.md) cover engine selection, seeds, fuzzing, and replay. Useful lookup flags include `--show-output`, `-x`/`--fail-fast`, `--timeout SEC`, `--slowest N`, and `--engine vm|native`.

## Build and run

| Command | Use |
| --- | --- |
| `blood build [ENTRY] [-o OUT]` | Build the package's default entry or a named entry. |
| `blood build --release` | Build an optimized release artifact. |
| `blood build --emit exe|dylib|cdylib|staticlib|ir` | Select the artifact kind. |
| `blood build --target TRIPLE` | Build for a supported target. |
| `blood run [ENTRY] [-- ARGS...]` | Build and run an entry, passing everything after `--` to the program. |
| `blood run FILE.blood [-- ARGS...]` | Build and run a source file as a script. |
| `blood run --release` | Run a release build. |

At a workspace root, name an entry such as `blood run shelfdesk.main` when there is no root package default. A bare `blood run` doesn't choose a workspace member automatically in v0.0.28. See [Packages and Application Structure](../guide/packages.md) for workspace selection and [UI and Platform Targets](../guide/ui-and-targets.md) for checked native and WebAssembly builds.

Running a program is an observation step, not a substitute for tests or finish gates. In particular, a passing test suite can leave an unreached `main` unchecked.

### Program and command exit statuses

| Situation in v0.0.28 | Status |
| --- | --- |
| Successful command or normally returning unit `main` | 0 |
| `main` returns a `u8` | That returned value |
| Uncaught declared failure from a built program or `blood run` | 1 |
| Trap in a built program or `blood run` | 101 |
| Failed test run, including a native test that traps | 1 |
| Test selection matches no tests | 2 |
| Frozen test with a checkout different from its accepted head (tests the snapshot) | 0 |

These cases distinguish an application's outcome from the CLI's selection and validation failures. A native test reports an uncaught failure or trap as a failed test with status 1 rather than exposing the built program's 101. See [Failures and Error Handling](../guide/failures.md) for recovery boundaries and the [Language Reference](language.md#typed-failures-and-traps) for the trap model.

One command-specific exception is `blood update --check`: it exits 0 when current, 1 when an update is available, and 2 on an error. Scripts should handle that available-update status deliberately.

## Inspect code with `map` and `show`

Use `map` to survey files, symbols, and relationships; use `show` when you know which definition you want to read.

| Inspection form | Result |
| --- | --- |
| `blood map [PATH|GLOB...]` | Survey matching project structure. Quote globs so the shell doesn't expand them first. |
| `blood map --sig ...` | List exported signatures; add `--all` when the broader inventory is needed. |
| `blood map --docs ...` | Include documentation in the map. |
| `blood map --deps` | Inspect module dependencies. |
| `blood map --outline [--kind fn|type|trait|impl|test]` | Produce an outline, optionally restricted by definition kind. |
| `blood show SYMBOL...` | Show declarations, including fields or variants for types. |
| `blood show --sig SYMBOL...` | Show exact signatures. |
| `blood show --docs SYMBOL...` | Show signatures and available documentation. |
| `blood show --callers SYMBOL...` | Inspect callers; `--kind` can select calls, types, traits, impls, or all relationships. |
| `blood show --expanded TYPE` | Inspect generated implementations from derivation. Expansion text is version-specific, not a stable API. |

The same commands inspect the standard library and dependencies already added to the project. The [Standard Library](standard-library.md#inspect-the-pinned-library) chapter uses this workflow throughout, while the checked [`profilecard`](https://tangled.org/tbreslein.tngl.sh/bloodbook/blob/main/examples/profilecard/main.blood) example demonstrates `--expanded`.

## Package and dependency workflows

Run `add` and `remove` from the member whose manifest should change, or use the workspace root for workspace-wide resolution.

| Task | Command |
| --- | --- |
| Search the offline first-party package catalog | `blood pkg search [QUERY...]` |
| Add an ordinary or test-only dependency | `blood pkg add SOURCE [--test]` |
| Remove a dependency, optionally previewing | `blood pkg remove NAME [--test] [--dry-run]` |
| Re-resolve dependencies and update the lock | `blood pkg update [NAME] [--dry-run] [--offline]` |
| Record resolved contents in `package.lock` | `blood pkg lock [--offline]` |
| Fetch and verify locked packages | `blood pkg fetch [--offline]` |
| Explain dependency chains | `blood pkg why NAME` |
| Inspect source, dependencies, and authority | `blood pkg info NAME` |

`pkg` doesn't open the project store. Its `--branch` option belongs to `pkg add` and names a dependency Git branch, not a store branch. Use `--offline` to restrict resolution to local contents, and review capability and FFI grants before accepting them.

[Packages and Application Structure](../guide/packages.md) covers source forms, lockfiles, authority review, and the complete checked workflow.

## Toolchains, updates, and cache maintenance

| Task | Command |
| --- | --- |
| List installed versions; `*` marks the running version | `blood toolchain list` |
| Install a compiler | `blood toolchain install X.Y.Z` |
| Write the project pin or select the machine default | `blood toolchain use X.Y.Z` or `blood toolchain default X.Y.Z` |
| Check for or install a managed CLI release update | `blood update [--check] [--offline]` |
| Preview or apply bundled release migrations | `blood rewrite --to X.Y.Z [--from X.Y.Z] [--apply]` |
| Preview or perform cache pruning | `blood cache prune [--max-gb N] [--dry-run]` |

After changing a project's toolchain pin, run `blood pkg update` to re-resolve official Blood dependencies; `blood update` doesn't do that job. See [Packages and Application Structure](../guide/packages.md) for automatic downloads, environment overrides, and dependency-version interactions. Cache pruning is maintenance, not a correctness gate.

## Built-in guides

The guides are compact, offline reference cards shipped with the pinned toolchain:

```sh
blood guide
blood guide list
blood guide std
blood guide packages
blood guide testing
blood guide perf
```

Use `blood guide` for the minimal project and core language rules, `guide list` for every installed topic, and a named card for exact current forms. The cards complement this book's longer explanations; they don't require a network connection. [Language Reference](language.md), [Standard Library](standard-library.md), and the Guide's checked examples provide the surrounding context.

## Editor and language-server support

| Command | Use |
| --- | --- |
| `blood lsp` | Start the Blood language-server process for an editor to launch and manage. |

Editor setup is editor-specific: configure the editor to run `blood lsp` for Blood files and keep its working directory at the package or workspace root. The former resident `blood daemon` command is retired; run `blood check` and `blood build` directly, since one-shot runs reuse the store. Neither editor diagnostics nor an editor server replaces explicit `check`, `lint`, `test`, and `build` gates in automation.

## Output formats and automation

Many commands accept `--json` or `--format=json`; `--format=compact` selects compact text and `--format=tty` selects terminal-oriented output. `--color WHEN` and `--no-color` control diagnostic coloring.

```sh
blood test --json
blood map --sig --format=json
blood guide list --json
```

Support is verb-specific. For example, v0.0.28 help for `run` and `lsp` offers only `tty` and `compact`, so don't expect program output from `blood run` to become a JSON envelope. Use explicit formats in scripts rather than depending on terminal detection, and parse JSON instead of scraping human-readable diagnostics. JSON fields and expansion text can change with the pre-alpha toolchain; validate consumers against the pinned version.

For the exact global options accepted by a command, run `blood VERB -h`. The global lists include `--self-profile`, `--self-profile-json`, and `--self-profile-trace FILE` for investigating the CLI's own work.

## Measurement entry points

Measurement commands share the store and project selection model, but answer different questions:

| Question | Entry point |
| --- | --- |
| Which tests are slow? | `blood test --slowest N` |
| Which Blood CLI stage is expensive? | Add `--self-profile` or `--self-profile-json`; use `--self-profile-trace FILE` for a trace. |
| How does a benchmark change? | `blood bench [-k SUBSTR] [--save PATH|NAME] [--compare REF]` |
| Where does a program spend time? | `blood profile ENTRY`, with options such as `--lines` or `--callers SUBSTR`. |
| What allocates or remains live? | `blood profile ENTRY --alloc` or `--heap-live`. |
| What does generated code look like? | `blood profile ENTRY --fn SUBSTR --asm` |

These are starting points, not performance conclusions. Use a defined workload, keep correctness checks in place, and compare controlled changes on the same machine. `blood guide perf` summarizes the current options.
