#!/bin/bash
set -euo pipefail
export PATH=/home/USER/.cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export KUBOS_OVERRIDE_SRCDIR=/mnt/c/Users/USER/CubeSAT/Software
OUT=/home/USER/radsat-output
BR=/home/USER/code/buildroot-2025.02.14
DST=/home/USER/code/radsat-linux

# Ensure pumpkin if-tests are quoted
sed -i 's/if \[ ${BR2_KUBOS_PUMPKIN_MCU_\([A-Z0-9]*\)} = "y" \]/if [ "${BR2_KUBOS_PUMPKIN_MCU_\1}" = "y" ]/g' \
  "$DST/package/kubos/kubos-pumpkin-mcu/kubos-pumpkin-mcu.mk" || true

# Show what finalize will run
grep -A10 'define KUBOS_CREATE_CONFIG' "$DST/package/kubos/kubos.mk"

cd "$BR"
echo "Running target-finalize at $(date -Is)" | tee "$OUT/finalize.log"
set +e
make O="$OUT" BR2_EXTERNAL="$DST" target-finalize 2>&1 | tee -a "$OUT/finalize.log"
rc=${PIPESTATUS[0]}
set -e
if [[ "$rc" -ne 0 ]]; then
  echo "FINALIZE_FAILED rc=$rc" | tee -a "$OUT/finalize.log"
  exit "$rc"
fi

# Continue rest of image build (rootfs, genimage, etc.)
set +e
make O="$OUT" BR2_EXTERNAL="$DST" -j"$(nproc)" 2>&1 | tee -a "$OUT/finalize.log"
rc=${PIPESTATUS[0]}
set -e
if [[ "$rc" -ne 0 ]]; then
  echo "BUILD_FAILED rc=$rc" | tee -a "$OUT/finalize.log"
  exit "$rc"
fi
echo "BUILD_OK" | tee -a "$OUT/finalize.log"
ls -la "$OUT/images/"*.img* "$OUT/images/"*.gz 2>/dev/null | tail -20
head -40 "$OUT/target/etc/kubos-config.toml" || true
grep -E 'uplink_crypto|uplink_aes_key|nmp_user_key' "$OUT/target/etc/kubos-config.toml" || echo 'WARN: crypto fields missing'
