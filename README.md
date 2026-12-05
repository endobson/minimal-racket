# Minimal Racket

Bazel Bzlmod rules and toolchains for compiling and running Racket code using official Minimal Racket distributions, including a persistent Bazel compiler worker (`build_rules/racket-compiler.rkt`).

## Repository Layout

- `racket.bzl` — Starlark rules (`racket_library`, `racket_binary`, `racket_test`, `racket_collection`, `bootstrap_racket_library`) and toolchain rules (`racket_toolchain`, `racket_bootstrap_toolchain`).
- `BUILD` — Linux (`x86_64`) and macOS (`x86_64`) toolchain implementations and registrations (including cross-compilation pairs).
- `MODULE.bazel` — `http_file` definitions for Minimal Racket release tarballs and `register_toolchains(...)`.
- `linux/v<ver>/` and `osx/v<ver>/` — Per-version `BUILD` and `files.bzl` targets extracting compiled `.zo` files and binaries.
- `build_rules/` — Persistent Racket compiler worker (`racket-compiler.rkt`), built with `bootstrap_racket_library`.
- `examples/` — Example libraries, collections, binaries, and tests (`//examples:test-example`, `//examples:data-example_test`).
- `updating/` — Upgrade guide (`updating/updating.md`) and `.zo` file list extractor (`updating/extract-files.rkt`).

## Building and Testing

Build the active Linux toolchain, compiler worker, and examples (replace `v9.1` with `v<VER>` when testing a newly added version):

```bash
bazel build //linux/v9.1:all //build_rules:all //examples/...
bazel test --build_tests_only //...
```

### Caveats

- **Avoid unfiltered `bazel build //...` or `bazel test //...` (without `--build_tests_only`)**: Legacy version directories (such as `//linux/v8.0` and `//osx/v8.0`) reference older `download.racket-lang.org` installer URLs that now return HTTP 404.
- **Bazel lockfile version**: `MODULE.bazel.lock` uses lockfile version 26 (Bazel 9). When running Bazel 8 (for example, Bazel 8.6.0 used by `yaspl2`), pass `--lockfile_mode=off` to avoid lockfile version errors or downgrading `MODULE.bazel.lock`:
  ```bash
  bazel build --lockfile_mode=off //linux/v9.1:all //build_rules:all //examples/...
  bazel test --lockfile_mode=off --build_tests_only //...
  ```

## Using from Downstream Repositories (e.g., `yaspl2`)

Downstream projects currently load this repository via `http_archive` rather than `bazel_dep`. Because Bazel does not evaluate `minimal-racket/MODULE.bazel` for an `http_archive`, a downstream `MODULE.bazel` must declare:

1. `http_archive(name = "minimal_racket", ...)` pinned to a commit of `endobson/minimal-racket`.
2. The matching `http_file(name = "racket_minimal_x86_64_<ver>_linux", ...)` referenced by `//linux/v<ver>:BUILD`.
3. `register_toolchains("@minimal_racket//:...")`.

Make Racket version updates and rule changes directly in this repository (see [`updating/updating.md`](updating/updating.md)) rather than patching `@minimal_racket` downstream.

To test an un-upstreamed commit in a downstream repository before merging into `endobson/minimal-racket`, download the commit archive as `<COMMIT_SHA>.tar.gz` into a temporary directory and pass `--distdir=<dir>` to Bazel so it verifies the exact upstream `http_archive` URL, `strip_prefix`, and `integrity` hash.
