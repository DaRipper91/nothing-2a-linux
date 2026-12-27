#!/usr/bin/env python3
"""Ask the Nothing Phone (2a) to start TWRP on slot b at the next boot. Run on the phone, as root.

UNTESTED on a phone. Not installed by anything yet: use it only after starting TWRP from slot b
with the buttons has worked on that phone.

It writes two records in misc: the recovery request, and the A/B boot control record that makes
slot b active while slot a stays marked successful, as the fallback. Without --apply it only
says what it would do.
"""
import argparse
import os
import struct
import sys
import zlib

CONTROL_AT, CONTROL_SIZE = 2048, 32
MAGIC = 0x42414342
SLOT_A, SLOT_B = 12, 14         # one byte of flags each: priority (4 bits), tries (3), successful (1)
SUCCESSFUL = 0x80


def request_twrp(misc):
    """misc with the request added. Exits with a reason instead of guessing at anything unexpected."""
    record = bytearray(misc[CONTROL_AT:CONTROL_AT + CONTROL_SIZE])
    if len(record) != CONTROL_SIZE or struct.unpack_from("<I", record, 4)[0] != MAGIC:
        sys.exit("misc: not a boot control record at 2048")
    if struct.unpack_from("<I", record, 28)[0] != zlib.crc32(bytes(record[:28])):
        sys.exit("misc: the boot control checksum is wrong")
    if bytes(record[:2]) != b"_a":
        sys.exit("refusing: this only works from Linux on slot a")
    if not record[SLOT_A] & SUCCESSFUL:
        sys.exit("refusing: slot a is not marked successful, so there is no safe fallback")
    record[:4] = b"_b\0\0"
    record[SLOT_A] = SUCCESSFUL | (record[SLOT_A] & 0x70) | 14
    record[SLOT_B] = (7 << 4) | 15
    struct.pack_into("<I", record, 28, zlib.crc32(bytes(record[:28])))
    out = bytearray(misc)
    out[0:32] = b"boot-recovery".ljust(32, b"\0")
    out[64:832] = b"recovery\n".ljust(768, b"\0")
    out[CONTROL_AT:CONTROL_AT + CONTROL_SIZE] = record
    return bytes(out)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--misc", default="/dev/disk/by-partlabel/misc")
    parser.add_argument("--apply", action="store_true", help="write it (default: only check)")
    parser.add_argument("--reboot", action="store_true", help="with --apply, reboot afterwards")
    args = parser.parse_args(argv)
    with open(args.misc, "rb") as f:
        head = f.read(CONTROL_AT + CONTROL_SIZE)
    new = request_twrp(head)
    if not args.apply:
        print("Would ask for TWRP on slot b. Nothing written; add --apply.")
        return 0
    with open(args.misc, "r+b") as f:
        f.write(new)
        f.flush()
        os.fsync(f.fileno())
    with open(args.misc, "rb") as f:
        if f.read(len(new)) != new:
            sys.exit("misc does not read back as written. Do NOT reboot.")
    print("The next boot asks for TWRP on slot b. In TWRP, Reboot -> Slot A comes back.")
    if args.reboot:
        os.execvp("systemctl", ["systemctl", "reboot"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
