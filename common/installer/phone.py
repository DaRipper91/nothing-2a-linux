"""Find the Phone (2a) among what is connected and, when a command can do it, restart it."""
import os
import subprocess
import time

import core
import firstboot

# What Android and recoveries report for the Nothing Phone (2a).
ANDROID_NAMES = ("pacman", "a142")

BUTTONS = ["Power the phone off (hold Power for about 10 seconds if it is stuck).",
           "Then hold Volume Down + Power with the USB cable connected."]

MODES = {
    "bootloader": "In the bootloader (fastboot). This is what installing needs.",
    "fastbootd": "In fastbootd, the recovery-side fastboot.",
    "android": "Android is running, with USB debugging on.",
    "recovery": "In a recovery, with adb.",
    "sideload": "In a recovery, waiting for a sideload.",
    "unauthorized": "Android has not allowed this computer. Accept the prompt on the phone.",
    "offline": "adb sees a device but it is not answering. Reconnect the cable.",
    "linux": "A Linux system is answering on the USB network.",
    "rescue": "The startup image could not boot and is offering its rescue shell.",
    "several": "More than one device could be the phone. Unplug the others first.",
    "none": "Nothing detected. It may be off, charging, still starting, or on a charge-only cable.",
}


def listed(output):
    """(serial, state) pairs from 'adb devices' or 'fastboot devices'."""
    rows = [line.split("\t") for line in output.splitlines() if "\t" in line]
    return [(row[0].strip(), row[1].split()[0]) for row in rows if row[1].strip()]


def survey(run=core.run):
    """Sort what adb and fastboot list into (phones, unknown, others).

    phones and unknown hold (serial, "fastboot" or "adb", state); others holds names of devices
    that answered as something else. Those are never sent anything.
    """
    phones, unknown, others = [], [], []
    for serial, state in listed(run(["fastboot", "devices"])):
        product = core.fastboot_var("product", run(["fastboot", "-s", serial, "getvar", "product"]))
        if product and product != core.PRODUCT:
            others.append(product)
        else:
            (phones if product else unknown).append((serial, "fastboot", state))
    for serial, state in listed(run(["adb", "devices"])):
        names = []
        if state in ("device", "recovery"):
            for prop in ("ro.product.device", "ro.product.model"):
                name = run(["adb", "-s", serial, "shell", "getprop", prop]).strip()
                if name and "error" not in name.lower():
                    names.append(name)
        if any(name.lower() in ANDROID_NAMES for name in names):
            phones.append((serial, "adb", state))
        elif names:
            others.append(names[-1])
        else:
            unknown.append((serial, "adb", state))
    return phones, unknown, others


def target(serial):
    """Point every later adb and fastboot command, the flash scripts' too, at one device."""
    if serial:
        os.environ["ANDROID_SERIAL"] = serial
    else:
        os.environ.pop("ANDROID_SERIAL", None)


def ignored_note(run=core.run):
    others = survey(run)[2]
    return f"Ignoring {', '.join(others)}: not a Phone (2a)" if others else ""


def detect(run=core.run, listening=firstboot.listening):
    phones, unknown, _ = survey(run)
    target(None)
    network = ("linux" if listening(firstboot.PHONE, 22)
               else "rescue" if listening(firstboot.RESCUE, 23) else None)
    found = phones or ([] if network else unknown)
    if len(found) > 1:
        return "several"
    if not found:
        return network or "none"
    serial, tool, state = found[0]
    target(serial)
    if tool == "fastboot":
        userspace = core.fastboot_var("is-userspace", run(["fastboot", "getvar", "is-userspace"]))
        return "fastbootd" if userspace == "yes" else "bootloader"
    return {"device": "android"}.get(state, state if state in MODES else "offline")


def is_2a(run=core.run):
    """True or False from Android's own answer, None when it cannot be asked."""
    names = [run(["adb", "shell", "getprop", p]).strip().lower()
             for p in ("ro.product.device", "ro.product.model")]
    if any(name in ANDROID_NAMES for name in names):
        return True
    return False if any(name and "error" not in name for name in names) else None


def linux_command(user, where="bootloader"):
    """Restart a Linux system, into the bootloader unless told otherwise. ssh and sudo ask for passwords themselves."""
    command = ["ssh", "-t", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null",
               "-o", "LogLevel=ERROR"]
    if firstboot.key_path().is_file():
        command += ["-i", str(firstboot.key_path())]
    # Sailfish has devel-su; the others have sudo.
    return command + [f"{user}@{firstboot.PHONE}",
                      f"if command -v devel-su >/dev/null; then devel-su reboot {where}; "
                      f"else sudo reboot {where}; fi"]


def wait_for_bootloader(seconds=240, run=core.run, sleep=time.sleep, clock=time.monotonic):
    end = clock() + seconds
    while clock() < end:
        phones, unknown, _ = survey(run)
        found = [d for d in phones + unknown if d[1] == "fastboot"]
        if len(found) == 1:
            target(found[0][0])
            return True
        sleep(3)
    return False


def yes(ask, question):
    return ask(f"{question} [y/N] ").strip().lower() == "y"


def to_bootloader(run=core.run, listening=firstboot.listening, ask=input, say=print,
                  call=subprocess.run, wait=wait_for_bootloader, sleep=time.sleep,
                  default_user="droidian"):
    """Show the phone's state and restart it into the bootloader after asking. True when there."""
    mode = detect(run, listening)
    say(MODES[mode])
    note = ignored_note(run)
    if note:
        say(note + ". Nothing is sent to it.")
        if mode == "none":
            say("Connect the Phone (2a) by USB and try again.")
            return False
    if mode == "bootloader":
        return True
    if mode in ("several", "unauthorized", "offline"):
        return False

    command = None
    if mode == "fastbootd":
        command = ["fastboot", "reboot", "bootloader"]
    elif mode in ("android", "recovery", "sideload"):
        known = None if mode == "sideload" else is_2a(run)
        if known is False:
            say("That device is not a Nothing Phone (2a). Nothing was sent to it.")
            return False
        if known is None and not yes(ask, "Its model could not be read. Is it your Phone (2a)?"):
            return False
        command = ["adb", "reboot", "bootloader"]
    elif mode == "linux":
        say("User names: droidian, defaultuser (Sailfish), phablet (Ubuntu Touch).")
        user = ask(f"Linux user name on the phone [{default_user}]: ").strip() or default_user
        command = linux_command(user)

    if command:
        if not yes(ask, "Restart the phone into the bootloader now?"):
            return False
        call(command)
        # A system that is restarting stops answering; one that refused the login does not.
        if mode == "linux":
            sleep(15)
        if mode == "linux" and listening(firstboot.PHONE, 22):
            say("The phone did not restart: the login or password was refused. Use the buttons:")
        else:
            say("Waiting for the bootloader...")
            if wait():
                say("The phone is in the bootloader.")
                return True
            say("It did not appear. Use the buttons instead:")
        for line in BUTTONS:
            say("  " + line)
        ask("Press Enter once you have done that. ")
        if wait():
            say("The phone is in the bootloader.")
            return True
        say("Still not seen. Try another cable or port.")
        return False

    say("No command can move it from here. Use the buttons:")
    for line in BUTTONS:
        say("  " + line)
    ask("Press Enter once you have done that. ")
    if wait():
        say("The phone is in the bootloader.")
        return True
    say("Still not seen. Try another cable or port.")
    return False


# What a restart can lead to: key, menu text, the word adb and fastboot use for it.
TARGETS = [("bootloader", "Bootloader (fastboot): what installing needs", "bootloader"),
           ("fastbootd", "fastbootd: the recovery-side fastboot", "fastboot"),
           ("recovery", "Recovery: what it shows depends on what is installed", "recovery"),
           ("system", "The system: a normal restart", "")]


def restart(where, run=core.run, listening=firstboot.listening, ask=input, say=print,
            call=subprocess.run, default_user="droidian"):
    """Restart into fastbootd, recovery or the system. True when a command was sent."""
    mode = detect(run, listening)
    say(MODES[mode])
    note = ignored_note(run)
    if note:
        say(note + ". Nothing is sent to it.")
    word = next(t[2] for t in TARGETS if t[0] == where)
    extra = [word] if word else []
    if mode in ("bootloader", "fastbootd"):
        command = ["fastboot", "reboot", *extra]
    elif mode in ("android", "recovery", "sideload"):
        known = None if mode == "sideload" else is_2a(run)
        if known is False:
            return False
        if known is None and not yes(ask, "Its model could not be read. Is it your Phone (2a)?"):
            return False
        command = ["adb", "reboot", *extra]
    elif mode == "linux":
        if where == "fastbootd":
            say("A Linux system cannot go straight to fastbootd. Choose the bootloader first.")
            return False
        say("User names: droidian, defaultuser (Sailfish), phablet (Ubuntu Touch).")
        user = ask(f"Linux user name on the phone [{default_user}]: ").strip() or default_user
        command = linux_command(user, word)
    else:
        say("No command can reach it from here.")
        return False
    if not yes(ask, f"Restart the phone to: {where}?"):
        return False
    call(command)
    say("Sent.")
    return True
