"""Evidence icons for the case board.

The board's evidence list was a column of titles - a spreadsheet, not a
case file. Each entry now carries a small icon for what kind of thing it is:
a person, a place, a moment, and for evidence, where it came from - an
object in the room, a terminal, a camera still, something someone said.

Drawn white with a grey second tone so the board tints them with its own
ink (bright for the pick and the pinned, dim for the rest). 10x10 on the
interface's grid, the size of a line of its text.

And the panels' frame (studio review, UI-01): one 9-slice for every panel -
a two-pixel bevel lit from the top left, corners notched two pixels, and a
header tab on the top edge in what the panel means: the cost's amber (the
report, the final choice, a commit's question) or the free cyan (the log,
the board, a line being read, the pause). No scan texture.

Run: .venv/Scripts/python.exe tools/build_ui_icons.py
Out: assets/ui/evidence_icons.png (70x10: ORDER, left to right)
     assets/ui/sound_icon.png (9x7: the sound captions' mark)
     assets/ui/choice_emblems.png (64x16: EMBLEM_ORDER, the final choice)
     assets/ui/panel_9.png, panel_9_cost.png, panel_9_free.png (48x48,
     PANEL_MARGIN-px patches; scripts/ui/ui_frame.gd applies them)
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
# switch, the archive drive with its lock. White and grey, tinted by the card.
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
        ".###########....",
        ".#.........#....",
        ".#.+++++++.#....",
        ".#.........#....",
        ".#.+++++++.#....",
        ".#.........#....",
        ".#.++......###..",
        ".#........#...#.",
        ".#........#...#.",
        ".#######.#######",
        ".........#######",
        ".........###.###",
        ".........###.###",
        ".........#######",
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
# From tools/palette.py's interface tokens and the old plate's steel.
KEYLINE = (4, 6, 10, 255)
BEVEL_HI = (82, 102, 132, 255)
BEVEL_MID = (52, 64, 86, 255)
BEVEL_LO = (22, 28, 40, 255)
BEVEL_DARK = (14, 18, 27, 255)
GAP = (5, 7, 12, 255)
FILL = (10, 14, 24, 250)
TABS = {"": None, "cost": (242, 169, 59, 255), "free": (140, 224, 230, 255)}
NOTCH = 2
TAB_X, TAB_W = 5, 7


def panel_frame(tab) -> Image.Image:
    """The frame: a keyline round a notched outline, a two-pixel bevel (the
    outer row lit on the top and left, dark on the bottom and right, the
    inner row a step in), a pixel of gap, the fill; the tab on the top edge
    past the notch, inside the corner patch so it never stretches."""
    img = Image.new("RGBA", (PANEL, PANEL), (0, 0, 0, 0))
    last = PANEL - 1
    for y in range(PANEL):
        for x in range(PANEL):
            # Distance in from each side; the notch cuts the corners.
            d = min(x, y, last - x, last - y)
            corner = min(x, last - x) + min(y, last - y)
            if corner < NOTCH:
                continue
            if d == 0 or corner == NOTCH:
                img.putpixel((x, y), KEYLINE)
                continue
            lit = y <= last - y and x <= last - x
            lit_side = (y < x and y < last - x) or (x < y and x < last - y)
            if d == 1:
                top_or_left = y == 1 or x == 1
                img.putpixel((x, y), BEVEL_HI if top_or_left else BEVEL_LO)
            elif d == 2:
                top_or_left = y == 2 or x == 2
                img.putpixel((x, y), BEVEL_MID if top_or_left else BEVEL_DARK)
            elif d == 3:
                img.putpixel((x, y), GAP)
            else:
                img.putpixel((x, y), FILL)
    if tab is not None:
        for x in range(TAB_X, TAB_X + TAB_W):
            img.putpixel((x, 1), tab)
            img.putpixel((x, 2), tab[:3] + (255,) if x < TAB_X + TAB_W - 1 else BEVEL_MID)
    return img


def build_panels() -> None:
    for kind, tab in TABS.items():
        out = PANEL_OUT / ("panel_9%s.png" % ("_" + kind if kind else ""))
        panel_frame(tab).save(out)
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
