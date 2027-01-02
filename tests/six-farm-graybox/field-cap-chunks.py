"""Compare two pinned Rojo binary builds below Lune's property reflection."""

import ctypes
from pathlib import Path
from struct import unpack_from
import sys


def chunks(data):
    offset = 32
    while offset < len(data):
        tag, compressed, size, reserved = unpack_from("<4sIII", data, offset)
        start = offset + 16
        offset = start + (compressed or size)
        assert offset <= len(data), "truncated chunk"
        yield tag, compressed, size, reserved, data[start:offset]
    assert tag == b"END\0", "missing end chunk"


def payload(chunk, decompress):
    _, compressed, size, _, data = chunk
    if not compressed:
        return data
    out = ctypes.create_string_buffer(size)
    assert decompress(data, out, compressed, size) == size, "invalid LZ4 chunk"
    return out.raw


def name_at(data):
    class_id, length = unpack_from("<II", data)
    return class_id, data[8:8 + length], 8 + length


def compare(before, after):
    assert before[:14] == b"<roblox!\x89\xff\r\n\x1a\n", "expected binary place"
    assert before[:32] == after[:32], "place header changed"
    old_chunks, new_chunks = list(chunks(before)), list(chunks(after))
    changed = [(old, new) for old, new in zip(old_chunks, new_chunks, strict=True) if old != new]
    assert len(changed) == 1, f"expected one changed chunk, found {len(changed)}"
    old, new = changed[0]
    assert old[0] == new[0] == b"PROP" and old[2:4] == new[2:4], "changed chunk metadata"
    decompress = ctypes.CDLL("liblz4.so.1").LZ4_decompress_safe
    decompress.argtypes = (ctypes.c_char_p, ctypes.c_void_p, ctypes.c_int, ctypes.c_int)
    decompress.restype = ctypes.c_int

    old_data, new_data = payload(old, decompress), payload(new, decompress)
    class_id, prop, offset = name_at(old_data)
    assert prop == b"CFrame" and old_data[offset] == 0x10, "expected CFrame property"
    parts = None
    for chunk in old_chunks:
        if chunk[0] == b"INST":
            content = payload(chunk, decompress)
            key, name, end = name_at(content)
            if key == class_id:
                assert name == b"Part" and parts is None, "CFrame must belong to Part"
                parts, = unpack_from("<I", content, end + 1)
    assert parts and parts >= 36, "missing Part instances"

    # CFrame stores the rotations first and then three byte-interleaved float
    # arrays. Only the world-Z array can change for these bank rotations.
    z_start = len(old_data) - 4 * parts
    assert z_start > offset and old_data[:z_start] == new_data[:z_start], "CFrame header, rotation, X or Y changed"
    changed_z = sum(
        any(old_data[z_start + plane * parts + i] != new_data[z_start + plane * parts + i] for plane in range(4))
        for i in range(parts)
    )
    assert changed_z == 36, f"expected exactly 36 changed Part Z entries, found {changed_z}"
    print(f"PASS {len(old_chunks) - 1} identical binary chunks and header; only {changed_z}/{parts} Part.CFrame Z values changed")


if __name__ == "__main__":
    original, corrected = map(Path, sys.argv[1:])
    compare(original.read_bytes(), corrected.read_bytes())
