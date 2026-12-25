# The Blood Book

A guided tutorial, language reference, and performance handbook for [Blood](https://blood-lang.org). The book currently targets Blood v0.0.22 and contains placeholder content.

## Build and preview

Enter the Nix development shell, then run:

```sh
mdbook build
mdbook serve --open
```

Generated HTML is written to `book/`. Edit `src/SUMMARY.md` to change navigation and add chapters; all chapter content lives in ordinary Markdown files under `src/`.
