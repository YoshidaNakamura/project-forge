"""Process the AI-repainted room backdrops into pixel-art game assets.

Input: the raw Gemini repaints of the layout plates (renders of our own
procedural rooms, repainted; founder accepted AI-art 2026-09-11), kept in
art_masters/<room>_backdrop_master.png, 1365x768. Output: 1280x720, drawn
in-game at 0.5 scale over the collision tilemaps, which stay exactly where
they were.

Until 2026-09-24 the paint was resized to 1280x720 with Lanczos, which
smeared it: 40,000 to 87,000 colours, every edge soft, a painting under
crisp sprites. The studio review measured the paint's own grain - a period
of 2.13 master pixels, 1365/640 - so the repaint is really a 640x360 image,
one texel per world pixel, the rooms' tile grid. So the paint is now read
the way it was drawn and turned into pixel art:

  1. Snap: each world pixel takes the median of the master pixels over it.
  2. De-light: the repaint baked lamp pools and coloured glows into the
     paint, and the game's light map then lit them again. The paint's
     low-frequency lightness over floors and walls is divided out (clamped,
     so material contrast survives), and stray hues are pulled halfway to
     the nearest ramp - no more purple band over the growth trays. Screens,
     lamps and LEDs keep their light.
  3. Lock: every texel becomes a step on one of the room's colour ramps
     (tools/palette.py), nearest in OKLab, no dither. From here the room is
     ramp steps, and every later pass moves a texel along its own ramp.
  4. Floors: the repaint kept the tile art's perforated plating on every
     floor cell, and a room of it reads as noise. Where the tile layers say
     "floor", the dots give way to deck plates - one flat step per plate, a
     one-texel dark seam and lit lip, corner bolts, a few scuffs - and a hard
     two-tier contact shadow falls down-right of everything standing.
  5. Hazard stripes away from anything the player can use drop two steps and
     toward steel, so the loudest colour in the room marks the work.
  6. Isolated single texels in the walls are voted out, and the void is
     drawn fresh: a dark navy sky in ordered dither and single-texel stars.
  7. Every texel becomes a 2x2 block (1280x720), so the asset, its 0.5 scale
     and the light map keep their sizes.

The result is checked: at most 64 colours per room, every 2x2 block uniform.

Run: .venv/Scripts/python.exe tools/build_backdrops.py [raw_dir] [--fit]
     --fit prints ramps fitted to the de-lit paint (how palette.py began).
"""
from __future__ import annotations

import random
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import palette  # noqa: E402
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
MASTER_SIZE = (1365, 768)
WATERMARK_BOX = (1213, 610, 1281, 680)
PATCH_SHIFT = -100

TILE = 16
W, H = 640, 360  # the room in world pixels: one texel each
OUT_SCALE = 2  # each texel becomes a 2x2 block of the 1280x720 asset

# Floor tiles (atlas coords) -> deck plate size in world pixels. Corridor
# decking is laid in big 2x2 plates; pens and cold floors in single tiles.
# The first four are the room's metal deck, the surface its light is read
# from.
STEEL_FLOORS = {(0, 0), (1, 0), (2, 0), (14, 1)}
# Pens are floored in ribbed rubber matting, not deck plates.
PEN_FLOOR = (13, 2)
# Root mats: moss grown over the deck, not a tile laid on it.
MATS = {(5, 2), (6, 2)}
# Hazard stripe tiles: the repaint could not hold two-texel stripes on the
# world grid, so these cells are stamped from our own tile art instead.
STRIPES = {(3, 0), (4, 0)}
FLOOR_PANELS = {
    (0, 0): 32,  # FLOOR
    (1, 0): 32,  # SEAM_H
    (2, 0): 32,  # SEAM_V
    (14, 1): 32,  # FLOOR_ALT
    (2, 3): 16,  # COLD_FLOOR
    (13, 2): 16,  # PEN_FLOOR
    (5, 2): 32,  # ROOT_MAT: deck under the moss
    (6, 2): 32,  # ROOT_MAT_B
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
STAR_DENSITY = 1.0 / 150.0  # stars per world pixel of open space
STAR_STEPS = ([3, 4, 5], [0.62, 0.28, 0.10])  # void ramp steps and their odds
# Tiles that light the room (room_lighting.gd LUMINOUS_TILES): their bright,
# saturated texels are light sources, not lit surfaces.
LUMINOUS = {
    (0, 1), (2, 1), (13, 1), (11, 1), (12, 1), (8, 1), (10, 1), (14, 0), (1, 2),
    (3, 2), (4, 2), (12, 2), (14, 2), (5, 3), (1, 3), (8, 3),
}

# De-light: the paint's lightness averaged over this box (world px) of floor
# and wall texels, divided out within these bounds.
DELIGHT_BOX = 56
DELIGHT_CLAMP = (0.8, 1.25)
CAST_BOX = 32  # a coloured glow is smaller than a lamp's pool: read it closer
HUE_PULL = 0.5  # how far a texel's hue moves toward its nearest ramp's hue
# A light source: bright and saturated on a tile that lights the room, or a
# small bright spot anywhere (an LED, a lens). A big bright patch off those
# tiles is light the repaint baked in, not a source.
EMISSIVE = (0.70, 0.50)
EMISSIVE_LUMINOUS = (0.55, 0.35)
EMISSIVE_MAX_AREA = 24
EMISSIVE_MAX_AREA_LUMINOUS = 120  # a screen, a tray's lit leaves - not a bloom

# Moss on the root mats: tufts at least this far apart, thicker in some
# patches than others, on a carpet whose edge wanders this far off the tile
# grid; feet have worn a path through it (world px polylines, per room).
MOSS_SPACING = 4
MOSS_EDGE = 3.0
MOSS_KEEP_PLANT = 18  # the paint's own plants on a mat, if at least this big, stay
FOOTPATHS = {"growth": [[(48, 296), (50, 214), (70, 168), (150, 176), (330, 178)]]}
FOOTPATH_WIDTH = 5
# Moss tufts, hand-drawn: 3 lit top, 2 body, 4 the catch-light.
TUFTS = [
    ["..4..", ".333.", "22222"],
    [".43.", "2222"],
    ["43", "22"],
    [".3.", "222"],
    ["433"],
    ["4.", "23"],
]

OBJECT_MARGIN = 1  # texels of paint kept around everything standing on a floor
PLATE_DARKER = 0.2  # share of corridor plates laid a step darker
SCUFFS = (0, 3)  # scuff clusters per plate
SHADOW_OFFSET = (3, 4)  # down-right, world px
SHADOW_NEAR = 2  # texels this close to the caster take the deeper tier
HAZARD_CALM = 16  # stripes farther than this (Chebyshev, world px) from any anchor calm down
MAX_COLOURS = 64

BAYER4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32)


# ---------------------------------------------------------------------------
# Reading the paint and the room.

def patched_master(raw: Path) -> np.ndarray:
    art = Image.open(raw).convert("RGB")
    assert art.size == MASTER_SIZE, (raw, art.size)
    x0, y0, x1, y1 = WATERMARK_BOX
    patch = art.crop((x0 + PATCH_SHIFT, y0, x1 + PATCH_SHIFT, y1))
    art.paste(patch, (x0, y0))
    return np.asarray(art).astype(np.float32)


def per_cell_median(master: np.ndarray) -> np.ndarray:
    """Each world pixel is the channel median of the master pixels over it
    (two or three a side, since 1365/640 is not whole)."""
    mh, mw = master.shape[:2]
    xs = np.round(np.arange(W + 1) * mw / W).astype(int)
    ys = np.round(np.arange(H + 1) * mh / H).astype(int)
    span = 3
    stack = np.full((H, W, span, span, 3), np.nan, np.float32)
    for dy in range(span):
        rows = np.minimum(ys[:-1] + dy, mh - 1)
        row_ok = (ys[:-1] + dy) < ys[1:]
        for dx in range(span):
            cols = np.minimum(xs[:-1] + dx, mw - 1)
            col_ok = (xs[:-1] + dx) < xs[1:]
            block = master[rows][:, cols]
            ok = row_ok[:, None] & col_ok[None, :]
            stack[:, :, dy, dx] = np.where(ok[..., None], block, np.nan)
    return np.nanmedian(stack.reshape(H, W, span * span, 3), axis=2)


def cells(scene: str, layer: str) -> dict:
    return room_tilemap.read_layer(ROOT / "scenes" / ("%s.tscn" % scene), layer)


def tile_pixels(atlas: np.ndarray, coords: tuple[int, int]) -> np.ndarray:
    ax, ay = coords
    return atlas[ay * TILE:(ay + 1) * TILE, ax * TILE:(ax + 1) * TILE]


def _dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    out = mask.copy()
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            out |= _shift(mask, dx, dy)
    return out


def _shift(mask: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """The mask moved by (dx, dy), empty where it moved in from outside."""
    out = np.zeros_like(mask)
    h, w = mask.shape
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = mask[ys, xs]
    return out


def room_masks(scene: str, layers: list[str], atlas: np.ndarray) -> dict:
    """Where the room's floor, walls, objects, void and lights are, per texel."""
    m = {name: np.zeros((H, W), bool) for name in
         ("floor_cells", "steel_floor", "pen", "wall", "covered", "casters", "space", "luminous", "mats")}
    panel = np.zeros((H, W), np.int32)
    for (x, y), (_src, ax, ay, _alt) in cells(scene, "FloorAndWalls").items():
        if x * TILE >= W or y * TILE >= H:
            continue
        box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
        coords = (ax, ay)
        if coords in FLOOR_PANELS:
            m["floor_cells"][box] = True
            m["steel_floor"][box] = coords in STEEL_FLOORS
            m["pen"][box] = coords == PEN_FLOOR
            panel[box] = FLOOR_PANELS[coords]
        elif coords not in FLAT:
            m["casters"][box] = True
            m["wall"][box] = True
        if coords in SPACE:
            m["space"][box] = True
        elif coords in WINDOW:
            pane = tile_pixels(atlas, coords)[..., :3].astype(np.float32).mean(axis=-1) < PANE_LUMA
            m["space"][box] |= pane[: H - y * TILE, : W - x * TILE]
        if coords in LUMINOUS:
            m["luminous"][box] = True
        if coords in MATS:
            m["mats"][box] = True
    for layer in layers:
        for (x, y), (_src, ax, ay, _alt) in cells(scene, layer).items():
            if x * TILE >= W or y * TILE >= H:
                continue
            opaque = tile_pixels(atlas, (ax, ay))[..., 3] >= 128
            opaque = opaque[: H - y * TILE, : W - x * TILE]
            box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
            m["covered"][box] |= opaque
            m["wall"][box] &= ~opaque
            if (ax, ay) not in FLAT:
                m["casters"][box] |= opaque
            if (ax, ay) in LUMINOUS:
                m["luminous"][box] |= opaque
    m["wall"] &= ~m["space"]
    # The repaint wanders a texel off the grid: keep a margin of paint around
    # every object so an edge is never shaved off.
    m["plate"] = m["floor_cells"] & ~_dilate(m["covered"], OBJECT_MARGIN)
    m["panel"] = panel
    m["stripes"] = [(x, y, tuple(coords), layer == "FloorAndWalls")
                    for layer in ["FloorAndWalls"] + layers
                    for (x, y), (_s, *coords, _a) in cells(scene, layer).items()
                    if tuple(coords) in STRIPES and x * TILE < W and y * TILE < H]
    return m


def anchors(scene: str) -> list[tuple[float, float]]:
    """World positions of the room's interaction anchors, from the scene."""
    text = (ROOT / "scenes" / ("%s.tscn" % scene)).read_text(encoding="utf-8")
    found = []
    for block in re.split(r"\n(?=\[node )", text):
        if 'parent="InteractionAnchors"' not in block.split("\n", 1)[0]:
            continue
        pos = re.search(r"\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)", block)
        if pos:
            found.append((float(pos.group(1)), float(pos.group(2))))
    return found


# ---------------------------------------------------------------------------
# Colour: de-light, hue pull, lock.

def emissive_mask(rgb: np.ndarray, luminous: np.ndarray) -> np.ndarray:
    mx = rgb.max(axis=-1) / 255.0
    mn = rgb.min(axis=-1) / 255.0
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    lit_tile = luminous & (mx > EMISSIVE_LUMINOUS[0]) & (sat > EMISSIVE_LUMINOUS[1])
    loud = (mx > EMISSIVE[0]) & (sat > EMISSIVE[1]) & ~lit_tile
    spots = np.zeros_like(loud)
    for mask, limit in ((loud, EMISSIVE_MAX_AREA), (lit_tile, EMISSIVE_MAX_AREA_LUMINOUS)):
        for region in _regions(mask):
            if len(region) <= limit:
                ys, xs = zip(*region)
                spots[list(ys), list(xs)] = True
    return spots


def _regions(mask: np.ndarray) -> list[list[tuple[int, int]]]:
    """The mask's 8-connected regions, as lists of (y, x)."""
    seen = np.zeros_like(mask)
    out = []
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        seen[y, x] = True
        todo, region = [(y, x)], []
        while todo:
            cy, cx = todo.pop()
            region.append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < H and 0 <= nx < W and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        todo.append((ny, nx))
        out.append(region)
    return out


def _box_mean(values: np.ndarray, weight: np.ndarray, size: int) -> tuple[np.ndarray, np.ndarray]:
    """Weighted box mean of values over size x size, and the weight inside."""
    def integral(a):
        return np.pad(a, ((1, 0), (1, 0))).cumsum(0).cumsum(1)

    half = size // 2
    iv, iw = integral(values * weight), integral(weight.astype(np.float64))
    y0 = np.clip(np.arange(H) - half, 0, H)
    y1 = np.clip(np.arange(H) + half + 1, 0, H)
    x0 = np.clip(np.arange(W) - half, 0, W)
    x1 = np.clip(np.arange(W) + half + 1, 0, W)

    def box(i):
        return i[y1][:, x1] - i[y0][:, x1] - i[y1][:, x0] + i[y0][:, x0]

    total, count = box(iv), box(iw)
    return total / np.maximum(count, 1e-9), count


def de_light(lab: np.ndarray, field_mask: np.ndarray, keep: np.ndarray) -> np.ndarray:
    """Take out the paint's baked light, measured on the room's metal (its
    deck and walls, which should read the same everywhere): the lightness
    averaged over DELIGHT_BOX relative to the room's mean is divided out
    within DELIGHT_CLAMP, and the colour the light cast - a red door's glow,
    a green bloom, a purple band - is subtracted as the averaged colour's
    departure from the room's own."""
    L = lab[..., 0]
    field, count = _box_mean(L, field_mask, DELIGHT_BOX)
    room_mean = L[field_mask].mean()
    known = count > 4
    factor = np.where(known, np.clip(field / room_mean, *DELIGHT_CLAMP), 1.0)
    out = lab.copy()
    out[..., 0] = np.where(keep, L, L / factor)
    for channel in (1, 2):
        tint, _ = _box_mean(lab[..., channel], field_mask, CAST_BOX)
        cast = np.where(known, tint - lab[..., channel][field_mask].mean(), 0.0)
        out[..., channel] = np.where(keep, lab[..., channel], lab[..., channel] - cast)
    return out


def ramp_hues(room: str) -> dict[str, float]:
    """Each paint ramp's hue: the mean direction of its steps' hues."""
    table = palette.ramps(room)
    hues = {}
    for name in palette.PAINT_RAMPS:
        lab = palette.to_oklab(np.array(table[name], float))
        a, b = lab[:, 1].mean(), lab[:, 2].mean()
        hues[name] = (np.degrees(np.arctan2(b, a)) + 360.0) % 360.0
    return hues


def pull_hues(lab: np.ndarray, room: str, keep: np.ndarray) -> np.ndarray:
    """Turn every coloured texel's hue part of the way to its nearest ramp's."""
    L, C, Hh = palette.lch(lab)
    centres = np.array(list(ramp_hues(room).values()))
    diff = (centres[None, None, :] - Hh[..., None] + 180.0) % 360.0 - 180.0
    nearest = np.take_along_axis(diff, np.abs(diff).argmin(axis=-1)[..., None], axis=-1)[..., 0]
    hue = np.radians(Hh + np.where((C > 0.02) & ~keep, HUE_PULL * nearest, 0.0))
    out = lab.copy()
    out[..., 1] = C * np.cos(hue)
    out[..., 2] = C * np.sin(hue)
    return out


class EnvCanvas:
    """The room as ramp steps: the ramp each texel is on and how far up it."""

    def __init__(self, room: str):
        self.room = room
        self.table = palette.ramps(room)
        self.names = list(self.table)
        self.lengths = np.array([len(self.table[n]) for n in self.names])
        self.ramp = np.zeros((H, W), np.int16)
        self.step = np.zeros((H, W), np.int16)
        order = [(ri, step) for ri, n in enumerate(self.names) for step in range(len(self.table[n]))]
        self.entries = np.array(order, np.int16)
        self.entry_lab = palette.to_oklab(np.array(
            [self.table[self.names[ri]][step] for ri, step in order], float))

    def index(self, name: str) -> int:
        return self.names.index(name)

    def shift(self, mask: np.ndarray, delta: int) -> None:
        self.step[mask] = np.clip(self.step[mask] + delta, 0, self.lengths[self.ramp[mask]] - 1)

    def put(self, mask: np.ndarray, name: str, step) -> None:
        self.ramp[mask] = self.index(name)
        self.step[mask] = step

    def nearest(self, lab: np.ndarray, emissive: np.ndarray, ramps=palette.PAINT_RAMPS) -> tuple:
        """(ramp, step) of the nearest allowed entry per texel, in OKLab. Only
        a light source may take an entry above the environment's ceiling."""
        allowed = np.isin(self.entries[:, 0], [self.index(n) for n in ramps])
        low = allowed & (self.entry_lab[:, 0] <= palette.ENV_MAX_L)
        flat = lab.reshape(-1, 3)
        hot = emissive.reshape(-1)
        best = np.zeros(len(flat), np.int32)
        for start in range(0, len(flat), 20000):
            chunk = flat[start:start + 20000]
            d = ((chunk[:, None, :] - self.entry_lab[None, :, :]) ** 2).sum(-1)
            d = np.where(np.where(hot[start:start + 20000, None], allowed[None, :], low[None, :]), d, np.inf)
            best[start:start + 20000] = d.argmin(axis=1)
        picked = self.entries[best]
        shape = lab.shape[:-1]
        return picked[:, 0].reshape(shape), picked[:, 1].reshape(shape)

    def lock(self, lab: np.ndarray, emissive: np.ndarray) -> None:
        self.ramp, self.step = self.nearest(lab, emissive)

    def code(self) -> np.ndarray:
        return self.ramp.astype(np.int32) * 16 + self.step

    def rgb(self) -> np.ndarray:
        lut = np.zeros((len(self.names) * 16, 3), np.uint8)
        for ri, name in enumerate(self.names):
            for step, rgb in enumerate(self.table[name]):
                lut[ri * 16 + step] = rgb
        return lut[self.code()]


# ---------------------------------------------------------------------------
# Passes on the locked room.

def lay_plates(canvas: EnvCanvas, lab: np.ndarray, masks: dict, seed: int) -> None:
    """Deck plates on every open floor texel: one flat step per plate, a dark
    seam and a lit lip on the top and left edges, bolts in the corners, and
    a few scuffs."""
    rng = random.Random(seed)
    plate, panel = masks["plate"], masks["panel"]
    no_light = np.zeros((H, W), bool)
    for size in (32, 16):
        inset = 3 if size >= 32 else 2
        for py in range(0, H, size):
            for px in range(0, W, size):
                box = (slice(py, py + size), slice(px, px + size))
                mine = plate[box] & (panel[box] == size) & ~masks["pen"][box]
                if not mine.any():
                    continue
                tone = np.median(lab[box][mine], axis=0)
                # Decks are metal: whatever light or bloom the paint left on
                # a plate, it is laid in the room's steel.
                ramp, step = canvas.nearest(tone[None, None, :], no_light[:1, :1], ramps=("steel",))
                step = int(step[0, 0]) - (1 if size >= 32 and rng.random() < PLATE_DARKER else 0)
                full = np.zeros((H, W), bool)
                full[box] = mine
                canvas.ramp[full] = ramp[0, 0]
                canvas.step[full] = max(0, step)
                edge = np.zeros((H, W), bool)
                edge[py, px:px + size] = True
                edge[py:py + size, px] = True
                lip = np.zeros((H, W), bool)
                lip[min(py + 1, H - 1), px + 1:px + size] = True
                lip[py + 1:py + size, min(px + 1, W - 1)] = True
                canvas.shift(full & edge, -2)
                canvas.shift(full & lip & ~edge, 1)
                for bx, by in ((px + inset, py + inset), (px + size - 1 - inset, py + inset),
                               (px + inset, py + size - 1 - inset), (px + size - 1 - inset, py + size - 1 - inset)):
                    if by < H and bx < W and full[by, bx]:
                        bolt = np.zeros((H, W), bool)
                        bolt[by, bx] = True
                        canvas.shift(bolt, 2)
                for _ in range(rng.randint(*SCUFFS)):
                    sx, sy = px + rng.randint(3, size - 5), py + rng.randint(3, size - 5)
                    scuff = np.zeros((H, W), bool)
                    for _t in range(rng.randint(2, 4)):
                        if sy < H and sx < W:
                            scuff[sy, sx] = True
                        sx += rng.choice((0, 1))
                        sy += rng.choice((0, 1)) if sx == px else rng.choice((0, 0, 1))
                    canvas.shift(scuff & full & ~edge & ~lip, -1)


def lay_pen_mats(canvas: EnvCanvas, masks: dict, seed: int) -> None:
    """Pen floors in ribbed rubber matting: one dark warm tone with a groove
    every fourth row, a little spilled bedding and grit. Institutional, not
    a barn."""
    rng = random.Random(seed)
    pen = masks["pen"] & masks["plate"]
    if not pen.any():
        return
    warm = canvas.index("warm")
    canvas.ramp[pen] = warm
    canvas.step[pen] = 1
    grooves = np.zeros((H, W), bool)
    grooves[np.arange(H) % 4 == 3, :] = True
    canvas.step[pen & grooves] = 0
    ys, xs = np.nonzero(pen & ~grooves)
    for _ in range(int(len(ys) / 180)):
        i = rng.randrange(len(ys))
        canvas.step[ys[i], xs[i]] = rng.choice((0, 2, 2, 3))


def _value_noise(seed: int, spacing: int) -> np.ndarray:
    """Smooth noise in 0-1 over the room: a random grid, bilinearly filled."""
    rng = np.random.RandomState(seed)
    gh, gw = H // spacing + 2, W // spacing + 2
    grid = rng.rand(gh, gw)
    fy = np.arange(H) / spacing
    fx = np.arange(W) / spacing
    y0, x0 = fy.astype(int), fx.astype(int)
    ty, tx = (fy - y0)[:, None], (fx - x0)[None, :]
    a, b = grid[y0][:, x0], grid[y0][:, x0 + 1]
    c, d = grid[y0 + 1][:, x0], grid[y0 + 1][:, x0 + 1]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def _edge_distance(mask: np.ndarray, reach: int) -> np.ndarray:
    """Roughly how far inside (positive) or outside (negative) the mask each
    texel is, in texels, capped at reach."""
    out = np.zeros(mask.shape, np.float32)
    inside, outside = mask.copy(), ~mask
    for r in range(1, reach + 1):
        inside = inside & _shift(inside, 1, 0) & _shift(inside, -1, 0) & _shift(inside, 0, 1) & _shift(inside, 0, -1)
        out += inside
        outside = outside & ~_dilate(mask, r)
        out -= outside
    return out + np.where(mask, 0.5, -0.5)


def _near_polyline(points, width: float) -> np.ndarray:
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    near = np.zeros((H, W), bool)
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        vx, vy = x1 - x0, y1 - y0
        t = np.clip(((xs - x0) * vx + (ys - y0) * vy) / (vx * vx + vy * vy), 0, 1)
        near |= np.hypot(xs - (x0 + t * vx), ys - (y0 + t * vy)) <= width
    return near


def grow_moss(canvas: EnvCanvas, room: str, masks: dict, seed: int, plants) -> None:
    """The root mats as moss grown over the deck: a dark green carpet whose
    edge wanders off the tile grid, hand-drawn tufts lit from the upper left
    with a dark underside - thick in some patches, sparse in others - a path
    worn through to the metal where people walk, and the paint's own larger
    plants left standing."""
    mats = masks["mats"] & ~masks["covered"]
    if not mats.any():
        return
    rng = random.Random(seed)
    floor = (masks["floor_cells"] | masks["mats"]) & ~masks["covered"] & ~masks["wall"]
    wobble = (_value_noise(seed, 4) - 0.5) * 2 * MOSS_EDGE
    carpet = (_edge_distance(mats, 4) + wobble > 0) & floor
    path = np.zeros((H, W), bool)
    for line in FOOTPATHS.get(room, []):
        path |= _near_polyline(line, FOOTPATH_WIDTH)
    # Worn through to the deck along the path, raggedly.
    carpet &= ~(path & (_value_noise(seed + 1, 3) < 0.6))
    green = canvas.index("foliage")
    canvas.ramp[carpet] = green
    canvas.step[carpet] = 1
    density = _value_noise(seed + 2, 10)
    taken = np.zeros((H, W), bool)
    tuft = np.zeros((H, W), np.int16)
    ys, xs = np.nonzero(carpet)
    order = list(range(len(ys)))
    rng.shuffle(order)
    for i in order:
        y, x = int(ys[i]), int(xs[i])
        if taken[y, x] or rng.random() > 0.2 + 0.8 * density[y, x] * (0.3 if path[y, x] else 1.0):
            continue
        taken[max(0, y - MOSS_SPACING):y + MOSS_SPACING + 1, max(0, x - MOSS_SPACING):x + MOSS_SPACING + 1] = True
        shape = rng.choice(TUFTS)
        if rng.random() < 0.5:
            # Mirrored, a tuft keeps its light on the left: no catch-light.
            shape = [row[::-1].replace("4", "3") for row in shape]
        for dy, row in enumerate(shape):
            for dx, ch in enumerate(row):
                ty, tx = y + dy, x + dx
                if ch != "." and ty < H and tx < W and floor[ty, tx]:
                    tuft[ty, tx] = int(ch)
    body = tuft > 0
    under = _shift(body, 0, 1) & ~body & floor
    canvas.ramp[under] = green
    canvas.step[under] = 0
    canvas.ramp[body] = green
    canvas.step[body] = tuft[body]
    for (y, x), (ramp, step) in plants:
        canvas.ramp[y, x], canvas.step[y, x] = ramp, step


def mat_plants(canvas: EnvCanvas, masks: dict) -> list:
    """The paint's own plants on the mats: big regions of lit foliage."""
    bright = (canvas.ramp == canvas.index("foliage")) & (canvas.step >= 2) & masks["mats"]
    keep = []
    for region in _regions(bright):
        if len(region) >= MOSS_KEEP_PLANT:
            keep += [((y, x), (int(canvas.ramp[y, x]), int(canvas.step[y, x]))) for y, x in region]
    return keep


def stamp_stripes(canvas: EnvCanvas, masks: dict, atlas: np.ndarray) -> None:
    """Hazard stripe cells from the tile art, texel for texel, each atlas
    colour mapped to its nearest ramp step."""
    bright = np.ones((TILE, TILE), bool)  # the stripes' amber is paint, but full strength
    for x, y, coords, on_floor in masks["stripes"]:
        tile = tile_pixels(atlas, coords)
        ramp, step = canvas.nearest(palette.to_oklab(tile[..., :3].astype(float)), bright,
                                    ramps=("steel", "hazard"))
        box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
        h, w = canvas.ramp[box].shape
        show = tile[:h, :w, 3] >= 128
        if on_floor:
            # A stripe painted on the deck goes under whatever stands on it.
            show &= ~masks["covered"][box]
        canvas.ramp[box] = np.where(show, ramp[:h, :w], canvas.ramp[box])
        canvas.step[box] = np.where(show, step[:h, :w], canvas.step[box])


def contact_shadow(canvas: EnvCanvas, masks: dict) -> None:
    """A hard shadow down-right of everything standing: two tiers, deeper
    within SHADOW_NEAR texels of the thing that casts it."""
    casters = masks["casters"]
    reach = np.zeros((H, W), bool)
    dx, dy = SHADOW_OFFSET
    for sy in range(dy + 1):
        for sx in range(dx + 1):
            reach |= _shift(casters, sx, sy)
    shade = reach & masks["plate"] & ~casters
    near = shade & _dilate(casters, SHADOW_NEAR)
    canvas.shift(shade & ~near, -1)
    canvas.shift(near, -2)


def calm_hazard(canvas: EnvCanvas, room_anchors, emissive: np.ndarray) -> None:
    """Stripes far from any anchor move onto the calmed hazard ramp, step for
    step, so the stripe pattern survives and only its volume drops."""
    stripes = canvas.ramp == canvas.index("hazard")
    near = np.zeros((H, W), bool)
    for ax, ay in room_anchors:
        x0, x1 = int(max(0, ax - HAZARD_CALM)), int(min(W, ax + HAZARD_CALM + 1))
        y0, y1 = int(max(0, ay - HAZARD_CALM)), int(min(H, ay + HAZARD_CALM + 1))
        near[y0:y1, x0:x1] = True
    canvas.ramp[stripes & ~near & ~emissive] = canvas.index("hazard_calm")


def vote_out_specks(canvas: EnvCanvas, mask: np.ndarray) -> None:
    """A texel unlike all eight neighbours takes their most common value."""
    code = canvas.code()
    padded = np.pad(code, 1, mode="edge")
    around = np.stack([padded[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
                       for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy])
    lonely = mask & (around != code[None]).all(axis=0)
    for y, x in zip(*np.nonzero(lonely)):
        values, counts = np.unique(around[:, y, x], return_counts=True)
        winner = int(values[counts.argmax()])
        canvas.ramp[y, x], canvas.step[y, x] = winner // 16, winner % 16


def deep_space(canvas: EnvCanvas, space: np.ndarray, seed: int) -> None:
    """Dark navy, a step lighter toward the top in ordered dither, and sparse
    single-texel stars of three brightnesses."""
    ys = np.arange(H, dtype=np.float32)[:, None] * np.ones((1, W), np.float32)
    threshold = (BAYER4[np.arange(H)[:, None] % 4, np.arange(W)[None, :] % 4] + 0.5) / 16.0
    upper = (1.0 - ys / H) > threshold
    sky = np.where(upper, 2, 1)
    void = canvas.index("void")
    canvas.ramp[space] = void
    canvas.step[space] = sky[space]
    rng = np.random.RandomState(seed)
    count = int(W * H * STAR_DENSITY)
    xs, sy = rng.randint(0, W, count), rng.randint(0, H, count)
    level = rng.choice(STAR_STEPS[0], count, p=STAR_STEPS[1])
    for x, y, lv in zip(xs, sy, level):
        if space[y, x]:
            canvas.step[y, x] = lv


# ---------------------------------------------------------------------------

def build_room(room: str, scene: str, layers: list[str], raw: Path, atlas: np.ndarray, seed: int):
    rgb = per_cell_median(patched_master(raw))
    masks = room_masks(scene, layers, atlas)
    emissive = emissive_mask(rgb, masks["luminous"]) & ~masks["space"]
    lab = palette.to_oklab(rgb)
    field = (masks["steel_floor"] | masks["wall"]) & ~masks["covered"] & ~emissive
    lab = de_light(lab, field, emissive)
    lab = pull_hues(lab, room, emissive)
    canvas = EnvCanvas(room)
    canvas.lock(lab, emissive)
    plants = mat_plants(canvas, masks)
    lay_plates(canvas, lab, masks, seed)
    lay_pen_mats(canvas, masks, seed + 1)
    grow_moss(canvas, room, masks, seed + 2, plants)
    stamp_stripes(canvas, masks, atlas)
    contact_shadow(canvas, masks)
    calm_hazard(canvas, anchors(scene), emissive)
    vote_out_specks(canvas, masks["wall"] & ~emissive)
    deep_space(canvas, masks["space"], seed + 100)
    return canvas, lab, masks


def check(img: np.ndarray, name: str) -> None:
    colours = len(np.unique(img.reshape(-1, 3), axis=0))
    blocks = img.reshape(H, OUT_SCALE, W, OUT_SCALE, 3)
    uniform = (blocks == blocks[:, :1, :, :1]).all(axis=(1, 3, 4)).mean()
    print("  %s: %d colours, %.1f%% uniform 2x2 blocks" % (name, colours, uniform * 100))
    assert colours <= MAX_COLOURS, (name, colours)
    assert uniform == 1.0, (name, uniform)


def fit(lab: np.ndarray, room: str) -> None:
    """Print ramps fitted to the de-lit paint: per hue family, the family's
    lightness quantiles and the median colour at each."""
    L, C, Hh = palette.lch(lab.reshape(-1, 3))
    a, b = lab.reshape(-1, 3)[:, 1], lab.reshape(-1, 3)[:, 2]
    families = {
        "steel": (C < 0.02) | ((C < 0.05) & (Hh >= 180) & (Hh < 330)),
        "warm": (C >= 0.02) & (C < 0.07) & (Hh >= 30) & (Hh < 120),
        "hazard": (C >= 0.07) & (Hh >= 40) & (Hh < 110),
        "foliage": (C >= 0.04) & (Hh >= 110) & (Hh < 178),
        "glass": (C >= 0.05) & (Hh >= 178) & (Hh < 245),
        "rust": (C >= 0.06) & ((Hh < 40) | (Hh >= 330)),
    }
    print("fit %s" % room)
    for name, m in families.items():
        if m.sum() < 50:
            continue
        qs = [1, 6, 18, 38, 60, 80, 92, 98.5] if name == "steel" else [4, 20, 40, 60, 80, 96]
        steps = []
        for lv in np.percentile(L[m], qs):
            near = m & (np.abs(L - lv) < 0.03)
            rgb = palette.from_oklab(np.array([lv, np.median(a[near]), np.median(b[near])]))
            steps.append(tuple(int(round(v)) for v in rgb))
        print("  %-8s %5.1f%% %s" % (name, m.mean() * 100, steps))


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    raw_dir = Path(args[0]) if args else MASTERS
    OUT.mkdir(parents=True, exist_ok=True)
    atlas = np.asarray(Image.open(ATLAS).convert("RGBA"))
    for index, (room, (scene, layers)) in enumerate(ROOMS.items()):
        raw = raw_dir / ("%s_backdrop_master.png" % room)
        if not raw.exists():
            print("missing %s" % raw)
            return 1
        canvas, lab, _masks = build_room(room, scene, layers, raw, atlas, seed=7 + index)
        if "--fit" in sys.argv:
            fit(lab, room)
            continue
        img = np.kron(canvas.rgb(), np.ones((OUT_SCALE, OUT_SCALE, 1), np.uint8))
        check(img, room)
        out = OUT / ("%s_backdrop.png" % room)
        Image.fromarray(img).save(out)
        print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
