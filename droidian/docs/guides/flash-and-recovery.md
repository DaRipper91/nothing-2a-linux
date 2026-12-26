# Guide: flash, backup, recovery

This guide describes the numbered Droidian flash scripts, run from `droidian/`. Their dry-run/confirmation guards do not apply to direct phone commands or other distro preparation scripts. Read the [handbook](../HANDBOOK.md) for the manually tested rootfs-copy path; the adaptation-generated image path below remains unverified end to end.

Phone looping with no fastboot or recovery? See [boot-loop recovery](boot-loop-recovery.md).

## Golden rules

1. Backup before every risky step (`05-backup-partitions.sh`). Keep a second copy.
2. Keep `FLASH_SLOT` and `RECOVERY_SLOT` different.
3. Dry-run first. Read the printed commands.
4. Real flash = `DRY_RUN=0` + type `YES`.
5. Never write `preloader` or `lk`.

> ⚠️ **Watch Out:** **Do not use these flash steps on a phone with the slot-`b` LVM dual-boot layout.** There Droidian uses the `_a` partitions inside `super`, and `45-flash-stock.sh os` or `undo` replaces `super`. See [the layout](../DEVICE_NOTES.md#dual-boot-layout-on-the-test-phone-2026-12-23).

## Slot model

<p align="center">
  <img src="../assets/slots.svg" alt="A/B slot map showing Slot A for Droidian and Slot B preserving OrangeFox recovery" width="100%">
</p>

```text
SLOT A (example FLASH_SLOT)     -> Droidian boot/init_boot/vendor_boot/vbmeta
SLOT B (example RECOVERY_SLOT)  -> OrangeFox lives in vendor_boot_b; keep it
dtbo                            -> keep stock
super                           -> shared/stock unless you know why
userdata                         -> Droidian rootfs (flashing it wipes data)
```

If the phone loops after a slot change, a recovery request may still be pending in `misc`, which a slot without a recovery never clears: see [a stale recovery command](boot-loop-recovery.md#fix-a-stale-recovery-command).

## Backup

`45-flash-stock.sh undo` requires a verified `super.img`, but the default backup omits `super`. Add `INCLUDE_SUPER=1` for a full stock-undo backup (roughly 9 GB extra); confirm the file and checksums before relying on that route. Boot-set restore alone does not restore the stock system.

```bash
./scripts/05-backup-partitions.sh
INCLUDE_SUPER=1 DRY_RUN=0 ./scripts/05-backup-partitions.sh
```

## Stock downgrade (Nothing OS 2.6)

On the test phone the 2.6 stock system did not finish booting after the downgrade (handbook SOP-3).

```bash
./scripts/45-flash-stock.sh os
DRY_RUN=0 ./scripts/45-flash-stock.sh os
# optional, only if needed:
DRY_RUN=0 ./scripts/45-flash-stock.sh firmware
# undo:
DRY_RUN=0 ./scripts/45-flash-stock.sh undo <backup-dir>
```

## Flash Droidian kernel

```bash
adb reboot bootloader
./scripts/40-flash.sh kernel
DRY_RUN=0 ./scripts/40-flash.sh kernel
fastboot reboot
```

## Flash Droidian rootfs (WIPES userdata)

```bash
DRY_RUN=0 ./scripts/40-flash.sh rootfs ../../workshop/build/droidian/userdata.sparse.img
# older, unverified route:
DRY_RUN=0 ./scripts/40-flash.sh rootfs ../../workshop/adaptation/.../images/<image>
```

## Restore

Check the backup folder first. `restore` only checks that the files are not empty and fit their size limit. Do not go on unless this succeeds:

```bash
(cd <android14-backup-dir> && test ! -e MISMATCHES && sha256sum -c SHA256SUMS)
```

<p align="center">
  <img src="../assets/recovery-matrix.svg" alt="Recovery and escape-hatch decision matrix" width="100%">
</p>

```bash
DRY_RUN=0 ./scripts/40-flash.sh restore <android14-backup-dir>
# from OrangeFox/adb recovery:
DRY_RUN=0 ./scripts/40-flash.sh restore-recovery <android14-backup-dir>
```

`restore` writes only `boot`, `init_boot`, `vendor_boot` and `vbmeta`. The downgrade also changes `dtbo`, `vbmeta_system`, `vbmeta_vendor`, the partitions inside `super` and user data, and `restore` puts none of those back. Use a backup taken from the booted 2.6. A pre-downgrade backup over a 2.6 system is a mismatch whose boot result is untested.

Only `45-flash-stock.sh undo <backup>` restores `super`, and it is untested. 2.6 did not finish booting on the one test phone, cause unknown. **Do not run Nothing's `flash_all.sh`:** it writes `preloader` and `lk`, and a refused preloader can hard-brick the phone.

## Capture evidence

- Gate 1: host `dmesg -w`, `ip -br link`, `telnet 192.168.2.15`, save `dmesg`.
  Do not commit the log: `docs/logs/` is not ignored by git. Remove serial numbers, IMEI, MAC addresses and network names before sharing it.
- Gate 2: `ssh droidian@10.15.19.82`.
- Gate 3: Phosh visible, touch works, note in `docs/DEVICE_NOTES.md`.
