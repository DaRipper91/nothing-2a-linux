"""The first-start service must not loop when the driver step takes the phone down."""
import os
import subprocess
import tempfile
from pathlib import Path

script = Path(__file__).resolve().parents[1] / "firstboot" / "pacman-firstboot.sh"

with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    stubs, payload = root / "bin", root / "payload"
    stubs.mkdir()
    payload.mkdir()
    for name in ("systemctl", "usermod", "sync", "python3", "sleep"):
        stub = stubs / name
        stub.write_text(f'#!/bin/sh\necho {name} "$@" >> "{root}/calls"\n')
        stub.chmod(0o755)
    (root / "modules.load").write_text("")
    # Stands for a crash: the script dies with the driver step, before anything after it.
    (payload / "install.sh").write_text(f'echo ran >> "{root}/runs"\nkill -9 $PPID\n')
    env = {"PATH": f"{stubs}:{os.environ['PATH']}", "PACMAN_INSTALL_DIR": str(payload),
           "PACMAN_FIRSTBOOT_LOG": str(root / "log"), "PACMAN_MODULES_LOAD": str(root / "modules.load")}

    first = subprocess.run(["sh", str(script)], env=env)
    assert first.returncode != 0 and "disable" not in (root / "calls").read_text()
    second = subprocess.run(["sh", str(script)], env=env)
    calls = (root / "calls").read_text()
    assert second.returncode == 0, (root / "log").read_text()
    assert (root / "runs").read_text() == "ran\n", "the driver step ran twice"
    assert "systemctl disable pacman-firstboot.service" in calls and "systemctl reboot" in calls
    assert "SKIPPED" in (root / "log").read_text() and payload.is_dir()

print("first-start checks passed")
