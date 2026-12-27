# The Blood Book

This repository contains documentation, not an implementation of Blood. The current target is **Blood v0.0.25**.

Read `PLAN.md` before changing scope or chapter structure and `CONTRIBUTING.md` before editing examples or prose.

## Non-negotiable rules

- Never invent Blood syntax, APIs, diagnostics, or behavior. Check the pinned `blood guide`, `blood map`, `blood show`, command help, or a focused experiment.
- Use the website and upstream development branch for priorities, not v0.0.25 syntax.
- Complete programs live under `examples/` and are included in Markdown. Keep their manifests pinned to the book's Blood version.
- A successful `mdbook build` does not verify Blood code or shell output.
- Run `./scripts/check.sh` after changing examples, commands, links, the outline, or chapter content.
- Intentional failures need a clear explanation and, where practical, an automated expectation in `scripts/check.sh`.
- Do not commit `book/` or `.blood/` output.
- Do not duplicate standard-library signature inventories. Teach concepts and point to live inspection commands.
- Preserve warnings about pre-alpha behavior, unaudited cryptography/TLS, FFI trust, and unsupported production claims.
- Follow the Rust-inspired tone and voice defined in `CONTRIBUTING.md` for both new and existing reader-facing prose. Do not imitate Rust's exact wording or add forced folksiness.

## Writing workflow

Use small experiments and change one condition at a time. Keep useful rejected programs and failing tests, but explain why they fail and how to fix them. Separate observed behavior, documented semantics, and unresolved questions.

Prefer drafting one complete vertical slice over filling many placeholders. Split oversized chapters when real content requires it; do not grow the outline merely to mirror every upstream feature.

## Review standard

Check technical correctness, teaching order, reproducibility, local links, version consistency, and whether claims exceed the evidence. For performance material, require a workload and measurement rather than intuition.
