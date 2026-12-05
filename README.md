# Minimal Racket

Bazel Bzlmod rules and toolchains for compiling and running Racket code using official Minimal Racket distributions, including a persistent Bazel compiler worker (`build_rules/racket-compiler.rkt`).

## Repository Layout

- `racket.bzl` — Starlark rules (`racket_library`, `racket_binary`, `racket_test`, `racket_collection`, `bootstrap_racket_library`) and toolchain rules (`racket_toolchain`, `racket_bootstrap_toolchain`).
- `BUILD` — Linux (`x86_64`) and macOS (`x86_64`) toolchain implementations and registrations (including cross-compilation pairs).
- `MODULE.bazel` — Bzlmod module declaration (`bazel_dep` on `platforms`), `http_file` definitions for Minimal Racket release tarballs, and `register_toolchains(...)`.
- `linux/v<ver>/` and `osx/v<ver>/` — Per-version `BUILD` and `files.bzl` targets extracting compiled `.zo` files and binaries.
- `build_rules/` — Persistent Racket compiler worker (`racket-compiler.rkt`), built with `bootstrap_racket_library`.
- `examples/` — Example libraries, collections, binaries, and tests (`//examples:test-example`, `//examples:data-example_test`).
- `updating/` — Upgrade guide (`updating/updating.md`) and `files.bzl` generator (`updating/extract-files.sh`).

## Building and Testing

```bash
bazel build //...
bazel test //...
```

## Using from Downstream Repositories (e.g., `yaspl2`)

Load this repository as a Bzlmod module via `bazel_dep` and `archive_override`:

```starlark
bazel_dep(name = "minimal_racket", version = "0.0.0")

archive_override(
  module_name = "minimal_racket",
  integrity = "<SRI_SHA256>",
  strip_prefix = "minimal-racket-<COMMIT_SHA>",
  urls = ["https://github.com/endobson/minimal-racket/archive/<COMMIT_SHA>.tar.gz"],
)
```

Because `minimal-racket/MODULE.bazel` is evaluated directly by Bzlmod, downstream repositories do not need to duplicate `http_file` entries or `register_toolchains(...)` declarations.

Make Racket version updates and rule changes directly in this repository (see [`updating/updating.md`](updating/updating.md)) rather than patching `@minimal_racket` downstream.

To test an un-upstreamed commit in a downstream repository before merging into `endobson/minimal-racket`, either:
- Pass `--override_module=minimal_racket=/path/to/minimal-racket` (optionally with `--lockfile_mode=off` to avoid modifying `MODULE.bazel.lock`), or
- Download the commit archive as `<COMMIT_SHA>.tar.gz` into a temporary directory and pass `--distdir=<dir>` so Bazel verifies the exact upstream `archive_override` URL, `strip_prefix`, and `integrity` hash.
