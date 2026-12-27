#!/bin/bash
# Build arch.img on an aarch64 computer, without root. Run it from an empty folder:
#   unshare -r --map-auto bash /path/to/arch/build-on-computer.sh TARBALL KEY.pub KERNEL.deb ANDROID-ROOTFS.img
# KERNEL.deb is this project's linux-image package (for its modules). The setup steps
# are read from build-arch.sh, leaving out the rename-back unit: an image built here is
# meant to be chosen by boot slot (make-vendor-boot.py --lvm-root), not by file name.
# Writes arch.img (8 GB, sparse) and a work.XXXX folder in the current folder.
set -euo pipefail
TARBALL=$(readlink -f "$1"); KEY=$(readlink -f "$2"); DEB=$(readlink -f "$3"); ANDROID=$(readlink -f "$4")
UPSTREAM=$(cd "$(dirname "$0")" && pwd)/build-arch.sh
HERE=$PWD
[ ! -e "$HERE/arch.img" ] || { echo "arch.img exists here, stopping"; exit 1; }
KVER=5.15.104-nothing-pacman
[ "$(id -u)" = 0 ] || { echo "run under unshare -r --map-auto"; exit 1; }

W=$(mktemp -d "$HERE/work.XXXX"); chmod 755 "$W"
MNT=$W/root; SRC=$W/src
mkdir -m 755 "$MNT" "$SRC" "$W/deb"
cp "$KEY" "$SRC/key.pub"

echo "extracting Arch"
tar --numeric-owner -xpzf "$TARBALL" -C "$MNT"

echo "preparing"
(cd "$W/deb" && ar x "$DEB" && tar -xf data.tar.* ./lib/modules)

steps=$(awk '/^# --- what the Halium initramfs/{p=1}
             /^# --- one boot only/{p=0}
             /^# --- reboot back by itself/{p=1}
             /^echo "== checks"/{p=0}
             p' "$UPSTREAM")
steps=${steps//'cp /var/lib/lxc/android/android-rootfs.img'/'cp "$ANDROID"'}
steps=${steps//'cp -a "/lib/modules/$KVER"'/'cp -a "$W/deb/lib/modules/$KVER"'}
steps=${steps//'oneshot-boot.service:sysinit.target '/}
eval "$steps"
chown -R 0:0 "$MNT/usr/lib/modules/$KVER" "$MNT/var/lib/lxc"

echo "making the file system"
truncate -s 8G "$HERE/arch.img"
mkfs.ext4 -q -F -L arch -O '^orphan_file,^metadata_csum_seed' -d "$MNT" "$HERE/arch.img"
echo "built $HERE/arch.img from $W"
