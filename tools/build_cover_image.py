"""Build the itch.io cover image out of the game's own art.

Two constraints shape every decision here.

The store grid is the real audience. itch.io shows a cover at roughly half
size in browse listings, so a wide room shot turns to mush - the cover has to
be a tight crop with one focal point and a title that survives being halved.

And every pixel has to come from this repo. The art is procedurally generated
and logged in assets/provenance.csv, which is the game's legal footing if it is
ever sold; a generated or traced cover would throw that away for a picture the
game cannot back up anyway. So the cover is a 2x crop of a real frame, taken by
tools/capture_screenshots.gd, with type set on top of it.

Run:  .venv/Scripts/python.exe tools/build_cover_image.py
Out:  build/store/project-forge-cover-630x500.png
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "build" / "screenshots" / "08_plate_bay.png"
OUT_DIR = ROOT / "build" / "store"
OUT = OUT_DIR / "project-forge-cover-630x500.png"

SIZE = (630, 500)
# Framed on the inspector standing across the sealed lane: a dark figure with a
# lit slate, silhouetted against the hazard band, under the warning triangle and
# beside the seal's indicator lights. The plate is staged for this - photographed
# where the art gives him contrast, because in the aisle where he actually starts
# the shift he is dark on dark and the cover has no subject at all.
#
# A third of the cover's dimensions, so the crop triples with no resampling and
# the pixels stay pixels.
CROP = (216, 138, 426, 305)

TITLE_FONT = Path(r"C:\Windows\Fonts\ARIALNB.TTF")
LABEL_FONT = Path(r"C:\Windows\Fonts\consolab.ttf")

INK = (233, 238, 244)
AMBER = (223, 178, 84)
MUTED = (128, 156, 176)


def letterspaced(draw, xy, text, font, fill, spacing: float, anchor_center=True):
    """Pillow has no letter-spacing, and a title without it reads as a default."""
    widths = [draw.textlength(ch, font=font) for ch in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x, y = xy
    if anchor_center:
        x -= total / 2
    for ch, width in zip(text, widths):
        draw.text((x, y), ch, font=font, fill=fill)
        x += width + spacing
    return total


def gradient(size, top_alpha: int, bottom_alpha: int, start: float) -> Image.Image:
    """A bottom-weighted scrim. Type over unmodified pixel art is unreadable at
    thumbnail size; a flat overlay kills the art. This darkens where the words
    go and leaves the top of the frame alone."""
    width, height = size
    mask = Image.new("L", (1, height))
    for y in range(height):
        position = (y / height - start) / (1.0 - start)
        if position <= 0:
            value = top_alpha
        else:
            # Squared so the scrim arrives gently and lands hard.
            value = top_alpha + (bottom_alpha - top_alpha) * (position ** 2)
        mask.putpixel((0, y), int(value))
    return mask.resize((width, height))


def band(size, feather_top: int, feather_end: int, alpha: int) -> Image.Image:
    """A solid field for the type to sit on, feathered in at the top.

    A soft scrim alone is not enough: the bay has a hazard column running down
    exactly where the title is, and at any opacity gentle enough to keep the art
    alive, yellow stripes cut straight through the letters. Below the title
    there is nothing but dark shelving to protect, so the band costs nothing and
    the words become readable at every size.
    """
    width, height = size
    mask = Image.new("L", (1, height))
    span = max(1, feather_end - feather_top)
    for y in range(height):
        if y <= feather_top:
            value = 0
        elif y >= feather_end:
            value = alpha
        else:
            value = int(alpha * ((y - feather_top) / span) ** 1.6)
        mask.putpixel((0, y), value)
    return mask.resize((width, height))


def vignette(size, strength: int) -> Image.Image:
    width, height = size
    mask = Image.new("L", size, 0)
    draw = ImageDraw.Draw(mask)
    steps = 26
    for step in range(steps):
        inset = -int(width * 0.10) + int(step * width * 0.014)
        draw.rectangle(
            [inset, inset, width - inset, height - inset],
            outline=int(strength * (step / steps) ** 2),
            width=int(width * 0.03),
        )
    return mask


def build() -> Path:
    if not SOURCE.exists():
        raise SystemExit(
            "%s is missing - run tools/capture_screenshots.gd first" % SOURCE.name
        )

    frame = Image.open(SOURCE).convert("RGB").crop(CROP)
    cover = frame.resize(SIZE, Image.NEAREST)

    # The bay is already dark; this is only enough to stop the hazard yellow
    # from competing with the title.
    cover = Image.eval(cover, lambda value: int(value * 0.90))

    scrim = Image.new("RGB", SIZE, (5, 8, 12))
    cover = Image.composite(scrim, cover, gradient(SIZE, 0, 120, 0.40))
    cover = Image.composite(scrim, cover, band(SIZE, 296, 366, 243))
    cover = Image.composite(scrim, cover, vignette(SIZE, 150))

    draw = ImageDraw.Draw(cover)
    title_font = ImageFont.truetype(str(TITLE_FONT), 66)
    # Two label sizes close enough to read as one level are not a hierarchy;
    # the jump has to be visible or the rule earns nothing.
    sub_font = ImageFont.truetype(str(LABEL_FONT), 17)
    tag_font = ImageFont.truetype(str(LABEL_FONT), 13)

    centre = SIZE[0] // 2
    letterspaced(draw, (centre, 348), "PROJECT FORGE", title_font, INK, 2.5)

    draw.line([(centre - 116, 419), (centre + 116, 419)], fill=(86, 108, 126), width=1)
    letterspaced(draw, (centre, 433), "A DUTY ROUTE MYSTERY", sub_font, MUTED, 3.4)

    # Kept clear of the bottom edge: itch.io crops nothing, but type pressed
    # against a border reads as an accident.
    letterspaced(draw, (centre, 464), "BAY C  ·  LANE 2  ·  CLEAR", tag_font, AMBER, 2.6)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    cover.save(OUT)

    # The grid is where this is judged, so prove it there too.
    thumb = cover.resize((315, 250), Image.LANCZOS)
    thumb.save(OUT_DIR / "project-forge-cover-thumbnail-315x250.png")
    return OUT


if __name__ == "__main__":
    print("wrote", build())
