"""fetch-stock.sh against a local web server."""
import functools
import hashlib
import http.server
import os
import subprocess
import tempfile
import threading
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent / "fetch-stock.sh"


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


with tempfile.TemporaryDirectory() as tmp:
    served, dest, sums = Path(tmp, "served"), Path(tmp, "dest"), Path(tmp, "sums")
    served.mkdir()
    (served / "a.7z").write_bytes(b"archive")
    sums.write_text(f"{hashlib.sha256(b'archive').hexdigest()}  a.7z\n")
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=served))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    env = {**os.environ, "STOCK_URL": f"http://127.0.0.1:{server.server_port}", "no_proxy": "*"}

    def fetch():
        return subprocess.run(["bash", str(SCRIPT), str(dest), str(sums)], env=env,
                              capture_output=True, text=True, timeout=60)

    assert fetch().returncode == 0 and (dest / "a.7z").read_bytes() == b"archive"
    # A good file is not downloaded again.
    assert "downloading" not in fetch().stdout
    # A wrong download is deleted and never takes the real name.
    (dest / "a.7z").unlink()
    (served / "a.7z").write_bytes(b"tampered")
    assert fetch().returncode != 0 and not list(dest.iterdir())
    # An empty list is an error, not "nothing to do".
    sums.write_text("")
    assert fetch().returncode != 0
    # fetch-twrp.sh is the same fetcher aimed at the TWRP release, into $WORK_ROOT.
    pin = SCRIPT.parent / "twrp-0.1.sha256"
    assert pin.read_text().split()[1] == "vendor_boot.img"
    (served / "vendor_boot.img").write_bytes(b"twrp")
    sums.write_text(f"{hashlib.sha256(b'twrp').hexdigest()}  vendor_boot.img\n")
    twrp = subprocess.run(["bash", str(SCRIPT.parent / "fetch-twrp.sh")], capture_output=True, text=True, timeout=60,
                          env={**env, "WORK_ROOT": tmp, "TWRP_URL": env["STOCK_URL"], "TWRP_SUMS": str(sums)})
    assert twrp.returncode == 0, twrp.stdout + twrp.stderr
    assert Path(tmp, "downloads/twrp-0.1/vendor_boot.img").read_bytes() == b"twrp"
    server.shutdown()
print("ok")
