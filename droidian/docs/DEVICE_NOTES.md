# Device notes: Nothing Phone (2a), pacman

The port's running record, reconciled with the code and distro notes on 2026-12-14. Historical observations below are not new device tests. Empty fields remain unrecorded; do not infer values. See the [Device-Distro Map](../../DEVICE_DISTRO_MAP.md) and each distro's README for scope and release artifacts.

## Identity (from 00-preflight.sh)

| Field | Value |
|---|---|
| Stock build underneath | Nothing OS 2.6, `U2.6-241021-2253` (tested setup; see handbook §4.9) |
| Android release / vendor API | 14 / 33 (VNDK 33) |
| ro.product.vendor.manufacturer | |
| ro.product.vendor.model | |
| ro.product.vendor.device | |
| fastboot `product` | `k6886v1_64` (recorded in `config/pacman.env`) |
| Single or dual SIM | |
| Stock Mali driver version (`dmesg \| grep -i mali` on stock) | |

## Boot parameters (from 20-inspect-stock.sh, task K1)

| Field | Stock | kernel-info.mk |
|---|---|---|
| boot header version | | 4 |
| page size | | 4096 |
| base | | 0x3fff8000 |
| kernel offset | | 0x00008000 |
| ramdisk offset | | 0x26f08000 |
| tags / dtb offset | | 0x07c88000 |
| cmdline | | |
| OS version / patch level | | |

## Gates

| Gate | Date | Result | Notes / log file |
|---|---|---|---|
| 1: kernel boots, telnet over USB | | | |
| 2: Droidian boots, ssh works | | | |
| 3: Phosh on screen, touch works | | | |

## First working screen (2026-12-13)

Droidian trixie rootfs (101.20261023) plus devtools on slot A, kernel 5.15.104 built from this kit. Four faults each kept the screen black:

| Fault | Symptom | Fix |
|---|---|---|
| `mtk-mbox`, `mtk_rpmsg_mbox`, `mtk_tinysys_ipi`, `mediatek-drm-gateic` not in the vendor_boot ramdisk | no `/dev/dri` | listed in `../common/kernel/droidian/modules.load` |
| `odm` partition not mounted | `NULL VINTF MANIFEST`, every AIDL HAL rejected | `../common/sparse/etc/systemd/system/android-odm.mount` |
| Vendor default composer is AIDL composer3; Halium 13's compat layer speaks HIDL 2.x only | `failed to get hwcomposer service` | vendor overlay that selects `composer@2.3` |
| No Mali kernel driver | black screen, no `/dev/mali0` | `scripts/32-build-mali.sh` (r38p1, matches the vendor userspace) |

Also: `mtk_gpufreq_mt6835` auto-loads ahead of the mt6886 one and is blacklisted. Stock `vendor_dlkm` modules are refused (`module_layout` mismatch), so every module comes from this build.

### Known problems

- Never restart `lxc@android` on a running system: it leaves the shared filesystem unwritable until reboot.
- Sound is new and partly tested. On 2026-12-20 the speaker played and the built-in microphone recorded, with the drivers loaded by hand. It needs: `snd-soc-audiodsp-common` rebuilt with `common/patches/audio-dsp-no-buffer.patch` (the stock build crashes the kernel when playback starts), then `snd-soc-mtk-common`, `snd-soc-tfa98xx`, `snd-soc-mt6886-afe` and `mt6886-mt6368`, then every `dsp_*_default_en` mixer control set to 0 before `pulseaudio` starts (left on, nothing is heard). `adsp_v1`/`adsp_v2` still crash the phone. `pacman-sound.service` does this at startup (one restart on the test phone; video records with sound). The earpiece also played (owner, 2026-12-20). Headphones (USB-C only) are untested. The volume keys work (2026-12-20, after a fresh restart): the volume bar shows and the level changes in steps of about 6%. Earlier tests that showed nothing were presses made while no sound was playing, plus PulseAudio's steep volume scale (10% is silent).
- `ofono`, `ModemManager`, `lxc-net` (no IPv6 NAT in the kernel), `droidian-fpd` (waits for a HIDL fingerprint service, the vendor image has only AIDL) and `iio-sensor-proxy` (sensorfw cannot reach the sensors service) failed in the recorded Droidian session. `device/install.sh` masks or reconfigures the last three and masks `ofono` (so no calls, texts or mobile data), which was run on an installed system on 2026-12-19: after a restart no unit had failed (`ModemManager` is inactive, not failed). Not yet checked from a clean install. A loaded kernel driver alone does not prove the corresponding userspace feature.
- Plasma Mobile runs on Wayfire with the navigation/keyboard patches, but the window manager crashed twice.
- `bluebinder` (Bluetooth over the Android binder) restarts in a loop on Droidian with Phosh (about 2000 times in 10 h on 2026-12-15); `device/install.sh` now masks it, so Bluetooth does not work. Update 2026-12-22: a patched `bluebinder` brought Bluetooth up and pairing worked (owner); see the Device-Distro Map.
- Current installation scripts collect manually applied fixes; a clean installation using them has not been verified end to end.
- The display once stayed black after the idle blank and a reboot; a home screen restart brought it back. Not reproduced since.
- The default password is `1234`. Change it.
- `vendor_boot` built with the new module list has not been flashed yet. The tested image had the four modules appended by hand.

## Battery and storage (2026-12-20)

- Battery: `/sys/class/power_supply/battery` reports capacity, voltage and current. Unplugged: `Discharging`, `usb` offline, 120 to 160 mA idle with spikes to about 1.3 A under load. Plugged in: `Charging` at about 1.3 A from a wall charger. Quirks: `charge_full_design` reads 499000 against 4998000 for `charge_full` (a missing digit in the driver), and `primary_chg` says Full while `battery` says Charging at 100%.
- The kernel log is flooded with `mt6375_adc_read_channel` lines, many per second.
- Storage: the root disk is the installer's 8 GB `rootfs.img` on the data partition. A fresh install reached 100% (2.9 MB free) with a 707 MB apt cache, an 820 MB journal, Flatpak apps (1.6 GB) and a camera video. Cleared with `apt-get clean` and `journalctl --vacuum-size=100M`. The installer already has a grow step (TUI Step 10, `common/installer/grow-system.py`, build sizes 8 to 32 GB), but nothing tells people to use it; it has not been run on the test phone yet. Update 2026-12-22: the script was run on the test phone (8 GB to 97 GB, over SSH), and the docs and installer now offer it.

## Brightness and suspend (2026-12-20)

- Brightness: the backlight is `/sys/class/leds/lcd-backlight` (`max_brightness` 4095); there is no `/sys/class/backlight` device. Writing 25%, 50% and 100% changed the screen, and the pull-down slider works (owner).
- Suspend: only `s2idle` exists (`/sys/power/mem_sleep`). The RTC (`mt6685-rtc`) can wake it with `wakealarm` once `device/power/wakeup` is `enabled`; the power button also wakes it.
- What blocks sleep: with the cable in, `clkchk` lists `usb_ck`, `ssusb_xhci_ck`, `univpll` and `perao_usb_*` and fails the `noirq` stage (`pdchk` can fail it too); with the screen on, it lists `mm_smi_common` and `mminfra_gce*`. Both return -1 and the kernel stays awake, harmlessly.
- Result: cable out, screen off via the power button, sleep on the first try; woke on the power button after 14 s; Wi-Fi, `pacman-sound.service` and a played tone all came back, with no restart.
- Not tested: long sleeps, battery drain while asleep, wake by a call or notification.

## Dual-boot layout on the test phone (2026-12-23)

- `userdata` was shrunk to 48 GiB and a 59.87 GiB `linux` partition added. Droidian boots from slot b, with its root on LVM (`droidian`/`droidian-rootfs`) on `linux`.
- Droidian uses the `_a` vendor partitions in `super`, so `super` must not be wiped.
- The fallback that would check and resize `userdata` was removed from that phone's `vendor_boot_b`.
- Android on the smaller `userdata` has not been set up. The layout was made by hand; no script builds it.

## Recovery, `misc` and TWRP (2026-12-25)

- There is no recovery partition. Recovery is a ramdisk in the `vendor_boot` of the active slot.
- Since 2026-12-26 slot `a` of the test phone holds Arch, not TWRP ([the boot-slot route](../../arch/README.md#the-boot-slot-route)).
- `misc` holds two separate records: the boot command at byte 0 and the A/B slot record at byte 2048.
- TWRP 0.1 from [sidharthify's release](https://github.com/sidharthify/twrp_device_nothing_pacman/releases/tag/0.1) started from `vendor_boot_a` with stock 2.6 `boot`, `init_boot`, `dtbo` and verification disabled. Touch worked.
- The computer saw nothing over USB until **Mount → Disable MTP** and a replug (probably the fix; not repeated). `adb` then worked, and TWRP's modules loaded on the 5.15.104 kernel without symbol errors.
- TWRP cleared the recovery request. Writing `misc` from TWRP over `adb` brought Droidian back up on slot b.

## Hardware checklist

What works, what is broken and what is left: [Device-Distro Map](../../DEVICE_DISTRO_MAP.md#feature-test-matrix).

## Ubuntu Touch observations (2026-12-13)

Ubuntu Touch 24.04 on Droidian's boot images and kernel.

| Observation | Note |
|---|---|
| `odm` not mounted gives a `/odm/etc` symlink loop and a NULL VINTF manifest | black logo until mounted |
| `aw32280_is_chg_enabled` NULL pointer dereference in `aw32280_charger` | random panic about 17 to 47 seconds after boot |
| `hwcomposer` logs `failed to waitNextVsync: -1` many times a second | suspected cause of lag, unproven |
| Stock overlay values | rounded corner radius 132 px; centred camera cutout ending about 92 px down |
| Some files copied to the data partition on first boot were all zeros | likely the panic above, unproven |

## Missing modules (task K4)

## Decisions log

| Date | Decision | Why |
|---|---|---|
