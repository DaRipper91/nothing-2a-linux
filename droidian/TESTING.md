# Testing the Droidian build on a Nothing Phone (2a)

For an outside tester. Build of 2026-12-19. **Experimental: it can leave a phone unbootable, and
the full route below has been run only once, by one outside tester.** You do it at your own risk.

Questions and results: [theripper81791@gmail.com](mailto:theripper81791@gmail.com)

## Stop here if any of these is true

- The phone is not a **Nothing Phone (2a)** (`pacman`). Not the 2a Plus, not the 2.
- The bootloader is locked, or you are not prepared to **lose everything on the phone**.
- You cannot get the phone back to stock by a route you trust **other than our scripts**
  (for example Nothing's signed flash tool). On the test phone, the 2.6 stock system did not
  finish booting after a downgrade, so do not count on "Return to stock" in our menu.
- You have no copy of your IMEI partitions and cannot accept losing calls for good:
  `nvram`, `nvdata`, `nvcfg`, `protect1`, `protect2`, `proinfo`, `persist`. Copying them needs root.
  Our scripts do not write them, but that is no substitute for a backup. Keep it private.
- It is your only phone.
- You keep a custom recovery (OrangeFox, TWRP) on slot A and are not prepared to lose it. The
  installer writes slot A without checking what is there.

## What to expect

| Works on the test phone | Does not work | Not tried |
|---|---|---|
| Boot, screen, touch, Wi-Fi, SSH over USB, photos (front and rear), video with sound (slight lag), speaker, earpiece, microphone, volume keys, charging, battery gauge, brightness and suspend (screen off, cable out) | Calls, texts, mobile data, fingerprint, auto-rotate | GPS, suspend over long periods, flashlight, USB-C headphones, Bluetooth sound |

Calls, texts, mobile data, fingerprint and rotation are switched off on purpose for now.

**Bluetooth** works only with a rebuilt `bluebinder` (pairing seen once by the owner). Images built without
it have Bluetooth off: build it with `DRY_RUN=0 bash droidian/scripts/36-build-bluebinder.sh`, then run
**After install: extras (storage, Bluetooth)**, choice 2. Known limit: the script passes `--arch arm64` to the container engine, and `docker run` (29.10.2, the configured default) rejects that flag. No working engine setting has been verified.

**Suspend only works with the screen off and the USB cable out.** A lit screen or a plugged cable keeps clocks
running and the kernel refuses to sleep (`clkchk`, `pdchk` in the log). So SSH over USB cannot survive a sleep:
unplug, press the power button, and press it again to wake. Sound, Wi-Fi and services come back by themselves.

**Known issue: the system disk is small.** The installer makes an 8 GB system image, and a fresh install with
Firefox, the Flatpak apps and some camera videos fills it (the test phone hit 100% with 2.9 MB free). When it
is full, apps fail in odd ways. To free space: `sudo apt-get clean`, `sudo journalctl --vacuum-size=100M`,
and delete videos in `~/Videos`. To make the disk bigger, run the storage choice in the installer's **After install: extras (storage, Bluetooth)**,
once the first boot has worked (or `sudo python3 grow-system.py` from `common/installer/` on the phone). It grows
the system while the phone runs and leaves 8 GB of the data partition free. On the test phone
(2026-12-22) the script grew it from 8 GB to 97 GB and that held after a restart. It was run over SSH
there, not from the menu, so please tell us how that menu entry goes.
Full status: [Device-Distro Map](../DEVICE_DISTRO_MAP.md).

The image you were sent was built from this repository and has been booted **once**, on the test
phone, by writing only `userdata`. The full install from stock that you will run was run once by an outside tester (2026-12-22).
Video recording needed a further fix, tried by copying it onto the installed phone: the image you
have contains it but has not itself been flashed to a phone. An earlier build of this image looped on
its first start; if yours does, hold Volume Down + Power and report it.

## You need

- A Linux computer with about 20 GB free, a data USB cable, `python3`, `adb`, `fastboot`,
  `img2simg`, `mke2fs`, `7z`.
- A charged phone.
- An internet connection for the stock 2.6 archives (about 3.3 GB). The installer downloads any
  that are missing from [nothing_archive](https://github.com/spike0en/nothing_archive), with
  `aria2c` if you have it (faster) and `curl` if not, and checks each one.
- From the sender: `userdata.sparse.img`, `boot.img`, `init_boot.img`, `vendor_boot.img`,
  `vbmeta.img`, `SHA256SUMS`.

## Set up the folders

**First**, in the folder holding the files you were sent, check they arrived intact:

```sh
sha256sum -c SHA256SUMS
```

Then set up:

```sh
git clone https://github.com/DaRipper91/nothing-2a-linux.git
mkdir -p workshop/images workshop/build/droidian workshop/downloads/stock-U2.6
```

`workshop/` sits beside the clone, not inside it. Put the four boot images in `workshop/images/`,
and `userdata.sparse.img` and `SHA256SUMS` in `workshop/build/droidian/`. If you already have the
stock archives, put them in `workshop/downloads/stock-U2.6/` to skip the download.

## Install

```sh
cd nothing-2a-linux
python3 common/installer/tui.py
```

1. Pick Droidian, then choose **Expert menu** and **Check computer and phone**.
   If it offers a file check, "Droidian downloads" will show as missing. That is expected: those
   are only needed to build the image, and you were sent a built one.
2. Choose install, then **Full install, starting from stock Nothing OS**. (Or pick **Easy install**
   instead of the expert menu: it runs these checks and steps in order. It is new and untried on a phone.)
3. Run the **Dry run** first and read what it would do.
4. Then **Do it**. **This Python installer will not install without a verified copy of your IMEI
   partitions.** The Go installer has no such check. Stock Nothing OS gives no root, so after unlocking, patch your build's `init_boot`
   with Magisk (your build's file is in nothing_archive), grant the adb shell root, and run
   `IDENTITY_ONLY=1 DRY_RUN=0 bash droidian/scripts/05-backup-partitions.sh`. This backup route has
   not been tried from this guide. Each script asks you to type `YES`. **This erases the phone.** It writes slot A,
   `userdata` and the logical partitions, never `preloader` or `lk`.
5. The first start installs the fixes and restarts once. Allow 25 minutes. Do not pull the cable.
   The screen may stay black during this first start: the fix for that is installed during it. Wait.
   If it is still black after the restart, press power once or twice and report it.
6. When the phone is up, run the storage choice in **After install: extras (storage, Bluetooth)**, so the system is not stuck at 8 GB.

If anything stops with an error, **do not improvise a flash**. Keep the log the installer names
(under `workshop/logs/`) and ask.

## First login

```sh
ssh droidian@10.15.19.82
```

The password is `1234`. **Change it at once** with `passwd`: SSH also answers over Wi-Fi.

## What to test

1. Screen and touch. Lock and unlock.
2. Wi-Fi: connect, restart, check it comes back (it takes about a minute after boot).
3. Camera: photo with the rear and front camera, and a short video. Video lags slightly; check you can hear yourself.
   Also play some sound on the speaker.
4. `systemctl --failed` should list nothing.
5. Restart three times. Note any logo that stays or loops, and how long it lasted.
   Restarts used to hang on the Droidian logo. A fix is in; if one still stays there for more
   than 6 minutes, hold Power until the screen goes off, then report it.
6. Charging and battery percentage.

The sound drivers load by themselves. Do **not** load `adsp_v1` or `adsp_v2`, or load sound drivers by
hand: both have crashed the kernel.

## Report

For each item: what you did, what you saw, and whether it happened again. Add your Nothing OS
version before installing, and whether the install finished. **Never send your IMEI, serial number,
Wi-Fi names or passwords.** Logs can contain them, so read them first.
