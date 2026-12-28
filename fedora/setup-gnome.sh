#!/bin/sh
# Run as root on the Fedora phone, after setup-gpu.sh, while the "fedora" user is signed in.
set -eu
D=$(cd "$(dirname "$0")" && pwd)
dnf -y ${PROXY:+--setopt=proxy=$PROXY} --setopt=install_weak_deps=False install \
    gnome-shell gnome-session-wayland-session gnome-settings-daemon gnome-control-center nautilus ptyxis
# gnome-shell is a systemd user service: give it the GPU library there.
mkdir -p '/etc/systemd/user/org.gnome.Shell@.service.d'
printf '[Service]\nEnvironment=LD_LIBRARY_PATH=/opt/n2a-mali LD_PRELOAD=/opt/n2a-mali/libgbm-shim.so\n' > '/etc/systemd/user/org.gnome.Shell@.service.d/10-n2a-mali.conf'
# The battery reads -1 here. upower takes that as empty and powers the phone off.
# Set this before GNOME first starts.
C=/etc/UPower/UPower.conf
sed -i 's/^CriticalPowerAction=.*/CriticalPowerAction=Ignore/; s/^#\?AllowRiskyCriticalPowerAction=.*/AllowRiskyCriticalPowerAction=true/' $C
grep -q '^AllowRiskyCriticalPowerAction=true' $C || sed -i '/^CriticalPowerAction=/i AllowRiskyCriticalPowerAction=true' $C
# mutter only accepts a graphical logind session; greetd's is "tty" unless told.
mkdir -p /etc/systemd/system/greetd.service.d
printf '[Service]\nEnvironment=XDG_SESSION_TYPE=wayland\n' > /etc/systemd/system/greetd.service.d/10-n2a-session-type.conf
systemctl daemon-reload
# The user has no password: never lock. Keep the screen on and the on-screen keyboard available.
runuser -u fedora -- env HOME=/home/fedora XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus sh -ec '
  gsettings set org.gnome.desktop.screensaver lock-enabled false
  gsettings set org.gnome.desktop.session idle-delay 0
  gsettings set org.gnome.desktop.a11y.applications screen-keyboard-enabled true
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark
  gsettings set org.gnome.desktop.background picture-uri file:///usr/share/backgrounds/nothing-2a-sway.jpg
  gsettings set org.gnome.desktop.background picture-uri-dark file:///usr/share/backgrounds/nothing-2a-sway.jpg'
install -m 755 "$D/n2a-gnome" /usr/local/bin/n2a-gnome
touch /home/fedora/use-gnome; chown fedora: /home/fedora/use-gnome
echo "done; restart the phone. Remove /home/fedora/use-gnome to go back to Wayfire."
