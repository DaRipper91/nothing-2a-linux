#!/bin/sh
# Run as root inside the booted Arch system, with internet. Installs KDE Plasma and
# SDDM. STATUS: these settings gave a working Plasma desktop on the test phone, applied
# mostly by hand; this file has not been run start to finish (see README.md).
# Usage: setup-kde.sh USERNAME          password login (no on-screen keyboard yet)
#        AUTOLOGIN=1 setup-kde.sh USERNAME    anyone holding the phone gets in
#        TZ_NAME=Europe/Paris setup-kde.sh USERNAME   also set the time zone (else UTC)
set -eu
USERNAME=${1:?usage: setup-kde.sh USERNAME}
# Checked first, so that a misspelt zone does not stop the script half way.
[ -z "${TZ_NAME:-}" ] || [ -f "/usr/share/zoneinfo/$TZ_NAME" ] ||
    { echo "no such time zone: $TZ_NAME" >&2; exit 1; }

# The 5.15 kernel has no Landlock, which pacman's download sandbox wants.
grep -q '^DisableSandbox' /etc/pacman.conf || sed -i '/^\[options\]/a DisableSandbox' /etc/pacman.conf
pacman-key --init
pacman-key --populate archlinuxarm
pacman -Syu --noconfirm --needed plasma-desktop plasma-workspace sddm sddm-kcm kscreen powerdevil \
    konsole dolphin kate systemsettings breeze xdg-desktop-portal-kde plasma-keyboard \
    plasma-pa qt6-virtualkeyboard sudo
locale-gen
[ -z "${TZ_NAME:-}" ] || ln -sf "/usr/share/zoneinfo/$TZ_NAME" /etc/localtime

id "$USERNAME" >/dev/null 2>&1 || useradd -m -G wheel -s /bin/bash "$USERNAME"
# Without these, KWin was refused /dev/dri/card0.
usermod -aG video,render,input "$USERNAME"
usermod -aG video,render,input sddm
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/10-wheel
chmod 440 /etc/sudoers.d/10-wheel

mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/10-wayland.conf <<'C'
[General]
DisplayServer=wayland
GreeterEnvironment=QT_WAYLAND_SHELL_INTEGRATION=layer-shell,QT_SCALE_FACTOR=2
InputMethod=

[Wayland]
CompositorCommand=kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1 --inputmethod plasma-keyboard

[Theme]
Current=breeze
C

# The battery percentage reads -1, which upower takes as empty: it powered the phone
# off about 40 seconds after the desktop started. It now takes no action, so a battery
# that really runs flat gets no clean shutdown.
mkdir -p /etc/UPower/UPower.conf.d
cat > /etc/UPower/UPower.conf.d/90-n2a-battery.conf <<'C'
[UPower]
AllowRiskyCriticalPowerAction=true
CriticalPowerAction=Ignore
C

# The touch driver only matches a device-tree name, and SPI devices are auto-loaded
# by another kind of name (spi:fts), so it has to be asked for.
echo focaltech_touch > /etc/modules-load.d/n2a-touch.conf

# The on-screen keyboard does not appear on the login screen, so without a USB
# keyboard the only way in by touch is auto-login.
if [ "${AUTOLOGIN:-0}" = 1 ]; then
    printf '[Autologin]\nUser=%s\nSession=plasma.desktop\nRelogin=true\n' "$USERNAME" > /etc/sddm.conf.d/20-autologin.conf
fi

systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
echo "Now set a password:  passwd $USERNAME"

# Without this option the desktop crashes the kernel (make-vendor-boot.py adds it).
if grep -qw 'video=Writeback-1:d' /proc/cmdline; then
    systemctl enable sddm
else
    echo "SDDM NOT enabled: the kernel was started without video=Writeback-1:d." >&2
    echo "Starting it would crash the kernel. See README.md." >&2
    exit 1
fi
