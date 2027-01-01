# Packages and Application Structure

The quality desk in the previous chapter kept its functions and tests in one package. That works well until some code has a separate job: perhaps a calculation should be reused, tested on its own, or kept apart from the program's input and output.

In this chapter, we'll build a small shelving workspace with two packages. The `shelfmath` library will calculate and describe shelf requirements without performing any effects. The `shelfdesk` application will use that library and print its report. Along the way, we'll see how files, namespaces, packages, and workspaces answer different organizational questions.

## Create a workspace with an application and a library

Create the workspace and its two members:

```sh
blood new shelfspace --workspace
cd shelfspace
blood new shelfdesk
blood new shelfmath --lib
```

The `--workspace` form creates `workspace.blood` rather than a package manifest. The ordinary `blood new shelfdesk` command creates an application with a `main` entry point, while `--lib` creates `shelfmath` without an application entry point.

The generated workspace starts with an empty member list. Change it to include both directories, then pin the workspace to Blood v0.0.30:

```sh
blood toolchain use 0.0.30
```

The complete workspace manifest is short:

```blood
{{#include ../../examples/shelfspace/workspace.blood}}
```

Each member path is relative to `workspace.blood`. A member pattern such as `pkg/*` includes packages one level below `pkg`; `pkg/**` includes them recursively. Explicit paths are enough for our two members.

The `toolchain` field belongs here rather than in each member's `package.blood`. Blood looks for a manifest in the current directory and its parents, so commands run in `shelfdesk` still use the workspace's pin. If that version isn't installed, Blood can download it; we'll look at that behavior and its offline controls later.

## The two package manifests

From the application directory, add the library as a path dependency:

```sh
cd shelfdesk
blood pkg add ../shelfmath
cd ..
```

Blood prints the dependency it added:

```text
pkg: added shelfmath
  Dep { name: "shelfmath", source: .Path { path: "../shelfmath" } }
```

The path is relative to the application's `package.blood`, not to the shell's original working directory. Adding the dependency doesn't add a workspace member; that's why we listed both directories in `workspace.blood` first.

We'll add explicit capability ceilings to the generated manifests. Here is the completed application manifest:

```blood
{{#include ../../examples/shelfspace/shelfdesk/package.blood}}
```

And here is the library's:

```blood
{{#include ../../examples/shelfspace/shelfmath/package.blood}}
```

Only `name` is required in a package manifest, but the other fields each have a distinct job:

- `version` records the package's own version. It doesn't select a workspace member or override the dependency's `source`.
- `entry` names the application's default entry point when we run it from inside `shelfdesk`. A library doesn't need one.
- `deps` lists ordinary dependencies. Our `Dep` names `shelfmath` and gives its path. Within one workspace, `Dep { name: "shelfmath", caps: [] }` also works: without `source`, Blood finds the member by name. We'll keep the explicit path produced by `blood pkg add`.
- `caps` limits the capabilities these packages may select and pass on. The application allows standard output; the pure library allows none. The dependency edge repeats that empty allowance for `shelfmath`. We'll test what this does after the program works.

An application package and its folder conventionally use kebab-case when the name has multiple words. Library namespaces and their exported functions use the dotted, snake_case style we've already seen.

## Split the library by responsibility

A package isn't limited to one source file, and adding a file doesn't require adding another manifest. We'll use two files in `shelfmath`: one for the calculation and public description, and one for the private wording helper.

The generated `lib.blood` is a natural home for the library's public operations and their tests:

```blood
{{#include ../../examples/shelfspace/shelfmath/lib.blood}}
```

The `namespace shelfmath` declaration applies from that line to the next `namespace` declaration or the end of the file. Other files can repeat the same namespace to join the same package API.

The calculation returns an `Option<u64>` because zero books per shelf doesn't provide a meaningful capacity. For positive capacity, `1 + (book_count - 1) / books_per_shelf` counts the final partial shelf as well as full ones. `describe` turns that result into the text the application needs. The inline tests cover empty input, exact and partial shelves, missing capacity, and singular and plural wording. Those are the library's rules; neither the application nor its output service needs to own them.

The wording helper goes in `words.blood`:

```blood
{{#include ../../examples/shelfspace/shelfmath/words.blood}}
```

This function is `priv`, so it isn't exported to other packages. There are no import statements here. `describe` calls `shelves_needed` and `shelf_noun` by their short names because all three definitions belong to the same package and namespace. In v0.0.30, sibling files in that situation may share a private free function this way. A private method is narrower: it stays in its defining file.

`pub` exports a definition; `priv` hides it. Bare definitions are also public in v0.0.30, but writing `pub` and `priv` explicitly makes the intended boundary clear. Private fields have one additional rule: other code in the package can read them, while construction, pattern matching, and mutation belong at the type's home.

These files are an internal organization choice, not separate packages. A subfolder inside a package can likewise keep the parent namespace without acquiring its own manifest. Add another `package.blood` when we actually need another capability, FFI, or optional-dependency boundary—not merely to represent a folder.

## Use the library from the application

The application also has two files. Its `report.blood` adds the application's prefix and tests the cross-package call:

```blood
{{#include ../../examples/shelfspace/shelfdesk/report.blood}}
```

This time the library function needs its qualified name: `shelfmath.describe`. Blood has no `use` or `import` declaration to shorten it. Qualified names use dots, and qualified calls never use `::`. Prelude names such as `Option` and `Vec` remain available without a prefix.

The entry point in `main.blood` calls the application's own `report` by its short name:

```blood
{{#include ../../examples/shelfspace/shelfdesk/main.blood}}
```

The `main` function is public, parameterless, and non-generic, as a runnable root must be. It needs `Stdio` and propagates `IoError`, just as our earlier command-line programs did. The library call itself needs no service: `describe` is pure, and `report` consequently has no `needs` row either.

From the workspace root, check, lint, and test every member:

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

The three tests are the two in `shelfmath` and one in `shelfdesk`. We didn't have to list test files or source files in either manifest.

To check or test just one member, name it:

```sh
blood check shelfmath
blood test shelfmath
```

After the complete run above, the targeted test command reuses the two passing verdicts:

```text
query-v2 test scope=local omitted=1 (use --all-reaching)
ok listed=0 picked=2 executed=0 passed=2 failed=0 skipped=0 refused=0 cached=2
```

The omitted test belongs to `shelfdesk`. A plain `blood test` remains the finish gate when we want the whole workspace.

## Select an entry point

At the workspace root, name the application entry when running or building it:

```sh
blood run shelfdesk.main
blood build shelfdesk.main -o ./demo
```

The run prints:

```text
inventory: 3 shelves
```

A bare `blood run` at the workspace root doesn't choose `shelfdesk` automatically. The root has a `workspace.blood` but no root `package.blood`, so Blood asks us to pass an entry or run inside a member package. The workspace's optional `default` member list has no effect in v0.0.30; it doesn't change that behavior.

The application's `entry` field is useful when we run from its own directory:

```sh
cd shelfdesk
blood run
cd ..
```

That produces the same output. We can still pass `shelfdesk.main` explicitly when we want the command to work from either directory.

## Inspect the package API and dependency chain

The same inspection tools we used for standard-library definitions understand every workspace member. This command lists public signatures by file:

```sh
blood map --sig
```

```text
shelfdesk/main.blood:
  pub fn shelfdesk.main() needs { std.sys.Stdio } fails { std.sys.IoError }
shelfdesk/report.blood:
  pub fn shelfdesk.report(book_count: u64, books_per_shelf: u64) -> str
shelfmath/lib.blood:
  pub fn shelfmath.describe(book_count: u64, books_per_shelf: u64) -> str
  pub fn shelfmath.shelves_needed(book_count: u64, books_per_shelf: u64) -> Option<u64>
```

The private `shelf_noun` helper doesn't appear in this public map. To inspect one exported signature directly, run:

```sh
blood show --sig shelfmath.describe
```

```text
pub fn shelfmath.describe(book_count: u64, books_per_shelf: u64) -> str
```

For the dependency's point of view, use `blood pkg why` and `blood pkg info`:

```sh
blood pkg why shelfmath
blood pkg info shelfmath
```

```text
shelfmath 0.1.0
  source: workspace (shelfmath)
  caps: []
  allow_ffi: false
  chains:
    shelfdesk -> shelfmath
    shelfmath
shelfmath 0.1.0
  source: workspace (shelfmath)
  deps: []
  caps: []
  allow_ffi: false
```

`why` shows the dependency chains, including the application-to-library edge and the library's own workspace membership. `info` describes the selected package and its own direct dependencies. Both commands report the empty capability list from our manifest and dependency edge.

## Dependency sources, versions, and locks

Our local path dependency needs no network and no downloaded package cache. Blood also supports two fetched source forms.

An official Blood package uses `.Blood`:

```blood
Dep { name: "csv", source: .Blood }
```

For a released compiler, this fetches the package at the compiler's matching `vX.Y.Z` tag. It doesn't use the `version` field in our application to choose a version, and it doesn't accept a separate Git tag, branch, or revision override.

A Git package names a repository and one of `tag`, `branch`, or `rev`:

```blood
Dep {
    name: "mylib"
    source: .Git {
        url: "https://github.com/owner/mylib.git"
        tag: "v0.1.0"
    }
}
```

The optional `path` field in `.Git` selects a package subfolder in a larger repository. A revision is a full commit SHA; a tag or branch is a repository ref rather than the package's `version` field. There is no central package registry: publishing a library currently means making its Git repository available and tagging a release.

The corresponding `blood pkg add` forms are:

```sh
blood pkg add csv
blood pkg add github:owner/mylib@v0.1.0
blood pkg add ../shelfmath
```

The Git shorthand after `@` accepts a tag or a 40- or 64-character commit SHA. Command options also cover `--tag`, `--branch`, `--rev`, and `--path`. These fetched examples are source forms to recognize; our checked `shelfspace` workspace deliberately uses only its local member.

For fetched dependencies, `package.lock` records the resolved contents so later builds don't silently follow a moving branch or tag. Run `blood pkg lock` after changing dependencies, and keep the resulting lockfile with the project when it has fetched dependencies. `blood pkg fetch` retrieves and verifies locked packages; `--offline` restricts these operations to what's already available locally.

Our workspace has no fetched dependencies, so its lock operation is deterministic but empty:

```sh
blood pkg lock --offline
blood pkg fetch --offline
```

```text
pkg: 0 verified dependencies
pkg: 0 verified dependencies
```

The generated `package.lock` contains only `Lock { deps: [] }`, so the book's example doesn't keep that generated file. The check script creates and verifies it in a temporary copy instead.

The everyday package commands form one workflow:

| Command | Purpose |
| --- | --- |
| `blood pkg search [QUERY...]` | Search the offline first-party package catalog before writing a reusable helper. |
| `blood pkg add SOURCE [--test] [--caps ...]` | Add an ordinary or test-only dependency and edit the member's manifest. |
| `blood pkg remove NAME [--test] [--dry-run]` | Remove a dependency; preview first with `--dry-run`. |
| `blood pkg update [NAME] [--dry-run] [--offline]` | Re-resolve fetched dependencies and update the lock. Naming a local `.Path` dependency is refused because local members aren't tracked in `package.lock`. |
| `blood pkg lock [--offline]` | Resolve dependencies and record their contents in `package.lock`. |
| `blood pkg fetch [--offline]` | Fetch and verify locked external packages, or verify that none are needed. |
| `blood pkg why NAME` | Explain why a package is present and show its dependency chains. |
| `blood pkg info NAME` | Inspect one package's source, dependencies, and authority. |

Run `add` and `remove` from the member whose manifest should change. A name can't appear in both `deps` and `test_deps`. For external dependencies, a fetched package's own `test_deps` aren't fetched for our workspace.

## Capabilities are package authority

The manifests already contain the security boundary we need for this small program. `shelfdesk` has `caps: [.Stdio]`, which covers its `main` function's `needs { std.sys.Stdio }`. `shelfmath` has `caps: []`, and the application's dependency edge also gives it `caps: []`.

A function's `needs` row and a package's `caps` row answer different questions:

- `needs` says which services a particular function requires from its caller or provider.
- `caps` sets a package-level ceiling for selecting providers and for the authority the package may pass to dependencies.

Without a `caps` field, the package's `needs` determine its ceiling. The possible capability names are `.Fs`, `.Net`, `.Process`, `.Env`, `.Stdio`, `.Tty`, `.Clock`, `.Random`, `.Db`, and `.Scheduler`. Tests can have a separate `test_caps` allowance, which also matters when checking `test_deps`.

### A zero-capability library can't choose live output

Let's test the library's boundary rather than merely reading it. Temporarily append this test to `shelfmath/lib.blood`:

```blood
test "live output exceeds the library ceiling" {
    provide { std.sys.SystemStdio } {
        std.sys.Stdio.write_out("not pure")?
    }
}
```

Run `blood check` from the workspace root. Blood refuses the package before running anything. This diagnostic is abridged to the refusal, hint, and error count; the exact source location depends on where you appended the test and the surrounding whitespace:

```text
[access] rejected service_wiring: cannot provide `std.sys.SystemStdio`: package does not declare capability `.Stdio` (shelfmath:shelfmath.live output exceeds the library ceiling) ...
  hint: add the missing capability to `caps` or `test_caps` in `package.blood`, or provide only the needed layers
error: 1 definition(s) refused
```

The test tries to select the live standard-output layer inside a package that allows no capabilities. Adding another `needs` row wouldn't expand that ceiling. If a test genuinely needs this authority, `test_caps: [.Stdio]` is the test-only manifest change; here the better response is to remove the temporary test and preserve the library's pure boundary. Restore `lib.blood`, then run `blood check` and `blood test` again. The three original tests pass, and `blood run shelfdesk.main` still prints the same report.

There is an important limit to this rule for local workspace code in v0.0.30. A local member's function can still use service authority handed to it by its caller through `needs`, even when that member has `caps: []`. We verified this by adding a temporary `shelfmath.announce` function with `needs { std.sys.Stdio }` and calling it from our application. The zero-capability refusal above governs the library selecting `SystemStdio` itself; it isn't a sandbox around every call into workspace code. Our actual `shelves_needed` and `describe` functions declare no services at all, so their purity is visible in their signatures as well as the manifest.

### Direct and transitive external grants

Fetched packages start with no external-package authority. A direct dependency receives only the capabilities in its `Dep { caps: [...] }`. Its own manifest can request less authority, but it can't use its own grants to expand what our root allows.

A dependency of a dependency needs a root `Grant` when it requires authority. Each grant also names the dependency's `source`: `.Blood` for an official package, or `.Git { url, path? }` for a Git package. A grant identifies that source only; the dependency's own `Dep` carries its tag, branch, or revision. Suppose our application directly depended on `http`, and that package brought in a scheduling package that needed a clock. The workspace could contain:

```blood
grants: [
    Grant { via: ["http", "schedule"], source: .Blood, caps: [.Clock] }
]
```

The `via` path starts at the direct dependency and ends at the package receiving the grant. Each step must select the revision recorded in the lockfile. A parent forwarding `allow_ffi` outside that path also needs `allow_ffi` itself. The direct `http` dependency would get its own authority through its `Dep`, not through another `Grant`; a package can't be in both `deps` and a `Grant`. In a standalone package, grants go in its `package.blood`. In a workspace, they go in `workspace.blood`. Grants inside fetched packages don't count at our root.

Every package a source file names directly must be declared in `deps` or `test_deps`; a transitive package alone isn't enough to call its names, even if a root `Grant` authorizes its capabilities. If code calls into a package directly, add that package as a direct dependency with the authority and FFI flags it needs. `blood pkg add http` prints the direct `Dep` and any suggested `Grant` lines to review. Its `--caps` option changes only the direct `Dep`; it doesn't approve every transitive package. Review the complete chain, then run `blood pkg lock` to validate the authority decisions and pin the resolved contents.

Capabilities make service authority visible; they aren't a claim that arbitrary native code is sandboxed. C and callback authority use separate FFI settings, and trusted native code has the process's rights. We'll keep this chapter's boundary in pure Blood.

## Keep the toolchain and dependency versions together

We wrote the compiler pin once in `workspace.blood`:

```blood
toolchain: "0.0.30"
```

The version has no leading `v`. Use these commands to inspect or manage installed versions:

```sh
blood toolchain list
blood toolchain install 0.0.30
blood toolchain use 0.0.30
```

`use` edits the current workspace's pin. `install` downloads a compiler, while `list` marks the version currently running. Blood v0.0.30 won't automatically switch to a checkout pin older than 0.0.30. For supported pins, Blood can download a missing version. Set `BLOOD_TOOLCHAIN_AUTO=0` or `BLOOD_OFFLINE=1` to make a missing version an error instead. `BLOOD_TOOLCHAIN=local` ignores the project pin and uses the toolchain already supplied by the environment; the book's check script uses that mode so checking examples never downloads another compiler.

Official `.Blood` dependencies follow the compiler's release tag. After deliberately changing a project's toolchain version, run `blood pkg update` to re-resolve those dependencies and update the lock. This is different from the package's own `version` field and from choosing an arbitrary `.Git` branch or revision.

## Choose the smallest useful boundary

We now have three different levels of structure:

- A **file** groups related definitions and tests. Repeating the same namespace lets sibling files share package code without imports.
- A **package** has one `package.blood`, an exported API, dependencies, and capability settings.
- A **workspace** groups packages with one member list, root grants, and one toolchain pin.

Start with files when the code shares one API and authority boundary. Split a package when reuse, dependency ownership, entry points, or capability limits make that boundary useful. Keep `pub` for the operations callers need and `priv` for implementation details. The workspace then gives us one place to check the whole application without hiding which package owns each decision.

## Exercises

1. Add assertions for `shelves_needed(10, 4)` and `shelves_needed(10, 5)`. Predict both results, then run only `shelfmath`'s tests.
2. Change the application's `main` to call `report(9, 0)`. Predict the output from the library's `.None` branch, run it, and restore `report(9, 4)`.
3. Remove `source: .Path { path: "../shelfmath" }` from the application's `Dep`, leaving its name and `caps`. Run `blood check` and `blood pkg info shelfmath` to confirm member-by-name lookup, then restore the explicit path.
4. Temporarily change `shelf_noun` from `priv` to `pub`. Where does it newly appear in `blood map --sig`? Restore `priv` afterward.
