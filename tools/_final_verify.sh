#!/bin/bash
OUT=/home/USER/radsat-output
IMG=$OUT/images
CFG=$OUT/target/etc/kubos-config.toml
echo '=== images ==='
ls -lah --time-style=long-iso \
  "$IMG"/kubos-linux.img "$IMG"/kubos-linux.tar.gz "$IMG"/aux-sd.tar.gz \
  "$IMG"/MLO "$IMG"/u-boot.img "$IMG"/zImage "$IMG"/kpack-uboot.itb 2>&1
if [[ ! -f "$IMG/kubos-linux.img" ]]; then
  echo 'extracting img from tar...'
  tar -xzf "$IMG/kubos-linux.tar.gz" -C "$IMG"
  ls -lah --time-style=long-iso "$IMG/kubos-linux.img"
fi
echo '=== config checks ==='
if grep -n '""' "$CFG"; then echo 'BAD double quotes'; else echo 'quotes OK'; fi
if grep -E 'uplink_aes|00010203|nmp_user' "$CFG"; then echo 'SECRET_LEAK'; else echo 'no secrets'; fi
echo 'uplink_crypto:'
grep -n 'uplink_crypto\|aes\|encrypt' "$CFG" || echo '(none)'
echo '=== fram section ==='
sed -n '/\[fram-service/,/^$/p' "$CFG" | head -20
echo '=== u-boot honor-sysboot present in tree ==='
ls /home/USER/code/radsat-linux/board/kubos/beaglebone-black/patches/uboot/*honor* 2>/dev/null || \
ls /mnt/c/Users/USER/CubeSAT/radsat-linux/board/kubos/beaglebone-black/patches/uboot/*honor* 2>/dev/null || \
find /mnt/c/Users/USER/CubeSAT/radsat-linux -name '*honor-sysboot*' 2>/dev/null
