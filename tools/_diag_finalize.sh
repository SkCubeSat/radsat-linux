#!/bin/bash
set -euo pipefail
echo '=== search flight-kubos ==='
grep -rn 'flight-kubos-config\|Flight config is a single' \
  /home/USER/code/radsat-linux/package/kubos/ \
  /mnt/c/Users/USER/CubeSAT/radsat-linux/package/kubos/ 2>/dev/null || echo none
echo '=== create config in WSL mk ==='
grep -A10 'define KUBOS_CREATE_CONFIG' /home/USER/code/radsat-linux/package/kubos/kubos.mk
echo '=== log markers ==='
grep -n 'Flight config\|Assemble /etc/kubos\|cannot stat\|BUILD_FAILED\|BUILD_OK' \
  /home/USER/radsat-output/build-image.log | tail -30
echo '=== fragments ==='
ls -la /home/USER/radsat-output/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos/ | head
