# Mainline kernel: screen brightness and sleep

Status: **untested**. The patch builds; nobody has run it on the phone yet.

## What this is

The mainline (Linux 7.3.3) bring-up for the 2a lives in another project,
[new-green/nothing-pacman-mainline](https://github.com/new-green/nothing-pacman-mainline)
(checked at commit `0154d15`, 7.3.3 + 12 patches). Its screen driver, `pacman-cmdfb`, reuses
the display the bootloader (LK) leaves running. There is no panel driver behind it, so there is
no brightness control, and blanking only hides the picture while the panel stays awake.

[`patches/0013-fbdev-pacman-cmdfb-panel-brightness-and-real-sleep-o.patch`](patches/0013-fbdev-pacman-cmdfb-panel-brightness-and-real-sleep-o.patch)
adds both, using the panel commands from Nothing's 5.15 kernel
(`NothingOSS/android_kernel_5.15_nothing_mt6886`, branch `mt6886/Pacman/t`, base `c09392d`):

| What | Panel command (MIPI DCS) | Vendor source |
|---|---|---|
| Brightness, 0 to 4095 | `0x51`, two bytes (high 4 bits, low 8 bits) | `lcm_setbacklight_cmdq()` in `drivers/gpu/drm/panel/panel-{vnx,boe,boe-raydium}-rm692h5-cmd.c` |
| Sleep | `0x28` display off, 20 ms, `0x10` sleep in, 100 ms | `lcm_unprepare()` |
| Wake | `0x11` sleep out, 120 ms, `0x29` display on | end of `lcm_panel_init()` |

All three RM692H5 panel variants Nothing ships send the same bytes for these, so the patch does
not need to know which panel the phone has.

The commands go out through the MT6886 DSI command queue the way MediaTek's `mtk_dsi.c` does it
from the CPU (queue at `0xd00`, `DSI_CMDQ_SIZE` at `0x60`). After each command the driver puts
back LK's "send a frame" queue entry, so the 50 ms refresh keeps working.

What changes for the user:

- `/sys/class/backlight/panel0-backlight` appears, 0 to 4095. It starts at 2047.
- Blanking (power key via `pacman-keysd`, or `FBIOBLANK`) now puts the panel to sleep and stops
  the refresh. Unblank wakes it and puts the brightness back.
- `pacman_cmdfb.panel_sleep=0` on the kernel command line, or
  `echo 0 > /sys/module/pacman_cmdfb/parameters/panel_sleep`, goes back to the old blank.
- `pacman_cmdfb.default_brightness=0` leaves LK's brightness alone at boot.

The vendor driver treats levels near the top (`0x0FF0`) as high brightness mode; its normal
maximum is `0x07FF`. Long stretches above about 2047 may heat the panel.

## Build

On top of the mainline project's tree (7.3.3 with its patches 0001 to 0012):

```sh
git am /path/to/nothing-2a-linux/common/kernel/mainline/patches/0013-*.patch
```

Then build the image pair with that project's own tools. The patch also makes `FB_PACMAN_CMD`
select `BACKLIGHT_CLASS_DEVICE`, because arm64 `defconfig` builds that as a module and this
driver is built in.

Checked so far: the patch applies cleanly to stable 7.3.3 plus patches 0001 to 0012, the driver
compiles with `W=1` and no warnings (clang, arm64), and a full arm64 `Image` links (with the
initramfs left out). Nothing has run on the phone.

## Test plan (on the phone)

The mainline project flashes `boot_b` and `vendor_boot_b`. If OrangeFox lives in `vendor_boot`
on slot b, back up `vendor_boot_b` first and know how to get back to stock
(`tools/to-stock.sh` in that project). Never write `preloader` or `lk`.

1. **Boot.** Flash the new pair. On the USB shell run `dmesg | grep -i pacman-cmdfb`.
   Expect a `CMDQ0=002c3909` line, a `fb0:` line and no `DSI still busy` or
   `no backlight device`. The screen should change brightness once during boot.
2. **Picture still updates.** The boot log keeps scrolling and the login prompt or XFCE comes
   up as before. If the picture freezes right after the brightness change, write down the
   `CMDQ0` line and reboot with `pacman_cmdfb.default_brightness=0`.
3. **Brightness.** `cd /sys/class/backlight/panel0-backlight`, then
   `echo 200 > brightness`, `echo 1000 > brightness`, `echo 2047 > brightness`. The screen
   should dim and brighten each time and keep updating. `echo 0 > brightness` should make it
   nearly or fully dark; set it back to 1000.
4. **Sleep and wake.** Short press power: the screen goes black. Check `dmesg` for
   `DCS command failed`. Wait 30 seconds, press power again: the picture comes back at the
   same brightness within about half a second. Do this ten times.
5. **Stays awake.** Leave it on for 10 minutes with the screen on, then sleep and wake once
   more.
6. **If something breaks.** Sleep or wake problems: `echo 0 >
   /sys/module/pacman_cmdfb/parameters/panel_sleep` and blanking goes back to the old way.
   A hang or reboot: write down the last `dmesg` lines (ramoops keeps them in
   `/sys/fs/pstore`) and flash the old pair.

A black screen looks the same whether the panel is asleep or only showing black, so step 4
proves the commands are accepted only because wake works and `dmesg` stays clean.
