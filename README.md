# Minimal Racket

Bazel Bzlmod rules and toolchains for compiling and running Racket code using official Minimal Racket distributions, including a persistent Bazel compiler worker (`build_rules/racket-compiler.rkt`).

## Repository Layout

- `racket.bzl` — Starlark rules (`racket_library`, `racket_binary`, `racket_test`, `racket_collection`, `racket_phase_shift`, `bootstrap_racket_library`) and toolchain rules (`racket_toolchain`, `racket_bootstrap_toolchain`).
- `BUILD` — Linux (`x86_64`) and macOS (`x86_64`) toolchain implementations and registrations (including cross-compilation pairs).
- `MODULE.bazel` — Bzlmod module declaration (`bazel_dep` on `platforms`), `http_file` definitions for Minimal Racket release tarballs, and `register_toolchains(...)`.
- `linux/v<ver>/` and `osx/v<ver>/` — Per-version `BUILD` and `files.bzl` targets extracting compiled `.zo` files and binaries.
- `build_rules/` — Persistent Racket compiler worker (`racket-compiler.rkt`), built with `bootstrap_racket_library`.
- `examples/` — Example libraries, collections, binaries, and tests (including phase-aware dependency, `define-runtime-path`, and `racket_phase_shift` tests).
- `updating/` — Upgrade guide (`updating/updating.md`) and `files.bzl` generator (`updating/extract-files.sh`).

## Building and Testing

```bash
bazel build //...
bazel test //...
```

## Phase-Indexed Dependencies

`racket.bzl` tracks `data` files by Racket phase (`data_by_phase` in `RacketInfo`) while propagating `.zo` files and collection `links` across all phases:

- **`racket_library` dependency attributes:**
  - `deps` (shift `0`) — `(require ...)`
  - `for_syntax_deps` (shift `+1`) — `(require (for-syntax ...))`
  - `for_template_deps` (shift `-1`) — `(require (for-template ...))`
  - `for_label_deps` (`None` / no data propagation) — `(require (for-label ...))`
- **`racket_library` data attributes:**
  - `data` — phase-`0` runtime assets (such as `define-runtime-path` inputs).
  - `for_syntax_data` — phase-`1` assets read directly by the library's own `begin-for-syntax` / macro code.
- **`racket_phase_shift(name, shift, deps)`:** Shifts `data_by_phase` keys of `deps` by an arbitrary integer `shift` (for example, `shift = 2` for `(require (for-meta 2 ...))`).

Because Racket's module declarer resolves imported `.zo` headers and collection links across all phases at both compile time and runtime, `zos` and `links` propagate across every phase boundary. However, only phase `>= 1` `data` is passed to `RacketCompile` actions, and only phase `0` `data` is included in `racket_binary`/`racket_test` runtime runfiles. As a result, changing runtime-only `data` files does not invalidate phase-`0` `RacketCompile` actions, while runtime `data` from a `for_syntax_deps` (or `for-meta k`) library is automatically available during downstream compilation.

When compile-time `data` is present, `build_rules/racket-compiler.rkt` stages dependency `.zo` files, collection link files, and compile-time `data` into a temporary merged root directory so `define-runtime-path` resolves identically to runfiles without leaking temporary paths into compiled `.zo` outputs.

## Implementation Notes

- **Module declaration vs. instantiation across phases:** When loading a compiled module at runtime (e.g., `racket -u`), Racket's module declarer resolves `.zo` headers and collection links from `module-compiled-imports` across *all* phases (`0`, `for-syntax`, `for-template`, `for-label`, `for-meta k`), even though only phase `0` is instantiated. That is why `RacketInfo.zos` and `RacketInfo.links` accumulate across all phases while `data_by_phase` restricts runtime `data` to phase `0` and compile-time `data` to phases `>= 1`.
- **Persistent worker invalidation:** Bazel's `supports-workers: 1` worker key hashes `tools` rather than `inputs`. In [`racket_compile`](racket.bzl), `toolchain.exec_core_racket.files` and `toolchain.bazel_tools` (`.zo`s, links, and phase-0 data) must remain in `tools` so Bazel restarts persistent workers whenever `build_rules/racket-compiler.rkt` or the exec toolchain changes.
- **Staged `define-runtime-path` determinism:** `current-write-relative-directory` relativizes serialized paths and module-path indices, but `racket/runtime-path` (`this-expression-source-file`) still emits a fallback `(bytes->path #"<load-dir>/<file>")` byte-string literal unless `path->collects-relative` recognizes the path as collection-relative. During staged compilation in [`build_rules/racket-compiler.rkt`](build_rules/racket-compiler.rkt), inputs are therefore symlinked under a dedicated `<tmp-root>/__bazel_racket_stage__/` collection root registered via a temporary `stage_links.rktd` appended *after* user collection links, with `current-directory` set to `<tmp-root>/__bazel_racket_stage__/` and `current-load-relative-directory` / `current-write-relative-directory` set to the staged package directory (cleaned up via `dynamic-wind`). This causes `define-runtime-path` to emit deterministic `(collects-relative->path '(collects #"__bazel_racket_stage__" ...))` fallbacks with no temporary paths embedded in `.zo` outputs (provided package path segments are valid Racket collection name elements `[a-zA-Z0-9+_%-]+`; otherwise Racket safely falls back to a `bytes->path` literal).
- **Cross-platform worker compatibility:** `build_rules/racket-compiler.rkt` runs on the active exec toolchain (`linux` or `osx`), so it must stick to APIs supported by the oldest active exec Racket version across platforms (for example, `(make-temporary-file ... 'directory)` instead of `make-temporary-directory`, which was added in Racket 8.4).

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
