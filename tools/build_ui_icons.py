"""Evidence icons for the case board.

The board's evidence list was a column of titles - a spreadsheet, not a
case file. Each entry now carries a small icon for what kind of thing it is:
a person, a place, a moment, and for evidence, where it came from - an
object in the room, a terminal, a camera still, something someone said.

Drawn white with a grey second tone so the board tints them with its own
ink (bright for the pick and the pinned, dim for the rest). 10x10 on the
interface's grid, the size of a line of its text.

Run: .venv/Scripts/python.exe tools/build_ui_icons.py
Out: assets/ui/evidence_icons.png (70x10: ORDER, left to right)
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


def main() -> int:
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
