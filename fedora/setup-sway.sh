#!/bin/sh
# Run as root on the booted Fedora system. The look and helpers come from ../arch/sway.
#   sh setup-sway.sh ./sway ./wvkbd-mobintl        (PROXY=socks5h://127.0.0.1:1080 to share internet)
# wvkbd is not packaged; build it on an aarch64 computer:
#   git clone -b v0.21.1 https://github.com/jjsullivan5196/wvkbd && make -C wvkbd
# Signs in as "fedora", without a password, at every start.
set -eu
[ $# = 2 ] || { echo "usage: $0 SWAY_DIR WVKBD_BINARY"; exit 2; }
U=fedora; D=$(cd "$(dirname "$0")" && pwd); SRC=$1; KBD=$2
dnf -y ${PROXY:+--setopt=proxy=$PROXY} --setopt=install_weak_deps=False install \
    sway swaybg waybar wofi foot thunar grim papirus-icon-theme-dark wob python3 python3-gobject gtk-layer-shell \
    greetd systemd-pam fontconfig dejavu-sans-fonts dejavu-sans-mono-fonts mesa-dri-drivers mesa-libEGL
id $U >/dev/null 2>&1 || useradd -m -s /bin/bash $U
usermod -aG video,render,input $U
H=$(getent passwd $U | cut -d: -f6)
install -D -m 644 "$SRC/wallpaper.jpg" /usr/share/backgrounds/nothing-2a-sway.jpg
put() { install -D -m "$1" "$SRC/$2" "$H/$3"; }
put 644 config      .config/sway/config
put 644 waybar.json .config/waybar/config
put 644 waybar.css  .config/waybar/style.css
put 644 wofi.conf   .config/wofi/config
put 644 wofi.css    .config/wofi/style.css
put 644 foot.ini    .config/foot/foot.ini
put 644 wob.ini     .config/wob/wob.ini
put 644 gtk.css     .config/gtk-3.0/gtk.css
put 755 volume      .local/bin/volume
install -m 755 "$SRC/panel.py" /usr/local/bin/n2a-panel
install -m 755 "$SRC/apps.py" /usr/local/bin/n2a-apps
for f in "$SRC"/fonts/*; do install -D -m 644 "$f" "/usr/local/share/fonts/comfortaa/${f##*/}"; done
install -m 755 "$KBD" /usr/local/bin/wvkbd-mobintl
cat > "$H/.local/bin/toggle-keyboard" <<'T'
#!/bin/sh
# wvkbd shows or hides on this signal
pkill -RTMIN -x wvkbd-mobintl
T
chmod 755 "$H/.local/bin/toggle-keyboard"
sed -i 's/@ICONS@/Papirus-Dark/; s/X-Steel-violet-teal-cyan-three-runefrost-full/Adwaita/' "$H/.config/sway/config"
sed -i 's/^exec env GTK_THEME=Adwaita:dark squeekboard$/exec wvkbd-mobintl --hidden -H 320 --bg 0c0e12 --fg 181c23 --fg-sp 385c84 --press 7991b4 --text bee3ff/' "$H/.config/sway/config"
sed -i 's/"on-click": "dolphin"/"on-click": "thunar"/' "$H/.config/waybar/config"
chown -R $U: "$H"
cat > /etc/udev/rules.d/90-n2a-backlight.rules <<'RULE'
ACTION=="add", SUBSYSTEM=="leds", KERNEL=="lcd-backlight", RUN+="/usr/bin/chgrp video /sys%p/brightness", RUN+="/usr/bin/chmod g+w /sys%p/brightness"
RULE
echo focaltech_touch > /etc/modules-load.d/n2a-touch.conf
install -m 755 "$D/n2a-sway" /usr/local/bin/n2a-sway
install -m 755 "$D/n2a-session" /usr/local/bin/n2a-session
mkdir -p /etc/greetd
cat > /etc/greetd/config.toml <<C
[terminal]
vt = 1
[default_session]
command = "agreety --cmd /bin/sh"
user = "greetd"
[initial_session]
command = "/usr/local/bin/n2a-session"
user = "$U"
C
systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
systemctl enable greetd
systemctl set-default graphical.target
echo "done; restart the phone"
