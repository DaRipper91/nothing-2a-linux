#!/bin/sh
# Run as root in Arch after it has started well. Gives the running slot its seven boot tries back,
# so that working starts are not counted against it. It does not mark the slot successful: an Arch
# that stops booting still runs out of tries and the phone returns to the other slot.
# Writes 32 bytes of `misc`. Dry run unless --write is given.
# Usage: refill-boot-tries.sh [--write]
#        refill-boot-tries.sh --install   do this a minute after every start (writes nothing now)
set -eu
MISC=${MISC:-/dev/disk/by-partlabel/misc}
STATE=${STATE:-/var/lib/n2a-slot}
BOOTCONFIG=${BOOTCONFIG:-/proc/bootconfig}
CMDLINE=${CMDLINE:-/proc/cmdline}
WRITE=0
case ${1:-} in
    --write) WRITE=1 ;;
    "") ;;
    --install)
        install -m 755 "$0" /usr/local/sbin/n2a-refill-boot-tries
        cat > /etc/systemd/system/n2a-boot-tries.service <<'UNIT'
[Unit]
Description=Give the running boot slot its tries back

[Service]
Type=oneshot
# A good start: the login screen is up, where one is installed.
ExecCondition=/bin/sh -c '! systemctl -q is-enabled sddm || systemctl -q is-active sddm'
ExecStart=/usr/local/sbin/n2a-refill-boot-tries --write
UNIT
        cat > /etc/systemd/system/n2a-boot-tries.timer <<'UNIT'
[Unit]
Description=A minute after start, give the boot slot its tries back

[Timer]
OnBootSec=60

[Install]
WantedBy=timers.target
UNIT
        systemctl daemon-reload
        systemctl enable n2a-boot-tries.timer
        echo "Installed: runs a minute after each start."
        exit 0 ;;
    *) echo "usage: $0 [--write|--install]" >&2; exit 1 ;;
esac

die() { echo "refusing: $1" >&2; exit 1; }
hex() { od -An -v -tx1 "$@" | tr -d ' \n'; }
# gzip ends with the CRC32 of its input, least significant byte first, as the record stores it.
crc() { head -c 28 "$1" | gzip -c | tail -c 8 | head -c 4 | hex; }

slot=$(grep -ohE 'slot_suffix *= *"?_[ab]' "$CMDLINE" "$BOOTCONFIG" 2>/dev/null | head -n 1 | grep -oE '_[ab]$') || true
case $slot in _a) at=12 ;; _b) at=14 ;; *) die "cannot tell which slot is running" ;; esac

W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
dd if="$MISC" of="$W/old" bs=1 skip=2048 count=32 status=none
[ "$(stat -c %s "$W/old")" = 32 ] || die "could not read 32 bytes"
# magic "BCAB" and version 1
[ "$(hex -j 4 -N 5 "$W/old")" = 4243414201 ] || die "not a boot control record"
[ "$(crc "$W/old")" = "$(hex -j 28 -N 4 "$W/old")" ] || die "the record's checksum is wrong"

# One byte per slot: priority in bits 0-3, tries in bits 4-6, successful in bit 7.
b=$((0x$(hex -j $at -N 1 "$W/old")))
[ $((b & 15)) -gt 0 ] || die "slot $slot is marked unbootable"
new=$((b | 0x70))
echo "slot $slot: tries $(((b >> 4) & 7)), successful $((b >> 7))"
if [ $new = $b ]; then echo "already 7 tries; nothing to do"; exit 0; fi

cp "$W/old" "$W/new"
printf "\\$(printf %o $new)" | dd of="$W/new" bs=1 seek=$at conv=notrunc status=none
sum=$(crc "$W/new")
i=28
while [ -n "$sum" ]; do
    rest=${sum#??}; byte=${sum%"$rest"}
    printf "\\$(printf %o 0x$byte)" | dd of="$W/new" bs=1 seek=$i conv=notrunc status=none
    sum=$rest; i=$((i + 1))
done
echo "old: $(hex "$W/old")"
echo "new: $(hex "$W/new")"

if [ $WRITE = 0 ]; then echo "dry run: nothing written"; exit 0; fi
mkdir -p "$STATE"
[ -e "$STATE/original.bin" ] || cp "$W/old" "$STATE/original.bin"
dd if="$W/new" of="$MISC" bs=1 seek=2048 count=32 conv=notrunc,fsync status=none
dd if="$MISC" of="$W/back" bs=1 skip=2048 count=32 status=none
cmp -s "$W/new" "$W/back" || die "read back differs; the original is in $STATE/original.bin"
echo "written: slot $slot has 7 tries"
