#!/bin/sh
# Runs once, on the phone, on the first start of a freshly built image.
# Installs the drivers and fixes, grows userdata to fill the phone, then restarts.
# A failed step is logged and the start continues, so SSH still gets installed for debugging.
d=${PACMAN_INSTALL_DIR:-/var/lib/pacman-install}
log=${PACMAN_FIRSTBOOT_LOG:-/var/log/pacman-firstboot.log}
exec >>"$log" 2>&1
failed=
step() {
  echo "== $1"
  shift
  "$@" || { echo "FAILED (exit $?)"; failed=1; }
  sync   # keep the log if the next step crashes the phone
}

# The developer tools are packages that the restart below installs; they add the SSH server.
[ ! -f "$d/payload.tar" ] || step "developer tools" tar --keep-directory-symlink -C / -xpf "$d/payload.tar"

if [ -f "$d/password.hash" ]; then
  step "password" sh -c 'printf "droidian:%s\n" "$(cat "$1")" | chpasswd -e' _ "$d/password.hash"
  rm -f "$d/password.hash"
fi
if [ -f "$d/authorized_keys" ]; then
  step "SSH key" install -D -m 600 -o droidian -g droidian "$d/authorized_keys" /home/droidian/.ssh/authorized_keys
  step "SSH folder" sh -c 'chown droidian:droidian /home/droidian/.ssh && chmod 700 /home/droidian/.ssh'
fi

if [ -f "$d/keys-only" ]; then
  step "SSH keys only" sh -c 'mkdir -p /etc/ssh/sshd_config.d && echo "PasswordAuthentication no" > /etc/ssh/sshd_config.d/10-pacman.conf'
fi

# install.sh reads the stock module list, so wait for the Android partitions.
# The attempt is recorded before it is made: if it crashes the phone, the next boot skips it and
# still finishes, so SSH comes up with the log instead of the phone looping.
if [ -e "$d/drivers.tried" ]; then
  echo "== drivers and fixes SKIPPED: the last attempt did not finish. Run: sudo sh $d/install.sh"
  failed=1
else
  : > "$d/drivers.tried"
  sync
  i=0
  while [ ! -f "${PACMAN_MODULES_LOAD:-/android/vendor_dlkm/lib/modules/modules.load}" ] && [ "$i" -lt 60 ]; do
    sleep 2; i=$((i + 1))
  done
  step "drivers and fixes" sh "$d/install.sh"
fi
# The image is built small. The startup image cannot grow it on this phone's storage.
step "grow userdata" python3 "$d/grow-userdata.py"

# Lets the installer's check, which logs in as the normal user, read the system logs.
step "log access" usermod -aG systemd-journal droidian

# Never run twice, whatever happened: a restart loop is worse than a missing fix.
systemctl disable pacman-firstboot.service
if [ -z "$failed" ]; then echo "all steps worked"; rm -rf "$d"; else echo "kept $d for debugging"; fi
sync
systemctl reboot
