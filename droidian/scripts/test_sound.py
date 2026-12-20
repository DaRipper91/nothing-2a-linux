"""Sound drivers load only with the patched module, and a start that did not last is not repeated."""
import hashlib
import os
import subprocess
import tempfile
from pathlib import Path

script = Path(__file__).resolve().parents[2] / "common" / "sparse" / "usr" / "local" / "sbin" / "pacman-sound.sh"

with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    stubs, mark, flag, module = root / "bin", root / "mark", root / "flag", root / "dsp.ko"
    stubs.mkdir()
    for name in ("modprobe", "systemd-run", "sync", "sleep", "amixer"):
        stub = stubs / name
        stub.write_text(f'#!/bin/sh\necho {name} "$@" >> "{root}/calls"\n[ ! -e "{root}/fail-{name}" ]\n')
        stub.chmod(0o755)
    (stubs / "amixer").write_text(
        f'#!/bin/sh\necho amixer "$@" >> "{root}/calls"\n'
        "[ \"$3\" != controls ] || echo \"numid=1,iface=MIXER,name='dsp_fast_default_en'\"\n"
    )
    module.write_text("patched")
    (root / "card0").mkdir()
    env = {"PATH": f"{stubs}:{os.environ['PATH']}", "PACMAN_SOUND_MARK": str(mark), "PACMAN_SOUND_FLAG": str(flag),
           "PACMAN_SOUND_LOADED": str(root / "loaded"), "PACMAN_SOUND_CARD": str(root / "card0")}

    def run():
        (root / "calls").write_text("")
        done = subprocess.run(["sh", str(script)], env=env, capture_output=True, text=True)
        return done.returncode, (root / "calls").read_text()

    assert run() == (0, ""), "loaded drivers without the patched module"
    mark.write_text(f"{hashlib.sha256(b'patched').hexdigest()}  {module}\n")
    module.write_text("replaced by a kernel update")
    assert run() == (0, ""), "loaded drivers over an unpatched module"
    module.write_text("patched")

    (root / "fail-modprobe").touch()
    code, calls = run()
    assert code == 1 and not flag.exists(), "a driver that only failed to load blocks the next start"
    (root / "fail-modprobe").unlink()

    code, calls = run()
    loads = [line.split()[1] for line in calls.splitlines() if line.startswith("modprobe")]
    assert loads == ["snd-soc-mtk-common", "snd-soc-tfa98xx", "snd-soc-mt6886-afe", "mt6886-mt6368"], loads
    assert code == 0 and "cset name=dsp_fast_default_en 0" in calls and "rm -f" in calls
    assert flag.exists(), "the flag must stay until the timer removes it"
    assert run() == (0, ""), "loaded again after a start that did not last"

print("sound startup checks passed")
