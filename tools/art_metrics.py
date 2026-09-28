"""Numbers for the art, so a look is judged by measurement as well as by eye.

The studio review of 2026-09-24 set targets the eye cannot hold steady:

  backdrops   at most 64 colours per room; every 2x2 block of the 1280x720
              asset one colour (the paint sits on the 640x360 world grid).
              The growth ring's root mat (studio review, R2-02): moss over
              40-50% of every mat, no moss edge against the deck straight
              for more than 6 texels, no stamped repeat (the moss mask's
              autocorrelation has no peak above 0.5 within 12 texels), no
              green on a mat but the moss ramp, the moss darker on average
              than the trays' fronts, and no two trays side by side alike.
  captures    over the gameplay area (the 1280x720 frame minus the HUD plates
              and the caption line), using each pixel's brightest channel:
              median 35-45 of 255, 99th percentile at least 200, and the
              outer tenth of the frame (the corners' darkness) median at
              most 20. It also reports the share of pixels above 204, the
              light that should belong to the work, the player and the signs.
  plates      the store plates (studio review round 2, R2-01; capture_golden
              store mode, no HUD): the same targets over the whole frame, and
              the brightest 40x40 cell on the plate's subject (PLATE_SUBJECTS,
              screen px): the SEAL console in cargo, the current fitting or
              the lit bank beside it in the growth ring, DV-4's cell in
              holding.

Run:  .venv/Scripts/python.exe tools/art_metrics.py backdrops   (exit 1 on a failure)
      .venv/Scripts/python.exe tools/art_metrics.py captures build/screenshots/03_cargo_bay.png ...
      .venv/Scripts/python.exe tools/art_metrics.py plates build/golden/store   (exit 1 on a failure)
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BACKDROPS = ROOT / "assets" / "art" / "backdrops"
sys.path.insert(0, str(ROOT / "tools"))

MAX_COLOURS = 64
# HUD plates and text on a 1280x720 gameplay capture: (x0, y0, x1, y1).
HUD = [
    (0, 0, 320, 90),  # actions and alert plate
    (960, 0, 1280, 110),  # duties
    (470, 620, 810, 668),  # the prompt
    (300, 668, 980, 704),  # the ambient caption
]
TARGETS = {"median": (35, 45), "p99": (200, 255), "corners": (0, 20)}
# Where each store plate's subject sits in its frame (capture_golden
# STORE_SHOTS framing), screen px: any of the boxes.
PLATE_SUBJECTS = {
    "08_plate_bay.png": [(136, 296, 312, 472)],  # SEAL C-17's console
    "09_plate_ring.png": [(104, 256, 280, 432)],  # the dosing station
    "plate_holding.png": [(516, 328, 828, 632)],  # DV-4's cell
}
CELL = 40
MOSS_COVER = (0.40, 0.50)
MOSS_EDGE_RUN = 6
MOSS_REPEAT = 0.5
MOSS_REPEAT_REACH = 12
# A mat is a stretch of mat floor at least a tile's area: the slivers a
# fitting leaves against a wall (the dosing station's riser strip) are deck.
MOSS_MIN_MAT = 256


def backdrop_report(path: Path) -> dict:
    img = np.asarray(Image.open(path).convert("RGB"))
    h, w = img.shape[:2]
    colours = len(np.unique(img.reshape(-1, 3), axis=0))
    blocks = img[: h // 2 * 2, : w // 2 * 2].reshape(h // 2, 2, w // 2, 2, 3)
    uniform = float((blocks == blocks[:, :1, :, :1]).all(axis=(1, 3, 4)).mean())
    return {"colours": colours, "uniform_2x2": uniform}


def _luma(rgb: np.ndarray) -> np.ndarray:
    return rgb[..., 0] * 0.2126 + rgb[..., 1] * 0.7152 + rgb[..., 2] * 0.0722


def _in(img: np.ndarray, colours) -> np.ndarray:
    flat = img.reshape(-1, 3)
    table = np.array(sorted(set(tuple(c) for c in colours)), np.int32)
    hit = (flat[:, None, :] == table[None, :, :]).all(-1).any(-1)
    return hit.reshape(img.shape[:2])


def _straight_runs(moss: np.ndarray, deck: np.ndarray) -> int:
    """How many straight moss-against-deck edges run longer than
    MOSS_EDGE_RUN texels, on rows and on columns."""
    count = 0
    for m, d in ((moss, deck), (moss.T, deck.T)):
        for edge in (m[:-1] & d[1:], d[:-1] & m[1:]):
            for row in edge:
                run = 0
                for v in list(row) + [False]:
                    if v:
                        run += 1
                        continue
                    count += run > MOSS_EDGE_RUN
                    run = 0
    return count


def _repeat_peak(mask: np.ndarray) -> float:
    """The highest local peak of the mask's normalised autocorrelation at
    offsets 3..MOSS_REPEAT_REACH-1 texels: a stamp repeating at a fixed step
    shows up as one."""
    m = mask.astype(np.float64)
    m -= m.mean()
    if not m.any():
        return 0.0
    h, w = m.shape
    f = np.fft.rfft2(m, s=(2 * h, 2 * w))
    ac = np.fft.irfft2(f * np.conj(f), s=(2 * h, 2 * w))
    ac = np.fft.fftshift(ac) / ac[0, 0]
    cy, cx = h, w
    reach = MOSS_REPEAT_REACH
    best = 0.0
    for dy in range(-reach + 1, reach):
        for dx in range(-reach + 1, reach):
            if max(abs(dx), abs(dy)) < 3:
                continue
            v = ac[cy + dy, cx + dx]
            around = ac[cy + dy - 1:cy + dy + 2, cx + dx - 1:cx + dx + 2]
            if v >= around.max():
                best = max(best, float(v))
    return best


def moss_report() -> dict:
    """The growth ring's root mat and trays, measured on the backdrop at one
    texel per world pixel against the scene's own cells."""
    import build_backdrops as bb
    import palette
    room, (scene, layers) = "growth", bb.ROOMS["growth"]
    img = np.asarray(Image.open(BACKDROPS / "growth_backdrop.png").convert("RGB"))[::2, ::2].astype(np.int32)
    table = palette.ramps(room)
    atlas = np.asarray(Image.open(bb.ATLAS).convert("RGBA"))
    masks = bb.room_masks(scene, layers, atlas)
    moss = _in(img, table["moss"])
    deck = _in(img, table["steel"])
    green = _in(img, table["foliage"])
    mats = masks["mats"] & ~masks["covered"]
    report = {"mats": [], "straight": 0, "repeat": 0.0, "green_on_mat": 0}
    for part in bb._regions(mats, four=True):
        if len(part) < MOSS_MIN_MAT:
            continue
        ys, xs = np.array(part).T
        report["mats"].append(float(moss[ys, xs].mean()))
        box = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
        report["repeat"] = max(report["repeat"], _repeat_peak(moss[box] & mats[box]))
    # Moss against the deck it grows on - not against a tray or the wall.
    floor = (masks["floor_cells"] | masks["mats"]) & ~masks["covered"] & ~masks["wall"]
    report["straight"] = _straight_runs(moss & floor, deck & floor)
    report["green_on_mat"] = int((green & mats).sum())
    # The trays' fronts: each tray cell's rim and box (rows 9-15).
    front = np.zeros(moss.shape, bool)
    trays = {}
    for layer in layers:
        for (x, y), (_s, ax, ay, _a) in bb.cells(scene, layer).items():
            if (ax, ay) == bb.TRAY_DEAD or (ax, ay) in bb.TRAY_LIVE or (ax, ay) in bb.TRAY_MAT:
                front[y * bb.TILE + 9:(y + 1) * bb.TILE, x * bb.TILE:(x + 1) * bb.TILE] = True
                trays[(x, y)] = img[y * bb.TILE:y * bb.TILE + 11, x * bb.TILE:(x + 1) * bb.TILE]
    lum = _luma(img.astype(np.float64))
    report["moss_luma"] = float(lum[moss].mean()) if moss.any() else 0.0
    report["front_luma"] = float(lum[front].mean())
    report["twins"] = sum(1 for (x, y), a in trays.items()
                          if (x + 1, y) in trays and np.array_equal(a, trays[(x + 1, y)]))
    return report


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


def plate_report(path: Path) -> dict:
    """The capture targets over the whole frame, each corner's median, and
    where the brightest CELL x CELL cell is (a 20-px stride)."""
    value = np.asarray(Image.open(path).convert("RGB")).astype(np.float32).max(axis=-1)
    h, w = value.shape
    bx, by = int(w * 0.1), int(h * 0.1)
    quads = {"tl": value[:by, :bx], "tr": value[:by, -bx:], "bl": value[-by:, :bx], "br": value[-by:, -bx:]}
    best = (-1.0, 0, 0)
    for y in range(0, h - CELL + 1, 20):
        for x in range(0, w - CELL + 1, 20):
            mean = float(value[y:y + CELL, x:x + CELL].mean())
            if mean > best[0]:
                best = (mean, x, y)
    return {
        "median": float(np.median(value)),
        "p99": float(np.percentile(value, 99)),
        "corners": float(np.median(np.concatenate([q.ravel() for q in quads.values()]))),
        "quads": {k: float(np.median(q)) for k, q in quads.items()},
        "brightest": best,
    }


def main() -> int:
    if len(sys.argv) >= 3 and sys.argv[1] == "plates":
        ok = True
        for name, boxes in PLATE_SUBJECTS.items():
            path = Path(sys.argv[2]) / name
            if not path.exists():
                print("%-20s MISSING" % name)
                ok = False
                continue
            r = plate_report(path)
            _, bx, by = r["brightest"]
            centre = (bx + CELL / 2, by + CELL / 2)
            on_subject = any(x0 <= centre[0] <= x1 and y0 <= centre[1] <= y1 for x0, y0, x1, y1 in boxes)
            marks = {key: lo <= r[key] <= hi for key, (lo, hi) in TARGETS.items()}
            marks["subject"] = on_subject
            ok &= all(marks.values())
            print("%-20s median %5.1f  p99 %5.1f  corners %5.1f (%s)  brightest %.0f at (%d, %d)  | %s" % (
                name, r["median"], r["p99"], r["corners"],
                " ".join("%s %.0f" % kv for kv in r["quads"].items()), *r["brightest"],
                "OK" if all(marks.values()) else "FAIL (%s)" % ", ".join(k for k, v in marks.items() if not v)))
        return 0 if ok else 1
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
        m = moss_report()
        checks = {
            "cover": all(MOSS_COVER[0] <= c <= MOSS_COVER[1] for c in m["mats"]),
            "straight": m["straight"] == 0,
            "repeat": m["repeat"] <= MOSS_REPEAT,
            "green": m["green_on_mat"] == 0,
            "darker": m["moss_luma"] < m["front_luma"],
            "twins": m["twins"] == 0,
        }
        ok &= all(checks.values())
        print("growth root mat         cover %s  straight edges %d  repeat peak %.2f  green on mat %d"
              "  moss/front luma %.0f/%.0f  twin trays %d  %s" % (
                  "/".join("%.0f%%" % (c * 100) for c in m["mats"]), m["straight"], m["repeat"],
                  m["green_on_mat"], m["moss_luma"], m["front_luma"], m["twins"],
                  "OK" if all(checks.values()) else "FAIL (%s)" % ", ".join(k for k, v in checks.items() if not v)))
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
