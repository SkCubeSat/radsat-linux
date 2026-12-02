#!/bin/bash
set -euo pipefail

# Paths come from the environment (do not hardcode usernames in this repo).
# Example:
#   export RADSAT_SRC=/mnt/c/Users/$USER/CubeSAT/radsat-linux
#   export RADSAT_DST=$HOME/code/radsat-linux
#   export RADSAT_BR=$HOME/code/buildroot-2025.02.14
#   export RADSAT_OUT=$HOME/radsat-output
#   export KUBOS_OVERRIDE_SRCDIR=/mnt/c/Users/$USER/CubeSAT/Software
#   export RADSAT_ARTIFACT_DIR=/mnt/c/Users/$USER/CubeSAT
#
# WSL inherits a Windows PATH with spaces; Buildroot rejects that.
export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin${PATH:+:$PATH}"

: "${RADSAT_SRC:?set RADSAT_SRC to the Windows/WSL checkout of radsat-linux}"
: "${RADSAT_DST:?set RADSAT_DST to the WSL working copy used as BR2_EXTERNAL}"
: "${RADSAT_BR:?set RADSAT_BR to the Buildroot tree}"
: "${RADSAT_OUT:?set RADSAT_OUT to the Buildroot output directory}"

SRC=$RADSAT_SRC
DST=$RADSAT_DST
BR=$RADSAT_BR
OUT=$RADSAT_OUT
LOG=${RADSAT_LOG:-$OUT/build-image.log}
ARTIFACT_DIR=${RADSAT_ARTIFACT_DIR:-}

sync_one() {
  local rel=$1
  if [ ! -f "$SRC/$rel" ]; then
    echo "skip missing $rel (not in SRC)"
    return 0
  fi
  mkdir -p "$(dirname "$DST/$rel")"
  # Windows checkout may be CRLF; Buildroot scripts must be LF.
  tr -d '\r' < "$SRC/$rel" > "$DST/$rel"
  case "$rel" in
    *.sh|*/post-build.sh|*/post-image.sh|*/overlay/sbin/*|*/overlay/usr/sbin/*|*/init.d/*|*/kubos-*/*)
      # Keep shebang scripts executable; tr redirect drops mode bits.
      if head -n1 "$DST/$rel" 2>/dev/null | grep -q '^#!'; then
        chmod +x "$DST/$rel"
      fi
      ;;
  esac
  # Always +x board post hooks even without shebang detection miss
  case "$rel" in
    */post-build.sh|*/post-image.sh) chmod +x "$DST/$rel" ;;
  esac
  echo "synced $rel"
}

# Flight Kubos config from private repo (required).
# Override with RADSAT_FLIGHT_CONFIG_DIR, or KUBOS_CONFIG_REPO / KUBOS_CONFIG_REF.
sync_flight_config() {
  local src_dir="" repo ref cache
  repo=${KUBOS_CONFIG_REPO:-https://github.com/SkCubeSat/kubos-config.git}
  ref=${KUBOS_CONFIG_REF:-main}
  cache=${RADSAT_KUBOS_CONFIG_CACHE:-$HOME/.cache/radsat/kubos-config}

  if [ -n "${RADSAT_FLIGHT_CONFIG_DIR:-}" ] && [ -d "$RADSAT_FLIGHT_CONFIG_DIR" ]; then
    src_dir=$RADSAT_FLIGHT_CONFIG_DIR
    echo "flight-config: using RADSAT_FLIGHT_CONFIG_DIR=$src_dir"
  elif [ -d "$SRC/../kubos-config" ] && [ -f "$SRC/../kubos-config/kubos-config.toml" ]; then
    src_dir=$SRC/../kubos-config
    echo "flight-config: using sibling checkout $src_dir"
  else
    mkdir -p "$(dirname "$cache")"
    if [ -d "$cache/.git" ]; then
      echo "flight-config: fetching $repo ($ref) into $cache"
      git -C "$cache" remote set-url origin "$repo"
      git -C "$cache" fetch --depth 1 origin "$ref"
      git -C "$cache" checkout -q -B "$ref" "FETCH_HEAD"
    else
      echo "flight-config: cloning $repo ($ref) into $cache"
      rm -rf "$cache"
      git clone --depth 1 --branch "$ref" "$repo" "$cache"
    fi
    src_dir=$cache
  fi

  if [ ! -f "$src_dir/kubos-config.toml" ]; then
    echo "ERROR: $src_dir/kubos-config.toml missing (private kubos-config repo)" >&2
    exit 1
  fi

  mkdir -p "$DST/local"
  rm -f "$DST/local/kubos-config.toml" "$DST/local/comms-services"
  tr -d '\r' < "$src_dir/kubos-config.toml" > "$DST/local/kubos-config.toml"
  echo "flight-config: installed $DST/local/kubos-config.toml"
  if [ -f "$src_dir/comms-services" ]; then
    tr -d '\r' < "$src_dir/comms-services" > "$DST/local/comms-services"
    echo "flight-config: installed $DST/local/comms-services"
  fi
  # Optional root password from private config tree (never commit this).
  if [ -f "$src_dir/root.passwd" ]; then
    tr -d '\r\n' < "$src_dir/root.passwd" > "$DST/local/root.passwd"
    echo "flight-config: installed $DST/local/root.passwd"
  fi
}

# Optional override only. Default image is empty root password (always-root serial,
# not internet-facing). Set RADSAT_ROOT_PASSWD or ../kubos-config/root.passwd to lock it.
apply_root_passwd() {
  local pwfile="$DST/local/root.passwd" cfg="$OUT/.config" pw=""
  if [ -f "$pwfile" ]; then
    pw=$(tr -d '\r\n' < "$pwfile")
  elif [ -n "${RADSAT_ROOT_PASSWD:-}" ]; then
    pw=$RADSAT_ROOT_PASSWD
  else
    echo "apply_root_passwd: using defconfig root password (empty = passwordless root)"
    return 0
  fi
  if [ ! -f "$cfg" ]; then
    echo "apply_root_passwd: $cfg missing (run defconfig first)" >&2
    return 0
  fi
  local esc
  esc=$(printf '%s' "$pw" | sed -e 's/[\\/&]/\\&/g')
  sed -i "s|^BR2_TARGET_GENERIC_ROOT_PASSWD=.*|BR2_TARGET_GENERIC_ROOT_PASSWD=\"$esc\"|" "$cfg"
  echo "apply_root_passwd: overridden BR2_TARGET_GENERIC_ROOT_PASSWD (value not logged)"
}

echo "=== Syncing sources Windows -> WSL tree ==="
sync_flight_config
# Board overlays + configs
sync_one board/kubos/beaglebone-black/beaglebone-black.dts
sync_one board/kubos/beaglebone-black/beaglebone-black_config
sync_one board/kubos/beaglebone-black/linux-kubos.config
sync_one board/kubos/beaglebone-black/genimage.cfg
sync_one board/kubos/beaglebone-black/post-build.sh
sync_one board/kubos/beaglebone-black/post-image.sh
sync_one board/kubos/beaglebone-black/kpack.its
sync_one board/kubos/beaglebone-black/kpack-rootfs.its
sync_one board/kubos/beaglebone-black/kpack-uboot.its
sync_one board/kubos/beaglebone-black/overlay/etc/inittab
sync_one board/kubos/beaglebone-black/overlay/etc/monitrc
sync_one board/kubos/beaglebone-black/overlay/etc/rsyslog.conf
sync_one board/kubos/beaglebone-black/overlay/etc/rsyslog.d/kubos-services.conf
sync_one board/kubos/beaglebone-black/overlay/etc/rsyslog.d/kubos-apps.conf
sync_one board/kubos/beaglebone-black/overlay/etc/profile.d/umask.sh
sync_one board/kubos/beaglebone-black/overlay/etc/kubos/log-rotate.sh
sync_one board/kubos/beaglebone-black/overlay/usr/sbin/install-os
sync_one board/kubos/beaglebone-black/overlay/etc/fstab
sync_one board/kubos/beaglebone-black/overlay/etc/network/interfaces
sync_one board/kubos/beaglebone-black/overlay/sbin/monit-respawn
sync_one board/kubos/beaglebone-black/overlay/sbin/ensure-system-log
sync_one board/kubos/beaglebone-black/overlay/sbin/announce-boot-media
sync_one board/kubos/beaglebone-black/overlay/sbin/mount-root-parts
sync_one board/kubos/beaglebone-black/overlay/sbin/fsck-mmc-hosts
sync_one board/kubos/beaglebone-black/overlay/usr/sbin/install-os
sync_one board/kubos/beaglebone-black/overlay/usr/sbin/fram-get
sync_one board/kubos/beaglebone-black/overlay/usr/sbin/fram-set
sync_one board/kubos/beaglebone-black/overlay/usr/sbin/mram
sync_one board/kubos/beaglebone-black/overlay/usr/sbin/disable-usb-eth-ssh
sync_one board/kubos/beaglebone-black/overlay/usr/sbin/verify-mram-fram-boot
sync_one board/kubos/beaglebone-black/overlay/etc/init.d/S79mram-env-sync
sync_one board/kubos/beaglebone-black/overlay/etc/modules
sync_one board/kubos/beaglebone-black/overlay-flight/etc/fstab
sync_one board/kubos/beaglebone-black/genimage-flight.cfg
sync_one configs/beaglebone-black_defconfig
sync_one board/kubos/beaglebone-black/beaglebone-black_config
sync_one common/device_table.txt
sync_one common/users.txt
sync_one common/linux-kubos.config
sync_one common/busybox-kubos.config
sync_one tools/package-kpack-phases.sh

# Common reboot harden
sync_one common/overlay/sbin/flush-filesystems
sync_one common/overlay/sbin/reboot

# FRAM / MRAM / new flight services
sync_one package/kubos/Config.in
sync_one package/kubos/kubos-fram/Config.in
sync_one package/kubos/kubos-fram/kubos-fram.mk
sync_one package/kubos/kubos-mram/Config.in
sync_one package/kubos/kubos-mram/kubos-mram.mk
sync_one package/kubos/kubos-gpio/Config.in
sync_one package/kubos/kubos-gpio/kubos-gpio.mk
sync_one package/kubos/kubos-gpio/kubos-gpio
sync_one package/kubos/kubos-cnn/Config.in
sync_one package/kubos/kubos-cnn/kubos-cnn.mk
sync_one package/kubos/kubos-cnn/kubos-cnn
sync_one package/kubos/kubos-analog-ic/Config.in
sync_one package/kubos/kubos-analog-ic/kubos-analog-ic.mk
sync_one package/kubos/kubos-analog-ic/kubos-analog-ic
sync_one package/kubos/kubos-novatel-oem7/Config.in
sync_one package/kubos/kubos-novatel-oem7/kubos-novatel-oem7.mk
sync_one package/kubos/kubos-novatel-oem7/kubos-novatel-oem7


# U-Boot patches (baud, env, announce, SPL dual u-boot, DFU dual uboot).
rm -f "$DST/common/patches/uboot/0001-bbb-console-500000.patch"
sync_one common/patches/uboot/0001-bbb-console-115200.patch
sync_one common/patches/uboot/0002-bbb-env-on-boot-mmc.patch
sync_one common/patches/uboot/0003-bbb-announce-boot-media.patch
sync_one common/patches/uboot/0004-bbb-spl-uboot-fallback.patch
sync_one common/patches/uboot/0005-bbb-dfu-dual-uboot.patch
sync_one common/patches/uboot/0006-bbb-env-on-spi-mram.patch
sync_one common/patches/uboot/0007-bbb-fram-mission-policy.patch
sync_one common/patches/uboot/0008-bbb-mram-env-failopen.patch
sync_one common/patches/uboot/0009-bbb-fram-i2c2-clock-restore.patch
sync_one common/patches/uboot/0010-bbb-emmc-default-sd-fallback.patch
sync_one common/patches/uboot/0011-bbb-usb-optional-no-musb.patch
sync_one common/patches/uboot/0012-bbb-spl-emmc-init-retry.patch
sync_one common/patches/uboot/0013-bbb-emmc-only-boot.patch
sync_one common/patches/uboot/0014-bbb-mram-env-spi-chunked-enable.patch
sync_one common/patches/uboot/0015-bbb-spi1-pindir-d0-in-d1-out.patch
sync_one common/patches/uboot/0016-bbb-mram-env-import-polarity.patch
sync_one common/patches/uboot/0017-bbb-fram-recovery-boot.patch
sync_one common/patches/uboot/0018-bbb-fram-restore-resume.patch
sync_one common/patches/uboot/0019-bbb-fram-virgin-failopen.patch
sync_one common/patches/uboot/0020-bbb-fram-boot-count-v6.patch
sync_one common/patches/uboot/0021-bbb-root-by-mmc-host.patch
sync_one common/patches/uboot/0022-bbb-fram-layout-v8.patch
sync_one common/patches/uboot/0023-bbb-honor-sysboot-sd-select.patch
sync_one package/kubos/kubos.mk
sync_one package/kubos/kubos-comms/kubos-comms.mk
sync_one package/kubos/kubos-comms-cli/kubos-comms-cli.mk
# Flight kubos-config comes from private SkCubeSat/kubos-config (see sync_flight_config)
sync_one package/kubos/kubos-clyde-3g-eps/kubos-clyde-3g-eps.mk
sync_one package/kubos/kubos-cube-adcs/kubos-cube-adcs.mk
sync_one package/kubos/kubos-cube-adcs/Config.in
sync_one package/kubos/kubos-snn/kubos-snn.mk
sync_one package/kubos/kubos-core/kubos-core-file-transfer/kubos-core-file-transfer.mk
sync_one package/kubos/kubos-core/kubos-core-file-transfer/Config.in
sync_one package/kubos/kubos-fram/kubos-fram.mk
sync_one package/kubos/kubos-mram/kubos-mram.mk
sync_one package/kubos/kubos-star-risc/kubos-star-risc.mk
sync_one package/kubos/kubos-star-risc/Config.in
sync_one package/kubos/kubos-dosimeter/kubos-dosimeter.mk
sync_one package/kubos/kubos-dosimeter/Config.in
sync_one package/kubos/kubos-cnn/kubos-cnn.mk
sync_one package/kubos/kubos-novatel-oem7/kubos-novatel-oem7.mk
sync_one package/kubos/kubos-novatel-oem7/Config.in
sync_one package/kubos/kubos-novatel-oem6/kubos-novatel-oem6.mk
sync_one package/kubos/kubos-isis-ants/kubos-isis-ants.mk
sync_one package/kubos/kubos-mai400/kubos-mai400.mk
sync_one package/kubos/kubos-nsl-duplex/kubos-nsl-duplex.mk
sync_one package/kubos/kubos-core/kubos-core-app-service/kubos-core-app-service.mk
sync_one package/kubos/kubos-core/kubos-core-scheduler/kubos-core-scheduler.mk
sync_one package/kubos/kubos-core/kubos-core-telemetry-db/kubos-core-telemetry-db.mk
sync_one package/kubos/kubos-core/kubos-core-shell/kubos-core-shell.mk
sync_one package/kubos/kubos-monitor/kubos-monitor.mk
sync_one package/kubos/kubos-gpio/kubos-gpio.mk
sync_one package/kubos/kubos-analog-ic/kubos-analog-ic.mk
sync_one common/patches/linux/0003-i2c-omap-add-slave-support-linux-4.4.patch
sync_one common/patches/linux/0004-i2c-add-slave-frameq-backend.patch
sync_one common/patches/linux/0005-i2c-omap-stop-irq-storm.patch
sync_one common/patches/linux/0006-arm-omap-am33xx-watchdog-restart.patch
sync_one common/patches/linux/0007-i2c-omap-force-restart.patch
sync_one common/patches/linux/0008-watchdog-quiet-restart-nowayout.patch
sync_one common/patches/linux/0009-mmc-block-name-by-host-index.patch
sync_one common/patches/linux/0010-i2c-omap-irq-storm-harden.patch
sync_one common/patches/linux/0011-serial-8250-omap-irq-recover.patch
sync_one common/patches/linux/0012-can-c_can-autonomous-busoff-recover.patch
sync_one board/kubos/beaglebone-black/overlay/etc/init.d/S92radsat-boot-stamp
sync_one board/kubos/beaglebone-black/overlay/etc/radsat-image-id
sync_one common/overlay/etc/init.d/rcS
sync_one common/overlay/etc/init.d/rcK
sync_one board/kubos/beaglebone-black/beaglebone-black.dts

chmod +x "$DST/board/kubos/beaglebone-black/overlay/sbin/monit-respawn"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/sbin/ensure-system-log"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/sbin/announce-boot-media"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/sbin/mount-root-parts"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/sbin/fsck-mmc-hosts"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/etc/kubos/log-rotate.sh"
chmod +x "$DST/common/overlay/sbin/flush-filesystems"
chmod +x "$DST/common/overlay/sbin/reboot"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/install-os"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/fram-get"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/fram-set"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/mram"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/disable-usb-eth-ssh"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/verify-mram-fram-boot"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/etc/init.d/S79mram-env-sync"
chmod +x "$DST/board/kubos/beaglebone-black/overlay/etc/init.d/S92radsat-boot-stamp"
chmod +x "$DST/board/kubos/beaglebone-black/post-image.sh"
chmod +x "$DST/tools/kubos-package.sh" 2>/dev/null || true

# Optional: stage install-os next to artifacts for SD-drop onto a live board
if [[ -n "$ARTIFACT_DIR" ]]; then
  mkdir -p "$ARTIFACT_DIR"
  tr -d '\r' < "$SRC/board/kubos/beaglebone-black/overlay/usr/sbin/install-os" \
    > "$ARTIFACT_DIR/install-os"
  chmod +x "$ARTIFACT_DIR/install-os"
  echo "staged $ARTIFACT_DIR/install-os"
fi

cd "$BR"
make O="$OUT" BR2_EXTERNAL="$DST" beaglebone-black_defconfig

# Rebuild BusyBox when applet set changes (e.g. basename).
if [[ "${FORCE_BUSYBOX:-0}" == "1" ]]; then
  make O="$OUT" busybox-dirclean || true
fi

# Optional heavy cleans — set FORCE_UBOOT=1 / FORCE_KUBOS=1 / FORCE_LINUX=1.
# Default FORCE_UBOOT=1 when dual-uboot patches change (caller may override).
# FORCE_LINUX=1 re-extracts the kernel so common/patches/linux (incl. 0010 I2C,
# 0011 UART, 0012 CAN bus-off) is applied cleanly; use when those change.
if [[ -f "$OUT/force-linux-rebuild.flag" ]]; then
  FORCE_LINUX=1
fi
if [[ "${FORCE_UBOOT:-1}" == "1" ]]; then
  [[ -d "$OUT/build/uboot-1.1.0" ]] && make O="$OUT" uboot-dirclean || true
fi
if [[ "${FORCE_KUBOS:-1}" == "1" ]]; then
  # Every KubOS package binary (core + payload services), not just kubos/fram/mram.
  echo "FORCE_KUBOS=1: wipe all kubos* build dirs + dirclean for from-scratch rebuild"
  # Drop -custom / leftover trees first so make targets cannot miss renamed dirs.
  find "$OUT/build" -maxdepth 1 -type d -name 'kubos*' -print0 2>/dev/null \
    | xargs -0 -r rm -rf
  for pkg in kubos kubos-fram kubos-mram kubos-hal-i2c kubos-service-lib kubos-app-api \
             kubos-core-app-service kubos-core-file-transfer kubos-core-scheduler \
             kubos-core-shell kubos-core-telemetry-db kubos-monitor kubos-comms \
             kubos-comms-cli kubos-gpio kubos-cnn kubos-snn kubos-analog-ic \
             kubos-isis-ants kubos-clyde-3g-eps kubos-mai400 kubos-dosimeter \
             kubos-cube-adcs kubos-novatel-oem6 kubos-novatel-oem7 kubos-nsl-duplex \
             kubos-star-risc kubos-pumpkin-mcu kubos-pumpkin-mcu-api kubos-pumpkin-wdt; do
    make O="$OUT" "${pkg}-dirclean" || true
  done
fi

# If target rootfs was wiped earlier, force every package to reinstall into it.
if [[ ! -f "$OUT/target/etc/inittab" ]]; then
  echo "target rootfs incomplete; clearing install stamps for reinstall"
  find "$OUT/build" -name '.stamp_target_installed' -delete
  find "$OUT/build" -name '.stamp_images_installed' -delete
  mkdir -p "$OUT/target"
fi

# Fresh log for this run (avoid the waiter matching a prior BUILD_FAILED).
: > "$LOG"
echo "Starting full image build at $(date -Is)" | tee -a "$LOG"
# Flight image is the default artifact (lab: BUILD_FLIGHT_IMAGE=0).
export BUILD_FLIGHT_IMAGE="${BUILD_FLIGHT_IMAGE:-1}"
echo "BUILD_FLIGHT_IMAGE=$BUILD_FLIGHT_IMAGE" | tee -a "$LOG"
apply_root_passwd
if [[ "${FORCE_LINUX:-0}" == "1" ]]; then
  echo "FORCE_LINUX=1: linux-dirclean so 0003-0012 re-apply" | tee -a "$LOG"
  make O="$OUT" linux-dirclean || true
  rm -f "$OUT/force-linux-rebuild.flag"
fi
set +e
make O="$OUT" -j"$(nproc)" 2>&1 | tee -a "$LOG"
rc=${PIPESTATUS[0]}
set -e
if [[ "$rc" -ne 0 ]]; then
  echo "BUILD_FAILED rc=$rc" | tee -a "$LOG"
  exit "$rc"
fi

# Keep FRAM before MRAM; drop stale S90 leftovers from older packages.
install -D -m 0755 "$DST/package/kubos/kubos-fram/kubos-fram" \
  "$OUT/target/etc/init.d/S80kubos-fram"
install -D -m 0755 "$DST/package/kubos/kubos-mram/kubos-mram" \
  "$OUT/target/etc/init.d/S91kubos-mram"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/etc/init.d/S79mram-env-sync" \
  "$OUT/target/etc/init.d/S79mram-env-sync"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/etc/init.d/S92radsat-boot-stamp" \
  "$OUT/target/etc/init.d/S92radsat-boot-stamp"
install -D -m 0644 "$DST/board/kubos/beaglebone-black/overlay/etc/radsat-image-id" \
  "$OUT/target/etc/radsat-image-id"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/fram-get" \
  "$OUT/target/usr/sbin/fram-get"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/fram-set" \
  "$OUT/target/usr/sbin/fram-set"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/mram" \
  "$OUT/target/usr/sbin/mram"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/usr/sbin/verify-mram-fram-boot" \
  "$OUT/target/usr/sbin/verify-mram-fram-boot"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/sbin/fsck-mmc-hosts" \
  "$OUT/target/sbin/fsck-mmc-hosts"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/sbin/ensure-system-log" \
  "$OUT/target/sbin/ensure-system-log"
install -D -m 0755 "$DST/board/kubos/beaglebone-black/overlay/sbin/mount-root-parts" \
  "$OUT/target/sbin/mount-root-parts"
install -D -m 0644 "$DST/board/kubos/beaglebone-black/overlay/etc/monitrc" \
  "$OUT/target/etc/monitrc"
install -D -m 0644 "$DST/board/kubos/beaglebone-black/overlay/etc/network/interfaces" \
  "$OUT/target/etc/network/interfaces"
install -D -m 0644 "$DST/board/kubos/beaglebone-black/overlay/etc/inittab" \
  "$OUT/target/etc/inittab"
rm -f "$OUT/target/etc/init.d/S90kubos-fram" "$OUT/target/etc/init.d/S90kubos-mram"
# Drop stale userspace bus helpers if an older image left them in TARGET_DIR.
rm -f "$OUT/target/usr/sbin/bus-recover" "$OUT/target/etc/monit.d/bus-recover.cfg"

# If init scripts changed after image gen, rebuild images once more.
if ! tar -tzf "$OUT/images/kubos-linux.tar.gz" >/dev/null 2>&1 || \
   [[ "$(stat -c %Y "$OUT/target/etc/init.d/S80kubos-fram")" -gt "$(stat -c %Y "$OUT/images/kubos-linux.tar.gz" 2>/dev/null || echo 0)" ]]; then
  echo "Refreshing images with corrected init order" | tee -a "$LOG"
  rm -f "$OUT/images/rootfs.ext4" "$OUT/images/kubos-linux.img" \
        "$OUT/images/kubos-linux.img.gz" "$OUT/images/kubos-linux.tar.gz"
  make O="$OUT" -j"$(nproc)" 2>&1 | tee -a "$LOG"
fi

# post-image.sh deletes kubos-linux.img after packaging tar.gz
if [[ ! -f "$OUT/images/kubos-linux.img" ]]; then
  if [[ -f "$OUT/images/kubos-linux.tar.gz" ]]; then
    echo "Extracting kubos-linux.img from tar.gz"
    tar -xzf "$OUT/images/kubos-linux.tar.gz" -C "$OUT/images"
  fi
fi

if [[ ! -f "$OUT/images/kubos-linux.img" ]]; then
  echo "ERROR: kubos-linux.img was not produced" >&2
  ls -la "$OUT/images" >&2
  exit 1
fi

# Prove I2C storm patches landed in the kernel that went into the image.
OMAP_C="$OUT/build/linux-4.4.23/drivers/i2c/busses/i2c-omap.c"
OMAP_O="$OUT/build/linux-4.4.23/drivers/i2c/busses/i2c-omap.o"
VMLINUX="$OUT/build/linux-4.4.23/vmlinux"
if [[ -f "$OMAP_C" ]]; then
  if ! grep -q 'Idle listen must NOT arm XRDY' "$OMAP_C"; then
    echo "VERIFY_FAIL: 0010 missing from i2c-omap.c" | tee -a "$LOG"
    exit 1
  fi
  echo "VERIFY: 0010 present in i2c-omap.c" | tee -a "$LOG"
fi
if [[ -f "$OMAP_O" ]]; then
  if ! strings "$OMAP_O" | grep -Fq 'I2C IRQ stuck'; then
    echo "VERIFY_FAIL: 0005 missing from i2c-omap.o" | tee -a "$LOG"
    exit 1
  fi
  echo "VERIFY: 0005 present in i2c-omap.o" | tee -a "$LOG"
elif [[ -f "$VMLINUX" ]]; then
  if ! strings "$VMLINUX" | grep -Fq 'I2C IRQ stuck'; then
    echo "VERIFY_FAIL: 0005 missing from vmlinux" | tee -a "$LOG"
    exit 1
  fi
  echo "VERIFY: 0005 present in vmlinux" | tee -a "$LOG"
fi

gzip -c -9 "$OUT/images/kubos-linux.img" > "$OUT/images/kubos-linux.img.gz"
ls -lh "$OUT/images/kubos-linux.img.gz"
sha256sum "$OUT/images/kubos-linux.img.gz" | tee -a "$LOG"
if [[ -n "$ARTIFACT_DIR" ]]; then
  mkdir -p "$ARTIFACT_DIR"
  cp -v "$OUT/images/kubos-linux.img.gz" "$ARTIFACT_DIR/kubos-linux.img.gz"
  ls -lh "$ARTIFACT_DIR/kubos-linux.img.gz"
fi
if [[ -f "$OUT/images/kubos-linux-flight.img.gz" ]]; then
  ls -lh "$OUT/images/kubos-linux-flight.img.gz"
  sha256sum "$OUT/images/kubos-linux-flight.img.gz" | tee -a "$LOG"
  if [[ -n "$ARTIFACT_DIR" ]]; then
    cp -v "$OUT/images/kubos-linux-flight.img.gz" \
      "$ARTIFACT_DIR/kubos-linux-flight.img.gz"
    ls -lh "$ARTIFACT_DIR/kubos-linux-flight.img.gz"
  fi
fi
# Quick sanity: install-os has basename fallback / no pv byte multiply
grep -q 'basename()' "$OUT/target/usr/sbin/install-os"
grep -q 'overflows on 32-bit ash' "$OUT/target/usr/sbin/install-os"
echo "BUILD_OK $(date -Is)" | tee -a "$LOG"
