"""Pixel life for the painted rooms: what the captions promise, moving.

"Ventilation, cargo belts" ... "irrigation ticking, the drip of a cold
return line" ... "cell fans" - the rooms' sound captions describe machinery
that the painted rooms held perfectly still. The studio review (ENV-05)
asked for the cheap, honest version: in the bay the belt's slats creep past
in whole world pixels (8 px a second, lane 1 east and lane 2 west, never
under the held containers) and a status lamp on each BIO-6 container
blinks; in the growth ring the dosed line drips - a cyan pixel falls a few
px and splashes in three frames - and the wall's grow lamps pulse in two
steps; in the holding row the floor vents' fans turn in three frames and
the watch bank's six screens run a chase. All at one texel per world pixel,
from the rooms' own palette (tools/palette.py) and the scenes' own tiles.

Reduced motion holds every strip on its first frame (room_life.gd).

Run: .venv/Scripts/python.exe tools/build_life.py
Out: assets/art/life/belt.png (the belt's slats: BELT_W x BELT_H, FRAMES
     frames stacked down) and assets/art/life/life.json (where everything
     sits, per room; read by scripts/presentation/room_life.gd)
"""
from __future__ import annotations

import json
import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_backdrops as bb  # noqa: E402
import palette  # noqa: E402

OUT = ROOT / "assets" / "art" / "life"
TILE = 16

# The bay's belt, world px: its x span (the rail tiles, cells 4-35), its
# band's rows, and each lane's slat rows (between the lit edges).
BELT_X = (64, 576)
BELT_Y = (164, 188)
LANES = [{"rows": (166, 170), "dir": 1}, {"rows": (182, 186), "dir": -1}]
FRAMES = 8
SLAT = 8
BELT_FPS = 8
# The growth ring's drips: under the dosed line's clamps (every fourth cell
# along it), from the pipe's underside; how far each falls. The backdrop
# grows a little moss where they land, so the cells live there.
DRIP_CELLS = bb.DRIP_CELLS
DRIP_Y = bb.DRIP_Y
# The holding row's watch bank: six screens, 4x6 each, 8 px apart.
CHASE = {"x": 258, "y": 99, "w": 4, "h": 6, "step": 8, "count": 6}


def tiles(scene: str, layer: str, name: str) -> list[tuple[int, int]]:
    manifest = json.loads((ROOT / "assets" / "art" / "tile_manifest.json").read_text(encoding="utf-8"))
    entry = manifest["tiles"][name]
    want = (entry["atlas_x"], entry["atlas_y"])
    return sorted((x, y) for (x, y), (_s, ax, ay, _a) in bb.cells(scene, layer).items() if (ax, ay) == want)


def belt_strip() -> Image.Image:
    """The belt's slats, FRAMES frames stacked: a dark seam and its lit edge
    every SLAT px on each lane's surface, one px further along each frame,
    and nothing where a container stands."""
    steel = palette.ramps("cargo")["steel"]
    seam, edge = steel[0] + (255,), steel[5] + (255,)
    w, h = BELT_X[1] - BELT_X[0], BELT_Y[1] - BELT_Y[0]
    held = set()
    for cx, cy in tiles("cargo_room", "MachineryAndGreenery", "BIO6"):
        for y in range(cy * TILE, (cy + 1) * TILE):
            for x in range(cx * TILE, (cx + 1) * TILE):
                held.add((x, y))
    strip = Image.new("RGBA", (w, h * FRAMES), (0, 0, 0, 0))
    for f in range(FRAMES):
        for lane in LANES:
            for y in range(*lane["rows"]):
                for x in range(BELT_X[0], BELT_X[1]):
                    if (x, y) in held:
                        continue
                    k = (x - lane["dir"] * f) % SLAT
                    colour = seam if k == 0 else (edge if k == (1 if lane["dir"] > 0 else SLAT - 1) else None)
                    if colour:
                        strip.putpixel((x - BELT_X[0], y - BELT_Y[0] + f * h), colour)
    return strip


def container_lamps() -> list[list[int]]:
    """A status lamp on each BIO-6 container: a texel at its top right."""
    return [[cx * TILE + 13, cy * TILE + 3] for cx, cy in tiles("cargo_room", "MachineryAndGreenery", "BIO6")]


def drips() -> list[dict]:
    rng = random.Random(11)
    return [{"x": cell * TILE + 8, "y": DRIP_Y, "fall": rng.randint(*bb.DRIP_FALL)} for cell in DRIP_CELLS]


# The growth ring's lamp bars (studio review, R2-03): one bar along the back
# (north) edge of each same-row run of lit trays - the tiles room_lighting
# pools as a bank - 1 px tall, 16 px a tray less 4, a gap at every tray.
LIT_TRAYS = ("TRAY_HEALTHY", "TRAY_SG2", "TRAY_BOWED")
BAR_MID = (214, 236, 200)


def lamp_bars() -> list[list[int]]:
    """[x, y, w] of each bar: from 2 px into the run's first tray to 2 px
    short of its last, on the trays' top row."""
    cells = set()
    for name in LIT_TRAYS:
        for layer in bb.ROOMS["growth"][1]:
            cells.update(tiles("growth_ring", layer, name))
    bars = []
    for cx, cy in sorted(cells, key=lambda c: (c[1], c[0])):
        if (cx - 1, cy) in cells:
            continue
        end = cx
        while (end + 1, cy) in cells:
            end += 1
        bars.append([cx * TILE + 2, cy * TILE, (end - cx + 1) * TILE - 4])
    return bars


def grow_lamps() -> list[list[int]]:
    """The growth ring's wall lamps: each lens row, 7 px, one px above the
    fitting's anchor (build_backdrops.fixtures)."""
    return [[fx - 3, fy - 1, 7] for fx, fy in bb.wall_fittings("growth_ring")]


def lit_plate() -> list[list[int]]:
    """Cell 7's plate (studio review, R2-07): the texels of its number, which
    glow - drawn above the light map, where the backdrop's paint would be
    lit like the bars around it."""
    for pen in bb.pen_boxes("holding_row"):
        if pen["warm"]:
            return [list(p) for p in bb.plate_digits(*bb.pen_plate_at(pen), pen["number"])]
    return []


def fans() -> list[list[int]]:
    """The holding row's floor vents: a fan turning behind each grille."""
    out = []
    for name in ("VENT_A", "VENT_B"):
        out += [[cx * TILE + 8, cy * TILE + 8] for cx, cy in tiles("holding_row", "Fittings", name)]
    return sorted(out)


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    belt = belt_strip()
    belt.save(OUT / "belt.png")
    glass = palette.ramps("growth")["glass"]
    foliage = palette.ramps("growth")["foliage"]
    steel_h = palette.ramps("holding")["steel"]
    glass_h = palette.ramps("holding")["glass"]
    data = {
        "_source": "tools/build_life.py",
        "cargo": {
            "belt": {"texture": "res://assets/art/life/belt.png", "x": BELT_X[0], "y": BELT_Y[0],
                     "frames": FRAMES, "fps": BELT_FPS},
            "lamps": container_lamps(),
            "lamp_on": list(palette.UI_TOKENS["OK"][0]),
            "lamp_off": list(palette.ramps("cargo")["steel"][1]),
        },
        "growth": {
            "drips": drips(),
            "drip": list(glass[4]),
            "splash": list(glass[5]),
            "lamps": grow_lamps(),
            "lamp_bright": list(foliage[5]),
            "bars": lamp_bars(),
            "bar_mid": list(BAR_MID),
            "bar_end": list(foliage[5]),
            "bar_gap": list(palette.ramps("growth")["steel"][2]),
        },
        "holding": {
            "fans": fans(),
            "blade": list(steel_h[4]),
            "chase": CHASE,
            "chase_lit": list(glass_h[5]),
            "lit_texels": lit_plate(),
            "lit_colour": list(glass_h[5]),
        },
    }
    (OUT / "life.json").write_text(json.dumps(data, indent=1) + "\n", encoding="utf-8", newline="\n")
    print("wrote %s %s and life.json" % (OUT / "belt.png", belt.size))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
