# CudaText GTK3 Wayland: Gtk-CRITICAL warning when hiding the Find bar

* CudaText: 1.242.1.5, `master` `88d80f344`, x86_64 Linux
* FPC: 3.3.1-22821-g51479bbf75 (trunk)
* Lazarus: 5.99 (trunk), GTK3
* GTK: 3.24.52, native Wayland

## Summary

On native Wayland, hiding the embedded Find bar produces a `Gtk-CRITICAL`
warning from `gtk_window_get_window_type`: LCL GTK3 dereferences a nil GTK
window for a parented form.

## Steps to reproduce

1. Start CudaText 1.242.1.5 built with GTK3 on a native Wayland session.
2. Press `Ctrl+F` to show the Find bar.
3. Press `Esc` to hide it.
4. Press `Ctrl+F` again and repeat the show/hide cycle.

## Expected

Find bar shows and hides without GTK warnings.

## Actual

The log receives:

```text
(cudatext:...): Gtk-CRITICAL **: ...: gtk_window_get_window_type: assertion 'GTK_IS_WINDOW (window)' failed
```

## Cause

`TGtk3WSCustomForm.ShowHide` in `lcl/interfaces/gtk3/gtk3wsforms.pp` sets
its local `AWindow` to `nil` when the form widget is not a `GtkWindow`.
A parented form (the Find bar embedded via `Parent := PanelMain`) has such a
widget, but the Wayland hide branch calls `AWindow^.get_window_type` without
checking `AWindow <> nil`.

## Proposed fix

Do not patch LCL under `/opt`; override
`TWinControl.DoSendShowHideToInterface` in `TfmFind` to hide the parented
GTK widget directly when hiding on GTK3 Wayland, preserving menu closing,
capture release and update batching. The show path and non-Wayland paths
remain unchanged.

Patch: `PATCH.diff` in this directory.
