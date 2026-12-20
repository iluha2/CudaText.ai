#!/usr/bin/env bash
# Build the portable CudaText GTK3 directory and tar.xz archive.
# The script packages the existing release binary; it does not build it.
# The file selection mirrors ../CudaText/setup/unix_common.sh.
set -euo pipefail

AI_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BASE=$(dirname "$AI_DIR")

CUDA_SRC=${CUDA_SRC:-$BASE/CudaText}
BIN=${BIN:-$AI_DIR/bin/cudatext-gtk3-release}
DIST=${DIST:-$AI_DIR/dist}
OUT_DIR=${OUT_DIR:-$BASE}
CUDA_VER=${CUDA_VER:-$(sed -n 's/^cuda_ver=//p' "$CUDA_SRC/setup/cuda_ver.sh" | head -n 1)}
PKG_NAME=${PKG_NAME:-cudatext-linux-gtk3-amd64-$CUDA_VER}

if [ -z "$CUDA_VER" ]; then
  echo "Could not read cuda_ver from $CUDA_SRC/setup/cuda_ver.sh" >&2
  exit 1
fi
if [ ! -x "$BIN" ]; then
  echo "Built binary not found: $BIN" >&2
  echo "Build CudaText first or set BIN." >&2
  exit 1
fi

STAGE=$DIST/cudatext
rm -rf "$STAGE"
mkdir -p "$STAGE/py"

cp -a "$CUDA_SRC/app/readme" "$STAGE/readme"
cp -a "$CUDA_SRC/app/data" "$STAGE/data"
cp -a "$CUDA_SRC/app/settings_default" "$STAGE/settings_default"

# Plugin selection matches setup/unix_common.sh; testing plugins are not shipped.
cp -a "$CUDA_SRC/app/py"/*.py "$STAGE/py/"
for plugin in \
  cuda_addonman cuda_project_man cuda_tabs_list cuda_make_plugin \
  cuda_insert_time sys cuda_comments cuda_new_file cuda_palette \
  cuda_prefs cuda_multi_installer cuda_sort cuda_snippet_panel \
  cuda_lexer_detecter
do
  cp -a "$CUDA_SRC/app/py/$plugin" "$STAGE/py/"
done
find "$STAGE/py" -type d -name __pycache__ -prune -exec rm -rf {} +
find "$STAGE" -type f \( -name '*.pyc' -o -name '*.pyo' \) -delete

install -m 644 "$CUDA_SRC/setup/debfiles/cudatext-512.png" "$STAGE/cudatext-512.png"
install -m 755 "$BIN" "$STAGE/cudatext"

mkdir -p "$OUT_DIR"
tar -cJf "$OUT_DIR/$PKG_NAME.tar.xz" -C "$DIST" cudatext
echo "Created $OUT_DIR/$PKG_NAME.tar.xz"
sha256sum "$OUT_DIR/$PKG_NAME.tar.xz"
