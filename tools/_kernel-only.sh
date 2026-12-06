#!/bin/bash
# Kernel only — no rootfs/genimage/kubos packages.
set -euo pipefail

SRC=/mnt/c/Users/logan/CubeSAT/radsat-linux
DST="${HOME}/code/radsat-linux"
BR="${HOME}/code/buildroot-2025.02.14"
OUT="${HOME}/radsat-output"
ART=/mnt/c/Users/logan/CubeSAT

for pid in $(pgrep -f 'make O=/home/logan/radsat-output' || true); do
  kill -KILL "$pid" 2>/dev/null || true
done
for pid in $(pgrep -f 'sync-and-build-image' || true); do
  kill -KILL "$pid" 2>/dev/null || true
done
sleep 1

mkdir -p "$DST/common/patches/linux"
rm -f "$DST"/common/patches/linux/0010-*.patch \
      "$DST"/common/patches/linux/0011-*.patch
for f in "$SRC"/common/patches/linux/*.patch; do
  [ -f "$f" ] || continue
  tr -d '\r' < "$f" > "$DST/common/patches/linux/$(basename "$f")"
done

export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
cd "$BR"
echo "=== KERNEL ONLY $(date -Is) ==="
make O="$OUT" BR2_EXTERNAL="$DST" linux-dirclean
make O="$OUT" BR2_EXTERNAL="$DST" linux -j"$(nproc)"

# Prove bad patches gone
UART="$OUT/build/linux-4.4.23/drivers/tty/serial/8250/8250_omap.c"
OMAP="$OUT/build/linux-4.4.23/drivers/i2c/busses/i2c-omap.c"
grep -q omap8250_irq_recover_check "$UART" 2>/dev/null && { echo FAIL:0011 still present; exit 1; }
grep -q 'Idle listen must NOT arm XRDY' "$OMAP" 2>/dev/null && { echo FAIL:0010 still present; exit 1; }
echo "VERIFY: 0010/0011 absent"

test -f "$OUT/images/zImage"
# FIT for U-Boot /kernel
cp -f "$SRC/board/kubos/beaglebone-black/kubos-kernel.its" "$OUT/images/kubos-kernel.its"
tr -d '\r' < "$OUT/images/kubos-kernel.its" > "$OUT/images/kubos-kernel.its.lf"
mv "$OUT/images/kubos-kernel.its.lf" "$OUT/images/kubos-kernel.its"
MKIMAGE="$OUT/build/uboot-1.1.0/tools/mkimage"
cd "$OUT/images"
"$MKIMAGE" -f kubos-kernel.its kernel
cp -f kernel "$ART/kernel-no-0010-0011.itb"
ls -lh kernel "$ART/kernel-no-0010-0011.itb"
echo "KERNEL_OK — flash SD p1: copy kernel-no-0010-0011.itb -> kernel"
