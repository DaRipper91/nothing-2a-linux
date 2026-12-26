# Changelog

This is an experimental multi-distro port kit, not a validated daily-driver ROM. Historical entries describe changes at the time; current status is in [Device-Distro Map](../DEVICE_DISTRO_MAP.md).

## 2026-12-25

- Added the boot-loop recovery guide, with the download tool's traps.
- TWRP 0.1 was seen to start on the test phone, from slot a.

## 2026-12-22

- Added easy mode to the installer (untried on a phone).
- The boot images are checked before anything is erased, and unsuitable installs are refused.
- Missing stock archives are downloaded.
- A patched `bluebinder` brought Bluetooth up; pairing worked (owner).
- The storage grow script was run on the test phone (8 GB to 97 GB).
- One full install from stock Nothing OS was run by an outside tester.

## 2026-12-20

- Brightness works (screen and slider). Suspend works with the screen off and the cable out; sound and Wi-Fi return after waking. Long sleeps and battery drain while asleep are untested.
- Charging and the battery gauge work (tested with a discharge log). The 8 GB system disk filled up on the test phone; cleared the apt cache and journal, and found the installer already has a grow step (Step 10, `grow-system.py`) that testers should run after the first boot. It has not been run on the test phone yet.
- The earpiece plays sound (owner). USB-C headphones are untested. The volume keys work (tested after a fresh restart: the volume bar shows and the level changes in steps of about 6%).
- Sound worked for the first time, set up by hand on the test phone: speaker and microphone. It needs a patched audio module (`34-build-audio.sh`), four drivers and the audio DSP settings turned off. `pacman-sound.service` does this at startup, with a crash guard; after installing it and restarting the test phone, sound came up by itself, and video recording has sound, with slight lag.

## 2026-12-19

- Restarts could hang on the Droidian logo because services frozen with the screen off were never unfrozen. Service freezing is now off (three screen-off restarts came back on the test phone with the setting changed by hand).
- Video recording froze on a freshly flashed image because the default microphone did not stay on the silent one. The camera wrapper now asks for it (recording works with the new wrapper on the test phone, with lag at the start).
- A freshly flashed clean image looped: the first start crashed before saving its files and reran on every boot. Driver blocklists are now written and saved first, and a failed driver step is skipped on the next boot. The rebuilt image started cleanly on the test phone; the skip itself has only run in a test.
- Camera photos work on the installed system (front and rear) after moving the sensor hub and autofocus fixes into `common/sparse`. Video recording works, with lag and no sound.
- Wi-Fi came back by itself after restarts.
- `install.sh` also turns off `ofono` and repairs `lxc-net`; no failed services after a restart. No calls, texts or mobile data.
- The installer waits for the bootloader after flashing stock; `fastboot getvar` calls have a time limit.
- Sailfish and FuriOS preparation no longer needs a parked Droidian install (not yet run on a phone).
- Added a testing guide for outside testers.
- The installer picks the Phone (2a) among connected devices and never sends anything to another phone; menu entry 3 can also restart into fastbootd, recovery or the system (not yet run on a phone).
- The installer no longer waits 25 minutes on an image that does not have its SSH key; it says how to log in (not yet seen on a phone).

## 2026-12-14

- Moved the files every distro shares into `common/` (`sparse/`, `wifi-up.sh`, `kernel/`, `drivers/`, `patches/`, `keys/`). No change in behaviour; the sibling distro scripts still read some files from a parked Droidian image.
- Published experimental distro release posts: Droidian driver modules; Ubuntu Touch rootfs and historical boot artifacts; source-only Sailfish, FuriOS and paused Arch builds.
- Sailfish display, touch, USB SSH and Wi-Fi including restart demonstrated; sensor service disabled and Android-rootfs package locked after display regression.
- FuriOS Phosh/display/touch/Wi-Fi demonstrated after stripping upstream flashing programs; telephony, sound and rotation unavailable.
- Sailfish photos (front and rear) and Weather city search working after fixes in `../common/patches/mali-pid-namespace.patch` and `sailfish/fixes/`; video recording and Bluetooth still fail. Published binaries predate the fixes.
- Arch native boot and USB SSH demonstrated; direct panel color test works, desktop/login display unresolved and development paused.
- Reconciled documentation with the current patches, selected screenshot evidence and release-artifact limitations. Current complete rebuilds remain unverified.

## 2026-12-13

- Ubuntu Touch first boot on a real 2a, using Droidian's boot images; boot fixes and optional tweaks added under `ubuntu-touch/`.
- Wi-Fi and Bluetooth drivers built; `pacman-wifi.service` loads them at boot.
- KDE Plasma Mobile option with button and keyboard patches.
- Master handbook; repository split into `droidian/` and `ubuntu-touch/`.
- First working screen and touch on a real 2a.
- Added the missing display modules to `modules.load`.
- Added `device/` (vendor overlay, odm mount, module loader service) and `scripts/55-device-fixes.sh`.
- Added `scripts/32-build-mali.sh` for the Mali GPU driver.
- Fixed `40-flash.sh`: fastboot rejected the vbmeta disable options.
- README redesigned with Signal Amber / Boot Trace Console theme, animated assets, and docs suite placeholders.
- Added docs index, architecture notes, build/flash guides, and agent/debug templates.

## 2026-12-12

- Added ROM/stock firmware download inventory.
- Added kernel checkers / aosp-kernel skill notes used by build team.
- Initial Droidian starter kit for Nothing Phone (2a) (`pacman`).
