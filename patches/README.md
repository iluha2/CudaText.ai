# CudaText patches

One directory per patch. Each directory contains `PATCH.diff` (standard
`git diff -U3`, applied with `git apply -p1`), `README.md` with the
description, fix and verification, and issue drafts `ISSUE.md` (English)
and `ISSUE.ru.md` (Russian).

Active patches:

- [`cudatext_find_wayland_gtk3`](cudatext_find_wayland_gtk3/) — CudaText:
  avoid `Gtk-CRITICAL` `gtk_window_get_window_type` warning when hiding the
  embedded Find bar on GTK3 Wayland.

FPC, Lazarus and LCL are not patched: all fixes are made in the CudaText
fork. `build.sh` applies these patches before building.
