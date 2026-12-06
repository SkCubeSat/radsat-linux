#!/bin/bash
# Lab image rebuild: monit RESTARTS fix + no auto can0. Not for commit.
set -euo pipefail

export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin${CARGO_HOME:+:$CARGO_HOME/bin}${HOME:+:$HOME/.cargo/bin}"

export RADSAT_SRC=/mnt/c/Users/logan/CubeSAT/radsat-linux
export RADSAT_DST=$HOME/code/radsat-linux
export RADSAT_BR=$HOME/code/buildroot-2025.02.14
export RADSAT_OUT=$HOME/radsat-output
export RADSAT_ARTIFACT_DIR=/mnt/c/Users/logan/CubeSAT
export RADSAT_LOG=$RADSAT_OUT/build-image.log
export KUBOS_OVERRIDE_SRCDIR=$HOME/code/Software-v0.1.1-rc.7

export BUILD_FLIGHT_IMAGE=0
export FORCE_KUBOS=1
export FORCE_UBOOT=0
export FORCE_LINUX=0

# Drop stale helpers that may still be running
for pat in 'sync-and-build-image' 'make O=/home/logan/radsat-output'; do
  pgrep -f "$pat" >/dev/null 2>&1 || continue
  pkill -KILL -f "$pat" 2>/dev/null || true
done
sleep 1

mkdir -p "$RADSAT_DST/tools"
tr -d '\r' < "$RADSAT_SRC/tools/sync-and-build-image.sh" \
  > "$RADSAT_DST/tools/sync-and-build-image.sh"
chmod +x "$RADSAT_DST/tools/sync-and-build-image.sh"

echo "=== LAB IMAGE REBUILD $(date -Is) ==="
echo "BUILD_FLIGHT_IMAGE=$BUILD_FLIGHT_IMAGE FORCE_KUBOS=$FORCE_KUBOS FORCE_UBOOT=$FORCE_UBOOT FORCE_LINUX=$FORCE_LINUX"
echo "KUBOS_OVERRIDE_SRCDIR=$KUBOS_OVERRIDE_SRCDIR"
exec bash "$RADSAT_DST/tools/sync-and-build-image.sh"
