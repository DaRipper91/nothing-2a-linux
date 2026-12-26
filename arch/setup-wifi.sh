#!/bin/sh
# Run as root inside the booted Arch system, with internet. Loads Wi-Fi at every start and
# installs NetworkManager for wlan0 only.
# Usage: setup-wifi.sh DRIVER_DIR      DRIVER_DIR = a copy of common/drivers/wifi-bt
set -eu
SRC=${1:?usage: setup-wifi.sh DRIVER_DIR}
MODS="conninfra connfem wmt_chrdev_wifi_connac2 wlan_drv_gen4m_6886 bt_drv_6886"
for m in $MODS; do
    [ -f "$SRC/$m.ko" ] || { echo "missing $SRC/$m.ko" >&2; exit 1; }
done

pacman -S --noconfirm --needed networkmanager wpa_supplicant iw
if pacman -Qq plasma-desktop >/dev/null 2>&1; then
    pacman -S --noconfirm --needed plasma-nm
fi

# Not under /usr/lib/modules: udev must not load these by itself.
install -d /usr/local/lib/n2a-wifi
for m in $MODS; do install -m 644 "$SRC/$m.ko" /usr/local/lib/n2a-wifi/; done
# The kernel command line points firmware loading at /vendor/firmware.
[ -e /vendor ] || ln -s /android/vendor /vendor

cat > /usr/local/sbin/n2a-wifi <<'LOADER'
#!/bin/sh
# Wi-Fi and Bluetooth drivers. The radio only calibrates once both have registered, and only
# after it has this phone's NVRAM data, which Android's services normally hand over.
FLAG=/var/lib/n2a-wifi.loading
MODS="conninfra connfem wmt_chrdev_wifi_connac2 wlan_drv_gen4m_6886 bt_drv_6886"
NV=/run/n2a-nvdata
[ -d /sys/module/wlan_drv_gen4m_6886 ] && { echo "already loaded"; exit 0; }
# Crash guard: if the last attempt never finished, leave the radio off so the phone still boots.
if [ -e "$FLAG" ]; then echo "radio drivers crashed last boot; not loading (remove $FLAG to retry)"; exit 0; fi
umask 077
trap 'rm -f /run/n2a-nv.blob; umount "$NV" 2>/dev/null; rm -f "$FLAG"; sync' EXIT
touch "$FLAG"; sync
for m in mddp btif_drv cfg80211; do modprobe "$m" || { echo "FAILED: $m"; exit 1; }; done
for m in $MODS; do insmod "/usr/local/lib/n2a-wifi/$m.ko" || { echo "FAILED: $m"; exit 1; }; sleep 2; done
sleep 15
[ -c /dev/wmtWifi ] || { echo "no /dev/wmtWifi"; exit 1; }
# Read-only, and nothing from it is kept.
mkdir -p "$NV"
mount -o ro,noload /dev/disk/by-partlabel/nvdata "$NV" || { echo "cannot mount nvdata"; exit 1; }
[ "$(stat -c %s "$NV/APCFG/APRDEB/WIFI")" -ge 6144 ] || { echo "unexpected NVRAM size"; exit 1; }
# One write: a 12-byte header, then 6144 bytes. The file's last 2 bytes are Android's checksum.
{ printf 'WR-BUF:NVRAM'; head -c 6144 "$NV/APCFG/APRDEB/WIFI"; } > /run/n2a-nv.blob
dd if=/run/n2a-nv.blob of=/dev/wmtWifi bs=8192 count=1 status=none || { echo "NVRAM write failed"; exit 1; }
sleep 2
echo 1 > /dev/wmtWifi || { echo "radio power-on failed"; exit 1; }
LOADER
chmod 755 /usr/local/sbin/n2a-wifi

cat > /etc/systemd/system/n2a-wifi.service <<'UNIT'
[Unit]
Description=Nothing Phone (2a) Wi-Fi and Bluetooth drivers
After=local-fs.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/n2a-wifi
TimeoutStartSec=120

[Install]
WantedBy=multi-user.target
UNIT

# systemd-networkd already runs the USB link; NetworkManager gets wlan0 and nothing else.
mkdir -p /etc/NetworkManager/conf.d
printf '[keyfile]\nunmanaged-devices=*,except:interface-name:wlan0\n' > /etc/NetworkManager/conf.d/90-n2a-wlan-only.conf

systemctl daemon-reload
systemctl enable n2a-wifi.service NetworkManager.service
# NetworkManager-wait-online would hold up the start while no network is joined.
systemctl disable NetworkManager-wait-online.service 2>/dev/null || true
echo "Done. Restart, then join a network with: nmtui"
