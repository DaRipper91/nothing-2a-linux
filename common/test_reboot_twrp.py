#!/usr/bin/env python3
"""Self-test for reboot-twrp.py, on a file standing in for misc."""
import importlib.util
import struct
import tempfile
import zlib
from pathlib import Path

spec = importlib.util.spec_from_file_location("reboot_twrp", Path(__file__).resolve().parent / "reboot-twrp.py")
rt = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rt)

# A bootloader_control record read from a 2a on 2026-12-25: slot a active, b marked successful.
REAL = bytes.fromhex("5f610000" "42434142" "01020000" "6f009e00" "000000000000000000000000" "04509946")
assert struct.unpack_from("<I", REAL, 28)[0] == zlib.crc32(REAL[:28])


def record(suffix=b"_a", a=0x9F, b=0x0E):
    body = bytearray(REAL[:28])
    body[:2], body[12], body[14] = suffix, a, b
    return bytes(body) + struct.pack("<I", zlib.crc32(bytes(body)))


def misc(rec):
    data = bytearray(b"\xAA" * 8192)
    data[:2048] = bytes(2048)
    data[2048:2080] = rec
    return data


before = misc(record())
after = rt.request_twrp(bytes(before))
assert after[:13] == b"boot-recovery" and after[13:32] == bytes(19)
assert after[64:73] == b"recovery\n" and after[73:832] == bytes(759)
new = after[2048:2080]
assert new[:2] == b"_b" and struct.unpack_from("<I", new, 28)[0] == zlib.crc32(new[:28])
assert new[14] == 0x7F                      # b: priority 15, 7 tries, not successful
assert new[12] == 0x9E                      # a: priority 14, still successful: the fallback
# Nothing else changes.
assert after[832:2048] == before[832:2048] and after[2080:] == before[2080:]

bad_crc = bytearray(record())
bad_crc[28] ^= 1
for rec, why in [(bytes(bad_crc), "checksum"), (bytes(32), "not a boot control record"),
                 (record(suffix=b"_b"), "slot a"), (record(a=0x1F), "successful")]:
    try:
        rt.request_twrp(bytes(misc(rec)))
    except SystemExit as error:
        assert why in str(error), (why, error)
    else:
        raise AssertionError(f"accepted: {why}")

# The command line writes nothing without --apply, and verifies what it wrote with it.
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp, "misc")
    path.write_bytes(bytes(before))
    assert rt.main(["--misc", str(path)]) == 0 and path.read_bytes() == bytes(before)
    assert rt.main(["--misc", str(path), "--apply"]) == 0 and path.read_bytes() == after
print("ok")
