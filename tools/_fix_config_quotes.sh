#!/bin/bash
set -euo pipefail
OUT=/home/USER/radsat-output
BR=/home/USER/code/buildroot-2025.02.14
DST=/home/USER/code/radsat-linux
export PATH=/home/USER/.cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export KUBOS_OVERRIDE_SRCDIR=/mnt/c/Users/USER/CubeSAT/Software

echo '=== find fragment dir ==='
FRAG=$(find "$OUT" -type d -name 'kubos-config-fragments' 2>/dev/null | head -1)
# also check common locations
for d in "$OUT/build/kubos-"*/staging "$OUT/staging/kubos-config-fragments" \
         "$OUT/build/kubos-config-fragments" "$OUT/host/share/kubos-config-fragments"; do
  [[ -d "$d" ]] && echo "found $d" && ls "$d" | head
done
# from kubos.mk
grep -n 'KUBOS_CONFIG_FRAGMENT_DIR\|CONFIG_FRAGMENT' "$DST/package/kubos/kubos.mk" | head -20

# dump make var
cd "$BR"
FRAG_DIR=$(make O="$OUT" BR2_EXTERNAL="$DST" -s --no-print-directory \
  printvars VARS=KUBOS_CONFIG_FRAGMENT_DIR 2>/dev/null | sed -n 's/.*=//p' | tail -1)
echo "FRAG_DIR from make: [$FRAG_DIR]"

# search any analog-ic-service fragment files
echo '=== all analog-ic-service fragments ==='
find "$OUT" -name 'analog-ic-service' 2>/dev/null | head -20
