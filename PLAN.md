# Content and Maintenance Plan

## Purpose

The Blood Book is a learning project as much as a documentation project. Its goal is to develop an accurate, practical understanding of Blood and turn that understanding into a guide, reference, advanced companion, and performance handbook.

The book targets **Blood v0.0.25** until a deliberate version-update pass changes that pin.

## Audience

The guide assumes general programming experience but no prior Blood or systems-programming knowledge. Concepts specific to Blood are introduced through runnable examples and deliberate mistakes.

The advanced and performance parts assume working knowledge of the guide. The reference is optimized for lookup rather than sequential reading.

## Goals

- Teach readers to write, test, inspect, and improve real Blood programs.
- Explain Blood's distinctive ideas, not only its syntax.
- Preserve useful compiler errors and failed experiments as learning material.
- Make complete examples executable against the pinned toolchain.
- Distinguish measured behavior, documented semantics, and open questions.
- Keep prose maintainable as the pre-alpha language changes.

## Non-goals

- Duplicating the standard-library signature inventory already available through `blood map` and `blood show`.
- Presenting the book as official or normative Blood documentation.
- Claiming production readiness, security guarantees, or performance results that have not been established.
- Covering every first-party package or completing the outline before the early chapters validate the teaching approach.

## Reading model

- **The Guide** is sequential. Concept chapters alternate with projects and experiments.
- **The Reference** provides concise lookup material and points to live tooling for exact APIs.
- **Advanced Blood** explains representation, invariants, boundaries, and lower-level interactions.
- **Performance** teaches measurement before optimization and prefers reproducible case studies over general claims.

Exercises are intentionally unsolved in the prose. Tested example projects may demonstrate relevant techniques, but the book does not promise a separate solution for every exercise.

The reader-facing tone follows the canonical guidance in `CONTRIBUTING.md`: patient, conversational, direct, and similar in teaching spirit to the Rust books. Apply it when revising existing chapters as well as when drafting new ones.

## Editorial sources

For version-specific behavior, use sources in this order:

1. Experiments with the pinned toolchain.
2. The matching local `blood guide`, `blood map`, `blood show`, and command help.
3. Source and documentation tagged `v0.0.25` in the Blood repository.
4. The Blood website and upstream development branch for feature discovery and project priorities only.

Do not combine syntax or behavior from different Blood versions without labeling the difference. If sources conflict, reproduce the behavior with the pinned compiler and record the uncertainty rather than choosing the most convenient explanation.

## Chapter lifecycle

1. **Placeholder:** a possible topic, not a promise of complete coverage.
2. **Drafted:** prose and experiments exist.
3. **Verified:** complete examples pass `./scripts/check.sh`; intentional failures have an automated expectation where practical.
4. **Reviewed:** technical accuracy, teaching sequence, and unnecessary complexity have been independently reviewed.

A chapter does not become verified merely because `mdbook build` succeeds. mdBook does not compile Blood or validate command output. States are cumulative: a Reviewed chapter must also remain verified.

## Current chapter status

| Chapter | State | Evidence |
| --- | --- | --- |
| Getting Started | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| A First Project | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Values, Functions, and Control Flow | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Structs, Enums, and Pattern Matching | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Collections and Iteration | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Failures and Error Handling | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Text, Bytes, and Slices | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Ownership and Views | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Testing Fundamentals | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Effects and Services | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Generics, Traits, and Refinement Types | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Packages and Application Structure | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Structured Concurrency | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Property Testing and Model Checking | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Compile-Time Derivation | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Building a Complete Application | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| UI and Platform Targets | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Language Reference | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Standard Library | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Command-Line Tools | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Style and Idioms | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Naming and API Conventions | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Common Traps and Current Gaps | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Memory and Data Layout | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Linear Resources and Cleanup | Verified | v0.0.25 migration: mirror-backed `./scripts/check.sh`; re-review pending |
| Contracts and Totality | Verified | Deepening pass complete; mirror-backed `./scripts/check.sh`; multi-clause, read-only, failure-path, totality, and Ord proof probes; review loops clean |
| Foreign Function Interface | Verified | Deepening pass complete; mirror-backed `./scripts/check.sh`; errno failure, nullable CStr, C callback, generated header, C host export/trap, undeclared-FFI probes; review loops clean |
| WebAssembly | Verified | Deepening pass complete; mirror-backed `./scripts/check.sh`; freestanding build, import/export ABI, Node.js host memory growth and trap handling; review loops clean |
| Safe SIMD and Low-Level Programming | Verified | Deepening pass complete; mirror-backed `./scripts/check.sh`; scalar/vector parity, saturating/wrapping arithmetic, load/lane bounds traps, proof inspection; review loops clean |
| Measurement First | Verified | Deepening pass complete; mirror-backed `./scripts/check.sh`; shared workload, correctness tests, deterministic allocation/copy counters and Span; review loops clean |
| Profiling and Benchmarking | Verified | Deepening pass complete; mirror-backed `./scripts/check.sh`; allocation profiles, benchmark run, saved comparisons and help checks for `perf-lab`; review loops clean |
| Optimization Case Studies | Verified | Deepening pass complete; mirror-backed `./scripts/check.sh`; split-versus-streaming workload with tests, profile, benchmark, and allocation evidence; review loops clean |

Update this table whenever a chapter changes state. During a Blood version update, move affected chapters back to **Drafted** until their behavior is revalidated, then restore **Verified**. Restore **Reviewed** only after a fresh independent review. This table is the marker required by the version-update procedure below.

## Milestones

### 1. Foundation

**Status:** complete. Getting Started and A First Project are Verified on Blood v0.0.25 (re-review pending), and the supporting infrastructure has passed independent review.

- Establish the editorial and source policies.
- Add the checked Getting Started example and intentional-failure scenario.
- Build the book and check local links in CI.
- Finish Getting Started and A First Project as the first teaching vertical slice.

### 2. Everyday Blood

- Values, functions, control flow, structured data, and collections.
- Failures, text and bytes, ownership, and ordinary tests.
- Effects and testing with replacement services.
- Generics, traits, packages, and application structure.

**Exit condition:** a reader can build and test a small command-line application without following unexplained incantations.

### 3. Distinctive Blood

- Refinement types and contracts.
- Structured concurrency.
- Property testing and model checking.
- Compile-time derivation.
- A multi-chapter complete application.

**Exit condition:** the book demonstrates why Blood's design matters, with verified examples and explicit current limitations.

### 4. Later tracks

Develop the reference, advanced, UI, platform, and performance material in response to questions exposed by the guide. Split broad placeholders when drafted rather than expanding the table of contents speculatively.

Performance chapters should contain a workload, baseline, measurement method, one controlled change at a time, correctness checks, and results labeled with their environment.

## Version updates

A Blood version update is a dedicated change, not a background edit:

1. Update the toolchain in `flake.nix` and every version-specific reference.
2. Read the new release notes and guide cards.
3. Run `./scripts/check.sh` and investigate every changed result.
4. Recheck prose, diagnostics, links, intentional failures, and performance claims.
5. Mark chapters whose behavior has not yet been revalidated.

## Completion criteria

The project is healthy when a new contributor can determine what to write, which sources to trust, how to verify it, and which Blood version it describes without reading the conversation that produced the repository.
