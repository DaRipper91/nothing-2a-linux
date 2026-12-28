#!/bin/sh
# Run as root on the Fedora phone, after setup-sway.sh and setup-gpu.sh: Wayfire with a desktop cube.
set -eu
D=$(cd "$(dirname "$0")" && pwd); H=/home/fedora
dnf -y ${PROXY:+--setopt=proxy=$PROXY} --setopt=install_weak_deps=False install wayfire wlrctl
install -D -o fedora -g fedora -m 644 "$D/wayfire.ini" $H/.config/wayfire.ini
install -d -o fedora -g fedora $H/.config/n2a-wayfire
install -m 755 "$D/n2a-cube" /usr/local/bin/n2a-cube
python3 "$D/wayfire-dock.py" $H/.config/waybar/config $H/.config/n2a-wayfire/waybar.json $H/.config/waybar/style.css
chown fedora: $H/.config/n2a-wayfire/waybar.json
echo "done; restart the phone"
