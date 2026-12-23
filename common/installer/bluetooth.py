#!/usr/bin/env python3
"""Run on the phone as root: turn Bluetooth on with the patched bluebinder.

    sudo python3 bluetooth.py <patched bluebinder> [--no-start]

The binary comes from droidian/scripts/36-build-bluebinder.sh. The package's own bluebinder is left
in place; a systemd drop-in points the service at the patched one.
"""
import os
import shutil
import subprocess
import sys
from pathlib import Path

BINARY = "usr/local/sbin/bluebinder-n2a"
ADDRESS = "usr/local/sbin/pacman-bt-address"
DROPIN = "etc/systemd/system/bluebinder.service.d/nothing2a.conf"
DROPIN_TEXT = f"""[Service]
ExecStartPre=-+/{ADDRESS}
ExecStart=
ExecStart=/{BINARY}
"""
# The package's own step that looks up the address fails on this phone, and systemd then kills a
# working bluebinder. With this file in place that step is satisfied.
ADDRESS_TEXT = '''#!/usr/bin/env python3
"""Write the phone's own Bluetooth address where bluebinder's start-up step looks for it."""
from pathlib import Path

target = Path("/var/lib/bluetooth/board-address")
raw = Path("/mnt/vendor/nvdata/APCFG/APRDEB/BT_Addr").read_bytes()[:6]
if not target.exists() and len(raw) == 6 and any(raw) and raw != bytes([255]) * 6:
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(":".join("%02X" % b for b in raw) + "\\\\n")
    target.chmod(0o644)
'''


def install(binary, start=True, root=Path("/"), run=subprocess.run):
    """0 when it is set up."""
    binary = Path(binary)
    if not binary.is_file() or binary.read_bytes()[:4] != b"\x7fELF":
        print(f"{binary} is not a program. Build it with droidian/scripts/36-build-bluebinder.sh.")
        return 1
    target = root / BINARY
    target.parent.mkdir(parents=True, exist_ok=True)
    fresh = target.with_suffix(".new")
    shutil.copyfile(binary, fresh)
    fresh.chmod(0o755)
    os.replace(fresh, target)       # works while the old one is running
    (root / ADDRESS).write_text(ADDRESS_TEXT)
    (root / ADDRESS).chmod(0o755)
    (root / DROPIN).parent.mkdir(parents=True, exist_ok=True)
    (root / DROPIN).write_text(DROPIN_TEXT)
    commands = [["systemctl", "unmask", "bluebinder.service"], ["systemctl", "daemon-reload"],
                ["systemctl", "enable", "bluebinder.service"]]
    if start:
        commands.append(["systemctl", "restart", "--no-block", "bluebinder.service"])
    for command in commands:
        if run(command).returncode != 0:
            return 1
    print("Bluetooth is set up. Give it a minute, then open Bluetooth settings on the phone.")
    return 0


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("usage: bluetooth.py <patched bluebinder> [--no-start]")
    sys.exit(install(sys.argv[1], "--no-start" not in sys.argv[2:]))
