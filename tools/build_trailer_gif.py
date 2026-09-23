"""Assemble the store page's moving picture from tools/capture_trailer.gd.

itch.io plays an animated GIF in the screenshot row, and a still cannot show
what the room does - the lamplight, a walk, the ring that answers a commit,
the evidence card and the log line. The frames are captured at 1280x720; the GIF is the
game's own 640x360 (an exact half, so the pixel text stays crisp) at 10 fps,
quantised against one 128-colour palette drawn from frames across the whole
clip, so colours do not crawl from frame to frame. No dithering: dither
noise on dark pixel art reads as grain, and costs size. itch.io refuses
screenshots over 3 MB, and a camera that moves in every frame compresses
badly - the clip is six seconds, and the build stops if it comes out over.

Run after the capture:
    .venv/Scripts/python.exe tools/build_trailer_gif.py
Out: build/store/project-forge-gameplay-640x360.gif
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
FRAMES = ROOT / "build" / "trailer"
OUT = ROOT / "build" / "store" / "project-forge-gameplay-640x360.gif"
SIZE = (640, 360)
FPS = 10
COLORS = 128
LIMIT_MB = 3.0
HOLD_LAST = 1.2  # seconds the final frame holds before the loop


def main() -> int:
    paths = sorted(FRAMES.glob("frame_*.png"))
    if not paths:
        print("no frames in %s - run tools/capture_trailer.gd first" % FRAMES)
        return 1
    frames = [Image.open(p).convert("RGB").resize(SIZE, Image.LANCZOS) for p in paths]
    # The room fades in from black; a loop that opens on black frames reads as
    # a stall. Start on the first frame with the room in it.
    while len(frames) > 1 and max(frames[0].convert("L").getextrema()) < 24:
        frames.pop(0)
    # One palette for the whole clip: sample frames spread across it.
    step = max(1, len(frames) // 8)
    samples = frames[::step]
    strip = Image.new("RGB", (SIZE[0], SIZE[1] * len(samples)))
    for index, frame in enumerate(samples):
        strip.paste(frame, (0, SIZE[1] * index))
    palette = strip.quantize(colors=COLORS, method=Image.Quantize.MEDIANCUT)
    indexed = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
    durations = [int(1000 / FPS)] * len(indexed)
    durations[-1] = int(HOLD_LAST * 1000)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    indexed[0].save(
        OUT, save_all=True, append_images=indexed[1:], duration=durations, loop=0, optimize=True,
    )
    megabytes = OUT.stat().st_size / 1e6
    print("wrote %s (%d frames, %.2f MB)" % (OUT, len(indexed), megabytes))
    if megabytes > LIMIT_MB:
        print("over itch.io's %.0f MB screenshot limit - shorten the clip" % LIMIT_MB)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
