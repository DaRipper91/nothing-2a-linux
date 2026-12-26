# TWRP rescue on slot b

**Untested.** TWRP 0.1 has been started once on a 2a, from slot a. This slot b layout, the installer option and
`reboot-twrp` have not been run on a phone.

For a phone that runs Linux from slot a. **Anything on slot b is replaced.** If a system is installed on slot b, do not
use this: `fastboot` cannot detect it.

## Install

In the installer choose **Add TWRP rescue to slot b**, or with the phone in `fastboot`:

```bash
export WORK_ROOT=/path/to/workshop
bash common/installer/extract-stock.sh
bash common/installer/fetch-twrp.sh
bash droidian/scripts/46-flash-twrp.sh              # dry run
DRY_RUN=0 bash droidian/scripts/46-flash-twrp.sh    # asks for YES
```

It writes stock 2.6 `boot`, `init_boot`, `dtbo` and `vbmeta*` plus TWRP's `vendor_boot` to slot b, and leaves slot a
active. TWRP is downloaded from [its author's release](https://github.com/sidharthify/twrp_device_nothing_pacman/releases/tag/0.1)
and checked against a pinned checksum.

## Start TWRP and come back

1. In `fastboot`: `fastboot set_active b`, then `fastboot reboot`.
2. Hold Volume Up and Power.
3. To go back, use **Reboot → Slot A** in TWRP, or in `fastboot` run `fastboot set_active a`.

If the computer does not see TWRP, tap **Mount → Disable MTP** and replug. Never use **Reboot → System** while slot b
is active: it has no system.

If TWRP does not start, hold Volume Down for `fastboot`, then run `fastboot set_active a` and `fastboot erase misc`. If
`fastboot` cannot be reached, see [boot loop recovery](boot-loop-recovery.md).

## From Linux, without buttons

Only after the steps above have worked on your phone. Copy `common/reboot-twrp.py` to the phone and run it as root:

```bash
sudo python3 reboot-twrp.py                    # checks only
sudo python3 reboot-twrp.py --apply --reboot
```
