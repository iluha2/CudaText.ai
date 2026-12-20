# Ready artifacts

`package-portable.sh` and `package-deb.sh` place packaging staging results
here:

- `cudatext/` — portable CudaText directory;
- `cudatext-deb/` — Debian package staging root.

Archives `*.tar.xz` and `*.deb` are written to `OUT_DIR` (default: the
parent directory `../`). Build logs are also stored here. The contents of
this directory are not meant to be committed.
