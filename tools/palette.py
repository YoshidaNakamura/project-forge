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
      .venv/Scripts/python.exe tools/palette.py --emit-gd  # write UiPalette
"""
from __future__ import annotations

import numpy as np

# The cast's outline colour (build_cast_hd.OUTLINE_DARK): the darkest thing in
# the game, shared by the world.
SHARED_DARKEST = (10, 11, 18)

# Each room's metal: nine steps, the first the shared darkest.
# The four darkest sit at least DARK_STEP_GAP OKLab L apart (round 4, the
# night pairs): under a night of about a third, steps 0.03 apart rendered as
# one black - the bay's unlit deck drew its seams, plates and lips about two
# luma apart (6, 8, 10, 13). Step 0 (the cast's outline) and the lit metal
# (7, 8) stay; 1-3 stand DARK_STEP_GAP apart up from 0, 4-6 share the rest
# up to 7 evenly, each at the ramp's own hue and chroma for its lightness.
# The paint locks to the nearest step, so the deck keeps its lightness - a
# plate is step 2 now where it was 3 - and its seams and lips move apart.
DARK_STEP_GAP = 0.045
ROOM_STEEL = {
    "cargo": [
        SHARED_DARKEST, (17, 21, 33), (26, 32, 46), (35, 44, 59), (45, 55, 72),
        (55, 66, 84), (66, 77, 95), (76, 88, 106), (106, 118, 136),
    ],
    "growth": [
        SHARED_DARKEST, (13, 23, 31), (21, 34, 44), (30, 46, 57), (41, 59, 70),
        (51, 72, 85), (64, 85, 98), (76, 98, 110), (106, 126, 136),
    ],
    "holding": [
        SHARED_DARKEST, (16, 22, 33), (25, 33, 46), (34, 45, 60), (45, 57, 74),
        (56, 70, 87), (68, 83, 100), (80, 95, 113), (110, 124, 141),
    ],
}

# Shared ramps, dark to light.
ENV_RAMPS = {
    # Crates, wood, warm-painted steel.
    "warm": [(28, 20, 16), (46, 34, 24), (68, 54, 40), (96, 80, 62), (128, 106, 82), (162, 142, 112)],
    # Hazard stripes, lamp housings, amber paint.
    "hazard": [(72, 40, 14), (112, 70, 26), (150, 104, 44), (186, 136, 64), (220, 164, 72), (246, 204, 118)],
    # Leaves, vines, crops, green paint (the growth ring's moss has its own).
    "foliage": [(8, 30, 24), (16, 46, 36), (26, 64, 50), (40, 86, 64), (66, 118, 80), (112, 164, 104)],
    # Glass, screens and cold cyan paint.
    "glass": [(10, 40, 48), (18, 64, 72), (30, 92, 98), (44, 124, 126), (64, 160, 156), (126, 212, 204)],
    # Rust, warning red, warm stains.
    "rust": [(44, 14, 18), (70, 24, 28), (98, 38, 42), (130, 56, 58), (176, 70, 68), (222, 112, 100)],
    # Deep space: three sky values, three stars.
    "void": [(4, 5, 10), (7, 9, 17), (11, 14, 25), (58, 62, 78), (112, 118, 138), (206, 212, 228)],
}

# Ramps only one room has. The growth ring's root mat (studio review, R2-02)
# is an olive moss on its own dark, low-saturation ramp - hue about 100,
# saturation at most 0.35, the top step no brighter than a tray's front - so
# the only saturated greens in the room are the crops (foliage). Paint never
# snaps to it; build_backdrops.grow_moss() grows it.
ROOM_RAMPS = {
    # Darks toward green (hue ~113, 110), the body olive (~95), the lit rim
    # warmer (~85) - the darks went khaki under the blue night (growth ring
    # review, F5).
    "growth": {"moss": [(22, 30, 21), (32, 42, 30), (45, 56, 37), (62, 72, 48)]},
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

# Interface tokens (studio review, UI-01). scripts/ui/ui_palette.gd
# (UiPalette) is generated from these: `palette.py --emit-gd`. Amber means one
# thing - it costs the shift - and it is the signs' amber; cyan means free;
# the focused thing is near-white with a marker, never amber. The speakers'
# names wear their portrait's rim light, lifted to read on a tab.
UI_TOKENS = {
    "COST": ((242, 169, 59), "Spends the shift: commit keys, the action gauge, the bracket that pulses."),
    "FREE": ((140, 224, 230), "Costs nothing: reading, the log, the board's 'time holds here'."),
    "FOCUS": ((237, 242, 247), "The selected row, tab or card: near-white, with a FOCUS_MARKER px bar."),
    "HEAD": ((158, 173, 194), "Section heads and labels: steel ink."),
    "INK": ((224, 230, 237), "Body text."),
    "DIM": ((128, 145, 163), "Secondary text."),
    "FAINT": ((77, 92, 112), "Tertiary text, disabled keys, struck-through things."),
    "OK": ((140, 217, 158), "Done, routine, filed."),
    "DANGER": ((199, 117, 92), "Destroys something of the player's: locked doors, 'erases your record'."),
    "CAUTION": ((228, 212, 104), "The HUD's middle alarm step. Never a cost."),
    "ALERT": ((237, 82, 71), "The shift in lockdown."),
    "PANEL": ((6, 9, 15), "Panel fill."),
    "EDGE": ((56, 69, 89), "Panel edge, rules."),
    "SPEAKER_MARA": ((232, 172, 118), "Mara's name: her rim light (217,138,58) lifted."),
    "SPEAKER_RASK": ((150, 210, 140), "Rask's name: their rim light (110,190,100) lifted."),
    "SPEAKER_HOLM": ((128, 172, 222), "Holm's name: her rim light (74,138,200) lifted."),
}
UI_CONSTANTS = {"FOCUS_MARKER": 3}
UI_OUT = "scripts/ui/ui_palette.gd"
COST_AMBER = UI_TOKENS["COST"][0]
FREE_CYAN = UI_TOKENS["FREE"][0]
DANGER = UI_TOKENS["DANGER"][0]
OK = UI_TOKENS["OK"][0]
INK = UI_TOKENS["INK"][0]
DIM = UI_TOKENS["DIM"][0]
FAINT = UI_TOKENS["FAINT"][0]


# Hazard paint away from the work: two steps down its ramp and this far
# toward the room's steel, so a stripe is still a stripe but no longer the
# loudest thing in the room.
HAZARD_CALM_STEPS = 2
HAZARD_CALM_TO_STEEL = 0.35


def ramps(room: str) -> dict[str, list[tuple[int, int, int]]]:
    """Every ramp for one room: its steel, the shared ones, the calmed
    hazard ramp derived from them, and any ramp only that room has."""
    out = {"steel": list(ROOM_STEEL[room])}
    out.update({name: list(values) for name, values in ENV_RAMPS.items()})
    out["hazard_calm"] = calm_hazard_ramp(out["hazard"], out["steel"])
    out.update({name: list(values) for name, values in ROOM_RAMPS.get(room, {}).items()})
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


def emit_gd() -> str:
    """UiPalette's source: every interface token as a Color constant."""
    lines = [
        "class_name UiPalette",
        "extends RefCounted",
        "",
        "## The interface's colours (studio review, UI-01). GENERATED by",
        "## tools/palette.py --emit-gd from UI_TOKENS - edit them there.",
        "",
    ]
    for name, (rgb, note) in UI_TOKENS.items():
        lines.append("## %s" % note)
        lines.append("const %s := Color(%.4f, %.4f, %.4f)" % ((name,) + tuple(c / 255.0 for c in rgb)))
    for name, value in UI_CONSTANTS.items():
        lines.append("const %s := %r" % (name, value))
    return "\n".join(lines) + "\n"


def main() -> int:
    import sys
    if "--emit-gd" in sys.argv:
        from pathlib import Path
        out = Path(__file__).resolve().parents[1] / UI_OUT
        out.write_text(emit_gd(), encoding="utf-8", newline="\n")
        print("wrote %s" % out)
        return 0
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
