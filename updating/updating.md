# Instructions for Updating Minimal Racket

1. **Add the new `http_file` entry in `MODULE.bazel`**:
   - Racket 9.x Linux `x86_64` minimal installers use:
     `https://download.racket-lang.org/releases/<VER>/installers/racket-minimal-<VER>-x86_64-linux-buster-cs.tgz`
   - Compute the SRI `integrity` hash directly:
     ```bash
     curl -fsSL <url> | openssl dgst -sha256 -binary | openssl base64 -A
     ```
     and prefix the output with `sha256-` (for example, `integrity = "sha256-..."`). Alternatively, leave `integrity` blank and run `bazel build @<rule_name>//file:file` to get Bazel's expected hash.

2. **Create `linux/v<VER>/BUILD`**:
   - Copy the `BUILD` file from the latest `linux/v*/` directory and update `srcs` to `["@racket_minimal_x86_64_<VER>_linux//file"]`.
   - macOS (`osx/v8.0`) is updated separately.

3. **Generate `linux/v<VER>/files.bzl`**:
   ```bash
   ./updating/extract-files.sh /path/to/racket-minimal-<VER>-x86_64-linux-buster-cs.tgz > linux/v<VER>/files.bzl
   ```
   (macOS releases may also require adding `.dylib` entries to `BINARIES`.)

4. **Update toolchains in the root `BUILD` file**:
   - Update all four Linux toolchain targets (`linux_racket_bootstrap_toolchain_impl`, `linux_linux_racket_toolchain_impl`, `osx_linux_racket_toolchain_impl`, `linux_osx_racket_toolchain_impl`) to reference `//linux/v<VER>:racket-src-linux` and `//linux/v<VER>:bin/racket`.

5. **Verify**:
   ```bash
   bazel build //...
   bazel test //...
   ./bazel-bin/linux/v<VER>/bin/racket --version
   ```

6. **Update downstream consumers (e.g., `yaspl2`)**:
   - Update `archive_override(module_name = "minimal_racket", ...)` (`urls`, `strip_prefix`, and `integrity`) in the downstream `MODULE.bazel`.
   - Before merging into `endobson/minimal-racket`, you can test un-upstreamed changes downstream using `--override_module=minimal_racket=/path/to/minimal-racket` or by placing `<COMMIT_SHA>.tar.gz` in a local directory and passing `--distdir=<dir>`.
