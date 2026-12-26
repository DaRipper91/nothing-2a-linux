# Guide: boot loop with no fastboot and no recovery

For a Nothing Phone (2a) that keeps restarting and reaches neither fastboot nor a recovery
menu. If fastboot works, use [flash, backup & recovery](flash-and-recovery.md) instead.

Used once, on 2026-12-25, on a dual-boot test phone (Droidian on slot b), from an ARM Linux
computer. Other computers and phone layouts have not been tried.

> **Warning:** this tool works by exploiting the phone's download loader, which gives it write
> access to every partition. A wrong write can brick the phone. Never write `preloader` or
> `lk`. Read first, keep the copy, and write only what you have a reason to change.

## Get the tool

Follow [R0rt1z2/pacman-flash-tool](https://github.com/R0rt1z2/pacman-flash-tool). It uses
[Penumbra](https://github.com/shomykohai/penumbra) (`antumbra`). Get the loader, auth file
and preloader from their release: do not add them to this repository.

The run on 2026-12-25 used a copy recorded as release `pacman-penumbra-v1.0.0`, with `antumbra`
built locally from a Penumbra checkout at commit `f721520`. The three files it used:

| File | SHA-256 |
|---|---|
| `bin/DA_MT6886.bin` | `a6b213c395c01580fb0dfa586580dd793e80b4d54c4d4d56359bfc196c19adcd` |
| `bin/auth_sv6.auth` | `6875e96e39bb2810cb330f977ea02e522ccb19f833be4cbc75a1eb12ed71a92a` |
| `bin/preloader_raw.img` | `e9cc1560df05ed6035a8f5d8b9fe194772cc69e4194010ac78a1f81b6f7113a2` |

These are the sums of the files on that computer. They were not compared against a fresh download
of the release. If yours differ, stop and find out why before running anything.

On an ARM computer, build `antumbra` from the Penumbra source (`cargo +nightly build
--release`) and use it in place of the released binary.

All commands below run from the tool's folder. Run them in bash or sh; zsh and fish do not split `$OPTS`.

```bash
OPTS="--da bin/DA_MT6886.bin --auth bin/auth_sv6.auth --pl bin/preloader_raw.img"
```

## Reach download mode

`lsusb` shows the mode: `0e8d:2000` is the preloader, `0e8d:0003` is download mode (BROM).

From a freshly started preloader, no buttons are needed:

```bash
rm -f .antumbra_state
bin/antumbra crash
```

Otherwise force the phone off, then hold **Volume Up + Volume Down** while plugging in USB.

## Two traps

- **Delete `.antumbra_state` before every run.** With a leftover file, a new run can skip
  authentication. Seen as `Partition ... not found` or `An auth file is needed`.
- **Run one command per download-mode session.** Before the next command, unplug, force the
  phone off and reach download mode again.

Also seen on 2026-12-25:

- **`crash` is for the preloader only.** Run in download mode, it jams the handshake.
- **`write-all` skipped the first file in the folder and still reported success.** Write one
  partition at a time, and read back anything that matters.
- **`set-active-slot` zeroes the start of `misc`,** which erases any boot command. It does
  nothing if the slot is already active.

## Look before writing

`misc` carries notes to the bootloader and `expdb` holds the preloader and bootloader logs.
`expdb` holds only about the last 9 boots, so read it soon after a failure. `lk boot mode = 2`
there means the bootloader chose recovery.

Read several partitions in one session with `read-all`, naming everything to **skip** with
`-s a,b,c`, or read one at a time:

```bash
rm -f .antumbra_state
bin/antumbra upload misc misc.bin $OPTS
head -c 2048 misc.bin | strings
```

These copies contain device data. Do not commit or share them.

## Fix: a stale recovery command

If `misc` shows `boot-recovery` (the case seen here also had `--prompt_and_wipe_data` and
`--reason=init_user0_failed`) and the slot you boot has no Android recovery, nothing clears
the command. In the case above the phone looped, and it booted again after the command was
removed.

The same loop can follow a slot change. A request for recovery stays in `misc` until a recovery
clears it. On the test phone, slot a was given 3 tries with a request set; the bootloader fell
back to slot b with the request still there, and slot b, which had no recovery, looped.

Blank only the first 2048 bytes. The A/B slot record starts right after them.

```bash
test "$(stat -c %s misc.bin)" = 524288 &&
  cp misc.bin misc-cleared.bin &&
  dd if=/dev/zero of=misc-cleared.bin bs=2048 count=1 conv=notrunc &&
  cmp <(tail -c +2049 misc.bin) <(tail -c +2049 misc-cleared.bin) && echo "rest unchanged"
```

If it does not print `rest unchanged`, stop. Before writing, `ls -l misc.bin misc-cleared.bin` must
show 524288 bytes (512 KiB, the size of `misc` on this phone) for both.

Reach download mode again, then:

```bash
rm -f .antumbra_state
bin/antumbra download misc misc-cleared.bin $OPTS
```

Unplug, force the phone off and start it normally. To undo, write the original `misc.bin`
back the same way.
