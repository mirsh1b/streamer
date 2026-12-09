"""Resource-aligned SHA-256 chunks for an exact, Windows-tested Godot EXE.

The index covers every byte, including PE headers, PCK padding/directory and
footer. Resource boundaries survive shifts in pack offsets across builds.
"""
import hashlib
import json
import pathlib
import struct
import sys

BLOCK = 1024 * 1024
MAX_CHUNKS = 10000


def boundaries(data):
    size = len(data)
    if size < 52 or data[-4:] != b"GDPC":
        raise ValueError("Missing embedded pack")
    length = struct.unpack_from("<Q", data, size - 12)[0]
    start = size - 12 - length
    if start <= 0 or data[start:start + 4] != b"GDPC":
        raise ValueError("Invalid pack offset")
    version, = struct.unpack_from("<I", data, start + 4)
    if version != 4:
        raise ValueError("Unsupported pack format")
    flags, = struct.unpack_from("<I", data, start + 20)
    base, directory = struct.unpack_from("<QQ", data, start + 24)
    if flags & 1 or not 40 <= base <= directory < length - 4:
        raise ValueError("Invalid or encrypted directory")
    pos = start + directory
    count, = struct.unpack_from("<I", data, pos)
    pos += 4
    if count > MAX_CHUNKS:
        raise ValueError("Too many files")
    cuts = {0, start, start + base, start + directory, size - 12, size}
    for _ in range(count):
        name_length, = struct.unpack_from("<I", data, pos)
        pos += 4
        if not 0 < name_length <= 16384 or pos + name_length + 36 > size - 12:
            raise ValueError("Invalid directory entry")
        pos += name_length
        offset, length = struct.unpack_from("<QQ", data, pos)
        pos += 36
        if base + offset + length > directory:
            raise ValueError("Invalid resource span")
        cuts.add(start + base + offset)
    ordered = sorted(cuts)
    return [(x, min(BLOCK, end - x)) for left, end in zip(ordered, ordered[1:])
            for x in range(left, end, BLOCK)]


def index(data):
    chunks = [[length, hashlib.sha256(data[offset:offset+length]).hexdigest()]
              for offset, length in boundaries(data)]
    if not chunks or len(chunks) > MAX_CHUNKS or sum(x[0] for x in chunks) != len(data):
        raise ValueError("Invalid chunk coverage")
    return chunks


if __name__ == "__main__":
    folder = pathlib.Path(sys.argv[1])
    path = folder / "manifest.json"
    manifest = json.loads(path.read_text(encoding="utf-8"))
    data = (folder / "NextRound.exe").read_bytes()
    assert len(data) == manifest["files"]["NextRound.exe"]["size"]
    assert hashlib.sha256(data).hexdigest() == manifest["files"]["NextRound.exe"]["sha256"]
    manifest["patch_chunks"] = index(data)
    encoded = json.dumps(manifest, ensure_ascii=False, separators=(",", ":"))
    assert len(encoded.encode("utf-8")) < 1048576
    path.write_text(encoded, encoding="utf-8")
    print("PASS: resource-aligned patch index", len(manifest["patch_chunks"]), "chunks")
