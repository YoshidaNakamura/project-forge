"""The title screen wears the game itself.

The title's backdrop was a crop of the AI key-art master - a hall of crates
under arches the game never shows, near-black, off the pixel grid. It is now
the cargo bay as the game draws it (studio review round 2, R2-01; re-staged
in round 3, R3-04): chapter 1's case in one frame - the auditor under the
empty cradle 2-4, facing west along the melt line, under a warm pool, the
clean B6 containers over the slot, the boot prints beside it and the
gallery's three figures along the top - shot in engine by
tools/capture_golden.gd's store mode (the key_cargo pose) at the follow
zoom - four screen pixels a world pixel - and stitched to 1288x724 with no
resampling.

The title drifts the art by whole canvas pixels (studio review, TECH-01), so
the art is a little larger than the screen: 1288x724, 644x362 canvas pixels
at two screen pixels each. This checks the capture - the size, and that at
least UNIFORM of its 4x4 blocks are one colour (the room's texels; the cast
and signs are the rest) - and writes it as it is. The title's scrim does the
darkening for the type.

Run: godot --path . --audio-driver Dummy --script res://tools/capture_golden.gd -- <label> store
     .venv/Scripts/python.exe tools/build_title_art.py [label]   (default: store)
Out: assets/art/title_backdrop_key.png
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
# The golden label the capture was shot under: build/golden/<label>/key_cargo.png.
LABEL = sys.argv[1] if len(sys.argv) > 1 else "store"
SOURCE = ROOT / "build" / "golden" / LABEL / "key_cargo.png"
OUT = ROOT / "assets" / "art" / "title_backdrop_key.png"
SIZE = (1288, 724)
UNIFORM = 0.98


def uniform_blocks(img: Image.Image, block: int = 4) -> float:
    """The share of block x block cells (on the image's own grid) that are
    one colour."""
    a = np.asarray(img.convert("RGB")).astype(np.int16)
    h, w = (a.shape[0] // block) * block, (a.shape[1] // block) * block
    cells = a[:h, :w].reshape(h // block, block, w // block, block, 3)
    spread = cells.max(axis=(1, 3)) - cells.min(axis=(1, 3))
    return float((spread.max(axis=-1) == 0).mean())


def main() -> int:
    if not SOURCE.exists():
        print("no capture at %s - run capture_golden.gd in store mode first" % SOURCE)
        return 1
    art = Image.open(SOURCE).convert("RGB")
    if art.size != SIZE:
        print("the capture is %dx%d, not %dx%d" % (*art.size, *SIZE))
        return 1
    share = uniform_blocks(art)
    print("4x4 blocks one colour: %.2f%%" % (share * 100))
    if share < UNIFORM:
        print("under %.0f%%: the capture is off the room's grid" % (UNIFORM * 100))
        return 1
    art.save(OUT)
    print("wrote %s" % OUT)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
