<p align="center">
  <img src="droidian/docs/assets/banner.svg" alt="Linux on Nothing Phone (2a): five experimental distro bring-ups, recorded device results" width="100%">
</p>

<p align="center">
  <a href="https://github.com/DaRipper91/nothing-2a-linux"><img alt="Device: Nothing Phone (2a) pacman" src="https://img.shields.io/badge/device-Nothing_Phone_(2a)__%7C__pacman-141814?style=flat-square&labelColor=0B0D0A&color=FFB020"></a>
  <a href="common/kernel/debian/kernel-info.mk"><img alt="Kernel: 5.15 GKI mt6886" src="https://img.shields.io/badge/kernel-5.15__GKI__mt6886-141814?style=flat-square&labelColor=0B0D0A&color=7FE7D6"></a>
  <a href="droidian/config/pacman.env"><img alt="Vendor: NothingOS 2.6 API 33" src="https://img.shields.io/badge/vendor-NothingOS_2.6__API33-141814?style=flat-square&labelColor=0B0D0A&color=7CFF6B"></a>
  <a href="droidian/scripts/lib.sh"><img alt="Safety: DRY_RUN default" src="https://img.shields.io/badge/safety-DRY__RUN%3D1__default-141814?style=flat-square&labelColor=0B0D0A&color=FF5A3D"></a>
  <a href="droidian/SETUP_GUIDE.md"><img alt="Bring-up: 3 gates" src="https://img.shields.io/badge/bring--up-3__gates-141814?style=flat-square&labelColor=0B0D0A&color=FFB020"></a>
</p>

# Linux on Nothing Phone (2a)

**Linux on a real Nothing Phone (2a): codename `pacman`, MediaTek MT6886.**  
Droidian, Ubuntu Touch, Sailfish OS, FuriOS and Arch Linux ARM have booted on the test phone, all experimentally. What works, what is broken and what is left: [Device-Distro Map](DEVICE_DISTRO_MAP.md).
The repository contains kernel packaging, device patches, preparation scripts and evidence from the test phone. Droidian’s host flashing scripts default to dry-run; the other distro scripts modify image files directly and must be used according to their own instructions.

| Build | Folder | Interface |
|---|---|---|
| **Droidian** | [`droidian/`](droidian/) | Phosh, or KDE Plasma Mobile |
| **Ubuntu Touch** | [`ubuntu-touch/`](ubuntu-touch/) | Lomiri |
| **Sailfish OS** | [`sailfish/`](sailfish/) | Lipstick (Silica) |
| **FuriOS** | [`furios/`](furios/) | Phosh |
| **Arch Linux ARM** | [`arch/`](arch/) | KDE Plasma or Sway |

> 🎯 **The goal:** each distro installs, boots and works by itself. Where that stands and the plan: [project handbook](PROJECT_HANDBOOK.md). Working rules: [AGENTS.md](AGENTS.md).

> 📘 **Start here: the [Master Handbook](droidian/docs/HANDBOOK.md)** ([PDF](droidian/docs/HANDBOOK.pdf)). Installation step by step, troubleshooting by symptom (black screen, boot loops, no SSH, flashing and build errors), how the port works, and a command reference. Each procedure is marked proven, assembled or untested. The [Device-Distro Map](DEVICE_DISTRO_MAP.md) tracks status, known failures and what remains for every distro. The handbook covers the Droidian installation and shared boot stack; follow each distro’s own README for its preparation and switching behavior.

It is built for two audiences at once: the human holding the device, and the agent executing kernel/adaptation work through PRs. The rules are in [`AGENTS.md`](AGENTS.md); [`AGENT_BRIEF.md`](droidian/AGENT_BRIEF.md) is the original Droidian task plan.

<p align="center">
  <img src="droidian/docs/assets/mascot-transform.gif" alt="Dated evidence summary for Droidian, Ubuntu Touch, Sailfish OS, FuriOS and Arch Linux ARM; limitations remain visible" width="100%">
</p>

[Static version](droidian/docs/assets/mascot-transform.svg)

> Illustrated summary of recorded device results. The [screenshots](#screenshots), distro notes and [release inventory](#release-downloads) provide the supporting evidence; this animation is not a live device session. The diagrams and animations show results recorded on 2026-12-14; for current status see the [Device-Distro Map](DEVICE_DISTRO_MAP.md).

<p align="center">
  <img src="droidian/docs/assets/divider.svg" alt="section divider" width="100%">
</p>

## Testing a build

Asked to test Droidian on your own phone? Start with [the testing guide](droidian/TESTING.md). AI assistants: [tester brief](droidian/AI_TESTER_BRIEF.md).

## Installation scope and limits

- **Experimental device ports.** A working session on the test phone does not prove a fresh build or installation. Droidian’s guarded flash scripts require `DRY_RUN=0` and confirmation for writes. The other distro preparation and setup scripts do not share those guards.
- **Not a generic Droidian device tree.** Values are pinned to Nothing Phone (2a) / `pacman` / MT6886 / Nothing OS 2.6: an Android 14 system on an Android 13 vendor (API 33, VNDK 33). A real device check in [`docs/DEVICE_NOTES.md`](droidian/docs/DEVICE_NOTES.md) must confirm or correct each `[VERIFY]` before trusting it.
- **Not a bootloader gamble.** [`scripts/45-flash-stock.sh`](droidian/scripts/45-flash-stock.sh) hard-refuses `preloader` and `lk`. mtkclient is treated as broken for this device (its download agent is rejected with `DAA_SIG_VERIFY_FAILED`); Nothing's signed download path is the documented escape hatch.
- **Not "flash and pray".** Back up partitions before flashing, preserve the recovery slot, and record evidence at each bring-up gate before advancing to the next stage.

## Core pillars

- **Real device stack, no fantasy layers.** Stock Nothing OS 2.6 vendor (API 33) stays underneath; the Nothing 5.15 GKI kernel carries Halium/Droidian config; Droidian, Ubuntu Touch, Sailfish OS, FuriOS and Arch use rootfs image files on `userdata`. Fedora 45 also boots from slot `a` as an early experiment ([notes](fedora/README.md)); Fedora in distrobox remains an untested optional plan. See [the stack](#stack).
- **Droidian host scripts default to dry-run.** [`config/pacman.env`](droidian/config/pacman.env) sets `DRY_RUN="${DRY_RUN:-1}"`; [`scripts/lib.sh`](droidian/scripts/lib.sh) makes every `run()` print before it acts, and `confirm()` requires typing `YES` for real destructive actions. Set `DRY_RUN=0` only when you mean it. Exception: `60-build-userdata.sh` has no dry run. It acts at once and deletes the previous images in its output folder.
- **Droidian’s partition-writing entry points.** [`scripts/40-flash.sh`](droidian/scripts/40-flash.sh) and [`scripts/45-flash-stock.sh`](droidian/scripts/45-flash-stock.sh) provide the guarded kernel/rootfs/restore and stock-flash paths. [`scripts/50-fedora-distrobox.sh`](droidian/scripts/50-fedora-distrobox.sh) runs on the phone and installs packages there; [`scripts/55-device-fixes.sh`](droidian/scripts/55-device-fixes.sh) installs modules and config over SSH on a phone already running Droidian; distro preparation and setup scripts also write image or system files directly; consult their READMEs before running them.
- **A/B slots treated as a safety system.** Droidian targets `FLASH_SLOT`; OrangeFox recovery (inside `vendor_boot`) stays on `RECOVERY_SLOT`. The kernel flash aborts when `FLASH_SLOT == RECOVERY_SLOT`.
- **Agent-ready, evidence-first.** [`AGENTS.md`](AGENTS.md) holds the rules; [`AGENT_BRIEF.md`](droidian/AGENT_BRIEF.md), the original task plan, defines K/A/D task lanes, STOP gates, and a no-guessing rule; live device facts accumulate in [`docs/DEVICE_NOTES.md`](droidian/docs/DEVICE_NOTES.md).

## Contents

- [Builds](#linux-on-nothing-phone-2a)
- [Screenshots](#screenshots)
- [Release downloads](#release-downloads)
- [Stack](#stack)
- [Bring-up gates](#bring-up-gates)
- [Quickstart](#quickstart)
- [Ubuntu Touch](#ubuntu-touch)
- [The flash paths](#the-flash-paths)
- [Scripts & config](#scripts--config)
- [Repo map](#repo-map)
- [Agent / build-debug docs](#agent--build-debug-docs)
- [Hardware status](#hardware-status)
- [Recovery & restore](#recovery--restore)
- [Contributing / local checks](#contributing--local-checks)
- [Visual assets and evidence](#visual-assets-and-evidence)
- [👑 Thank you, Queen Dee](#-thank-you-queen-dee-)

<p align="center">
  <img src="droidian/docs/assets/divider.svg" alt="section divider" width="100%">
</p>

## Screenshots

<p align="center">
  <a href="assets/linux-distros.mp4"><img src="assets/linux-distros-poster.jpg" alt="Video: six Linux distros on one Nothing Phone (2a)" width="720"></a>
</p>

<p align="center"><em>Showcase video, one minute: <a href="assets/linux-distros.mp4">six distros on one phone</a>.</em></p>

Captured on a real Nothing Phone (2a). Select a screenshot to view it at full size. Build status and known limitations are listed above.

### Droidian

<p align="center">
  <a href="droidian/docs/assets/screenshots/3-droidian-plasma-mobile-lockscreen.png"><img src="droidian/docs/assets/screenshots/3-droidian-plasma-mobile-lockscreen.png" alt="Droidian: Plasma Mobile lock screen" width="220"></a>
</p>

### FuriOS

<p align="center">
  <a href="droidian/docs/assets/screenshots/4-furios-terminal-clean.png"><img src="droidian/docs/assets/screenshots/4-furios-terminal-clean.png" alt="FuriOS: retouched terminal preview (terminal error text cleared for presentation)" width="220"></a>
</p>

Retouched terminal preview: terminal error text was cleared for presentation (the unedited original capture is retained separately). FuriOS boot, touch and Wi-Fi status are supported by separate device observations.

### Sailfish OS

<p align="center">
  <a href="droidian/docs/assets/screenshots/8-sailfish-about-nothing-phone-2a.png"><img src="droidian/docs/assets/screenshots/8-sailfish-about-nothing-phone-2a.png" alt="Sailfish OS: About page on Nothing Phone (2a)" width="220"></a>
</p>

### Ubuntu Touch

<p align="center">
  <a href="droidian/docs/assets/screenshots/11-ubuntu-touch-about-nothing-phone-2a.png"><img src="droidian/docs/assets/screenshots/11-ubuntu-touch-about-nothing-phone-2a.png" alt="Ubuntu Touch: About page on Nothing Phone (2a)" width="220"></a>
</p>

### Arch Linux ARM

<p align="center">
  <a href="arch/README.md"><img src="arch/screenshots/sway-home.png" alt="Arch Linux ARM: Sway home screen with touch dock on the Nothing Phone (2a)" width="220"></a>
  <a href="arch/README.md"><img src="arch/screenshots/sway-launcher.png" alt="Arch Linux ARM: touch app grid" width="220"></a>
  <a href="arch/README.md"><img src="arch/screenshots/sway-keyboard.png" alt="Arch Linux ARM: on-screen keyboard below the dock" width="220"></a>
</p>

Arch Linux ARM boots from slot `a` beside Droidian, with a touch desktop (Sway, or KDE Plasma,
slowly). On the test phone (2026-12-26):

- **Graphics:** Sway draws on the Mali GPU with a closed-source library you download yourself; apps
  draw on the CPU.
- **Touch desktop:** a top bar with a quick-settings panel, a dock, an app grid and an on-screen
  keyboard. Much of the panel and grid has not been tried by touch yet.
- **Works:** screen and touch, on-screen keyboard, Wi-Fi, SSH over USB, speaker, earpiece and
  microphone, volume keys, and a battery percentage.
- **Missing or unchecked:** no acceleration for apps; no keyboard on the login screen, so it logs
  in by itself; the earpiece is switched by a command; battery not checked while running down;
  Bluetooth, mobile data and camera untested.
- **Not an easy install:** done only on a phone that already had the Droidian dual-boot layout,
  never from stock. Sound needs a patched audio module built on a computer; **the unpatched one
  crashes the kernel when playback starts**.

Read the [Arch notes](arch/README.md) before trying it. The
[work-in-progress release](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/arch-20261214-wip)
predates all of this.

### Fedora

<p align="center">
  <a href="fedora/README.md"><img src="fedora/screenshots/home.png" alt="Fedora: Wayfire home screen with touch dock on the Nothing Phone (2a)" width="220"></a>
  <a href="fedora/README.md"><img src="fedora/screenshots/cube.png" alt="Fedora: desktop cube half way through a turn" width="220"></a>
  <a href="fedora/README.md"><img src="fedora/screenshots/keyboard.png" alt="Fedora: Sway with the on-screen keyboard" width="220"></a>
</p>

Fedora 45 boots from slot `a` in place of Arch, with a Wayfire desktop cube, Sway, or GNOME. It is
the newest and least tested system here: no Wi-Fi or sound yet, and the scripts that built it are
not in the repository. Read the [Fedora notes](fedora/README.md).

## Release downloads

Releases are experimental pre-releases. What each one holds and its limits: [Published releases](DEVICE_DISTRO_MAP.md#published-releases).

<p align="center">
  <img src="droidian/docs/assets/demo-dry-run.gif" alt="Illustrated release artifact inventory: Droidian modules, outdated Ubuntu Touch rootfs, and source scripts for Sailfish OS, FuriOS and Arch" width="100%">
</p>

[Static version](droidian/docs/assets/demo-dry-run.svg)

The gallery shows the manually prepared test phone. It does not establish that the release downloads reproduce those results without the documented fixes.

## Stack

<p align="center">
  <img src="droidian/docs/assets/sec-stack.svg" alt="01 Software Stack" width="100%">
</p>

<p align="center">
  <img src="droidian/docs/assets/stack.svg" alt="Shared Nothing 5.15 boot stack with four Android-HAL mobile interfaces and Arch native KMS; Fedora container untested" width="100%">
</p>

| Layer | What lives here | Where it lands | Source of truth |
|---|---|---|---|
| Fedora (untested plan) | Optional `dnf`, user apps, exported desktop entries | Proposed distrobox container on Droidian | [`scripts/50-fedora-distrobox.sh`](droidian/scripts/50-fedora-distrobox.sh) |
| Droidian userspace | Debian trixie + Phosh or Plasma Mobile + adaptation package | `userdata` | [`scripts/60-build-userdata.sh`](droidian/scripts/60-build-userdata.sh) |
| Halium / libhybris | Android HAL bridge | Droidian side + vendor blobs | [`AGENT_BRIEF.md`](droidian/AGENT_BRIEF.md), [`docs/DEVICE_NOTES.md`](droidian/docs/DEVICE_NOTES.md) |
| Kernel (ours) | Nothing 5.15 GKI + Halium/Droidian config | `boot` / `init_boot` / `vendor_boot` / `vbmeta` | [`common/kernel/debian/kernel-info.mk`](common/kernel/debian/kernel-info.mk), [`common/kernel/droidian/pacman.config`](common/kernel/droidian/pacman.config) |
| Stock vendor (untouched) | Nothing OS 2.6 vendor, VNDK 33, firmware bits | `vendor*`, `dtbo`, firmware partitions | [`config/pacman.env`](droidian/config/pacman.env), [`docs/DOWNLOADS.md`](droidian/docs/DOWNLOADS.md) |
| Hardware | MT6886 / Dimensity 7200 Pro, A/B slots, fastbootd | physical device | [`scripts/00-preflight.sh`](droidian/scripts/00-preflight.sh) |

<p align="center">
  <img src="droidian/docs/assets/fedora-stack.gif" alt="Patch and build evidence summary: shared kernel, display fixes, drivers and distro preparation; Fedora distrobox remains untested" width="100%">
</p>

[Static version](droidian/docs/assets/fedora-stack.svg)

<p align="center">
  <img src="droidian/docs/assets/config-merge.svg" alt="Declared kernel config merge order from GKI through Halium, Droidian and device fragments; check-fragments.py checks generated settings" width="100%">
</p>

## Bring-up gates

<p align="center">
  <img src="droidian/docs/assets/sec-gates.svg" alt="02 Bring-Up Gates" width="100%">
</p>

<p align="center">
  <img src="droidian/docs/assets/gates.svg" alt="Bring-up gates: Gate 1 kernel boots with telnet, Gate 2 Droidian SSH works, Gate 3 Phosh touch works" width="100%">
</p>

| Gate | Pass means | Required evidence |
|---|---|---|
| **Gate 1** — kernel boots | Our kernel boots and USB debug networking comes up | host `dmesg -w` / `ip -br link`, telnet shell at `192.168.2.15`, saved `dmesg` under `docs/logs/` |
| **Gate 2** — Droidian boots | Droidian rootfs boots and SSH answers | `ssh droidian@10.15.19.82` (verify address via `ip neigh` if needed); change default password `1234` immediately |
| **Gate 3** — UI usable | Phosh renders on screen and touch responds | screen + touch confirmation; then proceed through the [feature test matrix in the Device-Distro Map](DEVICE_DISTRO_MAP.md#feature-test-matrix) |

Do not commit the Gate 1 log: `docs/logs/` is not ignored by git. Remove serial numbers, IMEI, MAC addresses and network names before sharing it.

These are Droidian bring-up checkpoints. For a fresh installation, stop at a failed checkpoint and capture logs before proceeding. The tested rootfs route copied the official API 33 image and devtools onto the data partition manually; it did not validate the full rootfs-builder/fastboot workflow. Arch has separate native-boot and panel-test evidence, with no desktop checkpoint passed.

<p align="center">
  <img src="droidian/docs/assets/divider.svg" alt="section divider" width="100%">
</p>

## Quickstart

<p align="center">
  <img src="droidian/docs/assets/sec-quickstart.svg" alt="03 Quickstart and Pipeline" width="100%">
</p>

<p align="center">
  <img src="droidian/docs/assets/pipeline.svg" alt="Build and device evidence pipeline distinguishing observed manual fixes from unverified rebuilds and guarded Droidian flashing" width="100%">
</p>

Installer menu: `python3 common/installer/tui.py` (run from the repository root). See the [installer README](common/installer/README.md) and the [testing guide](droidian/TESTING.md).

### 0) Requirements

| Need | Why | Notes |
|---|---|---|
| x86_64 Linux build host for the configured containers | `BUILD_IMAGE` and `ROOTFS_IMAGE` are pinned to amd64 | ~60 GB free. An Asahi ARM64 MacBook was used for USB diagnostics and preparation; that does not validate these container builds natively on ARM64 |
| `git`, `docker` / container engine, `adb`, `fastboot`, `python3`, `sha256sum` | preflight / build / flash checks | [`scripts/00-preflight.sh`](droidian/scripts/00-preflight.sh) verifies tool presence |
| Image build (`60-build-userdata.sh`) | `unzip`, `tar`, `ar`, `fuse2fs`, `fusermount3`, `mountpoint`, `debugfs`, `e2fsck`, `resize2fs`, `mke2fs`, `img2simg`, `sha256sum` | only to build the userdata image |
| Unlocked Nothing Phone (2a) | fastboot flashing required | unlocking wipes all user data |
| Nothing OS 2.6 firmware (`U2.6-241021-2253`) | vendor API 33 matches `DROIDIAN_API=33` | keep `SHA256SUMS` alongside images |
| Backup target (second disk / cloud) | `nvram`, `nvdata`, `nvcfg`, `protect1`, `protect2` are irreplaceable | IMEI and radio calibration have no restore image |

### 1) Configure

```bash
git clone https://github.com/DaRipper91/nothing-2a-linux.git
cd nothing-2a-linux/droidian   # the Droidian commands below run from here
$EDITOR config/pacman.env
```

Keep the `${NAME:-value}` form of each line and change only the value after `:-`, or set the variable on
the command line. The installer overrides `FLASH_SLOT` and `RECOVERY_SLOT` through the environment and
needs this form. It installs to slot a. Set `KERNEL_FORK`; `FLASH_SLOT` (`a`); `RECOVERY_SLOT` (`b`, or
`none` if you keep no custom recovery). Leave `STOCK_FIRMWARE_DIR` as shipped unless your firmware is
elsewhere, then give a full path.

### 2) Preflight (read-only; expects Android over adb)

```bash
./scripts/00-preflight.sh
```

If a required tool is missing, preflight stops at once. Example from a host without Docker:

```text
[info] Host checks
[fail] missing tools: docker
```

With a phone attached over adb, preflight prints Android release, build, vendor manufacturer/model/device, active slot, verified-boot state, and vendor API level — and warns when `vendor API != DROIDIAN_API`.

### 3) Backup before anything risky

```bash
./scripts/05-backup-partitions.sh            # dry run — prints what it would copy
INCLUDE_SUPER=1 DRY_RUN=0 ./scripts/05-backup-partitions.sh  # include super for stock undo
```

The default backup omits `super`, `userdata` and low-level block aliases/OTP. `INCLUDE_SUPER=1` adds the roughly 9 GB `super.img` required by `45-flash-stock.sh undo`; it still does not back up user data. Copy the backup folder to a second location. Repeat after the Android 14 downgrade; that second backup is your restore point for every later step. On the test phone the 2.6 stock system did not finish booting, so this may not be possible: keep the backup from before the downgrade.

### 4) Kernel prep / inspect / build

```bash
./scripts/10-prepare-kernel.sh               # dry run
DRY_RUN=0 ./scripts/10-prepare-kernel.sh     # clone Nothing kernel/modules, lay down Droidian packaging + fragments

DRY_RUN=0 ./scripts/20-inspect-stock.sh       # pulls /proc/config.gz + cmdline + module lists; unpacks stock images
DRY_RUN=0 ./scripts/30-build-kernel.sh        # releng-build-package inside quay.io/droidian/build-essential
```

Build outputs land in `$PACKAGES_DIR/*.deb` and `$WORK_ROOT/images/{boot,init_boot,vendor_boot,vbmeta}.img`, plus `$WORK_ROOT/images/kernel.config` for diffing against stock.

### 5) Flash (manual, deliberate)

```bash
adb reboot bootloader
./scripts/40-flash.sh kernel             # review planned writes and configured slot checks
DRY_RUN=0 ./scripts/40-flash.sh kernel   # checks actual fastboot product; type YES to confirm
fastboot reboot
```

For the planned sequence — stock downgrade, adaptation / rootfs and Gate 2 / Gate 3, plus the untested optional Fedora container — follow [`SETUP_GUIDE.md`](droidian/SETUP_GUIDE.md). It defines the exact order and every stop condition.

<p align="center">
  <img src="droidian/docs/assets/divider.svg" alt="section divider" width="100%">
</p>

### 6) From a booted Droidian to a working screen

The full step-by-step, with troubleshooting, is in the **[Master Handbook](droidian/docs/HANDBOOK.md)**.

A root filesystem installed by the older manual route boots with a black screen until steps 3 and 4 are done.

1. **Install the Droidian root filesystem.** `scripts/60-build-userdata.sh` builds a userdata image on the computer from Droidian's official API 33 files, with the fixes included; such an image has been installed and booted on the test phone. For sound, run `DRY_RUN=0 ./scripts/34-build-audio.sh` first. The full route from stock Nothing OS has been run once, by an outside tester (2026-12-22). Put the two zips named in [`downloads.sha256`](droidian/downloads.sha256), from `https://github.com/droidian-images/droidian/releases/download/droidian/101.20261023`, in `workshop/downloads/droidian-101.20261023/`, and have exactly one `linux-image` deb from the kernel build in the packages folder. The image already carries the GPU and Wi-Fi drivers, the modules and the shared fixes (your `32-build-mali.sh` output if present, otherwise the prebuilt copy). Skip steps 3 and 4. For Bluetooth, run `36-build-bluebinder.sh` before building ([known limit](droidian/docs/KNOWN_ISSUES.md)).
2. **Connect over USB.** With devtools installed the phone answers SSH at `droidian@10.15.19.82`. The default password is `1234`: change it. `60-build-userdata.sh` can set it at build time (`PASSWORD_HASH`), add SSH keys (`SSH_KEYS`), leave SSH out (`SSH=off`) or accept keys only (`SSH_PASSWORD=off`).
3. **Manual-route installs only: build the GPU driver** on the build host:
   ```bash
   DRY_RUN=0 ./scripts/32-build-mali.sh
   ```
   Prebuilt copies for kernel `5.15.104-nothing-pacman` are in [`common/drivers/`](common/drivers/).
4. **Install the fixes** (modules, composer overlay, `odm` mount, boot-time loader), then reboot the phone:
   ```bash
   DRY_RUN=0 ./scripts/55-device-fixes.sh
   ```

`55-device-fixes.sh` collects fixes that were first applied by hand on the test phone; the script itself has not yet been run against a device (its `install.sh` was run by hand on 2026-12-19). Sound (speaker, earpiece and built-in microphone) works on the test phone: it needs the audio module from `34-build-audio.sh`, and `pacman-sound.service` loads the drivers at startup. The volume keys work; headphones are untested. See [`docs/DEVICE_NOTES.md`](droidian/docs/DEVICE_NOTES.md) for what each fix does.

### 7) Wi-Fi and Bluetooth

Build the drivers with `DRY_RUN=0 ./scripts/33-build-connsys.sh`. The radio needs **both** drivers, even for Wi-Fi alone. `pacman-wifi.service` loads them at boot (Wi-Fi came back after two restarts on 2026-12-19; Bluetooth needs a patched `bluebinder`; see the [Device-Distro Map](DEVICE_DISTRO_MAP.md)), and [`common/wifi-up.sh`](common/wifi-up.sh) loads them by hand. See [SOP-14](droidian/docs/HANDBOOK.md#sop-14-wi-fi-and-bluetooth-).

## Ubuntu Touch

Ubuntu Touch boots to Lomiri on the 2a. It borrows Droidian's boot images, so **install Droidian first**:

1. Move Droidian's `rootfs.img` on the data partition aside:

   ```sh
   # in Droidian, only while rootfs.img is Droidian's
   test -e /userdata/rootfs.img && test ! -e /userdata/droidian-rootfs.img && sudo mv /userdata/rootfs.img /userdata/droidian-rootfs.img
   ```

   To go back to Droidian, from Ubuntu Touch:

   ```sh
   test ! -e /userdata/rootfs.img && test -e /userdata/droidian-rootfs.img && sudo mv /userdata/droidian-rootfs.img /userdata/rootfs.img && sudo reboot
   ```

   Neither command has been run as written.
2. Download `ubuntu.img.zst` from the [releases page](https://github.com/DaRipper91/nothing-2a-linux/releases), decompress it, and put it there as `ubuntu.img`.
3. Restart.

**The published system image is a debugging build: USB debugging (ADB) accepts any computer without asking. Do not use it as an everyday system.**

> **Do not flash the boot images in `ubuntu-touch/images/`.** They boot-looped, and the cause is not known.

The published image predates the current fixes, so read [`ubuntu-touch/README.md`](ubuntu-touch/README.md) before trying it: what works, what does not, and the fixes it needs. Optional extras (screen fit, writable system, an update picker) are in [`ubuntu-touch/tweaks/`](ubuntu-touch/tweaks/README.md).

## The flash paths

<p align="center">
  <img src="droidian/docs/assets/sec-flash.svg" alt="04 Flash Paths and A/B Slots" width="100%">
</p>

<p align="center">
  <img src="droidian/docs/assets/slots.svg" alt="A/B slot map showing Droidian flashed to slot A and OrangeFox recovery kept on slot B, with protected partitions marked" width="100%">
</p>

```text
$ ./scripts/40-flash.sh
[fail] usage: scripts/40-flash.sh kernel | rootfs <image> | restore <dir> | restore-recovery <dir>

$ ./scripts/45-flash-stock.sh
[fail] usage: scripts/45-flash-stock.sh os | firmware | undo <backup-dir>
```

| Command | What it does | Risk class |
|---|---|---|
| `./scripts/40-flash.sh kernel` | Flashes `boot`/`init_boot`/`vendor_boot`/`vbmeta` to `FLASH_SLOT`, then sets that slot active | **Yes** — phone write. Aborts if `FLASH_SLOT == RECOVERY_SLOT`; aborts on wrong fastboot product. |
| `./scripts/40-flash.sh rootfs <image>` | Flashes the Droidian userdata image | **Yes** — wipes `userdata`. |
| `./scripts/40-flash.sh restore <dir>` | Restores backed-up boot set to `FLASH_SLOT` over fastboot | **Yes** — phone write, but this is the escape hatch. |
| `./scripts/40-flash.sh restore-recovery <dir>` | Restores over adb from OrangeFox recovery | **Yes** — phone write; verifies sha256 after every `dd`. |
| `./scripts/45-flash-stock.sh os` | Downgrades slot A to Nothing OS 2.6 (boot set + logical partitions) | **Yes** — wipes data. Never touches `preloader`/`lk`. |
| `./scripts/45-flash-stock.sh firmware` | Optional firmware partitions (modem, tee, wifi, gz, ...) | **Riskier / untested mix.** Run only after stage 1 proves insufficient. |
| `./scripts/45-flash-stock.sh undo <backup>` | Replays stock backup images | **Yes** — recovery path. |

**Guards in Droidian’s host flashing code:**

- `DRY_RUN` defaults to `1` in [`config/pacman.env`](droidian/config/pacman.env).
- `run()` prints `[dry]` and skips execution unless `DRY_RUN=0` ([`scripts/lib.sh`](droidian/scripts/lib.sh)).
- `confirm()` requires the literal word `YES` for real destructive actions.
- `fb()` in [`scripts/45-flash-stock.sh`](droidian/scripts/45-flash-stock.sh) refuses `preloader*` / `lk*`.
- Kernel flash refuses when `FLASH_SLOT == RECOVERY_SLOT`.

## Scripts & config

| Script | Role | Writes to phone? |
|---|---|---:|
| [`scripts/00-preflight.sh`](droidian/scripts/00-preflight.sh) | Host tools, disk, docker, adb device identity / API / slot / root | no |
| [`scripts/05-backup-partitions.sh`](droidian/scripts/05-backup-partitions.sh) | Raw partition backup over adb root shell; sha256 verification | no (reads only) |
| [`scripts/10-prepare-kernel.sh`](droidian/scripts/10-prepare-kernel.sh) | Clones Nothing kernel + modules; applies Droidian packaging / fragments | no |
| [`scripts/20-inspect-stock.sh`](droidian/scripts/20-inspect-stock.sh) | Pulls stock config / cmdline / modules; unpacks boot images; writes report | no |
| [`scripts/30-build-kernel.sh`](droidian/scripts/30-build-kernel.sh) | Runs `releng-build-package` in the Droidian container; collects images | no |
| [`scripts/32-build-mali.sh`](droidian/scripts/32-build-mali.sh) | Builds matching Mali r38p1 GPU modules against the kernel output | no |
| [`scripts/33-build-connsys.sh`](droidian/scripts/33-build-connsys.sh) | Connectivity driver build recipe; current script unverified end to end | no |
| [`scripts/34-build-audio.sh`](droidian/scripts/34-build-audio.sh) | Builds the patched audio module | no |
| [`scripts/36-build-bluebinder.sh`](droidian/scripts/36-build-bluebinder.sh) | Builds the patched bluebinder | no |
| [`scripts/35-adaptation-rootfs.sh`](droidian/scripts/35-adaptation-rootfs.sh) | `init` / `package` / `add-kernel` / `index` / `rootfs` adaptation flow | no |
| [`scripts/40-flash.sh`](droidian/scripts/40-flash.sh) | kernel / rootfs / restore / restore-recovery | **YES** |
| [`scripts/45-flash-stock.sh`](droidian/scripts/45-flash-stock.sh) | stock `os` / `firmware` / `undo` | **YES** |
| [`scripts/50-fedora-distrobox.sh`](droidian/scripts/50-fedora-distrobox.sh) | Proposed podman + distrobox + Fedora setup; untested on the phone | no flashing, but installs packages on the phone |
| [`scripts/55-device-fixes.sh`](droidian/scripts/55-device-fixes.sh) | Sends modules, overlay and boot services over SSH; current installer unverified on device | **YES**, installs system files |
| [`scripts/60-build-userdata.sh`](droidian/scripts/60-build-userdata.sh) | Builds the userdata image on the computer (no dry run) | no |

Key knobs in [`config/pacman.env`](droidian/config/pacman.env): `KERNEL_FORK`, `KERNEL_BRANCH`, `DROIDIAN_API`, `FASTBOOT_PRODUCT`, `FLASH_SLOT`, `RECOVERY_SLOT`, `STOCK_FIRMWARE_DIR`, `DRY_RUN`.

## Repo map

```text
.
├── README.md                  # this file
├── DEVICE_DISTRO_MAP.md       # the only place for status
├── common/                    # hardware layer every distro shares
│   ├── sparse/                # files installed on the phone
│   ├── kernel/                # kernel packaging, config fragments, patches
│   ├── drivers/               # prebuilt GPU, Wi-Fi and Bluetooth modules
│   ├── patches/               # vendor driver patches
│   ├── keys/                  # public keys for the build containers
│   ├── udev/                  # device permission rules
│   ├── installer/             # Python installer
│   └── installer-go/          # Go installer
├── droidian/                  # the Droidian build (run its commands from here)
│   ├── SETUP_GUIDE.md         # ordered operator guide (gates + restore)
│   ├── AGENT_BRIEF.md         # agent rules + K/A/D task lanes
│   ├── config/pacman.env      # numbered Droidian host-script configuration
│   ├── scripts/               # 00-preflight ... 60-build-userdata, tools/
│   ├── device/                # Droidian-only installer and Plasma patches
│   ├── docs/                  # HANDBOOK (.md/.pdf), guides, device notes, assets
│   ├── team/                  # team service / timer
│   └── third_party/           # reference material under its own licences
├── sailfish/                  # Sailfish OS build and extras scripts, notes
├── furios/                    # FuriOS build and extras scripts
├── arch/                      # Arch Linux ARM experiment
└── ubuntu-touch/              # Ubuntu Touch
    ├── images/                # boot images (they loop, do not flash) and checksums
    ├── port/                  # device settings, overlay fixes, build script
    ├── tweaks/                # screen fit, writable system, update picker
    └── kernel/                # AppArmor fragment and build script
```

## Agent / build-debug docs

<p align="center">
  <img src="droidian/docs/assets/sec-agents.svg" alt="05 Agent Lanes and Docs Suite" width="100%">
</p>

<p align="center">
  <img src="droidian/docs/assets/agent-lanes.svg" alt="Agent task lanes K, D, and A from AGENT_BRIEF.md separated from physical hardware flashing by human STOP gates" width="100%">
</p>

The docs suite carries guardrails and templates for the humans and agents doing the porting work:

- [Architecture & invariants](droidian/docs/architecture.md) — what must remain true while porting.
- [Build & inspect kernel](droidian/docs/guides/build-kernel.md) — host build path, artifacts, config diff procedure.
- [Flash, backup & recovery](droidian/docs/guides/flash-and-recovery.md) — slot model, dry-run / YES flow, restore routes.
- [Agent task board (template)](droidian/docs/guides/agent-task-board.md) — K/A/D task tracking with evidence fields.
- [Debug log template](droidian/docs/guides/debug-log-template.md) — Gate 1 / boot failure capture without guesswork.
- [Master Handbook](droidian/docs/HANDBOOK.md) — install, troubleshooting, internals and reference ([PDF](droidian/docs/HANDBOOK.pdf)).
- [Docs index](droidian/docs/README.md) — map of the documentation tree.

## Hardware status

<p align="center">
  <img src="droidian/docs/assets/sec-hardware.svg" alt="06 Hardware Telemetry" width="100%">
</p>

What works, what is broken and what is left: [Device-Distro Map](DEVICE_DISTRO_MAP.md#feature-test-matrix).

## Recovery & restore

<p align="center">
  <img src="droidian/docs/assets/sec-recovery.svg" alt="07 Recovery and Escape Routes" width="100%">
</p>

<p align="center">
  <img src="droidian/docs/assets/recovery-matrix.svg" alt="Recovery and escape-hatch decision matrix mapping failure states to fastboot restore, OrangeFox slot B, and Nothing OS 2.6 stock restore, with hard-blocked preloader/lk/mtkclient lane" width="100%">
</p>

- **Kernel bad, userdata intact:** `DRY_RUN=0 ./scripts/40-flash.sh restore <android14-backup-dir>`. `restore` writes only `boot`, `init_boot`, `vendor_boot` and `vbmeta`. The downgrade also changes `dtbo`, `vbmeta_system`, `vbmeta_vendor`, the partitions inside `super` and user data, and `restore` puts none of those back. It suits a backup taken from the booted 2.6; a pre-downgrade backup over a 2.6 system is a mismatch whose boot result is untested.
- **Looping with no fastboot or recovery:** [boot-loop recovery](droidian/docs/guides/boot-loop-recovery.md).
- **Rescue slot needed:** `fastboot set_active <recovery slot>` then `fastboot reboot recovery`, or use `restore-recovery` over adb from OrangeFox. The slot you switch to needs a recovery of its own. If the phone loops after a slot change, a recovery request may still be pending in `misc`: see [a stale recovery command](droidian/docs/guides/boot-loop-recovery.md#fix-a-stale-recovery-command).
- **After userdata flash:** `45-flash-stock.sh os` puts the Nothing OS 2.6 images back and **erases all data**. 2.6 did not finish booting on the one test phone, cause unknown. **Do not run Nothing's `flash_all.sh`:** it writes `preloader` and `lk`, and a refused preloader can hard-brick the phone. `45-flash-stock.sh undo <backup>` is the only route that restores `super`, and it is untested.
- **Never rely on:** mtkclient preloader bypass on this device, or blind `preloader` / `lk` downgrades.

## Contributing / local checks

This is a hardware port kit. From the repository root, `just check` runs shell syntax, the Python tests (`test_gui.py` skips without PySide6), local link checks and, if the handbook changed, the PDF rebuild (needs the Python `markdown_it` package). CI runs only the Go installer checks. Manual static and safety checks:

```bash
cd droidian
for f in scripts/*.sh scripts/tools/team.sh; do bash -n "$f"; done   # shell syntax
./scripts/00-preflight.sh                                   # host / tool sanity (read-only)
./scripts/40-flash.sh                                       # prints guarded usage
python3 scripts/tools/check-fragments.py --help             # fragment checker entry
bash docs/assets/src/build.sh                               # regenerate visual assets
```

## Visual assets and evidence

The screenshots above document the test phone. Diagrams and animations summarize the recorded boot results, shared boot stack, applied patches and remaining limitations; they are not live telemetry or proof that an untested build script succeeds. Sources are in [`droidian/docs/assets/src/`](droidian/docs/assets/src/). Regenerate the derived visual assets from the `droidian/` directory:

```bash
bash docs/assets/src/build.sh
```

SVG sources and animation generators live in `docs/assets/src/`. Keep generated files synchronized with their sources, and read the [asset build instructions](droidian/docs/assets/README.md) before regenerating. Animated summaries must keep known limitations visible, offer a static SVG alternative, and identify illustrated content clearly. The Droidian, Sailfish OS and Ubuntu Touch gallery images are original device captures; the FuriOS image is a retouched terminal preview with terminal error text cleared for presentation (original retained separately); the Arch image is a photograph of the direct-panel color test.

Keep future edits evidence-based: if a value carries `[VERIFY]`, treat it as unproven until a real device check records it.

<p align="center">
  <img src="droidian/docs/assets/divider.svg" alt="section divider" width="100%">
</p>

<p align="center">
  <sub>Recorded device results · experimental builds · source and verification status in the distro READMEs</sub>
</p>

## 👑 Thank you, Queen Dee 💖

<p align="center">
  <img src="assets/dee/thank-you-dee.svg" alt="Heart monitor banner: thank you, Queen Dee, Deemer_Beamer" width="85%">
</p>

**Dear Dee (Deemer_Beamer),**

You have no idea why there is always another phone on the table, why a cable is stretched across the room, or why a black screen can completely take over my brain. Kernels, bootloaders and flashing might as well be another language, and you still always know the right thing to say.

And still, you stay cheerful. When I hold up a phone and say "**look, it works!**", you do your very best to be excited, even when the thing that "works" is a clock on a purple background. Trust me: it counts. Every bit of it.

That smile is the one part of this project nobody can download, build or flash. It is what makes the fifteenth failed attempt worth a sixteenth. If anything here ever boots for somebody else, a little of your patience is compiled into it.

In nerd terms: you are my one dependency that never breaks, my favorite process to leave running, and the only notification I never want to clear. Thank you, my Queen, for the cheer, the patience and every "ooh, nice!", and for loving the person who just can't leave well enough alone.

```console
$ systemctl status queen-dee
● queen-dee.service - Cheerful, patient, irreplaceable
     Active: active (cheering) since forever
```

*With all my love,*  
**DaRipper91**

## Credits

This project is mostly other people's work, put together for one phone.

| Project | What it gives this port |
|---|---|
| [Droidian](https://droidian.org) ([GitHub](https://github.com/droidian)) | The Debian-based system, root filesystem, devtools, kernel packaging and build containers |
| [Halium](https://halium.org) and [libhybris](https://github.com/libhybris/libhybris) | The layer that lets Linux use Android's hardware drivers |
| [Linux](https://kernel.org) and Android's common kernel | The kernel everything here runs on |
| [Debian](https://www.debian.org) | The distribution underneath |
| [Phosh](https://phosh.mobi) and phoc | The mobile interface and compositor |
| [KDE Plasma Mobile](https://plasma-mobile.org) and [Wayfire](https://wayfire.org) | The alternative interface and its compositor |
| [UBports](https://ubports.com) | Ubuntu Touch, Lomiri and the porting tools |
| [LineageOS](https://lineageos.org) | The base of Halium 13's Android container |
| [Nothing (NothingOSS)](https://github.com/NothingOSS) | Kernel and out-of-tree module sources for the 2a |
| MediaTek and Arm | The SoC drivers and the Mali GPU driver in those sources |
| [droidian-devices/common_fragments](https://github.com/droidian-devices/common_fragments) | Kernel configuration fragments |
| [mer-hybris/mer-kernel-check](https://github.com/mer-hybris/mer-kernel-check) | Kernel configuration checker |
| `aosp-kernel` notes in [`third_party/aosp-kernel`](droidian/third_party/aosp-kernel) | GKI kernel reference, under its own GPL-3.0 licence |
| [spike0en/nothing_archive](https://github.com/spike0en/nothing_archive) | Archived stock firmware |
| [OrangeFox Recovery](https://orangefox.download) and [Magisk](https://github.com/topjohnwu/Magisk) | Recovery and root used for backups |
| [Fedora](https://fedoraproject.org) and [distrobox](https://distrobox.it) | The proposed optional container; not yet demonstrated on this phone |

Our part is the patches and the porting work; the systems, the kernel and the drivers are theirs.

**Built by** [DaRipper91](https://github.com/DaRipper91), with assistance from Claude-Code (Anthropic), Antigravity (Google), Codex (OpenAI), GitHub Copilot (GitHub), and opencode (Various models).

**Contact:** [theripper81791@gmail.com](mailto:theripper81791@gmail.com)

The trademarks belong to their owners. This project is not affiliated with or endorsed by Nothing, Droidian, UBports, KDE, MediaTek or Arm. Flashing can leave a phone unbootable; you do it at your own risk. Licence: [LICENSE](LICENSE).
