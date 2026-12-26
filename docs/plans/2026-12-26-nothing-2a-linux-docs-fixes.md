# nothing-2a-linux: make the docs match the code, and close the unsafe instructions

> **Done.** The wording in this plan was applied. Remaining hazards are tracked in the 2026-12-25 docs-audit plan.

> **Implement task-by-task, in order.** Start with Task 1: the FuriOS, Sailfish and Arch switch
> commands can silently overwrite an installed Droidian's `rootfs.img`. Tasks 2 and 3 are next:
> the Go installer can erase a phone without an identity backup, and the setup docs expect an
> Android 2.6 boot that did not happen on the test phone.

**Context:** This project puts five experimental Linux bring-ups on the Nothing Phone (2a). This
pass audited the tracked Markdown (excluding `droidian/third_party`) against the code, the recent
history and the releases at commit 8d64e85; nothing was run on a phone. Already solid: one status
record with a fixed vocabulary, honest "stop here" warnings in `droidian/TESTING.md`, and safety
guards in the Python installer and flash scripts.

## Rules for whoever executes this

- Quoted link snippets below have a space between `]` and `(` so the link check skips them. Remove
  the space when pasting one into its file.

- Edit documentation only. No code, no `.gitignore`, no CI.
- Never invent a status. Status lives in `DEVICE_DISTRO_MAP.md`; link to it or quote its wording.
- Dated history stays. Add a dated note; do not rewrite an old entry.
- Branch and pull request; rebase on `origin/main` first.
- Run every verify command from the repository root. Line numbers are those of commit 8d64e85 and
  shift as tasks are applied, so locate text by content. Keep each quoted phrase on one line, or
  the verify command will not find it.
- Do not "fix" these; they are right: the status vocabulary and "An app opening is not the
  hardware working"; the distinction in "Reproduction gaps" that the tested image was edited by
  hand; the installer's forced slot a and `RECOVERY_SLOT=none`; its `needs_files` and backup
  checks; the "Stop here if" section of `TESTING.md`; HANDBOOK's statement that the cause of the
  "data corrupt" screen was never found.

---

## Task 1 — Guard the distro switch commands against overwriting rootfs.img

Severity: high. Finding: C1.

**Problem:** `furios/README.md:58`, `sailfish/README.md:46` and `arch/README.md:32` move a distro
image onto `/userdata/rootfs.img` with a plain `mv`. An installed Droidian uses that name, and
`mv` replaces it without a prompt. `furios/README.md` also says Droidian images "are retained".
The loss is inferred from `mv` behaviour; it was not run on a phone.

**Steps:**
1. `furios/README.md`: replace the command with
   `test ! -e /userdata/rootfs.img && sudo mv /userdata/furios.img /userdata/rootfs.img && sudo systemctl reboot`
2. `sailfish/README.md`: replace the inline command with
   `test ! -e /userdata/rootfs.img && mv /userdata/sailfish.img /userdata/rootfs.img && reboot`
3. `arch/README.md`: replace the `mv` line with
   `test ! -e /userdata/rootfs.img && mv /userdata/arch.img /userdata/rootfs.img && systemctl reboot`
4. Under each, add: "If `/userdata/rootfs.img` already exists (an installed Droidian uses that
   name), this command stops without moving or restarting anything. Move that file aside under
   another name first, or it would be overwritten."
5. `furios/README.md`: change "Ubuntu Touch and Droidian images are retained." to "Preparation
   keeps the Ubuntu Touch and Droidian images; see the warning under Boot it before switching."
6. Do not describe a switch-back or restore route as tested.

**Verify:** `test "$(grep -h -F 'test ! -e /userdata/rootfs.img &&' furios/README.md sailfish/README.md arch/README.md | wc -l)" -eq 3`

---

## Task 2 — State what the Go installer does not check

Severity: high. Finding: 02 #1.

**Problem:** The Go installer (`common/installer-go/internal/flash/flash.go` `Preflight`, called
from `internal/tui/model.go`; `internal/gui/app.go`) has no identity-backup gate, no
`needs_files` or `needs_known_system` check, no easy mode and no Bluetooth extras. Its
`InstallMode` struct lacks `backup`, `needs_files`, `needs_known_system` and `id`. A Go "full"
install can erase the phone with no IMEI backup and no boot-image checksum check. Its README
says it shares "the exact same on-disk contract", and `TESTING.md` says "The installer will not
install without a verified copy of your IMEI partitions", which is true of Python only. Verified
by code read, not on a device.

**Steps:**
1. `common/installer-go/README.md`: change "Shares the exact same on-disk contract as" to "Uses
   these files in common with".
2. Add, directly under the introduction, a section `## Not in the Go installer`:
   "A full install from the Go installer can erase the phone with no IMEI backup and no
   boot-image checksum check. It has no identity-backup gate, no `needs_files` or
   `needs_known_system` check, no easy mode and no Bluetooth extras. It does keep the model,
   unlock, battery, slot and image-hash checks and the \"not suitable\" refusal. Use the Python
   installer, or make and verify an identity backup yourself first
   (`IDENTITY_ONLY=1 DRY_RUN=0 bash droidian/scripts/05-backup-partitions.sh`; see TESTING.md for
   its limits)."
3. `droidian/TESTING.md`: change "The installer will not install without a verified copy of your
   IMEI" to "This Python installer will not install without a verified copy of your IMEI", and add
   "The Go installer has no such check."
4. `common/installer/FEATURES.md` #15: change "An install needs a verified identity backup" to
   "In the Python installer, an install needs a verified identity backup".

**Verify:** `grep -F '## Not in the Go installer' common/installer-go/README.md && grep -F 'This Python installer will not install' droidian/TESTING.md && ! grep -F 'exact same on-disk contract' common/installer-go/README.md`

---

## Task 3 — Warn that Android 2.6 did not boot on the test phone

Severity: high. Findings: 02 #2, C5 (warning part).

**Problem:** `droidian/SETUP_GUIDE.md:74-76` (Step 3 items 4-6), Step 5, `README.md:249`,
`droidian/docs/HANDBOOK.md:106`, `droidian/docs/guides/build-kernel.md` section 2 and the stock
downgrade block of `guides/flash-and-recovery.md` assume a booted, rooted Android 2.6.
`HANDBOOK.md:160` and `TESTING.md` record that on the test phone it did not finish booting
(recovery "data corrupt"; a factory reset did not clear it). This is one recorded event.

**Steps:**
1. `SETUP_GUIDE.md`, between Step 3 item 3 and item 4, add: "**Warning:** on the test phone the
   2.6 stock system did not finish booting after this downgrade. Items 4 to 6 and Step 5 need a
   booted, rooted Android 2.6, and no other way to do them has been verified. Droidian installed
   and booted on the test phone without it (handbook SOP-3)."
2. `README.md`, after "Repeat after the Android 14 downgrade; that second backup is your restore
   point for every later step.", add: "On the test phone the 2.6 stock system did not finish
   booting, so this may not be possible: keep the backup from before the downgrade."
3. `HANDBOOK.md`, under "The order of work", add: "On the test phone the 2.6 stock system did not
   finish booting (SOP-3), so the second backup may not be possible. Keep the first one."
4. `guides/build-kernel.md` section 2 and `guides/flash-and-recovery.md` "Stock downgrade": add
   "On the test phone the 2.6 stock system did not finish booting after the downgrade (handbook
   SOP-3)."
5. Add no replacement procedure.

**Verify:** `for f in droidian/SETUP_GUIDE.md README.md droidian/docs/HANDBOOK.md droidian/docs/guides/build-kernel.md droidian/docs/guides/flash-and-recovery.md; do tr '\n' ' ' < "$f" | grep -qF 'did not finish booting' || echo "MISSING $f"; done` (expect no output)

---

## Task 4 — Bring the handbook up to the current code

Severity: high. Findings: 02 #6, 02b three-drivers item. Menu names are Task 16; the rebuild of
the PDF is Task 36.

**Problem:** `droidian/docs/HANDBOOK.md`, the "start here" document, was last changed at d2fbe67
(2026-12-20). SOP-7 says "No script covers this step" (`:224`) although `60-build-userdata.sh` and
the installer do. It does not mention scripts 34, 36 or 60, easy mode, the boot-loop guide,
brightness or suspend. SOP-14 (`:340-352`) has no Bluetooth procedure. 3.9a (`:612`) says the
grow script has not run on the phone. 5.7 (`:797-805`) lists finished work. The 7.1 table
(`:836-851`) lacks 34, 36, 60. SOP-10's table omits several installed files and says "Blocks three
drivers" (`:307`); 4.8 (`:723`) says "Three drivers", while `common/sparse/etc/modprobe.d/pacman.conf`
blacklists six.

**Steps:**
1. In 2.0, add: "The installer (`common/installer/`) and `scripts/60-build-userdata.sh` are the
   current image route; see [TESTING.md] (../TESTING.md). It has an easy mode, which is new and
   untried on a phone."
2. In SOP-7, replace "No script covers this step." with "`scripts/60-build-userdata.sh` builds a
   userdata image on the computer and the installer writes it. The steps below are the older
   manual route." Keep the rest.
3. In SOP-14, add a Bluetooth subsection: build with `DRY_RUN=0 ./scripts/36-build-bluebinder.sh`,
   then run the installer's "After install: extras (storage, Bluetooth)", choice 2. Add the
   container-engine limit exactly as worded in Task 10 step 2, and link the Device-Distro Map for
   status.
4. In 3.9a, replace "it has not been run on the test phone yet, so the manual route below is the
   one that was written first" with "on 2026-12-22 the script, run over SSH and not from the menu,
   grew the test phone's system from 8 GB to 97 GB and that held after a restart. The manual route
   below was written first".
5. In 5.7: remove item 3; replace item 5 with "Test Bluetooth sound and a saved pairing across a
   restart (SOP-14)."; replace item 6 with "Test modem, sensors and long suspends."
6. In 7.1, add rows: `34-build-audio.sh` (computer, no write), `36-build-bluebinder.sh` (computer,
   no write), `60-build-userdata.sh` (computer, no write).
7. In SOP-10's table, add the files under `common/sparse` that are missing:
   `pacman-sound.service`/`.sh`, `pacman-wifi.service`/`.sh`, `pacman-backlight.service`/`.sh`,
   `pacman-camera`, `pacman-no-sar.conf` (sensor hub fix), `pacman-pda.conf` (autofocus fix),
   `71-pacman-dma-heap.rules` (video memory permissions), `zz_pacman.gschema.override`.
8. Replace "Blocks three drivers from auto-loading" with "Blocks six drivers from auto-loading
   (section 4.8)", and in 4.8 replace the "Three drivers are blocked" sentence with "Six drivers
   are blocked from auto-loading in `/etc/modprobe.d/pacman.conf`: `mtk_gpufreq_mt6835`,
   `mali_kbase_mt6886`, `mt6886-mt6368`, `snd_soc_mt6886_afe`, `adsp_v1` and `adsp_v2`."
9. In 1.4, add: "Brightness and suspend: see the [Device-Distro Map] (../../DEVICE_DISTRO_MAP.md)
   and [DEVICE_NOTES] (DEVICE_NOTES.md)."
10. In 3.1 and SOP-13, link [boot-loop recovery] (guides/boot-loop-recovery.md). Keep the statement
    that mtkclient does not work.

**Verify:** `h=droidian/docs/HANDBOOK.md; for s in 60-build-userdata 36-build-bluebinder 34-build-audio boot-loop-recovery 'Six drivers are blocked' 'Brightness and suspend' TESTING.md; do grep -qF "$s" $h || echo "MISSING $s"; done; ! grep -nE 'No script covers|has not been run on the test phone yet|Three drivers|three drivers|Script the root filesystem' $h` (expect no output)

---

## Task 5 — Correct the "dry run and YES for every write" claim

Severity: medium-high. Finding: 02 #5.

**Problem:** `common/installer/README.md` says "Every write can be run dry first ... each script
asks for `YES`". The after-install extras (`tui.py` `ask_grow`/`ask_bluetooth`,
`firstboot.py:61-81`) have no dry run and no `YES`: only a sudo password, plus one Yes dialog in
the window version.

**Steps:**
1. Replace that sentence with "The install modes can be run dry first, and each flash script asks
   for `YES`. The after-install extras (storage growth, Bluetooth) have no dry run and no `YES`
   prompt: they ask for the phone's sudo password (the window version adds one Yes dialog)."
2. `common/installer/FEATURES.md` #6: append to the State cell "(install modes; the after-install
   extras have none)".

**Verify:** `grep -F 'have no dry run' common/installer/README.md && ! grep -F 'Every write can be run dry first' common/installer/README.md`

---

## Task 6 — Document what the image build needs

Severity: medium-high. Findings: 03 #2, 02 #23.

**Problem:** `droidian/scripts/60-build-userdata.sh:11,18-19` needs the pinned zips in
`workshop/downloads/droidian-101.20261023/`, and `stage-fixes.sh` needs exactly one
`linux-image` deb. No Markdown gives the folder or the download URL (it appears only in
`common/fetch-android-rootfs.sh:11` and `common/installer-go/internal/fetch/fetch.go:30`).
`HANDBOOK.md:92` says "Droidian's nightlies" although the release is pinned. `README.md` section 0
and `HANDBOOK.md` 2.0 omit the tools the script needs.

**Steps:**
1. `README.md` section 6 step 1: add "Put the two zips named in
   [`downloads.sha256`] (droidian/downloads.sha256), from
   `https://github.com/droidian-images/droidian/releases/download/droidian/101.20261023`, in
   `workshop/downloads/droidian-101.20261023/`, and have exactly one `linux-image` deb from the
   kernel build in the packages folder."
2. `HANDBOOK.md` 2.0: change "from Droidian's nightlies" to "from the pinned Droidian
   101.20261023 release", with the same folder.
3. `README.md` section 0 and `HANDBOOK.md` 2.0: add a row "Image build
   (`60-build-userdata.sh`)": `unzip`, `tar`, `ar`, `fuse2fs`, `fusermount3`, `mountpoint`,
   `debugfs`, `e2fsck`, `resize2fs`, `mke2fs`, `img2simg`, `sha256sum`.

**Verify:** `for f in README.md droidian/docs/HANDBOOK.md; do for s in workshop/downloads/droidian-101.20261023 fuse2fs img2simg; do grep -qF "$s" $f || echo "MISSING $f $s"; done; done; ! grep -F "Droidian's nightlies" droidian/docs/HANDBOOK.md`

---

## Task 7 — Tell users to scrub logs saved under docs/logs

Severity: medium (private data in a public repo). Finding: 03 #4.

**Problem:** `droidian/SETUP_GUIDE.md:128`, `README.md:178` and
`droidian/docs/guides/flash-and-recovery.md:78` tell users to save `dmesg` under `docs/logs/`.
That path is not ignored by git, and none of the three warns about serial numbers or MAC
addresses, which `AGENTS.md` forbids committing. No log is tracked today.

**Steps:**
1. In each of the three places add: "Do not commit the log: `docs/logs/` is not ignored by git.
   Remove serial numbers, IMEI, MAC addresses and network names before sharing it." In the
   `README.md` table, put this as a sentence directly under the table.

**Verify:** `for f in droidian/SETUP_GUIDE.md README.md droidian/docs/guides/flash-and-recovery.md; do grep -qF 'not ignored by git' $f || echo "MISSING $f"; done`

---

## Task 8 — Put the ADB warning where Ubuntu Touch is installed

Severity: medium. Finding: 03 #6.

**Problem:** `ubuntu-touch/images/README.md:16` says the published system image is a debugging
build whose ADB "accepts any computer without asking". The install steps in `README.md:302-312`
and `ubuntu-touch/README.md:11-15` do not say so.

**Steps:**
1. Add after the install steps in both files: "**The published system image is a debugging build:
   USB debugging (ADB) accepts any computer without asking. Do not use it as an everyday
   system.**"

**Verify:** `grep -F 'accepts any computer without asking' README.md && grep -F 'accepts any computer without asking' ubuntu-touch/README.md`

---

## Task 9 — Stop telling users to hard-code pacman.env values

Severity: medium. Finding: 02 #3.

**Problem:** `README.md:218-225` and HANDBOOK SOP-1 tell the user to overwrite
`config/pacman.env` lines with literals. The file uses `${VAR:-default}` so that the installer's
`FLASH_SLOT=a`, `RECOVERY_SLOT=none` can override it. With literals `b`/`a` a stub dry run under
the installer's environment flashed slot b while the installer spoke of slot a. The literal
`STOCK_FIRMWARE_DIR="$PWD/../../workshop/stock/U2.6"` also depends on the current directory.

**Steps:**
1. In both places, replace the literal block with: "Keep the `${NAME:-value}` form of each line
   and change only the value after `:-`, or set the variable on the command line. The installer
   overrides `FLASH_SLOT` and `RECOVERY_SLOT` through the environment and needs this form. It
   installs to slot a."
2. Keep the values to set visible as prose: `KERNEL_FORK`, `STOCK_FIRMWARE_DIR` (leave the
   shipped default unless your firmware is elsewhere, then give a full path), `FLASH_SLOT`
   (`a`), `RECOVERY_SLOT` (`b`, or `none` if you keep no custom recovery).
3. Keep the existing sentence that the two slots must differ.

**Verify:** `! grep -nE '^\s*(FLASH_SLOT|RECOVERY_SLOT|STOCK_FIRMWARE_DIR)="(a|b|\$PWD)' README.md droidian/docs/HANDBOOK.md`

---

## Task 10 — Make the Bluetooth build instructions honest

Severity: medium. Finding: 02 #4.

**Problem:** `droidian/docs/KNOWN_ISSUES.md:21` says to run `36-build-bluebinder.sh` without
`DRY_RUN=0`, which is a dry run. The script passes `--arch arm64` to the container engine;
`config/pacman.env` sets docker, and `docker run --arch` is rejected (Docker 29.10.2). No doc
says so.

**Steps:**
1. `KNOWN_ISSUES.md`: change the command to
   `DRY_RUN=0 bash droidian/scripts/36-build-bluebinder.sh`.
2. In `KNOWN_ISSUES.md` and `TESTING.md` add: "Known limit: the script passes `--arch arm64` to
   the container engine, and `docker run` (29.10.2, the configured default) rejects that flag. No
   working engine setting has been verified."
3. Do not suggest podman as a working fix.

**Verify:** `grep -F 'DRY_RUN=0 bash droidian/scripts/36-build-bluebinder.sh' droidian/docs/KNOWN_ISSUES.md && for f in droidian/docs/KNOWN_ISSUES.md droidian/TESTING.md; do tr '\n' ' ' < $f | grep -qF 'rejects that flag' || echo "MISSING $f"; done`

---

## Task 11 — Remove the modules-load.d instruction that bypasses the crash guard

Severity: medium. Finding: 03 #1.

**Problem:** `droidian/docs/MODULES.md:47-49` says to list the `vendor_dlkm` modules in a
`modules-load.d` file in stock order. The shipped loader
(`common/sparse/usr/local/sbin/pacman-modules.sh:2,5`) filters out sound, `adsp` and others
because loading them panicked the kernel. The modprobe blacklist protects only the six modules it
names. `droidian/AGENT_BRIEF.md:86` gives the same instruction.

**Steps:**
1. Replace the paragraph under "vendor_dlkm modules" in `MODULES.md` with: "Do not list these in
   a `modules-load.d` file: some of them panic the kernel. The shipped loader,
   `../../common/sparse/usr/local/sbin/pacman-modules.sh`, filters those out and loads the GPU
   driver under a crash guard (handbook section 4.8). `$STOCK_DIR/device/vendor_dlkm.modules.load`
   gives the stock order."
2. `AGENT_BRIEF.md`, directly under line 86, add a dated note: "Superseded 2026-12-26: do not add
   this file. Modules are loaded by `pacman-modules.service`; see `docs/MODULES.md`."

**Verify:** `grep -F 'Do not list these in' droidian/docs/MODULES.md && grep -F 'Superseded 2026-12-26' droidian/AGENT_BRIEF.md`

---

## Task 12 — Fix the "booted Droidian to working screen" steps

Severity: medium. Finding: 03 #3.

**Problem:** `README.md:282-296` says the `60-build-userdata.sh` image includes the fixes, yet
also says the screen stays black until the reader runs `32-build-mali.sh` and
`55-device-fixes.sh`. `55-device-fixes.sh` has never been run against a device, so this sends
image users to an unneeded, unproven system write.

**Steps:**
1. Change the intro sentence to "A root filesystem installed by the older manual route boots with
   a black screen until steps 3 and 4 are done."
2. In step 1 add: "The image already carries the GPU and Wi-Fi drivers, the modules and the
   shared fixes (your `32-build-mali.sh` output if present, otherwise the prebuilt copy). Skip
   steps 3 and 4."
3. Head step 3 with "Manual-route installs only:" and keep the statement that
   `55-device-fixes.sh` has not been run against a device.
4. In step 1 also say: for Bluetooth, run `36-build-bluebinder.sh` before building (see Task 10
   for its limit).

**Verify:** `grep -F 'Skip steps 3 and 4' README.md && grep -F 'Manual-route installs only' README.md`

---

## Task 13 — Point the README at the installer and the current image route

Severity: medium. Finding: 02 #13.

**Problem:** `README.md` gives no user pointer to `common/installer`. Its script table and repo
map lack `34`, `36`, `60`, `common/installer`, `common/installer-go` and `common/udev`; the map
says "00-preflight ... 55-device-fixes"; the stack table names `35-adaptation-rootfs.sh` as the
userspace source of truth although images come from `60-build-userdata.sh`
(`droidian/installer.json` `build`).

**Steps:**
1. In Quickstart, add: "Installer menu: `python3 common/installer/tui.py` (run from the
   repository root); see the [installer README] (common/installer/README.md) and the
   [testing guide] (droidian/TESTING.md)."
2. Add script table rows for `34-build-audio.sh` (patched audio module, no write),
   `36-build-bluebinder.sh` (patched bluebinder, no write) and `60-build-userdata.sh` (builds the
   userdata image on the computer, no write).
3. Repo map: add `installer/`, `installer-go/`, `udev/` under `common/`; change the scripts
   comment to "00-preflight ... 60-build-userdata, tools/".
4. Stack table: change the userspace source of truth to
   [`scripts/60-build-userdata.sh`] (droidian/scripts/60-build-userdata.sh).

**Verify:** `for s in common/installer/tui.py 34-build-audio 36-build-bluebinder installer-go/ udev/ '00-preflight ... 60-build-userdata'; do grep -qF "$s" README.md || echo "MISSING $s"; done`

---

## Task 14 — Name the non-standalone shortcuts in the distro READMEs

Severity: medium. Finding: 03 #5.

**Problem:** `AGENTS.md` allows a shortcut only if the distro's README names it as not
standalone. `sailfish/README.md` needs `overlay/` from the Ubuntu Touch port (`:32-33`), "runs on
your existing kernel" without naming the boot images, and falls back to Ubuntu Touch.
`arch/README.md` builds and switches from Ubuntu Touch. Neither says "not standalone".
`furios/README.md` does not say which kernel and boot images must already be on the phone.

**Steps:**
1. `sailfish/README.md`, near the top: "**Not standalone:** it needs Droidian's boot images, the
   Android overlay from the Ubuntu Touch port, modules from the running system, and Ubuntu Touch
   as the fallback."
2. `arch/README.md`: "**Not standalone:** it needs Droidian's boot images, is built and switched
   from Ubuntu Touch, and takes modules from the running system."
3. `furios/README.md`: "**Not standalone:** it needs Droidian's boot images, Ubuntu Touch to run
   the script and to fall back to, and modules from the running system."

These repeat "What each one borrows" in `DEVICE_DISTRO_MAP.md`.

**Verify:** `for f in sailfish furios arch; do grep -qF '**Not standalone:**' $f/README.md || echo "MISSING $f"; done`

---

## Task 15 — Repair text contradictions in the Device-Distro Map

Severity: medium (status authority). Finding: 02 #12. The matrix symbols and the pending "Next
step" are in "Not fixed here".

**Problem:** `DEVICE_DISTRO_MAP.md:4` says "Snapshot: 2026-12-19" with entries to 2026-12-22;
`:105-106` is a broken sentence; `:296` lists "known-issues page" as pending although
`droidian/docs/KNOWN_ISSUES.md` exists; `:280` "Bluetooth is off" (2026-12-20) reads against the
2026-12-22 pairing; `:321`, `:332` and `:373` treat the Sailfish and FuriOS parked-Droidian need
as current while `:78`, `:80` and `:217` say the scripts no longer read it (not yet run).

**Steps:**
1. `:4`: "**Snapshot: 2026-12-19**, with later entries dated in place (latest 2026-12-22)."
2. `:105-106`: "`55-device-fixes.sh` and `33-build-connsys.sh` are unproven."
3. `:296`: remove "known-issues page; " from "All steps left".
4. `:280`: after "Bluetooth is off" add " at that date; see Bluetooth (2026-12-22)". Change
   nothing else in the dated entry.
5. `:321`: replace "Borrows the parked Droidian image." with "Its script no longer reads the
   parked Droidian image (not yet run)."
6. `:332`: replace "remove the parked-Droidian need and the Ubuntu Touch fallback" with "confirm
   by running that the parked Droidian image is not needed; remove the Ubuntu Touch fallback".
7. `:373`: replace "drop the parked-Droidian need" with "confirm by running that the parked
   Droidian image is not needed".
8. Leave lines 69, 135, 137 and 294 unchanged.

**Verify:** `m=DEVICE_DISTRO_MAP.md; grep -qF 'latest 2026-12-22' $m && grep -qF 'are unproven' $m && ! grep -nE 'known-issues page|Borrows the parked Droidian|parked-Droidian need' $m`

---

## Task 16 — Use the real installer menu names and flow

Severity: medium. Finding: 02 #7.

**Problem:** The Python menu (`hints.py:8,27`) has "Check computer and phone" and "After install:
extras (storage, Bluetooth)"; there is no "Grow system storage" entry. The old name appears in
`TESTING.md` (`:30,39,104`), `KNOWN_ISSUES.md` (`:16,21`), `HANDBOOK.md:612` and
`DEVICE_DISTRO_MAP.md:296`. `TESTING.md` also omits that `tui.py:479` asks Easy or Expert right
after the distro is picked, so "Check" is not reachable directly.

**Steps:**
1. Replace "Step 10, Grow system storage", "Step 10, extras" and "Step 10 extras" in TESTING,
   KNOWN_ISSUES and HANDBOOK with "After install: extras (storage, Bluetooth)"; where the text
   means growing storage, say "the storage choice in".
2. `TESTING.md` "please tell us how Step 10 goes": use the new name.
3. `TESTING.md` Install steps 1-2: "Pick Droidian, then choose **Expert menu** and **Check
   computer and phone**." Keep the note that easy install is new and untried on a phone.
4. `DEVICE_DISTRO_MAP.md:296`: replace "Step 10 menu entry" with "\"After install: extras\" menu
   entry (storage)".
5. Leave `droidian/CHANGELOG.md`, `DEVICE_NOTES.md` dated text and the Go installer's own label.

**Verify:** `! grep -nE 'Step 10|Check the computer and the phone' droidian/TESTING.md droidian/docs/KNOWN_ISSUES.md droidian/docs/HANDBOOK.md DEVICE_DISTRO_MAP.md`

---

## Task 17 — Update stale Bluetooth statements

Severity: medium. Finding: 02 #11.

**Problem:** `README.md:300` "Bluetooth is unchecked", `droidian/docs/DEVICE_NOTES.md` Known
problems ("so Bluetooth does not work") and `common/drivers/README.md:10` ("pairing/connection and
Droidian Wi-Fi after restart untested") contradict the map's 2026-12-22 entry and its
2026-12-19 Wi-Fi restarts.

**Steps:**
1. `README.md`: replace "Bluetooth is unchecked" with "Bluetooth needs a patched `bluebinder`;
   see the [Device-Distro Map] (DEVICE_DISTRO_MAP.md)".
2. `DEVICE_NOTES.md`: keep the bullet and append "Update 2026-12-22: a patched `bluebinder`
   brought Bluetooth up and pairing worked (owner); see the Device-Distro Map."
3. `common/drivers/README.md`: replace the two "untested" claims with "Bluetooth and Wi-Fi status:
   [Device-Distro Map] (../../DEVICE_DISTRO_MAP.md)".

**Verify:** `! grep -nE 'Bluetooth is unchecked|pairing/connection and Droidian Wi-Fi' README.md common/drivers/README.md && grep -F 'Update 2026-12-22' droidian/docs/DEVICE_NOTES.md`

---

## Task 18 — Refresh the Python installer README

Severity: medium. Finding: 02 #9.

**Problem:** `common/installer/README.md` omits easy mode, Bluetooth extras and the
`headless.py`/`session.py`/`grow-system.py` files; says "Only the system-only install has been
used on a phone" although the map records one full run by an outside tester; uses the old name
"make the system storage bigger"; its `installer.json` table omits `id`, `needs_files`,
`needs_known_system`, `recommended`, `not_for`, `leaves`, `backup`; names only `test_core.py`; and
does not say sound needs `34-build-audio.sh` before "Build".

**Steps:**
1. Replace the "Only the system-only install" sentence with "The full route from stock Nothing OS
   has been run once, by an outside tester (2026-12-22)", keeping the map link.
2. Add easy mode (`easy.py`; new and untried on a phone) and Bluetooth extras (`bluetooth.py`),
   linking the design in `../../droidian/docs/plans/2026-12-22-easy-expert-mode.md`.
3. Use the menu name "After install: extras (storage, Bluetooth)".
4. Add the missing keys to the table, taking each meaning from the code that reads it; add the
   missing files to "Files".
5. Say: run `34-build-audio.sh` before "Build" for sound (otherwise the image is built without
   it, with only a warning), and `36-build-bluebinder.sh` for Bluetooth.
6. Test section: list every `common/installer/test_*.py`.

**Verify:** `r=common/installer/README.md; for s in easy.py bluetooth.py headless.py session.py grow-system.py needs_files needs_known_system recommended not_for leaves 34-build-audio $(cd common/installer && ls test_*.py); do grep -qF "$s" $r || echo "MISSING $s"; done; ! grep -F 'Only the system-only install' $r`

---

## Task 19 — Annotate stale FEATURES.md states

Severity: medium. Finding: 02 #10.

**Problem:** `common/installer/FEATURES.md`, "checked against the code on 2026-12-19": #3 says
"Not built" (`fetch-stock.sh` downloads stock archives); #5 says disk space is not checked
(`easy.py` `check_all` requires 20 GB free on a full install); #8 says "Not shown" (an easy-mode
journal exists, not device-tested).

**Steps:**
1. Keep each State wording and append:
   - #3: "(on 2026-12-19); since then `fetch-stock.sh` downloads missing stock archives"
   - #5: "(on 2026-12-19); since then easy mode requires 20 GB free before a full install"
   - #8: "(on 2026-12-19); since then easy mode keeps a journal, not tested on a phone"

**Verify:** `test "$(grep -cF 'since then' common/installer/FEATURES.md)" -ge 3`

---

## Task 20 — Mark the easy-mode plan as implemented in code

Severity: medium. Finding: 02 #8.

**Problem:** `droidian/docs/plans/2026-12-22-easy-expert-mode.md:3` says "proposal, nothing
implemented or run", but `common/installer/easy.py` exists (4f17c33) and `test_easy.py` passes.
Its "Existing gaps" list is partly fixed. No document links to it.

**Steps:**
1. Keep the original status line and add above it: "Update 2026-12-26: `common/installer/easy.py`
   now exists (commit 4f17c33) and its tests pass; it is untried on a phone. The text below is the
   original design."
2. Under "Existing gaps found" add: "As of 2026-12-26: 2, 3, 4 and 6 are fixed; 1 is partly fixed
   (`scan.py` accepts releases 13 and 14); 5 is partly fixed (the remembered system is cleared on a
   write; it still has no phone id); 7 is open (the dry run skips preflight)."
3. The inbound link is added in Task 18.

**Verify:** `p=droidian/docs/plans/2026-12-22-easy-expert-mode.md; grep -F 'Update 2026-12-26' $p && grep -F '7 is open' $p && grep -F '2026-12-22-easy-expert-mode' common/installer/README.md`

---

## Task 21 — Correct the kernel patches README

Severity: medium. Finding: C2.

**Problem:** `common/kernel/patches/README.md` says the patches and `../debian` "record the
kernel-source changes used by the kit". Patches 0001-0004 lack the four display modules in
`modules.load` and `CONFIG_MODULE_SIG_KEY`, and `pacman.config` differs in two more lines
(`DEVTMPFS_MOUNT`, `FRAMEBUFFER_CONSOLE`). `10-prepare-kernel.sh` does not apply them.

**Steps:**
1. Replace that sentence with: "These patches are a record of kernel-source changes and are behind
   the current kit: they lack the four display modules in `modules.load` and
   `CONFIG_MODULE_SIG_KEY`, and `pacman.config` also differs in `DEVTMPFS_MOUNT` and
   `FRAMEBUFFER_CONSOLE`. `10-prepare-kernel.sh` does not apply them; it uses `../debian` and
   `../droidian`." Do not state which release they describe.

**Verify:** `grep -F 'does not apply them' common/kernel/patches/README.md && ! grep -F 'record the kernel-source changes used by the kit' common/kernel/patches/README.md`

---

## Task 22 — Update the architecture artifact section

Severity: medium. Finding: C3.

**Problem:** `droidian/docs/architecture.md:35` mentions only the Droidian release with eight
modules (there is also `droidian-kernel-20261214` with boot images and kernel debs); `:43` gives
`35-adaptation-rootfs.sh rootfs` as the userdata image producer, while the current route is
`60-build-userdata.sh`.

**Steps:**
1. Replace "The Droidian release contains eight modules" with "One Droidian release carries boot
   images and kernel packages (`droidian-kernel-20261214`), another eight modules".
2. In the table, make the userdata image row `scripts/60-build-userdata.sh`; keep the adaptation
   rows labelled "older, unverified route".

**Verify:** `a=droidian/docs/architecture.md; grep -F 'droidian-kernel-20261214' $a && grep -F 'scripts/60-build-userdata.sh' $a`

---

## Task 23 — Name the script that has no dry run

Severity: medium-low. Finding: 02 #14.

**Problem:** `HANDBOOK.md` 2.0 rule 3 and 5.2, and the `SETUP_GUIDE.md` intro, say the numbered
Droidian host scripts have dry-run guards. `60-build-userdata.sh` has none: it acts at once and
deletes the previous images in its output folder. No phone write is involved.

**Steps:**
1. Add to all three places: "Exception: `60-build-userdata.sh` has no dry run. It acts at once and
   deletes the previous images in its output folder."
2. Add the same sentence under `README.md` "Droidian host scripts default to dry-run."

**Verify:** `for f in droidian/docs/HANDBOOK.md droidian/SETUP_GUIDE.md README.md; do tr '\n' ' ' < $f | grep -qF 'has no dry run' || echo "MISSING $f"; done`

---

## Task 24 — Refresh stale facts in the project handbook

Severity: medium-low. Finding: 02 #15.

**Problem:** `PROJECT_HANDBOOK.md:48` says "Upstream download (no fetch step yet)" although
`common/fetch-android-rootfs.sh` exists; `:3` says "Status as of 2026-12-14"; `:102` describes the
installer as a text menu only.

**Steps:**
1. `:48`: "Official Droidian release, fetched by `common/fetch-android-rootfs.sh`".
2. `:3`: replace "Status as of 2026-12-14." with "Current status: see the
   [Device-Distro Map] (DEVICE_DISTRO_MAP.md)."
3. `:102`: add "A window version (`common/installer/gui.py`) and a Go port
   (`common/installer-go/`) also exist."

**Verify:** `! grep -nE 'no fetch step yet|Status as of 2026-12-14' PROJECT_HANDBOOK.md && grep -F 'installer-go' PROJECT_HANDBOOK.md`

---

## Task 25 — Give the right userdata image path in the flash guide

Severity: medium-low. Finding: C5 (path part).

**Problem:** `droidian/docs/guides/flash-and-recovery.md:61` points the rootfs flash only at
`../../workshop/adaptation/...`; `60-build-userdata.sh` writes
`workshop/build/droidian/userdata.sparse.img`.

**Steps:**
1. Show `DRY_RUN=0 ./scripts/40-flash.sh rootfs ../../workshop/build/droidian/userdata.sparse.img`
   as the current route, and keep the adaptation path labelled "older, unverified route".

**Verify:** `grep -F '../../workshop/build/droidian/userdata.sparse.img' droidian/docs/guides/flash-and-recovery.md`

---

## Task 26 — Point "hardware checklist" references at the map

Severity: low-medium. Finding: C4.

**Problem:** The "Hardware checklist" heading in `DEVICE_NOTES.md:78` holds only a link, but
`SETUP_GUIDE.md:160`, `README.md:180` and `droidian/docs/README.md:14` tell the reader to work
through or fill it.

**Steps:**
1. In all three, refer to the "feature test matrix in the Device-Distro Map" instead. In
   `docs/README.md`, describe `DEVICE_NOTES.md` as "live device facts (fill with evidence)".
2. Do not fill the empty gates or identity tables in `DEVICE_NOTES.md`.

**Verify:** `! grep -niF 'hardware checklist' droidian/SETUP_GUIDE.md README.md droidian/docs/README.md && ! grep -F 'Work through the checklist in' droidian/SETUP_GUIDE.md`

---

## Task 27 — Document the checks that exist

Severity: low-medium. Finding: 03 #7.

**Problem:** `just check` (11 Python test files, shell syntax, links, PDF rebuild) appears only in
`AGENTS.md`. `README.md:443-453` and `droidian/CONTRIBUTING.md:12-22` list an older manual set. The
only workflow runs no Python or doc checks.

**Steps:**
1. In both, add: "From the repository root, `just check` runs shell syntax, the Python tests
   (`test_gui.py` skips without PySide6), local link checks and, if the handbook changed, the PDF
   rebuild (needs the Python `markdown_it` package). CI runs only the Go installer checks."
2. In `README.md`, remove "not a unit-test-heavy application"; keep the manual commands.

**Verify:** `grep -qF 'just check' README.md && grep -qF 'just check' droidian/CONTRIBUTING.md && ! grep -F 'not a unit-test-heavy application' README.md`

---

## Task 28 — Complete the file guide

Severity: low-medium. Finding: 03 #8.

**Problem:** `droidian/FILE_GUIDE.md` omits `60-build-userdata.sh`, `stage-fixes.sh`,
`device/install.sh`, `firstboot/{pacman-firstboot.sh,pacman-firstboot.service,grow-userdata.py}`,
`downloads.sha256`, `boot-images.sha256`, the three `test_*.py` and
`tools/{fetch-third-party,team}.sh`. The image options `PASSWORD_HASH`, `SSH_KEYS`, `SSH=off`,
`SSH_PASSWORD=off` are described only in the script header.

**Steps:**
1. Add a row for each file, taking the purpose from its header.
2. In the `60-build-userdata.sh` row list the four options, and add them to `README.md` next to
   the default-password note.

**Verify:** `for s in 60-build-userdata stage-fixes device/install.sh pacman-firstboot grow-userdata downloads.sha256 boot-images.sha256 fetch-third-party team.sh PASSWORD_HASH SSH_KEYS SSH=off SSH_PASSWORD=off; do grep -qF "$s" droidian/FILE_GUIDE.md || echo "MISSING $s"; done; grep -F PASSWORD_HASH README.md`

---

## Task 29 — Add the missing changelog entries and recovery links

Severity: low. Findings: 02 #17, 02 #18.

**Problem:** `droidian/CHANGELOG.md` ends at 2026-12-20. `guides/boot-loop-recovery.md` is not
linked from the README recovery section.

**Steps:**
1. Add `## 2026-12-25`: boot-loop recovery guide added.
2. Add `## 2026-12-22`, using only what the map and history record: easy mode added (untried on a
   phone); boot-image check before erasing and refusal of unsuitable installs; missing stock
   archives are downloaded; patched `bluebinder` (pairing worked, owner); storage grow run on the
   test phone (8 GB to 97 GB); one full install from stock by an outside tester.
3. `README.md` "Recovery & restore": add a link to
   `droidian/docs/guides/boot-loop-recovery.md`. The handbook links are in Task 4.

**Verify:** `grep -F '## 2026-12-22' droidian/CHANGELOG.md && grep -F '## 2026-12-25' droidian/CHANGELOG.md && grep -F 'boot-loop-recovery' README.md`

---

## Task 30 — Fix small errors in the common READMEs

Severity: low. Findings: 02 #19, 02 #20.

**Problem:** `common/README.md:12` says `patches/` is used by `32-build-mali.sh` only;
`34-build-audio.sh` and `36-build-bluebinder.sh` also use it. `common/drivers/README.md` link texts
`../config/pacman.env` and `../device/wifi-up.sh` name paths that do not exist (the targets are
right).

**Steps:**
1. Change the row to list all three scripts and the description to "Patches for vendor driver
   sources and bluebinder".
2. Change the link texts to `../../droidian/config/pacman.env` and `../wifi-up.sh`.

**Verify:** `grep -F '36-build-bluebinder.sh' common/README.md && ! grep -F '../device/wifi-up.sh' common/drivers/README.md`

---

## Task 31 — Remove stale setup and tool references

Severity: low. Findings: 02 #22, 03 #9, 03 #10.

**Problem:** `SETUP_GUIDE.md` Step 1 says "Unzip this bundle" and that you "can't fill
`STOCK_FIRMWARE_BUILD`" (it is filled in). `README.md:31,62` and `droidian/CONTRIBUTING.md:26`
present `AGENT_BRIEF.md` as the current agent rules; `AGENTS.md` calls it the original task plan
that it overrides. `droidian/team/skills/PROTOCOL.md:4-5` names `rip-skill-creator` and
`ripped-apart`, which are not in the repository.

**Steps:**
1. Step 1 item 1: "Clone the repository." Item 2: "`STOCK_FIRMWARE_BUILD` is already filled in;
   set `STOCK_FIRMWARE_DIR` in step 3 if the default does not fit."
2. In README and CONTRIBUTING, say the rules are in `AGENTS.md` and `AGENT_BRIEF.md` is the
   original Droidian task plan.
3. In `PROTOCOL.md`, mark the two names "(not in this repository)".

**Verify:** `! grep -F 'Unzip this bundle' droidian/SETUP_GUIDE.md && grep -F 'AGENTS.md' droidian/CONTRIBUTING.md && grep -F 'not in this repository' droidian/team/skills/PROTOCOL.md`

---

## Task 32 — Note that the grow step has since been run

Severity: low. Finding: 02 #21.

**Problem:** `DEVICE_NOTES.md:68` (dated 2026-12-20) says nothing tells people to use the grow
step and it has not run on the phone. Both have changed; the map records the 2026-12-22 run.

**Steps:**
1. Append to the bullet: "Update 2026-12-22: the script was run on the test phone (8 GB to 97 GB,
   over SSH), and the docs and installer now offer it."

**Verify:** `grep -F '8 GB to 97 GB' droidian/docs/DEVICE_NOTES.md`

---

## Task 33 — Date the README graphics

Severity: low. Finding: C6.

**Problem:** The root README graphics describe 2026-12-14 ("audio off", "no complete image
attached"; `droidian/docs/assets/src/make_evidence_gifs.py`), and the README shows them as current
results. The rendered images were not inspected.

**Steps:**
1. Under the summary graphic (`README.md:39`) add: "The diagrams and animations show results
   recorded on 2026-12-14; for current status see the
   [Device-Distro Map] (DEVICE_DISTRO_MAP.md)."

**Verify:** `grep -F 'recorded on 2026-12-14' README.md`

---

## Task 34 — Fix the Arch tarball name and the Ubuntu Touch decompress step

Severity: low. Findings: C7, C8.

**Problem:** `arch/build-arch.sh:10` requires `ArchLinuxARM-aarch64-latest.tar.gz`, which
`arch/README.md:27` does not name. `README.md:307` and `ubuntu-touch/README.md:12` do not say the
release asset is `ubuntu.img.zst` and must be decompressed.

**Steps:**
1. `arch/README.md`: name the file exactly.
2. Both install steps: "Download `ubuntu.img.zst`, decompress it, and put it there as
   `ubuntu.img`."

**Verify:** `grep -F 'ArchLinuxARM-aarch64-latest.tar.gz' arch/README.md && grep -F 'ubuntu.img.zst' README.md && grep -F 'ubuntu.img.zst' ubuntu-touch/README.md`

---

## Task 35 — Small omissions

Severity: low. Finding: C9.

**Problem:** `droidian/README.md` omits `TESTING.md` and `KNOWN_ISSUES.md`;
`droidian/docs/README.md` omits `TESTING.md`; `guides/build-kernel.md` does not say
`10-prepare-kernel.sh` keeps existing copied files unless `FORCE_COPY=1`;
`guides/boot-loop-recovery.md` uses `$OPTS` in a way that needs bash or sh word splitting.

**Steps:**
1. Add the missing index links.
2. `build-kernel.md` section 1: "Existing copied files are kept; set `FORCE_COPY=1` to replace
   them."
3. `boot-loop-recovery.md`, before `OPTS=`: "Run these commands in bash or sh; zsh and fish do not
   split `$OPTS`."

**Verify:** `grep -qF TESTING.md droidian/README.md && grep -qF TESTING.md droidian/docs/README.md && grep -qF KNOWN_ISSUES droidian/README.md && grep -F FORCE_COPY=1 droidian/docs/guides/build-kernel.md && grep -F 'in bash or sh' droidian/docs/guides/boot-loop-recovery.md`

---

## Task 36 — Rebuild the handbook PDF and run the checks

Severity: required by Tasks 3, 4, 6, 9, 16 and 23.

**Problem:** `droidian/docs/HANDBOOK.pdf` is built from `HANDBOOK.md`; the edits above make it
stale.

**Steps:**
1. `python3 droidian/docs/build_handbook_pdf.py` (needs the Python `markdown_it` package).
2. `just check`.
3. Confirm only Markdown files and `HANDBOOK.pdf` changed.

**Verify:** `just check && ! git diff --name-only origin/main | grep -vE '\.(md|pdf)$'`

---

## Not fixed here

### Needs a code or repository change

| Finding | Item |
|---|---|
| 02 #1 | Add the backup gate, `needs_files`, `needs_known_system`, easy mode and Bluetooth extras to the Go installer |
| 02 #4 | Make `36-build-bluebinder.sh` work with docker |
| 02 #5, #14 | Add a dry run and confirmation to the after-install extras; add a dry run to `60-build-userdata.sh` |
| 03 #4 | Add `docs/logs/` to `.gitignore` |
| 03 #7 | Run the Python tests and doc checks in CI |
| C2 | Regenerate the kernel patches |
| C6 | Update `make_evidence_gifs.py` and rebuild the graphics |
| C9 | Verify SHA-256 in `firstboot.py` `grow_system`/`install_bluetooth`, or (owner) change the rule in `common/README.md` |
| Code note | `droidian/scripts/40-flash.sh:90` matches `*pacman*`, which also matches `PacmanPro` (2a Plus) in `restore-recovery`; the docs say the 2a Plus is not supported. The property value on a 2a Plus is unverified |

### Needs an owner or cc-py decision

| Finding | Decision |
|---|---|
| 02 #1 | `AGENTS.md` says the Go installer has the same safety rules; keep the rule or change it |
| 02 #10 | New State values for FEATURES.md #3, #5, #8 |
| 02 #12 | `DEVICE_DISTRO_MAP.md`: "Installs by itself: hand copy" (`:69`) against the installer entries; Droidian battery "untested" (`:135`) against the 2026-12-20 test; "Brightness ... untested everywhere" (`:137`) against "Brightness works"; whether the "Next step" at `:294` was done |
| 02 #15 | `AGENTS.md:47` asks for a status table in the handbook, which conflicts with its own "Status" section |
| 02 #16 | `TESTING.md` is labelled "Build of 2026-12-19" but lists sound, first recorded working on 2026-12-20. Which build testers receive, and the date to show |

### Unverifiable from the repository

- Which build outside testers receive (02 #16).
- Whether `BLUEBINDER_ENGINE=podman` works, and whether arm64 emulation is needed (02 #4).
- External boot-loop tool commands, the Nothing kernel base commit and `git am` against it, and
  the firmware archive contents.
- Anything that needs the phone, including the effects described in Tasks 1, 2 and 11.

---

## Known coverage gaps

- Some documents with findings have no explicit "read in full" record, for example
  `DEVICE_DISTRO_MAP.md`, `PROJECT_HANDBOOK.md`, `droidian/CHANGELOG.md`, `FILE_GUIDE.md`,
  `CONTRIBUTING.md`, `AGENT_BRIEF.md`, `FEATURES.md` and `common/drivers/README.md`.
  `docs/plans/2026-12-12-rip-readme-fixes.md` was examined only for its historical wording.
- `common/installer-go/README.md`: the log browser claim has no recorded result; the GUI build and
  live downloads were not tested.
- The Go `model.go` and `app.go` were searched for safety behaviour and labels, not reviewed whole.
  The Python `gui.py` was not exercised (no PySide6).
- Non-Markdown user text and images (`hints.py`, `installer.json` text, the Go frontend, SVG/GIF
  captions, screenshots) were not audited beyond the points cited.
- History before 2026-12-15 was not available (shallow clone).
- `HANDBOOK.pdf` was compared with the Markdown in one direction only.
- `just check` was not run as a whole during the audit (`just` not installed); shell syntax and the
  PDF rebuild were not run.
- Nothing was run on a phone, and no kernel sources were available.

## Definition of done

- Every verify command passes; loops that print `MISSING` print nothing.
- Task 1: all three switch commands refuse to overwrite an existing `rootfs.img`.
- Task 2: the Go README states the missing checks, and TESTING limits its backup claim to Python.
- Task 3: every place that expects a booted Android 2.6 says it did not finish booting on the test
  phone.
- Task 4: the handbook names the current image route, scripts 34, 36 and 60, and six blocked
  drivers.
- Task 5: no document claims the after-install extras have a dry run.
- Task 6: the zip folder, URL, deb requirement and tools are documented.
- Tasks 7-8: the log scrubbing and ADB warnings sit where users act.
- Tasks 9-12: no literal slot overrides, the Bluetooth limit is stated, no `modules-load.d`
  instruction, and image users are not sent to `55-device-fixes.sh`.
- Tasks 13-14: the README points to the installer, and three distro READMEs say "Not standalone".
- Tasks 15-17: listed contradictions, menu names and Bluetooth lines are fixed; map lines 69, 135,
  137 and 294 are untouched.
- Tasks 18-22: installer, features, easy-mode plan, patches and architecture docs match the code.
- Tasks 23-28: the dry-run exception, project handbook facts, image path, checklist references,
  checks and file guide are updated.
- Tasks 29-35: changelog, links, small errors and omissions are fixed.
- Task 36: the PDF is rebuilt, `just check` passes, and only documentation changed.
