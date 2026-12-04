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
   - If `racket` is already available, run `updating/extract-files.rkt <tarball>` and append the `BINARIES` section (`["bin/racket", "bin/raco"]`).
   - Otherwise, generate `linux/v<VER>/files.bzl` without an existing Racket installation:
     ```bash
     {
       echo 'ZOS = ['
       tar tzf /path/to/racket-minimal-<VER>-x86_64-linux-buster-cs.tgz | grep '\.zo$' | sed 's|^racket/||; s|.*|"&",|'
       echo ']'
       echo ''
       echo 'BINARIES = ['
       echo '"bin/racket",'
       echo '"bin/raco",'
       echo ']'
     } > linux/v<VER>/files.bzl
     ```

4. **Update toolchains in the root `BUILD` file**:
   - Update all four Linux toolchain targets (`linux_racket_bootstrap_toolchain_impl`, `linux_linux_racket_toolchain_impl`, `osx_linux_racket_toolchain_impl`, `linux_osx_racket_toolchain_impl`) to reference `//linux/v<VER>:racket-src-linux` and `//linux/v<VER>:bin/racket`.

5. **Verify**:
   ```bash
   bazel build //linux/v<VER>:all //build_rules:all //examples/...
   bazel test --build_tests_only //...
   ./bazel-bin/linux/v<VER>/bin/racket --version
   ```
   - Note: `MODULE.bazel.lock` uses Bazel 9's lockfile version 26; pass `--lockfile_mode=off` when running with Bazel 8.
   - Avoid unfiltered `bazel build //...` or `bazel test //...` (without `--build_tests_only`), as legacy version directories (`//linux/v8.0`, `//osx/v8.0`) fail to fetch upstream due to 404s on `download.racket-lang.org`.

6. **Update downstream consumers (e.g., `yaspl2`)**:
   - Update both `http_archive(name = "minimal_racket", ...)` (commit SHA, `strip_prefix`, `integrity`) and the matching `http_file(name = "racket_minimal_x86_64_<VER>_linux", ...)` in the downstream `MODULE.bazel`.
   - Before merging into `endobson/minimal-racket`, you can verify downstream builds against an un-upstreamed commit by placing `<COMMIT_SHA>.tar.gz` in a local directory and passing `--distdir=<dir>` to Bazel.
