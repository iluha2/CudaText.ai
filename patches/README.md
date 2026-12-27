# CudaText patches

One directory per patch. Each directory contains `PATCH.diff` (standard
`git diff -U3`, applied with `git apply -p1`), `README.md` with the
description, fix and verification, and issue drafts `ISSUE.md` (English)
and `ISSUE.ru.md` (Russian).

Active patches: none.

The temporary GTK3 Wayland Find bar workaround was removed and reverted
from the CudaText fork after PR #6778 was closed; the issue will be fixed
on the Lazarus/LCL side.

FPC, Lazarus and LCL under `/opt` are not patched locally. `build.sh`
applies any patches in this directory before building.
