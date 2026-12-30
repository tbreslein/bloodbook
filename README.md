# The Blood Book

An independent guided tutorial, language reference, advanced companion, and performance handbook for [Blood](https://blood-lang.org). This repository is also a learning project: examples are developed and verified alongside the prose.

**Status:** all chapters are drafted and reviewed against **Blood v0.0.28**, which is early pre-alpha. Examples and commands are checked against the pinned toolchain, but the language and tools may change without backward compatibility.

## Read and preview

Install Nix with flakes enabled, then either enter the shell directly:

```sh
nix develop
mdbook serve --open
```

or allow the included direnv configuration:

```sh
direnv allow
mdbook serve --open
```

To generate static HTML without starting the preview server:

```sh
mdbook build
```

The output is written to `book/`. Chapter sources are ordinary Markdown files under `src/`; `src/SUMMARY.md` controls navigation.

## Verify changes

```sh
./scripts/check.sh
```

This runs the Blood example checks, the documented failure-and-fix workflow, an mdBook build, and local link checking. Continuous integration runs the same command on Linux.

## Project documents

- `PLAN.md` — audience, scope, milestones, source priorities, and version updates.
- `CONTRIBUTING.md` — authoring conventions, example policy, and development workflow.
- `AGENTS.md` — correctness and verification rules for coding agents.

## Repository layout

- `src/guide/` — sequential concepts and projects.
- `src/reference/` — lookup-oriented material.
- `src/advanced/` — representation, invariants, and platform boundaries.
- `src/performance/` — measurement and optimization case studies.
- `examples/` — executable Blood packages used by the prose.
- `scripts/check.sh` — the complete local verification command.

## License and attribution

Prose is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Code examples are licensed under the MIT License. See `LICENSE` and `LICENSE-MIT`.

Blood is developed by [Anomaly](https://github.com/anomalyco/blood). This book is independent and is not official or normative Blood documentation. Upstream material used in the book must retain appropriate attribution and license notices.
