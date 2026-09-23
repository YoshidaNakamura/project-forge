"""The game's colour: one source of truth for every art builder.

Until 2026-09-24 each builder kept its own colours: the rooms were soft AI
paint with 40,000 to 87,000 of them, the cast had forty, the signs and the
interface their own amber. The studio review ruled that the world becomes
pixel art: every room backdrop is locked to a small palette of hue ramps,
dark to light, so a surface is a handful of deliberate values instead of a
gradient, and a pass that shades or lifts something moves it a step along
its own ramp - the way a pixel artist works.

The value ladder: the environment sits one value and saturation step below
the cast, the cast below interactables and signs, emissives on top. The
environment shares only its darkest step (the cast's outline colour) and
its shadow hue with the cast.

Ramps: steel is the room's own metal and differs per room (a violet-blue bay,
a teal growth ring, a cold holding row); the rest are shared: warm steel and
wood, hazard amber, foliage, glass and screens, rust and warning red, and
the void of deep space with its stars. Each ramp's darks are cooler and more
saturated, its lights warmer and paler. The steps were fitted to the
repaints' own colours after de-lighting (build_backdrops.py --fit) and then
tidied by hand.

Run:  .venv/Scripts/python.exe tools/palette.py            # print the palettes
"""
from __future__ import annotations

import numpy as np

# The cast's outline colour (build_cast_hd.OUTLINE_DARK): the darkest thing in
# the game, shared by the world.
SHARED_DARKEST = (10, 11, 18)

# Each room's metal: nine steps, the first the shared darkest.
ROOM_STEEL = {
    "cargo": [
        SHARED_DARKEST, (15, 19, 30), (20, 25, 38), (26, 32, 46), (33, 41, 56),
        (43, 53, 70), (57, 68, 86), (76, 88, 106), (106, 118, 136),
    ],
    "growth": [
        SHARED_DARKEST, (11, 20, 28), (16, 28, 37), (22, 36, 46), (29, 45, 56),
        (39, 57, 68), (54, 75, 88), (76, 98, 110), (106, 126, 136),
    ],
    "holding": [
        SHARED_DARKEST, (14, 19, 29), (19, 26, 38), (25, 33, 46), (32, 42, 57),
        (42, 54, 71), (58, 72, 89), (80, 95, 113), (110, 124, 141),
    ],
}

# Shared ramps, dark to light.
ENV_RAMPS = {
    # Crates, wood, warm-painted steel.
    "warm": [(28, 20, 16), (46, 34, 24), (68, 54, 40), (96, 80, 62), (128, 106, 82), (162, 142, 112)],
    # Hazard stripes, lamp housings, amber paint.
    "hazard": [(72, 40, 14), (112, 70, 26), (150, 104, 44), (186, 136, 64), (220, 164, 72), (246, 204, 118)],
    # Leaves, vines, moss, green paint.
    "foliage": [(8, 30, 24), (16, 46, 36), (26, 64, 50), (40, 86, 64), (66, 118, 80), (112, 164, 104)],
    # Glass, screens and cold cyan paint.
    "glass": [(10, 40, 48), (18, 64, 72), (30, 92, 98), (44, 124, 126), (64, 160, 156), (126, 212, 204)],
    # Rust, warning red, warm stains.
    "rust": [(44, 14, 18), (70, 24, 28), (98, 38, 42), (130, 56, 58), (176, 70, 68), (222, 112, 100)],
    # Deep space: three sky values, three stars.
    "void": [(4, 5, 10), (7, 9, 17), (11, 14, 25), (58, 62, 78), (112, 118, 138), (206, 212, 228)],
}

# The room's accent: the ramp its hero light and fixtures are drawn from.
ROOM_ACCENT = {"cargo": "hazard", "growth": "foliage", "holding": "glass"}

# Ramps a room's paint may lock to. Void is only for deep space, which the
# backdrop builder draws itself, and the calmed hazard ramp only for stripes
# the builder calms; paint never snaps to either.
PAINT_RAMPS = ("steel", "warm", "hazard", "foliage", "glass", "rust")

# Ceiling on the environment: no paint entry brighter than this OKLab
# lightness except the emissive tops of the accent ramps, so the cast and the
# signs stay above the world.
ENV_MAX_L = 0.62

# Interface tokens (UiPalette is generated from these once the interface
# moves over; until then the scripts keep their own copies).
COST_AMBER = (242, 169, 59)
FREE_CYAN = (140, 224, 230)
DANGER = (227, 75, 75)
OK = (99, 190, 110)
INK = (222, 228, 236)
DIM = (143, 160, 178)
FAINT = (86, 98, 114)


# Hazard paint away from the work: two steps down its ramp and this far
# toward the room's steel, so a stripe is still a stripe but no longer the
# loudest thing in the room.
HAZARD_CALM_STEPS = 2
HAZARD_CALM_TO_STEEL = 0.35


def ramps(room: str) -> dict[str, list[tuple[int, int, int]]]:
    """Every ramp for one room: its steel, the shared ones, and the calmed
    hazard ramp derived from them."""
    out = {"steel": list(ROOM_STEEL[room])}
    out.update({name: list(values) for name, values in ENV_RAMPS.items()})
    out["hazard_calm"] = calm_hazard_ramp(out["hazard"], out["steel"])
    return out


def calm_hazard_ramp(hazard, steel) -> list[tuple[int, int, int]]:
    """Step s of the calmed ramp is hazard step s - HAZARD_CALM_STEPS mixed
    toward the steel step nearest it in lightness, in OKLab."""
    steel_lab = to_oklab(np.array(steel, float))
    out = []
    for step in range(len(hazard)):
        dim = to_oklab(np.array(hazard[max(0, step - HAZARD_CALM_STEPS)], float))
        metal = steel_lab[np.abs(steel_lab[:, 0] - dim[0]).argmin()]
        mixed = from_oklab(dim * (1 - HAZARD_CALM_TO_STEEL) + metal * HAZARD_CALM_TO_STEEL)
        out.append(tuple(int(round(v)) for v in mixed))
    return out


def entries(room: str, names=None) -> list[tuple[str, int, tuple[int, int, int]]]:
    """(ramp, step, rgb) for the room's ramps, in a fixed order."""
    table = ramps(room)
    names = names or list(table)
    return [(name, step, rgb) for name in names for step, rgb in enumerate(table[name])]


# ---------------------------------------------------------------------------
# OKLab (Bjorn Ottosson), vectorised: the space the lock measures in, where a
# step of lightness looks like the same step in any hue.

_M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929],
                [0.2119034982, 0.6806995451, 0.1073969566],
                [0.0883024619, 0.2817188376, 0.6299787005]])
_M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468],
                [1.9779984951, -2.4285922050, 0.4505937099],
                [0.0259040371, 0.7827717662, -0.8086757660]])
_M1_INV = np.linalg.inv(_M1)
_M2_INV = np.linalg.inv(_M2)


def to_oklab(rgb) -> np.ndarray:
    """sRGB 0-255 (any shape ending in 3) to OKLab."""
    c = np.asarray(rgb, np.float64) / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return np.cbrt(lin @ _M1.T) @ _M2.T


def from_oklab(lab) -> np.ndarray:
    """OKLab to sRGB 0-255 floats, clipped to the gamut."""
    lms = np.asarray(lab, np.float64) @ _M2_INV.T
    lin = np.clip((lms ** 3) @ _M1_INV.T, 0.0, 1.0)
    srgb = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.power(lin, 1 / 2.4) - 0.055)
    return np.clip(srgb * 255.0, 0.0, 255.0)


def lch(lab: np.ndarray):
    """Lightness, chroma and hue in degrees from OKLab."""
    L, a, b = lab[..., 0], lab[..., 1], lab[..., 2]
    return L, np.hypot(a, b), (np.degrees(np.arctan2(b, a)) + 360.0) % 360.0


def main() -> int:
    for room in ROOM_STEEL:
        table = entries(room)
        labs = to_oklab(np.array([rgb for _n, _s, rgb in table], float))
        print("%s: %d colours" % (room, len(table)))
        for (name, step, rgb), lab in zip(table, labs):
            L, C, H = lch(lab)
            print("  %-8s %d  %-16s L %.3f C %.3f H %3.0f" % (name, step, rgb, L, C, H))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
