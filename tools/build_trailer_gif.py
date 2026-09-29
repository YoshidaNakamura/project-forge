"""Assemble the store page's moving picture from tools/capture_trailer.gd.

itch.io plays an animated GIF in the screenshot row, and a still cannot show
what the room does - the lamplight, a walk, the ring that answers a commit,
the evidence card and the log line. The frames are captured at 1280x720; the
GIF is the game's own 640x360 - the capture's 2x2 blocks picked, not
resampled, so the pixel text stays crisp - at 10 fps, quantised against one
palette drawn from frames across the whole clip, so colours do not crawl
from frame to frame. No dithering: dither noise on dark pixel art reads as
grain, and costs size.

The palette is cut in two (studio review round 3, R3-04): the frames are
about 99% night blues, and one median cut over them spent every entry on
navy - the amber commit language, the cyan SEAL sign and the worker's jacket
all came out grey (chroma at the saturated pixels fell to 18% of the
source's). Now the saturated pixels get their own cut, so the accents keep
their hue, and the build measures the loss and refuses a grey GIF.

itch.io refuses screenshots over 3 MB, and a camera that moves in every frame
compresses badly - the clip is six seconds, and the build stops if it comes
out over.

Run after the capture:
    .venv/Scripts/python.exe tools/build_trailer_gif.py
Out: build/store/project-forge-gameplay-640x360.gif
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageSequence

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
FRAMES = ROOT / "build" / "trailer"
OUT = ROOT / "build" / "store" / "project-forge-gameplay-640x360.gif"
SIZE = (640, 360)
FPS = 10
COLORS = 256
# Entries kept for the saturated pixels. They are a few percent of the frame;
# a shared cut gives them nothing.
SATURATED_COLORS = 88
# OKLab chroma above which a pixel counts as coloured rather than a shade of
# the night. The steel ramps sit under 0.04; hazard, glass and the jackets
# above 0.07.
SATURATED_ABOVE = 0.05
LIMIT_MB = 3.0
HOLD_LAST = 1.2  # seconds the final frame holds before the loop
# The gates: chroma kept at the source's coloured pixels, and a warm entry in
# every frame (the amber the game is built on).
MIN_CHROMA_RATIO = 0.80
GATE_ABOVE = 0.06
WARM_MARGIN = 20


def chroma(pixels: np.ndarray) -> np.ndarray:
    lab = palette.to_oklab(pixels.astype(np.float64).reshape(-1, 3))
    return np.hypot(lab[:, 1], lab[:, 2])


def cut(pixels: np.ndarray, colors: int) -> list[tuple[int, int, int]]:
    """A median cut over loose pixels: laid into a strip image for Pillow."""
    if pixels.size == 0 or colors <= 0:
        return []
    uniq = np.unique(pixels.reshape(-1, 3), axis=0)
    if len(uniq) <= colors:
        return [tuple(int(v) for v in row) for row in uniq]
    width = 1024
    rows = -(-len(pixels) // width)
    padded = np.zeros((rows * width, 3), dtype=np.uint8)
    padded[: len(pixels)] = pixels
    padded[len(pixels):] = pixels[-1]
    strip = Image.fromarray(padded.reshape(rows, width, 3), "RGB")
    quantised = strip.quantize(colors=colors, method=Image.Quantize.MEDIANCUT)
    flat = quantised.getpalette()[: colors * 3]
    used = np.unique(np.asarray(quantised))
    return [tuple(flat[int(i) * 3: int(i) * 3 + 3]) for i in used]


def build_palette(samples: list[Image.Image]) -> Image.Image:
    pixels = np.concatenate([np.asarray(s, dtype=np.uint8).reshape(-1, 3) for s in samples])
    coloured = chroma(pixels) > SATURATED_ABOVE
    entries = cut(pixels[coloured], SATURATED_COLORS)
    entries += cut(pixels[~coloured], COLORS - len(entries))
    flat: list[int] = []
    for entry in entries:
        flat.extend(entry)
    flat += [0] * (768 - len(flat))
    holder = Image.new("P", (1, 1))
    holder.putpalette(flat)
    return holder


def check(indexed: list[Image.Image], frames: list[Image.Image]) -> list[str]:
    problems: list[str] = []
    step = max(1, len(frames) // 4)
    for index in range(0, len(frames), step):
        source = np.asarray(frames[index], dtype=np.uint8).reshape(-1, 3)
        result = np.asarray(indexed[index].convert("RGB"), dtype=np.uint8).reshape(-1, 3)
        mask = chroma(source) > GATE_ABOVE
        if not mask.any():
            continue
        ratio = float(chroma(result[mask]).mean() / chroma(source[mask]).mean())
        colours = np.unique(result, axis=0).astype(int)
        warm = int(((colours[:, 0] - colours[:, 2]) >= WARM_MARGIN).sum())
        print("  frame %2d: chroma kept %.2f, warm entries %d, colours %d" % (index, ratio, warm, len(colours)))
        if ratio < MIN_CHROMA_RATIO:
            problems.append("frame %d keeps %.0f%% of its chroma (under %.0f%%)" % (index, ratio * 100, MIN_CHROMA_RATIO * 100))
        if warm == 0:
            problems.append("frame %d has no warm colour" % index)
    return problems


def main() -> int:
    paths = sorted(FRAMES.glob("frame_*.png"))
    if not paths:
        print("no frames in %s - run tools/capture_trailer.gd first" % FRAMES)
        return 1
    # The captures are the 640x360 canvas at 2x: NEAREST takes one pixel of
    # each 2x2 block. A resampling filter averaged the few off-grid pixels
    # into blur, and the export lint bans those filters in a builder.
    frames = [Image.open(p).convert("RGB").resize(SIZE, Image.NEAREST) for p in paths]
    # The room fades in from black; a loop that opens on black frames reads as
    # a stall. Start on the first frame with the room in it.
    while len(frames) > 1 and max(frames[0].convert("L").getextrema()) < 24:
        frames.pop(0)
    # One palette for the whole clip: sample frames spread across it.
    step = max(1, len(frames) // 8)
    samples = frames[::step]
    shared = build_palette(samples)
    indexed = [f.quantize(palette=shared, dither=Image.Dither.NONE) for f in frames]
    durations = [int(1000 / FPS)] * len(indexed)
    durations[-1] = int(HOLD_LAST * 1000)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    indexed[0].save(
        OUT, save_all=True, append_images=indexed[1:], duration=durations, loop=0, optimize=True,
    )
    megabytes = OUT.stat().st_size / 1e6
    print("wrote %s (%d frames, %.2f MB)" % (OUT, len(indexed), megabytes))
    # Read the file back: the gate judges what itch will show, not the frames
    # in memory.
    written = [f.convert("RGB") for f in ImageSequence.Iterator(Image.open(OUT))]
    problems = check(written, frames)
    if megabytes > LIMIT_MB:
        problems.append("%.2f MB is over itch.io's %.0f MB screenshot limit - shorten the clip" % (megabytes, LIMIT_MB))
    for problem in problems:
        print("FAIL: " + problem)
    if problems:
        return 1
    print("GIF_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
