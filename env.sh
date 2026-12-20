#!/usr/bin/env bash
# Release build environment for CudaText GTK3 on the fpcup build.
# Usage: . /path/to/CudaText.ai/env.sh
AI_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)
AI=${AI:-$AI_DIR}
CUDA_SRC=${CUDA_SRC:-$(dirname "$AI_DIR")/CudaText}
DEPS=${DEPS:-$AI/deps}
FPCUP=${FPCUP:-/opt/fpcup/gtk3_trunk-trunk}
PCP=${PCP:-$AI/pcp_release}
LAZBUILD=${LAZBUILD:-$FPCUP/lazarus/lazbuild}

export AI CUDA_SRC DEPS FPCUP PCP LAZBUILD
