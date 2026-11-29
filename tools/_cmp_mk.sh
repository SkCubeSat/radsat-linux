#!/bin/bash
set -e
echo '=== WSL code tree echo lines ==='
grep -n "ip =\|bus =\|uart_bus =\|i2c_bus =" \
  /home/USER/code/radsat-linux/package/kubos/kubos-analog-ic/kubos-analog-ic.mk \
  /home/USER/code/radsat-linux/package/kubos/kubos-cnn/kubos-cnn.mk \
  /home/USER/code/radsat-linux/package/kubos/kubos-fram/kubos-fram.mk
echo '=== Windows tree echo lines ==='
grep -n "ip =\|bus =\|uart_bus =\|i2c_bus =" \
  /mnt/c/Users/USER/CubeSAT/radsat-linux/package/kubos/kubos-analog-ic/kubos-analog-ic.mk \
  /mnt/c/Users/USER/CubeSAT/radsat-linux/package/kubos/kubos-cnn/kubos-cnn.mk \
  /mnt/c/Users/USER/CubeSAT/radsat-linux/package/kubos/kubos-fram/kubos-fram.mk
echo '=== auto.conf ==='
grep 'BR2_KUBOS_ANALOG_IC_BUS\|BR2_KUBOS_CNN_IP\|BR2_KUBOS_FRAM_I2C' \
  /home/USER/radsat-output/build/buildroot-config/auto.conf 2>/dev/null || \
grep 'BR2_KUBOS_ANALOG_IC_BUS\|BR2_KUBOS_CNN_IP' /home/USER/radsat-output/.config
echo '=== make expand test ==='
cd /home/USER/code/buildroot-2025.02.14
make O=/home/USER/radsat-output BR2_EXTERNAL=/home/USER/code/radsat-linux -n \
  printvars VARS='BR2_KUBOS_ANALOG_IC_BUS BR2_KUBOS_CNN_IP' 2>/dev/null | head -20 || true
# manual expand via included makefile snippet
cat > /tmp/br_expand.mk <<'EOF'
include /home/USER/radsat-output/.config
all:
	@echo BUS=[$(BR2_KUBOS_ANALOG_IC_BUS)]
	@echo IP=[$(BR2_KUBOS_CNN_IP)]
EOF
# .config isn't valid make include; try auto.conf
if [[ -f /home/USER/radsat-output/build/buildroot-config/auto.conf ]]; then
  echo 'auto.conf values:'
  grep ANALOG_IC_BUS /home/USER/radsat-output/build/buildroot-config/auto.conf
fi
echo '=== img status ==='
ls -lah --time-style=long-iso /home/USER/radsat-output/images/kubos-linux.img 2>&1 || true
ls -lah --time-style=long-iso /home/USER/radsat-output/images/kubos-linux.tar.gz
