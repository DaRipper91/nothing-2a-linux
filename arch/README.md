# Arch Linux ARM on the Nothing Phone (2a)

<p align="center">
  <img src="screenshots/sway-home.png" alt="Sway on the Nothing Phone (2a): wallpaper, clock bar and a dock with Apps, Term, Files, Close and Keys" width="250">
  <img src="screenshots/sway-launcher.png" alt="Sway on the phone: touch app grid with a search box" width="250">
  <img src="screenshots/sway-keyboard.png" alt="Sway on the phone: dark on-screen keyboard below the dock" width="250">
</p>

<p align="center"><em>Sway on the test phone, 2026-12-27: home screen, app grid and keyboard.</em></p>

**Experimental.** Two desktops with touch have run on one test phone, set up partly by hand. Not a
daily system: only the Sway desktop uses the GPU. Current status and what is left:
[Device-Distro Map](../DEVICE_DISTRO_MAP.md#9-arch-linux-arm).

**Not standalone:** it needs Droidian's boot images. It takes modules from this project's kernel
package or from the running system.

## What works

| | State |
|---|---|
| Screen and touch | Work |
| Graphics | Sway draws on the GPU with `setup-gpu.sh`; apps and KDE on the CPU |
| KDE Plasma | Runs, slowly |
| Sway with touch dock and on-screen keyboard | Runs, lighter than KDE |
| SSH over USB | Works |
| Hyprland | Cannot draw |
| Wi-Fi | Works: joined a network, and reconnected after a restart |
| Battery level | Reads a percentage with `setup-battery.sh`; counting down not yet checked |
| Sound | Speaker, earpiece and microphone work with `setup-sound.sh`; volume buttons work in Sway, with an on-screen bar |
| Bluetooth, modem | Untested |

## Desktops

| | [KDE Plasma](#desktop) | [Sway](#sway-a-touch-desktop) |
|---|---|---|
| Script | `setup-kde.sh` | `setup-sway.sh`, after `setup-kde.sh` |
| Feel | Full desktop on a phone screen | Tiling, touch dock, launcher |
| On-screen keyboard | Not on the login screen | In the session (`squeekboard`) |

## Getting it onto a phone

The scripts act directly as root and `DRY_RUN` does not guard them. On 2026-12-26 a new image and
the five setup scripts ran without errors on the test phone, which already had the dual-boot layout
and startup image. **Nothing has been run from a stock phone.** The
[work-in-progress release](https://github.com/DaRipper91/nothing-2a-linux/releases/tag/arch-20261214-wip)
predates the desktops and holds no prepared image.

There are two ways to start Arch. Both use one image file.

| Route | Phone layout | What is written | Selected by | Desktop seen |
|---|---|---|---|---|
| [Boot slot](#the-boot-slot-route) | Droidian dual-boot (LVM) | The slot `a` boot partitions | Boot slot | Yes |
| [Rename](#the-rename-route) | Ubuntu Touch on `/userdata` | No partition | File name, one boot | No |

## Boot tries on the boot-slot route

The bootloader gives slot `a` seven tries. Android reports a good start and gets them back; Arch
did not, so after about seven starts the phone went to Droidian on slot `b`.

`refill-boot-tries.sh` tops the running slot back up to seven. It does not mark the slot
successful, so an Arch that stops booting still falls back. It rewrites one byte and the checksum
of the 32-byte boot control record in `misc`, and refuses a record it does not recognize. Without
`--write` it only prints the change. In Arch:

```sh
sh refill-boot-tries.sh            # dry run: shows the old and new bytes
sh refill-boot-tries.sh --write    # once, then restart and check the count went down from seven
sh refill-boot-tries.sh --install  # then do it a minute after every good start
```

The original 32 bytes are kept in `/var/lib/n2a-slot/original.bin`. Run on the test phone on
2026-12-26: the bootloader accepted the record, and the service refilled it after a restart.
With the ten-minute safety timer still on, an Arch left unattended now restarts every ten minutes
without falling back to Droidian.

## Four things the vendor kernel needs

The kernel is built for Android's userspace. Each of these stopped a plain desktop
(found on the test phone, 2026-12-26):

| Symptom | Cause | Fix | Where |
|---|---|---|---|
| Kernel panic in `mtk_drm_crtc_atomic_begin` when the desktop starts | The driver relabels its write-back output (`Writeback-1`) as DisplayPort and reports it connected. A desktop enables it at 4K, which takes a two-screen path with no table for this chip (`unknown mmsys 6886`) | `video=Writeback-1:d` on the kernel command line | `make-vendor-boot.py` |
| Phone powers off about 40 seconds after the desktop starts | The battery percentage reads `-1`; `upower` takes it as empty | `CriticalPowerAction=Ignore` | `setup-kde.sh` |
| Touch does nothing | The driver matches `focaltech,fts`; the SPI device asks for `spi:fts` | Load `focaltech_touch` at boot | `setup-kde.sh` |
| No keyboard on the login screen | Not found. KWin logs `Input method is trying to show itself but without a context` | Auto-login (`AUTOLOGIN=1`), not a real fix | `setup-kde.sh` |

In the second row a flat battery now gets no clean shutdown. Keep the cable in.

## The boot-slot route

For the [LVM dual-boot layout](../droidian/docs/DEVICE_NOTES.md#dual-boot-layout-on-the-test-phone-2026-12-23):
Droidian stays on slot `b`, Arch starts from slot `a`, and `arch.img` is a file in Droidian's
home folder. Slot `a`'s own boot images are overwritten, so back them up first.

1. On an aarch64 computer, in an empty folder, check the tarball's `.sig`, then:

   ```sh
   unshare -r --map-auto bash /path/to/arch/build-on-computer.sh \
       ArchLinuxARM-aarch64-latest.tar.gz key.pub linux-image-*.deb android-rootfs.img
   ```

2. Copy `arch.img` to `/home/droidian/arch.img` on the phone and compare checksums. Droidian's
   root volume must have room for it.
3. Make the startup image from the `vendor_boot` that starts Droidian on this phone:

   ```sh
   python3 make-vendor-boot.py --lvm-root vendor_boot_b.img vendor_boot-arch.img
   ```

4. In the bootloader, flash that Droidian set's `boot`, `init_boot` and `vbmeta` to the `_a`
   partitions, `vendor_boot-arch.img` to `vendor_boot_a`, then `fastboot set_active a` and reboot.
5. Over SSH, `touch /run/keep`, then install KDE as under
   [Desktop](#desktop).

Back to Droidian: in Arch run `systemctl reboot --reboot-argument=bootloader`, then
`fastboot set_active b` and `fastboot reboot`. A slot that keeps crashing runs out of tries and
the phone returns to slot `b` by itself; this was seen.

`build-on-computer.sh` is the script used for the test image with only its paths changed, and has
not been re-run since. `make-vendor-boot.py` reproduces the flashed image byte for byte.

## The rename route

The Halium initramfs looks for `/userdata/rootfs.img` **before** `/userdata/ubuntu.img`.

- `build-arch.sh` creates `/userdata/arch.img` (16 GB). Nothing boots it under that name.
- Renaming it to `rootfs.img` and restarting boots Arch.
- A unit in Arch renames it back to `arch.img` as soon as it starts, so **every switch is
  one boot only**. A crash or restart returns to Ubuntu Touch. This worked after a kernel panic.
- A ten-minute timer restarts the phone unless `/run/keep` exists.

The initramfs expects these in the image: `/.writable_image` (otherwise root is mounted
read-only), `/etc/system-image/writable-paths`, `/var/lib/lxc/android/android-rootfs.img`
and `/var/lib/lxc/android/rootfs/`. `systemd-remount-fs` is masked because the initramfs
writes a read-only `/` line into `fstab`.

### Build and switch

On the phone, from Ubuntu Touch, as root. Put the Arch Linux ARM tarball, named `ArchLinuxARM-aarch64-latest.tar.gz` (check its
`.sig`) and your SSH public key as `key.pub` in one folder:

```sh
sh build-arch.sh /path/to/folder
test ! -e /userdata/rootfs.img && mv /userdata/arch.img /userdata/rootfs.img && systemctl reboot
```

If `/userdata/rootfs.img` already exists (an installed Droidian uses that name), this command
stops without moving or restarting anything. Move that file aside first, or it
would be overwritten. If it is Droidian's, name it `droidian-rootfs.img` ([the guarded command](../ubuntu-touch/README.md#how-it-runs-today)).

This route does not fit the LVM dual-boot layout; use the boot-slot route there.

Then from the computer (the phone is `10.15.19.82`, SSH with your key):

```sh
ssh root@10.15.19.82 'touch /run/keep'       # cancel the ten-minute restart
ssh -N -R 1080 root@10.15.19.82              # share internet as socks5h://127.0.0.1:1080
```

## Desktop

The build does not put `setup-kde.sh` in the image. Copy it from the computer, in this folder:

```sh
scp setup-kde.sh root@10.15.19.82:
```

Then in Arch, with `ALL_PROXY=socks5h://127.0.0.1:1080` set: `sh setup-kde.sh yourname`, and
`passwd yourname`. For auto-login, `AUTOLOGIN=1 sh setup-kde.sh yourname`.

The script enables SDDM only if the kernel was started with `video=Writeback-1:d`. On the rename
route the startup image is Droidian's or Ubuntu Touch's `vendor_boot`, which does not have it:
running `make-vendor-boot.py` without `--lvm-root` adds it, and that flash has not been tried.

> `setup-kde.sh` ran on a new image on 2026-12-26. The KDE desktop itself was not looked at in that
> run, because Sway was then set to start.

## Wi-Fi

The vendor driver needs three things that Android normally takes care of:

- a `/vendor` link, so the kernel finds the radio firmware in the stock `vendor` partition;
- the drivers from [`common/drivers/wifi-bt`](../common/drivers/wifi-bt), after `mddp`, `btif_drv`
  and `cfg80211`;
- this phone's NVRAM calibration data, written to `/dev/wmtWifi` before power-on. Without it the
  radio fails with `phyAction fail`.

`setup-wifi.sh` installs a boot service that does this and reads `nvdata` read-only each time, so
no phone's data is stored in the image. It also installs NetworkManager for `wlan0` only; the USB
link stays with `systemd-networkd`. With the internet proxy open, from this folder:

```sh
scp -r setup-wifi.sh ../common/drivers/wifi-bt root@10.15.19.82:
ssh root@10.15.19.82 'ALL_PROXY=socks5h://127.0.0.1:1080 sh setup-wifi.sh ./wifi-bt'
```

Restart, then join a network with `nmtui`. Run on the test phone on 2026-12-26: a network joined with `nmtui` reconnected by itself after a
restart, with internet over Wi-Fi. Bluetooth use and a run on a fresh image have not been tried. If the drivers crash the phone, the next start skips them
(`/var/lib/n2a-wifi.loading`).

## Battery level

The percentage is worked out by Android's `fuelgauged` service, not by the kernel, so plain Arch
reads `-1`. `setup-battery.sh` installs a boot service that runs it inside the Android system image
already in the install, with this phone's `vendor` partition. `nvcfg`, which holds the saved
battery history, is mounted read-only, so what is learned is not kept between restarts.

```sh
scp setup-battery.sh root@10.15.19.82:
ssh root@10.15.19.82 'sh setup-battery.sh'
```

Run on the test phone on 2026-12-26: after a restart the battery read 100%, on the cable. Whether
the number falls correctly on battery has not been checked, so low-battery shutdown stays off.

## Sound

`setup-sound.sh` needs one file that is not in the repository: the patched audio module, built on a
computer with [`droidian/scripts/34-build-audio.sh`](../droidian/scripts/34-build-audio.sh) against
the kernel that is installed. The unpatched one **crashes the kernel when playback starts**.

```sh
scp setup-sound.sh root@10.15.19.82:
scp "$WORK_ROOT/audio/snd-soc-audiodsp-common.ko" root@10.15.19.82:patched.ko
ssh root@10.15.19.82 'ALL_PROXY=socks5h://127.0.0.1:1080 sh setup-sound.sh patched.ko yourname'
```

It installs the module, keeps the sound drivers from loading by themselves, and adds a boot service
that checks the module, loads the drivers and switches on the speaker route. A crash guard leaves
sound off if a start with it did not last. PipeWire gets one output, **Speaker**: there is no ALSA
profile for this card. It also gets a **Microphone** input (the second of the phone's three).
`n2a-earpiece on` sends the next sound to the earpiece and `n2a-earpiece off` returns it to the
speaker; nothing switches by itself. It adds your user to the `audio` group.

Run on the test phone on 2026-12-26: a tune through PipeWire was heard, one through the earpiece
was heard from the top of the phone, and a voice recorded through PipeWire played back clearly.

## Sway: a touch desktop

| Part | What it does |
|---|---|
| Top bar | Clock and workspaces on the left; Wi-Fi, volume and battery on the right. Tap the right side for the panel |
| Panel | Brightness and volume sliders, Wi-Fi on or off, earpiece (with `setup-sound.sh`), Restart and Power off (each needs a second tap) |
| Dock | **Apps**, **Term**, **Files**, **Close**, **Keys** |
| App grid | Large icons with a search box. Developer tools that come with other packages are left out; list your own in `~/.config/n2a-apps/hidden`, one desktop file name per line |
| Keyboard | `squeekboard`, in the desktop's colours |

The bars keep clear of the rounded corners and the camera hole. The idea of a touch app grid came
from Roman's [grid-launcher](https://github.com/nikoro01/grid-launcher); `sway/apps.py` is a
separate program. By itself Sway draws with wlroots' `pixman` renderer, so it needs no graphics
chip; `setup-gpu.sh` below moves it to the GPU.

With the internet proxy above open, copy the script and its folder and run it after
`setup-kde.sh`:

```sh
scp -r setup-sway.sh sway root@10.15.19.82:
ssh root@10.15.19.82 'ALL_PROXY=socks5h://127.0.0.1:1080 AUTOLOGIN=1 sh setup-sway.sh yourname'
```

`AUTOLOGIN=1` means anyone holding the phone gets in.

What has been checked:

- **Clean run (2026-12-26):** the script ran on a new image, and the owner saw the desktop,
  terminal and keyboard and tapped the dock. That was an older look, with a `wofi` launcher.
- **New look (2026-12-27):** the top bar, dock, panel, app grid and keyboard colours were installed
  step by step on a running system, not from a new image. The owner saw the grid open, and screenshots
  showed the bars, grid and panel. Not tried by touch: the panel's controls, and search, scrolling and
  terminal programs in the grid. The last fixes, including what the grid leaves out, have not been
  seen on the screen.

The screenshots show the author's icons and predate the last fixes. The script uses Papirus icons
if the author's are absent, and installs the Comfortaa font from [`sway/fonts`](sway/fonts). Credits:
[sway/CREDITS.md](sway/CREDITS.md).

**Hyprland does not work here.** Version 0.57.2 started but could not draw (`Can't create
renderer, no matching devices found`), also with Mesa forced to software. Omarchy is built on
Hyprland.

## Graphics: Sway on the GPU

The vendor Mali driver in [`common/drivers/mali`](../common/drivers/mali) works on Arch with Arm's
library as packaged for Rockchip boards, with no Android layer. `setup-gpu.sh` needs that library,
which is closed-source and not in this repository: download
`libmali-valhall-g610-g13p0-wayland-gbm.so` from
[armbian/libmali-rockchip](https://github.com/armbian/libmali-rockchip/tree/master/lib/aarch64-linux-gnu)
and read its licence. After `setup-sway.sh`, with the internet proxy open:

```sh
scp -r setup-gpu.sh ../common/drivers/mali libmali-valhall-g610-g13p0-wayland-gbm.so root@10.15.19.82:
ssh root@10.15.19.82 'ALL_PROXY=socks5h://127.0.0.1:1080 sh setup-gpu.sh ./mali libmali-valhall-g610-g13p0-wayland-gbm.so'
```

Restart. The script:

- blocks `mtk_gpufreq_mt6835`, which otherwise takes the GPU clock device from the MT6886 driver;
- loads the three Mali modules at each start. If a start does not last 90 seconds, the next one
  skips them (`/var/lib/n2a-gpu.loading`);
- runs a copy of Sway on the library, because Sway's file capability makes Linux ignore the
  library path, and supplies the one function the library lacks;
- starts the ordinary CPU Sway if the GPU is not there or that copy fails or no longer matches the
  installed Sway. After a Sway update, run the script again.

Only Sway itself is accelerated. Programs it starts draw on the CPU as before. Run on the test
phone on 2026-12-26: after a restart the owner saw the wallpaper, dock, keyboard and volume bar
working, and an earlier trial felt smoother. No frame rate was measured. KDE and Hyprland have not
been tried on the GPU.

## Traps

- **Without `setup-gpu.sh` there is no `/dev/mali0`** and the desktop is drawn on the CPU.
- **A load average near 16 does not mean a busy phone.** On 2026-12-27, with Sway on the GPU and
  nothing running, the load read 16 while the CPU was 0% busy over 20 seconds. Vendor kernel threads
  wait in uninterruptible sleep, which Linux counts as load.
- **The clock is in UTC** until you set a time zone: `timedatectl set-timezone Europe/Paris`, or
  give `setup-kde.sh` the zone as `TZ_NAME=Europe/Paris`.
- **A short power-button press shut Arch down** (systemd's default). With the cable in,
  the phone then came back in **charger mode**, where Ubuntu Touch keeps `/userdata`
  read-only. It looks like disk damage and is not. Check `systemctl get-default`
  (`charger.target`). Fix: unplug, hold power to start normally, then plug back in. A
  software restart stayed in charger mode. The build script now ignores short presses.
- **After a crash the image is not cleanly closed.** To read its logs from Ubuntu Touch,
  mount it with `-o ro,noload`. Run `e2fsck` on it before mounting it writable.
- `tar` drops file capabilities from the tarball (`security.capability` warnings).
- Arch's udev logs a harmless `mtk-gauge` error during package installs.

## Contact

Questions and results from your phone: theripper81791@gmail.com, or
[open an issue](https://github.com/DaRipper91/nothing-2a-linux/issues).
