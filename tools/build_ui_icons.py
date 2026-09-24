"""Evidence icons for the case board.

The board's evidence list was a column of titles - a spreadsheet, not a
case file. Each entry now carries a small icon for what kind of thing it is:
a person, a place, a moment, and for evidence, where it came from - an
object in the room, a terminal, a camera still, something someone said.

Drawn white with a grey second tone so the board tints them with its own
ink (bright for the pick and the pinned, dim for the rest). 10x10 on the
interface's grid, the size of a line of its text.

And the panels' frame (studio review, UI-01; round 2, R2-08): one 9-slice
for every panel - an outline that holds against a dark room, corners
notched two texels, a lit inner line on the top and left, an opaque fill.
What a panel means (spending the shift or not) is carried by its keys'
colours, not by the frame. No scan texture.

Run: .venv/Scripts/python.exe tools/build_ui_icons.py
Out: assets/ui/evidence_icons.png (70x10: ORDER, left to right)
     assets/ui/sound_icon.png (9x7: the sound captions' mark)
     assets/ui/choice_emblems.png (64x16: EMBLEM_ORDER, the final choice)
     assets/ui/panel_9.png (48x48, PANEL_MARGIN-px patches;
     scripts/ui/ui_frame.gd applies it)
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "ui" / "evidence_icons.png"

ORDER = ["person", "place", "time", "object", "terminal", "dialogue", "image"]
WHITE = (255, 255, 255, 255)
GREY = (150, 150, 150, 255)

ICONS = {
    "person": [
        "...####...",
        "..######..",
        "..######..",
        "..######..",
        "...####...",
        "..........",
        ".########.",
        "##########",
        "##########",
        "##########",
    ],
    "place": [
        "...####...",
        "..######..",
        ".###..###.",
        ".##....##.",
        ".###..###.",
        "..######..",
        "...####...",
        "....##....",
        "....##....",
        "..++++++..",
    ],
    "time": [
        "..######..",
        ".#......#.",
        "#...#....#",
        "#...#....#",
        "#...####.#",
        "#........#",
        "#........#",
        ".#......#.",
        "..######..",
        "..........",
    ],
    "object": [
        "..####....",
        ".#....#...",
        "#..++..#..",
        "#.+....#..",
        "#......#..",
        ".#....#...",
        "..####+...",
        "......##..",
        ".......##.",
        "........##",
    ],
    "terminal": [
        "##########",
        "#........#",
        "#.###....#",
        "#........#",
        "#.#####..#",
        "#........#",
        "##########",
        "....++....",
        "..######..",
        "..........",
    ],
    "dialogue": [
        ".########.",
        "#........#",
        "#.######.#",
        "#........#",
        "#.####...#",
        "#........#",
        ".###.####.",
        "...#.#....",
        "...##.....",
        "..........",
    ],
    "image": [
        "..###.....",
        "##########",
        "#........#",
        "#...##...#",
        "#..#++#..#",
        "#..#++#..#",
        "#...##...#",
        "#........#",
        "##########",
        "..........",
    ],
}


# The sound captions' mark: a speaker and two waves, before the caption's
# words in place of the brackets (the pixel face's serifed I beside a "["
# read as "[[").
SOUND = [
    "...#...#.",
    "..##.#..#",
    "####..#.#",
    "####..#.#",
    "####..#.#",
    "..##.#..#",
    "...#...#.",
]
SOUND_OUT = ROOT / "assets" / "ui" / "sound_icon.png"


def build_sound() -> None:
    img = Image.new("RGBA", (len(SOUND[0]), len(SOUND)), (0, 0, 0, 0))
    for y, row in enumerate(SOUND):
        for x, ch in enumerate(row):
            if ch == "#":
                img.putpixel((x, y), WHITE)
    img.save(SOUND_OUT)
    print("wrote", SOUND_OUT)


# The final choice's emblems (studio review, UI-01), 16x16, one per door:
# the log sealed to go up, the countersign's stamp, the ring's power
# switch, the archive's stacked drives (no padlock: the locked card has one,
# by its numeral - R2-09). White and grey, tinted by the card.
EMBLEM_ORDER = ["envelope", "stamp", "switch", "drive"]
EMBLEMS = {
    "envelope": [
        "................",
        "................",
        "................",
        "################",
        "#++..........++#",
        "#..++......++..#",
        "#....++..++....#",
        "#......##......#",
        "#.....####.....#",
        "#......##......#",
        "#..............#",
        "#..............#",
        "################",
        "................",
        "................",
        "................",
    ],
    "stamp": [
        "......####......",
        ".....######.....",
        ".....######.....",
        "......####......",
        ".......##.......",
        ".......##.......",
        "...##########...",
        "..############..",
        "..############..",
        "...++++++++++...",
        "................",
        "..#..##...#.##..",
        ".#.##..#.#.#..#.",
        "................",
        ".++++++++++++++.",
        "................",
    ],
    "switch": [
        "................",
        ".......##.......",
        "....#..##..#....",
        "...##..##..##...",
        "..##...##...##..",
        ".##....##....##.",
        ".#.....##.....#.",
        ".#.....++.....#.",
        ".#............#.",
        ".#............#.",
        ".##..........##.",
        "..##........##..",
        "...###....###...",
        ".....######.....",
        "................",
        "................",
    ],
    "drive": [
        "................",
        "................",
        ".##############.",
        ".#............#.",
        ".#.++++++++.#.#.",
        ".#............#.",
        ".##############.",
        ".#............#.",
        ".#.++++++++.#.#.",
        ".#............#.",
        ".##############.",
        ".#............#.",
        ".#.++++++++.##.#",
        ".#............#.",
        ".##############.",
        "................",
    ],
}
EMBLEM_OUT = ROOT / "assets" / "ui" / "choice_emblems.png"


def build_emblems() -> None:
    img = Image.new("RGBA", (16 * len(EMBLEM_ORDER), 16), (0, 0, 0, 0))
    for index, name in enumerate(EMBLEM_ORDER):
        rows = EMBLEMS[name]
        assert len(rows) == 16 and all(len(r) == 16 for r in rows), name
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch == "#":
                    img.putpixel((index * 16 + x, y), WHITE)
                elif ch == "+":
                    img.putpixel((index * 16 + x, y), GREY)
    img.save(EMBLEM_OUT)
    print("wrote", EMBLEM_OUT)


PANEL = 48
PANEL_MARGIN = 12
PANEL_OUT = ROOT / "assets" / "ui"
# The panel (studio review round 2, R2-08): a one-pixel mid-steel outer
# outline so a panel's edges survive a dark room on all four sides, a
# two-texel 45-degree notch at each corner, a one-pixel lit inner line on the
# top and left and one a step darker than the fill on the bottom and right,
# and an opaque fill - nothing of the room shows through. The header tab's
# coloured fleck is gone (it read as a stray pixel), and with it the cost
# and free variants.
OUTLINE = (42, 52, 70, 255)
INNER_LIT = (82, 102, 132, 255)
INNER_DARK = (4, 6, 10, 255)
FILL = (10, 14, 24, 255)
NOTCH = 2


def panel_frame() -> Image.Image:
    """The frame: the outline round a notched edge, the lit inner line on the
    top and left, the dark one on the bottom and right, the fill."""
    img = Image.new("RGBA", (PANEL, PANEL), (0, 0, 0, 0))
    last = PANEL - 1
    for y in range(PANEL):
        for x in range(PANEL):
            # Distance in from each side; the notch cuts the corners at 45.
            d = min(x, y, last - x, last - y)
            corner = min(x, last - x) + min(y, last - y)
            if corner < NOTCH:
                continue
            if d == 0 or corner == NOTCH:
                img.putpixel((x, y), OUTLINE)
            elif d == 1 or corner == NOTCH + 1:
                top_or_left = (y <= x and y <= last - x and y < last - y) or (x < y and x < last - y and x <= last - x)
                img.putpixel((x, y), INNER_LIT if top_or_left else INNER_DARK)
            else:
                img.putpixel((x, y), FILL)
    return img


def build_panels() -> None:
    out = PANEL_OUT / "panel_9.png"
    panel_frame().save(out)
    print("wrote", out)


def main() -> int:
    build_sound()
    build_panels()
    build_emblems()
    img = Image.new("RGBA", (10 * len(ORDER), 10), (0, 0, 0, 0))
    for index, name in enumerate(ORDER):
        rows = ICONS[name]
        assert len(rows) == 10 and all(len(r) == 10 for r in rows), name
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch == "#":
                    img.putpixel((index * 10 + x, y), WHITE)
                elif ch == "+":
                    img.putpixel((index * 10 + x, y), GREY)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("wrote", OUT)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
