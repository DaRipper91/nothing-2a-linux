#!/usr/bin/env python3
"""Run one installer action on plain input and output, with no screen. The GUI starts this.

    headless.py ACTION DISTRO [--mode N] [--real] [--system KEY] [--size GB]

Passwords and SSH choices arrive in the environment (PASSWORD_HASH, SSH, SSH_PASSWORD, SSH_KEYS).
"""
import argparse
import curses
import os
import sys

import core
import scan
import tui

ENV_SETTINGS = ("PASSWORD_HASH", "SSH", "SSH_PASSWORD", "SSH_KEYS")
ACTIONS = ("check", "scan", "ready", "files", "plan", "build", "install", "watch", "grow", "easy")


class Failed(Exception):
    """An install that did not succeed. Carries the lines to show."""


def run(action, distro, mode=None, dry=True, system=None):
    """Return the lines the action wants shown, or None when it printed everything."""
    tui.outside_menu = lambda work: work()
    curses.endwin = lambda: None
    tui.SETTINGS.update({k: os.environ[k] for k in ENV_SETTINGS if k in os.environ})
    if action == "check":
        return tui.check_computer()
    if action == "scan":
        found = scan.scan()
        return [scan.describe(found)]
    if action == "ready":
        return tui.phone_mode()
    if action == "files":
        return tui.check_files(distro)
    if action == "plan":
        return core.plan(distro)
    if action == "build":
        return tui.build(distro)
    if action == "watch":
        return tui.watch(distro)
    if action == "grow":
        return tui.grow(distro)
    if action == "easy":
        import easy
        ok, lines = easy.run(distro)
        if not ok:
            raise Failed(lines)
        return lines
    if action == "install":
        modes = tui.flash.modes(distro)
        ok, lines = tui.run_install(distro, modes[mode], dry=dry, system=system)
        if not ok:
            raise Failed(lines)
        return lines
    raise SystemExit(f"unknown action {action}")


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=ACTIONS)
    parser.add_argument("distro")
    parser.add_argument("--mode", type=int, default=0)
    parser.add_argument("--real", action="store_true")
    parser.add_argument("--system")
    args = parser.parse_args(argv)
    distro = next((d for d in core.load_distros() if d["name"] == args.distro), None)
    if distro is None:
        raise SystemExit(f"no distro named {args.distro}")
    try:
        lines = run(args.action, distro, args.mode, not args.real, args.system)
    except Failed as failed:
        print("\n".join(failed.args[0]))
        return 1
    except KeyboardInterrupt:
        print("\nStopped.")
        return 130
    print("\n".join(lines or []))
    return 0


if __name__ == "__main__":
    sys.exit(main())
