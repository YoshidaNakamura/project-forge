"""Cut the speaker portraits out of the AI portrait sheet.

Input: art_masters/portraits_master.png - one Gemini image holding all three
portraits side by side in matching frames (generated as one sheet so the
style cannot drift between characters; founder accepted AI art 2026-09-11).

Each portrait is found by scanning for its frame against the sheet's white
margin, cut inside the steel border, squared on the face and watermark
patched. Then it is made pixel art on the interface's grid (studio review
round 2, R2-05): box-averaged (no Lanczos) to 160x160 and then exactly 2:1
to 80x80 - one texel per canvas pixel, drawn nearest in the dialogue's
80x80 slot, so a texel is the same 2x2 screen pixels as the font's and the
sprites' (at 160 the faces had twice the density of everything round
them) - and its colours cut to a palette of PALETTE seeded from that
character's sprite ramps and portrait rim (k-means in OKLab, so the palette
settles on the painting while staying the sprite's), mapped with no
dither, stray single pixels voted out, then hand-fixed where the halving
lost a feature (FIXES: texel, and the texel whose colour it takes). The
shift log's 24x24 face is boxed down and mapped to the same palette.

Run: .venv/Scripts/python.exe tools/build_portraits.py
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_cast_hd  # noqa: E402
import palette  # noqa: E402
MASTER = ROOT / "art_masters" / "portraits_master.png"
OUT = ROOT / "assets" / "art" / "portraits"
NAMES = ["mara", "rask", "holm"]
MASTER_SIZE = 160  # boxed to this first, then exactly 2:1
SIZE = 80  # one texel per canvas pixel: the dialogue's 80x80 slot
THUMB = 24
BORDER_INSET = 16   # the drawn steel frame, measured on the sheet
PALETTE = 30
SEED_MATERIALS = ("skin", "hair", "top", "accent", "glow", "white")
KMEANS_ROUNDS = 12
# Hand fixes at 80x80, per character: (x, y) takes the colour at (sx, sy).
# Mara's right eye lost its white to the halving; the left kept it.
FIXES = {
    "mara": [((50, 30), (38, 30))],
}


def frame_spans(sheet: Image.Image) -> list[tuple[int, int]]:
    """Columns where a frame is, found as runs of non-white columns."""
    gray = sheet.convert("L")
    w, h = gray.size
    mid = [gray.getpixel((x, h // 2)) for x in range(w)]
    spans, start = [], None
    for x, v in enumerate(mid):
        dark = v < 200
        if dark and start is None:
            start = x
        elif not dark and start is not None:
            if x - start > 200:
                spans.append((start, x))
            start = None
    if start is not None and w - start > 200:
        spans.append((start, w))
    return spans


def frame_rows(sheet: Image.Image, x0: int, x1: int) -> tuple[int, int]:
    gray = sheet.convert("L")
    cx = (x0 + x1) // 2
    col = [gray.getpixel((cx, y)) for y in range(gray.size[1])]
    rows = [y for y, v in enumerate(col) if v < 200]
    return rows[0], rows[-1] + 1


def patch_watermark(img: Image.Image) -> Image.Image:
    """The generator's sparkle sits in the bottom-right corner of the last
    portrait, over the wall beside the shoulder. The wall directly above it
    is the same surface; the shoulder to its left is not."""
    w, h = img.size
    box = (w - 80, h - 110, w - 16, h - 44)
    patch = img.crop((box[0], box[1] - 90, box[2], box[3] - 90))
    img.paste(patch, box[:2])
    return img


def seeds(name: str) -> np.ndarray:
    """The palette's starting colours: the character's sprite ramps and the
    rim light the portrait is lit with, as OKLab."""
    ramps = build_cast_hd.CAST[name]
    colours = []
    for material in SEED_MATERIALS:
        for tone in (-2, -1, 0, 1, 2):
            rgb = tuple(ramps[material][tone][:3])
            if rgb not in colours:
                colours.append(rgb)
    colours.append(tuple(build_cast_hd.RIM[name][0]))
    colours.append(build_cast_hd.OUTLINE_DARK)
    return palette.to_oklab(np.array(colours[:PALETTE], float))


def fit_palette(lab: np.ndarray, start: np.ndarray) -> np.ndarray:
    """Lloyd's k-means from the seeds; a centre nothing chose keeps its seed."""
    centres = start.copy()
    for _ in range(KMEANS_ROUNDS):
        d = ((lab[:, None, :] - centres[None, :, :]) ** 2).sum(-1)
        nearest = d.argmin(axis=1)
        for k in range(len(centres)):
            members = lab[nearest == k]
            if len(members):
                centres[k] = members.mean(axis=0)
    return centres


def quantize(img: Image.Image, centres: np.ndarray) -> np.ndarray:
    """Every pixel to its nearest palette colour in OKLab, no dither."""
    rgb = np.asarray(img.convert("RGB")).astype(float)
    lab = palette.to_oklab(rgb.reshape(-1, 3))
    nearest = ((lab[:, None, :] - centres[None, :, :]) ** 2).sum(-1).argmin(axis=1)
    return nearest.reshape(rgb.shape[:2])


def halve(index: np.ndarray, centres: np.ndarray) -> np.ndarray:
    """2x2 blocks to one pixel: the block's commonest colour, ties to the
    darkest, so one-pixel lines (frames, lids, the mouth) are kept."""
    lightness = centres[:, 0]
    h, w = index.shape
    out = np.zeros((h // 2, w // 2), index.dtype)
    for y in range(h // 2):
        for x in range(w // 2):
            block = index[2 * y:2 * y + 2, 2 * x:2 * x + 2].ravel()
            values, counts = np.unique(block, return_counts=True)
            best = counts.max()
            tied = values[counts == best]
            out[y, x] = tied[lightness[tied].argmin()]
    return out


def vote_out_specks(index: np.ndarray) -> np.ndarray:
    """A pixel unlike all eight neighbours takes their commonest colour."""
    out = index.copy()
    h, w = index.shape
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            around = [index[y + dy, x + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
            if all(v != index[y, x] for v in around):
                values, counts = np.unique(around, return_counts=True)
                out[y, x] = values[counts.argmax()]
    return out


def render(index: np.ndarray, centres: np.ndarray) -> Image.Image:
    rgb = np.clip(np.round(palette.from_oklab(centres)), 0, 255).astype(np.uint8)
    return Image.fromarray(rgb[index])


def main() -> int:
    sheet = Image.open(MASTER).convert("RGB")
    spans = frame_spans(sheet)
    assert len(spans) == 3, spans
    OUT.mkdir(parents=True, exist_ok=True)
    for index, (x0, x1) in enumerate(spans):
        y0, y1 = frame_rows(sheet, x0, x1)
        inner = sheet.crop((x0 + BORDER_INSET, y0 + BORDER_INSET, x1 - BORDER_INSET, y1 - BORDER_INSET))
        if index == 2:
            inner = patch_watermark(inner)
        # Square on the face: full width, top-aligned (heads sit high).
        side = min(inner.size)
        left = (inner.size[0] - side) // 2
        square = inner.crop((left, 0, left + side, side))
        name = NAMES[index]
        large = square.resize((MASTER_SIZE, MASTER_SIZE), Image.BOX).resize((SIZE, SIZE), Image.BOX)
        lab = palette.to_oklab(np.asarray(large).astype(float).reshape(-1, 3))
        centres = fit_palette(lab, seeds(name))
        pixels = vote_out_specks(quantize(large, centres))
        for (x, y), (sx, sy) in FIXES.get(name, []):
            pixels[y, x] = pixels[sy, sx]
        out = OUT / ("%s.png" % name)
        render(pixels, centres).save(out)
        # The shift log's inline face: small enough to sit beside a name,
        # boxed down and mapped to the same palette, drawn 1:1 with nearest
        # filtering next to the pixel font.
        thumb = OUT / ("%s_thumb.png" % name)
        render(quantize(square.resize((THUMB, THUMB), Image.BOX), centres), centres).save(thumb)
        print("  %s: %d colours" % (name, len(np.unique(pixels))))
        print("wrote %s + %s from frame x %d..%d y %d..%d" % (out.name, thumb.name, x0, x1, y0, y1))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
