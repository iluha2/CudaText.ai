# CudaText GTK3 — build materials

Working directory for building CudaText (fork) with GTK3.
The sources live in the sibling fork:

- `../CudaText` — CudaText.

## Contents

| File / directory | Purpose |
|---|---|
| `BUILD-INFO.md` | component versions, build commands, local patches, known issues |
| `SESSION-NOTES.md` | detailed build log, verification notes and archive checksums |
| `env.sh` | release build environment: fpcup FPC/Lazarus and workspace Lazarus profile |
| `env-dbg.sh` | debug build environment using `/opt/fpcup/gtk3_trunk-trunk_dbg` |
| `build.sh` | build CudaText GTK3 release/debug from the sibling fork |
| `package-portable.sh` | create the portable directory `dist/cudatext` and write the tar.xz to `OUT_DIR` (default: parent directory) |
| `package-deb.sh` | create the Debian staging root `dist/cudatext-deb` and write the .deb to `OUT_DIR` (default: parent directory) |
| `patches/` | active patches applied to the CudaText fork |
| `bin/` | ready release/debug binaries (not in git) |
| `deps/` | dependency repositories and compiled units (not in git) |
| `pcp_release/`, `pcp_debug/` | workspace Lazarus profiles (not in git) |
| `run-*`, `trace/` | local test directories and GTK trace helper (not in git) |
| `dist/` | staging directories and build logs; final archives are written to the parent directory (only `README.md` is tracked) |

## Quick start

1. Prepare the environment (FPC/Lazarus toolchain, dependency repositories in
   `deps/`, workspace profiles `pcp_release/` and `pcp_debug/`) as described
   in `BUILD-INFO.md`.
2. Build CudaText:

   ```sh
   ./build.sh release
   ./build.sh debug
   ```

   Use `./build.sh all` to build both modes.

3. Build the portable package and the Debian package:

   ```sh
   ./package-portable.sh
   ./package-deb.sh
   ```

The packaging scripts do not build FPC, Lazarus, dependency packages or
CudaText — they only package existing build results. Source and binary paths
can be overridden with the `CUDA_SRC` and `BIN` variables; the output
directory for the archives is set with `OUT_DIR` (default: the parent
directory, `/home/iluha/_work/lazarus/_forks/CudaText/`).

## Ready artifacts (2026-12-20)

Stored in the parent directory `../`:

- `cudatext-linux-gtk3-amd64-1.242.1.5.tar.xz` — portable GTK3 build;
- `cudatext_1.242.1.5-1_gtk3_amd64.deb` — Debian package.

Checksums are in `SESSION-NOTES.md`.
