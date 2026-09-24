"""The title screen wears the key art.

Store cover and title screen should be the same room at the same night -
players recognise the page they came from. Crops the 16:9 upper region of
the AI key-art master (dark sky zone keeps the wordmark legible), darkens it
a touch, and adds a corner vignette.

The title drifts the art by whole canvas pixels (studio review, TECH-01 - it
used to swell it by a few per cent, which drew its texels at uneven widths),
so the art is built a little larger than the screen - SIZE, 644x362 canvas
pixels at two texels each - and box-averaged from the master, not Lanczos'd.

Run: .venv/Scripts/python.exe tools/build_title_art.py
Out: assets/art/title_backdrop_key.png
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SIZE = (1288, 724)


def main() -> int:
    master = Image.open(ROOT / "art_masters" / "cover_master.png").convert("RGB")
    width, height = master.size  # 1152x928
    crop_h = round(width * SIZE[1] / SIZE[0])
    art = master.crop((0, 0, width, crop_h)).resize(SIZE, Image.BOX)

    # Darken for type: multiply toward the game's night blue, stronger at the
    # top where the title sits.
    overlay = Image.new("RGB", art.size, (10, 13, 20))
    art = Image.blend(art, overlay, 0.30)

    vignette = Image.new("L", art.size, 0)
    draw = ImageDraw.Draw(vignette)
    steps = 70
    for i in range(steps):
        alpha = int(80 * (1.0 - i / steps))
        x0, y0 = i * 6, i * 3
        x1, y1 = art.size[0] - 1 - x0, art.size[1] - 1 - y0
        if x1 <= x0 or y1 <= y0:
            break
        draw.rectangle([x0, y0, x1, y1], outline=alpha)
    art = Image.composite(Image.new("RGB", art.size, (4, 6, 10)), art, vignette)

    out = ROOT / "assets" / "art" / "title_backdrop_key.png"
    art.save(out)
    print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
