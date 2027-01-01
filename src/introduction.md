# The Blood Book

> **Pre-alpha edition:** this book targets Blood v0.0.30. Blood is early pre-alpha and may change without backward compatibility, so use the version pinned in the examples.

Welcome to The Blood Book, an independent guide to [Blood](https://blood-lang.org). Blood is a systems programming language with ownership checking, typed effects, built-in verification, and native and WebAssembly targets. We'll explore those ideas by writing small programs, changing them, and seeing what the compiler and test runner tell us.

## Who this book is for

You don't need to know Blood to read this book, and you don't need a background in systems programming. We do assume that you've written some code before and are comfortable with basic programming ideas.

When Blood introduces an unfamiliar concept, we'll build up to it with examples. Some examples are meant to fail: understanding why the compiler rejects a program is often just as useful as making the program work.

## How to use this book

The four parts have different purposes:

- **The Guide** is designed to be read in order. Concepts and projects build on one another, so later chapters assume that you're comfortable with earlier examples.
- **The Reference** is for looking up language rules, tools, conventions, and current limitations once you've started using Blood.
- **Advanced Blood** looks more closely at representation, ownership boundaries, contracts, interoperability, and low-level behavior.
- **Performance** shows how to measure and improve real programs. It favors reproducible experiments over optimization folklore.

If you're new to Blood, begin with [Getting Started](guide/getting-started.md). If you already know what you're looking for, jump directly to the relevant reference chapter.

## Relationship to official documentation

The [Blood repository](https://github.com/anomalyco/blood) and the installed `blood guide` command are the primary upstream references. This book turns their compact explanations into a more gradual learning path; it isn't official or normative documentation.

For exact APIs in your installed version, use `blood map` and `blood show`. If this book and your toolchain disagree, check the toolchain version before copying an example. Blood is changing quickly, and a small version difference can matter.

## A note on safety and readiness

Blood's ownership checker has known gaps, and its cryptography and TLS are unaudited. Safe-looking examples and pre-alpha warnings are not a production security guarantee. We'll call out version-specific limitations when they affect something we're doing.
