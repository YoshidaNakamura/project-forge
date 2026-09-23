"""Process the AI-repainted room backdrops into game assets.

Input: the raw Gemini repaints of the layout plates (renders of our own
procedural rooms, repainted; founder accepted AI-art 2026-09-11), kept in
art_masters/<room>_backdrop_master.png. Each gets the generator watermark
patched with neighbouring pixels and is resized to 1280x720 - drawn in-game
at 0.5 scale over the collision tilemaps, which stay exactly where they were.

Then the floor pass. The repaint kept the tile art's perforated plating on
every floor cell, and a room of it reads as noise - the eye finds no floor,
no objects, only dots. Where the room's own tile layers say "floor", the
paint's dots give way to deck plates: the paint's light and hue kept as a
smooth field (averaged over floor pixels only, so a hazard stripe never
bleeds orange into the deck), large bevelled panels with corner bolts and
faint wear on top, and a soft contact shadow cast down-right by everything
that stands on the floor. Objects, walls and markings keep their paint. The
tile atlas's alpha decides pixel by pixel what an object covers, so the
floor showing between a pipe's brackets is calmed too.

And the void. The repaint read the starfield tiles as a dense scatter of
bright specks - under the lamps it looked like gravel, right where the eye
lands first. Open starfield cells and the panes of the window tiles now
show deep space: a dark navy fall-off with sparse stars of a few sizes and
temperatures. Window frames keep their paint.

Run: .venv/Scripts/python.exe tools/build_backdrops.py [raw_dir]
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import room_tilemap  # noqa: E402

OUT = ROOT / "assets" / "art" / "backdrops"
MASTERS = ROOT / "art_masters"
ATLAS = ROOT / "assets" / "art" / "cargo_tiles.png"

# Room -> its scene and the tile layers that stand on the floor.
ROOMS = {
    "cargo": ("cargo_room", ["MachineryAndGreenery", "Signage"]),
    "growth": ("growth_ring", ["Banks", "Services"]),
    "holding": ("holding_row", ["Fittings"]),
}

# The Gemini sparkle sits at ~(1245, 645) in every 1365x768 output; clean
# pixels 100 to the left continue the same surface.
WATERMARK_BOX = (1213, 610, 1281, 680)
PATCH_SHIFT = -100

TILE = 16
SCALE = 2  # backdrop pixels per world pixel
CELL = TILE * SCALE

# Floor tiles (atlas coords) -> deck panel size in backdrop pixels. Corridor
# decking is laid in big 2x2 plates; pens and cold floors in single tiles.
FLOOR_PANELS = {
    (0, 0): 64,  # FLOOR
    (1, 0): 64,  # SEAM_H
    (2, 0): 64,  # SEAM_V
    (14, 1): 64,  # FLOOR_ALT
    (2, 3): 32,  # COLD_FLOOR
    (13, 2): 32,  # PEN_FLOOR
}
# Things lying flat on the floor: they keep their paint but cast no shadow.
FLAT = {
    (3, 0), (4, 0),  # hazard stripes
    (6, 1), (7, 1),  # vents
    (9, 1), (10, 1),  # vines
    (5, 2), (6, 2),  # root mats: grown, not laid - the paint's foliage stays
    (0, 3), (1, 3),  # wash grate, muster plate
}

# Starfield cells show only space; window cells show it through their panes
# (the atlas tile's dark pixels), keeping the frame.
SPACE = {(12, 1)}
WINDOW = {(11, 1)}
PANE_LUMA = 60  # atlas pixels darker than this are glass, not frame
STAR_DENSITY = 1.0 / 150.0  # stars per backdrop pixel

# Root mats keep their seedlings but at half the contrast: the paint's dots
# pulled halfway toward the mat's own smooth field. Anything big enough to be
# a plant (a blob that survives an opening of this size) keeps full paint.
MATS = {(5, 2), (6, 2)}
MAT_SOFTEN = 0.72
MAT_KEEP_OPEN = 5

FLOOR_TONE = 0.9  # the deck sits a little under the paint's own value
SHADOW_OFFSET = (5, 7)  # down-right, backdrop pixels
SHADOW_BLUR = 5
SHADOW_STRENGTH = 0.45
OBJECT_MARGIN = 5  # dilation (odd, px) around atlas-opaque object pixels
OUTLIER = 60  # summed RGB distance from the deck's average that marks paint to ignore


def patched_master(raw: Path) -> Image.Image:
    art = Image.open(raw).convert("RGB")
    assert art.size == (1365, 768), (raw, art.size)
    x0, y0, x1, y1 = WATERMARK_BOX
    patch = art.crop((x0 + PATCH_SHIFT, y0, x1 + PATCH_SHIFT, y1))
    art.paste(patch, (x0, y0))
    return art.resize((1280, 720), Image.LANCZOS)


def tile_alpha(atlas: np.ndarray, coords: tuple[int, int]) -> np.ndarray:
    ax, ay = coords
    tile = atlas[ay * TILE:(ay + 1) * TILE, ax * TILE:(ax + 1) * TILE, 3] >= 128
    return np.kron(tile, np.ones((SCALE, SCALE), bool))


def masks(scene: str, layers: list[str], size: tuple[int, int], atlas: np.ndarray):
    """(floor mask, panel size per pixel, shadow casters) at backdrop scale."""
    w, h = size
    floor = np.zeros((h, w), bool)
    panel = np.zeros((h, w), np.int32)
    casters = np.zeros((h, w), bool)
    covered = np.zeros((h, w), bool)
    tscn = ROOT / "scenes" / ("%s.tscn" % scene)
    for (x, y), (_src, ax, ay, _alt) in room_tilemap.read_layer(tscn, "FloorAndWalls").items():
        box = (slice(y * CELL, (y + 1) * CELL), slice(x * CELL, (x + 1) * CELL))
        if (ax, ay) in FLOOR_PANELS:
            floor[box] = True
            panel[box] = FLOOR_PANELS[(ax, ay)]
        elif (ax, ay) not in FLAT:
            casters[box] = True
    for layer in layers:
        for (x, y), (_src, ax, ay, _alt) in room_tilemap.read_layer(tscn, layer).items():
            if y * CELL >= h or x * CELL >= w:
                continue
            opaque = tile_alpha(atlas, (ax, ay))
            box = (slice(y * CELL, (y + 1) * CELL), slice(x * CELL, (x + 1) * CELL))
            covered[box] |= opaque[: h - y * CELL, : w - x * CELL]
            if (ax, ay) not in FLAT:
                casters[box] |= opaque[: h - y * CELL, : w - x * CELL]
    # The repaint wanders a pixel or two off the grid: keep a margin of paint
    # around every object so an edge is never shaved off.
    margin = Image.fromarray(covered.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(OBJECT_MARGIN))
    floor &= np.asarray(margin) < 128
    return floor, panel, casters


def floor_field(art: np.ndarray, floor: np.ndarray) -> np.ndarray:
    """The paint's light and hue over the floor, without its texture: a box
    average of floor pixels only, smoothed back up to full size. Anything
    the repaint invented on the deck - a shrub, a stain, a bright fleck - is
    an outlier against that average; a second pass leaves those pixels out,
    so they do not survive as coloured smudges."""
    h, w = floor.shape
    fallback = art[floor].mean(axis=0) if floor.any() else np.array([40.0, 46.0, 56.0])
    weight = floor.astype(np.float32)
    smooth = np.zeros_like(art)
    for _pass in range(2):
        smooth = _masked_average(art, weight, fallback)
        deviation = np.abs(art - smooth).sum(axis=-1)
        weight = (floor & (deviation < OUTLIER)).astype(np.float32)
    return smooth


def _masked_average(art: np.ndarray, weight: np.ndarray, fallback: np.ndarray) -> np.ndarray:
    h, w = weight.shape
    small = (w // 16, h // 16)
    summed = np.stack([
        np.asarray(Image.fromarray(art[..., c] * weight).resize(small, Image.BOX)) for c in range(3)
    ], axis=-1)
    count = np.asarray(Image.fromarray(weight).resize(small, Image.BOX))[..., None]
    mean = np.where(count > 0.02, summed / np.maximum(count, 1e-6), fallback)
    return np.stack([
        np.asarray(Image.fromarray(mean[..., c].astype(np.float32)).resize((w, h), Image.BICUBIC)) for c in range(3)
    ], axis=-1)


def deck_shading(panel: np.ndarray, seed: int) -> np.ndarray:
    """Multiplier for bevelled deck plates: seams, lit lips, corner bolts,
    per-plate tone and a little wear."""
    h, w = panel.shape
    rng = random.Random(seed)
    shade = np.ones((h, w), np.float32)
    for size in sorted(set(int(v) for v in np.unique(panel)) - {0}):
        layer = np.ones((h, w), np.float32)
        for py in range(0, h, size):
            for px in range(0, w, size):
                layer[py:py + size, px:px + size] *= 1.0 + rng.uniform(-0.05, 0.05)
                layer[py:py + 2, px:px + size] *= 0.62
                layer[py + 2:py + 3, px:px + size] *= 1.10
                layer[py:py + size, px:px + 2] *= 0.66
                layer[py:py + size, px + 2:px + 3] *= 1.08
                inset = 6 if size >= 64 else 5
                for bx, by in ((px + inset, py + inset), (px + size - inset - 2, py + inset),
                               (px + inset, py + size - inset - 2), (px + size - inset - 2, py + size - inset - 2)):
                    layer[by:by + 2, bx:bx + 2] *= 1.35
        shade = np.where(panel == size, layer, shade)
    grain = np.clip(np.random.RandomState(seed).normal(128.0, 22.0, (h, w)), 0, 255).astype(np.uint8)
    grain = np.asarray(Image.fromarray(grain).filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32)
    shade *= 1.0 + (grain - 128.0) / 128.0 * 0.05
    return shade


def contact_shadow(casters: np.ndarray) -> np.ndarray:
    dx, dy = SHADOW_OFFSET
    img = Image.fromarray(casters.astype(np.uint8) * 255)
    img = img.transform(img.size, Image.AFFINE, (1, 0, -dx, 0, 1, -dy))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(SHADOW_BLUR))).astype(np.float32) / 255.0


def space_mask(scene: str, size: tuple[int, int], atlas: np.ndarray) -> np.ndarray:
    """Where the backdrop looks out into space: whole starfield cells, and
    the panes (dark atlas pixels, shrunk a pixel off the frame) of windows."""
    w, h = size
    mask = np.zeros((h, w), bool)
    tscn = ROOT / "scenes" / ("%s.tscn" % scene)
    for (x, y), (_src, ax, ay, _alt) in room_tilemap.read_layer(tscn, "FloorAndWalls").items():
        if y * CELL >= h or x * CELL >= w:
            continue
        box = (slice(y * CELL, (y + 1) * CELL), slice(x * CELL, (x + 1) * CELL))
        if (ax, ay) in SPACE:
            mask[box] = True
        elif (ax, ay) in WINDOW:
            tile = atlas[ay * TILE:(ay + 1) * TILE, ax * TILE:(ax + 1) * TILE, :3].astype(np.float32)
            pane = tile.mean(axis=-1) < PANE_LUMA
            mask[box] |= np.kron(pane, np.ones((SCALE, SCALE), bool))
    shrunk = Image.fromarray(mask.astype(np.uint8) * 255).filter(ImageFilter.MinFilter(3))
    return np.asarray(shrunk) >= 128


def deep_space(size: tuple[int, int], seed: int) -> np.ndarray:
    """Dark navy falling off toward the bottom, and sparse stars: most dim
    single points, a few bright, the brightest with a faint cross."""
    w, h = size
    rng = np.random.RandomState(seed)
    fall = np.linspace(1.0, 0.0, h, dtype=np.float32)[:, None, None]
    sky = np.array([6.0, 8.0, 15.0], np.float32) + np.array([5.0, 6.0, 11.0], np.float32) * fall
    sky = np.broadcast_to(sky, (h, w, 3)).copy()
    count = int(w * h * STAR_DENSITY)
    xs, ys = rng.randint(1, w - 1, count), rng.randint(1, h - 1, count)
    level = rng.choice([55.0, 85.0, 130.0, 200.0], count, p=[0.5, 0.28, 0.15, 0.07])
    temps = np.array([[0.80, 0.86, 1.00], [0.94, 0.96, 1.00], [1.00, 0.93, 0.80]], np.float32)
    tint = temps[rng.randint(0, 3, count)]
    sky[ys, xs] = np.maximum(sky[ys, xs], tint * level[:, None])
    bright = level >= 200.0
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        sky[ys[bright] + dy, xs[bright] + dx] = np.maximum(
            sky[ys[bright] + dy, xs[bright] + dx], tint[bright] * 70.0)
    return sky


def soften_mats(art: np.ndarray, scene: str, size: tuple[int, int]) -> np.ndarray:
    """Half the contrast of a root mat's seedling dots, plants untouched."""
    w, h = size
    mat = np.zeros((h, w), bool)
    tscn = ROOT / "scenes" / ("%s.tscn" % scene)
    for (x, y), (_src, ax, ay, _alt) in room_tilemap.read_layer(tscn, "FloorAndWalls").items():
        if (ax, ay) in MATS and y * CELL < h and x * CELL < w:
            mat[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL] = True
    if not mat.any():
        return art
    field = floor_field(art, mat)
    loud = mat & (np.abs(art - field).sum(axis=-1) >= OUTLIER)
    loud_img = Image.fromarray(loud.astype(np.uint8) * 255)
    plants = loud_img.filter(ImageFilter.MinFilter(MAT_KEEP_OPEN)).filter(ImageFilter.MaxFilter(MAT_KEEP_OPEN + 4))
    keep = np.asarray(plants) >= 128
    soft = mat & ~keep
    blended = art * (1.0 - MAT_SOFTEN) + field * MAT_SOFTEN
    return np.where(soft[..., None], blended, art)


def calm_floors(art_img: Image.Image, scene: str, layers: list[str], atlas: np.ndarray, seed: int) -> Image.Image:
    art = np.asarray(art_img).astype(np.float32)
    h, w = art.shape[:2]
    space = space_mask(scene, (w, h), atlas)
    art = np.where(space[..., None], deep_space((w, h), seed + 100), art)
    art = soften_mats(art, scene, (w, h))
    floor, panel, casters = masks(scene, layers, (w, h), atlas)
    deck = floor_field(art, floor) * FLOOR_TONE * deck_shading(panel, seed)[..., None]
    deck *= (1.0 - SHADOW_STRENGTH * contact_shadow(casters))[..., None]
    feather = np.asarray(
        Image.fromarray(floor.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(1.0))
    ).astype(np.float32)[..., None] / 255.0
    out = art * (1.0 - feather) + np.clip(deck, 0, 255) * feather
    return Image.fromarray(out.round().astype(np.uint8))


def main() -> int:
    raw_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else MASTERS
    OUT.mkdir(parents=True, exist_ok=True)
    atlas = np.asarray(Image.open(ATLAS).convert("RGBA"))
    for index, (room, (scene, layers)) in enumerate(ROOMS.items()):
        raw = raw_dir / ("%s_backdrop_master.png" % room)
        if not raw.exists():
            print("missing %s" % raw)
            return 1
        art = calm_floors(patched_master(raw), scene, layers, atlas, seed=7 + index)
        out = OUT / ("%s_backdrop.png" % room)
        art.save(out)
        print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
