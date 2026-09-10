"""Read and write TileMapLayer cell data inside .tscn files.

Godot 4.3+ serializes a TileMapLayer's cells as PackedByteArray(base64) with
12 bytes per cell: six little-endian int16s - x, y, source_id, atlas_x,
atlas_y, alternative. This module round-trips that so level dressing can be
authored (and reviewed) in Python instead of the editor.
"""
from __future__ import annotations

import base64
import re
import struct
from pathlib import Path

CELL = struct.Struct("<6h")


HEADER = struct.Struct("<h")  # format version prefix (0 as of Godot 4.3)


def decode(b64: str) -> dict[tuple[int, int], tuple[int, int, int, int]]:
    raw = base64.b64decode(b64)
    assert (len(raw) - HEADER.size) % CELL.size == 0, len(raw)
    (version,) = HEADER.unpack_from(raw, 0)
    assert version == 0, version
    cells = {}
    for offset in range(HEADER.size, len(raw), CELL.size):
        x, y, source, ax, ay, alt = CELL.unpack_from(raw, offset)
        cells[(x, y)] = (source, ax, ay, alt)
    return cells


def encode(cells: dict[tuple[int, int], tuple[int, int, int, int]]) -> str:
    payload = HEADER.pack(0) + b"".join(
        CELL.pack(x, y, source, ax, ay, alt)
        for (x, y), (source, ax, ay, alt) in sorted(cells.items(), key=lambda kv: (kv[0][1], kv[0][0]))
    )
    return base64.b64encode(payload).decode("ascii")


def layer_pattern(layer_name: str) -> re.Pattern:
    return re.compile(
        r'(\[node name="%s" type="TileMapLayer"[^\]]*\]\n(?:[^\[]*?))tile_map_data = PackedByteArray\("([^"]*)"\)'
        % re.escape(layer_name),
        re.DOTALL,
    )


def read_layer(tscn: Path, layer_name: str) -> dict:
    match = layer_pattern(layer_name).search(tscn.read_text(encoding="utf-8"))
    if not match:
        raise KeyError("%s has no layer %s" % (tscn, layer_name))
    return decode(match.group(2))


def write_layer(tscn: Path, layer_name: str, cells: dict) -> None:
    text = tscn.read_text(encoding="utf-8")
    match = layer_pattern(layer_name).search(text)
    if not match:
        raise KeyError("%s has no layer %s" % (tscn, layer_name))
    replacement = match.group(1) + 'tile_map_data = PackedByteArray("%s")' % encode(cells)
    tscn.write_text(text[: match.start()] + replacement + text[match.end():], encoding="utf-8")
