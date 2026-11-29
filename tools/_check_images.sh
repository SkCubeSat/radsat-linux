#!/bin/bash
set -e
IMG=/home/USER/radsat-output/images
ls -lah --time-style=long-iso "$IMG" | head -50
echo '===='
ls -lah --time-style=long-iso "$IMG"/kubos-linux* "$IMG"/aux-sd* 2>&1 || true
echo '===='
CFG=/home/USER/radsat-output/target/etc/kubos-config.toml
echo "double-quoted lines:"
grep -n '""' "$CFG" | head -40 || echo none
echo '===='
# finalize script tail after BUILD_OK
grep -A30 '^BUILD_OK' /home/USER/radsat-output/finalize.log | tail -40
