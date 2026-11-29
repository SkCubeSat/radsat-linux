#!/bin/bash
set -euo pipefail
export PATH=/home/USER/.cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export KUBOS_OVERRIDE_SRCDIR=/mnt/c/Users/USER/CubeSAT/Software
OUT=/home/USER/radsat-output
BR=/home/USER/code/buildroot-2025.02.14
DST=/home/USER/code/radsat-linux
FRAG="$OUT/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos"
LOG="$OUT/config_rebuild.log"

# Sync critical mk/config from Windows tree into WSL build tree
rsync -a --exclude '.git' --exclude '*.o' \
  /mnt/c/Users/USER/CubeSAT/radsat-linux/package/kubos/ \
  "$DST/package/kubos/"
rsync -a /mnt/c/Users/USER/CubeSAT/radsat-linux/board/kubos/ \
  "$DST/board/kubos/"
# strip CRLF from synced fragments-related files
find "$DST/package/kubos" -name '*.mk' -print0 | xargs -0 sed -i 's/\r$//'

echo "=== verify no double quotes in fragments ==="
if grep -n '""' "$FRAG"/*; then
  echo "ERROR: double quotes remain" >&2
  exit 1
fi
echo "fragments clean"

echo "=== sample good fragments ==="
head -20 "$FRAG/analog-ic-service"
head -5 "$FRAG/comms-services"
head -5 "$FRAG/app-service"

cd "$BR"
echo "Running target-finalize at $(date -Is)" | tee "$LOG"
set +e
make O="$OUT" BR2_EXTERNAL="$DST" target-finalize 2>&1 | tee -a "$LOG"
rc=${PIPESTATUS[0]}
set -e
if [[ "$rc" -ne 0 ]]; then
  echo "FINALIZE_FAILED rc=$rc" | tee -a "$LOG"
  exit "$rc"
fi

echo "=== verify assembled config ==="
if grep -n '""' "$OUT/target/etc/kubos-config.toml"; then
  echo "ERROR: assembled config still has double quotes" | tee -a "$LOG"
  exit 1
fi
grep -E 'uplink_aes|00010203|nmp_user' "$OUT/target/etc/kubos-config.toml" \
  && echo SECRET_LEAK || echo 'no secrets in assembled config'
head -40 "$OUT/target/etc/kubos-config.toml"

echo "Running full image build at $(date -Is)" | tee -a "$LOG"
set +e
make O="$OUT" BR2_EXTERNAL="$DST" -j"$(nproc)" 2>&1 | tee -a "$LOG"
rc=${PIPESTATUS[0]}
set -e
if [[ "$rc" -ne 0 ]]; then
  echo "BUILD_FAILED rc=$rc" | tee -a "$LOG"
  exit "$rc"
fi
echo "BUILD_OK" | tee -a "$LOG"
ls -lah --time-style=long-iso "$OUT/images"/kubos-linux* "$OUT/images"/MLO "$OUT/images"/u-boot.img
# ensure raw img present (tar keeps a copy)
if [[ ! -f "$OUT/images/kubos-linux.img" ]]; then
  tar -xzf "$OUT/images/kubos-linux.tar.gz" -C "$OUT/images"
fi
ls -lah --time-style=long-iso "$OUT/images/kubos-linux.img"
