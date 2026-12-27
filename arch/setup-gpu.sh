#!/bin/sh
# Run as root inside the booted Arch system, after setup-sway.sh, with internet. Sway draws on the
# GPU. Apps still draw on the CPU.
# Usage: setup-gpu.sh DRIVER_DIR LIBMALI
#   DRIVER_DIR  holds the three mali_*.ko files (common/drivers/mali)
#   LIBMALI     libmali-valhall-g610-g13p0-wayland-gbm.so, closed-source, not in this repository:
#               https://github.com/armbian/libmali-rockchip/tree/master/lib/aarch64-linux-gnu
set -eu

[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
[ $# = 2 ] || { echo "usage: $0 DRIVER_DIR LIBMALI" >&2; exit 1; }
[ -x /usr/bin/sway ] || { echo "run setup-sway.sh first" >&2; exit 1; }
for m in mali_mgm_mt6886 mali_prot_alloc_mt6886 mali_kbase_mt6886; do
    [ -f "$1/$m.ko" ] || { echo "missing $1/$m.ko" >&2; exit 1; }
done
[ -f "$2" ] || { echo "no such library: $2" >&2; exit 1; }
command -v gcc >/dev/null || pacman -S --noconfirm --needed gcc

install -d /usr/local/lib/n2a-gpu /opt/n2a-mali /usr/local/share/wayland-sessions
install -m 644 "$1"/mali_mgm_mt6886.ko "$1"/mali_prot_alloc_mt6886.ko "$1"/mali_kbase_mt6886.ko \
    /usr/local/lib/n2a-gpu/
install -m 755 "$2" /opt/n2a-mali/libmali.so
for n in libEGL.so.1 libGLESv2.so.2 libgbm.so.1 libwayland-egl.so.1; do
    ln -sf libmali.so /opt/n2a-mali/$n
done

cat > /opt/n2a-mali/shim.c <<'SHIM'
/* Preloaded into Sway only. */
#include <stdlib.h>
struct gbm_bo;
int gbm_bo_get_fd(struct gbm_bo *bo);

/* wlroots needs this (Mesa 21.1); libmali g13p0 lacks it. The buffers have one plane. */
int gbm_bo_get_fd_for_plane(struct gbm_bo *bo, int plane)
{
    return plane == 0 ? gbm_bo_get_fd(bo) : -1;
}

/* Sway has its libraries by now. Programs it starts must not get the override. */
__attribute__((constructor)) static void keep_to_sway(void)
{
    unsetenv("LD_PRELOAD");
    unsetenv("LD_LIBRARY_PATH");
}
SHIM
gcc -O2 -Wall -shared -fPIC -o /opt/n2a-mali/libgbm-shim.so /opt/n2a-mali/shim.c \
    -Wl,--unresolved-symbols=ignore-all

# Sway has a file capability, which makes the loader ignore LD_LIBRARY_PATH. A copy has none.
install -m 755 /usr/bin/sway /opt/n2a-mali/sway

# Without this the MT6835 driver takes the GPU clock device before the MT6886 one can.
printf 'blacklist mtk_gpufreq_mt6835\n' > /etc/modprobe.d/n2a-gpu.conf

cat > /usr/local/sbin/n2a-gpu-load <<'LOAD'
#!/bin/sh
# Loads the Mali driver. A start that did not last leaves the flag, and the next one skips it.
FLAG=/var/lib/n2a-gpu.loading
if [ -e $FLAG ]; then
    echo "not loading: the last start with the GPU did not last. Remove $FLAG to retry." >&2
    exit 1
fi
touch $FLAG; sync
modprobe mtk_gpufreq_mt6886
modprobe ged
cd /usr/local/lib/n2a-gpu || exit 1
for m in mali_mgm_mt6886 mali_prot_alloc_mt6886 mali_kbase_mt6886; do
    for d in $(modinfo -F depends $m.ko | tr , ' '); do
        case $d in mali_*) ;; *) modprobe "$d" ;; esac
    done
    lsmod | grep -q "^$m " || insmod $m.ko || exit 1
done
LOAD
chmod 755 /usr/local/sbin/n2a-gpu-load

cat > /etc/systemd/system/n2a-gpu.service <<'UNIT'
[Unit]
Description=Mali GPU driver
Before=display-manager.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/n2a-gpu-load

[Install]
WantedBy=multi-user.target
UNIT
cat > /etc/systemd/system/n2a-gpu-ok.service <<'UNIT'
[Unit]
Description=The start with the GPU lasted

[Service]
Type=oneshot
ExecCondition=test -e /dev/mali0
ExecStart=rm -f /var/lib/n2a-gpu.loading
UNIT
cat > /etc/systemd/system/n2a-gpu-ok.timer <<'UNIT'
[Unit]
Description=Clear the GPU crash guard after a start that lasted

[Timer]
OnBootSec=90

[Install]
WantedBy=timers.target
UNIT

cat > /usr/local/bin/n2a-sway <<'RUN'
#!/bin/sh
# Sway on the GPU where it can be; on the CPU otherwise, and if the GPU one fails.
# After a sway update the copy no longer matches: run setup-gpu.sh again.
if [ -e /dev/mali0 ] && cmp -s /usr/bin/sway /opt/n2a-mali/sway; then
    env LD_LIBRARY_PATH=/opt/n2a-mali LD_PRELOAD=/opt/n2a-mali/libgbm-shim.so \
        WLR_RENDERER=gles2 /opt/n2a-mali/sway "$@" && exit 0
    echo "Sway on the GPU failed; starting on the CPU" >&2
fi
exec /usr/bin/sway "$@"
RUN
chmod 755 /usr/local/bin/n2a-sway

# SDDM reads /usr/local first, so this replaces the package's sway.desktop without editing it.
cat > /usr/local/share/wayland-sessions/sway.desktop <<'DESKTOP'
[Desktop Entry]
Name=Sway
Comment=Sway, on the GPU where it can be
Exec=/usr/local/bin/n2a-sway
Type=Application
DESKTOP

systemctl daemon-reload
systemctl enable n2a-gpu.service n2a-gpu-ok.timer
echo "Done. Restart to use it."
