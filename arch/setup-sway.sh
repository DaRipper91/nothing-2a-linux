#!/bin/sh
# Run as root inside the booted Arch system, with internet, after setup-kde.sh. Adds a
# touch-first Sway desktop, drawn on the CPU until setup-gpu.sh is run.
# Usage: setup-sway.sh USERNAME            installs; choose Sway yourself
#        AUTOLOGIN=1 setup-sway.sh USERNAME   sign in to Sway at start, no password
set -eu
USERNAME=${1:?usage: setup-sway.sh USERNAME}
SRC=$(cd "$(dirname "$0")" && pwd)/sway
[ -d "$SRC" ] || { echo "copy the sway folder next to this script" >&2; exit 1; }
HOMEDIR=$(getent passwd "$USERNAME" | cut -d: -f6)
[ -n "$HOMEDIR" ] || { echo "no such user: $USERNAME (run setup-kde.sh first)" >&2; exit 1; }

pacman -S --noconfirm --needed sway swaybg waybar wofi squeekboard foot papirus-icon-theme wob ttf-nerd-fonts-symbols python-gobject gtk-layer-shell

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
install -m 755 "$SRC/panel.py" /usr/local/bin/n2a-panel
install -m 755 "$SRC/apps.py" /usr/local/bin/n2a-apps
# The panel's brightness slider writes the backlight as your user, through the video group.
cat > /etc/udev/rules.d/90-n2a-backlight.rules <<'RULE'
ACTION=="add", SUBSYSTEM=="leds", KERNEL=="lcd-backlight", RUN+="/usr/bin/chgrp video /sys%p/brightness", RUN+="/usr/bin/chmod g+w /sys%p/brightness"
RULE
usermod -aG video "$USERNAME"
put 644 wob.ini         .config/wob/wob.ini
GTKCSS="$HOMEDIR/.config/gtk-3.0/gtk.css"
# Keep a copy of styling that was there before.
[ ! -f "$GTKCSS" ] || cmp -s "$SRC/gtk.css" "$GTKCSS" || cp -n "$GTKCSS" "$GTKCSS.before-n2a"
put 644 gtk.css         .config/gtk-3.0/gtk.css
# Comfortaa (SIL Open Font License, fonts/OFL.txt) is not in the Arch repositories.
for f in "$SRC"/fonts/*; do
    install -D -m 644 "$f" "/usr/local/share/fonts/comfortaa/${f##*/}"
done
fc-cache -f >/dev/null
chown -R "$USERNAME:" "$HOMEDIR/.config" "$HOMEDIR/.local"

# The author's icon theme if it is installed, otherwise Papirus.
ICONS=Papirus-Dark
[ -d "$HOMEDIR/.local/share/icons/Niflheim-Dusk" ] && ICONS=Niflheim-Dusk
sed -i "s/@ICONS@/$ICONS/" "$HOMEDIR/.config/sway/config"
# Likewise the cursor: keep the author's if it is installed.
CURSOR=X-Steel-violet-teal-cyan-three-runefrost-full
[ -d "$HOMEDIR/.local/share/icons/$CURSOR" ] ||
    sed -i "s/$CURSOR/breeze_cursors/" "$HOMEDIR/.config/sway/config"

# wlroots draws with pixman on the CPU (setup-gpu.sh adds the GPU), then Qt and locale settings.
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
