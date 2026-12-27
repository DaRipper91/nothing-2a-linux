# Easy mode and expert mode: design

Update 2026-12-26: `common/installer/easy.py` now exists (commit 4f17c33) and its tests pass; it is untried on a
phone. The text below is the original design.

Status: proposal, nothing implemented or run. Python installer only. Functions marked NEW do not exist yet;
all others were read in the code on 2026-12-22.

## Shape
- After picking a distro, a two-row screen: **Easy install** (preselected) and **Expert menu** (today's ten entries,
  unchanged). It cannot be an eleventh entry: `test_core.py` caps `hints.ACTIONS` at ten.
- Easy mode is one plain-text conversation inside `tui.outside_menu`, so the same code runs in the GUI terminal.
- It adds stops and never removes one. Every real write goes through `tui.do_install`, which keeps
  `phone.to_bootloader`, `flash.preflight`, `tui.backup_gate` and each script's own YES. Easy mode never answers these.
- Easy mode never repairs, returns to stock, builds an image or unlocks the bootloader. It names the expert entry.

## Step sequence
| # | Step | Uses | Stops when |
|---|---|---|---|
| 1 | Unfinished run? Read the journal (see Re-runs) | `read_journal` NEW | It belongs to another phone or a mode easy mode does not use |
| 2 | Look at the phone | `scan.scan`, `scan.describe` | See Mode selection. No question is asked that could turn a guess into a write |
| 3 | Pick the mode, say why and what it erases | `choose` NEW | No row allows a mode |
| 4 | **One check**, one list for PC, phone and files, each OK / MISSING / CHECK LATER with its fix | `core.check_tools`, `core.verify_group`, `core.check_backup`, `shutil.disk_usage` | Anything required is missing. All problems are shown at once |
| 5 | Full install only: ask, then fetch stock files (about 3.3 GB download) | `extract-stock.sh` via `flash.run_steps` | Declined, download or checksum failure |
| 6 | Dry run | `do_install(dry=True)` | Any script fails |
| 7 | "This ERASES the phone. Continue to the real install? [y/N]" | `input` | Anything but y |
| 8 | Restart into the bootloader, check again, write | `do_install(dry=False)` | Any existing gate, or a different phone than in step 2 |
| 9 | Restart, watch, check, offer to grow storage | `tui.follow`, `tui.ask_grow` | Never writes a partition. Failure points to "Watch" or "Repair" |

What the single check in step 4 requires:

- **Tools.** `adb`, `fastboot`, `ssh`; for a full install also `7z` and `curl` or `aria2c`. `img2simg` and `mke2fs`
  only build images, so testers do not need them. Print the install command; do not run a package manager.
- **System image.** `userdata.sparse.img` present and matching the `SHA256SUMS` beside it, as `preflight` does.
- **Boot images (full install).** The "Droidian boot images" group passes `core.verify_group`.
- **"Droidian downloads"** is not checked. If files from the sender are missing, name each file and its folder.
- **Stock firmware (full install).** Missing is not a stop: "will be downloaded in step 5".
- **Disk space.** TESTING.md says about 20 GB. Require it only if stock is not yet unpacked.
- **Backup.** `core.check_backup` with the hash of `adb get-serialno`. None: stop here, before the download, with the
  instructions `backup_gate` prints now. No `PHONE` file, or no serial over a Linux link: CHECK LATER.
  This is only an early warning; `backup_gate` still decides in step 8.
- **Lock state and battery.** CHECK LATER unless already in the bootloader. `preflight` decides.

## Mode selection rules
`choose` takes the scan and the journal and returns a mode or a reason to stop. First matching row wins.
"Live" means identified in this scan (`system` set, `seen` empty). A remembered system is shown but never picks a mode.

| What is seen | Easy mode does |
|---|---|
| `several`, `unauthorized`, `offline`, `none` | Stop with the text from `phone.MODES`; for `none` also `phone.BUTTONS` |
| Journal: this phone, write unfinished; phone in bootloader, fastbootd or rescue | Offer the **same** mode, from its first step |
| Journal: written, first start not confirmed | Go to step 9; do not write again |
| Live Nothing OS, on a release known to work | Full install |
| Live Nothing OS, newer or unreadable release | Stop: not solved yet. Expert menu |
| Live "another Android", including empty `getprop` answers | Stop. The manifest recommends the full install, but `android_system` also says this when it read nothing |
| Live Droidian, read from `/etc/os-release` | Already installed: offer check and grow. Reinstall (system only, erases data) is a separate choice, default No |
| Live Sailfish, Ubuntu Touch, FuriOS or Arch | Stop, expert menu (open question 2) |
| Linux with a guess, or only an SSH greeting | Stop: "It could be X or Y" |
| Bootloader, fastbootd, recovery, sideload or rescue, no journal | Stop: "I can see a Phone (2a) but not what is on it. Start it normally and run this again, or use the expert menu" |

- Pick the mode by a NEW `"id"` in `installer.json` (`system`, `full`, `repair`, `stock`), never by list position.
- After `choose`, require `scan.fit(mode, system) == "recommended"`, or stop. Two rules must agree.
- `active slot is not a` stays a refusal in `preflight`. Easy mode never switches slots or modes to get past it.

## Re-runs and failures
NEW journal `easy-install.json` in the work folder: phone hash (`core.phone_id`), mode id, stage, time. No serial.

- `do_install` writes stage `writing` after all gates pass and just before `flash.run_steps`, for expert installs too.
  It also deletes the remembered system: a half-written phone is no longer what it was.
- Success sets `written`. `follow` sets `done` when SSH answers. A live system identified by a scan outranks the journal.
- **Before step 8:** nothing is written to the phone. Start again; verified downloads are kept, partial ones resume.
- **At a YES prompt:** the script exits as "aborted". The installer cannot tell which script it was, so it says "may be partly written".
- **During a write:** say "Do not restart into the system. Leave the cable in and run Easy install again." A re-run
  starts at the mode's first script; it never skips one. Stock files are already unpacked, so this is quick.
- **Full install stopped after the stock step:** the phone may start Android 14 with data erased. That is live Nothing OS, so full install again.
- **Left in fastbootd:** `phone.to_bootloader` already offers the way back.
- **Wrong phone:** the hash of `serialno` in the bootloader must match the journal, and step 2 when adb gave a serial.
- **First start fails:** never re-flash automatically. Give the report path and the "Repair the startup files" entry.
- **Same step fails twice:** give the log path and TESTING.md's rule: do not improvise a flash, ask.

## GUI
- `gui.py`: an "Easy install" button above the action list calls `launch("easy")`; the list gets the heading "Expert".
- No second copy of the logic: `headless.py` gets action `easy`, and all questions appear in the GUI terminal.

## Code changes
| File | Change |
|---|---|
| `common/installer/easy.py` NEW | `choose(found, journal, distro)`, pure; `check_all(distro, mode, found)` returns rows; `run(distro)` does the sequence |
| `core.py` | `read_journal`, `write_journal` NEW, tolerant of a missing or damaged file like `scan.recall` |
| `scan.py` | `android_system` / `scan` also return `release` as a field; fix the version test; `forget` NEW |
| `tui.py` | Split `do_install`: NEW `run_install` returns `(ok, lines)`, `do_install` keeps its present result. Move the "not suitable" refusal from `install` into it. Add the easy/expert screen in `app`. `follow` offers to grow storage when `watch` returns None too |
| `flash.py` | `preflight` verifies the file groups a mode names, before the first erase |
| `installer.json` | `id` per mode; `needs_files: ["Droidian boot images"]` on full and repair |
| `headless.py` | Action `easy`; exit code 1 when an install fails |
| `hints.py`, `gui.py`, `TESTING.md` | Texts, button, shorter tester steps |

Order: (1) the fixes in the next section, (2) `run_install` and journal, (3) `easy.py`, (4) GUI and docs. The Go installer follows later.

## Existing gaps found (fix first, they also affect expert mode)

As of 2026-12-26: 2, 3, 4 and 6 are fixed; 1 is partly fixed (`scan.py` accepts releases 13 and 14); 5 is partly
fixed (the remembered system is cleared on a write; it still has no phone id); 7 is open (the dry run skips preflight).
Later the same day: 5 is fixed (the remembered system records which phone, where the phone gives a
serial), and 7 is fixed for files (a dry run now fails when the image or a needed file is missing or
altered; it still does not ask the phone).

1. `scan.android_system` treats only Android release 13 as fine. The repo's docs say 2.6 is an Android **14** system on an
   Android 13 vendor, so a correct 2.6 phone gets the "newer than 2.6" warning. Release 14 alone may not prove 2.6 either.
2. Before a full install, nothing checks the Droidian boot images. `45-flash-stock.sh os` erases the phone first; only then
   does `40-flash.sh kernel` notice a missing file. It checks presence and size, never the pinned checksum.
3. "Not suitable" is refused only in `tui.install` and `gui.py`. `headless.py install --real` skips that refusal.
4. "I don't know" removes that protection: `scan.fit(mode, None)` is empty, so system-only is allowed.
5. `phone-system.json` does not say which phone it describes and survives a failed install.
6. `headless.main` returns 0 after a failed install, so the GUI prints "exit code 0".
7. The dry run skips `preflight` and a missing image or boot file does not fail it. "Dry run finished" does not mean ready.

## Tests (plain asserts with injected fakes, as in `test_core.py`)
- `choose`: every row of the table. For every phone mode with no live system and no journal, it never returns a mode.
- A remembered system alone never selects a mode; a journal from another phone never resumes.
- `run` with fakes: each stop makes no real `run_steps` call; answering Enter everywhere writes nothing.
- Easy mode reaches a write only through `run_install`; `preflight` or `backup_gate` returning False means no write.
- Missing or altered boot image: refused before the first script. "Not suitable" is refused through `headless.run`.
- Journal: `writing` after a non-zero script and after Ctrl+C; damaged file reads as none. Failed install: exit code 1.
- Not covered by tests: the full install on a real phone. Until it has run end to end, easy mode must say "untested".

## Open questions for the owner
1. Which Android builds may start a full install? Recommend only builds you have tried; I found no end-to-end run of any.
2. Should easy mode replace other Linux systems? The manifest recommends system-only for them. Recommend no for now:
   only slot a is checked, not that its startup files are Droidian's.
3. Should easy mode offer the full install before it has run once end to end? Recommend a dry run only until then.
4. Should the pinned boot-image check also apply in expert mode? Recommend yes; people testing their own kernels
   would then have to run `40-flash.sh` directly.
5. Should "I don't know" block system-only in expert mode? Recommend yes; Repair and Return to stock stay available.
6. `DEVICE_DISTRO_MAP.md` lists a public release with boot images (`droidian-kernel-20261214`). If they match
   `boot-images.sha256`, easy mode could download them; only the system image would come from you.
   Checked 2026-12-22: GitHub's digests for all four boot images match `boot-images.sha256`.
