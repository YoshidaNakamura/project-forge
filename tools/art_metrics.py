"""Numbers for the art, so a look is judged by measurement as well as by eye.

The studio review of 2026-09-24 set targets the eye cannot hold steady:

  backdrops   at most 64 colours per room; every 2x2 block of the 1280x720
              asset one colour (the paint sits on the 640x360 world grid).
              Each room's four darkest steel steps at least
              palette.DARK_STEP_GAP OKLab L apart (round 4, the night pairs).
              The bay's case (round 3, R3-03; build_backdrops.CASE_*): a
              rust-1 melt line dead straight on one deck row from the empty
              cradle's frame to the hatch, its longest unbroken run at least
              CASE_LINE_RUN texels (a frond hanging over the deck may cross
              it); at least CASE_PRINT_PAIRS boot-print pairs - 2x3 blocks of
              one steel step standing above the deck round them, two within
              a stride - with a texel within CASE_PRINT_REACH of
              the line; no ochre texel (OKLab chroma at least OCHRE_CHROMA at
              hue OCHRE_HUE) on any container's face - the status lamp is
              room_life's, drawn above the paint; and the seal's warm band
              unbroken on its rows where the console does not stand.
              The growth ring's root mat (studio review, R2-02): moss over
              40-50% of every mat, no moss edge against the deck straight
              for more than 6 texels, no stamped repeat (the moss mask's
              autocorrelation has no peak above 0.5 within 12 texels), no
              green on a mat but the moss ramp, the moss darker on average
              than the trays' fronts, and no two trays side by side alike.
  captures    over the gameplay area (the 1280x720 frame minus the HUD plates
              and the caption line), in Rec.709 luma (round 3, R3-07: the
              brightest channel read ~35 on these blue frames where luma
              was ~23): median 28-38 of 255, 99th percentile at least 170,
              and the outer tenth of the frame (the corners' darkness)
              median at most 14. It also reports the share of pixels above
              204, the light that should belong to the work, the player and
              the signs. Shots named for it get more: deck separation - the
              three commonest luma values in a window of unlit deck
              (DECK_WINDOWS) at least DECK_SEPARATION apart, so plates,
              seams and lips are not one black; the cast's floor - a named
              NPC's median at least CAST_FLOOR_LUMA over the deck beside
              them (CAST_FLOOR); and the bay's brightness order - the pipe
              run's mean luma at most PIPE_SHARE of the subject pool's
              (BRIGHTNESS_ORDER: 03 and the key art). All of these print
              PASS or WARN and never fail the run this round: the luma
              targets wait on a night lift the founder decides with
              before/after pairs.
  plates      the store plates (studio review round 2, R2-01; capture_golden
              store mode, no HUD): the luma targets over the whole frame
              (PASS/WARN, as above) and - enforced - the brightest 40x40
              cell on the plate's subject (PLATE_SUBJECTS, screen px): the
              SEAL console in cargo, the dosing station in the growth ring,
              DV-4's cell in holding.

Run:  .venv/Scripts/python.exe tools/art_metrics.py backdrops   (exit 1 on a failure)
      .venv/Scripts/python.exe tools/art_metrics.py captures build/screenshots/03_cargo_bay.png ...
      .venv/Scripts/python.exe tools/art_metrics.py plates build/golden/store   (exit 1 when a subject is not the brightest cell)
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
# Luma targets (R3-07); they were 35-45 / 200 / 20 on the brightest channel.
TARGETS = {"median": (28, 38), "p99": (170, 255), "corners": (0, 14)}
# Whole-room shots: a window of unlit deck, screen px, whose three commonest
# luma values should sit at least DECK_SEPARATION apart - at one to three
# apart the plates, seams and lips are one black.
DECK_WINDOWS = {"12_room_cargo_whole.png": (400, 470, 520, 560)}
DECK_SEPARATION = 4
# A named NPC at the establishing zoom and the open deck beside them, screen
# px: the cast needs a floor of CAST_FLOOR_LUMA over the deck to read as
# people rather than as darker deck.
CAST_FLOOR = {"12_room_cargo_whole.png": {"name": "Mara", "cast": (785, 385, 815, 430), "deck": (830, 385, 900, 430)}}
CAST_FLOOR_LUMA = 8
# The work stays the brightest thing: the bay's pipe run (a band, screen px)
# against the subject's pool (the brightest CELL x CELL cell inside its box),
# mean luma, at most PIPE_SHARE of it.
BRIGHTNESS_ORDER = {
    "03_cargo_bay.png": {"band": (780, 125, 1280, 160), "subject": (300, 160, 470, 320)},
    "key_cargo.png": {"band": (480, 210, 1250, 250), "subject": (760, 560, 1080, 700)},
}
PIPE_SHARE = 0.6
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
# The bay's case (R3-03): the melt line's shortest unbroken run, how many
# boot-print pairs must lie how near it, a stance (the two boots of a pair,
# left edge to left edge), and what counts as ochre on a container's face.
CASE_LINE_RUN = 40
CASE_PRINT_PAIRS = 5
CASE_PRINT_REACH = 4
CASE_STANCE = (3, 6)
PRINT_RING = 0.6
OCHRE_CHROMA = 0.07
OCHRE_HUE = (40, 110)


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


def _steel_steps(img: np.ndarray, steel) -> np.ndarray:
    """Each texel's step on the room's steel ramp, -1 off it."""
    steps = np.full(img.shape[:2], -1, np.int32)
    for step, rgb in enumerate(steel):
        steps[(img == np.array(rgb, np.int32)).all(-1)] = step
    return steps


def _prints(steps: np.ndarray, box, size=(2, 3)) -> list[tuple[int, int, int]]:
    """Boot prints inside box (x0, y0, x1, y1): (x, y, step) of every
    size-block of one steel step with most (PRINT_RING) of its four-connected
    ring of steel texels below it - a rail's bolts and the cradle's frame may
    touch a print, a plate's own step never stands above its surroundings."""
    x0, y0, x1, y1 = box
    w, h = size
    found = []
    for y in range(y0, y1 - h + 1):
        for x in range(x0, x1 - w + 1):
            block = steps[y:y + h, x:x + w]
            s = int(block[0, 0])
            if s < 3 or (block != s).any():
                continue
            ring = np.concatenate([steps[y - 1, x:x + w], steps[y + h, x:x + w],
                                   steps[y:y + h, x - 1], steps[y:y + h, x + w]])
            ring = ring[ring >= 0]
            if len(ring) >= 6 and (ring < s).mean() >= PRINT_RING:
                found.append((x, y, s))
    return found


def _pairs(prints: list) -> list:
    """Prints matched into stances, each in one pair at most: two boots
    CASE_STANCE apart sideways and at most a row apart - the trails in and
    out pass closer than that, a stance apart in the other direction."""
    free = list(prints)
    pairs = []
    while free:
        ax, ay, _s = free.pop(0)
        best = None
        for other in free:
            bx, by, _t = other
            dx, dy = abs(ax - bx), abs(ay - by)
            if CASE_STANCE[0] <= dx <= CASE_STANCE[1] and dy <= 1 and (best is None or dx + dy < best[0]):
                best = (dx + dy, other)
        if best is not None:
            free.remove(best[1])
            pairs.append(((ax, ay), best[1][:2]))
    return pairs


def case_report() -> dict:
    """Chapter 1's case on the bay's backdrop (R3-03), measured at one texel
    per world pixel against build_backdrops' own geometry."""
    import build_backdrops as bb
    import palette
    room, (scene, layers) = bb.CASE_ROOM, bb.ROOMS[bb.CASE_ROOM]
    img = np.asarray(Image.open(BACKDROPS / ("%s_backdrop.png" % room)).convert("RGB"))[::2, ::2].astype(np.int32)
    table = palette.ramps(room)
    geo = bb.case_geometry(scene, layers)
    steps = _steel_steps(img, table["steel"])
    report = {}
    # The melt line: every rust-1 texel near its row is on its row, it spans
    # hatch to cradle, and its longest unbroken run is long enough.
    lx0, ly, lx1 = geo["line"]
    rust = _in(img, [table["rust"][1]])
    band = rust[ly - 3:ly + 4, lx0 - 2:lx1 + 3]
    rows = sorted(set(int(r) for r in np.nonzero(band)[0]))
    on_row = rust[ly, lx0:lx1 + 1]
    runs, run = [], 0
    for v in list(on_row) + [False]:
        run = run + 1 if v else 0
        runs.append(run)
    xs = np.nonzero(on_row)[0]
    report["line"] = {
        "straight": rows == [3],
        "run": max(runs),
        "span": (int(xs.min()) + lx0, int(xs.max()) + lx0) if len(xs) else None,
        "reaches": len(xs) > 0 and xs.min() <= 1 and xs.max() >= len(on_row) - 2,
        "gaps": int((~on_row).sum()),
    }
    # The prints: pairs within a stride, and how many pairs reach the line.
    fx, fy, fw, fh = geo["cradle"]
    prints = _prints(steps, (fx - 24, ly - 6, fx + fw + 72, ly + 16))
    pairs = _pairs(prints)
    near = [p for p in pairs if min(abs(y + dy - ly) for _x, y in p for dy in (0, 2)) <= CASE_PRINT_REACH]
    report["prints"] = {"prints": len(prints), "pairs": len(pairs), "near": len(near),
                        "top": max((s for _x, _y, s in prints), default=0)}
    # The containers' faces: no ochre but the lamp, which is not paint.
    lab = palette.to_oklab(img.astype(np.float64))
    _L, C, Hh = palette.lch(lab)
    ochre = (C >= OCHRE_CHROMA) & (Hh >= OCHRE_HUE[0]) & (Hh <= OCHRE_HUE[1])
    report["ochre"] = sum(int(ochre[y:y + h, x:x + w].sum()) for x, y, w, h in geo["labels"])
    report["faces"] = len(geo["labels"])
    # The seal's band: hazard 3 on its rows wherever nothing stands.
    atlas = np.asarray(Image.open(bb.ATLAS).convert("RGBA"))
    covered = bb.room_masks(scene, layers, atlas)["covered"]
    (bx0, bx1), (by0, by1) = geo["band"]["x"], geo["band"]["y"]
    warm = _in(img, [table["hazard"][3]])[by0:by1 + 1, bx0:bx1 + 1]
    free = ~covered[by0:by1 + 1, bx0:bx1 + 1]
    report["band"] = {"missing": int((free & ~warm).sum()), "texels": int(warm.sum())}
    return report


def _box(value: np.ndarray, box) -> np.ndarray:
    x0, y0, x1, y1 = box
    return value[y0:y1, x0:x1]


def _brightest_cell(value: np.ndarray, box=None) -> tuple[float, int, int]:
    """The mean and top-left of the brightest CELL x CELL cell (a 20-px
    stride) in the frame, or inside box (x0, y0, x1, y1)."""
    x0, y0, x1, y1 = box if box else (0, 0, value.shape[1], value.shape[0])
    best = (-1.0, 0, 0)
    for y in range(y0, y1 - CELL + 1, 20):
        for x in range(x0, x1 - CELL + 1, 20):
            mean = float(value[y:y + CELL, x:x + CELL].mean())
            if mean > best[0]:
                best = (mean, x, y)
    return best


def shot_checks(name: str, value: np.ndarray) -> list[tuple[str, bool, str]]:
    """The checks a capture is named for: (label, passed, the numbers)."""
    out = []
    if name in DECK_WINDOWS:
        vals, counts = np.unique(np.round(_box(value, DECK_WINDOWS[name])).astype(int), return_counts=True)
        top = sorted(int(v) for _c, v in sorted(zip(counts, vals), reverse=True)[:3])
        gap = min(b - a for a, b in zip(top, top[1:])) if len(top) > 1 else 0
        out.append(("deck separation", gap >= DECK_SEPARATION,
                    "commonest luma %s in %s, %d apart (>= %d)" % (top, DECK_WINDOWS[name], gap, DECK_SEPARATION)))
    if name in CAST_FLOOR:
        spec = CAST_FLOOR[name]
        cast = float(np.median(_box(value, spec["cast"])))
        deck = float(np.median(_box(value, spec["deck"])))
        out.append(("cast floor", cast >= deck + CAST_FLOOR_LUMA,
                    "%s median %.1f, the deck beside %.1f, %+.1f (>= +%d)" % (spec["name"], cast, deck, cast - deck, CAST_FLOOR_LUMA)))
    if name in BRIGHTNESS_ORDER:
        spec = BRIGHTNESS_ORDER[name]
        band = float(_box(value, spec["band"]).mean())
        pool, px, py = _brightest_cell(value, spec["subject"])
        share = band / pool if pool > 0 else 1.0
        out.append(("brightness order", share <= PIPE_SHARE,
                    "pipe run mean %.1f, subject pool %.1f at (%d, %d), %.2fx (<= %.2fx)" % (band, pool, px, py, share, PIPE_SHARE)))
    return out


def _marks(r: dict) -> str:
    """The luma targets as PASS/WARN: advisory this round (R3-07)."""
    return "  ".join("%s %s" % (key, "PASS" if lo <= r[key] <= hi else "WARN") for key, (lo, hi) in TARGETS.items())


def capture_report(path: Path) -> dict:
    img = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    h, w = img.shape[:2]
    value = _luma(img)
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
        "checks": shot_checks(path.name, value),
    }


def plate_report(path: Path) -> dict:
    """The capture targets over the whole frame, each corner's median, and
    where the brightest CELL x CELL cell is (a 20-px stride)."""
    value = _luma(np.asarray(Image.open(path).convert("RGB")).astype(np.float32))
    h, w = value.shape
    bx, by = int(w * 0.1), int(h * 0.1)
    quads = {"tl": value[:by, :bx], "tr": value[:by, -bx:], "bl": value[-by:, :bx], "br": value[-by:, -bx:]}
    return {
        "median": float(np.median(value)),
        "p99": float(np.percentile(value, 99)),
        "corners": float(np.median(np.concatenate([q.ravel() for q in quads.values()]))),
        "quads": {k: float(np.median(q)) for k, q in quads.items()},
        "brightest": _brightest_cell(value),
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
            ok &= on_subject
            print("%-20s median %5.1f  p99 %5.1f  corners %5.1f (%s)  brightest %.0f at (%d, %d)  | subject %s  | %s" % (
                name, r["median"], r["p99"], r["corners"],
                " ".join("%s %.0f" % kv for kv in r["quads"].items()), *r["brightest"],
                "OK" if on_subject else "FAIL", _marks(r)))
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
        # The steel's four darkest steps far enough apart to read as four
        # values under the night (round 4, the night pairs; palette.py).
        import palette
        for room, steel in palette.ROOM_STEEL.items():
            L = palette.to_oklab(np.array(steel[:4], float))[:, 0]
            gaps = np.diff(L)
            good = bool((gaps >= palette.DARK_STEP_GAP).all())
            ok &= good
            print("%-22s dark steel steps L gaps %s (>= %.3f)  %s" % (
                room + " steel", " ".join("%.3f" % g for g in gaps), palette.DARK_STEP_GAP, "OK" if good else "FAIL"))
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
        c = case_report()
        line, prints = c["line"], c["prints"]
        case_checks = {
            "line": line["straight"] and line["reaches"] and line["run"] >= CASE_LINE_RUN,
            "prints": prints["near"] >= CASE_PRINT_PAIRS,
            "ochre": c["ochre"] == 0,
            "band": c["band"]["missing"] == 0 and c["band"]["texels"] > 0,
        }
        ok &= all(case_checks.values())
        print("cargo case              melt line %s, run %d (>= %d), span %s, %d texels behind fronds"
              "  prints %d in %d pairs, %d near (>= %d), top step %d  ochre on %d faces %d  band missing %d  %s" % (
                  "straight" if line["straight"] and line["reaches"] else "BROKEN", line["run"], CASE_LINE_RUN,
                  line["span"], line["gaps"], prints["prints"], prints["pairs"], prints["near"], CASE_PRINT_PAIRS,
                  prints["top"], c["faces"], c["ochre"], c["band"]["missing"],
                  "OK" if all(case_checks.values()) else "FAIL (%s)" % ", ".join(k for k, v in case_checks.items() if not v)))
    else:
        for arg in sys.argv[2:]:
            path = Path(arg)
            r = capture_report(path)
            print("%-26s median %5.1f  p99 %5.1f  >204 %5.2f%%  edge %5.1f  corners %5.1f  | %s" % (
                path.name, r["median"], r["p99"], r["above_204"] * 100, r["edge_median"], r["corners"], _marks(r)))
            for label, passed, numbers in r["checks"]:
                print("%-26s   %s: %s  %s" % ("", label, numbers, "PASS" if passed else "WARN"))
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
