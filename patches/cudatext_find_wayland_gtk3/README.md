# cudatext_find_wayland_gtk3 — avoid GTK3 Wayland warning when hiding Find

Target: CudaText (`../CudaText`). Base: `master` `88d80f344`.

## Problem

In the LCL GTK3 backend, `TGtk3WSCustomForm.ShowHide` obtains the GTK
window pointer from the form widget and sets it to `nil` when the widget is
not a `GtkWindow`. A parented form such as the embedded Find bar
(`TfmFind`, `Parent := PanelMain`, `BorderStyle := bsNone`) has a non-window
widget. On native Wayland the hide branch evaluates:

```pascal
if Gtk3WidgetSet.IsWayland and not ShouldBeVisible and
   (AWindow^.get_window_type = GTK_WINDOW_POPUP) and
   Gtk3IsGdkWindow(AWindow^.window) then
```

without checking `AWindow <> nil`, so hiding the Find bar (for example
`Ctrl+F` then `Esc`, repeated) emits:

```text
(cudatext:...): Gtk-CRITICAL **: ...: gtk_window_get_window_type: assertion 'GTK_IS_WINDOW (window)' failed
```

The LCL sources under `/opt` must not be patched, so the fix is made in the
CudaText fork.

## Fix

- `app/form_find.pas`: `TfmFind` overrides the virtual protected
  `DoSendShowHideToInterface`. On GTK3 Wayland, when all of the following
  hold — `HandleAllocated`, `wcfHandleVisible in FWinControlFlags`,
  `not HandleObjectShouldBeVisible`, and the handle widget is not a GTK
  window — it excludes `wcfHandleVisible` and hides the widget through
  `HideGtk3ParentedFormHandle` instead of calling the buggy LCL
  `ShowHide` hide branch. The show path and non-Wayland paths still call
  `inherited DoSendShowHideToInterface`.
- `app/fix_focus_window.pas`: adds GTK3-only helpers `IsGtk3Wayland`,
  `IsGtk3ParentedFormHandle`, and `HideGtk3ParentedFormHandle` (guarded by
  `LCLGtk3`; stubs on other widgetsets). The hide helper preserves the
  parented-form part of the LCL hide behavior: `Gtk3CloseMenusForForm`,
  `Gtk3WidgetSet.SetCapture(0)` when `BorderStyle <> bsNone`, and
  `BeginUpdate`/`EndUpdate` around `Widget.Visible := false`.
- The patch changes two files: `app/fix_focus_window.pas` and
  `app/form_find.pas`.

Status: applied, committed and pushed to `../CudaText` (`master`) as
`fd1fd3d5f` on top of `88d80f344`.

## Applying and testing

Apply in the `../CudaText` directory:

```sh
cd ../CudaText
git apply --check ../CudaText.ai/patches/cudatext_find_wayland_gtk3/PATCH.diff
git apply ../CudaText.ai/patches/cudatext_find_wayland_gtk3/PATCH.diff
```

Rebuild release/debug GTK3 binaries with `./build.sh release` /
`./build.sh debug` from `CudaText.ai`.

Verified on 2026-12-20:

- Native Wayland: repeated show/hide of embedded Find bar with release and
  debug binaries produced no `Gtk-CRITICAL` and no invalid
  `gtk_window_get_window_type(nil)` call; state transitions remained
  `show` → `focus` → `hide`.
- Native Wayland with `find_separate_form`: clean.
- X11 backend (`GDK_BACKEND=x11`): 3 real `Ctrl+F` / `Esc` cycles via
  `xdotool` produced a clean log and 3 complete `show` → `focus` → `hide`
  state sequences.
