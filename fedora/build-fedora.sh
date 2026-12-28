#!/bin/bash
# Build fedora.img on an aarch64 Fedora computer, without root. Run from an empty-ish folder:
#   unshare -r --map-auto -m bash build-fedora.sh KEY.pub KERNEL.deb ANDROID-ROOTFS.img
# Start-up steps follow ../arch/build-arch.sh. The image restarts itself after ten minutes
# unless /run/keep exists; turn that off with: systemctl disable --now deadman.timer
set -euo pipefail
KEY=$(readlink -f "$1"); DEB=$(readlink -f "$2"); ANDROID=$(readlink -f "$3")
HERE=$PWD; REL=45; KVER=5.15.104-nothing-pacman
[ "$(id -u)" = 0 ] || { echo "run under unshare -r --map-auto -m"; exit 1; }
[ ! -e "$HERE/fedora.img" ] || { echo "fedora.img exists, stopping"; exit 1; }
W=$(mktemp -d "$HERE/work.XXXX"); chmod 755 "$W"; MNT=$W/root
mkdir -m 755 "$MNT" "$W/deb"; mkdir -p "$HERE/cache"
D=(dnf -y --installroot="$MNT" --releasever=$REL --use-host-config
   --repo=fedora --repo=updates --setopt=install_weak_deps=False
   --setopt=cachedir="$HERE/cache" --setopt=system_cachedir="$HERE/cache" --setopt=logdir="$W/log" install)
# the folder layout first, so /dev and friends can be set up before anything is mounted on them
"${D[@]}" filesystem setup
mount --rbind /dev "$MNT/dev"; mount --rbind /proc "$MNT/proc"; mount --rbind /sys "$MNT/sys"
"${D[@]}" fedora-release-common fedora-repos bash coreutils systemd systemd-udev systemd-networkd \
    openssh-server openssh-clients dnf5 sudo passwd shadow-utils kmod iproute iputils \
    util-linux procps-ng e2fsprogs less nano glibc-langpack-en dbus-broker diffutils

umount -l "$MNT/dev" "$MNT/proc" "$MNT/sys"

# what the Halium initramfs expects
touch "$MNT/etc/fstab"   # the startup stage bind-mounts over it and stops without it
touch "$MNT/.writable_image"
mkdir -p "$MNT/etc/system-image" "$MNT/var/lib/lxc/android/rootfs" "$MNT/userdata" "$MNT/android"
: > "$MNT/etc/system-image/writable-paths"
cp "$ANDROID" "$MNT/var/lib/lxc/android/android-rootfs.img"
ln -sf /dev/null "$MNT/etc/systemd/system/systemd-remount-fs.service"
ln -sf /dev/null "$MNT/etc/systemd/system/systemd-firstboot.service"
echo SELINUX=disabled > "$W/selinux"; mkdir -p "$MNT/etc/selinux"; cp "$W/selinux" "$MNT/etc/selinux/config"

# modules of the Nothing kernel
(cd "$W/deb" && ar x "$DEB" && tar -xf data.tar.* ./lib/modules)
mkdir -p "$MNT/usr/lib/modules"; cp -a "$W/deb/lib/modules/$KVER" "$MNT/usr/lib/modules/"
chown -R 0:0 "$MNT/usr/lib/modules/$KVER" "$MNT/var/lib/lxc"

# restart by itself after ten minutes unless /run/keep exists
cat > "$MNT/etc/systemd/system/deadman.service" <<'EOF'
[Unit]
Description=Reboot unless /run/keep exists
ConditionPathExists=!/run/keep
[Service]
Type=oneshot
ExecStart=/usr/bin/systemctl reboot
EOF
cat > "$MNT/etc/systemd/system/deadman.timer" <<'EOF'
[Unit]
Description=Ten minute fallback
[Timer]
OnBootSec=10min
AccuracySec=10s
[Install]
WantedBy=timers.target
EOF

# USB network, same address as Arch
cat > "$MNT/usr/local/sbin/usb-net" <<'EOF'
#!/bin/sh
set -eu
modprobe libcomposite 2>/dev/null || true
modprobe mtk_usb_f_rndis 2>/dev/null || modprobe usb_f_rndis 2>/dev/null || true
mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
G=/sys/kernel/config/usb_gadget/g1
mkdir -p $G/strings/0x409 $G/configs/c.1/strings/0x409 $G/functions/rndis.usb0
echo 0x1209 > $G/idVendor
echo 0x0004 > $G/idProduct
echo fedorapacman > $G/strings/0x409/serialnumber
echo "Fedora" > $G/strings/0x409/manufacturer
echo "Nothing Phone (2a)" > $G/strings/0x409/product
echo rndis > $G/configs/c.1/strings/0x409/configuration
[ -e $G/configs/c.1/rndis.usb0 ] || ln -s $G/functions/rndis.usb0 $G/configs/c.1/
i=0
while [ $i -lt 30 ] && [ -z "$(ls /sys/class/udc)" ]; do sleep 1; i=$((i+1)); done
[ -n "$(cat $G/UDC)" ] || ls /sys/class/udc | head -n1 > $G/UDC
EOF
chmod 755 "$MNT/usr/local/sbin/usb-net"
cat > "$MNT/etc/systemd/system/usb-net.service" <<'EOF'
[Unit]
Description=USB network gadget
After=systemd-modules-load.service
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/usb-net
[Install]
WantedBy=multi-user.target
EOF
cat > "$MNT/etc/systemd/network/05-usb.network" <<'EOF'
[Match]
Name=usb0 rndis0
[Network]
Address=10.15.19.82/24
DHCPServer=yes
ConfigureWithoutCarrier=yes
[DHCPServer]
EmitRouter=no
EmitDNS=no
EOF

# login: SSH key only, root password locked
mkdir -p "$MNT/root/.ssh"; cp "$KEY" "$MNT/root/.ssh/authorized_keys"
chmod 700 "$MNT/root/.ssh"; chmod 600 "$MNT/root/.ssh/authorized_keys"
usermod -R "$MNT" -p '!' root
mkdir -p "$MNT/etc/ssh/sshd_config.d" "$MNT/etc/systemd/logind.conf.d" "$MNT/var/log/journal"
printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' > "$MNT/etc/ssh/sshd_config.d/10-keys-only.conf"
printf '[Login]\nHandlePowerKey=ignore\nHandlePowerKeyLongPress=poweroff\n' > "$MNT/etc/systemd/logind.conf.d/10-phone.conf"
echo 'LANG=en_US.UTF-8' > "$MNT/etc/locale.conf"
echo pacman-fedora > "$MNT/etc/hostname"
tr -d - < /proc/sys/kernel/random/uuid > "$MNT/etc/machine-id"
echo 'excludepkgs=kernel*' >> "$MNT/etc/dnf/dnf.conf"
systemctl --root="$MNT" enable deadman.timer usb-net.service systemd-networkd.service sshd.service

truncate -s 8G "$HERE/fedora.img"
mkfs.ext4 -q -F -L fedora -O '^orphan_file,^metadata_csum_seed' -d "$MNT" "$HERE/fedora.img"
echo "== checks"; ls -l "$MNT/usr/sbin/init"; grep '^root:' "$MNT/etc/shadow" | cut -c1-8; du -sh "$MNT" "$HERE/fedora.img"
echo "built $HERE/fedora.img from $W"
