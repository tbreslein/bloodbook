---
name: bloodbook blood version update
description: Update bloodbook's pinned Blood toolchain — bump flake pins, migrate all examples/manifests/locks, update check.sh and book prose, fix breakages, and report std-lib opportunities. Use for Blood version bumps in this repo or when /update-blood delegates to it.
---

# bloodbook Blood version update

Inputs: TARGET is the Blood version to move to (if absent, read the latest release tag from https://api.github.com/repos/anomalyco/blood/releases/latest and strip the leading `v`). If /update-blood delegated to you, it supplies TARGET, the cache directory containing `source/` release notes, `old-skill/`, `signatures.txt`, `api-diff.txt` and `pins.env`, plus the updated skill path. Otherwise load the `blood` skill at `~/gearflake/dotfiles/opencode/skills/blood/SKILL.md` and fetch the vTARGET release archive for its release notes. When present, the cache directory `~/Projects/.blood-versions/vTARGET/` holds `source/` release notes, `old-skill/`, `signatures.txt` and `api-diff.txt` for analysis.

Read `AGENTS.md` and `CONTRIBUTING.md` first: never invent Blood behavior — verify against the pinned toolchain (`blood guide`, `blood map`, `blood show`, command help, focused experiments); run `./scripts/check.sh` after changing examples, commands, links, the outline, or chapter content; do not commit `book/` or `.blood/` output. Check `git status` first and never commit pre-existing unrelated changes.

If the orchestrator supplied cached hashes (`$HOME/Projects/.blood-versions/vTARGET/pins.env`), run `~/gearflake/scripts/bump-blood-flake.sh <TARGET> .` from this repo root instead of editing `flake.nix` by hand. Otherwise bump the Blood pin in `flake.nix` directly:
- set `version = "TARGET"`
- refresh `sourceHash` with `nix store prefetch-file --unpack --json https://github.com/anomalyco/blood/archive/refs/tags/vTARGET.tar.gz`
- refresh each release asset hash (`macos-arm64`, `linux-x86_64`, `linux-arm64`) with `nix store prefetch-file --json <url>`
- keep SRI `sha256-...` format; leave unrelated dependencies unchanged
- update `flake.lock` only if an input changed

## Verify and fix

This is a docs/book repo with no root package: 29 example package roots under `examples/` (including the `examples/shelfspace` workspace). Verification ladder:
- every `examples/*/package.blood` has `toolchain: "TARGET"` (29 manifests; e.g. `examples/fizzbuzz/package.blood:5`)
- per-package compile check from each example root: `nix develop --command env BLOOD_TOOLCHAIN=local blood check` (using the example workspace where applicable)
- canonical full verification: `nix develop --command ./scripts/check.sh` (mdbook build, examples, CLI output assertions, links); CI `.github/workflows/check.yml` runs this exact command

Known bump breakage patterns: 0.0.27 manifests need `Grant { source: ... }` (e.g. `examples/chapterdesk/package.blood:8`); git-dep locks (`examples/airlock/package.lock`, `examples/chapterdesk/package.lock`) pin `refs/tags/v0.0.OLD` and need `blood pkg update` (or `blood pkg lock --offline` if dependencies are local); removed/changed std/UI APIs surface in example code; examples may be documenting stale behavior rather than merely failing to compile — read the prose before patching.

## Bump bookkeeping required by this repo

Update all version-consistency surfaces:
- all `examples/*/package.blood` `toolchain:` fields
- `scripts/check.sh`: every hardcoded `blood toolchain use OLD`, template `sed` patterns for the `toolchain:` line, and lock assertions expecting `ref: "refs/tags/v0.0.OLD"`
- prose target/version claims in `README.md`, `AGENTS.md`, `PLAN.md`, and `src/` pages that state the current pinned version or current-version behavior; update technical claims for new behavior from release notes/`blood show`, but preserve historical migration notes and truthful historical benchmark baselines
- if a chapter/example changes materially, update its status/notes in `PLAN.md`

Expect a coordinated migration commit; treat these repo-mandated docs/script updates as part of the version bump. Commit the bump, breakage fixes and required version bookkeeping only, staging explicit paths. Plain `git push` (git rejects non-fast-forward by default; there is no `--ff-only` push option) only when nothing beyond that was changed; otherwise leave unpushed and report what remains.

## Read-only analysis (do not apply)

Using cached `api-diff.txt`/`signatures.txt`, release notes and old-vs-new skill diff, inspect examples and prose for concrete useful std-lib/language changes (new std function replacing hand-written code, new feature simplifying an example or removing a workaround, changed/removed API used by examples). Cite file paths and line numbers, explain change and benefit, and state explicitly when none. Do not apply these suggestions.

Report back: checks/script results (`./scripts/check.sh` result or blocked reason), breakage fixes, version bookkeeping changes, commit hash and push status (or why not pushed and what remains), and read-only std-lib/language findings.
