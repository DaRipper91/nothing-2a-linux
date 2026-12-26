# File guide

This guide covers the `droidian/` subtree. Run its host commands from there. "Goes to" is the intended destination after scripts run, not a claim that the current end-to-end installer has been validated. See [Device-Distro Map](../DEVICE_DISTRO_MAP.md) for reproduction gaps and all five distros.

| File | Goes to | Purpose | Placeholders / edit before use |
|---|---|---|---|
| `README.md` | stays here | What runs where, the phases, and the facts the kit relies on | none |
| `SETUP_GUIDE.md` | stays here | Step-by-step guide with the three gates and how to get back to Android | none |
| `AGENT_BRIEF.md` | give to opencode / Claude Code | Rules plus tasks K1–K6, D1, A1–A2, with acceptance criteria and STOP gates | none |
| `FILE_GUIDE.md` | stays here | This table | none |
| `scripts/60-build-userdata.sh` | build host | Builds the userdata image; no dry run | optional `PASSWORD_HASH`, `SSH_KEYS`, `SSH=off`, `SSH_PASSWORD=off` |
| `scripts/stage-fixes.sh` | build host | Collects what `device/install.sh` needs; used by 55 and 60 | none |
| `device/install.sh` | runs on the phone | Installs the modules and fixes | none |
| `firstboot/pacman-firstboot.sh` | into the image | First-start install of drivers and fixes | none |
| `firstboot/pacman-firstboot.service` | into the image | Runs the first-start script | none |
| `firstboot/grow-userdata.py` | into the image | Grows userdata to fill the phone | none |
| `downloads.sha256` | stays here | Pinned checksums of the Droidian zips | none |
| `boot-images.sha256` | stays here | Pinned checksums of the boot images | none |
| `scripts/test_firstboot.py` | stays here | Test of the first-start script | none |
| `scripts/test_sound.py` | stays here | Test of sound startup | none |
| `scripts/test_wait_bootloader.py` | stays here | Test of the bootloader wait | none |
| `scripts/tools/fetch-third-party.sh` | build host | Fetches the kernel config checkers | none |
| `scripts/tools/team.sh` | build host | Unattended build team (legacy paths) | none |
| `config/pacman.env` | stays here (shared by numbered host scripts) | Paths, repo URLs, branches, container images, API level, Fedora image, DRY_RUN default | `KERNEL_FORK`, `STOCK_FIRMWARE_BUILD`, `STOCK_FIRMWARE_DIR`, `FLASH_SLOT`, `RECOVERY_SLOT`. Optional: `WORK_ROOT`, `FEDORA_IMAGE` |
| `scripts/lib.sh` | stays here | Shared helpers: `run` (dry-run aware), `confirm`, `need`, `placeholder_check` | none |
| `scripts/00-preflight.sh` | stays here | Read-only checks of host tools, disk, docker, and phone state (Android version, vendor API, unlock, root) | none |
| `scripts/05-backup-partitions.sh` | stays here → backups in `$BACKUP_DIR` | Raw `dd` backup of named partitions, skipping userdata/otp/block aliases (super opt-in), with sha256 verification. Protects IMEI and calibration | `INCLUDE_SUPER=1` to add super |
| `scripts/10-prepare-kernel.sh` | stays here → writes `$KERNEL_DIR` | Clones the Nothing kernel and modules repos, creates the `droidian` branch, installs packaging and fragments, sets `KERNEL_BASE_VERSION`, adds the `fork` remote | needs `KERNEL_FORK` for the remote |
| `scripts/20-inspect-stock.sh` | stays here → writes `$STOCK_DIR` | Pulls `/proc/config.gz`, cmdline and module lists from the phone; unpacks stock boot/init_boot/vendor_boot in the container; writes `REPORT.md` | needs `STOCK_FIRMWARE_DIR` |
| `scripts/30-build-kernel.sh` | stays here → `$PACKAGES_DIR`, `$WORK_ROOT/images` | Runs `releng-build-package` in the Droidian container and collects the boot images and merged `.config` | none |
| `scripts/35-adaptation-rootfs.sh` | stays here → `$WORK_ROOT/adaptation` | `init` / `package` / `add-kernel` / `index` / `rootfs`: Droidian's adaptation and image flow, adjusted for trixie and a CachyOS host | none |
| `scripts/45-flash-stock.sh` | stays here | Downgrades slot a to stock firmware: `os`, `firmware`, `undo <backup>`. Never writes `preloader` or `lk`. **Writes to the phone** | none. You run it, never an agent |
| `scripts/40-flash.sh` | stays here | Flashes Droidian; with `45`, the numbered Droidian scripts that flash partitions. `kernel`, `rootfs <img>`, `restore <backup>`, `restore-recovery <backup>`. Keeps the recovery slot intact. Checks the product is Pacman, asks for YES | none. You run it, never an agent |
| `scripts/32-build-mali.sh` | build host → `$WORK_ROOT/mali` | Builds three matching Mali r38p1 modules, with `../common/patches/mali-pid-namespace.patch` applied | current kernel build output required |
| `scripts/34-build-audio.sh` | build host → patched audio module | Module built this way played and recorded on the test phone | kernel source and debs |
| `scripts/36-build-bluebinder.sh` | build host → patched bluebinder | A `bluebinder` built with these changes brought Bluetooth up on the test phone. Known limit: the script passes `--arch arm64` to the container engine, and `docker run` (29.10.2, the configured default) rejects that flag. No working engine setting has been verified. | network |
| `scripts/33-build-connsys.sh` | build host → connectivity modules | Records Wi-Fi/BT cross-build; current script unverified end to end | match running kernel |
| `scripts/55-device-fixes.sh` | host → phone over SSH | Installs modules, overlay and boot services; manual steps worked, script not device-tested | `PHONE` optional; review before `DRY_RUN=0` |
| `scripts/50-fedora-distrobox.sh` | copy to the phone (`~`) | Installs podman and distrobox, creates the Fedora box, upgrades it, exports apps | `EXPORT_APPS`, `EXTRA_PACKAGES`, `FEDORA_IMAGE` (env vars) |
| `scripts/tools/check-fragments.py` | stays here | Checks that each requested kernel option survived the merge; diffs against stock config | none |
| `scripts/tools/fit-init-boot.py` | host build images | Moves the initramfs from oversized `init_boot.img` into `vendor_boot.img` and drops the duplicate in `boot.img`; run by `30-build-kernel.sh` | verify image sizes and headers |
| `../common/kernel/debian/kernel-info.mk` | `$KERNEL_DIR/debian/` | Droidian kernel packaging settings: GKI header v4, init_boot, vendor_boot, DTB, toolchain, flash info | values tagged `[VERIFY]` (task K1) |
| `../common/kernel/debian/rules` | `$KERNEL_DIR/debian/` | Standard Droidian rules (includes `kernel-snippet.mk`) | none |
| `../common/kernel/debian/source/format` | `$KERNEL_DIR/debian/source/` | `3.0 (native)` | none |
| `../common/kernel/droidian/pacman.config` | `$KERNEL_DIR/droidian/` | Device fragment: module signing and KMI trimming off, Halium needs, RNDIS and debug, container options | early-boot `=y` drivers (task K4) |
| `../common/kernel/droidian/modules.load` | `$KERNEL_DIR/droidian/` | vendor_boot module list, including the four display-chain additions. No comments allowed; confirm every name exists in build output | validate built ramdisk and module dependencies; updated list not yet flashed |
| `docs/MODULES.md` | stays here | Why stock modules won't load, where each module set comes from, modules.load rules, Mali version lock | none |
| `docs/DEVICE_NOTES.md` | stays here, or commit it to your port repo | Running record: identity, boot params, gates, hardware checklist, decisions | fill in as you go |

Files created at run time, not shipped: `droidian/mt6886.config` (copied from Nothing's `mgk_64_k515_defconfig`), `droidian/container.config` and `droidian/common_fragments/{halium,droidian}.config` (from Droidian's common_fragments), and everything under `../../workshop/`.
