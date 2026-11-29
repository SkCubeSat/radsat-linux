#!/bin/bash
FRAG=/home/USER/radsat-output/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos
for f in app-service shell-service monitor-service dosimeter comms-services; do
  echo "---- $f ----"
  cat "$FRAG/$f"
  echo
done
echo '==== app-service.mk echo lines ===='
grep -n "echo" /home/USER/code/radsat-linux/package/kubos/kubos-core/kubos-core-app/kubos-core-app.mk 2>/dev/null | head -20
grep -n "echo.*ip\|echo.*bus\|echo.*=" /mnt/c/Users/USER/CubeSAT/radsat-linux/package/kubos/kubos-core/kubos-core-app/*.mk 2>/dev/null | head -20
# find app mk
find /home/USER/code/radsat-linux/package/kubos -name '*app*.mk' | head
