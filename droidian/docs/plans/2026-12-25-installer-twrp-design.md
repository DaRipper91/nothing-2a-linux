# Installer: TWRP and dual boot

Design, 2026-12-25. Stage 1 is built and has not been run on a phone. Stages 2 and 3 are outlines.
Follows [the dual-boot recovery design](2026-12-25-dual-boot-recovery-design.md).

| Stage | Adds | State |
|---|---|---|
| 1 | TWRP rescue on slot b of a Linux-only phone | built, untested on a phone |
| 2 | TWRP on the buttons, merged into the Linux slot | outline |
| 3 | Android and Linux dual boot | outline |

## What was seen on the test phone (2026-12-25)

- TWRP 0.1 (reports 3.7.1_12-0) started from `vendor_boot_a`, with stock 2.6 `boot`, `init_boot` and `dtbo` and verification disabled.
- Touch worked. The laptop saw nothing over USB until **Mount → Disable MTP** and a replug (probably the fix; not repeated). `adb` then worked.
- TWRP's 5.15.148 modules loaded on the stock 5.15.104 kernel with no symbol errors.
- TWRP cleared the recovery request from `misc`.
- Writing `misc` from TWRP over `adb` brought Droidian back up on slot b.
- TWRP includes `sgdisk`, `resize2fs` and `mke2fs`, but no LVM tools.

## Stage 1: rescue slot

A separate menu entry, "Add TWRP rescue to slot b". It is never a silent part of an install. It runs from `fastboot`.
`45-flash-stock.sh` already assumes a rescue recovery on slot b; a stock phone has none.

### Writes

| Partition | Image |
|---|---|
| `boot_b`, `init_boot_b`, `dtbo_b` | stock 2.6 (already fetched and checksummed by the installer) |
| `vbmeta_b` | stock 2.6, flashed with verification disabled |
| `vbmeta_system_b`, `vbmeta_vendor_b` | stock 2.6 |
| `vendor_boot_b` | TWRP 0.1 |

Slot a, `super`, `userdata`, `lk` and `preloader` are not written. Slot a stays active.

### TWRP image

Downloaded from the author's release, never committed here:
<https://github.com/sidharthify/twrp_device_nothing_pacman/releases/tag/0.1>

`vendor_boot.img`, SHA-256 `7b4115e9561d9f6387257802fd2cb140f87de97ad844559ac4aa306b82e420de`. The release publishes no
checksum; this one is of the file that was tested. Release 1.0 exists and is untested.

### Refusals

Stop on the wrong product, a locked bootloader, or a missing or mismatched image. Check all seven images before the
first write. `fastboot` cannot tell what is on slot b, so the option warns that anything there is replaced and asks for
`YES`. A phone with Linux on slot b must not use it.

### Getting in and out

A recovery request stored in `misc` stays until something clears it, so a TWRP that fails to start then loops. Buttons
store nothing, so they come first.

- **In, from a computer:** `fastboot set_active b`, reboot, hold Volume Up and Power.
- **In, from Linux:** a `reboot-twrp` command writes slot b and the request to `misc`, leaving slot a marked successful.
  Enabled only after the button route has worked on that phone.
- **Out:** TWRP's Reboot → Slot A; or `adb` writing slot a to `misc`; or `fastboot set_active a`.
- **TWRP does not start:** Volume Down for `fastboot`, then `fastboot set_active a` and `fastboot erase misc`. If
  `fastboot` cannot be reached, see [boot loop recovery](../guides/boot-loop-recovery.md), which needs tools this repo
  cannot ship.

The installer shows: tap **Mount → Disable MTP** if the computer does not see the phone, and never use
**Reboot → System** on slot b, which has no system.

### Testing

On the computer: a dry run prints exactly the seven `_b` writes; each refusal fires; nothing is written before every
check passes.

On a phone with a free slot b, in order:

1. Buttons into TWRP on slot b.
2. Touch, then `adb` after Disable MTP.
3. Reboot → Slot A, and Linux starts.
4. `reboot-twrp` from Linux.
5. Reboot → System on slot b once, with a restore ready, to learn what a user would hit.

Not yet tested: the button route into slot b, and TWRP's own slot switch.

## Stage 2: TWRP on the buttons (outline)

- Merge TWRP's recovery fragment into the Linux slot's `vendor_boot`, keeping Linux's boot files.
- Fit in 64 MiB. TWRP 0.1 is about 14 MB over; 1.0 about 0.5 MB over.
- Gate: TWRP's drivers work with the Linux slot's kernel, and Linux still boots.

## Stage 3: dual boot (outline)

- Android on slot a, Linux on slot b. The installer currently assumes Linux on slot a.
- Back up, resize `userdata`, add `linux`, create the LVM volume, install Linux, set up Android, add a slot switcher.
- Gates: Android proven on the hand-built phone first; repartitioning tried from TWRP, with a restore path that needs
  no files this repo cannot ship.
- Needs stage 2: no slot is spare.
