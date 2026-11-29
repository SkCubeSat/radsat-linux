#!/bin/bash
FRAG=/home/USER/radsat-output/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos
echo "=== fragments in $FRAG ==="
ls -la "$FRAG" 2>&1
echo '=== analog ==='
cat "$FRAG/analog-ic-service"
echo '=== cnn ==='
cat "$FRAG/cnn-service"
echo '=== fram ==='
cat "$FRAG/fram-service"
echo '=== expand via recipe sim ==='
# Simulate what make does: include auto.conf style
BUS=$(grep '^BR2_KUBOS_ANALOG_IC_BUS=' /home/USER/radsat-output/.config | cut -d= -f2-)
echo "from .config raw: [$BUS]"
# What does make actually expand? Use a tiny makefile that includes auto.conf
AUTO=/home/USER/radsat-output/build/buildroot-config/auto.conf
python3 - <<'PY'
import re
path="/home/USER/radsat-output/build/buildroot-config/auto.conf"
with open(path) as f:
    for line in f:
        if "ANALOG_IC_BUS" in line or "CNN_IP=" in line:
            print(repr(line.rstrip()))
PY
