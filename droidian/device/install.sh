#!/bin/sh
# Runs ON THE PHONE as root, from the folder 55-device-fixes.sh copied over.
set -e
here=$(cd "$(dirname "$0")" && pwd)
V=$(uname -r)
# Driver blocklists first, saved to storage before any module or module index is in place. A crash
# once left these files empty beside a complete index; the next boot then loaded the audio drivers
# that are meant to stay off.
mkdir -p /etc/modprobe.d
cp "$here"/sparse/etc/modprobe.d/*.conf /etc/modprobe.d/
for f in "$here"/wifi-bt/*.ko; do
  [ ! -f "$f" ] || echo "blacklist $(basename "$f" .ko)"
done > /etc/modprobe.d/pacman-wifi.conf
sync
if [ -d "$here/modules/$V" ]; then mkdir -p /usr/lib/modules && cp -r "$here/modules/$V" /usr/lib/modules/; fi
# Sound needs an audio module rebuilt by 34-build-audio.sh. pacman-sound.sh loads the drivers only
# while the installed file matches this checksum.
dsp=/usr/lib/modules/$V/kernel/sound/soc/mediatek/audio_dsp/snd-soc-audiodsp-common.ko
sound=/etc/pacman-sound.enabled
rm -f "$sound" /var/lib/pacman-sound.loading
if [ -f "$here/audio/snd-soc-audiodsp-common.ko" ] && [ -f "$dsp" ]; then
  cp "$here/audio/snd-soc-audiodsp-common.ko" "$dsp"
  sha256sum "$dsp" > "$sound"
fi
if [ -d "$here/mali" ]; then mkdir -p "/usr/lib/modules/$V/extra" && cp "$here"/mali/*.ko "/usr/lib/modules/$V/extra/"; fi
# Wi-Fi and Bluetooth are not in the kernel package; pacman-wifi.service loads them.
if [ -d "$here/wifi-bt" ]; then
  mkdir -p "/usr/lib/modules/$V/extra"
  cp "$here"/wifi-bt/*.ko "/usr/lib/modules/$V/extra/"
fi
(cd "$here/sparse" && tar -cf - .) | tar -C / --no-same-owner --no-overwrite-dir -xf -
chmod 755 /usr/local/sbin/pacman-modules.sh
sync
sed 's/\.ko$//' /android/vendor_dlkm/lib/modules/modules.load > /etc/pacman-modules.list
depmod "$V"
# Takes up the settings defaults in sparse/ (see zz_pacman.gschema.override).
glib-compile-schemas /usr/share/glib-2.0/schemas
# The setup wizard's time zone page is wider than the screen and hides its Next button (seen on every
# flash). Skip it; the time zone can be set in Settings. A package update may restore the original file,
# so this runs again whenever the fixes are installed.
vc=/etc/gnome-initial-setup/vendor.conf
if [ -f "$vc" ] && ! grep -q '^skip=.*timezone' "$vc"; then
  if grep -q '^skip=' "$vc"; then
    sed -i '/^skip=/{s/;*$//;s/$/;timezone/}' "$vc"
  elif grep -q '^\[pages\]' "$vc"; then
    sed -i 's/^\[pages\]$/[pages]\nskip=timezone/' "$vc"
  else
    printf '[pages]\nskip=timezone\n' >> "$vc"
  fi
fi
# Services that fail on this kernel and vendor image, so they do not show up as failed:
# - lxc-net needs IPv6 NAT, which this kernel does not have (CONFIG_IP6_NF_NAT is not set).
# - droidian-fpd waits for a HIDL fingerprint service; the vendor image only has the AIDL one.
# - iio-sensor-proxy cannot reach the sensors HAL through sensorfw and crashes.
# - bluebinder restarts in a loop (about 2000 restarts in 10 h seen) unless replaced, see below.
# - ofono fails; calls and mobile data are not part of the beta. Masked: no calls, texts or mobile data.
# The file normally has neither setting (lxc-net then defaults both to true), so drop and append.
if [ -f /etc/default/lxc-net ]; then
  sed -i '/^LXC_IPV6_ENABLE=/d; /^LXC_IPV6_NAT=/d' /etc/default/lxc-net
  [ -z "$(tail -c1 /etc/default/lxc-net)" ] || echo >> /etc/default/lxc-net
  printf 'LXC_IPV6_ENABLE="false"\nLXC_IPV6_NAT="false"\n' >> /etc/default/lxc-net
fi
for unit in droidian-fpd.service iio-sensor-proxy.service bluebinder.service ofono.service; do
  ln -sf /dev/null "/etc/systemd/system/$unit"
done
# Bluetooth needs a bluebinder rebuilt by 36-build-bluebinder.sh; with it the unit is unmasked again.
# A failure here must not stop the first start.
if [ -f "$here/bluetooth/bluebinder" ]; then
  python3 -I "$here/bluetooth/bluetooth.py" "$here/bluetooth/bluebinder" --no-start ||
    echo "Bluetooth was not set up" >&2
fi
# Camera app: start it through pacman-camera, or video recording fails.
cam=/usr/share/applications/droidian-camera.desktop
if [ -f "$cam" ]; then
  chmod 755 /usr/local/bin/pacman-camera
  mkdir -p /usr/local/share/applications
  sed 's|^Exec=[^ ]*droidian-camera|Exec=/usr/local/bin/pacman-camera|; s|^DBusActivatable=true|DBusActivatable=false|' \
    "$cam" > /usr/local/share/applications/droidian-camera.desktop
fi
# Without a sound card the real microphone never delivers and a recording stalls, so a silent one is
# loaded too. It is the default only when this install has no sound.
pa=/etc/pulse/default.pa
if [ -f "$pa" ]; then
  grep -q 'source_name=silent_mic' "$pa" ||
    printf '\n.nofail\nload-module module-null-source source_name=silent_mic\n.fail\n' >> "$pa"
  sed -i '/^set-default-source silent_mic$/d' "$pa"
  [ -f "$sound" ] || sed -i '/^load-module module-null-source source_name=silent_mic$/a set-default-source silent_mic' "$pa"
fi
systemctl daemon-reload
chmod 755 /usr/local/sbin/pacman-wifi.sh /usr/local/sbin/pacman-backlight.sh /usr/local/sbin/pacman-sound.sh
systemctl enable android-odm.mount pacman-modules.service pacman-wifi.service pacman-backlight.service pacman-sound.service
sync
echo "installed for kernel $V; reboot the phone"
