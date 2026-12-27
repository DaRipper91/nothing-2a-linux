#!/bin/sh
# Run as root inside the booted Arch system, with internet, after setup-kde.sh. Adds a
# touch-first Sway desktop drawn entirely on the CPU. STATUS: these settings ran on the
# test phone, applied by hand; this file has not been run (see README.md).
# Usage: setup-sway.sh USERNAME            installs; choose Sway yourself
#        AUTOLOGIN=1 setup-sway.sh USERNAME   sign in to Sway at start, no password
set -eu
USERNAME=${1:?usage: setup-sway.sh USERNAME}
SRC=$(cd "$(dirname "$0")" && pwd)/sway
[ -d "$SRC" ] || { echo "copy the sway folder next to this script" >&2; exit 1; }
HOMEDIR=$(getent passwd "$USERNAME" | cut -d: -f6)
[ -n "$HOMEDIR" ] || { echo "no such user: $USERNAME (run setup-kde.sh first)" >&2; exit 1; }

pacman -S --noconfirm --needed sway swaybg waybar wofi squeekboard foot papirus-icon-theme wob

install -D -m 644 "$SRC/wallpaper.jpg" /usr/share/backgrounds/nothing-2a-sway.jpg
put() { install -D -o "$USERNAME" -g "$USERNAME" -m "$1" "$SRC/$2" "$HOMEDIR/$3"; }
put 644 config      .config/sway/config
put 644 waybar.json .config/waybar/config
put 644 waybar.css  .config/waybar/style.css
put 644 wofi.conf   .config/wofi/config
put 644 wofi.css    .config/wofi/style.css
put 644 foot.ini    .config/foot/foot.ini
put 755 toggle-keyboard .local/bin/toggle-keyboard
put 755 volume          .local/bin/volume
put 644 wob.ini         .config/wob/wob.ini
chown -R "$USERNAME:" "$HOMEDIR/.config" "$HOMEDIR/.local"

# The author's icon theme if it is installed, otherwise Papirus.
ICONS=Papirus-Dark
[ -d "$HOMEDIR/.local/share/icons/Niflheim-Dusk" ] && ICONS=Niflheim-Dusk
sed -i "s/@ICONS@/$ICONS/" "$HOMEDIR/.config/sway/config"

# No usable GPU: wlroots draws with pixman. The other two are for Qt apps and fonts.
for v in WLR_RENDERER=pixman WLR_DRM_DEVICES=/dev/dri/card0 WLR_NO_HARDWARE_CURSORS=1 \
         QT_QPA_PLATFORMTHEME=kde LANG=en_US.UTF-8; do
    grep -q "^${v%%=*}=" /etc/environment || echo "$v" >> /etc/environment
done

if [ "${AUTOLOGIN:-0}" = 1 ]; then
    mkdir -p /etc/sddm.conf.d
    printf '[Autologin]\nUser=%s\nSession=sway.desktop\n' "$USERNAME" > /etc/sddm.conf.d/20-autologin.conf
fi
echo "Done. To switch now: systemctl stop sddm; sleep 15; systemctl start sddm"
echo "(a plain restart leaves the display busy and Sway fails to start)"
