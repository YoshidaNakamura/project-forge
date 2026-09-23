"""Numbers for the art, so a look is judged by measurement as well as by eye.

The studio review of 2026-09-24 set targets the eye cannot hold steady:

  backdrops   at most 64 colours per room; every 2x2 block of the 1280x720
              asset one colour (the paint sits on the 640x360 world grid).
  captures    over the gameplay area (the 1280x720 frame minus the HUD plates
              and the caption line), using each pixel's brightest channel:
              median 35-45 of 255, 99th percentile at least 200, and the
              outer tenth of the frame (the corners' darkness) median at
              most 20. It also reports the share of pixels above 204, the
              light that should belong to the work, the player and the signs.

Run:  .venv/Scripts/python.exe tools/art_metrics.py backdrops
      .venv/Scripts/python.exe tools/art_metrics.py captures build/screenshots/03_cargo_bay.png ...
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BACKDROPS = ROOT / "assets" / "art" / "backdrops"

MAX_COLOURS = 64
# HUD plates and text on a 1280x720 gameplay capture: (x0, y0, x1, y1).
HUD = [
    (0, 0, 320, 90),  # actions and alert plate
    (960, 0, 1280, 110),  # duties
    (470, 620, 810, 668),  # the prompt
    (300, 668, 980, 704),  # the ambient caption
]
TARGETS = {"median": (35, 45), "p99": (200, 255), "corners": (0, 20)}


def backdrop_report(path: Path) -> dict:
    img = np.asarray(Image.open(path).convert("RGB"))
    h, w = img.shape[:2]
    colours = len(np.unique(img.reshape(-1, 3), axis=0))
    blocks = img[: h // 2 * 2, : w // 2 * 2].reshape(h // 2, 2, w // 2, 2, 3)
    uniform = float((blocks == blocks[:, :1, :, :1]).all(axis=(1, 3, 4)).mean())
    return {"colours": colours, "uniform_2x2": uniform}


def capture_report(path: Path) -> dict:
    img = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    h, w = img.shape[:2]
    value = img.max(axis=-1)
    play = np.ones((h, w), bool)
    sx, sy = w / 1280.0, h / 720.0
    for x0, y0, x1, y1 in HUD:
        play[int(y0 * sy):int(y1 * sy), int(x0 * sx):int(x1 * sx)] = False
    edge = np.zeros((h, w), bool)
    bx, by = int(w * 0.1), int(h * 0.1)
    edge[:by, :] = edge[-by:, :] = True
    edge[:, :bx] = edge[:, -bx:] = True
    corners = np.zeros((h, w), bool)
    corners[:by, :bx] = corners[:by, -bx:] = corners[-by:, :bx] = corners[-by:, -bx:] = True
    v = value[play]
    return {
        "median": float(np.median(v)),
        "p99": float(np.percentile(v, 99)),
        "above_204": float((v > 204).mean()),
        "edge_median": float(np.median(value[edge & play])),
        "corners": float(np.median(value[corners & play])),
    }


def main() -> int:
    if len(sys.argv) < 2 or sys.argv[1] not in ("backdrops", "captures"):
        print(__doc__)
        return 2
    ok = True
    if sys.argv[1] == "backdrops":
        for path in sorted(BACKDROPS.glob("*_backdrop.png")):
            r = backdrop_report(path)
            good = r["colours"] <= MAX_COLOURS and r["uniform_2x2"] == 1.0
            ok &= good
            print("%-22s %3d colours  %5.1f%% uniform 2x2  %s" % (
                path.name, r["colours"], r["uniform_2x2"] * 100, "OK" if good else "FAIL"))
    else:
        for arg in sys.argv[2:]:
            r = capture_report(Path(arg))
            marks = []
            for key, (lo, hi) in TARGETS.items():
                marks.append("%s %s" % (key, "ok" if lo <= r[key] <= hi else "off"))
            print("%-26s median %5.1f  p99 %5.1f  >204 %5.2f%%  edge %5.1f  corners %5.1f  | %s" % (
                Path(arg).name, r["median"], r["p99"], r["above_204"] * 100, r["edge_median"],
                r["corners"], ", ".join(marks)))
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
