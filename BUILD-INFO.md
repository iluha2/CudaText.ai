# CudaText 1.242.1.5 — GTK3 build

Build materials for CudaText with GTK3 (release and debug).

- Built on 2026-12-20 on ALT Workstation K 11.5 (x86_64).
- Source fork: `../CudaText`, `master` `fd1fd3d5f` (`88d80f344` plus the
  active patch in `patches/cudatext_find_wayland_gtk3/`, committed and
  pushed).
- Toolchain: fpcup builds
  `/opt/fpcup/gtk3_trunk-trunk` (release) and
  `/opt/fpcup/gtk3_trunk-trunk_dbg` (debug).

## Components

| Component | Version / revision | Directory |
|---|---|---|
| CudaText | 1.242.1.5, `master` `88d80f344` + GTK3 Wayland Find patch | `../CudaText` |
| Lazarus | 5.99 (trunk, fpcup `main_5_99-735-g3a01996241`) | `/opt/fpcup/gtk3_trunk-trunk/lazarus` |
| Free Pascal | 3.3.1-22821-g51479bbf75 (trunk, fpcup) | `/opt/fpcup/gtk3_trunk-trunk/fpc` |
| GTK | 3.24.52 (GTK3 widgetset) | system |
| bgrabitmap | `9fcf69f` | `deps/bgrabitmap` |
| EncConv | `2c91927` | `deps/EncConv` |
| ATBinHex-Lazarus | `ac03d54` | `deps/ATBinHex-Lazarus` |
| ATFlatControls | `fa2e422` | `deps/ATFlatControls` |
| ATSynEdit | `9fb6ba3` | `deps/ATSynEdit` |
| ATSynEdit_Cmp | `558225a` | `deps/ATSynEdit_Cmp` |
| EControl | `1067a15` | `deps/EControl` |
| ATSynEdit_Ex | `7d2290c` | `deps/ATSynEdit_Ex` |
| Python-for-Lazarus | `49eff18` | `deps/Python-for-Lazarus` |
| Emmet-Pascal | `e737dea` | `deps/Emmet-Pascal` |

The archives are produced by `package-portable.sh` and `package-deb.sh`;
by default they are written to the parent directory `../` (override with
`OUT_DIR`).

## How it was built

The build environment is `env.sh` for release and `env-dbg.sh` for debug.
`build.sh` applies the patches from `patches/` (skipping already applied
ones), rebuilds the dependency packages and CudaText, copies the binaries
to `bin/`, and removes `app/bin` and `app/lib` from the source fork.

```sh
./build.sh release
./build.sh debug
```

The build uses workspace Lazarus profiles `pcp_release/` and `pcp_debug/`
(copies of the toolchain profiles with links to the dependency packages in
`deps/`). The fpcup toolchains under `/opt` are not modified.

Release dependency build command pattern (used by `build.sh`):

```sh
/opt/fpcup/gtk3_trunk-trunk/lazarus/lazbuild \
  --pcp=<ai>/pcp_release \
  --lazarusdir=/opt/fpcup/gtk3_trunk-trunk/lazarus \
  --ws=gtk3 --cpu=x86_64 --os=linux --bm="Release" \
  --no-write-project -B -q <package.lpk>
```

Release application build command:

```sh
cd ../CudaText/app
/opt/fpcup/gtk3_trunk-trunk/lazarus/lazbuild \
  --pcp=<ai>/pcp_release \
  --lazarusdir=/opt/fpcup/gtk3_trunk-trunk/lazarus \
  --ws=gtk3 --cpu=x86_64 --os=linux --bm="linux x64 gtk3" \
  --no-write-project -B -q cudatext.lpi
```

Logs are written to `dist/build-pkg-*.log` and `dist/build-app-*.log`.
Before a clean build `deps/*/lib` is removed: stale `.ppu`/`.o` files from
the other toolchain must not be reused.

### Debug build

The debug build uses `/opt/fpcup/gtk3_trunk-trunk_dbg` and the workspace
profile `pcp_debug/`. The `_dbg` toolchain's `fpc.cfg` enables `-g -gl` by
default; with `DebugInfoType=dsDwarf2Set` this fails at link time with:

```text
undefined reference to 'DBG2_$SYSTEM_$$_IUNKNOWN'
```

The local dependency `.lpk` copies in `deps/` therefore use
`DebugInfoType=dsDwarf3`, and the application is built with
`--opt="-gw3"` (see `env-dbg.sh` and `build.sh`). Debug binaries are copied
to `bin/cudatext-gtk3-debug` and `bin/cudatext-gtk3-debug.dbg`.

## Local patches

FPC, Lazarus and LCL are used without local patches: fixes are made in the
CudaText fork. The active patch lives in
`patches/cudatext_find_wayland_gtk3/` (`PATCH.diff`, `README.md`,
`ISSUE.md`, `ISSUE.ru.md`).

### CudaText: GTK3 Wayland Find bar warning

The LCL GTK3 implementation of `TGtk3WSCustomForm.ShowHide` sets its local
`AWindow` to `nil` when the form widget is not a `GtkWindow` (for example,
the Find bar embedded into the bottom panel via `Parent := PanelMain`). On
native Wayland the hide branch then evaluates
`AWindow^.get_window_type = GTK_WINDOW_POPUP` without checking for `nil`,
producing on every hide/show cycle:

```text
(cudatext:...): Gtk-CRITICAL **: ...: gtk_window_get_window_type: assertion 'GTK_IS_WINDOW (window)' failed
```

The patch does not modify `/opt` LCL sources. In `TfmFind` it overrides the
virtual `DoSendShowHideToInterface`: on GTK3 Wayland, when hiding an
allocated parented form handle, it clears `wcfHandleVisible` and hides the
GTK widget directly through helpers in `fix_focus_window.pas`
(`Gtk3CloseMenusForForm`, capture release for non-`bsNone`, and
`BeginUpdate`/`EndUpdate` around `Visible := false`). The show path and all
non-Wayland / non-GTK3 paths still use the inherited LCL implementation.
The patch changes two files: `app/fix_focus_window.pas` and
`app/form_find.pas`.

Status: applied, committed and pushed to `../CudaText` (`master`) as
`fd1fd3d5f` on top of `88d80f344`.

## Packaging

The packaging scripts use the existing release binary from
`bin/cudatext-gtk3-release` and the version from
`../CudaText/setup/cuda_ver.sh`:

```sh
./package-portable.sh
./package-deb.sh
```

- `package-portable.sh` creates the staging directory `dist/cudatext`
  (`cudatext` binary, `cudatext-512.png`, `data/`, `py/`, `readme/`,
  `settings_default/`, excluding `__pycache__`, `*.pyc` and the
  `cuda_testing_*` plugins) and writes
  `cudatext-linux-gtk3-amd64-<version>.tar.xz` to `OUT_DIR` (default `../`).
  The selected Python plugins mirror `../CudaText/setup/unix_common.sh`.
- `package-deb.sh` creates `dist/cudatext-deb` with `/usr/bin/cudatext`,
  `/usr/share/cudatext/{data,py,settings_default}`,
  `/usr/share/applications/cudatext.desktop`,
  `/usr/share/pixmaps/cudatext-512.png`, and Debian docs from
  `../CudaText/setup/debfiles/gtk3_amd64/control` (built without root using
  `dpkg-deb --root-owner-group`), then writes
  `cudatext_<version>-1_gtk3_amd64.deb` to `OUT_DIR`. The Python plugin file
  selection mirrors `../CudaText/setup/unix_common_deb.sh`.

Both packaging scripts were checked against the ready archives stored in
`../`: the resulting file lists are identical, and the packaged binaries
have the release SHA-256.

## Verification and artifacts

The exact warning path was verified on native Wayland with repeated
Find show/hide commands (release and debug binaries, including an
`LD_PRELOAD` trace that detects calls to `gtk_window_get_window_type(nil)`),
and with the separate Find form (`find_separate_form`). On the X11 backend
(`GDK_BACKEND=x11`) actual `Ctrl+F` / `Esc` key cycles were injected with
`xdotool` and logged through `on_state_findbar`: the log was clean and every
cycle reported `show` → `focus` → `hide`. `GDK_BACKEND=x11` forces the GDK
X11 backend (`Gtk3WidgetSet.IsWayland = false`); it was not a separate X11
desktop login session.

Checksums of the ready archives are recorded in `SESSION-NOTES.md` so that
`BUILD-INFO.md`, which is included in the build materials, does not need to
be changed after packaging.
