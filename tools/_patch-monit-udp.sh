#!/bin/bash
set -euo pipefail
SRC=/mnt/c/Users/logan/CubeSAT/radsat-linux
DST=/home/logan/code/radsat-linux
OUT=/home/logan/radsat-output

tr -d '\r' < "$SRC/package/kubos/kubos-core/kubos-core-shell/kubos-core-shell.mk" \
  > "$DST/package/kubos/kubos-core/kubos-core-shell/kubos-core-shell.mk"
tr -d '\r' < "$SRC/package/kubos/kubos-core/kubos-core-file-transfer/kubos-core-file-transfer.mk" \
  > "$DST/package/kubos/kubos-core/kubos-core-file-transfer/kubos-core-file-transfer.mk"
tr -d '\r' < "$SRC/board/kubos/beaglebone-black/post-build.sh" \
  > "$DST/board/kubos/beaglebone-black/post-build.sh"
chmod +x "$DST/board/kubos/beaglebone-black/post-build.sh"

MON=$OUT/target/etc/monit.d
sed -i -E '/IF FAILED PORT /d' \
  "$MON/kubos-shell-service.cfg" \
  "$MON/kubos-file-service.cfg"
echo '--- shell ---'
cat "$MON/kubos-shell-service.cfg"
echo '--- file ---'
cat "$MON/kubos-file-service.cfg"
