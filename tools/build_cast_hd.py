"""The cast at the painted rooms' density.

The rooms are painted at two texels per world pixel (Backdrop scale 0.5); the
cast was drawn at one - chunky figures on a fine floor, the mixed-pixel tell
of a game assembled from parts. Every character is now drawn at 32x48 on the
rooms' grid and shown at scale 0.5: the same 16x24 world footprint, twice the
detail, and a real stride (eight frames, not four).

Parts are painted by hand as character maps - each letter a material and a
tone, the way a pixel artist works a sprite - and composed per frame by a
small rig: the body bobs with the step, arms swing against the legs, the side
view's legs are posed frame by frame. Then two passes a sprite artist does by
hand: a one-texel shadow where a part overlaps another (light from the upper
left), and a coloured outline, each edge in a deep shade of what it outlines.

Run: .venv/Scripts/python.exe tools/build_cast_hd.py [--preview DIR]
Out: assets/art/worker.png  448x192, rows S E N W; columns idle 0-1, idle
                            blink 2-3, walk 4-11, reach 12-13
     assets/art/{mara,rask,holm}.png  160x144, build_cast's 80x72 layout at 2x
                            (row 0: N0 N1 E0 E1 S0; row 1: S1 W0 W1 gS0 gS1;
                            row 2: blinks S0 S1 E0 W0 N0)
"""
from __future__ import annotations

import colorsys
import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"

FW, FH = 32, 48          # frame size in texels
CLEAR = (0, 0, 0, 0)

# ---------------------------------------------------------------------------
# Materials and tones. Each letter in a part map is a material at a tone:
# -2 deep shadow, -1 shadow, 0 base, +1 light, +2 highlight.

LEGEND = {
    # skin
    "z": ("skin", -2), "s": ("skin", -1), "S": ("skin", 0), "L": ("skin", 1), "l": ("skin", 2),
    # hair (brows use the deep tone)
    "q": ("hair", -2), "h": ("hair", -1), "H": ("hair", 0), "G": ("hair", 1), "g": ("hair", 2),
    # the top: jacket, coat, shirt
    "k": ("top", -2), "j": ("top", -1), "J": ("top", 0), "I": ("top", 1), "i": ("top", 2),
    # trousers
    "o": ("pants", -2), "p": ("pants", -1), "P": ("pants", 0), "R": ("pants", 1),
    # boots
    "v": ("boots", -2), "b": ("boots", -1), "B": ("boots", 0), "N": ("boots", 1), "n": ("boots", 2),
    # the character's accent: reflective band, apron, badge
    "x": ("accent", -2), "a": ("accent", -1), "A": ("accent", 0), "Y": ("accent", 1), "y": ("accent", 2),
    # something that glows or shines: chest lamp, lenses
    "c": ("glow", -1), "C": ("glow", 0), "W": ("glow", 2),
    # belt and buckle
    "t": ("belt", -1), "T": ("belt", 0), "U": ("belt", 2),
    # face; "white" is also grey hair and stubble where a character has it
    "E": ("eye", 0), "w": ("white", -1), "e": ("white", 0), "f": ("white", 1),
}


def shade(rgb, tone: int, hue_shift: float = 0.035):
    """A tone of a base colour, hue-shifted the way painters shift it:
    shadows cooler and a touch more saturated, lights warmer and paler."""
    r, g, b = (c / 255.0 for c in rgb)
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    if tone < 0:
        v *= 0.74 ** (-tone)
        s = min(1.0, s * (1.0 + 0.12 * -tone))
        h = _toward(h, 0.66, hue_shift * -tone)
    elif tone > 0:
        v = min(1.0, v * 1.2 ** tone)
        s *= 0.9 ** tone
        h = _toward(h, 0.13, hue_shift * tone)
    r, g, b = colorsys.hsv_to_rgb(h, s, v)
    return (round(r * 255), round(g * 255), round(b * 255), 255)


def _toward(h: float, target: float, amount: float) -> float:
    d = (target - h + 0.5) % 1.0 - 0.5
    step = max(-amount, min(amount, d))
    return (h + step) % 1.0


def ramp(base, hue_shift: float = 0.035):
    return {t: shade(base, t, hue_shift) for t in (-2, -1, 0, 1, 2)}


def fixed(*colours):
    """A ramp given colour by colour, deep shadow first."""
    out = {}
    for t, c in zip((-2, -1, 0, 1, 2), colours):
        out[t] = tuple(c) + (255,) if len(c) == 3 else tuple(c)
    return out


# ---------------------------------------------------------------------------
# Characters: ramps. The worker's are the old PLAYER palette carried over.

CAST = {
    "worker": {
        "skin": ramp((196, 140, 106)),
        "hair": ramp((56, 42, 36), 0.02),
        "top": ramp((54, 68, 88), 0.02),
        # Lifted to the cast's value floor (studio review): no clothing base
        # darker than luma 48, or the figure sinks into the deck.
        "pants": ramp((46, 50, 66), 0.02),
        "boots": ramp((30, 30, 36), 0.02),
        "accent": fixed((150, 92, 30), (196, 128, 44), (242, 170, 60), (255, 206, 112), (255, 236, 176)),
        "glow": fixed((40, 120, 140), (70, 170, 190), (120, 226, 238), (190, 246, 250), (236, 255, 255)),
        "belt": fixed((16, 17, 22), (24, 26, 32), (34, 36, 44), (90, 96, 106), (160, 166, 176)),
        "eye": fixed((10, 10, 14), (14, 14, 18), (20, 20, 26), (40, 40, 50), (60, 60, 70)),
        "white": fixed((150, 150, 150), (180, 180, 180), (214, 214, 206), (230, 230, 224), (244, 244, 240)),
    },
    # Mara Vale: white crop, dark skin, a black jacket piped in orange, the
    # teal ID badge from her portrait.
    "mara": {
        "skin": ramp((124, 78, 54)),
        # A flat white, no round highlight, under 205 luma in the lit bay (R2-05).
        "hair": fixed((118, 122, 134), (150, 152, 160), (168, 168, 166), (172, 172, 170), (174, 174, 172)),
        "top": ramp((52, 54, 64), 0.02),
        "pants": ramp((47, 49, 60), 0.02),
        "boots": ramp((26, 26, 32), 0.02),
        "accent": fixed((120, 66, 24), (170, 98, 38), (217, 138, 58), (240, 176, 102), (252, 214, 160)),
        "glow": fixed((20, 110, 110), (36, 160, 156), (63, 214, 208), (150, 240, 236), (220, 255, 252)),
        "belt": fixed((16, 17, 22), (24, 26, 32), (34, 36, 44), (90, 96, 106), (160, 166, 176)),
        "eye": fixed((10, 10, 14), (14, 14, 18), (20, 18, 22), (40, 40, 50), (60, 60, 70)),
        # 'w': her eye white, warm (R2-05).
        "white": fixed((150, 150, 150), (188, 172, 156), (214, 214, 206), (230, 230, 224), (244, 244, 240)),
    },
    # Rask: knit cap, grey stubble, olive shirt with the sleeves rolled, a
    # green grower's apron with soil on it.
    "rask": {
        "skin": ramp((180, 132, 112)),
        "hair": ramp((66, 62, 60), 0.02),
        "top": ramp((104, 100, 70), 0.02),
        "pants": ramp((72, 64, 54), 0.02),
        "boots": ramp((50, 40, 32), 0.02),
        "accent": ramp((66, 124, 60), 0.02),
        "glow": fixed((40, 120, 140), (70, 170, 190), (120, 226, 238), (190, 246, 250), (236, 255, 255)),
        "belt": fixed((70, 48, 28), (88, 62, 36), (108, 76, 44), (130, 96, 60), (150, 116, 80)),
        "eye": fixed((10, 10, 14), (14, 14, 18), (22, 20, 22), (40, 40, 50), (60, 60, 70)),
        "white": fixed((104, 104, 104), (138, 138, 136), (172, 172, 168), (200, 200, 196), (224, 224, 220)),
    },
    # Holm: black hair drawn into a bun, round glasses, a black high-collared
    # uniform with steel tabs.
    "holm": {
        # Pale, but not paper: under the holding row's key light a lighter
        # base and the glasses' shine blew her face out to a white mask.
        "skin": ramp((178, 136, 120)),
        "hair": ramp((38, 42, 60), 0.02),
        "top": ramp((48, 50, 64), 0.02),
        "pants": ramp((46, 48, 60), 0.02),
        "boots": ramp((20, 20, 26), 0.02),
        "accent": fixed((72, 76, 94), (94, 106, 120), (126, 140, 156), (166, 180, 194), (206, 216, 228)),
        "glow": fixed((40, 46, 58), (58, 68, 82), (96, 112, 130), (160, 176, 194), (214, 226, 238)),
        "belt": fixed((16, 17, 22), (24, 26, 32), (34, 36, 44), (90, 96, 106), (160, 166, 176)),
        "eye": fixed((10, 10, 14), (14, 14, 18), (20, 20, 26), (40, 40, 50), (60, 60, 70)),
        "white": fixed((150, 150, 150), (180, 180, 180), (214, 214, 206), (230, 230, 224), (244, 244, 240)),
    },
}

# DV-4, the engineered animal behind the holding row's glass: grey-blue
# lab hide, the standard-issue amber harness, a paper tag, a pale working lip.
CAST["dv4"] = {
    "top": ramp((124, 136, 152), 0.02),
    "pants": ramp((92, 104, 120), 0.02),
    "boots": ramp((44, 48, 58), 0.02),
    "accent": fixed((150, 92, 30), (196, 128, 44), (242, 169, 59), (255, 206, 112), (255, 236, 176)),
    "belt": fixed((150, 146, 128), (180, 176, 156), (215, 210, 186), (232, 228, 208), (244, 242, 228)),
    "glow": fixed((110, 116, 92), (138, 146, 116), (168, 176, 144), (196, 204, 172), (224, 230, 204)),
    "white": fixed((150, 146, 128), (184, 178, 156), (215, 210, 186), (232, 228, 208), (244, 242, 228)),
    "eye": fixed((10, 10, 14), (14, 14, 18), (20, 20, 26), (40, 40, 50), (60, 60, 70)),
}

# The rim light each portrait is lit with, carried onto the figure's edge -
# on the same side of the screen whichever way the figure faces, the way a
# key light stays put while a person turns under it. The worker carries a
# cool one, the night's, so he lifts off the dark deck too.
RIM = {
    "mara": ((217, 138, 58), "left"),
    "rask": ((110, 190, 100), "left"),
    "holm": ((74, 138, 200), "right"),
}
WORKER_RIM = ((120, 170, 210), "right", 0.30)
RIM_LOWEST = 44  # rows the rim runs down: to the knees

# The cast's value floor: no clothing base darker than this luma, measured
# by --preview (build_cast_hd.py --preview DIR), which also fails any
# clothing material whose base tone covers more than half its texels - a
# flat fill, where planes should be.
VALUE_FLOOR = 48
BASE_SHARE_MAX = 0.5
PLANE_MATERIALS = ("top", "pants")

OUTLINE_DARK = (10, 11, 18)


# ---------------------------------------------------------------------------
# Parts. Each is a list of equal-length rows; "." is empty.

def part(rows: list[str]) -> list[str]:
    width = max(len(r) for r in rows)
    return [r.ljust(width, ".") for r in rows]


def mirror(rows: list[str]) -> list[str]:
    return [r[::-1] for r in rows]


# The worker, facing the camera. Short dark crop, a fringe swept to the left,
# a face lit from the upper left. Head at (9, 2); torso at (10, 15); arms at
# x 7 and 22 from the shoulder row; legs at x 10 and 17 from y 28 (their top
# rows sit under the jacket's hem, so a lifted foot never shows a gap).
W_HEAD_S = part([
    "...hHh.hHh....",
    "..hHGgGHHHHh..",
    ".hHGggGHHHHHh.",
    ".hGGHHHHHHHHh.",
    ".HGHHHHHHHHHh.",
    ".HHHHHHHhHHhh.",
    ".hHHSHHHSHHHh.",
    ".hLHSSHSSSHSh.",
    "sLSqqSSSSqqSss",
    "sLSSESSSSESSsz",
    ".SSSESSSSESSs.",
    ".sSSSSSsSSSSs.",
    "..sSSSssSSSs..",
    "...ssSSSSss...",
])

# The jacket in planes: the lit shoulder and a chest patch on the light's
# side, the far side a step down and under the chest in shadow, the waist
# drawn in, and a dark hem over the belt.
W_TORSO_S = part([
    "......ss......",
    ".....zssz.....",
    "..iiIIzzIIIj..",
    ".jiiIIIsIIJjj.",
    "jIiIIIJjJJJjjj",
    "IIIIIJJjJJJCWj",
    "IIIJJJJjJJJccj",
    "IIJJJJJjkkkkjj",
    "IIJJJJJjJJJjjj",
    "IIJJJJJjJJJjjj",
    ".jjJJJJjJJJjj.",
    ".IJJJJJjJJJjj.",
    ".IIJJJJjJJJjj.",
    ".IJJJJJjJJJjk.",
    ".kkkkkkkkkkkk.",
])

# Arms: a lit shoulder, the reflective band, a diagonal crease at the
# elbow, and the cuff's dark row over the hand.
W_ARM_S_L = part([
    "..jI",
    ".jiI",
    "jiIJ",
    "IIJJ",
    "YAAa",
    "AAaa",
    "IJJj",
    "IjJj",
    "IJjj",
    "IJJj",
    "kkkk",
    ".LSs",
    ".SSs",
    "..s.",
])
W_ARM_S_R = part([
    "Ij..",
    "JJj.",
    "JJjj",
    "JJjj",
    "AAax",
    "Aaax",
    "JJjk",
    "JjJk",
    "jJjk",
    "JJjk",
    "kkkk",
    "Ssz.",
    "Ssz.",
    ".z..",
])

# The arms mid-stride (studio review, CAST-03), drawn rather than slid: the
# arm coming forward (opposite the forward foot) reaches two rows lower and
# a texel wider as the forearm swings toward the camera, the hand a texel in
# under its cuff; the arm going back is two rows shorter, its hand hidden
# behind the hip, only the cuff showing.
W_ARM_S_L_FWD = part([
    "..jI.",
    ".jiI.",
    "jiIJ.",
    "IIJJ.",
    "YAAa.",
    "AAaa.",
    "IJJj.",
    "IjJjj",
    "IJjjJ",
    "IJJjj",
    "IJJjJ",
    "IJJjj",
    ".kkkk",
    "..LSs",
    "..SSs",
    "...s.",
])
W_ARM_S_R_FWD = part([
    ".Ij..",
    ".JJj.",
    ".JJjj",
    ".JJjj",
    ".AAax",
    ".Aaax",
    ".JJjk",
    "JJjJk",
    "JjJjk",
    "jJJjk",
    "JJJjk",
    "JJjjk",
    "kkkk.",
    "Ssz..",
    "Ssz..",
    ".z...",
])
W_ARM_S_L_BACK = part([
    "..jI",
    ".jiI",
    "jiIJ",
    "IIJJ",
    "YAAa",
    "AAaa",
    "IJJj",
    "IjJj",
    "IJjj",
    "jJJj",
    "kkkk",
    ".kk.",
])
W_ARM_S_R_BACK = part([
    "Ij..",
    "JJj.",
    "JJjj",
    "JJjj",
    "AAax",
    "Aaax",
    "JJjk",
    "JjJk",
    "jJjk",
    "jJjk",
    "kkkk",
    ".kk.",
])


def lifted(leg: list[str]) -> list[str]:
    """A boot in the air (CAST-03): its sole turns to the camera and the
    toe hangs a texel below it."""
    rows = list(leg)
    rows[-2] = "v" * len(rows[-2])
    rows[-1] = "".join("v" if i in (2, 3) else "." for i in range(len(rows[-1])))
    return rows


# Trousers: the lit edge, a knee catching the light, a shin crease, the
# cuff's break above the boot; boots with a glint at the toe and a sole.
W_LEG_S_L = part([
    "RPPPPp",
    "RPPPPp",
    "RPPPpp",
    "RPPPpp",
    "RPPPpp",
    "RPPPpp",
    "RRRPpp",
    "RPPPpp",
    "PPoPpp",
    "PPPPpp",
    "PPPppo",
    "PPPppo",
    "ooooop",
    "NnNBBb",
    "NBBBBb",
    "BBBBbb",
    "vvvvvv",
])
W_LEG_S_R = part([
    "PPPPpo",
    "PPPPpo",
    "PPPppo",
    "PPPppo",
    "PPPppo",
    "PPPppo",
    "PRRppo",
    "PPPppo",
    "PPopoo",
    "PPppoo",
    "PPppoo",
    "PPppoo",
    "oooooo",
    "NnBBbb",
    "BBBBbb",
    "BBBbbv",
    "vvvvvv",
])

# Reaching: working at something in front - the upper arms only, and from
# the front the forearms across the body with both hands at the work.
W_ARM_S_L_BENT = part(["..jI", ".jII", "jIIJ", "IIJJ", "YAAa", "AAaa", "IJJj", "jJJj"])
W_ARM_S_R_BENT = part(["Ij..", "JJj.", "JJjj", "JJjj", "AAax", "Aaax", "JJjk", "Jjjk"])
W_FOREARMS_S = part([
    ".IIIIIIJLSSsjjjjj..",
    "jJJJJJjjSSSsJJjjjk.",
    ".jjjjjjjzsszjjjjk..",
])


# Belt on the trousers below the jacket's hem, over the legs' top rows.
W_HIPS_S = part([
    ".TTTTTTUTTTTt.",
    ".RPPPPPpPPPPo.",
    ".RPPPPppPPPpo.",
])
W_HIPS_N = part([
    ".TTTTTTTTTTTt.",
    ".RPPPPPpPPPPo.",
    ".RPPPPppPPPpo.",
])
W_HIPS_E = part([
    ".TTTTTTTTUt.",
    ".RPPPPPPPpo.",
])


# From behind: hair to the nape, ears, the reflective band across the back.
W_HEAD_N = part([
    "...hHh.hHh....",
    "..hHGgGHHHHh..",
    ".hHGggGHHHHHh.",
    ".hGGHHHHHHHHh.",
    ".HGHHHHHHHHHh.",
    ".HGHHHHHHHHhh.",
    ".HHHHHHHHHHhh.",
    ".hHHHHHHHHhhh.",
    "sLHHHHHHHHhhss",
    "sSHHHHHHHhhhsz",
    ".shHHHHHHhhhs.",
    "..qhhhhhhhhq..",
    "...sSSSSSss...",
    "....ssssss....",
])

W_TORSO_N = part([
    "......ss......",
    ".....ssss.....",
    "..iiIIIIIIIj..",
    ".jiiIIIIIIJjj.",
    "jIiIIJJJJJJjjj",
    "IIIIJJJJJJJjjj",
    "IIJJJJJJJJJjjj",
    "YAAAAAAAAAAAAa",
    "AAAAAAAAAAAAaa",
    "IIJJJJJJJJJjjj",
    ".jjJJJJJJJJjj.",
    ".IJJJJJJJJJjj.",
    ".IIJJJJJJJJjj.",
    ".IJJJJJJJJJjk.",
    ".kkkkkkkkkkkk.",
])

# In profile, facing east (right). West is the mirror.
W_HEAD_E = part([
    "..hHh.hHh....",
    ".hHGgGHHHHh..",
    "hHGggGHHHHHh.",
    "hGHHHHHHHHHh.",
    "hHHHHHHHHHHHh",
    "hHHHHHHHHHhSh",
    "hHHHHHHHHSHSs",
    "hHHHHsLSSSqqs",
    "hHHHsSSSSSEs.",
    "qhHHsLSSSSESS",
    ".hhhzSSSSSSSL",
    ".qhhsSSSSSSz.",
    "..qsSSSSSss..",
    "...ssSSSSs...",
])

W_TORSO_E = part([
    ".....ss.....",
    ".....zss....",
    "...jiiIIIj..",
    "..jiiIIJJJj.",
    ".jIIIJJJJJjj",
    ".IIIJJJJJCWj",
    ".IIJJJJJJccj",
    ".IIJJJJJkkjj",
    ".IIJJJJJJjjj",
    ".IJJJJJJJjj.",
    ".jjJJJJJJjj.",
    ".IJJJJJJJjj.",
    ".IIJJJJJJjj.",
    ".IJJJJJJJjk.",
    ".kkkkkkkkkk.",
])


# ---------------------------------------------------------------------------
# The canvas: material and tone per texel, and which part put it there.

class Canvas:
    def __init__(self, w: int = FW, h: int = FH):
        self.w, self.h = w, h
        self.mat = [[None] * w for _ in range(h)]
        self.tone = [[0] * w for _ in range(h)]
        self.layer = [[-1] * w for _ in range(h)]
        self._next_layer = 0

    def stamp(self, rows: list[str], ox: int, oy: int, tone_shift: int = 0) -> None:
        layer = self._next_layer
        self._next_layer += 1
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch == "." or ch == " ":
                    continue
                px, py = ox + x, oy + y
                if not (0 <= px < self.w and 0 <= py < self.h):
                    continue
                material, tone = LEGEND[ch]
                self.mat[py][px] = material
                self.tone[py][px] = max(-2, min(2, tone + tone_shift))
                self.layer[py][px] = layer

    def stamp_pixels(self, pixels, material: str, tone: int) -> None:
        """Rasterised shapes (the rig's limbs) as one new layer."""
        layer = self._next_layer
        self._next_layer += 1
        for (px, py, t) in pixels:
            if 0 <= px < self.w and 0 <= py < self.h:
                self.mat[py][px] = material
                self.tone[py][px] = max(-2, min(2, tone + t))
                self.layer[py][px] = layer

    def contact_shadows(self) -> None:
        """A texel directly under or right of a part drawn in front of its own
        falls in that part's shadow - the light is up and to the left."""
        darken = []
        for y in range(self.h):
            for x in range(self.w):
                if self.mat[y][x] is None or self.mat[y][x] in ("eye", "white", "glow"):
                    continue
                mine = self.layer[y][x]
                for dx, dy in ((0, -1), (-1, 0)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.layer[ny][nx] > mine \
                            and self.mat[ny][nx] is not None:
                        darken.append((x, y))
                        break
        for x, y in darken:
            self.tone[y][x] = max(-2, self.tone[y][x] - 1)

    def seams(self, ramps: dict) -> None:
        """Where two materials of nearly the same value meet one above the
        other - dark hair on a dark collar, a jacket's hem on dark trousers -
        the lower one's top row goes a tone down, so the join reads."""
        luma = {m: _luma(r[0]) for m, r in ramps.items()}
        darken = []
        for y in range(1, self.h):
            for x in range(self.w):
                low, up = self.mat[y][x], self.mat[y - 1][x]
                if low is None or up is None or low == up:
                    continue
                if low in ("eye", "white", "glow") or up in ("eye", "white", "glow"):
                    continue
                if abs(luma[low] - luma[up]) < 18:
                    darken.append((x, y))
        for x, y in darken:
            self.tone[y][x] = max(-2, self.tone[y][x] - 1)

    def render(self, ramps: dict) -> Image.Image:
        self.seams(ramps)
        img = Image.new("RGBA", (self.w, self.h), CLEAR)
        px = img.load()
        for y in range(self.h):
            for x in range(self.w):
                m = self.mat[y][x]
                if m is not None:
                    px[x, y] = ramps[m][self.tone[y][x]]
                    STATS[(m, self.tone[y][x])] = STATS.get((m, self.tone[y][x]), 0) + 1
        # The outline, selective: every empty texel touching the figure takes
        # a deep shade of what it touches - dark, but the colour of the
        # thing - and on the lit top and left edges (the figure below it or
        # to its right) a lighter one, so the light side is not boxed in.
        out = img.copy()
        opx = out.load()
        for y in range(self.h):
            for x in range(self.w):
                if self.mat[y][x] is not None:
                    continue
                lit = None
                for dx, dy in ((0, 1), (1, 0)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.mat[ny][nx] is not None:
                        lit = self.mat[ny][nx]
                        break
                touching = None
                for dx, dy in ((-1, 0), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.mat[ny][nx] is not None:
                        touching = self.mat[ny][nx]
                        break
                if touching is not None:
                    opx[x, y] = _mix(ramps[touching][-2], OUTLINE_DARK, 0.62)
                elif lit is not None:
                    opx[x, y] = _mix(ramps[lit][-1], OUTLINE_DARK, 0.35)
        return out


def _mix(a, b, t: float):
    return tuple(round(a[i] * (1 - t) + b[i] * t) for i in range(3)) + (255,)


def _luma(rgb) -> float:
    return 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]


# (material, tone) -> texels rendered, for --preview's report.
STATS: dict = {}


# ---------------------------------------------------------------------------
# The rig.

def worker_frame(facing: str, kind: str, phase: int, blink: bool = False) -> Image.Image:
    """A frame of the worker, with his rim on its fixed screen side."""
    colour, side, strength = WORKER_RIM
    return rim_light(_worker_base(facing, kind, phase, blink), colour, side, strength, RIM_LOWEST)


def _worker_base(facing: str, kind: str, phase: int, blink: bool = False) -> Image.Image:
    if facing == "W":
        return _worker_base("E", kind, phase, blink).transpose(Image.FLIP_LEFT_RIGHT)
    c = Canvas()
    if kind == "reach":
        return _worker_reach(facing, phase)
    walk = kind == "walk"
    bobs = [0, 1, 0, -1, 0, 1, 0, -1]
    bob = bobs[phase] if walk else [0, 1][phase]
    if facing in ("S", "N"):
        # Feet: + toward the camera (lower on screen), - lifted.
        left = [1, 1, 0, -1, -1, -2, -3, -1][phase] if walk else 0
        right = [-1, -2, -3, -1, 1, 1, 0, -1][phase] if walk else 0
        if facing == "N":
            left, right = right, left
        # A boot high in its swing shows its sole (CAST-03).
        c.stamp(lifted(W_LEG_S_L) if left <= -2 else W_LEG_S_L, 9, 30 + left)
        c.stamp(lifted(W_LEG_S_R) if right <= -2 else W_LEG_S_R, 17, 30 + right)
        # On the two contact frames the hips and the jacket settle a texel
        # over the planted leg (CAST-03); the head stays over the feet.
        sway = 0
        if walk and phase in (0, 4):
            sway = -1 if left > right else 1
        c.stamp(W_HIPS_S if facing == "S" else W_HIPS_N, 9 + sway, 30 + bob)
        c.stamp(W_TORSO_S if facing == "S" else W_TORSO_N, 9 + sway, 15 + bob)
        # Arms swing against the legs: the arm opposite the forward foot comes
        # forward, its partner goes back - drawn swings, not slid parts.
        la = ra = 0
        if walk:
            la = 1 if right > 0 else (-1 if left > 0 else 0)
            ra = 1 if left > 0 else (-1 if right > 0 else 0)
        arm_l = W_ARM_S_L_FWD if la > 0 else (W_ARM_S_L_BACK if la < 0 else W_ARM_S_L)
        arm_r = W_ARM_S_R_FWD if ra > 0 else (W_ARM_S_R_BACK if ra < 0 else W_ARM_S_R)
        c.stamp(arm_l, 5 + sway, 17 + bob)
        c.stamp(arm_r, (22 if ra > 0 else 23) + sway, 17 + bob)
        head = W_HEAD_S if facing == "S" else W_HEAD_N
        if blink and facing == "S":
            head = _blink(head)
        # The head moves with the torso (studio review round 2, R2-05: a head
        # a frame behind pumped the neck two texels); only the crown's tufts
        # lag a frame, a texel at most, so the hair still has weight.
        if walk:
            head = _tufts_lag(head, bobs[(phase - 1) % 8] - bob)
        c.stamp(head, 9, 2 + bob - (1 if walk and bobs[(phase - 1) % 8] < bob else 0))
    else:
        near, far = _side_legs(phase if walk else None)
        swing = [1, 0.5, 0, -0.5, -1, -0.5, 0, 0.5][phase] if walk else 0.0
        # Far arm, far leg, near leg, torso, head, near arm.
        _arm_side(c, 15, 18 + bob, -swing, far_side=True)
        _leg_side(c, 14, 31, far, far_side=True)
        _leg_side(c, 15, 31, near, far_side=False)
        c.stamp(W_HIPS_E, 9, 30 + bob)
        c.stamp(W_TORSO_E, 9, 15 + bob)
        head = _blink(W_HEAD_E) if blink else W_HEAD_E
        c.stamp(head, 9, 2 + bob)
        _arm_side(c, 15, 18 + bob, swing, far_side=False)
    c.contact_shadows()
    return c.render(CAST["worker"])


def _worker_reach(facing: str, phase: int) -> Image.Image:
    """Working at something in front: at a panel on the wall (north), a
    terminal or a seal (east/west), something at the waist (south). Two
    frames that differ by a hand's texel - fiddling, not frozen."""
    c = Canvas()
    if facing in ("S", "N"):
        c.stamp(W_LEG_S_L, 9, 30)
        c.stamp(W_LEG_S_R, 17, 30)
        c.stamp(W_HIPS_S if facing == "S" else W_HIPS_N, 9, 30)
        c.stamp(W_TORSO_S if facing == "S" else W_TORSO_N, 9, 15)
        if facing == "S":
            c.stamp(W_ARM_S_L_BENT, 5, 17)
            c.stamp(W_ARM_S_R_BENT, 23, 17)
            c.stamp(W_FOREARMS_S, 7, 24 - phase)
        else:
            # From behind, the elbows lift out and the hands are at the panel,
            # hidden by the body; one elbow works a texel against the other.
            c.stamp(mirror(W_ARM_S_R_BENT), 4, 16 - phase)
            c.stamp(mirror(W_ARM_S_L_BENT), 24, 16 - (1 - phase))
        c.stamp(W_HEAD_S if facing == "S" else W_HEAD_N, 9, 2 - (1 if facing == "N" else 0))
    else:
        _arm_side(c, 15, 18, 2.0 + 0.2 * phase, far_side=True)
        _leg_side(c, 14, 31, (-3, 0), far_side=True)
        _leg_side(c, 15, 31, (2, 0), far_side=False)
        c.stamp(W_HIPS_E, 9, 30)
        c.stamp(W_TORSO_E, 9, 15)
        c.stamp(W_HEAD_E, 9, 2)
        _arm_side(c, 15, 18, 2.3 - 0.2 * phase, far_side=False)
    c.contact_shadows()
    return c.render(CAST["worker"])


def _tufts_lag(rows: list[str], lag: int) -> list[str]:
    """The head's crown tufts (its top row) a texel behind the head: lifted
    (lag -1: the rows start a row higher, the tufts doubled up) or settled
    (lag +1: the tufts drawn into the row below)."""
    if lag < 0:
        return [rows[0]] + rows
    if lag > 0:
        merged = "".join(t if t != "." else u for t, u in zip(rows[0], rows[1]))
        return ["." * len(rows[0]), merged] + rows[2:]
    return rows


def _blink(rows: list[str]) -> list[str]:
    """Eyes shut: the eye texels ('E') become a lid line. Only the eyes -
    'e' is grey hair and stubble on the cast that has it."""
    out = [r.replace("E", "s") for r in rows]
    # A lid line where the upper eye row was.
    for i, r in enumerate(rows):
        if "E" in r:
            out[i] = "".join("z" if ch == "E" else out[i][j] for j, ch in enumerate(r))
            break
    return out


# Side-view legs: (thigh, shin) angles in degrees from straight down,
# positive swinging forward (east). Near leg's cycle; the far leg runs half a
# cycle behind.
LEG_CYCLE = [(24, 4), (14, -8), (0, 0), (-14, -8), (-22, -28), (-12, -48), (18, -44), (30, 6)]
IDLE_LEG = (0, 0)


def _side_legs(phase):
    if phase is None:
        return (2, 0), (-3, 0)
    near = LEG_CYCLE[phase]
    far = LEG_CYCLE[(phase + 4) % 8]
    return near, far


def _segment_pixels(x0, y0, angle_deg, length, width):
    """Texels of a thick segment hanging from (x0, y0) at an angle."""
    a = math.radians(angle_deg)
    dx, dy = math.sin(a), math.cos(a)
    x1, y1 = x0 + dx * length, y0 + dy * length
    pixels = set()
    half = width / 2.0
    minx, maxx = int(min(x0, x1) - width - 1), int(max(x0, x1) + width + 1)
    miny, maxy = int(min(y0, y1) - width - 1), int(max(y0, y1) + width + 1)
    for py in range(miny, maxy + 1):
        for px in range(minx, maxx + 1):
            cx, cy = px + 0.5, py + 0.5
            # Distance from the texel centre to the segment.
            vx, vy = x1 - x0, y1 - y0
            wx, wy = cx - x0, cy - y0
            t = max(0.0, min(1.0, (wx * vx + wy * vy) / (vx * vx + vy * vy)))
            ex, ey = x0 + t * vx - cx, y0 + t * vy - cy
            if ex * ex + ey * ey <= half * half:
                pixels.add((px, py))
    return pixels, (x1, y1)


def _shade_limb(pixels):
    """Light the left edge of a limb and shade its right edge."""
    out = []
    for (x, y) in pixels:
        t = 0
        if (x - 1, y) not in pixels:
            t = 1
        elif (x + 1, y) not in pixels:
            t = -1
        out.append((x, y, t))
    return out


def _leg_side(c: Canvas, hx: int, hy: int, pose, far_side: bool) -> None:
    thigh, shin = pose
    tp, knee = _segment_pixels(hx + 0.5, hy, thigh, 6.5, 6.0)
    sp, ankle = _segment_pixels(knee[0], knee[1], shin, 6.5, 5.0)
    leg = tp | sp
    shift = -1 if far_side else 0
    c.stamp_pixels(_shade_limb(leg), "pants", shift)
    # The boot: a wedge pointing forward from the ankle.
    ax, ay = int(round(ankle[0])), int(round(ankle[1]))
    boot = set()
    for yy in range(ay - 1, ay + 3):
        for xx in range(ax - 2, ax + 4):
            if yy == ay + 2 and xx == ax + 3:
                continue
            if yy == ay - 1 and xx > ax + 1:
                continue
            boot.add((xx, yy))
    c.stamp_pixels([(x, y, (1 if y == ay - 1 else (-1 if y == ay + 2 else 0))) for x, y in boot],
                   "boots", shift)


def _arm_side(c: Canvas, sx: int, sy: int, swing: float, far_side: bool,
              band: bool = True, bare: bool = False) -> None:
    upper = 26 * swing
    fore = upper + 14 * max(0.0, swing) + 6
    up, elbow = _segment_pixels(sx + 0.5, sy + 1, upper, 5.0, 5.0)
    lo, wrist = _segment_pixels(elbow[0], elbow[1], fore, 4.5, 4.2)
    shift = -1 if far_side else 0
    if bare:
        # Sleeves rolled to the elbow: the forearm is skin.
        c.stamp_pixels(_shade_limb(up), "top", shift)
        c.stamp_pixels(_shade_limb(lo - up), "skin", shift)
    else:
        c.stamp_pixels(_shade_limb(up | lo), "top", shift)
    # The amber band around the upper arm.
    stripe = [(x, y, 0) for (x, y) in up if int(sy + 3) <= y <= int(sy + 4)]
    if band and stripe and not far_side:
        c.stamp_pixels(stripe, "accent", 0)
    hp, _ = _segment_pixels(wrist[0], wrist[1], fore, 1.0, 2.6)
    c.stamp_pixels([(x, y, 0) for (x, y) in hp], "skin", shift)


# ---------------------------------------------------------------------------
# The cast. They stand (no walk), so each is a head, a torso, arms, hips and
# legs per facing; the legs, hips and side arms are the worker's rig.

ARM_PLAIN_L = part([
    "..jI", ".jiI", "jiIJ", "IIJJ", "IJJj", "IJJj", "IJJj", "IjJj", "IJjj", "IJJj",
    "kkkk", ".LSs", ".SSs", "..s.",
])
ARM_PLAIN_R = part([
    "Ij..", "JJj.", "JJjj", "JJjj", "JJjk", "JJjk", "JJjk", "JjJk", "jJjk", "JJjk",
    "kkkk", "Ssz.", "Ssz.", ".z..",
])
# Crossed arms, for the guarded pose: upper arms to the elbow, forearms
# folded across the chest.
ARM_UPPER_L = part(["..jI", ".jII", "jIIJ", "IIJJ", "IJJj", "IJJj", "IJJj", "jJJj"])
ARM_UPPER_R = part(["Ij..", "JJj.", "JJjj", "JJjj", "JJjk", "JJjk", "JJjk", "Jjjk"])
ARMS_CROSSED = part([
    "..jIIIIIIIIIIIIj..",
    ".jIJJJJJJJJJJJJJSs",
    "jIJJJJJJJJJJJJJjSs",
    "LSIIIIIIIIIIIIIJj.",
    "SsjJJJJJJJJJJJjjk.",
    ".s..kkkkkkkkkk....",
])

# Mara's head (studio review round 2, R2-05), matched to her portrait: white
# hair in locks split by grooves (hair -1), a sheen along the sweep and two
# lock tips breaking the outline on the swept side; the sides and nape an
# undercut, one solid band of stubble (hair -2) meeting the skin at the
# nape - a checker of skin and stubble read as plaid at the follow zoom
# (round 2 sign-off); brows short and high; an eye white beside each pupil;
# the idle mouth a flat skin -2 line.
MARA = {
    "head_S": part([
        ".....HG.......",
        "...hHHGHHH....",
        "..hHHhHGHhHH..",
        ".hHHhHHhGHHhq.",
        "HHHhHHhHHGhHsq",
        ".HHHhHHSSGhqsq",
        ".qHHHSSSSSSsqs",
        ".sqHSqqSSqqSs.",
        "sLSHSSSSSSSSss",
        "sLSSwESSSEwSsz",
        ".SSSSESSSESSs.",
        ".sSSSSSsSSSSs.",
        "..sSSSzzSSSs..",
        "...ssSSSSss...",
    ]),
    "head_N": part([
        ".....HG.......",
        "...hHHGHHH....",
        "..hHHhHGHhHH..",
        ".hHHhHHhGHHhq.",
        "HHHhHHhHHGhHqq",
        ".HHHhHHhHHhHqq",
        ".qHHHhHHhHHhqq",
        ".qqHHHhHHHhqq.",
        "sqqqHHHhHHqqqs",
        "sLqqqhHhHqqqqz",
        ".sqqqqqqqqqqs.",
        "..sqqqqqqqqs..",
        "...sqqqqqss...",
        "....ssqsss....",
    ]),
    "head_E": part([
        "....HG.......",
        "..hHHGHHH....",
        ".hHhHHGHhHH..",
        "HHHhHHhGHHhH.",
        ".HhHHhHHGHhHS",
        "qqqHHhHHSGHSs",
        "qqqqHHSSSSSSs",
        "qqqqHSSqqSSSs",
        "qqqqszSSSSwES",
        "qqqsSSSSSSSES",
        ".qqszSSSSSSSL",
        ".qqssSSSSSSz.",
        "..ssSSSSSss..",
        "...ssSSSSs...",
    ]),
    "torso_S": part([
        "......ss......",
        ".....zssz.....",
        "..iIAAzzAAIj..",
        ".jiIIAssAIJjj.",
        "jIiIJJAkAJJjjj",
        "IIIIJJJkJJCWjj",
        "IIIJJJJkJJccjj",
        "IIJJJJJkkkkkjj",
        "IIJJJJJkJJJjjj",
        "IIJJJJJkJJJjjj",
        ".jjJJJJkJJJjj.",
        ".IJJJJJkJJJjj.",
        ".IIJJJJkJJJjj.",
        ".IJJJJJkJJJjk.",
        ".kkkkkkkkkkkk.",
    ]),
    "torso_N": part([
        "......ss......",
        ".....ssss.....",
        "..iIAAAAAAIj..",
        ".jiIIIIIIIJjj.",
        "jIiIJJJJJJJjjj",
        "IIIIJJJJJJJjjj",
        "IIIJJJJJJJJjjj",
        "IIJJJJJJJJJjjj",
        "IIJJJJJJJJJjjj",
        "IIJJJJJJJJJjjj",
        ".jjJJJJJJJJjj.",
        ".IJJJJJJJJJjj.",
        ".IIJJJJJJJJjj.",
        ".IJJJJJJJJJjk.",
        ".kkkkkkkkkkkk.",
    ]),
    "torso_E": part([
        ".....ss.....",
        ".....zss....",
        "...jiiAAAj..",
        "..jiiIJJAjj.",
        ".jIIIJJJJAjj",
        ".IIIJJJJJCWj",
        ".IIJJJJJJccj",
        ".IIJJJJJkkjj",
        ".IIJJJJJJjjj",
        ".IJJJJJJJjj.",
        ".jjJJJJJJjj.",
        ".IJJJJJJJjj.",
        ".IIJJJJJJjj.",
        ".IJJJJJJJjk.",
        ".kkkkkkkkkk.",
    ]),
    "arm_S_L": ARM_PLAIN_L, "arm_S_R": ARM_PLAIN_R,
}

RASK = {
    "head_S": part([
        "....hHHHHh....",
        "..hHGHHHHHHh..",
        ".hGHHHHHHHHHh.",
        ".GHHHHHHHHHHh.",
        ".HHHHHHHHHHHh.",
        "hGGGGGGGGGGGhh",
        "qhhhhhhhhhhhhq",
        "eLSSSSSSSSSSsw",
        "esSSSSSSSSSSsw",
        "esSeeSSSSeeSsw",
        ".SsSESSSSESsS.",
        ".sSSSSSssSSSs.",
        "..eSSsssSSSw..",
        "...eeSSSSww...",
    ]),
    "head_N": part([
        "....hHHHHh....",
        "..hHGHHHHHHh..",
        ".hGHHHHHHHHHh.",
        ".GHHHHHHHHHHh.",
        ".HHHHHHHHHHHh.",
        "hGGGGGGGGGGGhh",
        "qhhhhhhhhhhhhq",
        "feeeeeeeeeeeew",
        "seeeeeeeeeewws",
        "seeeeeeeeewwwz",
        ".weeeeeeewwww.",
        "..sSSSSSSSss..",
        "...sSSSSSss...",
        "....ssssss....",
    ]),
    "head_E": part([
        "...hHHHHh....",
        ".hHGHHHHHh...",
        "hGHHHHHHHHh..",
        "hHHHHHHHHHHh.",
        "hHHHHHHHHHHHh",
        "hGGGGGGGGGGGh",
        "qhhhhhhhhhhhq",
        "feeeesLSSSSSs",
        "eeeewzSSSSSSs",
        "weeesSSSSeeSs",
        ".weesSSSSSESS",
        ".wwesSSSSSSSL",
        "..weSSSSssw..",
        "...ewSSSwww..",
    ]),
    "torso_S": part([
        "......ss......",
        ".....zssz.....",
        "..iIaIzzIaIj..",
        ".jiIaIIsIIajj.",
        "jIiJaAAAAAajjj",
        "IIIJAYAAAAajjj",
        "IIJJAAAAAAaJjj",
        "IIJJAAAtAAaJjj",
        "IJJJAAAAAAaJjj",
        "IJJAAAAAAAAajj",
        ".IJAAAAAAAAaj.",
        ".IAAAAAtAAAaa.",
        ".IAAAAAAAAAaa.",
        ".aAAAAAAAtAax.",
        ".aAAAAAAAAAax.",
    ]),
    "torso_N": part([
        "......ss......",
        ".....ssss.....",
        "..jIaIIIIaIj..",
        ".jIIIaIIaIIJj.",
        "jIIJJJaaJJJJJj",
        "IIJJJJaaJJJJJj",
        "IJJJJaJJaJJJJj",
        "IJJJaJJJJaJJJj",
        "IJJaJJJJJJaJJj",
        "IJJJJJJJJJJJJj",
        ".IJJJJJJJJJJj.",
        ".IJJJJJJJJJJj.",
        ".aaaaaaaaaaaa.",
        ".jJJJaAaJJJJk.",
        ".jjJJJaJJJJjk.",
    ]),
    "torso_E": part([
        ".....ss.....",
        ".....zss....",
        "...jIIaIIj..",
        "..jIIIJaAAj.",
        ".jIIJJJJAAAj",
        ".IIJJJJJAAAa",
        ".IJJJJJJAAAa",
        ".IJJJJJJAtAa",
        ".IJJJJJJAAAa",
        ".IJJJJJJAAAa",
        ".IJJJJJAAAAa",
        ".IJJJJJAAAAa",
        ".IJJJJJAAtAa",
        ".jJJJJJAAAAx",
        ".jjJJJJAAAAx",
    ]),
    # The apron runs on over the trousers to the knee.
    "over_S": part([
        ".aAAAAAAAAAax.",
        ".aAAAtAAAAAax.",
        ".aAAAAAAAAAax.",
        ".aAAAAAAAtAax.",
        ".aAAAAAAAAAax.",
        ".aAAAAAAAAAax.",
        ".xaaaaaaaaaax.",
    ]),
    "over_E": part([
        "......aAAAx.",
        "......aAAAx.",
        ".....aAAAAx.",
        ".....aAtAAx.",
        ".....aAAAAx.",
        ".....xaaaax.",
    ]),
    # Sleeves rolled to the elbow: the lit side of the shirt, the far side
    # down a step, the roll's dark row over the bare forearm.
    "arm_S_L": part([
        "..jI", ".jiI", "jiIJ", "IIJj", "IJjj", "IJJj", "kkkk", "LSSs", "LSSs", "SSSs",
        "sSSs", ".LSs", ".SSs", "..s.",
    ]),
    "arm_S_R": part([
        "Ij..", "JJj.", "JJjj", "Jjjj", "JJjk", "Jjjk", "kkkk", "SSsz", "SSsz", "SSsz",
        "Sssz", "Ssz.", "Ssz.", ".z..",
    ]),
    "bare_forearm": True,
}

HOLM = {
    "head_S": part([
        ".....hHHh.....",
        "....hGgGHh....",
        "....hHHHhh....",
        "..hHHqqqqHHh..",
        ".hGGggGHHHHHh.",
        ".HGHHHHhHHHHh.",
        ".HHHHSShSSHHh.",
        ".hHLSSSSSSSHh.",
        ".hSqqSSSSqqSh.",
        "sLaEWaSSaESas.",
        "sSSaaSSSSaaSsz",
        ".sSSSSSsSSSSs.",
        "..sSSSssSSSs..",
        "...ssSSSSss...",
    ]),
    "head_N": part([
        ".....hHHh.....",
        "....hGgGHh....",
        "....hHHHhh....",
        "..hHHqqqqHHh..",
        ".hGGggGHHHHHh.",
        ".HGHHHHHHHHHh.",
        ".HHHHHHHHHHhh.",
        ".hHHHHHHHHHhh.",
        "shHHHHHHHHhhhs",
        "sShHHHHHHhhhsz",
        ".sqhhhhhhhhqs.",
        "..sSSSSSSSss..",
        "...sSSSSSss...",
        "....ssssss....",
    ]),
    "head_E": part([
        "..hHHh.......",
        ".hGgHHh......",
        ".hHHHhh......",
        "..hqqqHHHh...",
        ".hGggHHHHHh..",
        "hGHHHHHHHHHh.",
        "hHHHHHHHSSSh.",
        "hHHHHHhLSSSSs",
        "hHHHhsSSqqSSs",
        "hHHhszaaaaEWa",
        "qhHhsSSSSSaSS",
        ".hhhzSSSSSSSL",
        "..qsSSSSSzs..",
        "...ssSSSSs...",
    ]),
    "torso_S": part([
        "......sS......",
        ".....jIIj.....",
        "..iiIjAxjIIj..",
        ".jiiIIIxIIJjj.",
        "jIiIIJJxJJJjjj",
        "IIIIJJJxJJJjjj",
        "IIIJJJJxJJJjjj",
        "IIJJJJJxkkkkjj",
        "IIJJJJJxJJJjjj",
        "IIJJJJJxJJJjjj",
        ".jjJJJJxJJJjj.",
        ".IJJJJJxJJJjj.",
        ".IIJJJJxJJJjj.",
        ".IJJJJJxJJJjk.",
        ".kkkkkkxkkkkk.",
    ]),
    "torso_N": part([
        "......II......",
        ".....jIIj.....",
        "..iiIIIIIIIj..",
        ".jiiIIIIIIJjj.",
        "jIiIIJJJJJJjjj",
        "IIIIJJJJJJJjjj",
        "IIIJJJJJJJJjjj",
        "IIJJJJJJJJJjjj",
        "IIJJJJJJJJJjjj",
        "IIJJJJJJJJJjjj",
        ".jjJJJJJJJJjj.",
        ".IJJJJJJJJJjj.",
        ".IIJJJJJJJJjj.",
        ".IJJJJJJJJJjk.",
        ".kkkkkkkkkkkk.",
    ]),
    "torso_E": part([
        ".....II.....",
        ".....jIj....",
        "...jiiIAxj..",
        "..jiiIJJJxj.",
        ".jIIIJJJJjxj",
        ".IIIJJJJJjxj",
        ".IIJJJJJJjxj",
        ".IIJJJJJkkxj",
        ".IIJJJJJJjxj",
        ".IJJJJJJJjj.",
        ".jjJJJJJJjj.",
        ".IJJJJJJJjj.",
        ".IIJJJJJJjj.",
        ".IJJJJJJJjk.",
        ".kkkkkkkkkk.",
    ]),
    "arm_S_L": ARM_PLAIN_L, "arm_S_R": ARM_PLAIN_R,
}

def lengthen(rows: list[str], at_row: int, n: int) -> list[str]:
    """A part map made taller by repeating one of its rows n more times."""
    return rows[:at_row + 1] + [rows[at_row]] * n + rows[at_row + 1:]


def widen(rows: list[str], at_col: int, n: int) -> list[str]:
    """A part map made wider by repeating one of its columns n more times."""
    return [r[:at_col + 1] + r[at_col] * n + r[at_col + 1:] for r in rows]


# Holm is the tallest and narrowest: a long uniform coat, the head two
# texels higher, the torso two rows longer, arms drawn in; the coat's skirt
# runs over the belt and the tops of the legs.
for _facing in ("S", "N", "E"):
    HOLM["torso_" + _facing] = lengthen(HOLM["torso_" + _facing], 8, 2)
HOLM["over_S"] = part([
    "IIJJJJJAJJJjjj",
    ".IJJJJJAJJJjj.",
    ".IIJJJJAJJJjj.",
    ".kkkkkkAkkkkk.",
])
HOLM["over_E"] = part([
    ".IIJJJJJJjj.",
    ".IJJJJJJJjj.",
    ".IIJJJJJJjj.",
    ".kkkkkkkkkk.",
])
# Rask is broad and stooped: a torso a column wider each side, the head a
# texel lower and, in profile, a texel forward; shoulders that slope into
# arms set a row lower.
for _facing in ("S", "N"):
    RASK["torso_" + _facing] = widen(widen(RASK["torso_" + _facing], 12, 1), 1, 1)
# Mara's shoulders are square: they stand a texel past her arms.
MARA["arm_S_L"] = part([
    "iiijI", "iiiiI", ".jiIJ", ".IIJJ", ".IJJj", ".IJJj", ".IJJj", ".IjJj", ".IJjj", ".IJJj",
    ".kkkk", "..LSs", "..SSs", "...s.",
])
MARA["arm_S_R"] = part([
    "Ijjjk", "JJjjk", "JJjj.", "JJjj.", "JJjk.", "JJjk.", "JJjk.", "JjJk.", "jJjk.", "JJjk.",
    "kkkk.", "Ssz..", "Ssz..", ".z...",
])

# Where each figure's parts go (texels in the 32x48 frame).
LAYOUT_DEFAULT = {"legs": (9, 17), "arms": (5, 23), "arm_dy": 2, "head_y": 2, "torso": (9, 15),
                  "head_dx_e": 0}
LAYOUT = {
    "mara": {"legs": (8, 18), "arms": (4, 23)},
    "rask": {"arms": (4, 24), "arm_dy": 3, "head_y": 3, "torso": (8, 15), "head_dx_e": 1},
    "holm": {"arms": (6, 22), "head_y": 0, "torso": (9, 13)},
}

NPCS = {"mara": MARA, "rask": RASK, "holm": HOLM}


# Where each face's mouth is (row, column of its left texel) in the S and E
# heads - W is E flipped. Talking opens it from 2x1 to 2x2 in the deep skin
# and dips the head a texel (CAST-03); the body holds still.
MOUTHS = {
    "mara": {"S": (12, 6), "E": (11, 9)},
    "rask": {"S": (12, 6), "E": (12, 8)},
    "holm": {"S": (12, 6), "E": (12, 8)},
}


def _open_mouth(rows: list[str], at) -> list[str]:
    row, col = at
    out = list(rows)
    for r in (row, row + 1):
        line = list(out[r])
        for c in (col, col + 1):
            if line[c] != ".":
                line[c] = "z"
        out[r] = "".join(line)
    return out


def npc_frame(name: str, facing: str, phase: int, guarded: bool = False,
              blink: bool = False, talk: bool = False) -> Image.Image:
    """A frame of an NPC with the portrait's rim, on the portrait's side of
    the screen whichever way they face (a west frame is the east one
    flipped, and only then lit)."""
    colour, side = RIM[name]
    return rim_light(_npc_base(name, facing, phase, guarded, blink, talk), colour, side, lowest=RIM_LOWEST)


def _npc_base(name: str, facing: str, phase: int, guarded: bool = False,
              blink: bool = False, talk: bool = False) -> Image.Image:
    if facing == "W":
        return _npc_base(name, "E", phase, guarded, blink, talk).transpose(Image.FLIP_LEFT_RIGHT)
    spec = NPCS[name]
    lay = dict(LAYOUT_DEFAULT)
    lay.update(LAYOUT.get(name, {}))
    tx, ty = lay["torso"]
    ax_l, ax_r = lay["arms"]
    arm_y = ty + lay["arm_dy"]
    c = Canvas()
    bob = [0, 1][phase]
    if facing in ("S", "N"):
        lx, rx = lay["legs"]
        c.stamp(W_LEG_S_L, lx, 30)
        c.stamp(W_LEG_S_R, rx, 30)
        c.stamp(W_HIPS_S if facing == "S" else W_HIPS_N, 9, 30 + bob)
        if "over_S" in spec:
            c.stamp(spec["over_S"], 9, 30 + bob)
        c.stamp(spec["torso_" + facing], tx, ty + bob)
        if guarded and facing == "S":
            c.stamp(ARM_UPPER_L, ax_l + (1 if len(spec["arm_S_L"][0]) > 4 else 0), arm_y + bob)
            c.stamp(ARM_UPPER_R, ax_r, arm_y + bob)
            c.stamp(ARMS_CROSSED, 7, arm_y + 6 + bob)
        elif facing == "S":
            c.stamp(spec["arm_S_L"], ax_l, arm_y + bob)
            c.stamp(spec["arm_S_R"], ax_r, arm_y + bob)
        else:
            # From behind the arms swap sides and the shadowed one is on the left.
            c.stamp(mirror(spec["arm_S_R"]), ax_l, arm_y + bob)
            c.stamp(mirror(spec["arm_S_L"]), ax_r, arm_y + bob)
        head = spec["head_" + facing]
        if blink and facing == "S":
            head = _blink(head)
        dip = 0
        if talk and facing == "S":
            head = _open_mouth(head, MOUTHS[name]["S"])
            dip = 1
        c.stamp(head, 9, lay["head_y"] + bob + dip)
    else:
        bare = bool(spec.get("bare_forearm", False))
        _arm_side(c, 15, arm_y + 1 + bob, 0.0, far_side=True, band=False, bare=bare)
        _leg_side(c, 14, 31, (-3, 0), far_side=True)
        _leg_side(c, 15, 31, (2, 0), far_side=False)
        c.stamp(W_HIPS_E, 9, 30 + bob)
        if "over_E" in spec:
            c.stamp(spec["over_E"], 9, 30 + bob)
        c.stamp(spec["torso_E"], 9, ty + bob)
        head = _blink(spec["head_E"]) if blink else spec["head_E"]
        dip = 0
        if talk:
            head = _open_mouth(head, MOUTHS[name]["E"])
            dip = 1
            # The dipped chin comes down over the near shoulder: the head goes
            # on last, so no jacket texel lands on the jaw (R2-05).
            _arm_side(c, 15, arm_y + 1 + bob, 0.0, far_side=False, band=False, bare=bare)
        c.stamp(head, 9 + lay["head_dx_e"], lay["head_y"] + bob + dip)
        if not talk:
            _arm_side(c, 15, arm_y + 1 + bob, 0.0, far_side=False, band=False, bare=bare)
    c.contact_shadows()
    return c.render(CAST[name])


def rim_light(img: Image.Image, colour, side: str, strength: float = 0.4,
              lowest: int = 30) -> Image.Image:
    """The portrait's rim light on the figure's outer edge: in each row, the
    texel just inside the first outline reached from the light's side,
    tinted toward the light's colour - only the silhouette (studio review
    round 2, R2-05: lighting every edge put a stripe down the inside of
    Mara's legs)."""
    out = img.copy()
    src = img.load()
    dst = out.load()
    w, h = img.size
    inward = 1 if side == "left" else -1
    for y in range(min(h, lowest)):
        xs = range(w) if side == "left" else range(w - 1, -1, -1)
        first = next((x for x in xs if src[x, y][3] != 0), None)
        if first is None:
            continue
        x = first + inward
        if not (0 <= x < w) or src[x, y][3] == 0 or _is_outline(src, x, y, w, h):
            continue
        r, g, b, a = src[x, y]
        dst[x, y] = (round(r + (colour[0] - r) * strength), round(g + (colour[1] - g) * strength),
                     round(b + (colour[2] - b) * strength), a)
    return out


def _is_outline(px, x, y, w, h) -> bool:
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if not (0 <= nx < w and 0 <= ny < h) or px[nx, ny][3] == 0:
            return True
    return False


def npc_sheet(name: str) -> Image.Image:
    """build_cast's layout at 2x - row 0: N0 N1 E0 E1 S0; row 1: S1 W0 W1
    guarded-S0 guarded-S1; row 2: blinks S0 S1 E0 E1 W0; row 3: talking S
    E W (CAST-03: the head dipped, the mouth open)."""
    frames = [("N", 0, False, False), ("N", 1, False, False), ("E", 0, False, False),
              ("E", 1, False, False), ("S", 0, False, False),
              ("S", 1, False, False), ("W", 0, False, False), ("W", 1, False, False),
              ("S", 0, True, False), ("S", 1, True, False),
              ("S", 0, False, True), ("S", 1, False, True), ("E", 0, False, True),
              ("E", 1, False, True), ("W", 0, False, True)]
    sheet = Image.new("RGBA", (FW * 5, FH * 4), CLEAR)
    for index, (facing, phase, guarded, blink) in enumerate(frames):
        col, row = index % 5, index // 5
        sheet.alpha_composite(npc_frame(name, facing, phase, guarded, blink), (col * FW, row * FH))
    for col, facing in enumerate(("S", "E", "W")):
        sheet.alpha_composite(npc_frame(name, facing, 0, talk=True), (col * FW, 3 * FH))
    return sheet

# ---------------------------------------------------------------------------

def worker_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (FW * 14, FH * 4), CLEAR)
    for row, facing in enumerate(("S", "E", "N", "W")):
        frames = [worker_frame(facing, "idle", 0), worker_frame(facing, "idle", 1),
                  worker_frame(facing, "idle", 0, True), worker_frame(facing, "idle", 1, True)]
        frames += [worker_frame(facing, "walk", p) for p in range(8)]
        frames += [worker_frame(facing, "reach", p) for p in range(2)]
        for col, im in enumerate(frames):
            sheet.alpha_composite(im, (col * FW, row * FH))
    return sheet


def preview(sheet: Image.Image, out_dir: Path, name: str, zoom: int = 5) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    bg = Image.new("RGBA", sheet.size, (38, 44, 54, 255))
    bg.alpha_composite(sheet)
    bg.resize((sheet.width * zoom, sheet.height * zoom), Image.NEAREST).save(out_dir / f"{name}_sheet.png")


def _ellipse(cx: float, cy: float, rx: float, ry: float):
    """Texels of an ellipse, each with a tone from its height in the shape:
    lit along the top, shadowed toward the belly."""
    out = []
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                t = 1 if dy < -0.55 else (0 if dy < 0.25 else (-1 if dy < 0.7 else -2))
                out.append((x, y, t))
    return out


# DV-4's sheet: seven 40x48 frames. 0-3 a slow breath while it browses (the
# barrel swells half a texel on 1 and 2); 4-6 the head coming up toward the
# glass, frame 6 held while someone stands close (creature_presence.gd). The
# frame was 32 wide and cut the snout and the rump off at its edges (studio
# review round 2, R2-05): the animal is drawn as before, DV4_SHIFT texels in
# from the left of a frame DV4_FW wide, with its outline closed all round.
DV4_BREATHS = 4
DV4_LIFTS = 3
DV4_SWELL = [0.0, 0.5, 0.5, 0.0]
DV4_FW = 40
DV4_SHIFT = 4
DV4_TAPER = 40  # legs 3 texels wide above this row, 2 below


class _Shifted:
    """A canvas whose stamps land dx texels to the right; everything else
    goes to the canvas itself."""

    def __init__(self, canvas, dx: int):
        self._canvas, self._dx = canvas, dx

    def stamp_pixels(self, pixels, material, tone):
        self._canvas.stamp_pixels([(x + self._dx, y, t) for x, y, t in pixels], material, tone)

    def __getattr__(self, name):
        return getattr(self._canvas, name)


def dv4_frame(frame: int) -> Image.Image:
    """DV-4 in profile, head to the left, carried low and forward: an animal,
    not a machine. Barrel-bodied - most of it is fermentation gut - with a
    sagging belly notched along its line and a hide patched darker, a thick
    neck sloping down to a long head with a heavy jaw, a rounded snout and
    the pale working lip, an ear that droops, a wet eye; a short tail; four
    legs tapering from the thigh, the front ones bulging at the knee, the
    hind ones stepping back at the hock and forward again, on rounded hooves
    notched at the toe. One girth strap with its paper tag. The spine's
    highlight rides the barrel's top, strongest mid-back. Breathing frames
    swell the barrel and work the lip and ear; lifting frames raise the head
    toward the glass."""
    breath = frame if frame < DV4_BREATHS else 0
    lift = frame - DV4_BREATHS + 1 if frame >= DV4_BREATHS else 0
    phase = breath % 2
    swell = DV4_SWELL[breath]
    shifted = (1 if phase == 0 else 2) if lift == 0 else -1
    c = _Shifted(Canvas(DV4_FW, FH), DV4_SHIFT)
    # Far legs first (darker), then the near ones over them.
    legs = [(14, False, True), (27, True, True), (10, False, False), (23, True, False)]
    for index, (lx, hind, far) in enumerate(legs):
        up = 1 if index == shifted else 0
        shade = -1 if far else 0
        pixels = []
        foot_x = lx
        for y in range(32, 44 - up):
            upper = y < 38
            x0 = lx
            if hind and 37 <= y <= 38:
                x0 = lx + 1  # the hock: two rows back...
            # Tapering from the knee: three texels, the back one shaded a
            # step deeper as it narrows, then two.
            width = 3 if y < DV4_TAPER else 2
            left = x0 - (1 if (not hind and y in (37, 38)) else 0)  # the front knee
            xs = list(range(left, x0 + width))
            for x in xs:
                t = 1 if x == xs[0] else (-1 if x == xs[-1] else 0)
                if x == xs[-1] and width == 3 and y >= DV4_TAPER - 2:
                    t -= 1
                pixels.append((x, y, t + shade))
            foot_x = x0
        c.stamp_pixels(pixels, "pants", 0)
        # A rounded three-texel hoof, notched at the toe.
        hy = 44 - up
        hoof = [(foot_x - 1, hy, 0), (foot_x, hy, 1), (foot_x + 1, hy, 0),
                (foot_x - 1, hy + 1, -1), (foot_x + 1, hy + 1, -1)]
        c.stamp_pixels([(x, y, t + shade) for x, y, t in hoof], "boots", 0)
    # The tail, hanging off the rump, swaying a texel between breaths.
    sway = phase
    tail = [(30, 25, 0), (31, 26, 0), (31, 27, -1), (31 - sway, 28, -1), (31 - sway, 29, -1),
            (30 - sway, 30, -1), (31 - sway, 30, -2)]
    c.stamp_pixels(tail, "top", 0)
    # The barrel and its sagging belly, swelling with the breath.
    barrel = _ellipse(19.5, 26.5, 11.0, 7.5 + swell)
    c.stamp_pixels(barrel, "top", 0)
    belly = _ellipse(18.5, 30.5 + swell, 8.5, 4.5)
    c.stamp_pixels(belly, "top", -1)
    # Notches along the belly's line.
    low = {}
    for x, y, _t in belly:
        low[x] = max(low.get(x, -1), y)
    c.stamp_pixels([(x, low[x], -2) for x in (13, 17, 22) if x in low], "top", 0)
    # The neck, sloping down into the head - or rising as the head lifts.
    head_x, head_y = 6.0 + 0.6 * lift, 33.0 - 2.6 * lift
    neck = []
    for y in range(21, int(head_y) + 2):
        for x in range(4, 13):
            span = max(1.0, head_y - 21.0)
            front = 12 - (y - 21) * (12 - head_x - 1.5) / span
            back = 12.5 - (y - 21) * 0.1
            if front <= x <= back and x >= 3:
                neck.append((x, y, 1 if y < 24 else (0 if y < head_y - 2 else -1)))
    c.stamp_pixels(neck, "top", 0)
    # The long head with its heavy jaw, the rounded snout, the working lip.
    c.stamp_pixels(_ellipse(head_x, head_y, 5.0, 3.6), "top", 0)
    c.stamp_pixels(_ellipse(head_x + 0.5, head_y + 2.2, 4.2, 1.8), "top", -1)
    sx, sy = head_x - 3.8, head_y + 1.6
    c.stamp_pixels(_ellipse(sx, sy, 2.4, 2.0), "top", 0)
    lip_y = int(round(sy)) + 2 + (phase if lift == 0 else 0)
    x0 = int(round(sx)) - 2
    c.stamp_pixels([(x, lip_y, 0) for x in range(x0, x0 + 4)] + [(x, lip_y + 1, -1) for x in range(x0 + 1, x0 + 3)],
                   "white", 0)
    # A nostril on the snout.
    c.stamp_pixels([(int(round(sx)) - 1, int(round(sy)), -2)], "top", 0)
    # The ear droops behind the eye; it flicks on the second breath.
    ex, ey = int(round(head_x)) + 2, int(round(head_y)) - 3
    tw = 1 if breath == 2 else 0
    c.stamp_pixels([(ex, ey - tw, 1), (ex + 1, ey - tw, 0), (ex + 1, ey + 1, -1), (ex + 2, ey + 2, -1)], "top", 0)
    # One recessed eye, the flat grey-yellow every MV card holder has, wet.
    eyx, eyy = int(round(head_x)) - 2, int(round(head_y)) - 1
    c.stamp_pixels([(eyx, eyy, 0), (eyx, eyy + 1, -1)], "glow", 0)
    c.stamp_pixels([(eyx - 1, eyy, 1)], "white", 0)
    # A mottled hide: patches a step darker along the flank.
    for (mx, my, mw, mh) in ((14, 23, 2, 2), (21, 22, 3, 1), (25, 25, 2, 2), (18, 28, 3, 1), (11, 27, 2, 1)):
        c.stamp_pixels([(x, y, -1) for x in range(mx, mx + mw) for y in range(my, my + mh)], "top", 0)
    # The spine's highlight on the barrel's top texel, strongest mid-back.
    top = {}
    for x, y, _t in barrel:
        top[x] = min(top.get(x, 99), y)
    spine = []
    for x in range(11, 29):
        if x in top:
            spine.append((x, top[x], 2 if 14 <= x <= 25 else 1))
    c.stamp_pixels(spine, "top", 0)
    # The harness: one girth strap behind the forelegs, and the paper tag.
    girth = [(x, y, 0 if y < 28 else -1) for (x, y, _) in barrel if x in (15, 16)]
    girth += [(x, y, -1) for (x, y, _) in belly if x in (15, 16) and y > 33]
    c.stamp_pixels(girth, "accent", 0)
    c.stamp_pixels([(16, 29, 1), (17, 29, 1), (16, 30, 0), (17, 30, 0), (17, 31, -1)], "belt", 0)
    c.contact_shadows()
    return c.render(CAST["dv4"])


def dv4_sheet() -> Image.Image:
    frames = DV4_BREATHS + DV4_LIFTS
    sheet = Image.new("RGBA", (DV4_FW * frames, FH), CLEAR)
    for frame in range(frames):
        sheet.alpha_composite(dv4_frame(frame), (frame * DV4_FW, 0))
    return sheet


def talk_heads_whole() -> bool:
    """Every talking frame's head is its breath-B head plus the open mouth:
    nothing drawn after it lands on the jaw (studio review round 2, R2-05)."""
    ok = True
    for name in NPCS:
        for facing in ("S", "E"):
            lay = dict(LAYOUT_DEFAULT)
            lay.update(LAYOUT.get(name, {}))
            head = NPCS[name]["head_" + facing]
            hx = 9 + (lay["head_dx_e"] if facing == "E" else 0)
            hy = lay["head_y"] + 1
            mouth_row, mouth_col = MOUTHS[name][facing]
            mouth = {(hx + mouth_col + dx, hy + mouth_row + dy) for dx in (0, 1) for dy in (0, 1)}
            a, b = _materials(name, facing, 0, True), _materials(name, facing, 1, False)
            for y, row in enumerate(head):
                for x, ch in enumerate(row):
                    at = (hx + x, hy + y)
                    if ch == "." or at in mouth:
                        continue
                    if a[at[1]][at[0]] != b[at[1]][at[0]]:
                        print("%s %s: %s on the jaw at %s" % (name, facing, a[at[1]][at[0]], at))
                        ok = False
    return ok


def _materials(name: str, facing: str, phase: int, talk: bool) -> list:
    """The material of every texel of an NPC frame (before shading)."""
    grabbed = []
    render = Canvas.render

    def keep(self, ramps):
        grabbed.append([row[:] for row in self.mat])
        return render(self, ramps)

    Canvas.render = keep
    try:
        _npc_base(name, facing, phase, talk=talk)
    finally:
        Canvas.render = render
    return grabbed[-1]


def dv4_edges_clear(sheet: Image.Image) -> bool:
    """No frame of DV-4 touches its first or last column: nothing is cut off."""
    alpha = sheet.getchannel("A").load()
    ok = True
    for frame in range(sheet.width // DV4_FW):
        for col in (0, DV4_FW - 1):
            x = frame * DV4_FW + col
            if any(alpha[x, y] for y in range(sheet.height)):
                print("DV-4 frame %d touches column %d" % (frame, col))
                ok = False
    return ok


# The crowd behind the bay's north glass: three shift workers walking in
# place on the gallery, farther off than the cast (20 world pixels tall, not
# 24) and seen through glass - muted, faceless, their heads catching the
# gallery light.
C_HEAD = part([
    "...hHHHh..",
    ".hHGHHHHh.",
    ".HGHHHHHh.",
    "hHHHHHHHHh",
    "hSSSSSSSSh",
    "sSESSSSESs",
    "sSSSSSSSSs",
    ".sSSSSSSs.",
    "..sSSSSs..",
    "...ssss...",
])
C_CAP = part([
    "..........",
    "..hHHHHh..",
    ".hHGHHHHh.",
    "hHHHHHHHHh",
    "qqqqqqqqqq",
    "sSESSSSESs",
    "sSSSSSSSSs",
    ".sSSSSSSs.",
    "..sSSSSs..",
    "...ssss...",
])
C_BUN = part([
    "...hHh....",
    "..hGHHh...",
    ".hHHHHHHh.",
    "hHGHHHHHHh",
    "hHSSSSSSHh",
    "hSESSSSESh",
    "sSSSSSSSSs",
    ".sSSSSSSs.",
    "..sSSSSs..",
    "...ssss...",
])
C_TORSO = part([
    "....ssss....",
    ".jIIIIIIIIj.",
    "jIIJJJJJJJJj",
    "IJJJJJJJJJJj",
    "IJJJJJJJJJJj",
    "IJJJJJJJJJJj",
    "IJJJJJJJJJJj",
    "IJJJJJJJJJJj",
    ".IJJJJJJJJj.",
    ".ITTTTTTTTt.",
    ".jJJJJJJJJk.",
    ".jjJJJJJJjk.",
])
C_ARM_L = part(["jIj", "IIJ", "IJJ", "IJJ", "IJj", "IJj", "IJj", "IJj", "jJj", "LSs", ".s."])
C_ARM_R = part(["jIj", "JJj", "JJj", "JJj", "JJk", "JJk", "JJk", "JJk", "jjk", "Ssz", ".z."])
C_LEG_L = part(["RPPp", "RPPp", "RPPp", "RPPp", "RPpp", "PPpp", "PPpp", "PPpp", "PPpo", "PPpo", "NBBb", "BBbb", "bbbv"])
C_LEG_R = part(["PPpo", "PPpo", "PPpo", "PPpo", "PPpo", "Ppoo", "Ppoo", "Ppoo", "Ppoo", "Ppoo", "NBBb", "BBbb", "bbvv"])

CROWD = [
    ("crowd_a", C_HEAD, {"hair": ramp((150, 156, 166), 0.02), "top": ramp((52, 60, 74), 0.02)}),
    ("crowd_b", C_CAP, {"hair": ramp((70, 76, 88), 0.02), "top": ramp((62, 66, 76), 0.02)}),
    ("crowd_c", C_BUN, {"hair": ramp((188, 184, 170), 0.02), "top": ramp((46, 54, 66), 0.02)}),
]
CROWD_BASE = {
    "skin": ramp((104, 100, 102), 0.02),
    "pants": ramp((34, 38, 48), 0.02),
    "boots": ramp((22, 24, 30), 0.02),
    "belt": fixed((16, 17, 22), (24, 26, 32), (34, 36, 44), (70, 76, 86), (110, 116, 126)),
    "eye": fixed((10, 10, 14), (14, 14, 18), (20, 20, 26), (40, 40, 50), (60, 60, 70)),
}


# The gallery's crowd stands behind glass with a sill at the waist: the
# figures are cut below this texel row (build_backdrops.WINDOW_BAND), so
# nothing hangs past the sill whatever the step.
CROWD_WAIST = 26
# The gallery's own warm light, caught on the figures' left edges.
CROWD_RIM = (228, 176, 118)


def crowd_figure(head, ramps: dict, phase: int) -> Image.Image:
    """One worker on the gallery, 24x40, walking in place: a four-beat step,
    the body dipping on the passing beats, arms against the legs. Eyes, the
    gallery's warm light on the left edge, and cut at the waist."""
    c = Canvas(24, 40)
    bob = [0, 1, 0, 1][phase]
    left = [1, 0, -1, 0][phase]
    right = -left
    c.stamp(C_LEG_L, 7, 26 + max(0, left) - max(0, -left))
    c.stamp(C_LEG_R, 13, 26 + max(0, right) - max(0, -right))
    c.stamp(C_TORSO, 6, 13 + bob)
    c.stamp(C_ARM_L, 3, 14 + bob + (1 if right > 0 else 0))
    c.stamp(C_ARM_R, 18, 14 + bob + (1 if left > 0 else 0))
    c.stamp(head, 7, 3 + bob)
    c.contact_shadows()
    full = dict(CROWD_BASE)
    full.update(ramps)
    img = rim_light(c.render(full), CROWD_RIM, "left", strength=0.3, lowest=CROWD_WAIST)
    px = img.load()
    for y in range(CROWD_WAIST, img.height):
        for x in range(img.width):
            px[x, y] = CLEAR
    return img


def crowd_sheet() -> Image.Image:
    """Four frames of 144x40, one under another, each the whole gallery:
    three figures 48 texels apart, each a beat out of step with the next."""
    sheet = Image.new("RGBA", (144, 160), CLEAR)
    for frame in range(4):
        for index, (_, head, ramps) in enumerate(CROWD):
            fig = crowd_figure(head, ramps, (frame + index) % 4)
            sheet.alpha_composite(fig, (12 + index * 48, frame * 40))
    return sheet


def sheets() -> dict[str, Image.Image]:
    out = {"worker": worker_sheet()}
    for name in NPCS:
        out[name] = npc_sheet(name)
    out["creature"] = dv4_sheet()
    out["crowd_hd"] = crowd_sheet()
    return out


def silhouettes(out: Path) -> None:
    """Every figure filled black on light grey, at 1x and 4x: the cast must
    tell apart as shapes alone."""
    frames = [worker_frame("S", "idle", 0)] + [npc_frame(n, "S", 0) for n in ("mara", "rask", "holm")]
    frames += [worker_frame("E", "idle", 0)] + [npc_frame(n, "E", 0) for n in ("mara", "rask", "holm")]
    sheet = Image.new("RGBA", (FW * 4, FH * 2), (220, 220, 220, 255))
    for i, f in enumerate(frames):
        sheet.paste(Image.new("RGBA", f.size, (0, 0, 0, 255)), ((i % 4) * FW, (i // 4) * FH), f.getchannel("A"))
    sheet.save(out / "silhouettes_1x.png")
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save(out / "silhouettes_4x.png")


def plane_report() -> bool:
    """Per cast member: the darkest clothing base's luma (VALUE_FLOOR), and
    per clothing material the share of texels on its base tone - a share
    above BASE_SHARE_MAX is a flat fill where planes should be."""
    ok = True
    for name in ("worker", "mara", "rask", "holm"):
        STATS.clear()
        if name == "worker":
            worker_sheet()
        else:
            npc_sheet(name)
        ramps = CAST[name]
        floor = min(_luma(ramps[m][0]) for m in PLANE_MATERIALS)
        line = ["%-6s floor %4.1f" % (name, floor)]
        ok &= floor >= VALUE_FLOOR - 0.5
        for m in PLANE_MATERIALS:
            total = sum(n for (mat, _t), n in STATS.items() if mat == m)
            share = STATS.get((m, 0), 0) / total if total else 0.0
            ok &= share <= BASE_SHARE_MAX
            line.append("%s base %2.0f%%" % (m, share * 100))
        print("  ".join(line))
    print("PLANES_OK" if ok else "PLANES_FAILED")
    return ok


def main(argv: list[str]) -> int:
    built = sheets()
    if "--preview" in argv:
        out = Path(argv[argv.index("--preview") + 1])
        for name, sheet in built.items():
            preview(sheet, out, name)
        silhouettes(out)
        print("preview", out)
        return 0 if plane_report() and dv4_edges_clear(built["creature"]) and talk_heads_whole() else 1
    for name, sheet in built.items():
        sheet.save(ART / f"{name}.png")
        print("wrote", ART / f"{name}.png", sheet.size)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
