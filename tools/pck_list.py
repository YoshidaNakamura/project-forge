"""List the files inside a Godot 4 .pck (format 2 to 4), with their sizes.

The directory of a pack is plain: a GDPC header, then a count and, per file,
its path, offset, size, md5 and flags. Format 3 and later (Godot 4.4+) put the
directory where the header says (dir offset); format 2 straight after the
header. Encrypted directories are refused, not guessed at.

Run:  python tools/pck_list.py build/web_demo/music.pck
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

PACK_DIR_ENCRYPTED = 1
PACK_REL_FILEBASE = 2


def list_pck(path: Path) -> dict[str, int]:
    """Path inside the pack (without res://) -> size in bytes."""
    data = Path(path).read_bytes()
    if data[:4] != b"GDPC":
        raise ValueError(f"{path}: not a Godot pack (no GDPC header)")
    version, _major, _minor, _patch = struct.unpack_from("<4I", data, 4)
    if version < 2 or version > 4:
        raise ValueError(f"{path}: pack format {version} not known")
    flags, _file_base = struct.unpack_from("<IQ", data, 20)
    if flags & PACK_DIR_ENCRYPTED:
        raise ValueError(f"{path}: directory is encrypted")
    at = 32
    if version >= 3:
        (at,) = struct.unpack_from("<Q", data, 32)
    else:
        at += 16 * 4
    (count,) = struct.unpack_from("<I", data, at)
    at += 4
    files: dict[str, int] = {}
    for _ in range(count):
        (length,) = struct.unpack_from("<I", data, at)
        at += 4
        name = data[at:at + length].rstrip(b"\0").decode("utf-8")
        at += length
        _offset, size = struct.unpack_from("<QQ", data, at)
        at += 16 + 16  # offset, size, md5
        at += 4  # flags
        files[name.removeprefix("res://")] = size
    return files


def main() -> int:
    for arg in sys.argv[1:]:
        files = list_pck(Path(arg))
        total = sum(files.values())
        print(f"{arg}: {len(files)} files, {total / 1e6:.2f} MB")
        for name, size in sorted(files.items()):
            print(f"  {size:>10}  {name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
