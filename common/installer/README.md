# Installer

A text menu, run on a Linux computer, that will install a distro on the Nothing Phone (2a).

```sh
python3 common/installer/tui.py
```

It scans which system is on the phone and marks the install modes that fit it, checks the computer and the phone, finds which mode the phone is in and restarts it into
the bootloader after asking, verifies downloads, sets the password and SSH choices,
builds Droidian's image, installs by running the distro's own flash scripts, then watches the
first start and saves a report. The install modes can be run dry first, and each flash script asks
for `YES`. A dry run also fails if the built image or a file the mode needs is missing or altered; it
does not check the phone. The after-install extras (storage growth, Bluetooth) have no dry run and no `YES` prompt:
they ask for the phone's sudo password (the window version adds one Yes dialog). **The full route from stock Nothing OS has been run once, by an outside tester (2026-12-22)** (see the [Device-Distro Map](../../DEVICE_DISTRO_MAP.md)).

**A custom recovery on slot `a` (OrangeFox, TWRP) is overwritten.** The installer writes slot `a`
and sets `RECOVERY_SLOT=none`, so the flash scripts' slot check does not protect it. This applies
to the full install, the startup-file repair and the return to stock. "Install the system only"
writes the data partition, not the slot.

To put it in the app menu:

    sh common/installer/add-to-menu.sh

The menu entry runs the installer from this folder, so it follows whatever is checked out.

After the first start, "After install: extras (storage, Bluetooth)" grows Droidian's system image from
8 GB to as much as safely fits, or turns on Bluetooth.

After picking a distro you can choose **Easy install** (`easy.py`; new and untried on a phone) or the expert
menu. Design: [easy and expert mode](../../droidian/docs/plans/2026-12-22-easy-expert-mode.md).

Before "Build": run `34-build-audio.sh` for sound (otherwise the image is built without it, with only a
warning), and `36-build-bluebinder.sh` for Bluetooth. Known limit: the script passes `--arch arm64` to the container engine, and `docker run` (29.10.2, the configured default) rejects that flag. No working engine setting has been verified.

Every menu has a help panel for the highlighted entry, a badge saying whether it writes to the
phone, number keys, and `?` for button combinations. `NO_COLOR=1` turns colour off.

A window version, `gui.py`, needs PySide6. It shows the same hints and badges and runs each action
through `headless.py` in a pseudo-terminal, so the scripts' questions (YES, sudo, ssh) work as in the
text menu. Run `python3 common/installer/gui.py`, or `sh common/installer/add-to-menu.sh` for a menu entry.

Features being considered, including backups: [FEATURES.md](FEATURES.md).

## Adding a distro

Put an `installer.json` in the distro's folder. The menu picks it up.

| Key | Meaning |
|---|---|
| `order` | Position in the menu |
| `name`, `status`, `about` | Text shown in the menu |
| `files` | Groups to verify: `label`, `dir` (under `workshop/`), and either `pinned` (a checksum list in this repo) or `sums` (a list inside `dir`), plus optional `names` |
| `plan` | Steps, each with `text` and `built` |
| `build` | Optional script, from the repo root, that builds the userdata image on the computer |
| `image` | Where the built image lands, under `workshop/` |
| `modes` | What "Install" offers: `name`, `about`, `steps` (script and arguments, `{image}` is replaced), optional `needs_slot` |
| `modes[].id` | Stable name used by easy mode |
| `modes[].needs_files` | File groups that must verify before the first write |
| `modes[].needs_known_system` | Refused when the installed system is unknown |
| `modes[].recommended`, `modes[].not_for` | Systems the mode suits or is refused for |
| `modes[].leaves` | The system on the phone afterwards |
| `modes[].backup` | `warn`: a missing identity backup warns instead of stopping |

## Files

`scan.py` works out which system is installed, `phone.py` finds the phone's mode, `hints.py` holds the menu text and badges, `core.py` holds the checks, `flash.py` runs the scripts, `firstboot.py` and `phone_checks.sh`
watch and check the phone, `tui.py` is the menu, `stock-U2.6.sha256` the pinned checksums of
the stock images, taken from the list published with that firmware. `fetch-twrp.sh` and `twrp-0.1.sha256` do the same for the TWRP rescue image. `fetch-stock.sh` downloads
missing stock archives and checks them against `stock-U2.6-archives.sha256` (GitHub's digests for
those release files).

`easy.py` is the guided install, `headless.py` runs one action for the window version, `session.py` holds the
password and SSH choices, `grow-system.py` and `bluetooth.py` run on the phone for the after-install extras.

Tests, each run with `python3 common/installer/<name>`: `test_bluetooth.py`, `test_core.py`, `test_easy.py`,
`test_fetch_stock.py`, `test_gui.py` (skips without PySide6).
