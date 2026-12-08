# Instructions for Updating Minimal Racket

1. **Add the new `http_file` entry in `MODULE.bazel`**:
   - Racket 9.x `x86_64` minimal installers use:
     - Linux: `https://download.racket-lang.org/releases/<VER>/installers/racket-minimal-<VER>-x86_64-linux-buster-cs.tgz`
     - macOS: `https://download.racket-lang.org/releases/<VER>/installers/racket-minimal-<VER>-x86_64-macosx-cs.tgz`
   - Compute the SRI `integrity` hash directly:
     ```bash
     curl -fsSL <url> | openssl dgst -sha256 -binary | openssl base64 -A
     ```
     and prefix the output with `sha256-` (for example, `integrity = "sha256-..."`). Alternatively, leave `integrity` blank and run `bazel build @<rule_name>//file:file` to get Bazel's expected hash.

2. **Create `<os>/v<VER>/BUILD`** (`linux/v<VER>/BUILD` or `osx/v<VER>/BUILD`):
   - Copy the `BUILD` file from the latest `<os>/v*/` directory and update `srcs` to `["@racket_minimal_x86_64_<VER>_<os>//file"]` (`<os>` is `linux` or `osx`).

3. **Generate `<os>/v<VER>/files.bzl`**:
   ```bash
   ./updating/extract-files.sh /path/to/racket-minimal-<VER>-x86_64-<platform>-cs.tgz > <os>/v<VER>/files.bzl
   ```
   For macOS releases, ensure any `.dylib` entries under `lib/` in the tarball are included in `BINARIES`.

4. **Update toolchains in the root `BUILD` file**:
   - **Linux:** Update `linux_racket_bootstrap_toolchain_impl`, `linux_linux_racket_toolchain_impl`, `osx_linux_racket_toolchain_impl` (`target_*`), and `linux_osx_racket_toolchain_impl` (`exec_*`) to reference `//linux/v<VER>:racket-src-linux` and `//linux/v<VER>:bin/racket`.
   - **macOS:** Update `osx_racket_bootstrap_toolchain_impl`, `osx_osx_racket_toolchain_impl`, `osx_linux_racket_toolchain_impl` (`exec_*`), and `linux_osx_racket_toolchain_impl` (`target_*`) to reference `//osx/v<VER>:racket-src-osx` and `//osx/v<VER>:bin/racket`.

5. **Verify**:
   ```bash
   bazel build //...
   bazel test //...
   ```
   On Linux hosts:
   - Verify the Linux runtime directly with `./bazel-bin/linux/v<VER>/bin/racket --version` (when updating Linux).
   - Verify macOS tarball fetch, SRI hash, and extraction with `bazel build //osx/v<VER>:racket-src-osx` (when updating macOS).

6. **Update downstream consumers (e.g., `yaspl2`)**:
   - Update `archive_override(module_name = "minimal_racket", ...)` (`urls`, `strip_prefix`, and `integrity`) in the downstream `MODULE.bazel`.
   - Before merging into `endobson/minimal-racket`, you can test un-upstreamed changes downstream using `--override_module=minimal_racket=/path/to/minimal-racket` or by placing `<COMMIT_SHA>.tar.gz` in a local directory and passing `--distdir=<dir>`.
