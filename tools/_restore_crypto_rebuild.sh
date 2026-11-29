#!/bin/bash
set -euo pipefail
export PATH=/home/USER/.cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export KUBOS_OVERRIDE_SRCDIR=/mnt/c/Users/USER/CubeSAT/Software
OUT=/home/USER/radsat-output
BR=/home/USER/code/buildroot-2025.02.14
DST=/home/USER/code/radsat-linux
WIN=/mnt/c/Users/USER/CubeSAT/radsat-linux
FRAG="$OUT/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos"
LOG="$OUT/crypto_rebuild.log"

# Sync source into WSL build tree
mkdir -p "$DST/package/kubos/kubos-comms"
cp -f "$WIN/package/kubos/kubos-comms/comms-services" "$DST/package/kubos/kubos-comms/comms-services"
cp -f "$WIN/package/kubos/kubos.mk" "$DST/package/kubos/kubos.mk"
sed -i 's/\r$//' "$DST/package/kubos/kubos-comms/comms-services" "$DST/package/kubos/kubos.mk"

# Install fragment into staging (what CREATE_CONFIG concatenates)
mkdir -p "$FRAG"
cp -f "$DST/package/kubos/kubos-comms/comms-services" "$FRAG/comms-services"
sed -i 's/\r$//' "$FRAG/comms-services"

echo '=== comms fragment crypto lines ==='
grep -E 'uplink_crypto|uplink_aes|nmp_' "$FRAG/comms-services"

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

CFG="$OUT/target/etc/kubos-config.toml"
echo '=== assembled crypto ===' | tee -a "$LOG"
grep -E 'uplink_crypto|uplink_aes|nmp_' "$CFG" | tee -a "$LOG"
if ! grep -q 'uplink_aes_key = "REMOVED"' "$CFG"; then
  echo "ERROR: uplink_aes_key missing from assembled config" | tee -a "$LOG"
  exit 1
fi
if ! grep -q 'uplink_crypto = "none"' "$CFG"; then
  echo "ERROR: uplink_crypto not aes-128" | tee -a "$LOG"
  exit 1
fi
echo "CRYPTO_OK" | tee -a "$LOG"

echo "Running full image build at $(date -Is)" | tee -a "$LOG"
set +e
make O="$OUT" BR2_EXTERNAL="$DST" -j"$(nproc)" 2>&1 | tee -a "$LOG"
rc=${PIPESTATUS[0]}
set -e
if [[ "$rc" -ne 0 ]]; then
  echo "BUILD_FAILED rc=$rc" | tee -a "$LOG"
  exit "$rc"
fi

# Refresh compressed deliverables
rm -f "$OUT/images/kubos-linux.img.gz"
if [[ ! -f "$OUT/images/kubos-linux.img" ]]; then
  tar -xzf "$OUT/images/kubos-linux.tar.gz" -C "$OUT/images"
fi
gzip -k -9 -c "$OUT/images/kubos-linux.img" > "$OUT/images/kubos-linux.img.gz"

echo "BUILD_OK" | tee -a "$LOG"
# Prove key is inside the rootfs image content path
grep -E 'uplink_crypto|uplink_aes_key' "$OUT/target/etc/kubos-config.toml"
ls -lah --time-style=long-iso "$OUT/images/kubos-linux.img" "$OUT/images/kubos-linux.img.gz" "$OUT/images/kubos-linux.tar.gz"
