#!/bin/sh
# Run as root on the Fedora phone, after setup-sway.sh. Installs the Mali driver and GPU library.
#   sh setup-gpu.sh MODULE_DIR LIBMALI_SO SHIM_SO
# MODULE_DIR: ../common/drivers/mali. LIBMALI_SO: see ../arch/README.md (closed-source, not here).
# SHIM_SO, built on an aarch64 computer: gcc -shared -fPIC -O2 -o libgbm-shim.so shim.c
set -eu
[ $# = 3 ] || { echo "usage: $0 MODULE_DIR LIBMALI_SO SHIM_SO"; exit 2; }
MODS=$1; LIB=$2; SHIM=$3
[ -e /vendor ] || ln -s /android/vendor /vendor     # the GPU firmware is looked for here
# the library allocates through these heaps; the session user needs them
echo 'SUBSYSTEM=="dma_heap", KERNEL=="system*|mtk_mm*", GROUP="video", MODE="0660"' > /etc/udev/rules.d/90-n2a-dmaheap.rules
install -d /usr/local/lib/n2a-gpu /opt/n2a-mali
install -m 644 "$MODS"/mali_*.ko /usr/local/lib/n2a-gpu/
install -m 755 "$LIB" /opt/n2a-mali/libmali.so
for n in libEGL.so.1 libGLESv2.so.2 libgbm.so.1 libwayland-egl.so.1; do ln -sf libmali.so /opt/n2a-mali/$n; done
install -m 755 "$SHIM" /opt/n2a-mali/libgbm-shim.so
# a copy without file capabilities, so that Linux keeps the library path
install -m 755 /usr/bin/sway /opt/n2a-mali/sway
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

systemctl daemon-reload
systemctl enable n2a-gpu.service n2a-gpu-ok.timer
echo "done; restart the phone"
