#!/usr/bin/env bash
# Debug build environment for CudaText GTK3 on the fpcup debug build.
# Usage: . /path/to/CudaText.ai/env-dbg.sh
# The dependency .lpk copies in deps/ use DebugInfoType=dsDwarf3; the app is
# built with --opt="-gw3" (see BUILD-INFO.md).
AI_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)
AI=${AI:-$AI_DIR}
CUDA_SRC=${CUDA_SRC:-$(dirname "$AI_DIR")/CudaText}
DEPS=${DEPS:-$AI/deps}
FPCUP=${FPCUP:-/opt/fpcup/gtk3_trunk-trunk_dbg}
PCP=${PCP:-$AI/pcp_debug}
LAZBUILD=${LAZBUILD:-$FPCUP/lazarus/lazbuild}

export AI CUDA_SRC DEPS FPCUP PCP LAZBUILD
