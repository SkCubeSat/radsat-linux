#!/bin/bash
set -euo pipefail
export PATH=/home/USER/.cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export KUBOS_OVERRIDE_SRCDIR=/mnt/c/Users/USER/CubeSAT/Software

sed -i 's/\r$//' /mnt/c/Users/USER/CubeSAT/radsat-linux/tools/_sync_pumpkin.sh
bash /mnt/c/Users/USER/CubeSAT/radsat-linux/tools/_sync_pumpkin.sh

OUT=/home/USER/radsat-output
BR=/home/USER/code/buildroot-2025.02.14
DST=/home/USER/code/radsat-linux

# Drop bad fragments; force kubos packages to reinstall staging/target without rebuild
rm -rf "$OUT/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos"
mkdir -p "$OUT/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos"
find "$OUT/build" -maxdepth 1 -type d -name 'kubos*' | while read -r d; do
  rm -f "$d/.stamp_staging_installed" "$d/.stamp_target_installed" "$d/.stamp_images_installed"
done
rm -f "$OUT/target/etc/kubos-config.toml"

cd "$BR"
: > "$OUT/build-image.log"
echo "Resuming image build at $(date -Is)" | tee -a "$OUT/build-image.log"
set +e
make O="$OUT" BR2_EXTERNAL="$DST" -j"$(nproc)" 2>&1 | tee -a "$OUT/build-image.log"
rc=${PIPESTATUS[0]}
set -e
if [[ "$rc" -ne 0 ]]; then
  echo "BUILD_FAILED rc=$rc" | tee -a "$OUT/build-image.log"
  exit "$rc"
fi
echo "BUILD_OK" | tee -a "$OUT/build-image.log"
