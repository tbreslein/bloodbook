# Contributing

## Development shell

With Nix flakes enabled:

```sh
nix develop
```

If you use direnv, run `direnv allow` instead. The shell provides the pinned Blood toolchain, mdBook, and the link checker.

## Checks

Run the complete local check before submitting changes:

```sh
./scripts/check.sh
```

It checks, lints, tests, builds, and runs the executable examples; exercises the documented inspection commands; verifies the intentional test failure and its fix; builds mdBook; and checks local Markdown links.

The script sets `BLOOD_TOOLCHAIN=local` so it always tests the toolchain supplied by the development shell rather than downloading another one.

## Adding or changing a chapter

1. Read `PLAN.md` for audience, scope, and source priorities.
2. Add the Markdown file under `src/` and link it from `src/SUMMARY.md`.
3. State learning goals and build explanations around small experiments.
4. Show deliberate compiler errors or failing tests when they clarify a rule.
5. Keep intentionally failing output labeled as exact or abridged. Do not silently rewrite diagnostics.
6. Run the complete check.

Use ordinary Markdown. Commit sources, not the generated `book/` directory or `.blood/` stores.

## Blood examples

Complete programs belong in a real package under `examples/` with a pinned `toolchain` in `package.blood`. Include them from Markdown instead of maintaining a second copy:

````markdown
```blood
{{#include ../../examples/getting-started/main.blood}}
```
````

Small fragments may remain inline when they are edits to a complete example. Their starting and final states must still be exercised by the example checks.

Do not invent syntax or signatures from memory. Use the pinned `blood guide`, `blood map`, `blood show`, and focused experiments. Do not paste generated API inventories into the book.

## Prose conventions

- Write for programmers new to Blood, not for compiler authors by default.
- Define Blood-specific vocabulary when it first becomes necessary.
- Prefer one controlled change per experiment.
- Distinguish current behavior from guarantees and proposals.
- Label pre-alpha gaps and security limitations precisely.
- Keep performance claims tied to a workload, environment, and measurement.
- Credit upstream material and link to the exact version used.

## Licensing

By contributing, you agree that prose is licensed under CC BY 4.0 and code examples under MIT, as described in `LICENSE` and `LICENSE-MIT`. Preserve existing attribution and license notices when adapting material.
