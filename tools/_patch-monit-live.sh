#!/bin/bash
set -euo pipefail
SRC=/mnt/c/Users/logan/CubeSAT/radsat-linux
DST=/home/logan/code/radsat-linux
OUT=/home/logan/radsat-output

tr -d '\r' < "$SRC/package/kubos/kubos-core/kubos-core-shell/kubos-core-shell.mk" \
  > "$DST/package/kubos/kubos-core/kubos-core-shell/kubos-core-shell.mk"
tr -d '\r' < "$SRC/package/kubos/kubos-core/kubos-core-file-transfer/kubos-core-file-transfer.mk" \
  > "$DST/package/kubos/kubos-core/kubos-core-file-transfer/kubos-core-file-transfer.mk"
tr -d '\r' < "$SRC/package/kubos/kubos-dosimeter/Config.in" \
  > "$DST/package/kubos/kubos-dosimeter/Config.in"
tr -d '\r' < "$SRC/board/kubos/beaglebone-black/post-build.sh" \
  > "$DST/board/kubos/beaglebone-black/post-build.sh"
chmod +x "$DST/board/kubos/beaglebone-black/post-build.sh"

MON=$OUT/target/etc/monit.d
if [ -d "$MON" ]; then
  sed -i \
    -e 's/RESTART WITHIN/RESTARTS WITHIN/g' \
    -e 's/THEN REBOOT/THEN EXEC "\/sbin\/reboot"/g' \
    "$MON"/*.cfg
  sed -i -E 's/IF FAILED PORT ([0-9]+) THEN/IF FAILED PORT \1 TYPE UDP THEN/' \
    "$MON/kubos-shell-service.cfg" "$MON/kubos-file-service.cfg"
  sed -i -E 's/IF FAILED PORT 8080/IF FAILED PORT 8093/' \
    "$MON/kubos-dosimeter.cfg"
  echo '--- patched target ---'
  grep FAILED "$MON/kubos-shell-service.cfg" "$MON/kubos-file-service.cfg" "$MON/kubos-dosimeter.cfg"
fi
