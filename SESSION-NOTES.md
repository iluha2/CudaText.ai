# Session log: CudaText GTK3 build and Wayland Find fix

A record of what was done on 2026-12-20, which decisions were made, and
which problems were encountered.

## Environment

- ALT Workstation K 11.5 (x86_64), GTK 3.24.52, native Wayland session
  (`WAYLAND_DISPLAY=wayland-0`, `XDG_SESSION_TYPE=wayland`).
- Sources: `../CudaText`, `master` `88d80f344` (`up lex-detecter`).
- Toolchain:
  - `/opt/fpcup/gtk3_trunk-trunk` — FPC `3.3.1-22821-g51479bbf75`,
    Lazarus `5.99` (`main_5_99-735-g3a01996241`);
  - `/opt/fpcup/gtk3_trunk-trunk_dbg` — debug variant.
- Dependencies cloned under `deps/`: `bgrabitmap`, `EncConv`,
  `ATBinHex-Lazarus`, `ATFlatControls`, `ATSynEdit`, `ATSynEdit_Cmp`,
  `EControl`, `ATSynEdit_Ex`, `Python-for-Lazarus`, `Emmet-Pascal`.

## Problem

On GTK3 Wayland, hiding the embedded Find bar (for example `Ctrl+F`, then
`Esc`, repeated) emitted:

```text
(cudatext:...): Gtk-CRITICAL **: ...: gtk_window_get_window_type: assertion 'GTK_IS_WINDOW (window)' failed
```

Root cause found in the LCL GTK3 backend:
`TGtk3WSCustomForm.ShowHide` in
`lcl/interfaces/gtk3/gtk3wsforms.pp` derives `AWindow` from the GTK widget
and sets it to `nil` when the widget is not a `GtkWindow`. A parented form
such as `TfmFind` (`Parent := PanelMain`) has such a widget. On Wayland the
hide branch calls `AWindow^.get_window_type` without checking for `nil`,
which triggers the assertion. The LCL toolchain sources under `/opt` must
not be modified, so the fix is implemented in the CudaText fork.

### Workaround iterations

1. First version overrode `TfmFind.Hide` to detach and restore `Parent` on
   GTK3 Wayland around `inherited Hide`. It removed the warning, but changed
   parenting / control ordering and caused extra widget work on every hide.
2. Final version overrides the virtual protected
   `TWinControl.DoSendShowHideToInterface` in `TfmFind`. On GTK3 Wayland,
   only when hiding an allocated parented form handle, it clears
   `wcfHandleVisible` and calls helpers in `fix_focus_window.pas` to hide
   the GTK widget directly (`Gtk3CloseMenusForForm`, capture release for
   `BorderStyle <> bsNone`, `BeginUpdate`/`EndUpdate` around
   `Visible := false`). The show path and X11/non-GTK3 paths use the
   inherited LCL implementation unchanged.

## Build

Workspace Lazarus profiles `pcp_release/` and `pcp_debug/` are copies of the
toolchain profiles with links to the dependency packages in `deps/`. The
toolchains under `/opt` were not modified.

- Release: all 10 dependency packages built with `--pcp=pcp_release`, then
  CudaText built in mode `linux x64 gtk3`. Binary and `.dbg` copied to
  `bin/cudatext-gtk3-release` and `bin/cudatext-gtk3-release.dbg`.
- Debug: dependency `.lpk` copies in `deps/` were changed from
  `DebugInfoType=dsDwarf2Set` to `dsDwarf3`; packages were rebuilt with
  `--pcp=pcp_debug` using the `_dbg` toolchain, then the app was built with
  `--opt="-gw3"` to avoid the link error
  `undefined reference to 'DBG2_$SYSTEM_$$_IUNKNOWN'`. Binary and `.dbg`
  copied to `bin/cudatext-gtk3-debug` and `bin/cudatext-gtk3-debug.dbg`.
- Build logs are stored in `dist/build-pkg-release.log`,
  `dist/build-pkg-debug.log`, `dist/build-app-release.log`,
  `dist/build-app-debug.log`.
- `../CudaText/app/bin`, `../CudaText/app/lib` and temporary test plugin
  files in `../CudaText/app/py` were removed so the source fork contains
  only the two intended modified files:
  `app/fix_focus_window.pas`, `app/form_find.pas`.

## Verification

Portable test directories (`run-*`) used copied binaries, symlinked `data`
and `settings_default`, and `settings/user.json` with
`"pylib__linux": "/usr/lib64/libpython3.12.so.1.0"`.

1. Native Wayland, embedded Find bar: plugin repeatedly issuing
   `ed.cmd(2584)` (show Find) and `ed.cmd(2586)` (hide Find), release and
   debug binaries, with `LD_PRELOAD=trace/libtracegtk.so` (intercepts
   `gtk_window_get_window_type` and logs nil calls). Result: no
   `Gtk-CRITICAL`, no `TRACE: invalid gtk_window_get_window_type((nil))`,
   and every cycle logged `state_findbar 'show'`, focus on `edFind`,
   `state_findbar 'hide'`.
2. Native Wayland, separate Find form (`"find_separate_form": true`):
   repeated show/hide was clean.
3. X11 backend: `GDK_BACKEND=x11 ./cudatext -n -nsl -nss`; window found via
   `wmctrl`, focused with `xdotool windowactivate`, then 3 cycles of
   `xdotool key --clearmodifiers ctrl+f` / `Escape`. Result: empty
   `run.log` (no `Gtk-CRITICAL`), and `test.log` contained 3 complete
   `show` → `focus` → `hide` state sequences.
4. Debug binary symbols checked with GDB: `TfmFind.DoSendShowHideToInterface`
   is present in `form_find.pas`, helpers are present in
   `fix_focus_window.pas`.

Note: `GDK_BACKEND=x11` runs the GTK3 application with the X11 backend
through XWayland inside the Wayland session, not in a separately logged-in
X11 desktop session. It does exercise the `Gtk3WidgetSet.IsWayland = false`
LCL path where the bug does not occur.

## Packaging and layout

On 2026-12-20 the release binary was packaged into the portable tar.xz and
the Debian package; the final archives were moved to the parent directory
`../` according to the workspace layout:

```text
17cc7336a6190360dbea84763296053d0e7844de41a3746128994628d3a44000  cudatext-linux-gtk3-amd64-1.242.1.5.tar.xz
e9540b7c6e4eaee2b6e35518ca37304695b78ffe109863b76b34b0aef7e1c067  cudatext_1.242.1.5-1_gtk3_amd64.deb
```

`SHA256SUMS` in the parent directory contains the same checksums.
Binary SHA-256:

```text
c0f418e7af868ea5bcbed18cf3ee40549de9e96809e98098df8d613274e31485  bin/cudatext-gtk3-release
fcff2f08b3221dec965fd74ae10fb80afa31b5a4ae3cbc017049dce95aba38b7  bin/cudatext-gtk3-debug
```

Build scripts for reproducing the build and packaging were added to
`CudaText.ai` following the conventions used in the sibling
`DoubleCmd/doublecmd.ai` directory: `env.sh`, `env-dbg.sh`, `build.sh`,
`package-portable.sh`, `package-deb.sh`, `patches/`,
`dist/README.md`, and `.gitignore` excluding binaries and local build/test
outputs.

## Follow-up (2026-12-27)

PR #6778 (`fd1fd3d5f`) was closed; the GTK3 Wayland warning will be fixed
on the Lazarus/LCL side. The temporary CudaText workaround was reverted in
`../CudaText` (`master`) by commit `2c4a138d3`, so the fork again matches
upstream `88d80f344`. The local patch directory was removed and `patches/`
currently contains no active patches.

The binaries in `bin/` and the archives in `../` were built on 2026-12-20
with the temporary workaround and were not rebuilt after the revert.

## Next steps

1. Keep FPC/Lazarus/LCL under `/opt` unmodified unless a local test patch
   is explicitly requested; keep fixes in the appropriate upstream repo.
2. Once the Lazarus/LCL fix is available in the toolchain, rebuild
   release/debug binaries and regenerate the portable and Debian packages.
3. If a strict full X11 desktop session check is required, log into X11 and
   repeat `Ctrl+F` / `Esc` cycles there; the existing X11-backend test
   already verifies the non-Wayland LCL code path.
