"""Dress the cargo bay's plaza: greenery islands and freight the mock has.

The reference's floor is never empty - planter islands, crates, notices pace
every aisle. These placements were chosen against the decoded room map
(tools/room_tilemap.py) on cells verified empty, keeping every aisle at least
two tiles wide. tools/playtest_walk.gd certifies reachability afterwards.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from room_tilemap import read_layer, write_layer

ROOT = Path(__file__).resolve().parents[1]
ROOM = ROOT / "scenes" / "cargo_room.tscn"

PLACEMENTS = [
    # Center-left green island - the mock's tree planter, scaled to a bay.
    ("PLANTER", 6, 12), ("PLANTER", 7, 12), ("VINE_S", 8, 12), ("PLANTER", 6, 13),
    # Center-right island.
    ("PLANTER", 22, 12), ("PLANTER", 23, 12), ("VINE_D", 24, 12),
    # A third, smaller, off the rhythm so it reads placed, not tiled.
    ("PLANTER", 30, 12), ("PLANTER", 31, 12),
    # Freight waiting on the plaza line.
    ("CRATE_ALT", 14, 12), ("CRATE", 15, 12),
    # Greenery by the audit approach.
    ("PLANTER", 3, 4), ("VINE_S", 4, 4),
    # The exit promenade: a notice board and one last planter.
    ("PLANTER", 30, 18), ("MANIFEST_BOARD", 31, 18),
]


def main() -> int:
    manifest = json.loads((ROOT / "assets/art/tile_manifest.json").read_text(encoding="utf-8"))
    tiles = manifest["tiles"]
    floors = read_layer(ROOM, "FloorAndWalls")
    machinery = read_layer(ROOM, "MachineryAndGreenery")
    floor_atlas = {(tiles["FLOOR"]["atlas_x"], tiles["FLOOR"]["atlas_y"]),
                   (tiles["FLOOR_ALT"]["atlas_x"], tiles["FLOOR_ALT"]["atlas_y"])}
    added = 0
    for name, x, y in PLACEMENTS:
        if (x, y) in machinery:
            print("SKIP %s at (%d,%d): machinery already there" % (name, x, y))
            continue
        under = floors.get((x, y))
        if under is None or (under[1], under[2]) not in floor_atlas:
            print("SKIP %s at (%d,%d): not open floor (%s)" % (name, x, y, under))
            continue
        info = tiles[name]
        machinery[(x, y)] = (0, info["atlas_x"], info["atlas_y"], 0)
        added += 1
    write_layer(ROOM, "MachineryAndGreenery", machinery)
    print("dressed cargo bay: %d pieces placed" % added)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
