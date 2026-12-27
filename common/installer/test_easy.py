"""Easy install's choices and stops, with nothing attached."""
import contextlib
import io
import os
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
work = tempfile.TemporaryDirectory()
os.environ["WORK_ROOT"] = work.name

import core
import easy
import flash
import phone

droidian = core.load_distros()[0]
assert [m["id"] for m in flash.modes(droidian)] == ["system", "full", "repair", "rescue", "stock"]


def seen(mode="android", system="nothing-os", release="14", guess=(), when=""):
    return {"mode": mode, "system": system, "release": release, "guess": list(guess), "seen": when, "detail": ""}


def pick(found, journal=None, serial="abc"):
    return easy.choose(found, journal, serial)[:2]


assert pick(seen()) == ("install", "full")
assert pick(seen(release="16")) == ("stop", None) and pick(seen(release="")) == ("stop", None)
assert pick(seen("linux", "droidian")) == ("installed", "system")
for other in ("android", "sailfish", "ubuntu-touch", "furios", "arch"):
    assert pick(seen(system=other)) == ("stop", None), other
assert pick(seen("linux", None, guess=["droidian", "furios"])) == ("stop", None)
# Without a live system and a journal, no state of the phone picks a mode; nor does a remembered one.
for state in phone.MODES:
    assert pick(seen(state, None)) == ("stop", None), state
    assert pick(seen(state, "nothing-os", when="yesterday")) == ("stop", None), state

journal = {"phone": core.phone_id("abc"), "mode": "full", "system": "nothing-os", "stage": "writing"}
assert pick(seen("bootloader", None), journal) == ("install", "full")
assert pick(seen("bootloader", None), journal, "other phone") == ("stop", None)
assert pick(seen("bootloader", None), journal, "") == ("stop", None)
assert pick(seen("bootloader", None), {**journal, "mode": "stock"}) == ("stop", None)
assert pick(seen("linux", None), {**journal, "stage": "written"}, "")[0] == "watch"
assert pick(seen(), {**journal, "stage": "written"}) == ("install", "full")      # a live system wins

core.journal_file().write_text("{ not json")
assert core.read_journal() is None
core.write_journal(journal)
core.set_stage("done")
assert core.read_journal()["stage"] == "done"
core.journal_file().unlink()

# A missing image or backup stops before anything runs.
calls = []


def install(distro, mode, dry, system):
    calls.append(dry)
    return True, ["ran"]


def guided(answer="", found=None):
    calls.clear()
    with contextlib.redirect_stdout(io.StringIO()):
        return easy.run(droidian, ask=lambda q: answer, look=lambda: found or seen(),
                        install=install, fetch=lambda: True, serial="abc")


ok, lines = guided("y")
assert not ok and not calls and "MISSING" in lines[0]
# With everything present: Enter everywhere never writes; "y" does, after a dry run.
easy.check_all = lambda *a, **k: [("ok", "all")]
assert guided("")[0] and calls == [True]
assert guided("y")[0] and calls == [True, False]
assert guided("", seen("linux", "droidian"))[0] and not calls
assert not guided("y", seen(system="android"))[0] and not calls
print("easy install checks passed")
