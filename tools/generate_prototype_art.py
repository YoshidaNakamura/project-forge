#!/usr/bin/env python3
"""Generate original Project Forge prototype placeholder pixel art (Pillow).

No AI image generators. Palette and tile list come from the prototype checklist /
design anchors. Output is project-owned procedural placeholder art.
"""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"

# <=20 opaque palette anchors (+ neutrals)
VOID = (0x09, 0x0B, 0x12, 255)
STEEL = (0x20, 0x29, 0x36, 255)
EDGE = (0x46, 0x54, 0x66, 255)
CYAN = (0x28, 0xD7, 0xD0, 255)
AMBER = (0xF2, 0xA9, 0x3B, 255)
ALARM = (0xE3, 0x4B, 0x4B, 255)
PLANT_D = (0x23, 0x4A, 0x39, 255)
PLANT_L = (0x63, 0xA8, 0x5B, 255)
PAPER = (0xD7, 0xD2, 0xBA, 255)
MID = (0x2E, 0x3A, 0x4A, 255)
HI = (0x6B, 0x7A, 0x8C, 255)
DEEP = (0x05, 0x06, 0x0A, 255)
SUIT = (0x16, 0x1C, 0x26, 255)
GLASS = (0x3A, 0x4A, 0x5C, 255)
STAR = (0xC8, 0xD0, 0xD8, 255)
BIO = (0xA8, 0xB0, 0x90, 255)
SHADOW = (0x12, 0x15, 0x1C, 255)
DIM_CYAN = (0x1A, 0x8A, 0x86, 255)
WARM = (0x8B, 0x73, 0x55, 255)
# Pen substrate. WARM alone made the holding-deck floor the brightest thing
# on screen - a caramel slab louder than the hazard stripes, for a floor.
SUB = (0x33, 0x2B, 0x21, 255)
TRANS = (0, 0, 0, 0)

PALETTE = [
    VOID, STEEL, EDGE, CYAN, AMBER, ALARM, PLANT_D, PLANT_L, PAPER,
    MID, HI, DEEP, SUIT, GLASS, STAR, BIO, SHADOW, DIM_CYAN, WARM,
]

# Tile atlas geometry. cargo_tiles.png is ATLAS_COLUMNS x ATLAS_ROWS cells of
# TILE_PX pixels; tile index N sits at cell (N % ATLAS_COLUMNS, N // ATLAS_COLUMNS).
TILE_PX = 16
ATLAS_COLUMNS = 16
ATLAS_ROWS = 16
TILE_MANIFEST = "tile_manifest.json"


def new_rgba(w: int, h: int, fill=TRANS) -> Image.Image:
    return Image.new("RGBA", (w, h), fill)


def put(img: Image.Image, x: int, y: int, c) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def fill_rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, c) -> None:
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(img, x, y, c)


def hline(img: Image.Image, x0: int, x1: int, y: int, c) -> None:
    for x in range(x0, x1 + 1):
        put(img, x, y, c)


def vline(img: Image.Image, x: int, y0: int, y1: int, c) -> None:
    for y in range(y0, y1 + 1):
        put(img, x, y, c)


def rivet(img: Image.Image, x: int, y: int) -> None:
    put(img, x, y, HI)
    put(img, x + 1, y, SHADOW)


def atlas_coords(index: int) -> tuple[int, int]:
    """Atlas cell (column, row) for a tile index. Row-major, ATLAS_COLUMNS wide."""
    return index % ATLAS_COLUMNS, index // ATLAS_COLUMNS


def paste_tile(atlas: Image.Image, tile: Image.Image, index: int) -> None:
    col, row = atlas_coords(index)
    atlas.paste(tile, (col * TILE_PX, row * TILE_PX))


def tile_steel_plain() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    # 2x2 plate grid
    hline(t, 0, 15, 0, MID)
    hline(t, 0, 15, 8, MID)
    vline(t, 0, 0, 15, MID)
    vline(t, 8, 0, 15, MID)
    hline(t, 1, 7, 1, SHADOW)
    hline(t, 9, 15, 1, SHADOW)
    hline(t, 1, 7, 9, SHADOW)
    hline(t, 9, 15, 9, SHADOW)
    for x, y in (
        (1, 2), (6, 2), (9, 2), (13, 2),
        (1, 6), (6, 6), (9, 6), (13, 6),
        (1, 10), (6, 10), (9, 10), (13, 10),
        (1, 13), (6, 13), (9, 13), (13, 13),
    ):
        rivet(t, x, y)
    put(t, 3, 4, SHADOW)
    put(t, 4, 5, SHADOW)
    put(t, 11, 3, MID)
    put(t, 12, 12, SHADOW)
    put(t, 5, 12, MID)
    put(t, 14, 5, SHADOW)
    return t


def tile_seam_h() -> Image.Image:
    t = tile_steel_plain()
    hline(t, 0, 15, 6, HI)
    hline(t, 0, 15, 7, EDGE)
    hline(t, 0, 15, 8, SHADOW)
    hline(t, 0, 15, 9, DEEP)
    for x in range(1, 16, 4):
        rivet(t, x, 7)
    return t


def tile_seam_v() -> Image.Image:
    t = tile_steel_plain()
    vline(t, 6, 0, 15, HI)
    vline(t, 7, 0, 15, EDGE)
    vline(t, 8, 0, 15, SHADOW)
    vline(t, 9, 0, 15, DEEP)
    for y in range(1, 16, 4):
        rivet(t, 7, y)
    return t


def tile_hazard_h() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    hline(t, 0, 15, 2, EDGE)
    hline(t, 0, 15, 13, EDGE)
    rivet(t, 2, 1)
    rivet(t, 12, 1)
    rivet(t, 2, 14)
    rivet(t, 12, 14)
    for y in range(3, 13):
        for x in range(16):
            band = ((x + (y - 3)) // 2) % 2
            put(t, x, y, AMBER if band == 0 else VOID)
    return t


def tile_hazard_v() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    vline(t, 2, 0, 15, EDGE)
    vline(t, 13, 0, 15, EDGE)
    rivet(t, 1, 2)
    rivet(t, 1, 12)
    rivet(t, 14, 2)
    rivet(t, 14, 12)
    for x in range(3, 13):
        for y in range(16):
            band = ((y + (x - 3)) // 2) % 2
            put(t, x, y, AMBER if band == 0 else VOID)
    return t


def tile_wall_n() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    fill_rect(t, 0, 0, 16, 7, EDGE)
    hline(t, 0, 15, 4, HI)
    hline(t, 0, 15, 5, HI)
    hline(t, 0, 15, 6, SHADOW)
    hline(t, 0, 15, 7, DEEP)
    for x in range(2, 16, 4):
        rivet(t, x, 2)
    put(t, 3, 10, MID)
    put(t, 8, 12, SHADOW)
    put(t, 12, 9, MID)
    return t


def tile_wall_s() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    fill_rect(t, 0, 9, 16, 16, EDGE)
    hline(t, 0, 15, 8, DEEP)
    hline(t, 0, 15, 9, SHADOW)
    hline(t, 0, 15, 10, HI)
    hline(t, 0, 15, 11, HI)
    for x in range(2, 16, 4):
        rivet(t, x, 13)
    put(t, 4, 4, MID)
    put(t, 11, 6, SHADOW)
    return t


def tile_wall_w() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    fill_rect(t, 0, 0, 7, 16, EDGE)
    vline(t, 4, 0, 15, HI)
    vline(t, 5, 0, 15, HI)
    vline(t, 6, 0, 15, SHADOW)
    vline(t, 7, 0, 15, DEEP)
    for y in range(2, 16, 4):
        rivet(t, 2, y)
    put(t, 10, 5, MID)
    put(t, 13, 11, SHADOW)
    return t


def tile_wall_e() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    fill_rect(t, 9, 0, 16, 16, EDGE)
    vline(t, 8, 0, 15, DEEP)
    vline(t, 9, 0, 15, SHADOW)
    vline(t, 10, 0, 15, HI)
    vline(t, 11, 0, 15, HI)
    for y in range(2, 16, 4):
        rivet(t, 13, y)
    put(t, 3, 4, MID)
    put(t, 5, 12, SHADOW)
    return t


def tile_inner_corner() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    fill_rect(t, 0, 0, 9, 9, EDGE)
    hline(t, 0, 8, 6, HI)
    hline(t, 0, 8, 7, HI)
    vline(t, 6, 0, 8, HI)
    vline(t, 7, 0, 8, HI)
    hline(t, 0, 8, 8, SHADOW)
    vline(t, 8, 0, 8, SHADOW)
    rivet(t, 2, 2)
    put(t, 11, 12, MID)
    put(t, 13, 5, SHADOW)
    return t


def tile_outer_corner() -> Image.Image:
    t = new_rgba(16, 16, EDGE)
    fill_rect(t, 8, 8, 16, 16, STEEL)
    hline(t, 8, 15, 8, DEEP)
    hline(t, 8, 15, 9, SHADOW)
    vline(t, 8, 8, 15, DEEP)
    vline(t, 9, 8, 15, SHADOW)
    hline(t, 0, 7, 6, HI)
    hline(t, 0, 7, 7, HI)
    vline(t, 6, 0, 7, HI)
    vline(t, 7, 0, 7, HI)
    rivet(t, 2, 2)
    put(t, 12, 12, MID)
    return t


def tile_rail_h() -> Image.Image:
    t = tile_steel_plain()
    hline(t, 0, 15, 3, SHADOW)
    hline(t, 0, 15, 4, HI)
    hline(t, 0, 15, 5, EDGE)
    hline(t, 0, 15, 10, EDGE)
    hline(t, 0, 15, 11, HI)
    hline(t, 0, 15, 12, SHADOW)
    for x in range(2, 16, 4):
        vline(t, x, 5, 10, MID)
        put(t, x, 4, HI)
        put(t, x, 11, HI)
    return t


def tile_rail_v() -> Image.Image:
    t = tile_steel_plain()
    vline(t, 3, 0, 15, SHADOW)
    vline(t, 4, 0, 15, HI)
    vline(t, 5, 0, 15, EDGE)
    vline(t, 10, 0, 15, EDGE)
    vline(t, 11, 0, 15, HI)
    vline(t, 12, 0, 15, SHADOW)
    for y in range(2, 16, 4):
        hline(t, 5, 10, y, MID)
        put(t, 4, y, HI)
        put(t, 11, y, HI)
    return t


def tile_bulkhead_closed() -> Image.Image:
    t = new_rgba(16, 16, EDGE)
    fill_rect(t, 2, 1, 14, 15, MID)
    fill_rect(t, 4, 3, 12, 13, STEEL)
    hline(t, 4, 11, 7, HI)
    hline(t, 4, 11, 8, SHADOW)
    put(t, 7, 10, AMBER)
    put(t, 8, 10, AMBER)
    return t


def tile_bulkhead_open() -> Image.Image:
    t = new_rgba(16, 16, VOID)
    fill_rect(t, 0, 0, 3, 16, EDGE)
    fill_rect(t, 13, 0, 16, 16, EDGE)
    hline(t, 3, 12, 0, MID)
    hline(t, 3, 12, 15, MID)
    return t


def tile_terminal_base() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    fill_rect(t, 2, 8, 14, 16, EDGE)
    fill_rect(t, 3, 2, 13, 10, MID)
    fill_rect(t, 4, 3, 12, 8, VOID)
    return t


def tile_terminal_screen() -> Image.Image:
    t = tile_terminal_base()
    fill_rect(t, 4, 3, 12, 8, DIM_CYAN)
    put(t, 5, 4, CYAN)
    put(t, 6, 4, CYAN)
    put(t, 5, 5, CYAN)
    put(t, 8, 6, PAPER)
    put(t, 9, 6, PAPER)
    return t


def tile_crate() -> Image.Image:
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 2, 4, 14, 15, MID)
    fill_rect(t, 3, 5, 13, 14, STEEL)
    hline(t, 3, 12, 9, EDGE)
    vline(t, 7, 5, 13, EDGE)
    put(t, 5, 7, AMBER)
    put(t, 10, 11, SHADOW)
    return t


def tile_bio6() -> Image.Image:
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 1, 2, 15, 15, EDGE)
    fill_rect(t, 2, 3, 14, 14, BIO)
    fill_rect(t, 3, 4, 13, 8, PAPER)
    # BIO-6 mark as pixels
    for x, y in [(4, 5), (5, 5), (6, 5), (4, 6), (6, 6), (4, 7), (5, 7), (6, 7)]:
        put(t, x, y, VOID)
    put(t, 8, 5, VOID)
    put(t, 9, 5, VOID)
    put(t, 10, 5, VOID)
    put(t, 10, 6, VOID)
    put(t, 8, 7, VOID)
    put(t, 9, 7, VOID)
    put(t, 10, 7, VOID)
    put(t, 12, 5, ALARM)
    put(t, 12, 6, ALARM)
    return t


def tile_pipe_h() -> Image.Image:
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 0, 4, 16, 12, EDGE)
    fill_rect(t, 0, 5, 16, 11, MID)
    hline(t, 0, 15, 6, HI)
    hline(t, 0, 15, 7, HI)
    hline(t, 0, 15, 9, SHADOW)
    hline(t, 0, 15, 10, DEEP)
    for x in (3, 11):
        vline(t, x, 4, 11, EDGE)
        vline(t, x + 1, 4, 11, HI)
        put(t, x, 4, HI)
        put(t, x, 11, SHADOW)
    return t


def tile_pipe_v() -> Image.Image:
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 4, 0, 12, 16, EDGE)
    fill_rect(t, 5, 0, 11, 16, MID)
    vline(t, 6, 0, 15, HI)
    vline(t, 7, 0, 15, HI)
    vline(t, 9, 0, 15, SHADOW)
    vline(t, 10, 0, 15, DEEP)
    for y in (3, 11):
        hline(t, 4, 11, y, EDGE)
        hline(t, 4, 11, y + 1, HI)
        put(t, 4, y, HI)
        put(t, 11, y, SHADOW)
    return t


def tile_pipe_elbow() -> Image.Image:
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 5, 4, 16, 12, EDGE)
    fill_rect(t, 6, 5, 16, 11, MID)
    fill_rect(t, 4, 5, 12, 16, EDGE)
    fill_rect(t, 5, 6, 11, 16, MID)
    hline(t, 7, 15, 6, HI)
    hline(t, 7, 15, 7, HI)
    vline(t, 6, 7, 15, HI)
    vline(t, 7, 7, 15, HI)
    hline(t, 8, 15, 9, SHADOW)
    vline(t, 9, 10, 15, SHADOW)
    fill_rect(t, 4, 4, 8, 8, EDGE)
    put(t, 5, 5, HI)
    put(t, 7, 7, HI)
    put(t, 8, 8, HI)
    return t


def tile_vent_a() -> Image.Image:
    t = new_rgba(16, 16, EDGE)
    fill_rect(t, 1, 1, 15, 15, STEEL)
    fill_rect(t, 2, 2, 14, 14, SHADOW)
    for i in range(3, 13, 2):
        hline(t, 3, 12, i, MID)
        hline(t, 3, 12, i + 1, VOID)
    hline(t, 1, 14, 1, HI)
    vline(t, 1, 1, 14, HI)
    hline(t, 1, 14, 14, DEEP)
    vline(t, 14, 1, 14, DEEP)
    fill_rect(t, 6, 6, 10, 10, EDGE)
    put(t, 7, 7, HI)
    put(t, 8, 8, SHADOW)
    rivet(t, 2, 2)
    rivet(t, 12, 2)
    rivet(t, 2, 13)
    rivet(t, 12, 13)
    return t


def tile_vent_b() -> Image.Image:
    t = tile_vent_a()
    for i in range(3, 13, 2):
        hline(t, 3, 12, i, VOID)
        hline(t, 3, 12, i + 1, MID)
    fill_rect(t, 6, 6, 10, 10, EDGE)
    put(t, 8, 7, HI)
    put(t, 7, 8, HI)
    put(t, 7, 7, SHADOW)
    put(t, 8, 8, SHADOW)
    return t


def tile_planter() -> Image.Image:
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 1, 9, 15, 16, EDGE)
    fill_rect(t, 2, 10, 14, 15, MID)
    hline(t, 2, 13, 10, HI)
    hline(t, 2, 13, 14, SHADOW)
    rivet(t, 3, 12)
    rivet(t, 11, 12)
    fill_rect(t, 3, 8, 13, 11, DEEP)
    fill_rect(t, 4, 3, 12, 9, PLANT_D)
    put(t, 5, 2, PLANT_D)
    put(t, 6, 1, PLANT_L)
    put(t, 7, 2, PLANT_L)
    put(t, 8, 1, PLANT_D)
    put(t, 9, 2, PLANT_L)
    put(t, 10, 3, PLANT_L)
    put(t, 5, 4, PLANT_L)
    put(t, 7, 4, PLANT_L)
    put(t, 8, 5, PLANT_L)
    put(t, 10, 5, PLANT_L)
    put(t, 6, 6, PLANT_L)
    put(t, 9, 6, PLANT_L)
    put(t, 4, 7, PLANT_L)
    put(t, 11, 7, PLANT_L)
    put(t, 7, 7, PLANT_L)
    return t


def tile_vine_sparse() -> Image.Image:
    t = new_rgba(16, 16, TRANS)
    stem = [
        (3, 1), (3, 2), (4, 2), (4, 3), (4, 4), (5, 4), (5, 5), (5, 6),
        (6, 6), (6, 7), (7, 8), (7, 9), (8, 9), (8, 10), (8, 11),
        (9, 11), (9, 12), (10, 13), (10, 14),
    ]
    for x, y in stem:
        put(t, x, y, PLANT_D)
        put(t, x + 1, y, PLANT_D)
    for x, y in ((5, 3), (6, 5), (8, 7), (9, 10), (11, 12), (6, 8), (4, 6)):
        put(t, x, y, PLANT_L)
        put(t, x + 1, y, PLANT_L)
    return t


def tile_vine_dense() -> Image.Image:
    t = tile_vine_sparse()
    for x, y in (
        (2, 4), (2, 5), (3, 6), (6, 3), (7, 4), (9, 6), (10, 7),
        (11, 8), (12, 10), (12, 11), (7, 12), (8, 13), (11, 14),
    ):
        put(t, x, y, PLANT_D)
    for x, y in (
        (3, 5), (7, 3), (8, 5), (10, 8), (11, 10), (13, 11),
        (6, 11), (9, 13), (4, 8), (12, 9),
    ):
        put(t, x, y, PLANT_L)
    return t


def tile_window_frame() -> Image.Image:
    t = new_rgba(16, 16, EDGE)
    fill_rect(t, 2, 2, 14, 14, VOID)
    put(t, 4, 4, STAR)
    put(t, 5, 4, STAR)
    put(t, 4, 5, HI)
    put(t, 11, 3, STAR)
    put(t, 6, 10, STAR)
    put(t, 12, 11, STAR)
    put(t, 10, 6, HI)
    put(t, 3, 12, PAPER)
    fill_rect(t, 7, 2, 9, 14, EDGE)
    fill_rect(t, 2, 7, 14, 9, EDGE)
    hline(t, 2, 13, 2, HI)
    vline(t, 2, 2, 13, HI)
    hline(t, 2, 13, 13, SHADOW)
    vline(t, 13, 2, 13, SHADOW)
    rivet(t, 1, 1)
    rivet(t, 13, 1)
    rivet(t, 1, 14)
    rivet(t, 13, 14)
    return t


def tile_starfield() -> Image.Image:
    t = new_rgba(16, 16, VOID)

    def star(x: int, y: int, bright=STAR) -> None:
        put(t, x, y, bright)
        if y > 0:
            put(t, x, y - 1, HI)
        if x + 1 < 16:
            put(t, x + 1, y, GLASS)

    star(2, 3)
    star(8, 2, PAPER)
    star(13, 4)
    star(5, 7)
    star(11, 8, PAPER)
    star(1, 10)
    star(7, 13)
    star(14, 12)
    star(4, 14)
    put(t, 6, 5, GLASS)
    put(t, 10, 11, HI)
    put(t, 15, 6, GLASS)
    put(t, 0, 6, HI)
    return t


def tile_status_strip() -> Image.Image:
    t = new_rgba(16, 16, STEEL)
    hline(t, 0, 15, 0, MID)
    hline(t, 0, 15, 15, SHADOW)
    wells = [(0, PLANT_L, PLANT_D), (5, AMBER, WARM), (11, ALARM, SHADOW)]
    for x0, lit, well in wells:
        fill_rect(t, x0, 3, x0 + 5, 13, EDGE)
        fill_rect(t, x0 + 1, 4, x0 + 4, 12, well)
        fill_rect(t, x0 + 1, 5, x0 + 4, 11, lit)
        put(t, x0 + 1, 5, PAPER)
        put(t, x0 + 2, 6, PAPER)
        put(t, x0 + 1, 10, SHADOW)
    vline(t, 5, 2, 13, DEEP)
    vline(t, 10, 2, 13, DEEP)
    return t


# THE tile atlas index contract. Position in this list IS the atlas index, and
# the name is what every consumer looks a tile up by. Editing this list — adding,
# removing or reordering — is the only supported way to change the contract:
# assets/art/tile_manifest.json is regenerated from it on every run and
# tools/build_cargo_room.gd paints by name off that manifest. Never write a bare
# atlas index anywhere else.
# ---------------------------------------------------------------------------
# Growth Ring B (Chapter 2). Same ark, same palette - hydroponics is a room on
# the ship, not a different art style. Appended to CARGO_TILE_ORDER so existing
# tile indices are untouched.
# ---------------------------------------------------------------------------


def _tray_lip(t: Image.Image) -> None:
    """Shared tray furniture: a steel lip with a dark growing medium behind it."""
    fill_rect(t, 1, 10, 15, 16, EDGE)
    fill_rect(t, 2, 11, 14, 15, MID)
    hline(t, 2, 13, 11, HI)
    hline(t, 2, 13, 14, SHADOW)
    rivet(t, 3, 13)
    rivet(t, 11, 13)
    fill_rect(t, 3, 9, 13, 11, DEEP)


def tile_tray_healthy() -> Image.Image:
    """Bank A as it is supposed to look: structured canopy with gaps you see through."""
    t = new_rgba(16, 16, TRANS)
    _tray_lip(t)
    for x, y in ((4, 8), (7, 8), (10, 8), (5, 6), (8, 6), (11, 6), (6, 4), (9, 4)):
        put(t, x, y, PLANT_D)
        put(t, x, y - 1, PLANT_L)
        put(t, x + 1, y - 1, PLANT_L)
        put(t, x - 1, y - 1, PLANT_D)
    for x, y in ((6, 2), (9, 2), (7, 3)):
        put(t, x, y, PLANT_L)
    return t


def tile_tray_dead() -> Image.Image:
    """Stems still standing, pith gone. No canopy - you can see straight through."""
    t = new_rgba(16, 16, TRANS)
    _tray_lip(t)
    for x in (4, 6, 9, 12):
        vline(t, x, 5, 8, WARM)
        put(t, x, 4, PAPER)
    # two stalks already folded flat
    for x, y in ((7, 8), (8, 8), (9, 8), (10, 7)):
        put(t, x, y, WARM)
    put(t, 11, 8, PAPER)
    return t


def tile_tray_sg2() -> Image.Image:
    """Bank B: solid corner to corner. No flower, no fruit, no gaps."""
    t = new_rgba(16, 16, TRANS)
    _tray_lip(t)
    fill_rect(t, 2, 1, 14, 10, PLANT_D)
    for x, y in ((5, 3), (9, 5), (7, 8)):
        put(t, x, y, PLANT_L)
    return t


def tile_tray_bowed() -> Image.Image:
    """The same stock, pushing its own tray out of true."""
    t = tile_tray_sg2()
    vline(t, 1, 10, 15, SHADOW)
    put(t, 2, 15, SHADOW)
    put(t, 3, 15, SHADOW)
    put(t, 14, 10, HI)
    return t


# Root strands, drawn once and shared by the mat and the front tile. Deliberately
# a lattice rather than a fill: the deck has to stay visible through it, or the
# mat reads as a lawn instead of as something growing over a floor.
_ROOT_STRANDS = (
    (0, 2), (1, 2), (2, 3), (3, 3), (4, 4), (5, 4), (6, 5), (7, 5),
    (8, 4), (9, 4), (10, 5), (11, 6), (12, 6), (13, 7), (14, 7), (15, 7),
    (0, 9), (1, 10), (2, 10), (3, 11), (4, 11), (5, 10), (6, 10), (7, 11),
    (8, 12), (9, 12), (10, 11), (11, 11), (12, 12), (13, 13), (14, 13), (15, 12),
    (2, 6), (2, 7), (2, 8), (6, 7), (6, 8), (6, 9), (10, 7), (10, 8),
    (13, 9), (13, 10), (13, 11), (4, 13), (4, 14), (9, 14), (9, 15), (11, 1),
)
_ROOT_HIGHLIGHTS = ((3, 3), (7, 5), (11, 6), (5, 10), (9, 12), (13, 13))


def _draw_roots(t: Image.Image, x_limit: int = 16) -> None:
    for x, y in _ROOT_STRANDS:
        if x < x_limit:
            put(t, x, y, PLANT_D)
    for x, y in _ROOT_HIGHLIGHTS:
        if x < x_limit:
            put(t, x, y, PLANT_L)


def tile_root_mat() -> Image.Image:
    """Root mat lying over deck plate - the plating still shows through it."""
    t = tile_steel_plain()
    _draw_roots(t)
    return t


def tile_mat_edge() -> Image.Image:
    """The thesis tile. Roots to the left, bare deck to the right, stopping on a
    hard vertical line - no dither, no feathering. Tiled north to south it draws
    the die-off front as a ruled edge across the room. Nothing spreads this
    cleanly by accident."""
    t = tile_steel_plain()
    _draw_roots(t, x_limit=7)
    vline(t, 7, 0, 15, PLANT_D)
    for y in (2, 6, 10, 14):
        put(t, 7, y, PLANT_L)
    return t


def tile_pipe_dosed_h() -> Image.Image:
    """Bank A feed: dosed and dyed, so the solution reads amber through the glass."""
    t = tile_pipe_h()
    hline(t, 0, 15, 7, AMBER)
    hline(t, 0, 15, 8, AMBER)
    return t


def tile_pipe_raw_v() -> Image.Image:
    """Bank B feed: raw reclaim, undyed and cold enough to sweat."""
    t = tile_pipe_v()
    vline(t, 7, 0, 15, CYAN)
    vline(t, 8, 0, 15, DIM_CYAN)
    for y in (2, 7, 12):
        put(t, 12, y, HI)
    return t


def tile_cabinet() -> Image.Image:
    """Sample bay cabinet: heavy gasket frame, one seal light."""
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 1, 1, 15, 16, EDGE)
    fill_rect(t, 2, 2, 14, 15, MID)
    fill_rect(t, 3, 3, 13, 14, STEEL)
    vline(t, 8, 3, 13, EDGE)
    put(t, 11, 5, CYAN)
    put(t, 6, 8, HI)
    put(t, 9, 8, HI)
    hline(t, 3, 12, 13, SHADOW)
    return t


def tile_tag_rack() -> Image.Image:
    """Blank tag stock, hung at chest height."""
    t = new_rgba(16, 16, TRANS)
    for i, top in enumerate((2, 7, 12)):
        fill_rect(t, 3 + i, top, 13 - i, top + 4, PAPER)
        hline(t, 3 + i, 12 - i, top + 1, AMBER)
        hline(t, 3 + i, 12 - i, top + 3, SHADOW)
    return t


def tile_plug_tray() -> Image.Image:
    """Replant plugs. Nothing germinated in any of them."""
    t = new_rgba(16, 16, TRANS)
    _tray_lip(t)
    fill_rect(t, 2, 2, 14, 10, DEEP)
    for row in range(4):
        for col in range(5):
            put(t, 3 + col * 2, 3 + row * 2, WARM)
    return t


# ---------------------------------------------------------------------------
# Genetics holding deck (Chapter 3). Same ark, same palette. Appended to
# CARGO_TILE_ORDER so every existing tile index is untouched.
# ---------------------------------------------------------------------------


def tile_contain_glass() -> Image.Image:
    """Containment glazing: thick, wired, and you can see through it."""
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 0, 0, 16, 16, GLASS)
    vline(t, 0, 0, 15, EDGE)
    vline(t, 15, 0, 15, EDGE)
    # embedded safety mesh
    for x in range(2, 15, 4):
        vline(t, x, 0, 15, MID)
    for y in range(2, 15, 4):
        hline(t, 0, 15, y, MID)
    # a single specular streak so it reads as glass rather than a grate
    for i in range(6):
        put(t, 3 + i, 11 - i, HI)
    return t


def tile_pen_floor() -> Image.Image:
    """Pen substrate: bedding laid in rows, walked flat, not changed often.

    The first version was a flat sheet of WARM, and a block of cells became the
    brightest area in the game - for a floor. This one sits near the ship's own
    darkness with a warm cast and carries grain, so a wall of them reads as a
    surface rather than as one painted rectangle.
    """
    t = new_rgba(16, 16, SUB)
    # Bedding laid across the pen, broken where it has been walked through.
    for y, gaps in ((2, (5, 6, 11)), (7, (0, 1, 9)), (12, (3, 12, 13))):
        for x in range(16):
            if x not in gaps:
                put(t, x, y, SHADOW)
    for x, y in ((1, 4), (6, 3), (10, 5), (14, 4), (3, 9), (8, 10), (12, 9),
                 (2, 14), (7, 15), (11, 14), (15, 13)):
        put(t, x, y, DEEP)
    # A few pale stalks, and the bio tint the trays and the pens share.
    for x, y in ((4, 6), (13, 1), (9, 13)):
        put(t, x, y, WARM)
    for x, y in ((6, 8), (12, 11)):
        put(t, x, y, BIO)
    return t


def tile_monitor_bank() -> Image.Image:
    """Feed monitors. Most of them are showing something."""
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 0, 1, 16, 15, EDGE)
    for col in (1, 9):
        fill_rect(t, col, 2, col + 6, 8, DEEP)
        fill_rect(t, col, 9, col + 6, 14, DEEP)
    for col in (1, 9):
        for row in (3, 5, 7):
            hline(t, col + 1, col + 4, row, CYAN)
        for row in (10, 12):
            hline(t, col + 1, col + 4, row, DIM_CYAN)
    # one panel dark, because one camera is always looking at a wall
    fill_rect(t, 9, 9, 15, 14, DEEP)
    return t


def tile_locker() -> Image.Image:
    """Numbered PPE lockers, louvred."""
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 0, 0, 16, 16, MID)
    vline(t, 0, 0, 15, EDGE)
    vline(t, 7, 0, 15, EDGE)
    vline(t, 15, 0, 15, EDGE)
    for y in range(3, 13, 3):
        hline(t, 1, 6, y, SHADOW)
        hline(t, 8, 14, y, SHADOW)
    put(t, 5, 8, HI)
    put(t, 12, 8, HI)
    put(t, 2, 1, PAPER)
    put(t, 9, 1, PAPER)
    return t


def tile_wash_grate() -> Image.Image:
    """The wash pit floor. One pit, one drain, whatever stands over it."""
    t = new_rgba(16, 16, TRANS)
    fill_rect(t, 0, 0, 16, 16, SHADOW)
    for x in range(1, 16, 3):
        vline(t, x, 0, 15, EDGE)
    for y in range(1, 16, 3):
        hline(t, 0, 15, y, MID)
    for x in range(2, 16, 6):
        for y in range(2, 16, 6):
            put(t, x, y, DEEP)
    return t


def tile_muster_plate() -> Image.Image:
    """A flush load plate with worn footprints painted on it. It is a weighing
    plate, and it is under the handling rail."""
    t = tile_steel_plain()
    fill_rect(t, 2, 2, 14, 14, MID)
    vline(t, 2, 2, 13, EDGE)
    vline(t, 13, 2, 13, EDGE)
    hline(t, 2, 13, 2, EDGE)
    hline(t, 2, 13, 13, EDGE)
    for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)):
        put(t, x, y, HI)
    # two worn footprints, side by side
    for ox in (4, 9):
        fill_rect(t, ox, 6, ox + 3, 10, HI)
        put(t, ox, 6, MID)
        put(t, ox + 2, 6, MID)
    return t



# ---------------------------------------------------------------------------
# Supply and sleep wing (Chapter 4). No new colours: this is the part of the
# ship that is kept clean because most of the people aboard are lying in it, and
# that reads through composition - rows, lids, counted stacks - not through a
# different paint. Appended to CARGO_TILE_ORDER so every existing index holds.
# ---------------------------------------------------------------------------


def _wing_plate(t: Image.Image) -> None:
    """The plating the whole wing is laid on: the ship's steel, swept."""
    fill_rect(t, 0, 0, 15, 15, STEEL)
    hline(t, 0, 15, 0, EDGE)
    vline(t, 0, 0, 15, EDGE)
    put(t, 15, 15, SHADOW)


def tile_cold_floor() -> Image.Image:
    """Sleep-wing decking. Quieter than the cargo floor, and kept that way."""
    t = new_rgba(16, 16)
    _wing_plate(t)
    for x, y in ((4, 4), (11, 6), (6, 11), (13, 12)):
        put(t, x, y, SHADOW)
    rivet(t, 3, 3)
    rivet(t, 12, 12)
    return t


def tile_berth_closed() -> Image.Image:
    """An occupied berth end-on: a lid, a window frosted from the inside, and
    one indicator that nobody awake is there to watch."""
    t = new_rgba(16, 16)
    _wing_plate(t)
    fill_rect(t, 1, 2, 14, 13, MID)
    hline(t, 1, 14, 2, HI)
    hline(t, 1, 14, 13, DEEP)
    vline(t, 1, 2, 13, HI)
    vline(t, 14, 2, 13, DEEP)
    fill_rect(t, 4, 5, 11, 9, GLASS)
    hline(t, 4, 11, 5, STAR)
    put(t, 5, 7, STAR)
    put(t, 9, 8, STAR)
    put(t, 12, 11, DIM_CYAN)
    return t


def tile_berth_open() -> Image.Image:
    """An empty berth, lid folded back. The inside is bare and unlit."""
    t = new_rgba(16, 16)
    _wing_plate(t)
    fill_rect(t, 1, 2, 14, 13, MID)
    hline(t, 1, 14, 2, HI)
    fill_rect(t, 3, 4, 12, 11, DEEP)
    hline(t, 3, 12, 4, SHADOW)
    vline(t, 14, 3, 12, HI)
    vline(t, 13, 3, 12, EDGE)
    put(t, 12, 11, SHADOW)
    return t


def tile_berth_frosted() -> Image.Image:
    """A berth iced over. You cannot see who is in it, and that is the point."""
    t = new_rgba(16, 16)
    _wing_plate(t)
    fill_rect(t, 1, 2, 14, 13, MID)
    hline(t, 1, 14, 2, HI)
    hline(t, 1, 14, 13, DEEP)
    fill_rect(t, 4, 5, 11, 9, STAR)
    for x, y in ((5, 6), (7, 5), (9, 7), (10, 6), (6, 8), (8, 9)):
        put(t, x, y, GLASS)
    put(t, 12, 11, SHADOW)
    return t


def tile_ration_stack() -> Image.Image:
    """Ration cases stacked to a printed count, which anyone can check."""
    t = new_rgba(16, 16)
    _wing_plate(t)
    for top in (2, 7, 12):
        fill_rect(t, 2, top, 13, min(15, top + 3), MID)
        hline(t, 2, 13, top, HI)
        if top + 3 <= 15:
            hline(t, 2, 13, top + 3, DEEP)
        hline(t, 4, 7, top + 1, PAPER)
    vline(t, 2, 2, 15, SHADOW)
    return t


def tile_supply_shelf() -> Image.Image:
    """Open shelving. What is on it is countable, which is the whole point."""
    t = new_rgba(16, 16)
    _wing_plate(t)
    for y in (3, 8, 13):
        hline(t, 0, 15, y, HI)
        hline(t, 0, 15, y + 1, SHADOW)
    for x0 in (1, 6, 11):
        fill_rect(t, x0, 4, x0 + 3, 7, SUIT)
        put(t, x0 + 1, 5, PAPER)
    for x0 in (2, 9):
        fill_rect(t, x0, 9, x0 + 3, 12, SUIT)
        put(t, x0 + 1, 10, PAPER)
    return t


def tile_manifest_board() -> Image.Image:
    """A wall board of printed sheets, the newest pinned over the last."""
    t = new_rgba(16, 16)
    _wing_plate(t)
    fill_rect(t, 1, 1, 14, 14, SUIT)
    hline(t, 1, 14, 1, EDGE)
    for x0, y0 in ((2, 3), (6, 2), (10, 4)):
        fill_rect(t, x0, y0, x0 + 4, min(15, y0 + 8), PAPER)
        for y in range(y0 + 2, min(15, y0 + 8), 2):
            hline(t, x0 + 1, x0 + 3, y, MID)
    put(t, 4, 3, ALARM)
    return t


CARGO_TILE_ORDER = [
    ("FLOOR", tile_steel_plain),
    ("SEAM_H", tile_seam_h),
    ("SEAM_V", tile_seam_v),
    ("HAZ_H", tile_hazard_h),
    ("HAZ_V", tile_hazard_v),
    ("WALL_N", tile_wall_n),
    ("WALL_S", tile_wall_s),
    ("WALL_W", tile_wall_w),
    ("WALL_E", tile_wall_e),
    ("INNER", tile_inner_corner),
    ("OUTER", tile_outer_corner),
    ("RAIL_H", tile_rail_h),
    ("RAIL_V", tile_rail_v),
    ("BULK_C", tile_bulkhead_closed),
    ("BULK_O", tile_bulkhead_open),
    ("TERM_BASE", tile_terminal_base),
    ("TERM_SCR", tile_terminal_screen),
    ("CRATE", tile_crate),
    ("BIO6", tile_bio6),
    ("PIPE_H", tile_pipe_h),
    ("PIPE_V", tile_pipe_v),
    ("PIPE_EL", tile_pipe_elbow),
    ("VENT_A", tile_vent_a),
    ("VENT_B", tile_vent_b),
    ("PLANTER", tile_planter),
    ("VINE_S", tile_vine_sparse),
    ("VINE_D", tile_vine_dense),
    ("WINDOW", tile_window_frame),
    ("STAR", tile_starfield),
    ("STATUS", tile_status_strip),
    # Filler variants reusing existing art so the atlas row is not left half
    # empty. Named, so nothing downstream needs to know they are duplicates.
    ("FLOOR_ALT", tile_steel_plain),
    ("CRATE_ALT", tile_crate),
    ("PIPE_H_ALT", tile_pipe_h),
    # Growth Ring B (Chapter 2)
    ("TRAY_HEALTHY", tile_tray_healthy),
    ("TRAY_DEAD", tile_tray_dead),
    ("TRAY_SG2", tile_tray_sg2),
    ("TRAY_BOWED", tile_tray_bowed),
    ("ROOT_MAT", tile_root_mat),
    ("MAT_EDGE", tile_mat_edge),
    ("PIPE_DOSED_H", tile_pipe_dosed_h),
    ("PIPE_RAW_V", tile_pipe_raw_v),
    ("CABINET", tile_cabinet),
    ("TAG_RACK", tile_tag_rack),
    ("PLUG_TRAY", tile_plug_tray),
    # Genetics holding deck (Chapter 3)
    ("CONTAIN_GLASS", tile_contain_glass),
    ("PEN_FLOOR", tile_pen_floor),
    ("MONITOR_BANK", tile_monitor_bank),
    ("LOCKER", tile_locker),
    ("WASH_GRATE", tile_wash_grate),
    ("MUSTER_PLATE", tile_muster_plate),
    # Supply and sleep wing (Chapter 4)
    ("COLD_FLOOR", tile_cold_floor),
    ("BERTH_CLOSED", tile_berth_closed),
    ("BERTH_OPEN", tile_berth_open),
    ("BERTH_FROST", tile_berth_frosted),
    ("RATION_STACK", tile_ration_stack),
    ("SUPPLY_SHELF", tile_supply_shelf),
    ("MANIFEST_BOARD", tile_manifest_board),
]


def write_tile_manifest() -> dict:
    """Emit assets/art/tile_manifest.json — the machine-readable tile contract.

    Tile keys are sorted alphabetically, so inserting a tile into
    CARGO_TILE_ORDER changes index values but never reshuffles lines. Written
    with LF endings to match .gitattributes.
    """
    tiles = {}
    for index, (name, _fn) in enumerate(CARGO_TILE_ORDER):
        col, row = atlas_coords(index)
        tiles[name] = {
            "index": index,
            "atlas_x": col,
            "atlas_y": row,
            "px_x": col * TILE_PX,
            "px_y": row * TILE_PX,
        }
    manifest = {
        "_comment": (
            "GENERATED by tools/generate_prototype_art.py - do not edit by hand. "
            "Change CARGO_TILE_ORDER in that script and re-run it."
        ),
        "texture": "res://assets/art/cargo_tiles.png",
        "tile_size": TILE_PX,
        "atlas_columns": ATLAS_COLUMNS,
        "atlas_rows": ATLAS_ROWS,
        "tile_count": len(CARGO_TILE_ORDER),
        "tiles": dict(sorted(tiles.items())),
    }
    with open(ART / TILE_MANIFEST, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(manifest, fh, indent=2)
        fh.write("\n")
    return manifest



def build_creature() -> None:
    """DV-4, the one engineered animal the game shows directly. Two frames at
    16x24 to match the character sheets, seen in profile through the cell glass:
    barrel-bodied because most of it is fermentation gut, head carried low and
    forward, a long working lip that never stops. Deliberately not frightening -
    it is a working animal, and that is the problem."""
    sheet = new_rgba(32, 24, TRANS)

    def frame(ox: int, lip: int, foot: int) -> None:
        # low barrel body, wider than it is tall
        fill_rect(sheet, ox + 4, 9, ox + 15, 17, EDGE)
        fill_rect(sheet, ox + 5, 10, ox + 14, 16, HI)
        hline(sheet, ox + 5, ox + 13, 10, EDGE)
        hline(sheet, ox + 5, ox + 13, 16, SHADOW)
        # neck dropping forward, then the flat grinding head carried low
        fill_rect(sheet, ox + 2, 12, ox + 5, 16, EDGE)
        fill_rect(sheet, ox + 0, 14, ox + 4, 19, EDGE)
        fill_rect(sheet, ox + 1, 15, ox + 3, 18, HI)
        # the working lip - the only part that moves between frames
        hline(sheet, ox + 0, ox + 2, 18 + lip, PAPER)
        # one small recessed eye, the flat grey-yellow every MV card holder has
        put(sheet, ox + 2, 15, BIO)
        # four short legs, one shifted so it reads as standing rather than placed
        for index, lx in enumerate((ox + 5, ox + 8, ox + 11, ox + 14)):
            top = 17 + (1 if index == foot else 0)
            vline(sheet, lx, top, 22, EDGE)
            put(sheet, lx, 22, SHADOW)
        # clipped-on harness, standard issue, the same part as the crew lockers
        hline(sheet, ox + 6, ox + 13, 12, AMBER)
        put(sheet, ox + 10, 12, PAPER)

    frame(0, 0, 1)
    frame(16, 1, 2)
    sheet.save(ART / "creature.png")

def build_cargo_tiles() -> None:
    names = [name for name, _ in CARGO_TILE_ORDER]
    assert len(names) == len(set(names)), "duplicate tile name in CARGO_TILE_ORDER"
    assert len(CARGO_TILE_ORDER) >= 30, "cargo atlas needs at least 30 tiles"
    assert len(CARGO_TILE_ORDER) <= ATLAS_COLUMNS * ATLAS_ROWS, "more tiles than atlas cells"

    atlas = new_rgba(ATLAS_COLUMNS * TILE_PX, ATLAS_ROWS * TILE_PX, VOID)
    for index, (_name, fn) in enumerate(CARGO_TILE_ORDER):
        paste_tile(atlas, fn(), index)
    atlas.save(ART / "cargo_tiles.png")
    write_tile_manifest()


PLAYER = {
    "skin": (190, 136, 104, 255), "skin_lo": (150, 102, 78, 255),
    "hair": (48, 36, 32, 255), "hair_lo": (78, 60, 50, 255),
    "body": (48, 60, 78, 255), "body_hi": (74, 90, 112, 255), "body_lo": (32, 40, 54, 255),
    "legs": (38, 42, 54, 255), "legs_lo": (27, 30, 40, 255), "boots": (18, 20, 26, 255),
    "band": (242, 170, 60, 255), "band_lo": (184, 120, 42, 255),
    "lamp": (120, 226, 238, 255), "core": (236, 255, 255, 255),
    "rim": (226, 158, 76, 255), "eye": (22, 22, 28, 255),
}


def draw_worker_frame(facing: str, frame: str, phase: int) -> Image.Image:
    """16x24 night-shift auditor, drawn in the cast's hand (build_cast): a
    person first - short dark hair, a face, shoulders - in a slate work
    jacket. Amber reflective bands high on the arms (and across the back) are
    the player's colour, the one the eye finds on any floor; the cyan chest
    lamp is the cover art's light, and the room's lighting follows it.

    Until 2026-09-23 this was a full helmet over a banded suit: at the new
    close camera it read as a striped bollard, not a person."""
    p = PLAYER
    if facing == "W":
        return draw_worker_frame("E", frame, phase).transpose(Image.FLIP_LEFT_RIGHT)
    img = new_rgba(16, 24, TRANS)
    walk = frame == "walk"
    # Passing frames of the stride and the second idle frame dip a pixel.
    b = 1 if (walk and phase in (1, 3)) or (not walk and phase == 1) else 0
    front, back, side = facing == "S", facing == "N", facing == "E"

    # Legs and boots.
    if side:
        spread = [2, 0, -2, 0][phase] if walk else 0
        back_x, front_x = 6 - spread, 7 + spread
        fill_rect(img, back_x, 18, back_x + 3, 23, p["legs_lo"])
        hline(img, back_x, back_x + 2, 23, p["boots"])
        fill_rect(img, front_x, 18, front_x + 3, 23, p["legs"])
        hline(img, front_x, front_x + 3, 23, p["boots"])
    else:
        lift = [1, 0, -1, 0][phase] if walk else 0
        left_end = 23 - (1 if lift > 0 else 0)
        right_end = 23 - (1 if lift < 0 else 0)
        fill_rect(img, 5, 18, 8, left_end, p["legs"])
        fill_rect(img, 8, 18, 11, right_end, p["legs_lo"])
        vline(img, 8, 18, min(left_end, right_end) - 1, p["boots"])  # the gap between the legs
        hline(img, 5, 7, left_end, p["boots"])
        hline(img, 8, 10, right_end, p["boots"])

    # Torso: the jacket in two tones, a lit edge, a belt.
    fill_rect(img, 4, 9 + b, 12, 18 + b, p["body"])
    fill_rect(img, 9, 10 + b, 12, 18 + b, p["body_lo"])
    vline(img, 4, 10 + b, 17 + b, p["body_hi"])
    hline(img, 4, 11, 17 + b, p["legs_lo"])
    if front:
        vline(img, 8, 11 + b, 16 + b, p["body_lo"])          # zip
        fill_rect(img, 6, 9 + b, 11, 10 + b, p["body_hi"])    # collar
        put(img, 10, 12 + b, p["lamp"])                       # chest lamp
        put(img, 10, 13 + b, p["lamp"])
        put(img, 11, 12 + b, p["core"])
    elif back:
        hline(img, 4, 11, 13 + b, p["band"])                  # reflective back band
        hline(img, 9, 11, 13 + b, p["band_lo"])
    else:
        put(img, 11, 12 + b, p["lamp"])
        put(img, 11, 13 + b, p["core"])

    # Arms, amber bands high on each, swinging against the stride.
    swing = [1, 0, -1, 0][phase] if walk else 0
    if side:
        ax = 7 - swing
        fill_rect(img, ax, 10 + b, ax + 2, 17 + b, p["body_lo"])
        hline(img, ax, ax + 1, 11 + b, p["band"])
        put(img, ax, 17 + b, p["skin"])
        put(img, ax + 1, 17 + b, p["skin_lo"])
        vline(img, 12, 11 + b, 16 + b, p["rim"])
    else:
        fill_rect(img, 2, 10 + b + swing, 4, 17 + b + swing, p["body"])
        fill_rect(img, 12, 10 + b - swing, 14, 17 + b - swing, p["body_lo"])
        hline(img, 2, 3, 11 + b + swing, p["band"])
        hline(img, 12, 13, 11 + b - swing, p["band_lo"])
        put(img, 2, 17 + b + swing, p["skin"])
        put(img, 3, 17 + b + swing, p["skin"])
        put(img, 12, 17 + b - swing, p["skin_lo"])
        put(img, 13, 17 + b - swing, p["skin_lo"])
        vline(img, 1, 11 + b + swing, 16 + b + swing, p["rim"])

    # Head, a short crop, the face.
    hx = 5 if not side else 6
    fill_rect(img, hx, 3 + b, hx + 6, 9 + b, p["skin"])
    vline(img, hx + 5, 4 + b, 8 + b, p["skin_lo"])
    hline(img, hx + 1, hx + 4, 8 + b, p["skin_lo"])
    fill_rect(img, hx - 1, 1 + b, hx + 7, 4 + b, p["hair"])
    hline(img, hx, hx + 5, 0 + b, p["hair"])
    put(img, hx + 6, 2 + b, p["hair_lo"])
    put(img, hx + 1, 1 + b, p["hair_lo"])
    if back:
        fill_rect(img, hx - 1, 1 + b, hx + 7, 8 + b, p["hair"])
        hline(img, hx, hx + 5, 8 + b, p["skin_lo"])              # nape
        put(img, hx + 5, 3 + b, p["hair_lo"])
    elif front:
        put(img, hx - 1, 4 + b, p["hair"])
        put(img, hx + 6, 4 + b, p["hair"])
        put(img, hx + 1, 5 + b, p["eye"])
        put(img, hx + 4, 5 + b, p["eye"])
        put(img, hx + 2, 7 + b, p["skin_lo"])
    else:
        fill_rect(img, hx - 1, 1 + b, hx + 2, 7 + b, p["hair"])  # back of the head
        put(img, hx + 4, 5 + b, p["eye"])
        put(img, hx + 6, 6 + b, p["skin"])                       # nose
    return img


def build_worker() -> None:
    sheet = new_rgba(96, 96, TRANS)
    dirs = ["S", "E", "N", "W"]
    for row, facing in enumerate(dirs):
        frames = [("idle", 0), ("idle", 1), ("walk", 0), ("walk", 1), ("walk", 2), ("walk", 3)]
        for col, (kind, phase) in enumerate(frames):
            sheet.paste(draw_worker_frame(facing, kind, phase), (col * 16, row * 24))
    sheet.save(ART / "worker.png")


def draw_mara_frame(facing: str, phase: int, guarded: bool = False) -> Image.Image:
    """Coat + hairline silhouette; guarded south keeps crossed arms."""
    img = new_rgba(16, 24, TRANS)
    bob = 1 if phase == 1 else 0
    body = ALARM if guarded else EDGE
    lining = SUIT if guarded else MID
    accent = AMBER if guarded else CYAN
    # Long coat: wider than worker, flared hem
    fill_rect(img, 4, 8 + bob, 12, 19 + bob, body)
    fill_rect(img, 5, 9 + bob, 11, 18 + bob, lining)
    put(img, 3, 17 + bob, body)
    put(img, 12, 17 + bob, body)
    put(img, 3, 18 + bob, body)
    put(img, 12, 18 + bob, body)
    put(img, 5, 8 + bob, PAPER if not guarded else HI)
    put(img, 10, 8 + bob, PAPER if not guarded else HI)
    put(img, 6, 11 + bob, accent)
    put(img, 6, 12 + bob, accent)
    # Head
    fill_rect(img, 6, 3 + bob, 10, 8 + bob, WARM)
    # Hairline (not a helmet): bangs + side locks
    fill_rect(img, 5, 2 + bob, 11, 5 + bob, PAPER)
    if facing == "S":
        hline(img, 6, 9, 3 + bob, PAPER)
        put(img, 5, 5 + bob, PAPER)
        put(img, 10, 5 + bob, PAPER)
        put(img, 5, 6 + bob, PAPER)
        put(img, 10, 6 + bob, PAPER)
        put(img, 7, 5 + bob, VOID)
        put(img, 8, 5 + bob, VOID)
        if guarded:
            fill_rect(img, 2, 10 + bob, 14, 14 + bob, body)
            hline(img, 3, 12, 11 + bob, lining)
            put(img, 3, 12 + bob, WARM)
            put(img, 12, 12 + bob, WARM)
    elif facing == "N":
        fill_rect(img, 5, 2 + bob, 11, 7 + bob, PAPER)
        put(img, 4, 5 + bob, PAPER)
        put(img, 11, 5 + bob, PAPER)
        put(img, 4, 6 + bob, PAPER)
        put(img, 11, 6 + bob, PAPER)
    elif facing == "E":
        fill_rect(img, 10, 9 + bob, 14, 16 + bob, body)
        put(img, 4, 4 + bob, PAPER)
        put(img, 4, 5 + bob, PAPER)
        put(img, 9, 5 + bob, VOID)
    else:
        fill_rect(img, 2, 9 + bob, 6, 16 + bob, body)
        put(img, 11, 4 + bob, PAPER)
        put(img, 11, 5 + bob, PAPER)
        put(img, 6, 5 + bob, VOID)
    fill_rect(img, 6, 19 + bob, 8, 23, SUIT)
    fill_rect(img, 9, 19 + bob, 11, 23, SUIT)
    return img


def build_mara() -> None:
    # 80x72 = 5 cols x 3 rows of 16x24
    sheet = new_rgba(80, 72, TRANS)
    # row0: N idle0/1, E idle0/1, S idle0
    sheet.paste(draw_mara_frame("N", 0), (0, 0))
    sheet.paste(draw_mara_frame("N", 1), (16, 0))
    sheet.paste(draw_mara_frame("E", 0), (32, 0))
    sheet.paste(draw_mara_frame("E", 1), (48, 0))
    sheet.paste(draw_mara_frame("S", 0), (64, 0))
    # row1: S idle1, W idle0/1, guarded S 0/1
    sheet.paste(draw_mara_frame("S", 1), (0, 24))
    sheet.paste(draw_mara_frame("W", 0), (16, 24))
    sheet.paste(draw_mara_frame("W", 1), (32, 24))
    sheet.paste(draw_mara_frame("S", 0, guarded=True), (48, 24))
    sheet.paste(draw_mara_frame("S", 1, guarded=True), (64, 24))
    # row2 unused (transparent) — dimensions fixed at 80x72
    sheet.save(ART / "mara.png")


def draw_crowd_figure(phase: int, variant: int) -> Image.Image:
    """12x20 silhouette; two-phase walk; light heads read behind glass."""
    img = new_rgba(12, 20, TRANS)
    tone = [SUIT, EDGE, MID][variant % 3]
    head = [HI, PAPER, STAR][variant % 3]
    bob = 1 if phase else 0
    kind = variant % 3
    if kind == 0:
        fill_rect(img, 4, 1 + bob, 8, 5 + bob, head)
        put(img, 3, 2 + bob, head)
        put(img, 8, 2 + bob, head)
    elif kind == 1:
        fill_rect(img, 3, 1 + bob, 9, 5 + bob, head)
        hline(img, 3, 8, 1 + bob, EDGE)
    else:
        fill_rect(img, 4, 2 + bob, 8, 5 + bob, head)
        put(img, 3, 1 + bob, head)
        put(img, 7, 1 + bob, head)
        put(img, 8, 2 + bob, head)
    fill_rect(img, 2, 5 + bob, 10, 13 + bob, tone)
    if phase == 0:
        vline(img, 1, 6 + bob, 11 + bob, tone)
        vline(img, 10, 7 + bob, 10 + bob, tone)
        fill_rect(img, 3, 13 + bob, 5, 19, SHADOW)
        fill_rect(img, 7, 13 + bob, 9, 19, SHADOW)
    else:
        vline(img, 1, 7 + bob, 10 + bob, tone)
        vline(img, 10, 6 + bob, 11 + bob, tone)
        fill_rect(img, 4, 13 + bob, 6, 18, SHADOW)
        fill_rect(img, 6, 14 + bob, 8, 19, SHADOW)
    return img


def build_crowd() -> None:
    strip = new_rgba(72, 20, TRANS)
    for i in range(3):
        strip.paste(draw_crowd_figure(0, i), (i * 24, 0))
        strip.paste(draw_crowd_figure(1, i), (i * 24 + 12, 0))
    strip.save(ART / "crowd_strip.png")


def _px_font_5x7() -> dict[str, list[str]]:
    # Minimal readable 5x7 glyphs for surveillance labels (LANE-2, BIO-6, BOUND, MARA, timestamp)
    return {
        "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
        "3": ["01110", "10001", "00001", "00110", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["01110", "10000", "11110", "10001", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
        ":": ["00000", "00100", "00100", "00000", "00100", "00100", "00000"],
        "-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
        "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
        "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
        "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
        "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
        "I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
        "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
        "M": ["10001", "11011", "10101", "10001", "10001", "10001", "10001"],
        "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
        "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
        "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
        "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
        "G": ["01110", "10001", "10000", "10111", "10001", "10001", "01110"],
        "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
        "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
        "X": ["10001", "01010", "00100", "00100", "00100", "01010", "10001"],
        " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
    }


def blit_text(img: Image.Image, text: str, ox: int, oy: int, color) -> None:
    font = _px_font_5x7()
    x = ox
    for ch in text:
        glyph = font[ch]
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, oy + gy, color)
        x += 6


def build_surveillance() -> None:
    # Monochrome blue-gray still 320x180
    img = new_rgba(320, 180, (0x12, 0x18, 0x22, 255))
    draw = ImageDraw.Draw(img)
    # scan / frame
    draw.rectangle([4, 4, 315, 175], outline=(0x3A, 0x4A, 0x5C, 255))
    draw.rectangle([8, 8, 311, 160], outline=(0x2E, 0x3A, 0x4A, 255))
    # lanes
    lane_y = [40, 80, 120]
    for y in lane_y:
        draw.line([(20, y), (300, y)], fill=(0x46, 0x54, 0x66, 255))
    blit_text(img, "LANE-2", 24, 64, (0x6B, 0x7A, 0x8C, 255))
    # BIO-6 container on lane 2
    draw.rectangle([140, 68, 190, 92], fill=(0x6B, 0x7A, 0x8C, 255), outline=(0xC8, 0xD0, 0xD8, 255))
    blit_text(img, "BIO-6", 148, 74, (0x12, 0x15, 0x1C, 255))
    # boundary line
    draw.line([(220, 20), (220, 150)], fill=(0xC8, 0xD0, 0xD8, 255))
    blit_text(img, "BOUND", 226, 24, (0x6B, 0x7A, 0x8C, 255))
    # Mara silhouette outside boundary (right side)
    draw.rectangle([250, 70, 262, 100], fill=(0x46, 0x54, 0x66, 255))
    draw.rectangle([252, 60, 260, 70], fill=(0x6B, 0x7A, 0x8C, 255))
    blit_text(img, "MARA", 246, 104, (0x6B, 0x7A, 0x8C, 255))
    # timestamp readable as pixels
    blit_text(img, "23:14:02", 220, 164, (0xC8, 0xD0, 0xD8, 255))
    # subtle noise dots (monochrome)
    for x, y in [(30, 30), (60, 50), (90, 35), (200, 45), (280, 55), (100, 140)]:
        put(img, x, y, (0x3A, 0x4A, 0x5C, 255))
    img.save(ART / "surveillance.png")


def _glyph_row(ch: str) -> list[str]:
    # Compact 3x5 for signs — complete enough that blit never falls back
    g = {
        "A": ["010", "101", "111", "101", "101"],
        "B": ["110", "101", "110", "101", "110"],
        "C": ["011", "100", "100", "100", "011"],
        "D": ["110", "101", "101", "101", "110"],
        "E": ["111", "100", "110", "100", "111"],
        "F": ["111", "100", "110", "100", "100"],
        "G": ["011", "100", "101", "101", "011"],
        "H": ["101", "101", "111", "101", "101"],
        "I": ["111", "010", "010", "010", "111"],
        "J": ["001", "001", "001", "101", "010"],
        "K": ["101", "101", "110", "101", "101"],
        "L": ["100", "100", "100", "100", "111"],
        "M": ["101", "111", "101", "101", "101"],
        "N": ["110", "101", "101", "101", "101"],
        "O": ["010", "101", "101", "101", "010"],
        "P": ["110", "101", "110", "100", "100"],
        "Q": ["010", "101", "101", "111", "001"],
        "R": ["110", "101", "110", "101", "101"],
        "S": ["011", "100", "010", "001", "110"],
        "T": ["111", "010", "010", "010", "010"],
        "U": ["101", "101", "101", "101", "010"],
        "V": ["101", "101", "101", "101", "010"],
        "W": ["101", "101", "101", "111", "101"],
        "X": ["101", "101", "010", "101", "101"],
        "Y": ["101", "101", "010", "010", "010"],
        "Z": ["111", "001", "010", "100", "111"],
        "-": ["000", "000", "111", "000", "000"],
        " ": ["000", "000", "000", "000", "000"],
        "0": ["111", "101", "101", "101", "111"],
        "1": ["010", "110", "010", "010", "111"],
        "2": ["111", "001", "010", "100", "111"],
        "3": ["111", "001", "011", "001", "111"],
        "4": ["101", "101", "111", "001", "001"],
        "5": ["111", "100", "111", "001", "110"],
        "6": ["011", "100", "111", "101", "011"],
        "7": ["111", "001", "010", "010", "010"],
        "8": ["111", "101", "111", "101", "111"],
        "9": ["111", "101", "111", "001", "110"],
    }
    return g[ch]


def blit_sign(img: Image.Image, text: str, ox: int, oy: int, color) -> None:
    x = ox
    for ch in text:
        glyph = _glyph_row(ch)
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, oy + gy, color)
        x += 4


def backlit_sign(img: Image.Image, x0: int, x1: int, text: str, tx: int, color) -> None:
    """A wall sign that is a light: black outline, bevelled frame, a dark
    well and the lettering lit from behind - a glow line bleeding under the
    top of the frame, two screws. x1 is exclusive; rows 4..27 as before."""
    y0, y1 = 4, 28
    fill_rect(img, x0, y0, x1, y1, VOID)
    fill_rect(img, x0 + 1, y0 + 1, x1 - 1, y1 - 1, MID)
    hline(img, x0 + 1, x1 - 2, y0 + 1, HI)
    vline(img, x0 + 1, y0 + 1, y1 - 2, HI)
    fill_rect(img, x0 + 3, y0 + 3, x1 - 3, y1 - 3, DEEP)
    glow = (color[0] // 3, color[1] // 3, color[2] // 3, 255)
    hline(img, x0 + 3, x1 - 4, y0 + 3, glow)
    put(img, x0 + 2, y0 + 2, VOID)
    put(img, x1 - 3, y0 + 2, VOID)
    blit_sign(img, text, tx, 13, color)


def stencil_sign(img: Image.Image, x0: int, x1: int, text: str, tx: int, color) -> None:
    """A bay name painted on the deck: stencilled letters inside a painted
    frame, transparent between, so the floor shows through and people walk
    over it rather than behind it."""
    y0, y1 = 6, 26
    worn = (color[0] * 3 // 4, color[1] * 3 // 4, color[2] * 3 // 4, 220)
    for x in range(x0, x1):
        if x % 7 != 3:  # the stencil's bridges break the painted line
            put(img, x, y0, worn)
            put(img, x, y1 - 1, worn)
    for y in range(y0, y1):
        if y % 7 != 3:
            put(img, x0, y, worn)
            put(img, x1 - 1, y, worn)
    blit_sign(img, text, tx, 13, (color[0], color[1], color[2], 230))


def build_signs() -> None:
    # Transparent between signs: each one is its own shape, not a steel slab.
    img = new_rgba(256, 32, TRANS)
    stencil_sign(img, 2, 54, "CARGO C", 6, AMBER)
    backlit_sign(img, 58, 118, "SEAL C-17", 64, CYAN)
    backlit_sign(img, 122, 162, "AUDIT", 128, AMBER)
    backlit_sign(img, 166, 198, "EXIT", 172, ALARM)
    # terminal glyph: bezel + screen + stand
    fill_rect(img, 204, 6, 218, 20, EDGE)
    fill_rect(img, 206, 8, 216, 16, VOID)
    hline(img, 207, 214, 10, CYAN)
    hline(img, 207, 211, 12, CYAN)
    put(img, 207, 14, CYAN)
    fill_rect(img, 209, 20, 213, 23, MID)
    hline(img, 206, 215, 23, EDGE)
    # camera glyph: body + lens + rec LED
    fill_rect(img, 220, 10, 232, 22, EDGE)
    fill_rect(img, 221, 11, 231, 21, MID)
    fill_rect(img, 223, 13, 229, 19, HI)
    fill_rect(img, 224, 14, 228, 18, VOID)
    put(img, 226, 16, GLASS)
    put(img, 221, 12, ALARM)
    fill_rect(img, 231, 13, 234, 19, SUIT)
    # warning triangle + bang
    cx = 240
    for row in range(9):
        half = (row + 1) // 2
        for x in range(cx - half, cx + half + 1):
            put(img, x, 8 + row, AMBER)
    put(img, cx, 11, VOID)
    put(img, cx, 12, VOID)
    put(img, cx, 13, VOID)
    put(img, cx, 15, VOID)
    # leaf / air glyph: pointed leaf + air ticks
    for x, y in (
        (249, 10), (250, 10),
        (248, 11), (249, 11), (250, 11), (251, 11),
        (247, 12), (248, 12), (249, 12), (250, 12), (251, 12), (252, 12),
        (248, 13), (249, 13), (250, 13), (251, 13),
        (249, 14), (250, 14),
        (250, 15),
        (250, 16),
    ):
        put(img, x, y, PLANT_D)
    put(img, 249, 12, PLANT_L)
    put(img, 250, 13, PLANT_L)
    put(img, 250, 14, PLANT_L)
    put(img, 253, 10, HI)
    put(img, 254, 12, HI)
    put(img, 253, 14, GLASS)
    img.save(ART / "signs.png")


def build_light_cookie() -> None:
    """Soft radial cookie for PointLight2D (not in checklist but needed for lights)."""
    img = new_rgba(128, 128, TRANS)
    cx, cy = 64, 64
    for y in range(128):
        for x in range(128):
            dx, dy = x - cx, y - cy
            d = (dx * dx + dy * dy) ** 0.5
            if d <= 64:
                a = int(255 * max(0.0, 1.0 - d / 64.0) ** 1.5)
                put(img, x, y, (255, 255, 255, a))
    img.save(ART / "light_cookie.png")


def build_glow_soft() -> None:
    """Soft additive halo for emissive surfaces. The web renderer has no bloom,
    so screens and lamps carry their own: this disc, tinted and blended add."""
    size = 64
    img = new_rgba(size, size, TRANS)
    c = size / 2.0 - 0.5
    for y in range(size):
        for x in range(size):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5 / (size / 2.0)
            if d <= 1.0:
                # Quadratic core with a long tail reads as glass glow, not fog.
                a = int(190 * max(0.0, 1.0 - d) ** 2.2)
                if a > 0:
                    put(img, x, y, (255, 255, 255, a))
    img.save(ART / "glow_soft.png")


def build_shadow_soft() -> None:
    """Contact shadow for characters: a soft dark ellipse that grounds a
    sprite on the painted floors instead of letting it float."""
    w, h = 32, 14
    img = new_rgba(w, h, TRANS)
    cx, cy = (w - 1) / 2.0, (h - 1) / 2.0
    for y in range(h):
        for x in range(w):
            d = (((x - cx) / (w / 2.0)) ** 2 + ((y - cy) / (h / 2.0)) ** 2) ** 0.5
            if d <= 1.0:
                a = int(210 * (1.0 - d) ** 1.4)
                if a > 0:
                    put(img, x, y, (4, 6, 10, a))
    img.save(ART / "shadow_soft.png")


def build_ui_panel() -> None:
    """9-slice plate for every UI panel: the reference's signage language.
    12px margins; NinePatchRect stretches the 24px center."""
    size = 48
    img = new_rgba(size, size, TRANS)
    fill = (10, 14, 24, 250)
    edge_dark = (5, 7, 12, 255)
    steel_hi = (52, 62, 82, 255)
    steel_lo = (30, 37, 52, 255)
    lit_line = (74, 96, 128, 255)
    rivet_c = (96, 110, 136, 255)
    for y in range(size):
        for x in range(size):
            border = min(x, y, size - 1 - x, size - 1 - y)
            if border == 0:
                put(img, x, y, edge_dark)
            elif border == 1:
                put(img, x, y, steel_hi if (x + y) % 11 else steel_lo)
            elif border == 2:
                put(img, x, y, steel_lo)
            elif border == 3:
                put(img, x, y, lit_line)
            elif border == 4:
                put(img, x, y, edge_dark)
            else:
                put(img, x, y, fill)
    for cx, cy in [(5, 5), (size - 6, 5), (5, size - 6), (size - 6, size - 6)]:
        put(img, cx, cy, rivet_c)
        put(img, cx + 1, cy, steel_lo)
        put(img, cx, cy + 1, steel_lo)
    img.save(ART / "ui_panel.png")


def build_title_backdrop() -> None:
    """The ship's night outside the window: stars with temperature variety,
    two faint drift bands, a scatter of asteroids low on the right - the
    quiet version of the reference's space margin. Deterministic."""
    import random as _random

    rng = _random.Random(20260911)
    w, h = 640, 360
    img = new_rgba(w, h, (5, 7, 14, 255))
    # Two soft diagonal drift bands, barely there.
    for band_y, tint in [(90, (16, 22, 40)), (240, (20, 18, 36))]:
        for x in range(w):
            yc = band_y + int(28 * ((x / w) - 0.5))
            for dy in range(-26, 27):
                y = yc + dy
                if 0 <= y < h:
                    a = max(0, 22 - abs(dy)) / 22.0
                    if a > 0 and rng.random() < 0.5:
                        base = img.getpixel((x, y))
                        put(img, x, y, (
                            min(255, base[0] + int(tint[0] * a * 0.35)),
                            min(255, base[1] + int(tint[1] * a * 0.35)),
                            min(255, base[2] + int(tint[2] * a * 0.35)), 255))
    # Stars: mostly dim points, a few bright with cross flares.
    for _ in range(210):
        x, y = rng.randrange(w), rng.randrange(h)
        heat = rng.random()
        if heat < 0.55:
            c = (120, 132, 158)
        elif heat < 0.8:
            c = (168, 186, 214)
        elif heat < 0.93:
            c = (226, 234, 248)
        else:
            c = (240, 214, 168)
        level = rng.choice([80, 120, 170, 230])
        put(img, x, y, (c[0] * level // 255, c[1] * level // 255, c[2] * level // 255, 255))
        if level >= 230 and rng.random() < 0.6:
            flare = (c[0] * 90 // 255, c[1] * 90 // 255, c[2] * 90 // 255, 255)
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                if 0 <= x + dx < w and 0 <= y + dy < h:
                    put(img, x + dx, y + dy, flare)
    # Asteroid scatter, low right, like debris pacing the ship.
    for _ in range(7):
        ax = rng.randrange(int(w * 0.62), w - 8)
        ay = rng.randrange(int(h * 0.55), h - 8)
        r = rng.choice([1, 1, 2, 2, 3])
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if dx * dx + dy * dy <= r * r:
                    shade = 46 + 14 * (1 if dx - dy < 0 else -1)
                    put(img, ax + dx, ay + dy, (shade, shade + 4, shade + 10, 255))
        put(img, ax - r // 2, ay - r // 2, (86, 92, 104, 255))
    img.save(ART / "title_backdrop.png")


# --- the cast -----------------------------------------------------------------
# Three people, drawn to match their portraits. Until 2026-09-23 Rask and Holm
# were Mara's sheet with a tint on it - one silhouette in three colours. Each
# sheet keeps mara.png's 80x72 layout (row 0: N0 N1 E0 E1 S0; row 1: S1 W0 W1
# guarded-S0 guarded-S1) so the rooms' SpriteFrames regions stay valid.

CAST_SPECS = {
    "mara": {
        "skin": (122, 74, 50, 255), "skin_lo": (94, 56, 38, 255),
        "hair": (232, 230, 224, 255), "hair_lo": (178, 174, 168, 255),
        "body": (42, 44, 48, 255), "body_hi": (64, 67, 74, 255), "body_lo": (28, 29, 33, 255),
        "legs": (34, 36, 44, 255), "boots": (20, 21, 26, 255),
        "rim": (217, 138, 58, 255), "hair_style": "tousled", "mark": "badge",
        "mark_color": (63, 214, 208, 255),
    },
    "rask": {
        "skin": (176, 128, 112, 255), "skin_lo": (138, 96, 80, 255),
        "hair": (58, 54, 50, 255), "hair_lo": (74, 69, 64, 255),
        "body": (90, 90, 64, 255), "body_hi": (110, 110, 80, 255), "body_lo": (66, 66, 48, 255),
        "legs": (52, 50, 44, 255), "boots": (30, 28, 26, 255),
        "rim": (110, 190, 100, 255), "hair_style": "cap", "mark": "apron",
        "mark_color": (63, 122, 58, 255), "tufts": (154, 154, 150, 255),
        "stain": (106, 74, 42, 255),
    },
    "holm": {
        "skin": (216, 184, 168, 255), "skin_lo": (176, 146, 138, 255),
        "hair": (28, 30, 36, 255), "hair_lo": (46, 50, 64, 255),
        "body": (22, 24, 30, 255), "body_hi": (38, 42, 52, 255), "body_lo": (14, 15, 20, 255),
        "legs": (26, 28, 36, 255), "boots": (14, 15, 20, 255),
        "rim": (74, 138, 200, 255), "hair_style": "bun", "mark": "collar",
        "mark_color": (122, 138, 154, 255),
    },
}


def draw_cast_frame(spec: dict, facing: str, phase: int, guarded: bool = False) -> Image.Image:
    img = new_rgba(16, 24, TRANS)
    b = 1 if phase == 1 else 0            # idle breath: upper body drops a pixel
    skin, skin_lo = spec["skin"], spec["skin_lo"]
    hair, hair_lo = spec["hair"], spec["hair_lo"]
    body, body_hi, body_lo = spec["body"], spec["body_hi"], spec["body_lo"]
    rim = spec["rim"]
    front = facing == "S"
    back = facing == "N"
    side = facing in ("E", "W")
    flip = facing == "W"

    # Legs and boots do not breathe.
    fill_rect(img, 5, 19, 7, 22, spec["legs"])
    fill_rect(img, 9, 19, 11, 22, spec["legs"])
    hline(img, 5, 7, 23, spec["boots"])
    hline(img, 9, 11, 23, spec["boots"])

    # Torso with two-tone shading and a rim on the lit edge.
    fill_rect(img, 4, 9 + b, 12, 19 + b, body)
    fill_rect(img, 9, 10 + b, 12, 19 + b, body_lo)
    vline(img, 4, 10 + b, 18 + b, body_hi)
    vline(img, 3 if not flip else 12, 11 + b, 17 + b, rim)
    # Arms, hands.
    if not side:
        fill_rect(img, 3, 10 + b, 4, 17 + b, body)
        fill_rect(img, 12, 10 + b, 13, 17 + b, body_lo)
        put(img, 3, 17 + b, skin)
        put(img, 12, 17 + b, skin_lo)
    else:
        arm_x = 9 if not flip else 6
        fill_rect(img, arm_x, 10 + b, arm_x + 1, 17 + b, body_lo)
        put(img, arm_x, 17 + b, skin)

    # What each of them wears that says who they are.
    mark = spec["mark"]
    if mark == "badge" and not back:
        fill_rect(img, 7, 9 + b, 9, 10 + b, body_hi)            # coat collar
        vline(img, 8, 11 + b, 18 + b, body_lo)                   # coat opening
        if front:
            put(img, 10, 13 + b, spec["mark_color"])
            put(img, 10, 14 + b, spec["mark_color"])
            put(img, 11, 13 + b, (200, 250, 248, 255))
    elif mark == "apron" and not back:
        fill_rect(img, 5, 13 + b, 11, 19 + b, spec["mark_color"])
        vline(img, 5, 9 + b, 12 + b, spec["mark_color"])
        vline(img, 11, 9 + b, 12 + b, spec["mark_color"])
        put(img, 7, 15 + b, spec["stain"])
        put(img, 9, 17 + b, spec["stain"])
        put(img, 6, 18 + b, spec["stain"])
    elif mark == "collar":
        fill_rect(img, 6, 8 + b, 10, 9 + b, body_hi)            # high collar
        if front:
            vline(img, 8, 10 + b, 18 + b, body_hi)               # seam

    # Head.
    head_x = 5 if not side else (6 if not flip else 4)
    fill_rect(img, head_x, 3 + b, head_x + 5, 8 + b, skin)
    vline(img, head_x + 5, 4 + b, 8 + b, skin_lo)
    hline(img, head_x + 1, head_x + 4, 8 + b, skin_lo)          # jaw shadow

    # Hair, by style.
    style = spec["hair_style"]
    if style == "tousled":
        fill_rect(img, head_x - 1, 1 + b, head_x + 6, 4 + b, hair)
        put(img, head_x - 1, 5 + b, hair)
        put(img, head_x + 6, 5 + b, hair_lo)
        put(img, head_x, 0 + b, hair)
        put(img, head_x + 4, 0 + b, hair)
        put(img, head_x + 6, 1 + b, hair_lo)
        if back:
            fill_rect(img, head_x - 1, 1 + b, head_x + 6, 7 + b, hair)
            put(img, head_x + 6, 6 + b, hair_lo)
        elif front:
            put(img, head_x + 1, 5 + b, hair)                    # a strand over the brow
    elif style == "cap":
        fill_rect(img, head_x - 1, 1 + b, head_x + 6, 4 + b, hair)
        hline(img, head_x - 1, head_x + 6, 4 + b, hair_lo)      # cap band
        put(img, head_x + 2, 0 + b, hair)
        put(img, head_x + 3, 0 + b, hair)
        put(img, head_x - 1, 5 + b, spec["tufts"])
        put(img, head_x + 6, 5 + b, spec["tufts"])
        if back:
            fill_rect(img, head_x - 1, 1 + b, head_x + 6, 5 + b, hair)
            hline(img, head_x, head_x + 5, 6 + b, spec["tufts"])
    elif style == "bun":
        fill_rect(img, head_x, 2 + b, head_x + 5, 4 + b, hair)
        fill_rect(img, head_x + 1, 0 + b, head_x + 4, 1 + b, hair)
        put(img, head_x + 2, 0 + b, hair_lo)
        vline(img, head_x, 4 + b, 6 + b, hair)
        vline(img, head_x + 5, 4 + b, 5 + b, hair)
        if back:
            fill_rect(img, head_x, 2 + b, head_x + 5, 7 + b, hair)
            fill_rect(img, head_x + 1, 0 + b, head_x + 4, 2 + b, hair_lo)

    # Face.
    eye = (22, 22, 28, 255)
    if front:
        put(img, head_x + 1, 6 + b, eye)
        put(img, head_x + 4, 6 + b, eye)
        put(img, head_x + 2, 8 + b, skin_lo)
        put(img, head_x + 3, 8 + b, skin_lo)
        if style == "bun":                                       # the glasses
            put(img, head_x + 1, 5 + b, spec["mark_color"])
            put(img, head_x + 4, 5 + b, spec["mark_color"])
            hline(img, head_x + 2, head_x + 3, 6 + b, spec["mark_color"])
        if guarded:
            fill_rect(img, 3, 12 + b, 13, 14 + b, body)          # arms crossed
            hline(img, 4, 12, 13 + b, body_hi)
            put(img, 3, 13 + b, skin)
            put(img, 13, 13 + b, skin_lo)
    elif side:
        ex = head_x + 4 if not flip else head_x + 1
        put(img, ex, 6 + b, eye)
        if style == "bun":
            put(img, ex, 5 + b, spec["mark_color"])
    return img


def build_cast() -> None:
    frames = [("N", 0, False), ("N", 1, False), ("E", 0, False), ("E", 1, False), ("S", 0, False),
              ("S", 1, False), ("W", 0, False), ("W", 1, False), ("S", 0, True), ("S", 1, True)]
    for name, spec in CAST_SPECS.items():
        sheet = new_rgba(80, 72, TRANS)
        for index, (facing, phase, guarded) in enumerate(frames):
            col, row = index % 5, index // 5
            sheet.paste(draw_cast_frame(spec, facing, phase, guarded), (col * 16, row * 24))
        sheet.save(ART / ("%s.png" % name))


def main() -> None:
    ART.mkdir(parents=True, exist_ok=True)
    build_cargo_tiles()
    # The worker, the cast and DV-4 are drawn at the painted rooms' density by
    # tools/build_cast_hd.py; the 1x drawings below are kept for reference only.
    build_crowd()
    # The CCTV still is drawn at the rooms' density by tools/build_signs_hd.py.
    build_signs()
    build_light_cookie()
    build_glow_soft()
    build_shadow_soft()
    build_ui_panel()
    build_title_backdrop()
    # Verify exact dimensions
    expected = {
        "cargo_tiles.png": (256, 256),
        "crowd_strip.png": (72, 20),
        "signs.png": (256, 32),
    }
    for name, size in expected.items():
        im = Image.open(ART / name)
        assert im.size == size, f"{name} {im.size} != {size}"
        assert im.mode == "RGBA", f"{name} mode {im.mode}"
        print(f"OK {name} {im.size} {im.mode}")
    # Opaque color count across tile atlas (approx uniqueness)
    manifest = json.loads((ART / TILE_MANIFEST).read_text(encoding="utf-8"))
    print(f"OK {TILE_MANIFEST} {manifest['tile_count']} tiles")
    tiles = Image.open(ART / "cargo_tiles.png")
    colors = {c for c in tiles.getdata() if c[3] == 255}
    print(f"cargo_tiles opaque colors: {len(colors)} (limit 20)")
    assert len(colors) <= 20, colors


if __name__ == "__main__":
    main()
