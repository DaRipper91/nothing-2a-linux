"""bluetooth.py into a scratch root with a fake systemctl."""
import sys
import tempfile
from pathlib import Path
from types import SimpleNamespace

sys.dont_write_bytecode = True
import bluetooth

ran = []


def run(command):
    ran.append(command[1])
    return SimpleNamespace(returncode=0)


with tempfile.TemporaryDirectory() as tmp:
    root, binary = Path(tmp) / "root", Path(tmp) / "bluebinder"
    binary.write_text("not a program")
    assert bluetooth.install(binary, root=root, run=run) == 1 and not ran and not root.exists()
    binary.write_bytes(b"\x7fELF rest")
    assert bluetooth.install(binary, root=root, run=run) == 0
    assert ran == ["unmask", "daemon-reload", "enable", "restart"]
    assert (root / bluetooth.BINARY).read_bytes() == binary.read_bytes()
    assert "bluebinder-n2a" in (root / bluetooth.DROPIN).read_text()
    compile((root / bluetooth.ADDRESS).read_text(), "address", "exec")
    ran.clear()
    assert bluetooth.install(binary, start=False, root=root, run=run) == 0 and "restart" not in ran
print("ok")
