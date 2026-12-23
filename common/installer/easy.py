"""Easy install: one guided path. It adds stops to the expert menu's install and removes none.

Every write goes through tui.run_install, so preflight, the backup gate and each script's own
YES still apply. Design: droidian/docs/plans/2026-12-22-easy-expert-mode.md
"""
import shutil

import core
import flash
import phone
import scan
import tui

NEED_GB = 20                        # free space for unpacking the stock archives
SOFTWARE = ("13", "14")             # Nothing OS releases a full install may start from
EXPERT = "For anything else, use the expert menu."


def serial_of(run=core.run):
    """The attached phone's serial number, or "" when it cannot be asked."""
    serial = core.fastboot_var("serialno", run(["fastboot", "getvar", "serialno"]))
    if not serial:
        serial = run(["adb", "get-serialno"]).strip()
    return "" if not serial or " " in serial or serial == "unknown" else serial


def choose(found, journal, serial):
    """(what, mode id, system, lines). what is "install", "watch", "installed" or "stop".

    Only a system identified in this scan can pick a mode; a remembered one never does.
    """
    state = found["mode"]
    stop = lambda *lines: ("stop", None, None, list(lines) + [EXPERT])
    if state in ("several", "unauthorized", "offline", "none"):
        return stop(phone.MODES[state], *(phone.BUTTONS if state == "none" else []))
    live = found["system"] if not found["seen"] else None
    if journal and not live:
        same = bool(serial) and journal.get("phone") == core.phone_id(serial)
        if journal.get("stage") == "written" and (same or not serial):
            return "watch", journal.get("mode"), journal.get("system"), [
                "The last install was written but its first start was not confirmed."]
        if journal.get("stage") == "writing" and same and state in ("bootloader", "fastbootd"):
            if journal.get("mode") not in ("full", "system"):
                return stop("A repair or return to stock stopped partway.")
            return "install", journal["mode"], journal.get("system"), [
                "The last install on this phone stopped partway, so it starts again from its first step."]
    if live == "nothing-os":
        if found.get("release") not in SOFTWARE:
            return stop("This Nothing OS is newer than 2.6, or its version could not be read.",
                        "Coming from it has not been solved yet.")
        return "install", "full", live, ["Nothing OS is on the phone, so this is a full install."]
    if live == "droidian":
        return "installed", "system", live, ["Droidian is already on this phone."]
    if live:
        return stop(f"This phone runs {scan.SYSTEMS[live]}. Easy install does not replace it yet.")
    if found["guess"]:
        return stop("It could be " + " or ".join(scan.SYSTEMS[g] for g in found["guess"]) + ".",
                    "Easy install does not guess before it erases.")
    return stop("I can see the phone but not what is on it.",
                "Start it normally, with USB debugging on for Android, and run this again.")


def check_all(distro, mode, serial, root=None, which=shutil.which, free=None):
    """One list for the computer, the files and the backup: (status, text). "missing" stops."""
    root = root or core.work_root()
    rows = []
    full = any("extract-stock" in step[0] for step in mode["steps"])
    for tool in ("adb", "fastboot", "ssh") + (("7z",) if full else ()):
        rows.append(("ok" if which(tool) else "missing", f"program: {tool}"))
    if full:
        rows.append(("ok" if which("aria2c") or which("curl") else "missing", "program: aria2c or curl"))
    image = root / distro["image"]
    sums = image.parent / "SHA256SUMS"
    good = image.is_file() and sums.is_file() and core.read_sums(sums).get(image.name) == core.sha256(image)
    rows.append(("ok" if good else "missing", f"system image and its SHA256SUMS: {image}"))
    for group in distro["files"]:
        if group["label"] in mode.get("needs_files", []):
            ok, notes = core.verify_group(group, root=root)
            rows.append(("ok" if ok else "missing", "\n    ".join(notes)))
    stock = next((g for g in distro["files"] if g["dir"].startswith("stock/")), None)
    if full and stock:
        if core.verify_group(stock, root=root)[0]:
            rows.append(("ok", "stock firmware"))
        else:
            rows.append(("later", "stock firmware: will be downloaded if needed (about 3.3 GB) and unpacked"))
            space = free if free is not None else shutil.disk_usage(root if root.is_dir() else core.REPO).free
            rows.append(("ok" if space >= NEED_GB * 10 ** 9 else "missing", f"{NEED_GB} GB of free disk space"))
    folder, notes = core.check_backup(serial, root)
    if not folder:
        rows.append(("missing", "\n    ".join(notes + [
            "Saving the IMEI partitions needs root on the phone (see droidian/TESTING.md):",
            "IDENTITY_ONLY=1 DRY_RUN=0 bash droidian/scripts/05-backup-partitions.sh"])))
    else:
        sure = serial and (folder / "PHONE").is_file()
        rows.append(("ok" if sure else "later", "identity backup" + ("" if sure else ": you will be asked whose it is")))
    rows.append(("later", "bootloader unlocked and battery charged: checked in the bootloader"))
    return rows


def run(distro, ask=input, look=None, install=None, fetch=None, serial=None):
    """(succeeded, lines to show)."""
    install = install or tui.run_install
    print("Looking at the phone...")
    found = (look or scan.scan)()
    print(scan.describe(found))
    serial = serial_of() if serial is None else serial
    what, mode_id, system, lines = choose(found, core.read_journal(), serial)
    if what == "stop":
        return False, lines
    print("\n".join(lines))
    if what == "watch":
        return True, tui.follow(distro)
    if what == "installed":
        pick = ask("1 check it, 2 make the storage bigger, 3 reinstall (ERASES it). Enter does nothing: ").strip()
        if pick == "1":
            return True, tui.follow(distro)
        if pick == "2":
            return True, tui.ask_grow()
        if pick != "3":
            return True, ["Nothing was changed."]
    mode = next(m for m in flash.modes(distro) if m["id"] == mode_id)
    if tui.refusal(mode, system):
        return False, tui.refusal(mode, system)
    print(f"\n{mode['name']}\n{mode['about']}\n\nChecking everything:")
    rows = check_all(distro, mode, serial)
    for status, text in rows:
        print(f"  {status.upper():<8}{text}")
    if any(status == "missing" for status, _ in rows):
        return False, ["Nothing was changed. Fix what is marked MISSING above and run this again."]
    if any("extract-stock" in step[0] for step in mode["steps"]):
        if ask("\nGet and unpack the stock firmware now? Only this computer changes. [Y/n] ").strip().lower() == "n":
            return False, ["Nothing was changed."]
        if not (fetch or fetch_stock)():
            return False, ["Getting the stock firmware failed; the messages above say why. Run this again to resume."]
    print("\nDry run first. Nothing is written to the phone.")
    ok, lines = install(distro, mode, True, system)
    if not ok:
        return False, lines
    if ask("\nThis ERASES the phone. Continue to the real install? [y/N] ").strip().lower() != "y":
        return True, ["Nothing was written to the phone."]
    return install(distro, mode, False, system)


def fetch_stock():
    command = ["bash", str(core.REPO / "common/installer/extract-stock.sh")]
    return flash.run_steps([command], flash.script_env(False), flash.new_log("stock")) == 0
