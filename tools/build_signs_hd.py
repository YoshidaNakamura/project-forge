"""The cargo bay's signs, marker icons, status lamp and CCTV still, at the
painted rooms' density.

They were drawn on the old one-texel-per-world-pixel grid - and the icons
shown at twice that - so beside the painted floor and the redrawn cast they
read as stickers from another game: fat 3x5 letters, a flat orange triangle
bigger than a person. Everything here is drawn at two texels per world pixel
and shown at scale 0.5, sized to the room rather than to the old grid: wall
signs with a 5x7 face in a lit well, the icons as small backlit tags with
an outline and a bevel. (The deck's CARGO C is paint in the backdrop now.)

Mounted things are drawn with their mounts (studio review, BUG-01): the EXIT
sign stands on two legs over its door, the bay's camera hangs from the
ceiling beam on an arm with its drop shadow on the wall, the CCTV is a monitor
on a stand behind its desk, and the holding row's ration notice is a sheet
pinned to the wall with its shadow under it.

Run: .venv/Scripts/python.exe tools/build_signs_hd.py
Out: assets/art/signs_hd.png (256x64) and signs_hd.json, the region of
     every sign in it - the rooms' AtlasTextures must match it
     (tests/test_art_assets.gd checks)
     assets/art/surveillance.png (64x48, the CCTV monitor on the station)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"
sys.path.insert(0, str(ROOT / "tools"))
from generate_prototype_art import _glyph_row  # noqa: E402  (the 3x5 face, for the CCTV)

CLEAR = (0, 0, 0, 0)
VOID = (9, 11, 18, 255)
DEEP = (5, 6, 10, 255)
STEEL_HI = (122, 136, 152, 255)
STEEL = (70, 84, 102, 255)
STEEL_LO = (40, 50, 64, 255)
CYAN = (40, 215, 208, 255)
AMBER = (242, 169, 59, 255)
RED = (227, 75, 75, 255)

# A 5x7 face for signs: every character a sign in the bay spells, plus the
# digits and marks a label needs.
FONT_5X7 = {
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "-": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
    " ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
}


def put(img: Image.Image, x: int, y: int, c) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def rect(img, x0, y0, x1, y1, c) -> None:
    """Inclusive."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, c)


def dim(c, f: float):
    return (round(c[0] * f), round(c[1] * f), round(c[2] * f), c[3] if len(c) > 3 else 255)


def lift(c, f: float):
    return tuple(min(255, round(v + (255 - v) * f)) for v in c[:3]) + (255,)


def text_width(text: str, bold: bool = False) -> int:
    advance = 6 if not bold else 12
    return len(text) * advance - (1 if not bold else 2)


def draw_text(img, text: str, ox: int, oy: int, c, bold: bool = False, halo=None) -> None:
    """5x7 letters; bold doubles every texel (the deck's painted face). A
    halo, if given, is the backlight bleeding round the strokes."""
    scale = 2 if bold else 1
    advance = 6 * scale
    strokes = set()
    for index, ch in enumerate(text):
        glyph = FONT_5X7[ch]
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "#":
                    for sy in range(scale):
                        for sx in range(scale):
                            strokes.add((ox + index * advance + gx * scale + sx, oy + gy * scale + sy))
    if halo is not None:
        for (x, y) in strokes:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in strokes:
                    put(img, x + dx, y + dy, halo)
    for (x, y) in strokes:
        put(img, x, y, c)


def backlit_sign(img, x0: int, y0: int, text: str, colour) -> Rect:
    """A wall sign that is a light: outline, a bevelled steel frame, a dark
    well lit from its top edge, the lettering glowing through."""
    w = text_width(text) + 14
    h = 19
    x1, y1 = x0 + w - 1, y0 + h - 1
    rect(img, x0, y0, x1, y1, VOID)
    rect(img, x0 + 1, y0 + 1, x1 - 1, y1 - 1, STEEL)
    for x in range(x0 + 1, x1):
        put(img, x, y0 + 1, STEEL_HI)
        put(img, x, y1 - 1, STEEL_LO)
    for y in range(y0 + 1, y1):
        put(img, x0 + 1, y, STEEL_HI)
        put(img, x1 - 1, y, STEEL_LO)
    # The well, lit from the top: a glow line under the frame fading down.
    rect(img, x0 + 3, y0 + 3, x1 - 3, y1 - 3, DEEP)
    for x in range(x0 + 3, x1 - 2):
        put(img, x, y0 + 3, dim(colour, 0.34))
        put(img, x, y0 + 4, dim(colour, 0.14))
    # Screws in the frame's corners.
    for (sx, sy) in ((x0 + 2, y0 + 2), (x1 - 2, y0 + 2), (x0 + 2, y1 - 2), (x1 - 2, y1 - 2)):
        put(img, sx, sy, STEEL_LO)
    draw_text(img, text, x0 + 7, y0 + 6, lift(colour, 0.12), halo=dim(colour, 0.42))
    return (x0, y0, w, h)


# Icons: a letter per colour. They are backlit tags - every edge outlined,
# a lit top, a shaded base.
ICON_PALETTE = {
    "o": VOID,
    "A": AMBER, "Y": (255, 214, 128, 255), "a": (184, 116, 38, 255),
    "k": (14, 12, 16, 255),
    "I": (150, 164, 180, 255), "J": (104, 118, 136, 255), "j": (62, 72, 88, 255),
    "d": (8, 10, 16, 255),
    "C": CYAN, "c": (22, 118, 116, 255), "W": (214, 255, 250, 255),
    "R": RED, "r": (120, 36, 36, 255),
    "G": (132, 206, 112, 255), "g": (76, 150, 76, 255), "e": (36, 84, 60, 255),
    "h": (107, 122, 140, 255),
}

ICON_TERM = [
    ".oooooooooooooooo.",
    "oIIIIIIIIIIIIIIIJo",
    "oIddddddddddddddjo",
    "oIdCCCCCCCdddddjjo",
    "oIddddddddddddddjo",
    "oIdCCCCCddddddddjo",
    "oIddddddddddddddjo",
    "oIdCCdWdddddddddjo",
    "oIddddddddddddddjo",
    "oJjjjjjjjjjjjjjjjo",
    ".oooooojjjjoooooo.",
    "......ojJJjo......",
    ".....oojjjjoo.....",
    "....oIIIIIIIIo....",
    "....oooooooooo....",
]

# CAM 04, the bay's camera: hung from the ceiling beam by a plate and an
# arm, lens to the left over the lanes, the REC lamp on its flank. It is a
# thing on the wall, not a tag - lit by the room, with its shadow on the
# wall (mounted()).
CAM_04 = [
    "............oooooo..",
    "............oIIIIo..",
    "............oojjoo..",
    ".............oJjo...",
    ".............oJjo...",
    ".............oJjo...",
    "..oooooooooooojjo...",
    ".oIIIIIIIIIIIIJjo...",
    "oIIJJJJJJJJJJJjjoo..",
    "okkkJJJJJJJJJJjjIo..",
    "okWkJJJJJJJJRJjjjo..",
    "okkkJJJJJJJJJJjjo...",
    ".ojjjjjjjjjjjjjjo...",
    "..oooooooooooooo....",
]

# A shadow a mounted thing casts on the wall: one texel, down and right.
SHADOW = (0, 0, 0, 110)

# The ration notice's paper and print.
PAPER = (188, 182, 160, 255)
PAPER_SHADE = (150, 144, 124, 255)
PAPER_EDGE = (112, 106, 92, 255)
INK = (46, 48, 58, 255)
INK_FAINT = (98, 98, 100, 255)
HEADER = (164, 58, 52, 255)

# The status lamp: three lamps in a bezel, green lit. It was a floor tile
# tinted green, amber and red lamps and all.
ICON_STATUS = [
    ".oooooooooooooooooooo.",
    "oIIIIIIIIIIIIIIIIIIIJo",
    "oIjoooojjoooojjoooojjo",
    "oIjoGGojjorrojjorrojjo",
    "oIjoGWojjorrojjorrojjo",
    "oIjogGojjorrojjorrojjo",
    "oIjoooojjoooojjoooojjo",
    "oJjjjjjjjjjjjjjjjjjjjo",
    ".oooooooooooooooooooo.",
]


def stamp_icon(img, rows, x0: int, y0: int) -> Rect:
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                put(img, x0 + x, y0 + y, ICON_PALETTE[ch])
    return (x0, y0, max(len(r) for r in rows), len(rows))


Rect = tuple


def mounted(img, rows, x0: int, y0: int) -> Rect:
    """An icon drawn as a thing on the wall: stamped, then a one-texel drop
    shadow cast down and right onto the wall behind it."""
    stamp_icon(img, rows, x0, y0)
    solid = {(x0 + x, y0 + y) for y, row in enumerate(rows) for x, ch in enumerate(row) if ch != "."}
    for (x, y) in solid:
        if (x + 1, y + 1) not in solid:
            put(img, x + 1, y + 1, SHADOW)
    return (x0, y0, max(len(r) for r in rows) + 1, len(rows) + 1)


def exit_sign(img, x0: int, y0: int) -> Rect:
    """EXIT over its door: the backlit sign on two legs a texel wide, which
    stand on the door's lintel."""
    x0, y0, w, h = backlit_sign(img, x0, y0, "EXIT", RED)
    for leg in (x0 + 4, x0 + w - 5):
        for y in range(y0 + h, y0 + h + 3):
            put(img, leg, y, STEEL_LO)
    return (x0, y0, w, h + 3)


def glyphs(img, text: str, ox: int, oy: int, c) -> int:
    """The 3x5 face, four texels to a letter. Returns the width drawn."""
    x = ox
    for ch in text:
        for gy, row in enumerate(_glyph_row(ch)):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, oy + gy, c)
        x += 4
    return x - ox - 1


def ration_notice(img, x0: int, y0: int) -> Rect:
    """The holding row's ration notice, pinned to the wall between the
    watch screens: a printed sheet - a red header reading RATION, LINE 9
    under it, the feed schedule in two columns of print - a pin at each top
    corner, a dog-eared corner, and a texel of shadow on the wall."""
    w, h = 27, 24
    for y in range(y0 + 1, y0 + h + 1):
        put(img, x0 + w, y, SHADOW)
    for x in range(x0 + 1, x0 + w + 1):
        put(img, x, y0 + h, SHADOW)
    rect(img, x0, y0, x0 + w - 1, y0 + h - 1, PAPER)
    for y in range(y0, y0 + h):
        put(img, x0 + w - 1, y, PAPER_SHADE)
    for x in range(x0, x0 + w):
        put(img, x, y0 + h - 1, PAPER_SHADE)
    rect(img, x0 + 1, y0 + 2, x0 + w - 2, y0 + 8, HEADER)
    glyphs(img, "RATION", x0 + 2, y0 + 3, PAPER)
    glyphs(img, "LINE 9", x0 + 2, y0 + 10, INK)
    for y, left, right in ((17, 9, 24), (19, 7, 21), (21, 10, 18)):
        for x in range(x0 + 2, x0 + left + 1):
            put(img, x, y0 + y, INK_FAINT)
        for x in range(x0 + 12, x0 + right + 1):
            put(img, x, y0 + y, INK_FAINT)
    for px in (x0 + 2, x0 + w - 3):
        put(img, px, y0, STEEL_HI)
        put(img, px, y0 + 1, STEEL_LO)
    # The bottom corner has curled off the wall.
    put(img, x0 + w - 1, y0 + h - 1, SHADOW)
    put(img, x0 + w - 2, y0 + h - 1, PAPER_EDGE)
    put(img, x0 + w - 1, y0 + h - 2, PAPER_EDGE)
    return (x0, y0, w + 1, h + 1)


def build_signs() -> dict:
    img = Image.new("RGBA", (256, 64), CLEAR)
    regions = {}
    # (CARGO C is painted on the deck by build_backdrops.floor_stencil now.)
    x = 0
    regions["SignSeal"] = backlit_sign(img, x, 0, "SEAL C-17", CYAN)
    x += regions["SignSeal"][2] + 2
    regions["SignAudit"] = backlit_sign(img, x, 0, "AUDIT", AMBER)
    x += regions["SignAudit"][2] + 2
    regions["SignExit"] = exit_sign(img, 0, 30)
    x = regions["SignExit"][2] + 2
    # (IconWarn is gone - studio review, R2-06: it floated in the interface's
    # amber beside the objective, and the stripes already say hazard.)
    for name, rows in (("IconTerm", ICON_TERM), ("StatusLamp", ICON_STATUS)):
        regions[name] = stamp_icon(img, rows, x, 30)
        x += regions[name][2] + 2
    regions["Cam04"] = mounted(img, CAM_04, x, 30)
    x += regions["Cam04"][2] + 2
    regions["SignRation"] = ration_notice(img, x, 30)
    x += regions["SignRation"][2] + 2
    assert x <= img.width, x
    img.save(ART / "signs_hd.png")
    lines = ['  "%s": [%d, %d, %d, %d]' % ((name,) + tuple(r)) for name, r in regions.items()]
    (ART / "signs_hd.json").write_text(
        '{\n "_source": "tools/build_signs_hd.py",\n "regions": {\n' + ",\n".join(lines) + "\n }\n}\n",
        encoding="utf-8", newline="\n")
    return regions


# The CCTV monitor, in texels: a 1-texel outline, a 2-texel bezel lit from
# the top left, a 1-texel keyline round the picture (its bottom edge the
# screen's glow on the bezel), and a stand under it. SCREEN is the picture
# (x, y, w, h); cctv_screen.gdshader rolls its scan band inside it only.
MONITOR = (64, 48)
MONITOR_BODY = 40
SCREEN = (4, 4, 56, 32)
REC = (5, 6, 2, 2)
# The frame is drawn above the light map (an emissive sprite), so it is
# painted at the brightness the lit steel around it reaches, not at full.
FRAME_HI = (84, 94, 108, 255)
FRAME = (56, 66, 80, 255)
FRAME_LO = (32, 40, 52, 255)
FRAME_OUT = (6, 7, 11, 255)
SCREEN_GLOW = (22, 96, 100, 255)


def build_surveillance() -> None:
    """The station's CCTV, 64x48: a monitor on a stand behind the desk,
    holding a monochrome overhead still of lane 2 at 23:14:02 - cradle 2-4
    an empty outline with its clamps standing open, the lane lock shut
    across the lane's end, the boundary, Mara outside it with a hand cart -
    with the camera's marks, STILL and the time. Scanlines and a vignette
    on the picture, never on its labels. (Until round 3, R3-03, the still
    showed a lit box marked BIO-6 on the lane the clue calls empty: the one
    drawn clue contradicted the written one, from action 0 and on the
    store cover.)"""
    w, h = MONITOR
    img = Image.new("RGBA", (w, h), CLEAR)
    body = MONITOR_BODY
    rect(img, 0, 0, w - 1, body - 1, FRAME_OUT)
    rect(img, 1, 1, w - 2, body - 2, FRAME)
    for x in range(1, w - 1):
        put(img, x, 1, FRAME_HI)
        put(img, x, body - 2, FRAME_LO)
    for y in range(1, body - 1):
        put(img, 1, y, FRAME_HI)
        put(img, w - 2, y, FRAME_LO)
    sx0, sy0, sw, sh = SCREEN
    rect(img, sx0 - 1, sy0 - 1, sx0 + sw, sy0 + sh, DEEP)
    for x in range(sx0 - 1, sx0 + sw + 1):
        put(img, x, sy0 + sh, SCREEN_GLOW)
    # The stand: a neck, and a foot on the deck behind the desk.
    for y in range(body, h - 3):
        for x in range(w // 2 - 5, w // 2 + 5):
            edge = x in (w // 2 - 5, w // 2 + 4)
            put(img, x, y, FRAME_OUT if edge else (FRAME_HI if x == w // 2 - 4 else FRAME))
    for y in range(h - 3, h):
        for x in range(w // 2 - 11, w // 2 + 11):
            edge = y == h - 1 or x in (w // 2 - 11, w // 2 + 10)
            put(img, x, y, FRAME_OUT if edge else (FRAME_HI if y == h - 3 else FRAME_LO))

    # The picture, in screen coordinates.
    bg = (16, 22, 32, 255)
    ink = (107, 122, 140, 255)
    faint = (40, 52, 66, 255)
    lane = (70, 84, 102, 255)
    bright = (200, 208, 216, 255)
    pic = Image.new("RGBA", (sw, sh), bg)
    for x in range(1, sw - 1, 11):
        for y in range(7, 26):
            put(pic, x, y, faint)
    for ly in (7, 17, 25):
        for x in range(1, sw - 1):
            put(pic, x, ly, lane)
    for x in range(2, 42, 5):
        put(pic, x, 21, faint)
        put(pic, x + 1, 21, faint)
    # The lane lock, shut: lane 2 runs west, so a bright two-texel bar
    # stands across the picture's west edge, the lane's end.
    rect(pic, 1, 7, 2, 25, bright)
    glyphs(pic, "L2", 4, 10, ink)
    # Cradle 2-4, empty: a faint outline in the lane colour round nothing,
    # its tag where the container's name was, and the retention clamps
    # standing open - a tick swung out from each corner.
    cradle = (12, 8, 33, 16)
    rect(pic, *cradle, bg)
    for x in range(cradle[0], cradle[2] + 1):
        put(pic, x, cradle[1], lane)
        put(pic, x, cradle[3], lane)
    for y in range(cradle[1], cradle[3] + 1):
        put(pic, cradle[0], y, lane)
        put(pic, cradle[2], y, lane)
    glyphs(pic, "2-4", 17, 10, ink)
    for cx, sx in ((cradle[0], -1), (cradle[2], 1)):
        for cy, sy in ((cradle[1], -1), (cradle[3], 1)):
            put(pic, cx, cy, bright)
            put(pic, cx + sx, cy + sy, bright)
            put(pic, cx + 2 * sx, cy + 2 * sy, bright)
    # The boundary, and Mara outside it with her hand cart, from above.
    for y in range(7, 26):
        put(pic, 44, y, bright)
    rect(pic, 48, 11, 50, 16, (84, 98, 116, 255))
    rect(pic, 48, 9, 50, 10, bright)
    put(pic, 51, 10, (150, 160, 172, 255))
    rect(pic, 52, 12, 54, 13, lane)
    put(pic, 52, 12, (150, 160, 172, 255))
    put(pic, 53, 14, faint)
    put(pic, 54, 14, faint)
    # Scanlines and a vignette on the picture rows only; the label rows
    # above and below stay clean.
    px = pic.load()
    for y in range(6, 27):
        for x in range(sw):
            r, g, b, a = px[x, y]
            f = 0.86 if y % 2 else 1.0
            dx, dy = (x - sw / 2) / (sw / 2), (y - 16) / 10.0
            f *= max(0.6, 1.0 - 0.3 * (dx * dx + dy * dy))
            px[x, y] = (round(r * f), round(g * f), round(b * f), a)
    # The camera's marks: REC, the camera, the boundary's name; STILL and
    # the time - digit, a texel, the colon, a texel, digit.
    rect(pic, REC[0] - sx0, REC[1] - sy0, REC[0] - sx0 + REC[2] - 1, REC[1] - sy0 + REC[3] - 1, RED)
    glyphs(pic, "CAM 04", 5, 1, ink)
    glyphs(pic, "BOUND", 36, 1, ink)
    glyphs(pic, "STILL", 1, 27, ink)
    x = 28
    for pair_index, pair in enumerate(("23", "14", "02")):
        x += glyphs(pic, pair, x, 27, bright)
        if pair_index < 2:
            put(pic, x + 1, 28, bright)
            put(pic, x + 1, 30, bright)
            x += 3
    assert x <= sw - 1, x
    img.paste(pic, (sx0, sy0))
    img.save(ART / "surveillance.png")


ROOM_SCENES = ["cargo_room", "growth_ring", "holding_row"]


def sync_scenes(regions: dict) -> list[str]:
    """Point every room sprite cut from signs_hd.png at its sign's region:
    a sprite named like a sign shows that sign, wherever the atlas moved it
    (test_art_assets holds the rooms to this)."""
    import re
    changed = []
    for scene in ROOM_SCENES:
        path = ROOT / "scenes" / ("%s.tscn" % scene)
        text = path.read_text(encoding="utf-8")
        before = text
        for name, (x, y, w, h) in regions.items():
            node = re.search(r'\[node name="%s" type="Sprite2D"[^\n]*\](?:\n[^\[\n][^\n]*)*' % re.escape(name), text)
            if node is None:
                continue
            tex = re.search(r'\ntexture = SubResource\("([^"]+)"\)', node.group(0))
            if tex is None:
                continue
            block = re.search(r'\[sub_resource type="AtlasTexture" id="%s"\](?:\n[^\[\n][^\n]*)*' % re.escape(tex.group(1)), text)
            if block is None or 'ExtResource("4_signshd")' not in block.group(0):
                continue
            fixed = re.sub(r"region = Rect2\([^)]*\)", "region = Rect2(%d, %d, %d, %d)" % (x, y, w, h), block.group(0))
            text = text[:block.start()] + fixed + text[block.end():]
        if text != before:
            path.write_text(text, encoding="utf-8", newline="\n")
            changed.append(scene)
    return changed


def main() -> int:
    regions = build_signs()
    build_surveillance()
    print(json.dumps(regions))
    for scene in sync_scenes(regions):
        print("synced %s's sign regions" % scene)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
