#!/usr/bin/env bash
# Build CudaText GTK3 from the sibling fork.
# Requires the prepared workspace in deps/ and pcp_release/ or pcp_debug/
# (see BUILD-INFO.md). This script does not build FPC/Lazarus and does not package.
set -euo pipefail

AI_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
MODE=${1:-release}

case "$MODE" in
  release|debug)
    ;;
  all)
    "$AI_DIR/build.sh" release
    "$AI_DIR/build.sh" debug
    exit 0
    ;;
  *)
    echo "Usage: $0 [release|debug|all]" >&2
    exit 2
    ;;
esac

if [ "$MODE" = debug ]; then
  . "$AI_DIR/env-dbg.sh"
  APP_OPT=(--opt="-gw3")
  APP_LOG="$AI_DIR/dist/build-app-debug.log"
else
  . "$AI_DIR/env.sh"
  APP_OPT=()
  APP_LOG="$AI_DIR/dist/build-app-release.log"
fi

DIST=${DIST:-$AI_DIR/dist}
BIN_DIR=${BIN_DIR:-$AI_DIR/bin}
mkdir -p "$DIST" "$BIN_DIR"

if [ ! -d "$PCP" ]; then
  echo "Lazarus profile not found: $PCP" >&2
  echo "Prepare pcp_$MODE as described in BUILD-INFO.md." >&2
  exit 1
fi

PACKAGES=(
  bgrabitmap/bgrabitmap/bgrabitmappack.lpk
  EncConv/encconv/encconv_package.lpk
  ATBinHex-Lazarus/atbinhex/atbinhex_package.lpk
  ATFlatControls/atflatcontrols/atflatcontrols_package.lpk
  ATSynEdit/atsynedit/atsynedit_package.lpk
  ATSynEdit_Cmp/atsynedit_cmp/atsynedit_cmp_package.lpk
  EControl/econtrol/econtrol_package.lpk
  ATSynEdit_Ex/atsynedit_ex/atsynedit_ex_package.lpk
  Python-for-Lazarus/python4lazarus/python4lazarus_package.lpk
  Emmet-Pascal/emmet/emmet_package.lpk
)

apply_patch() {
  local patch=$1
  if git -C "$CUDA_SRC" apply --check "$patch" >/dev/null 2>&1; then
    git -C "$CUDA_SRC" apply "$patch"
    echo "Applied patch $(basename "$(dirname "$patch")")"
  else
    echo "Patch $(basename "$(dirname "$patch")") is already applied or does not apply — skipping"
  fi
}

for patch in "$AI_DIR"/patches/*/PATCH.diff; do
  [ -f "$patch" ] || continue
  apply_patch "$patch"
done

echo "=== CudaText dependencies: $MODE ==="
# Stale .ppu/.o files from another toolchain must not be reused.
find "$DEPS" -type d -name lib -prune -exec rm -rf {} +

PKG_LOG="$DIST/build-pkg-$MODE.log"
: > "$PKG_LOG"
for pkg in "${PACKAGES[@]}"; do
  if [ ! -f "$DEPS/$pkg" ]; then
    echo "Package not found: $DEPS/$pkg" >&2
    exit 1
  fi
  echo "=== $pkg" >> "$PKG_LOG"
  if ! "$LAZBUILD" --pcp="$PCP" --lazarusdir="$FPCUP/lazarus" \
      --ws=gtk3 --cpu=x86_64 --os=linux --bm="Release" \
      --no-write-project -B -q "$DEPS/$pkg" >> "$PKG_LOG" 2>&1; then
    tail -n 120 "$PKG_LOG" >&2
    exit 1
  fi
done

echo "=== CudaText: $MODE ==="
cd "$CUDA_SRC/app"
rm -rf bin lib
if ! "$LAZBUILD" --pcp="$PCP" --lazarusdir="$FPCUP/lazarus" \
    --ws=gtk3 --cpu=x86_64 --os=linux --bm="linux x64 gtk3" \
    --no-write-project "${APP_OPT[@]}" -B -q cudatext.lpi \
    > "$APP_LOG" 2>&1; then
  tail -n 150 "$APP_LOG" >&2
  exit 1
fi

BUILT_BIN="$CUDA_SRC/app/bin/linux-amd64-gtk3/cudatext"
if [ ! -x "$BUILT_BIN" ]; then
  echo "Build output not found: $BUILT_BIN" >&2
  exit 1
fi
install -m 755 "$BUILT_BIN" "$BIN_DIR/cudatext-gtk3-$MODE"
if [ -f "$BUILT_BIN.dbg" ]; then
  install -m 755 "$BUILT_BIN.dbg" "$BIN_DIR/cudatext-gtk3-$MODE.dbg"
fi

# Keep the source fork clean: build outputs live in CudaText.ai/bin.
rm -rf "$CUDA_SRC/app/bin" "$CUDA_SRC/app/lib"

echo "Done: $BIN_DIR/cudatext-gtk3-$MODE"
ls -lh "$BIN_DIR/cudatext-gtk3-$MODE" "$BIN_DIR/cudatext-gtk3-$MODE.dbg" 2>/dev/null || true
