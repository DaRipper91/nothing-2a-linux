#!/bin/bash
# Experiment, not yet run on a phone: does Hyprland start on the vendor kernel, drawing on the CPU?
#
# Runs ON THE PHONE, under Droidian, as root. Arch Linux ARM is unpacked into a folder on
# /userdata and used with chroot. No partition is written, Droidian's image is not renamed,
# and a restart brings Droidian's screen back.
#
#   sudo bash hyprland-test.sh setup ArchLinuxARM-aarch64-latest.tar.gz    (needs internet)
#   sudo bash hyprland-test.sh run                                        (takes the screen)
#
# Both are dry runs unless DRY_RUN=0. Check the tarball's .sig before "setup".
# "run" restarts the phone when it ends, or after RESTART_MIN minutes.
set -euo pipefail

ROOT=${HYPR_ROOT:-/userdata/arch-hypr}
LOGS=${HYPR_LOGS:-/userdata/arch-hypr-logs}
DRY_RUN=${DRY_RUN:-1}
RUN_SECONDS=${RUN_SECONDS:-180}
RESTART_MIN=${RESTART_MIN:-8}
COMPOSER=vendor.hwcomposer-2-3
DRM=${DRM_SYS:-/sys/class/drm}

die() { echo "ERROR: $*" >&2; exit 1; }
run() {
    if [ "$DRY_RUN" = 0 ]; then echo "[run ] $*"; "$@"; else echo "[dry ] $*"; fi
}
confirm() {
    [ "$DRY_RUN" = 0 ] || return 0
    local answer
    read -r -p "$1 Type YES to continue: " answer
    [ "$answer" = YES ] || die "stopped"
}

check_phone() {
    [ "$(id -u)" = 0 ] || die "run with sudo"
    local device
    device=$(getprop ro.product.device 2>/dev/null || true)
    [ "${device,,}" = pacman ] || die "this is for the Nothing Phone (2a); found '${device:-unknown}'"
    case "$ROOT" in /userdata/?*) ;; *) die "HYPR_ROOT must be a folder under /userdata" ;; esac
}

# Mount what a chroot needs. rslave stops an unmount here from unmounting the phone's own /dev.
mount_chroot() {
    local d
    for d in proc sys dev run tmp; do
        mountpoint -q "$ROOT/$d" && die "$ROOT/$d is already mounted; restart the phone first"
    done
    run mount -t proc proc "$ROOT/proc"
    for d in sys dev; do
        run mount --rbind "/$d" "$ROOT/$d"
        run mount --make-rslave "$ROOT/$d"
    done
    run mount -t tmpfs tmpfs "$ROOT/run"
    run mount -t tmpfs tmpfs "$ROOT/tmp"
    run mkdir -p "$ROOT/run/udev"
    run mount --bind /run/udev "$ROOT/run/udev"
}

umount_chroot() {
    [ "$DRY_RUN" = 0 ] || return 0
    local d
    for d in run tmp dev sys proc; do
        mountpoint -q "$ROOT/$d" || continue
        umount -R "$ROOT/$d" 2>/dev/null || umount -R -l "$ROOT/$d" || echo "could not unmount $ROOT/$d"
    done
}

in_arch() {
    run chroot "$ROOT" /usr/bin/env -i PATH=/usr/local/bin:/usr/bin HOME=/root TERM=xterm "$@"
}

setup() {
    local tarball=${1:-}
    check_phone
    [ -f "$tarball" ] || die "give the Arch Linux ARM aarch64 tarball"
    [ ! -e "$ROOT" ] || die "$ROOT exists already"
    local free_kb
    free_kb=$(df -Pk /userdata | awk 'NR==2 {print $4}')
    [ "$free_kb" -ge $((8 * 1024 * 1024)) ] || die "less than 8 GB free on /userdata"
    confirm "Unpack Arch Linux ARM into $ROOT and install Hyprland there."
    run mkdir -p "$ROOT"
    run tar --numeric-owner --xattrs --xattrs-include='*' -xpzf "$tarball" -C "$ROOT"
    run rm -f "$ROOT/etc/resolv.conf"
    run cp -L /etc/resolv.conf "$ROOT/etc/resolv.conf"
    # 5.15 has no Landlock (pacman's sandbox wants it); the space check cannot work in a chroot.
    # The kernel and firmware packages are of no use here.
    run sed -i -e '/^\[options\]/a DisableSandbox\nIgnorePkg = linux-aarch64 linux-firmware*' \
        -e 's/^CheckSpace/#CheckSpace/' "$ROOT/etc/pacman.conf"
    trap umount_chroot EXIT
    mount_chroot
    in_arch pacman-key --init
    in_arch pacman-key --populate archlinuxarm
    in_arch pacman -Syu --noconfirm --needed hyprland seatd mesa foot ttf-dejavu
    in_arch useradd -m -G seat,video,input,render hypr
    in_arch gpgconf --homedir /etc/pacman.d/gnupg --kill all
    if [ "$DRY_RUN" = 0 ]; then
        echo "Setup done. Restart the phone before 'run' if anything above failed to unmount."
    else
        echo "Dry run: nothing was changed. Add DRY_RUN=0 to act."
    fi
}

# The display card is the one with the panel on it.
panel_card() {
    local c
    for c in "$DRM"/card[0-9]*-DSI-*; do
        [ -e "$c" ] || continue
        c=${c##*/}
        echo "/dev/dri/${c%%-*}"
        return 0
    done
    return 1
}

start_inside() {
    cat <<'EOF'
#!/bin/bash
# Runs inside the Arch folder. Arguments: card, seconds.
export SEATD_VTBOUND=0
seatd -g seat >/tmp/seatd.log 2>&1 &
sleep 2
install -d -m 700 -o hypr -g hypr /tmp/xdg
runuser -u hypr -- /usr/bin/env HOME=/home/hypr XDG_RUNTIME_DIR=/tmp/xdg \
    LIBSEAT_BACKEND=seatd AQ_DRM_DEVICES="$1" LIBGL_ALWAYS_SOFTWARE=1 \
    GALLIUM_DRIVER=llvmpipe WLR_RENDERER_ALLOW_SOFTWARE=1 \
    dbus-run-session bash -c '
        Hyprland >/tmp/hyprland.out 2>&1 &
        compositor=$!
        sleep 20
        export HYPRLAND_INSTANCE_SIGNATURE=$(ls /tmp/xdg/hypr 2>/dev/null | head -1)
        echo "== monitors"; hyprctl monitors 2>&1
        sock=$(cd /tmp/xdg && ls -d wayland-? 2>/dev/null | head -1)
        if [ -n "$sock" ]; then WAYLAND_DISPLAY=$sock foot >/tmp/foot.log 2>&1 & fi
        sleep 10
        echo "== processor use"; ps -o pcpu,rss,comm -C Hyprland,foot 2>&1
        sleep "$0"
        kill $compositor 2>/dev/null
        wait $compositor
        echo "== Hyprland exit status $?"
    ' "$2"
cp /tmp/xdg/hypr/*/hyprland.log /tmp/hyprland.log 2>/dev/null
EOF
}

run_test() {
    check_phone
    [ -x "$ROOT/usr/bin/Hyprland" ] || [ "$DRY_RUN" != 0 ] || die "run 'setup' first"
    local card out
    card=$(panel_card) || die "no display card with a panel found"
    echo "display card: $card"
    echo "First: keep the phone in your hand, and in a second SSH window run: sudo journalctl -kf"
    echo "If it shows Oops, BUG or WARNING, or the phone stops answering, hold Power to restart."
    confirm "This takes over the screen and restarts the phone afterwards."
    out=$LOGS/$(date +%Y%m%d-%H%M%S)
    run mkdir -p "$out"

    # Armed first, so the phone comes back even if everything after this hangs or SSH drops.
    run systemd-run --quiet --unit=hypr-test-restart --on-active="${RESTART_MIN}min" systemctl reboot

    local kpid=
    if [ "$DRY_RUN" = 0 ]; then
        journalctl -kf -n 0 >"$out/kernel.log" &
        kpid=$!
    fi
    trap 'umount_chroot; [ -z "'"$kpid"'" ] || kill '"$kpid"' 2>/dev/null || true' EXIT

    mount_chroot
    if [ "$DRY_RUN" = 0 ]; then
        start_inside >"$ROOT/tmp/start.sh"
    else
        echo "[dry ] write $ROOT/tmp/start.sh"
    fi

    run systemctl stop phosh
    # One Android service only. Never restart lxc@android on a running phone.
    run setprop ctl.stop "$COMPOSER"
    run sleep 3
    if [ "$DRY_RUN" = 0 ] && [ "$(getprop "init.svc.$COMPOSER")" != stopped ]; then
        die "$COMPOSER did not stop; restart the phone"
    fi
    run sync

    local log=/dev/null
    [ "$DRY_RUN" != 0 ] || log=$out/test.log
    in_arch bash /tmp/start.sh "$card" "$RUN_SECONDS" 2>&1 | tee "$log" || true

    local f
    for f in hyprland.out hyprland.log seatd.log foot.log; do
        if [ -f "$ROOT/tmp/$f" ]; then run cp "$ROOT/tmp/$f" "$out/"; fi
    done
    run sync
    echo "Logs are in $out. Remove names, serial numbers and addresses before sharing them."
    echo "Restarting to bring Droidian's screen back."
    run systemctl reboot
}

case "${1:-}" in
    setup) setup "${2:-}" ;;
    run) run_test ;;
    *) echo "usage: sudo bash hyprland-test.sh setup TARBALL | run   (DRY_RUN=0 to act)" >&2; exit 2 ;;
esac
