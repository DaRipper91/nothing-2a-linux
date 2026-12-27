#!/usr/bin/env python3
"""Make a vendor_boot image that Arch can start a desktop with.

Usage: make-vendor-boot.py [--lvm-root] IN_vendor_boot.img OUT_vendor_boot.img
Needs unpack_bootimg, mkbootimg and lz4. Writes only OUT; it does not flash.

Always: adds video=Writeback-1:d to the kernel command line. The vendor driver
reports its write-back output as a connected 4K DisplayPort screen; a desktop
that enables it crashes the kernel in mtk_drm_crtc_atomic_begin.

--lvm-root: for a Droidian dual-boot (LVM) layout. Also changes scripts/halium in
the vendor ramdisk so that home/droidian/arch.img on Droidian's volume becomes
the root file system. Droidian's volume is not resized or checked."""
import pathlib, shlex, subprocess, sys, tempfile

OPTION = "video=Writeback-1:d"

BEFORE_MOUNT = b"""		mount -o rw $_syspart /halium-system

		[ "${use_lvm}" == "yes" ] && resize_lvm_if_needed "${path}" "${vg}" "${root_lv}"
"""
AFTER_MOUNT = b"""		# slot-a Arch build: the root is arch.img inside Droidian's volume.
		# Droidian's volume is never resized or checked from here.
		mkdir -p /droidian-root
		mount -o rw $_syspart /droidian-root || halium_panic "Could not mount Droidian's volume."
		[ -f /droidian-root/home/droidian/arch.img ] || halium_panic "No arch.img in the droidian home folder."
		mount -o loop,rw /droidian-root/home/droidian/arch.img /halium-system || halium_panic "Could not mount arch.img."
"""
BEFORE_MOVE = b"""		mount --move /halium-system ${rootmnt}
		mkdir -p ${rootmnt}/android
"""
AFTER_MOVE = BEFORE_MOVE + b"""		# where systemd can see it, so it is unmounted cleanly at shutdown
		mkdir -p ${rootmnt}/mnt/droidian
		mount --move /droidian-root ${rootmnt}/mnt/droidian
"""


def pad(n):
    return (4 - n % 4) % 4


def patch_halium(cpio):
    """Replace two blocks of scripts/halium inside a newc cpio archive."""
    name = b"scripts/halium\0"
    heads, i = [], cpio.find(b"070701")
    while i >= 0:
        if cpio[i + 110:i + 110 + len(name)] == name:
            heads.append(i)
        i = cpio.find(b"070701", i + 6)
    if len(heads) != 1:
        sys.exit(f"expected one scripts/halium, found {len(heads)}")
    h = heads[0]
    namesize = int(cpio[h + 94:h + 102], 16)
    size = int(cpio[h + 54:h + 62], 16)
    start = h + 110 + namesize + pad(110 + namesize)
    body = cpio[start:start + size]
    for old, new in ((BEFORE_MOUNT, AFTER_MOUNT), (BEFORE_MOVE, AFTER_MOVE)):
        if body.count(old) != 1:
            sys.exit("scripts/halium is not the version this patch was written for")
        body = body.replace(old, new)
    head = bytearray(cpio[h:start])
    head[54:62] = b"%08X" % len(body)
    return cpio[:h] + bytes(head) + body + b"\0" * pad(len(body)) + cpio[start + size + pad(size):]


def main():
    args = sys.argv[1:]
    lvm = "--lvm-root" in args
    args = [a for a in args if a != "--lvm-root"]
    if len(args) != 2:
        sys.exit(__doc__)
    src, out = map(pathlib.Path, args)
    if out.exists():
        sys.exit(f"{out} exists, not overwriting")
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        argv = shlex.split(subprocess.check_output(
            ["unpack_bootimg", "--boot_img", str(src), "--out", str(tmp), "--format=mkbootimg"],
            text=True))
        i = argv.index("--vendor_cmdline") + 1
        if OPTION not in argv[i].split():
            argv[i] = f"{argv[i]} {OPTION}"
        if lvm:
            ramdisk = tmp / "vendor_ramdisk00"
            cpio = subprocess.check_output(["lz4", "-dc", str(ramdisk)])
            patched = tmp / "ramdisk.cpio"
            patched.write_bytes(patch_halium(cpio))
            packed = tmp / "ramdisk.lz4"
            subprocess.check_call(["lz4", "-l", "-9", "-q", str(patched), str(packed)])
            argv = [str(packed) if a == str(ramdisk) else a for a in argv]
        subprocess.check_call(["mkbootimg", *argv, "--vendor_boot", str(out)])
    print(f"built {out}")


if __name__ == "__main__":
    main()
