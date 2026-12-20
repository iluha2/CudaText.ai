#!/usr/bin/env bash
# Build the Debian package for CudaText GTK3.
# The script packages the existing release binary; it does not build it.
# The file selection mirrors ../CudaText/setup/unix_common_deb.sh.
set -euo pipefail

AI_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BASE=$(dirname "$AI_DIR")

CUDA_SRC=${CUDA_SRC:-$BASE/CudaText}
BIN=${BIN:-$AI_DIR/bin/cudatext-gtk3-release}
DIST=${DIST:-$AI_DIR/dist}
OUT_DIR=${OUT_DIR:-$BASE}
CUDA_VER=${CUDA_VER:-$(sed -n 's/^cuda_ver=//p' "$CUDA_SRC/setup/cuda_ver.sh" | head -n 1)}
DEB_NAME=${DEB_NAME:-cudatext_${CUDA_VER}-1_gtk3_amd64}

if [ -z "$CUDA_VER" ]; then
  echo "Could not read cuda_ver from $CUDA_SRC/setup/cuda_ver.sh" >&2
  exit 1
fi
if [ ! -x "$BIN" ]; then
  echo "Built binary not found: $BIN" >&2
  echo "Build CudaText first or set BIN." >&2
  exit 1
fi

STAGE=$DIST/cudatext-deb
SHARE=$STAGE/usr/share/cudatext
PY=$SHARE/py
rm -rf "$STAGE"
install -d \
  "$STAGE/DEBIAN" \
  "$STAGE/usr/bin" \
  "$STAGE/usr/share/applications" \
  "$SHARE" \
  "$PY" \
  "$STAGE/usr/share/doc/cudatext" \
  "$STAGE/usr/share/pixmaps"

install -m 644 "$CUDA_SRC/setup/debfiles/gtk3_amd64/control" "$STAGE/DEBIAN/control"
install -m 755 "$BIN" "$STAGE/usr/bin/cudatext"
install -m 644 "$CUDA_SRC/setup/debfiles/cudatext.desktop" \
  "$STAGE/usr/share/applications/cudatext.desktop"
install -m 644 "$CUDA_SRC/setup/debfiles/cudatext-512.png" \
  "$STAGE/usr/share/pixmaps/cudatext-512.png"

cp -a "$CUDA_SRC/app/data" "$SHARE/data"
cp -a "$CUDA_SRC/app/settings_default" "$SHARE/settings_default"

# Python plugin selection mirrors setup/unix_common_deb.sh.
cp -a "$CUDA_SRC/app/py"/*.py "$PY/"
copy_plugin_files() {
  local plugin=$1
  shift
  local pattern f
  install -d "$PY/$plugin"
  (
    shopt -s nullglob
    cd "$CUDA_SRC/app/py/$plugin"
    for pattern in "$@"; do
      for f in $pattern; do
        cp -a -- "$f" "$PY/$plugin/"
      done
    done
  )
}
copy_plugin_tree() {
  local plugin=$1
  cp -a "$CUDA_SRC/app/py/$plugin" "$PY/$plugin"
}
copy_plugin_files cuda_addonman '*.py' '*.inf'
copy_plugin_files cuda_comments '*.py' '*.inf'
copy_plugin_tree cuda_lexer_detecter
copy_plugin_files cuda_make_plugin '*.py' '*.inf'
copy_plugin_files cuda_multi_installer '*.py' '*.inf'
copy_plugin_files cuda_new_file '*.py' '*.inf'
copy_plugin_files cuda_prefs '*.py' '*.inf'
install -d "$PY/cuda_prefs/icons"
cp -a "$CUDA_SRC/app/py/cuda_prefs/icons/." "$PY/cuda_prefs/icons/"
copy_plugin_tree cuda_palette
copy_plugin_tree cuda_insert_time
copy_plugin_tree cuda_project_man
copy_plugin_tree cuda_snippet_panel
copy_plugin_tree cuda_sort
copy_plugin_tree cuda_tabs_list
copy_plugin_tree sys

find "$PY" -type d -name __pycache__ -prune -exec rm -rf {} +
find "$PY" -type f \( -name '*.pyc' -o -name '*.pyo' \) -delete

install -m 644 "$CUDA_SRC/setup/debfiles/copyright" \
  "$STAGE/usr/share/doc/cudatext/copyright"
gzip --best -n -c "$CUDA_SRC/setup/debfiles/changelog" \
  > "$STAGE/usr/share/doc/cudatext/changelog.Debian.gz"

find "$SHARE" -type d -exec chmod 755 {} +
find "$SHARE" -type f -exec chmod 644 {} +
chmod 644 "$STAGE/usr/share/doc/cudatext/changelog.Debian.gz"
chmod 644 "$STAGE/usr/share/doc/cudatext/copyright"

mkdir -p "$OUT_DIR"
dpkg-deb --root-owner-group --build "$STAGE" "$OUT_DIR/$DEB_NAME.deb" >/dev/null
echo "Created $OUT_DIR/$DEB_NAME.deb"
sha256sum "$OUT_DIR/$DEB_NAME.deb"
