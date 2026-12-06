#!/bin/bash
# One-shot: rebuild lab image with FORCE_LINUX after dropping 0010/0011.
set -euo pipefail

export RADSAT_SRC=/mnt/c/Users/logan/CubeSAT/radsat-linux
export RADSAT_DST="${HOME}/code/radsat-linux"
export RADSAT_BR="${HOME}/code/buildroot-2025.02.14"
export RADSAT_OUT="${HOME}/radsat-output"
export RADSAT_ARTIFACT_DIR=/mnt/c/Users/logan/CubeSAT

export BUILD_FLIGHT_IMAGE=0
export FORCE_LINUX=1
export FORCE_KUBOS=0
export FORCE_UBOOT=0
export FORCE_BUSYBOX=0

PIN=$(grep -E '^BR2_KUBOS_VERSION=' "$RADSAT_SRC/configs/beaglebone-black_defconfig" | cut -d= -f2 | tr -d '"')
for cand in "${HOME}/code/Software-${PIN}" "${HOME}/code/Software" /mnt/c/Users/logan/CubeSAT/Software; do
  [ -d "$cand/kubos" ] || continue
  if [ "$(git -C "$cand" rev-parse HEAD 2>/dev/null)" = "$(git -C "$cand" rev-parse "${PIN}^{commit}" 2>/dev/null)" ]; then
    export KUBOS_OVERRIDE_SRCDIR="$cand"
    break
  fi
done
# Fall back to worktree even if describe differs, as long as kubos/ exists
if [ -z "${KUBOS_OVERRIDE_SRCDIR:-}" ] && [ -d "${HOME}/code/Software-${PIN}/kubos" ]; then
  export KUBOS_OVERRIDE_SRCDIR="${HOME}/code/Software-${PIN}"
fi
if [ -z "${KUBOS_OVERRIDE_SRCDIR:-}" ]; then
  echo "ERROR: need local Software at $PIN" >&2
  exit 1
fi

# Ensure nxtrx present for OVERRIDE builds
if [ ! -f "$KUBOS_OVERRIDE_SRCDIR/kubos/apis/nxtrx4-api/Cargo.toml" ]; then
  rsync -a --exclude .git \
    /mnt/c/Users/logan/CubeSAT/Software/kubos/apis/nxtrx4-api/ \
    "$KUBOS_OVERRIDE_SRCDIR/kubos/apis/nxtrx4-api/"
fi

# Drop removed patches from DST if still present
rm -f "$RADSAT_DST/common/patches/linux/0010-i2c-omap-irq-storm-harden.patch" \
      "$RADSAT_DST/common/patches/linux/0011-serial-8250-omap-irq-recover.patch"

export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
unset CARGO_TARGET_DIR || true

echo "=== LINUX REBUILD $(date -Is) ==="
echo "FORCE_LINUX=1 (drop UART 0011 + I2C 0010)"
echo "KUBOS_OVERRIDE_SRCDIR=$KUBOS_OVERRIDE_SRCDIR"
echo "BUILD_FLIGHT_IMAGE=$BUILD_FLIGHT_IMAGE"

exec bash "$RADSAT_SRC/tools/sync-and-build-image.sh"
