# Fedora on the Nothing Phone (2a)

<p align="center">
  <img src="screenshots/home.png" alt="Fedora on the Nothing Phone (2a): Wayfire with a clock bar, wallpaper and a touch dock" width="200">
  <img src="screenshots/cube.png" alt="Fedora: the Wayfire desktop cube half way through a turn" width="200">
  <img src="screenshots/keyboard.png" alt="Fedora: Sway with the wvkbd on-screen keyboard" width="200">
  <img src="screenshots/files.png" alt="Fedora: the Thunar file manager under Sway" width="200">
</p>

<p align="center"><em>Screenshots from the test phone, 2026-12-27. Cube video and the other distros:
<a href="../assets/linux-distros.mp4">showcase video</a>.</em></p>

**Experimental.** Fedora 45 runs as its own system on one test phone, set up by hand. Current
status: [Device-Distro Map](../DEVICE_DISTRO_MAP.md#11-fedora).

**The scripts here are a tidied copy of what was run by hand, and have not been run in this form.**
Read them first. They act directly as root, with no dry run, and nothing has been tried from a stock
phone.

## How it starts

The same way as [Arch on the boot-slot route](../arch/README.md#the-boot-slot-route): slot `a` holds
the patched startup image, and it mounts `/home/droidian/arch.img` from Droidian's volume. That file
name is fixed in the startup image, so the Fedora image is called `arch.img` too, and Arch was
renamed out of the way. Droidian stays on slot `b`.

The image was built on an aarch64 computer from Fedora's repositories, with this project's kernel
package and the Android system image.

## Building and setting it up

Needs the Droidian dual-boot layout and startup image from
[Arch's boot-slot route](../arch/README.md#the-boot-slot-route), steps 3 and 4.

| Step | Where | Command |
|---|---|---|
| Build the image | aarch64 Fedora computer | `unshare -r --map-auto -m bash build-fedora.sh KEY.pub linux-image-*.deb android-rootfs.img` |
| Copy it | to the phone | `fedora.img` to `/home/droidian/arch.img` (move an Arch image aside first) |
| First start | phone | `systemctl disable --now deadman.timer`, then `sh refill-boot-tries.sh --install` from [`arch/`](../arch/refill-boot-tries.sh) |
| Desktop and keyboard | phone | `sh setup-sway.sh ./sway ./wvkbd-mobintl`, with [`arch/sway`](../arch/sway) |
| GPU | phone | `sh setup-gpu.sh ./mali libmali.so libgbm-shim.so`, then restart |
| Cube | phone | `sh setup-cube.sh`, then restart |
| GNOME (optional) | phone | `sh setup-gnome.sh`, then restart |

Each script says in its first lines what else it needs. Copy the whole `fedora` folder to the phone,
since they install files from it. The GPU library is closed-source and not in this repository.
`PROXY=socks5h://127.0.0.1:1080` shares the computer's internet, as for Arch.

## What works

| | State |
|---|---|
| Boot and screen | Work |
| SSH over USB | Works |
| Graphics | Wayfire and GNOME Shell draw with the Mali GPU library; Sway fell back to the CPU when the GPU was off |
| Touch | Recognized; not yet confirmed by the owner beyond the dock |
| On-screen keyboard | `wvkbd` under Sway, seen in a screenshot; not checked under Wayfire. GNOME has its own, not checked |
| Wayfire cube | Turns, seen in screenshots, with faked fingers and key presses. A real three-finger swipe is not confirmed |
| GNOME | GNOME Shell 51 starts and stays up; its screen has not been looked at |
| Wi-Fi, sound | Not set up |
| Battery level | Reads `-1`; a bar may show 100%, which is not real |
| Bluetooth, calls, camera | Untested |

## What it took

| Symptom | Cause | Fix |
|---|---|---|
| Startup stops at "Failed to boot" (`Could not bind-mount fstab`) | The image had no `/etc/fstab` | Create an empty one |
| No login service | `dbus-broker` was not installed | Install it |
| `gpufreq` driver "already registered", no `/dev/mali0` | `mtk_gpufreq_mt6835` loads first | Blacklist it and restart |
| `Failed creating base context` although the driver is loaded | GPU firmware is looked for in `/vendor`, loaded on first use | Link `/vendor` to `/android/vendor` |
| The session user cannot use the GPU | `/dev/dma_heap` is root-only | A udev rule giving `video` the `system` and `mtk_mm` heaps |
| Compositors miss GPU buffer functions | `libmali` g13p0 predates them | A small preloaded library adds `gbm_bo_get_fd_for_plane` and `gbm_bo_create_with_modifiers2` |
| GNOME Shell: `Failed to find any matching session` | The autologin session is not marked graphical | `XDG_SESSION_TYPE=wayland` on `greetd.service` |
| Phone powers off about 30 seconds after each start | `upower` reads the `-1` battery as empty | `CriticalPowerAction=Ignore` and `AllowRiskyCriticalPowerAction=true` |
| A Wayfire shortcut ignores `wtype` | `wtype` invents its own key codes | The dock's Cube button presses real key codes through Wayfire's `stipc` plugin |

The GPU driver and library are used as on [Arch](../arch/README.md#graphics-sway-on-the-gpu).
The library is closed-source and is not in this repository.

With that `upower` setting a flat battery gets no clean shutdown. Keep the cable in.

## Safety notes

- The test setup logs in by itself as a user with no password: anyone holding the phone gets in.
- The ten-minute restart timer is off, so a start that hangs does not restart itself.
- A service refills the boot slot's seven tries after a good start, as on Arch.
- The `stipc` plugin lets programs of the logged-in user fake input. It is a test plugin.
