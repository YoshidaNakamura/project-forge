"""Cut the speaker portraits out of the AI portrait sheet.

Input: art_masters/portraits_master.png - one Gemini image holding all three
portraits side by side in matching frames (generated as one sheet so the
style cannot drift between characters; founder accepted AI art 2026-09-11).

Each portrait is found by scanning for its frame against the sheet's white
margin, cut inside the steel border, squared on the face, watermark patched,
and stored at 160x160 - drawn at 80x80 in the 640x360 frame, which is exactly
1:1 with screen pixels at the shipped 2x window scale.

Run: .venv/Scripts/python.exe tools/build_portraits.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MASTER = ROOT / "art_masters" / "portraits_master.png"
OUT = ROOT / "assets" / "art" / "portraits"
NAMES = ["mara", "rask", "holm"]
SIZE = 160
THUMB = 24
BORDER_INSET = 16   # the drawn steel frame, measured on the sheet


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
        out = OUT / ("%s.png" % NAMES[index])
        square.resize((SIZE, SIZE), Image.LANCZOS).save(out)
        # The shift log's inline face: small enough to sit beside a name,
        # downsampled well here so it can be drawn 1:1 with nearest filtering
        # next to the pixel font without either going soft.
        thumb = OUT / ("%s_thumb.png" % NAMES[index])
        square.resize((THUMB, THUMB), Image.LANCZOS).save(thumb)
        print("wrote %s + %s from frame x %d..%d y %d..%d" % (out.name, thumb.name, x0, x1, y0, y1))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
