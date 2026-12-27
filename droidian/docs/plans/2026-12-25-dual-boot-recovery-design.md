# Dual-boot recovery design

Approved 2026-12-25. Nothing here has been flashed or tested yet.

**Goal:** a recovery for the dual-boot Nothing Phone (2a) with a rescue shell, system
switching and a TWRP-style touch interface. Build it on slot a first, then merge it into
slot b.

**Starting point:** Droidian boots from slot b and lives on the `linux` partition. `userdata`
(48 GB) is set aside for Android. There is no recovery partition: recovery is a ramdisk
inside `vendor_boot`.

**Base:** [sidharthify/twrp_device_nothing_pacman](https://github.com/sidharthify/twrp_device_nothing_pacman),
a TWRP port with prebuilt `vendor_boot` releases.

## Part 1: recovery on slot a

Read from the phone on 2026-12-25: slot a already holds stock 2.6 `boot`, `init_boot`,
`vendor_boot`, `dtbo`, `vbmeta_system` and `vbmeta_vendor`, and its `vbmeta` has verification
disabled (flags 3). So the only image to write is:

- `vendor_boot_a`: TWRP release 0.1. It dates from the stock 2.6 era; 1.0 was rebuilt for
  Nothing OS 3.0. The fit with 2.6 is inferred, not tested.

Restore: write the backed-up `vendor_boot_a` back.

Getting in: from Droidian, set slot a and request recovery. From a looping phone, use
`antumbra` to set slot a and write the request to `misc`
(see the boot-loop recovery guide, PR #70).
Getting back: TWRP's reboot menu, slot b.

Protecting Droidian:

- Back up slot a's boot partitions and `misc` first.
- Never write slot b or the `linux` partition.
- **In TWRP, never wipe or flash `super`, `system` or `vendor`.** Droidian uses the vendor
  partitions there. Formatting Data affects only Android's `userdata`.

Done when: TWRP reaches its touch screen, `adb shell` works, switching back reaches
Droidian, and Droidian boots with no failed units.

## Part 2: merged recovery on slot b

Starts only after part 1 works, so slot a is the way back.

One `vendor_boot_b` with Droidian's patched ramdisk and a trimmed TWRP recovery ramdisk. A
chooser at the very start runs TWRP on a recovery boot and otherwise lets Droidian continue.

**Size:** `vendor_boot` is 64 MiB (67.1 MB). Droidian's ramdisk as flashed is 27.3 MB and the
device tree 0.3 MB. TWRP's recovery ramdisk is 40.0 MB in release 1.0 (total about 67.6 MB,
0.5 MB over) and 53.4 MB in release 0.1 (total about 81 MB, 14 MB over). Unpacked, the
largest part of 0.1 is its `vendor` folder (43 MB), which may be droppable if TWRP runs on
Droidian's kernel modules; that is untested.

Settle in this order:

1. **Recovery signal:** boot normally and with the request set, and compare the kernel
   command line, bootconfig and device tree.
2. **Kernel fit:** whether TWRP runs on Droidian's kernel and drivers. Biggest risk; if it
   fails, stay with part 1.
3. **File collisions:** all ramdisks unpack on every boot, so move TWRP files that would
   replace Droidian's into their own folder.

Extras: a menu action to clear a stale `misc` command, and LVM tools for the Droidian volume.

Failure handling: keep the current `vendor_boot_b` and restore it with `antumbra` if the new
one loops. If the chooser cannot read the signal, it starts Droidian. Test each build on a
normal boot first, then a recovery boot.
