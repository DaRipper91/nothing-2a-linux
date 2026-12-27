#!/bin/sh
# Run as root inside the booted Arch system. Makes the battery percentage work by running
# Android's fuel gauge service at every start. Without it the percentage reads -1.
# Usage: setup-battery.sh
set -eu
[ -f /var/lib/lxc/android/android-rootfs.img ] || { echo "no Android system image in this install" >&2; exit 1; }
[ -x /android/vendor/bin/fuelgauged ] || { echo "no /android/vendor/bin/fuelgauged" >&2; exit 1; }

cat > /usr/local/sbin/n2a-battery <<'RUN'
#!/bin/sh
# fuelgauged is an Android program: run it inside the Android system image, with this phone's
# vendor partition. The mounts live in a private namespace and go away when it exits.
set -e
[ "${1:-}" = inside ] || exec unshare --mount --propagation private "$0" inside
R=/run/n2a-fg
mkdir -p $R
mount -o ro,loop /var/lib/lxc/android/android-rootfs.img $R
mount --rbind $R/system/apex $R/apex
mount --bind /android/vendor $R/vendor
mount --rbind /dev $R/dev
mount --rbind /sys $R/sys
mount -t proc proc $R/proc
mount -t tmpfs tmpfs $R/linkerconfig
mount -t tmpfs tmpfs $R/mnt
mkdir -p $R/mnt/vendor/nvcfg
# Saved battery history, read-only: nothing on the phone is written.
mount -o ro,noload /dev/disk/by-partlabel/nvcfg $R/mnt/vendor/nvcfg
exec chroot $R /vendor/bin/fuelgauged
RUN
chmod 755 /usr/local/sbin/n2a-battery

cat > /etc/systemd/system/n2a-battery.service <<'UNIT'
[Unit]
Description=Nothing Phone (2a) battery fuel gauge
After=local-fs.target
StartLimitBurst=3
StartLimitIntervalSec=300

[Service]
ExecStart=/usr/local/sbin/n2a-battery
# Its log repeats every few seconds.
StandardOutput=null
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable n2a-battery.service
echo "Done. Restart, then check: cat /sys/class/power_supply/battery/capacity"
