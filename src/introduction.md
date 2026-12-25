# The Blood Book

> **Under construction:** most chapters are placeholders. This edition targets Blood v0.0.22. Blood is early pre-alpha and may change without backward compatibility.

Welcome to an independent, practical book about [Blood](https://blood-lang.org), a systems programming language with ownership checking, typed effects, built-in verification, and native and WebAssembly targets.

## Who this book is for

The guide assumes that you have written programs before, but not that you know Blood or systems programming. Unfamiliar ideas are introduced through complete examples, tests, and deliberate mistakes. Later parts assume the working knowledge developed in the guide.

## How to use the book

- **The Guide** is designed to be read in order. Concept chapters and projects build a working mental model of Blood.
- **The Reference** is for looking up language rules, tools, conventions, and current limitations after you have started using Blood.
- **Advanced Blood** explores representation, ownership boundaries, contracts, interoperability, and low-level behavior.
- **Performance** is for readers ready to measure and improve real programs. It favors reproducible experiments over optimization folklore.

Start with [Getting Started](guide/getting-started.md) if you are new to Blood. Use the navigation to jump to reference material when you already know what you need.

## Relationship to official documentation

The [Blood repository](https://github.com/anomalyco/blood) and the installed `blood guide` command are the primary upstream references. This book expands their compact explanations into a learning path; it is not official or normative documentation.

For exact APIs in your installed version, use `blood map` and `blood show`. If this book and your toolchain disagree, check the toolchain version before copying an example.

## A note on safety and readiness

Blood's ownership checker has known gaps, and its cryptography and TLS are unaudited. Do not treat pre-alpha warnings or safe-looking examples as a production security guarantee. Version-specific limitations are called out where they affect an example.
