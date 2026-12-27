#!/usr/bin/env python3
"""Self-test for 46-flash-twrp.sh. A fake fastboot, first on PATH, records what would be written."""
import hashlib
import os
import subprocess
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent / "46-flash-twrp.sh"
STOCK = ["boot", "init_boot", "dtbo", "vbmeta", "vbmeta_system", "vbmeta_vendor"]

FAKE_FASTBOOT = r'''#!/usr/bin/env python3
import os, sys
args = sys.argv[1:]
with open(os.environ["FB_LOG"], "a") as f:
    f.write(" ".join(args) + "\n")
if args == ["devices"]:
    print("fake123\tfastboot")
elif args[0] == "getvar":
    default = {"product": "k6886v1_64", "unlocked": "yes", "is-userspace": "no", "current-slot": "a"}
    print(f"{args[1]}: {os.environ.get('FB_' + args[1].replace('-', '_'), default[args[1]])}", file=sys.stderr)
elif os.environ.get("FB_FAIL") and os.environ["FB_FAIL"] in args:
    sys.exit(1)
'''


def run(tmp, dry="0", answer="YES\n", break_image=None, **fake):
    tmp = Path(tmp)
    bin_, stock, twrp = tmp / "bin", tmp / "stock/U2.6", tmp / "downloads/twrp-0.1"
    for d in (bin_, stock, twrp):
        d.mkdir(parents=True, exist_ok=True)
    (bin_ / "fastboot").write_text(FAKE_FASTBOOT)
    (bin_ / "fastboot").chmod(0o755)
    sums = {}
    for name, folder in [(n, stock) for n in STOCK] + [("vendor_boot", twrp)]:
        data = f"{folder.name} {name}".encode()
        (folder / f"{name}.img").write_bytes(data)
        sums.setdefault(folder, []).append(f"{hashlib.sha256(data).hexdigest()}  {name}.img\n")
    (tmp / "stock.sha256").write_text("".join(sums[stock]))
    (tmp / "twrp.sha256").write_text("".join(sums[twrp]))
    if break_image:
        kind, name = break_image
        path = (twrp if name == "vendor_boot" else stock) / f"{name}.img"
        path.unlink() if kind == "missing" else path.write_bytes(b"tampered")
    log = tmp / "fb.log"
    log.write_text("")
    env = {**os.environ, "PATH": f"{bin_}:{os.environ['PATH']}", "FB_LOG": str(log), "DRY_RUN": dry,
           "WORK_ROOT": str(tmp), "STOCK_SUMS": str(tmp / "stock.sha256"), "TWRP_SUMS": str(tmp / "twrp.sha256"),
           **{f"FB_{k}": v for k, v in fake.items()}}
    done = subprocess.run(["bash", str(SCRIPT)], env=env, input=answer, capture_output=True, text=True, timeout=60)
    calls = log.read_text().splitlines()
    writes = [c for c in calls if c.split()[0] not in ("devices", "getvar")]
    return done, writes


def flashed(writes):
    """(partition, image folder) for each write; fails on anything that is not a flash."""
    out = []
    for call in writes:
        words = [w for w in call.split() if not w.startswith("--")]
        assert words[0] == "flash", call
        out.append((words[1], Path(words[2]).parent.name))
    return out


with tempfile.TemporaryDirectory() as tmp:
    done, writes = run(tmp)
    assert done.returncode == 0, done.stdout + done.stderr
    assert flashed(writes) == [(f"{n}_b", "U2.6") for n in STOCK] + [("vendor_boot_b", "twrp-0.1")]
    # Verification is disabled on vbmeta only; vbmeta_system and vbmeta_vendor stay as stock.
    assert [w.split()[-2] for w in writes if "--disable-verification" in w] == ["vbmeta_b"]
    assert "Volume Up" in done.stdout and "Disable MTP" in done.stdout

with tempfile.TemporaryDirectory() as tmp:
    done, writes = run(tmp, dry="1")
    assert done.returncode == 0 and writes == [], done.stderr
    printed = [l for l in done.stdout.splitlines() if "fastboot" in l and " flash " in l]
    assert len(printed) == 7 and all("_b " in l for l in printed)
    assert "TWRP is on slot b" not in done.stdout and "nothing was written" in done.stdout

refusals = [dict(product="other"), dict(unlocked="no"), dict(is_userspace="yes"), dict(current_slot="b"),
            dict(current_slot=""), dict(break_image=("missing", "dtbo")),
            dict(break_image=("tampered", "vendor_boot")), dict(answer="no\n")]
for case in refusals:
    with tempfile.TemporaryDirectory() as tmp:
        done, writes = run(tmp, **case)
        assert done.returncode != 0 and writes == [], (case, writes, done.stdout, done.stderr)

# A failed write stops the script; nothing is written after it.
with tempfile.TemporaryDirectory() as tmp:
    done, writes = run(tmp, FAIL="dtbo_b")
    assert done.returncode != 0 and [p for p, _ in flashed(writes)] == ["boot_b", "init_boot_b", "dtbo_b"]
print("ok")
