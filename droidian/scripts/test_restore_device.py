#!/usr/bin/env python3
"""40-flash.sh restore-recovery must accept only a 2a. A fake adb, first on PATH, names the device."""
import os
import subprocess
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent / "40-flash.sh"

FAKE_ADB = r'''#!/usr/bin/env bash
echo "$*" >> "$ADB_LOG"
case "$*" in
  get-state) echo recovery ;;
  "shell getprop ro.product.device") printf '%s\r\n' "$ADB_DEVICE" ;;
esac
'''


def restore(tmp, device):
    tmp = Path(tmp)
    (tmp / "adb").write_text(FAKE_ADB)
    (tmp / "adb").chmod(0o755)
    for part in ("boot", "init_boot", "vendor_boot", "vbmeta"):
        (tmp / f"{part}_a.img").write_bytes(b"image")
    log = tmp / "adb.log"
    log.write_text("")
    env = {**os.environ, "PATH": f"{tmp}:{os.environ['PATH']}", "ADB_LOG": str(log), "ADB_DEVICE": device,
           "DRY_RUN": "0", "FLASH_SLOT": "a", "RECOVERY_SLOT": "none", "WORK_ROOT": str(tmp)}
    # Answer "no" at the YES prompt, so even an accepted device is never written.
    done = subprocess.run(["bash", str(SCRIPT), "restore-recovery", str(tmp)], env=env, input="no\n",
                          capture_output=True, text=True, timeout=60)
    assert done.returncode != 0 and "push" not in log.read_text(), done.stdout + done.stderr
    return done.stdout + done.stderr


for name in ("PacmanPro", "pacmanpro", "NotPacman", ""):
    with tempfile.TemporaryDirectory() as tmp:
        assert "not Pacman" in restore(tmp, name), name
for name in ("Pacman", "pacman"):
    with tempfile.TemporaryDirectory() as tmp:
        assert "aborted" in restore(tmp, name), name
print("ok")
