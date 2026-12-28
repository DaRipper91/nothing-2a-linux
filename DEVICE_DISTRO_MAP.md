# Device-Distro Map: Nothing Phone (2a)

Where every distro stands, what is patched, what is broken and what is left before a beta.
**Snapshot: 2026-12-19**, with later entries dated in place (latest 2026-12-28). The goal and the definition of *standalone* and *beta* are in
[PROJECT_HANDBOOK.md](PROJECT_HANDBOOK.md). Distro READMEs hold the how-to detail.
**This file is the only place that records status.** Other documents link here.

## How to read this

**Stages**

| Stage | Meaning |
|---|---|
| 0 | Not started |
| 1 | Researched or scripted, never booted |
| 2 | Boots on the phone, not usable |
| 3 | Usable after work by hand |
| 4 | Standalone: installs and boots by itself |
| 5 | Beta released |

**Time estimates** are rough guesses in hours of hands-on work, with the phone connected
and someone there to check the screen. They are not measured and not promises. "Unknown"
means the cause of a fault has not been found, so the real figure could be far higher.

**A beta needs working Wi-Fi and sound.** Calls and mobile data are not required, and the
test phone has no SIM card, so they cannot be tested.

"Works" means it was seen on the test phone. Anything not listed as seen is untested.

## Overview

| # | Distro | Track | Stage | Current step | Plan |
|---|---|---|---|---|---|
| 1 | [Droidian](#1-droidian) | Android layer | 3 | Installer | First beta |
| 2 | [Sailfish OS](#2-sailfish-os) | Android layer | 3 | Wait for the installer | Third beta |
| 3 | [Ubuntu Touch](#3-ubuntu-touch) | Android layer | 3 | Charger crash | Fourth beta |
| 4 | [FuriOS](#4-furios) | Android layer | 3 | Wait for the installer | Second beta |
| 5 | [Debian](#5-debian-desktop-choices) | On Droidian | 0 | Not started | Desktop choices on Droidian |
| 6 | [Kali](#6-kali) | On Droidian | 0 | Not started | Best new distro to add |
| 7 | [Mobian](#7-mobian) | On Droidian | 0 | None | Skip: duplicates Droidian |
| 8 | [Ubuntu desktop flavours](#8-ubuntu-desktop-flavours) | Android layer | 0 | Not started | Later |
| 9 | [Arch](#9-arch-linux-arm) | Plain Linux | 3 | Desktop runs, set up by hand | Proves the plain startup image |
| 10 | [postmarketOS](#10-postmarketos) | Plain Linux | 0 | Not started | Second on that track |
| 11 | [Fedora](#11-fedora) | Plain Linux | 2 | Desktops start, set up by hand | Run the scripts on a new image |
| 12 | [Alpine](#12-alpine) | Plain Linux | 0 | Not started | Test system only |
| 13 | [openSUSE](#13-opensuse) | Plain Linux | 0 | Not started | Later, if asked |
| 14 | [NixOS](#14-nixos) | Plain Linux | 0 | Not started | Later |

## Order of work

The numbers in brackets are the distro's number in the overview.

| Wave | Order |
|---|---|
| 1: already boot | Droidian (1), FuriOS (4), Sailfish OS (2), Ubuntu Touch (3) |
| 2: added on Droidian | Fedora container (11, optional now that Fedora boots by itself), Debian desktop choices (5), Kali (6) |
| 3: later | Ubuntu desktop flavours (8), Arch (9), Alpine (12), postmarketOS (10), openSUSE (13), NixOS (14) |
| Skipped | Mobian (7), which duplicates Droidian |

**First on Droidian:** boot the built image; check screen, touch, SSH, Wi-Fi after a restart and
full storage; then sound, which every beta needs (speaker and microphone work since 2026-12-20); then finish the installer (flashing, password
setup, way back to stock). The plain Linux systems of wave 3 may never meet the Wi-Fi and sound
bar; expect them to stay experimental.

## Standalone status

| | Droidian | Ubuntu Touch | Sailfish | FuriOS | Arch | Fedora |
|---|---|---|---|---|---|---|
| Installs by itself | 🟨 installer, full route run once | 🟥 | 🟥 | 🟥 | 🟥 | 🟥 |
| Stays selected | 🟩 | 🟨 only if Droidian's image is moved away | 🟩 | 🟥 one boot | 🟩 boot-slot route, with the boot-tries service | 🟩 as Arch |
| Needs no other distro | 🟩 | 🟥 | 🟥 | 🟥 | 🟥 | 🟥 |
| Reproducible from the repo | 🟥 | 🟥 | 🟥 | 🟥 | 🟥 | 🟥 |

**What each one borrows**

- **Ubuntu Touch:** Droidian's boot partitions. Its own boot images loop.
- **Sailfish:** Droidian's boot partitions; Ubuntu Touch's Android overlay and fallback; modules
  from the running system. Its script no longer reads the parked Droidian image (not yet run).
- **FuriOS:** Droidian's boot partitions; Ubuntu Touch to run the script and to fall back to;
  modules from the running system. Its script no longer reads the parked Droidian image (not yet run).
- **Arch:** Droidian's boot partitions and, on the boot-slot route, Droidian's volume to hold its
  image. It is built on a computer or in Ubuntu Touch.
- **Fedora:** the same as Arch's boot-slot route, under the same image file name.

## Published releases

All are experimental pre-releases. None has been shown to reproduce what the test phone does.

| Distro | Release | What is attached |
|---|---|---|
| Droidian | [droidian-kernel-20261214](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/droidian-kernel-20261214) | Boot images that booted on the test phone, kernel packages and matching source |
| Droidian | [droidian-20261214-experimental](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/droidian-20261214-experimental) | Eight kernel modules and source archives; no installation image |
| Ubuntu Touch | [ut-20261213-experimental](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/ut-20261213-experimental) | System image from before the fixes, boot images that loop (do not flash), checksums |
| Sailfish OS | [sailfish-20261214-experimental](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/sailfish-20261214-experimental) | Scripts in source archives; no prepared image. Predates the video, udev and device-name fixes |
| FuriOS | [furios-20261214-experimental](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/furios-20261214-experimental) | Scripts in source archives; no prepared image |
| Arch | [arch-20261214-wip](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/arch-20261214-wip) | Scripts in source archives; no prepared image |

**Posting rule (Nothing Community):** scan every file with
[VirusTotal](https://www.virustotal.com) before linking it in a Nothing Community post. This
covers release assets too. The owner does the posting.

## Reproduction gaps

- **Droidian:** no complete rebuild since the folders moved. The updated module list has not
  been flashed; the tested image was edited by hand. `55-device-fixes.sh` and
  `33-build-connsys.sh` are unproven. The published `vendor_boot`
  is the hand-patched one.
- **Ubuntu Touch:** no rebuilt image with the current overlay has been tried.
- **Sailfish, FuriOS:** the scripts record steps done by hand and have not been run
  start to finish.
- **Arch:** the setup scripts ran on a new image on 2026-12-26 on a phone already set up for it,
  not from stock. `make-vendor-boot.py` reproduces the flashed startup image.
- **Fedora:** the scripts in `fedora/` are a tidied copy of the steps run by hand; they have not
  been run in that form, and no run from a new image has repeated the setup.
- **Fedora container:** neither starting it nor exporting apps has been shown on the phone.
- A screenshot proves only the screen it shows, not calls, audio, camera, suspend or stability.

## Feature test matrix

🟩 works · 🟨 partly · 🟥 broken · ⬜ untested

| Feature | Droidian | Sailfish | Ubuntu Touch | FuriOS | Arch | Fedora |
|---|---|---|---|---|---|---|
| Boots | 🟩 | 🟩 | 🟩 | 🟩 one boot | 🟩 | 🟩 |
| Screen and graphics chip | 🟩 | 🟩 | 🟨 laggy | 🟩 | 🟨 desktop on the GPU, apps on the CPU | 🟨 compositor on the GPU |
| Touch | 🟨 | 🟩 | 🟩 | 🟩 | 🟩 driver loaded by name | 🟨 not confirmed by the owner |
| Wi-Fi | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | ⬜ not set up |
| SSH over USB | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 |
| Sound | 🟨 speaker, earpiece, mic | 🟥 | 🟥 | 🟥 | 🟩 speaker, earpiece, mic | ⬜ not set up |
| Calls | 🟥 | ⬜ | ⬜ | 🟥 | ⬜ | ⬜ |
| Mobile data | 🟥 | ⬜ | ⬜ | 🟥 | ⬜ | ⬜ |
| Bluetooth | 🟨 pairs | 🟥 | ⬜ | ⬜ | ⬜ | ⬜ |
| Camera photos | 🟩 | 🟩 | ⬜ | ⬜ | ⬜ | ⬜ |
| Video recording | 🟨 slight lag | 🟥 | ⬜ | ⬜ | ⬜ | ⬜ |
| Location (GNSS) | ⬜ | 🟥 no fix | ⬜ | ⬜ | ⬜ | ⬜ |
| Sensors and rotation | 🟥 | 🟥 | ⬜ | 🟥 | ⬜ | ⬜ |
| Fingerprint | 🟥 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ |
| Vibration | ⬜ | ⬜ | ⬜ | 🟩 very strong | ⬜ | ⬜ |
| Suspend and wake | 🟨 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ |
| Battery level | 🟩 | ⬜ | ⬜ | ⬜ | 🟨 reads; not checked running down | 🟥 reads -1 |

Brightness works on Droidian, including the pull-down slider (owner, 2026-12-20), and is untested elsewhere. Flashlight and Glyph lights are untested everywhere. Charging works on Droidian (owner); its behaviour is untested elsewhere.

**2026-12-25, test phone only:** Droidian runs from slot b beside a slot a that holds TWRP 0.1 (seen
starting, touch and `adb`). Android is not set up there, so this is not yet a dual boot. Details:
[device notes](droidian/docs/DEVICE_NOTES.md).

## Desktops and shells

| Distro | Tested | Open (untested) |
|---|---|---|
| Droidian | **Phosh** (works); **Plasma Mobile** on Wayfire with patches (runs, window manager crashed twice) | Cutie Shell, Lomiri, GNOME Shell Mobile, Sxmo/Sway |
| Sailfish OS | **Lipstick/Silica** (works) | None: it is the system's own shell |
| Ubuntu Touch | **Lomiri** (works, laggy) | None: it is the system's own shell |
| FuriOS | **Phosh** (works) | Others |
| Arch | **KDE Plasma** and SDDM running since 2026-12-26; **Sway** with a touch dock and keyboard (works, on the GPU); **Phosh** installed and removed, never seen | GNOME Mobile, Plasma Mobile |
| Debian | None | GNOME Shell Mobile, Plasma Mobile, Lomiri, Sway |
| Kali | None | Phosh (NetHunter Pro style), Sway |
| Mobian | None | Phosh |
| Ubuntu flavours | None | GNOME, Plasma, Sway |
| postmarketOS | None | Phosh, Plasma Mobile, Sxmo, GNOME Mobile |
| Fedora | **Wayfire** with a desktop cube, and **Sway** (both seen in screenshots); **GNOME** 51 starts, screen not looked at | KDE; Phosh |
| Alpine | None | None planned |
| openSUSE | None | GNOME, KDE |
| NixOS | None | GNOME, Plasma |

## Wayland shells and desktops

Researched on 2026-12-14. Only Phosh, Plasma Mobile (on Droidian), Lomiri and Lipstick have
run on this phone. X11-only desktops are left out, including XFCE (its Wayland session is
experimental), MATE and Openbox.

**Two graphics paths.** With the Android layer, a compositor must be able to draw through
libhybris, so "it is Wayland" is not enough. On plain Linux here Arch's Sway, and Sway, Wayfire
and GNOME Shell on Fedora, have used the graphics chip (through Arm's library). Anything not set
up for it will be slow or not start.

### Made for phones

| Shell | Built on | With the Android layer | On plain Linux (expected) | On this phone |
|---|---|---|---|---|
| Phosh | phoc (wlroots) | Droidian's default, through its wlroots fork | Best candidate | Works (Droidian, FuriOS) |
| Plasma Mobile | KWin; Wayfire on Droidian | Experimental on Droidian | Likely slow | Runs on Droidian, crashed twice |
| Lomiri | Mir | Ubuntu Touch's shell; also packaged in Debian | Untested | Works on Ubuntu Touch |
| Lipstick (Silica) | Qt | Sailfish only | No | Works on Sailfish |
| GNOME Shell Mobile | Mutter (patched) | Reported to need Droidian's newer, experimental display stack | Likely slow | Untested |
| Sxmo (Wayland version) | Sway | Needs Sway working first | Good candidate, very light | Untested |
| Cutie Shell | Its own compositor | Listed as experimental on Droidian | Unknown | Untested |
| Glacier (Nemo Mobile) | Qt | Unknown | Unknown | Untested |

### Desktop or tiling, usable with touch setup

These need an on-screen keyboard such as `wvkbd` or `squeekboard`, and gestures set up by hand.

| Compositor or desktop | With the Android layer | On plain Linux (expected) | Note |
|---|---|---|---|
| Sway | Needs the wlroots libhybris fork | Good candidate, light | |
| labwc | As Sway | Good candidate, light | Window-based, small on a phone |
| Wayfire | Already runs under Plasma Mobile on Droidian | Runs on Fedora on the GPU (2026-12-28) | Has a software renderer option that is untested here |
| niri | Unknown | Likely slow | Supports touch screens, no touch gestures. An outside tester reports it fails on the Android graphics layer (not seen here) |
| Noctalia (shell) | Reported to run smoothly on the Phone (2a) by an outside tester (2026-12-20, not seen here) | Unknown | Candidate shell option beside Phosh and Plasma Mobile; ask the tester for the exact setup |
| Hyprland | Unknown | Poor | Expects a working graphics chip |
| GNOME desktop | Needs the newer display stack | GNOME 51 starts on Fedora on the GPU (2026-12-28) | Not looked at or used yet |
| KDE Plasma desktop | Unknown | Likely slow | Runs on Arch (2026-12-26), slow: no acceleration |
| COSMIC | Unknown | Likely slow | No phone support found |

**Suggested test order:** Droidian: Phosh (done), Plasma Mobile (fix the crash), then Sway or
Sxmo. Plain Linux: Phosh, then Sway or Sxmo.

Sources: [Droidian 101 release thread](https://forum.droidian.org/t/droidian-101-discussion-thread/40),
[LINMOB resources](https://linmob.net/resources/),
[niri README](https://github.com/niri-wm/niri),
[Plasma Mobile](https://en.wikipedia.org/wiki/Plasma_Mobile),
[postmarketOS](https://en.wikipedia.org/wiki/PostmarketOS).
"Expected" entries are judgment, not test results or claims from these sources.

## Shared steps to any beta

Shared files are already in `common/`. The installer is the current work.

Every distro needs these. Do them once on Droidian, then reuse.

| Step | What | Estimate |
|---|---|---|
| A | Installer from a computer: stock Nothing OS to the distro, with a dry run and checks before every write | 10–20 h |
| B | Fetch and check `android-rootfs.img` without needing Droidian parked (`common/fetch-android-rootfs.sh` does it on the computer; the Sailfish and FuriOS scripts use it, not yet run) | 3–6 h |
| C | Bring phones on newer Nothing OS to the 2.6 base safely (not solved) | Unknown, 6 h or more |
| D | Documented and tested way back to stock | 3–6 h |
| E | Keep the audio drivers from loading at boot (they crashed one Sailfish start). On Droidian they now load from a guarded service with a patched module; not tried on the other systems | 1–3 h |
| F | After a way back to stock, put the phone's own identity partitions (`nvram`, `nvdata`, `nvcfg`, `protect1`, `protect2`, `proinfo`, `persist`) back from its own backup. An outside tester reports the IMEI breaks after restoring stock until those are flashed separately (not seen here). The installer already saves and checks them, and no script here writes them; only a restore from the same phone's backup is in scope, never another phone's | 2–4 h |
| G | Chromium and Telegram launchers. The tester first reported that both needed EGL patches, then (2026-12-21) that Chromium runs with no patches or flags and Telegram needs one Qt environment variable, not yet named (not seen here). Ask for the variable first | 1–3 h |
| H | Later: Android and Linux side by side (loop-mounted `rootfs.img` or A/B slot switching), once the first beta's hardware work settles. Not started; no plan yet | Unknown |

## Per distro

### 1. Droidian

- **Stage:** 3. First home screen 2026-12-13.
- **Build status:** kernel, boot images and Mali driver built from this repo and flashed. The
  tested `vendor_boot` had four modules added by hand; the new module list has not been flashed.
  The device fix scripts have not been run on a clean install. Release
  `droidian-20261214-experimental` carries driver files, not images.
- **Patch notes:** four display modules added; `odm` mounted early; composer 2.3 selected
  for Halium 13; Mali r38p1 built to match the vendor; `mtk_gpufreq_mt6835` blacklisted;
  Mali container fix in `common/patches/`; Plasma Mobile bar and keyboard patch with a fixed `wvkbd`;
  `install.sh` now copies the Wi-Fi drivers, which it missed before (not yet run on a phone).
  `60-build-userdata.sh` builds a userdata image on the computer from the pinned Droidian
  101.20261023 files (a clean image built this way was later installed, see below). The first start installs the fixes, the
  next one the developer tools with SSH.
  The first start also gives `droidian` read access to the system logs, so the installer's
  report includes errors. It is in the image built on 2026-12-15, which has also been installed.
- **Testing and bugs:** 2026-12-14, first install by the installer: the first start and the
  developer tools worked and storage grew, then every start crashed in `adsp_aed_worker` after
  `adsp-v2` booted the audio processor. It is now left out. With that change made on the phone
  it stayed up, with SSH, Phosh running, Wi-Fi connected, `userdata` at full size and no sound
  card. 2026-12-15: the rebuilt image was installed by the text installer ("system only" mode,
  from a running Droidian, `userdata` erased) and booted without the crash, with `adsp-v2` not
  loaded and the display and GPU up. The installer's grow option then made the system 97 GB, and
  that survived a restart. The full route from stock Nothing OS had not been run at that date. After the erase
  the setup wizard's Wi-Fi page connected the phone (wlan0 connected, 10 h up). 2026-12-19: Wi-Fi came back by
  itself after two restarts (one after offline updates, one by the owner), connected about 60 s
  into the boot and passed a ping over `wlan0`. Touch, charging, the lock screen and Wi-Fi work (owner). Battery tested 2026-12-20: the gauge reads, the status flips to Discharging when unplugged and Charging when plugged in (about 1.3 A), and the level fell 1% in 15 minutes of light use. Brightness works: `/sys/class/leds/lcd-backlight` (0 to 4095) changes the screen and the panel slider follows (owner). Suspend works (2026-12-20): `s2idle` is the only mode; with the screen off and the cable out the phone slept and woke on the power button, and sound and Wi-Fi came back (owner heard a tone). A lit screen or a plugged cable blocks it. Camera: the
  kernel shows `/dev/video*` and `/dev/media0`-`4`, nothing tried. No sound card: the
  `mt6368-sound` "-517" error at boot is only a deferred probe and cleared; `snd_soc_mt6886_afe`
  and `mt6886-mt6368` stay blacklisted (they crashed a kernel before), `adsp_v1`/`adsp_v2` too.
  By hand, `snd-soc-mtk-common` and `snd-soc-tfa98xx` loaded cleanly (both TFA9873 amplifiers
  probed); the AFE and machine driver were not tried (a hang may need the power button).
  `ofono`, `ModemManager`, `droidian-fpd`, `iio-sensor-proxy`, `lxc-net` and `bluebinder` fail
  (the reasons are in `droidian/docs/DEVICE_NOTES.md`); `bluebinder` restarts in a loop. The
  fixes in `droidian/device/install.sh` (mask three units, `lxc-net` IPv6 off, skip the wizard
  time zone page) were not yet run on the phone by that script at that time. 2026-12-19:
  `install.sh`, now also masking `ofono`, was run on the installed system (not a clean one); after
  a restart no unit had failed, `lxc-net` was active and Wi-Fi connected. Calls, texts and mobile
  data are off by that choice, and Bluetooth by the `bluebinder` mask. The load average is 13-14 from
  blocked vendor kernel threads with the CPU idle; the kernel log is noisy (about 27 lines/s from
  the vendor ADC reader). Never restart `lxc@android` on a running system. Image default
  password `1234`.
- **Bug seen on every flash:** the setup wizard's time zone page is wider than the screen, so its
  title and Next button are cut off and the wizard cannot be finished from it. Fixed by hand on
  2026-12-15 by adding `timezone` to `skip=` in `/etc/gnome-initial-setup/vendor.conf`: the page
  was skipped (owner). `install.sh` does the same for new images; not yet run from clean.
- **Since 2026-12-19:** a clean image built on the computer was installed. It first looped (the first
  start crashed before saving its files); after that fix it started cleanly and restarted. A hang on
  restart, from services frozen with the screen off, was fixed by not freezing them.
- **Sound (2026-12-20):** speaker and built-in microphone work on the installed system, and video
  records with sound, with slight lag (owner). The stock audio DSP module crashed the kernel when
  playback started; it is patched (`common/patches/audio-dsp-no-buffer.patch`), and
  `pacman-sound.service` loads the drivers at startup. Seen after one restart. The earpiece also works
  (owner, 2026-12-20). Headphones (USB-C only; the phone has no jack, Bluetooth is off at that date, see the 2026-12-22 entry) are untested; the
  kernel has USB audio built in. The volume keys work (a volume bar shows and the level changes). `adsp-v2` stays off.
- **Storage (2026-12-22):** on the clean install, `grow-system.py` (run over SSH, not from the menu)
  grew the system from 8 GB to 97 GB; after a restart it was still that size, with no failed units and
  Wi-Fi connected.
- **Full route from stock (2026-12-22):** an outside tester ran the installer's full install; its log shows
  the stock base, startup files and system image all written without error, and the tester reports
  audio and camera working. One run on one phone, not seen here.
- **Bluetooth (2026-12-22):** two faults. The package's address step failed, so systemd kept killing a
  working `bluebinder`; and the controller rejects `Read Synchronization Train Parameters`, so it never
  came up. A patched `bluebinder` (`common/patches/bluebinder-sync-train.patch`, built by
  `36-build-bluebinder.sh`) and the phone's own stored address fixed both: a scan found devices and
  pairing worked (owner). It came back after a restart, on the second start attempt. Sound over
  Bluetooth, a saved pairing across a restart and a clean image are untested.
- **Next step:** flash the image with sound and check it from clean.
- **All steps left:** A, B, C, D, E; flash the newest image;
  test headphones; try the installer's storage choice under "After install: extras" (its script has been run on the test phone), and ask whether the 8 GB default should be larger; release. Calls and data are optional and untestable without a SIM.
- **Estimate:** not re-estimated since sound started working.

- **Camera:** 2026-12-19, the Droidian Camera app showed a black screen. Android's
  `camerahalserver` was killed (signal 9) twice, about 2.5 s after the app opened and 16 s later,
  and restarted; the app then reported both cameras as invalid. No photo was saved and both video
  files were empty. Android's log showed the server aborting itself because the stabiliser's startup
  overran while the sensor framework waited to be ready: the fault Sailfish fixed with
  `pacman-no-sar.conf`. That and `pacman-pda.conf`, now in `common/sparse`, were added to the
  installed system: front and rear photos saved (owner). Video froze on record until three
  fixes, then recorded after a restart, with lag and no sound (owner, 2026-12-19): the app loads
  Android's own audio library ahead of the vendor's older one (`pacman-camera`), a silent
  microphone stands in for the missing sound card, and the `dma_heap` buffers are readable.
  Recording on a freshly flashed image froze until the camera wrapper asked for the silent
  microphone; with sound working it uses the real one.
- **Black screen on start:** seen repeatedly on 2026-12-19: the panel stayed at level 0 because
  a level set before it was ready never reached it. With `pacman-backlight.service` three
  restarts came up lit (owner). Not tried from a freshly built image.
- **Also seen:** SMS, GPS, Glyph, flashlight and vibration untested; the proximity module
  loads but the sensor is untested; first-run setup was rough (the time zone page bug above).

### 2. Sailfish OS

- **Stage:** 3. It was the system on the test phone on 2026-12-19.
- **Build status:** community FLX1 image 5.1.0.11 testing-8 prepared by hand. `prepare.sh`
  and `extras.sh` have not been run start to finish. Its script no longer reads the parked Droidian image (not yet run).
- **Patch notes:** sensor hub fix (`pacman-no-sar.conf`); autofocus fix (`pacman-pda.conf`);
  video memory permissions; Mali container fix (the camera and Weather need it, and the
  released drivers do not contain it); keeps itself selected after a good boot and falls
  back to Ubuntu Touch after a bad one.
- **Testing and bugs:** photos and Weather work. Video recording fails in the hardware
  encoder. `sailfish/fixes/pacman-video.service` switches to the software encoder, which
  recorded 720p and 1080p in a command-line test (about 17 frames a second, 4K fails). Not
  tried in the Camera app. No sound, no Bluetooth, no GNSS fix. Never run a full
  system upgrade unchecked; keep `halium-android-rootfs` locked.
- **Next step:** shared steps A and B, then make it boot by itself by default.
- **All steps left:** A to E; confirm by running that the parked Droidian image is not needed; remove the Ubuntu Touch fallback;
  run `prepare.sh` from clean; check video in the Camera app; Bluetooth; sound; phone service test;
  release.
- **Estimate:** current step 4–8 h after Droidian's installer. To a Wi-Fi and sound beta
  15–30 h after Droidian, if Droidian's sound fix carries over. Otherwise unknown.

- **Also seen:** setup wizard and Weather (with city search) work; SSH takes keys only; the Jolla
  Store needs an account and no download is confirmed; Chum and Flathub sources were added by
  hand and no Flathub app has been run; the sensor service is off and was not retried after the
  sensor-hub fix; no Android App Support for community builds; phone service and suspend untested.

### 3. Ubuntu Touch

- **Stage:** 3.
- **Build status:** boots on Droidian's boot images. The published system image predates the
  fixes and has not been rebuilt. The boot images in `ubuntu-touch/images/` boot-looped and
  must not be flashed. An AppArmor kernel build exists in `kernel/`.
- **Patch notes:** `odm` mount; audio and MediaTek USB gadget services off; longer shell
  start time; optional screen fit, writable system and update picker.
- **Testing and bugs:** random reboots from the charger driver (`aw32280_charger`); lag from
  a failing vsync wait; no app sandboxing on Droidian's kernel; OpenStore and `apt` work.
  Waydroid was tried (slow) and removed.
- **Next step:** find and fix the charger crash.
- **All steps left:** charger crash; rebuild the image from `build.sh`; own working boot
  images or a supported shared kernel; AppArmor; A to E; lag; sound; release.
- **Estimate:** current step 4–16 h, unknown. To a Wi-Fi and sound beta 30–60 h after Droidian.

- **Also seen:** OpenStore needs a correct clock; on the first boot some copied system files were
  full of zeros (cause unproven); the Waydroid package is kept, idle, so the system
  metapackage stays installed.

### 4. FuriOS

- **Stage:** 3, one boot at a time.
- **Build status:** FuriLabs FLX1s image prepared by hand. `prepare.sh` has not been run
  start to finish. The stock image must never boot unprepared: it can overwrite firmware.
- **Patch notes:** FuriLabs flashing and formatting tools removed; `common/sparse` added;
  audio driver skipped; `extras.sh` adds Snap and Flatpak sources (not run).
- **Testing and bugs:** Phosh, touch, keyboard, setup and Wi-Fi work. No calls, data, sound
  or rotation. Restarts after ten minutes unless cancelled. Password is `1234`.
- **Next step:** wait for Droidian's installer.
- **All steps left:** A to E; stay selected across restarts; confirm by running that the parked Droidian image is not needed;
  run `prepare.sh` from clean; full-upgrade safety; sound; release.
- **Estimate:** current step 4–8 h after Droidian's installer. To a Wi-Fi and sound beta
  12–25 h after Droidian.

- **Also seen:** oFono finds no `IRadio/slot1` and the phone app is off; first-run setup completes;
  camera, Bluetooth, GPS and suspend untested.

### 5. Debian desktop choices

- **Stage:** 0. Droidian is Debian, so this is not a separate build.
- **Build status:** nothing built. **Patch notes:** inherits Droidian's.
- **Testing and bugs:** none yet.
- **Next step:** after Droidian is standalone, install one extra desktop and record it.
- **All steps left:** try GNOME Shell Mobile, Plasma, Sway; check touch, keyboard and graphics for each;
  add the choice to the installer.
- **Estimate:** current step 3–6 h per desktop. Overall 10–25 h.

### 6. Kali

- **Stage:** 0.
- **Build status:** nothing built. **Patch notes:** would start from Droidian's.
- **Testing and bugs:** none. Risk: Kali's rolling packages may clash with Droidian's.
  Wi-Fi monitor mode on the vendor driver is unchecked and may not exist.
- **Next step:** check that Droidian's display and Android packages install on a Kali base.
- **All steps left:** base image; hybris packages; boot; tools; installer entry; test; release.
- **Estimate:** current step 3–8 h. Overall 20–40 h after Droidian.

### 7. Mobian

- **Stage:** 0. **Plan: skip**, because Droidian already gives Debian with Phosh.
- **Build status, patches, testing:** none.
- **Next step:** none. **Steps left if revived:** as Debian, without an Android layer.
- **Estimate:** not estimated.

### 8. Ubuntu desktop flavours

- **Stage:** 0.
- **Build status:** nothing built. **Patch notes:** Droidian's packages may not install on
  Ubuntu; Ubuntu Touch's Android layer may be the better base.
- **Testing and bugs:** none.
- **Next step:** decide which base to use.
- **All steps left:** base image; graphics layer; desktop; touch and keyboard; installer;
  test; release.
- **Estimate:** current step 2–4 h. Overall 30–60 h.

### 9. Arch Linux ARM

- **Stage:** 3. KDE Plasma first seen on the screen 2026-12-26.
- **Build status:** boots from an image file, either by renaming it (Ubuntu Touch layout) or from
  slot `a` (Droidian dual-boot layout). The scripts for the second route ran on a new image on 2026-12-26 (below). Release `arch-20261214-wip`
  predates this work.
- **Patch notes:** `video=Writeback-1:d` (the driver's write-back output is reported as a connected
  screen); `upower` takes no action on critical battery; `focaltech_touch` loaded at boot;
  auto-login as a stand-in for the missing login keyboard; ten-minute restart timer; short power
  presses ignored. Details: [Arch notes](arch/README.md#four-things-the-vendor-kernel-needs).
- **Testing and bugs:** 2026-12-26, one phone: login screen, auto-login, Plasma, touch and a copied
  desktop theme. Starting the desktop without the command-line option crashed the kernel each time
  (trace read from `pstore`). Battery reads `-1`. No on-screen keyboard on the login screen. The load
  average sat around 15 (2026-12-27: load 16 at 0% CPU with Sway on the GPU, so the number is not
  CPU work). Whether the panic seen on 2026-12-13 was this one is not known.
- **Sway (2026-12-26):** a touch desktop with an on-screen keyboard runs on the CPU (`pixman`
  renderer); seen in screenshots, and the owner reports the touch dock works. Hyprland 0.57.2 cannot create a renderer
  here. Script: `arch/setup-sway.sh`.
- **Sway look (2026-12-27):** top bar, quick-settings panel, dock and app grid installed on the running
  test system, not from a new image. The owner saw the grid open; screenshots show the bars, grid and
  panel. Panel controls and grid search and scrolling not tried by touch; the last fixes not seen on screen.
- **Wi-Fi (2026-12-26):** `arch/setup-wifi.sh` was run on the test phone; after a restart the
  drivers loaded and `wlan0` listed networks. The owner joined a network; after another restart it
  reconnected by itself and reached the internet, with Sway and the dock back up. The radio needs the
  phone's NVRAM data first.
- **GPU (2026-12-26):** `arch/setup-gpu.sh` was run on the test phone; after a restart Sway drew
  on the Mali-G610 (vendor driver plus Rockchip's `libmali` g13p0) and the owner reports the
  wallpaper and everything else working. Apps still draw on the CPU.
- **Battery (2026-12-26):** `arch/setup-battery.sh` was run on the test phone; after a restart the
  level read 100% where it had read `-1`. It runs Android's `fuelgauged` in a chroot, with `nvcfg`
  read-only. Discharge not checked; low-battery shutdown still off.
- **Sound (2026-12-26):** `arch/setup-sound.sh` was run on the test phone; after a restart the owner
  heard a tune played through PipeWire on the speaker. Needs the patched audio module from
  `34-build-audio.sh`. In Sway the volume buttons change the level and `wob` shows a bar: Volume Down checked on the
  phone, the bar seen in a screenshot. Earpiece and microphone 2 work (the owner heard both, 2026-12-26).
- **Clean run (2026-12-26):** a new image from `build-on-computer.sh` and the five `setup-*.sh`
  scripts ran without errors on the test phone; after a restart Sway, sound output, battery and
  Wi-Fi came up, the owner joined a network and heard a tune. The owner reports the dock, keyboard and volume buttons work on that image. The boot partitions were not reflashed.
- **Boot tries (2026-12-26):** slot `a` ran out after about seven starts and the phone fell back to
  Droidian. `arch/refill-boot-tries.sh` now restores the seven tries a minute after a good start;
  seen working on the test phone.
- **All steps left:** a run from a stock phone; login keyboard; automatic earpiece switching; check the battery level falls correctly; a plain startup image
  in `common/` that needs no Android layer; installer; release. Graphics acceleration covers only the Sway desktop.
- **Estimate:** not re-estimated.

- **Also seen:** SSH answers over USB; internet over Wi-Fi or through the computer;
  Bluetooth and modem untested. Later work: graphics acceleration for apps, Plasma
  Mobile or GNOME Mobile.

### 10. postmarketOS

- **Stage:** 0.
- **Build status, patches, testing:** none. Its C library (musl) rules out the usual
  Android layer, so the screen would be drawn by the processor.
- **Next step:** wait for the plain startup image from the Arch work.
- **All steps left:** device package; drivers and firmware; boot; Wi-Fi; shell; installer.
- **Estimate:** current step none until Arch's startup image exists. Overall 20–50 h after it.

### 11. Fedora

- **Stage:** 2. Fedora 45 boots by itself from slot `a` and starts a desktop; no Wi-Fi or sound, and
  touch is not confirmed by the owner. Details: [Fedora notes](fedora/README.md).
- **Build status:** built on a computer (2026-12-27). Scripts in [`fedora/`](fedora/README.md), not yet
  run in their tidied form. No release.
- **Patch notes:** as Arch for the startup image and GPU driver; also a preloaded GPU library shim,
  access to `dma_heap`, a `/vendor` link, and `upower` set to ignore the false empty battery.
- **Testing and bugs:** 2026-12-27/28, one phone. SSH over USB; Sway with `wvkbd` keyboard; Wayfire
  desktop cube on the Mali GPU, turned by faked touches and key presses (seen in screenshots); GNOME
  Shell 51 running on the GPU, screen not looked at. Installing GNOME made the phone power off about
  30 seconds after each start until `upower` was changed. Battery reads `-1`. 2026-12-28: rendered pictures for the cube
  desktop's dock and top bar applied ([how](fedora/README.md#rendered-dock-and-top-bar)), seen in a
  screenshot; button taps not checked.
- **All steps left:** a run of the scripts on a new image; owner check of touch, cube,
  keyboard and GNOME; Wi-Fi; sound; battery; a login that asks for a password; release.
- **Container inside Droidian:** still only the unrun `droidian/scripts/50-fedora-distrobox.sh`.
- **Estimate:** not re-estimated.

### 12. Alpine

- **Stage:** 0. Test system only, no beta planned.
- **Build status, patches, testing:** none.
- **Next step:** use it as the smallest test of the plain startup image.
- **All steps left:** minimal image; boot; SSH.
- **Estimate:** current and overall 3–8 h after the startup image exists.

### 13. openSUSE

- **Stage:** 0. Later, if someone asks.
- **Build status, patches, testing:** none.
- **Next step:** none. **Steps left:** plain Linux track: image, drivers, Wi-Fi, desktop, installer.
- **Estimate:** overall 20–45 h after the startup image exists.

### 14. NixOS

- **Stage:** 0. Later.
- **Build status, patches, testing:** none. It would need its own hardware module and a
  different way of building.
- **Next step:** none. **Steps left:** hardware module; kernel and drivers; image; installer.
- **Estimate:** overall 40–80 h after the startup image exists.

## Keeping this current

Change this file in the same pull request as any change to a distro's status. Record only
what was seen on the phone, and date it in the distro's own notes.
