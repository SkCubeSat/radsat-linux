#!/bin/sh
# Strip SSH/Dropbear and unused Ethernet helpers from the BBB flight rootfs.
# TARGET_DIR is passed as $1 by Buildroot.
set -e

TARGET=${1:?TARGET_DIR required}

# Dropbear / OpenSSH leftovers (package may be off, but stale TARGET_DIR or
# overlays can still leave binaries behind).
rm -f \
	"$TARGET/usr/sbin/dropbear" \
	"$TARGET/usr/bin/dropbear" \
	"$TARGET/usr/bin/dbclient" \
	"$TARGET/usr/bin/dropbearkey" \
	"$TARGET/usr/bin/dropbearconvert" \
	"$TARGET/usr/bin/scp" \
	"$TARGET/usr/bin/ssh" \
	"$TARGET/usr/bin/ssh-keygen" \
	"$TARGET/usr/bin/ssh-keyscan" \
	"$TARGET/usr/sbin/sshd" \
	"$TARGET/usr/libexec/sftp-server" \
	"$TARGET/etc/init.d/S50dropbear" \
	"$TARGET/etc/init.d/"*dropbear* \
	2>/dev/null || true
rm -rf \
	"$TARGET/etc/dropbear" \
	"$TARGET/var/run/dropbear.pid" \
	2>/dev/null || true

# Ethernet userland we do not want on a board with CPSW/USB-net disabled.
# Keep `ip` (iproute2) — required for CAN bring-up in /etc/network/interfaces.
rm -f \
	"$TARGET/usr/sbin/ethtool" \
	"$TARGET/sbin/ethtool" \
	"$TARGET/usr/bin/iftop" \
	"$TARGET/usr/sbin/iftop" \
	2>/dev/null || true

# Kpacks are injected in post-image into /upgrade for genimage only.
# Never leave them in TARGET_DIR when rootfs.ext2 (256M) is packed.
mkdir -p "$TARGET/upgrade"
find "$TARGET/upgrade" -mindepth 1 -maxdepth 1 -delete

echo "post-build: stripped dropbear/ssh/ethtool from rootfs; cleared /upgrade"
