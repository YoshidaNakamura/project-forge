"""Process the AI-repainted room backdrops into pixel-art game assets.

Input: the raw Gemini repaints of the layout plates (renders of our own
procedural rooms, repainted; founder accepted AI-art 2026-09-11), kept in
art_masters/<room>_backdrop_master.png, 1365x768. Output: 1280x720, drawn
in-game at 0.5 scale over the collision tilemaps, which stay exactly where
they were.

Until 2026-09-24 the paint was resized to 1280x720 with Lanczos, which
smeared it: 40,000 to 87,000 colours, every edge soft, a painting under
crisp sprites. The studio review measured the paint's own grain - a period
of 2.13 master pixels, 1365/640 - so the repaint is really a 640x360 image,
one texel per world pixel, the rooms' tile grid. So the paint is now read
the way it was drawn and turned into pixel art:

  1. Snap: each world pixel takes the median of the master pixels over it.
  2. De-light: the repaint baked lamp pools and coloured glows into the
     paint, and the game's light map then lit them again. The paint's
     low-frequency lightness over floors and walls is divided out (clamped,
     so material contrast survives), and stray hues are pulled halfway to
     the nearest ramp - no more purple band over the growth trays. Screens,
     lamps and LEDs keep their light.
  3. Lock: every texel becomes a step on one of the room's colour ramps
     (tools/palette.py), nearest in OKLab, no dither. From here the room is
     ramp steps, and every later pass moves a texel along its own ramp.
  4. Floors: the repaint kept the tile art's perforated plating on every
     floor cell, and a room of it reads as noise. Where the tile layers say
     "floor", the dots give way to deck plates - one flat step per plate, a
     one-texel dark seam and lit lip, corner bolts, a few scuffs - and a hard
     two-tier contact shadow falls down-right of everything standing.
  5. Hazard stripes away from anything the player can use drop two steps and
     toward steel, so the loudest colour in the room marks the work.
  6. Isolated single texels in the walls are voted out, and the void is
     drawn fresh: a dark navy sky in ordered dither and single-texel stars.
  7. Every texel becomes a 2x2 block (1280x720), so the asset, its 0.5 scale
     and the light map keep their sizes.

The result is checked: at most 64 colours per room, every 2x2 block uniform.

Run: .venv/Scripts/python.exe tools/build_backdrops.py [raw_dir] [--fit]
     --fit prints ramps fitted to the de-lit paint (how palette.py began).
"""
from __future__ import annotations

import math
import random
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import palette  # noqa: E402
import room_tilemap  # noqa: E402

OUT = ROOT / "assets" / "art" / "backdrops"
PANE_OUT = ROOT / "assets" / "art" / "gallery_pane.png"
GANTRY_OUT = ROOT / "assets" / "art" / "gantry.png"
GANTRY_SHADOW_OUT = ROOT / "assets" / "art" / "gantry_shadow.png"
MASTERS = ROOT / "art_masters"
ATLAS = ROOT / "assets" / "art" / "cargo_tiles.png"

# Room -> its scene and the tile layers that stand on the floor.
ROOMS = {
    "cargo": ("cargo_room", ["MachineryAndGreenery", "Signage"]),
    "growth": ("growth_ring", ["Banks", "Services"]),
    "holding": ("holding_row", ["Fittings"]),
}

# The Gemini sparkle sits at ~(1245, 645) in every 1365x768 output; clean
# pixels 100 to the left continue the same surface.
MASTER_SIZE = (1365, 768)
WATERMARK_BOX = (1213, 610, 1281, 680)
PATCH_SHIFT = -100

TILE = 16
W, H = 640, 360  # the room in world pixels: one texel each
OUT_SCALE = 2  # each texel becomes a 2x2 block of the 1280x720 asset

# Floor tiles (atlas coords) -> deck plate size in world pixels. Corridor
# decking is laid in big 2x2 plates; pens and cold floors in single tiles.
# The first four are the room's metal deck, the surface its light is read
# from.
STEEL_FLOORS = {(0, 0), (1, 0), (2, 0), (14, 1)}
# Pens are floored in ribbed rubber matting, not deck plates.
PEN_FLOOR = (13, 2)
# Root mats: moss grown over the deck, not a tile laid on it.
MATS = {(5, 2), (6, 2)}
# Hazard stripe tiles: the repaint could not hold two-texel stripes on the
# world grid, so these cells are stamped from our own tile art instead.
STRIPES = {(3, 0), (4, 0)}
HAZ_V = (4, 0)  # the upright stripe
FLOOR_PANELS = {
    (0, 0): 32,  # FLOOR
    (1, 0): 32,  # SEAM_H
    (2, 0): 32,  # SEAM_V
    (14, 1): 32,  # FLOOR_ALT
    (2, 3): 16,  # COLD_FLOOR
    (13, 2): 16,  # PEN_FLOOR
    (5, 2): 32,  # ROOT_MAT: deck under the moss
    (6, 2): 32,  # ROOT_MAT_B
}
# Things lying flat on the floor: they keep their paint but cast no shadow.
FLAT = {
    (3, 0), (4, 0),  # hazard stripes
    (6, 1), (7, 1),  # vents
    (9, 1), (10, 1),  # vines
    (5, 2), (6, 2),  # root mats: grown, not laid - the paint's foliage stays
    (0, 3), (1, 3),  # wash grate, muster plate
}
# Starfield cells show only space; window cells show it through their panes
# (the atlas tile's dark pixels), keeping the frame.
SPACE = {(12, 1)}
WINDOW = {(11, 1)}
PANE_LUMA = 60  # atlas pixels darker than this are glass, not frame
STAR_DENSITY = 1.0 / 150.0  # stars per world pixel of open space
STAR_STEPS = ([3, 4, 5], [0.62, 0.28, 0.10])  # void ramp steps and their odds
# Tiles that light the room (room_lighting.gd LUMINOUS_TILES): their bright,
# saturated texels are light sources, not lit surfaces.
LUMINOUS = {
    (0, 1), (2, 1), (13, 1), (11, 1), (12, 1), (8, 1), (10, 1), (14, 0), (1, 2),
    (3, 2), (4, 2), (12, 2), (14, 2), (5, 3), (1, 3), (8, 3),
}

# De-light: the paint's lightness averaged over this box (world px) of floor
# and wall texels, divided out within these bounds.
DELIGHT_BOX = 56
DELIGHT_CLAMP = (0.8, 1.25)
CAST_BOX = 32  # a coloured glow is smaller than a lamp's pool: read it closer
HUE_PULL = 0.5  # how far a texel's hue moves toward its nearest ramp's hue
# A light source: bright and saturated on a tile that lights the room, or a
# small bright spot anywhere (an LED, a lens). A big bright patch off those
# tiles is light the repaint baked in, not a source.
EMISSIVE = (0.70, 0.50)
EMISSIVE_LUMINOUS = (0.55, 0.35)
EMISSIVE_MAX_AREA = 24
EMISSIVE_MAX_AREA_LUMINOUS = 120  # a screen, a tray's lit leaves - not a bloom

# The root mats (studio review, R2-02): Bank B's moss crossing the deck in
# patches, not a carpet - the deck's plates and seams show through more than
# half of every mat. Per mat, a two-octave value noise (MOSS_OCTAVES: grid
# spacing, weight) plus a pull toward the trays and the wall base (dense
# within MOSS_DENSE_NEAR texels) is cut at the level that covers MOSS_COVER
# of it; nothing grows within FOOTPATH_WIDTH + 2 of the walk line (world px
# polylines, per room), and the mat's own edge wanders MOSS_EDGE off the
# tile grid. On the cover: hand-drawn clumps (a lit top-left texel, the
# body, a dark underside; MOSS_CLUMPS) in Poisson-disc clusters, flat moss
# between them, and short runs of moss in the plate seams beside it.
MOSS_COVER = 0.44
MOSS_OCTAVES = ((16, 8.0), (4, 2.0))
MOSS_DENSE_NEAR = 6
MOSS_DENSE_PULL = 7.0  # added at a tray or the wall, falling to 0 at MOSS_DENSE_NEAR,
MOSS_PULL_SPACING = 8  # in stretches along them (value noise this coarse)
MOSS_EDGE = 3.0
MOSS_RUN = 6  # no moss edge runs straight for longer than this
MOSS_SEAM_REACH = 4  # seams this close to the cover grow a line of moss
MOSS_SEAM_RUN = 5
MOSS_CLUSTER_RADIUS = (10, 14)
MOSS_CLUSTER_CLUMPS = (3, 9)
MOSS_CLUMP_SPACING = (2, 6)  # between clumps, near a cluster's centre and at its rim
MOSS_CLUMPS = [
    ["22", "22"],
    ["22.", "222"],
    ["2.", "22", "22"],
    [".22.", "2222", "222."],
    [".222.", "22222", ".2222"],
    ["..222..", ".22222.", "2222222", ".22222."],
]
# The big cushions at a cluster's heart (growth ring review, F5), and the
# satellites that stray a texel or three past a patch's edge.
MOSS_CUSHIONS = [
    ["..222222..", ".22222222.", "2222222222", "2222222222", ".22222222."],
    ["...2222222..", ".22222222222", "222222222222", "222222222222", ".2222222222.", "...22222...."],
    ["....222222....", "..2222222222..", ".222222222222.", "22222222222222", ".222222222222.", "...22222222..."],
]
MOSS_CUSHION_ODDS = 0.5  # a cluster's heart is a cushion this often
MOSS_SATELLITES = [["2"], ["22"], ["2", "2"], ["22", ".2"]]
MOSS_SATELLITE_EVERY = 40  # texels of patch edge per satellite
# The band of moss under Bank A's third row is broken to bare deck every
# ~MOSS_BREAK_EVERY px (world px rows it spans, per room).
MOSS_BREAK_BAND = {"growth": (144, 151)}
MOSS_BREAK_EVERY = 20
MOSS_BREAK_WIDTH = (3, 5)
# The mat's source: a thin band along the north edge of Bank B's first row
# (world px: y of that edge, x range), per room.
MOSS_SOURCE = {"growth": (208, (40, 312))}
MOSS_SOURCE_DEPTH = (1, 3)
FOOTPATHS = {"growth": [[(48, 296), (50, 214), (70, 168), (150, 176), (330, 178)]]}
FOOTPATH_WIDTH = 5
# The clue at the boundary aisle (chapter 2; growth ring review, F5): one
# unbroken strand of the root mat from Bank B's nearest tray north to Bank
# A's boundary trays, across the walk line and dry deck - world px start
# and end, per room. It jogs a texel every few, two texels wide for its
# first half (Bank B's end) and one after, with a lit texel on its west side.
MOSS_STRANDS = {"growth": [((280, 207), (272, 145))]}
MOSS_STRAND_JOG = (3, 5)
# The growth ring's dosed line drips from a clamp over these cells, from
# DRIP_Y, up to DRIP_FALL px (build_life animates the drops); a little moss
# grows where they land.
DRIP_CELLS = [6, 10, 14, 18, 22, 26, 30]
DRIP_Y = 44
DRIP_FALL = (3, 5)
MOSS_DRIPS = {"growth": ([c * TILE + 8 for c in DRIP_CELLS], DRIP_Y + DRIP_FALL[1])}

# The north wall seen in 3/4: a face this tall stands directly above the
# first walkable row of each column, a lit ledge on top, panel seams every
# SEAM_EVERY px, a panel break at half height and a stepped shadow where it
# meets the floor. Viewports cut into it keep a lit frame and a dark sill.
FACE_MAX = {"cargo": 32}  # per room; the rest take FACE_DEFAULT
FACE_DEFAULT = 24
FACE_STEP = 3  # the panel's step on the room's steel ramp
SEAM_EVERY = 32
STARS_PER_BAY = 3
# The bay's north face is an observation window: one band of glass (world
# px rows, opening then sill) across the columns whose face is full height,
# looking out at space - except the gallery, whose glass looks into a lit
# room where the crowd stands (world px: x0, x1). The crowd sprite is cut at
# the waist (build_cast_hd.CROWD_WAIST) so it ends at the sill, and
# GalleryPane (tools/build_gallery_pane.py) draws the glass, mullions and
# sill over the figures.
WINDOW_BAND = {"cargo": (38, 52)}
GALLERY = {"cargo": (280, 360)}
# The gallery pane's middle, clear of mullions: the one at x 320 stood
# exactly behind the middle watcher and cut him in half (round 2 sign-off).
GALLERY_OPEN = {"cargo": (304, 336)}
# Wall fixtures, per room: lamp housings under the painted lamps (their x
# from the scene's RoomLighting), an irrigation manifold with valve wheels,
# cell-number plates over the pens.
VALVE_EVERY = 96

# Standing props in 3/4: the tiles (atlas coords) whose footprint gets a
# front face - consoles, bulkheads, crates, the BIO-6 container, planters,
# trays, cabinets, lockers, racks, berths, shelves. Pipes lie along the deck
# and stay as painted, as do stripes, vents, vines, mats, grates, the belt
# and the glass. The face is cut inside the footprint's own bottom rows: a
# lit lip, FACE_ROWS of the prop's body a couple of steps darker
# (FACE_ROWS_TALL on props two tiles tall), and a near-black base line where
# it meets the floor. The body is the prop's commonest structural step
# (steel or warm), so a plant's leaves or a label never colour its face.
FACE_TILES = {
    (13, 0), (14, 0), (15, 0), (0, 1), (1, 1), (15, 1), (2, 1), (13, 1), (8, 1),
    (1, 2), (2, 2), (3, 2), (4, 2), (9, 2), (10, 2), (11, 2), (14, 2), (15, 2),
    (3, 3), (4, 3), (5, 3), (6, 3), (7, 3), (8, 3),
}
FACE_BODY_RAMPS = ("steel", "warm")
FACE_ROWS = 3
FACE_ROWS_TALL = 5
FACE_MIN_AREA = 12  # smaller footprints are specks, not props
FACE_MIN_COLUMN = 8  # a column shorter than this (a pipe's run) keeps its paint
FACE_DARKER = 2  # face steps below the prop's body

# Build 68 (teardown 85, fault 5): in the bay a buyer-review player walked
# into crates, planters and consoles drawn a step or two off the dark deck.
# Every prop the player bumps into now catches the ceiling light: its body
# BLOCKER_LIFT[0] steps up its own ramp and its top edge BLOCKER_LIFT[1],
# never past the environment's ceiling (palette.ENV_MAX_L). Structural paint
# only (steel, warm), so a plant's leaves and a label keep their colour.
BLOCKER_LIFT = {"cargo": (1, 2)}
# Props that look like work and are not: their light is painted out, so only
# what the shift uses keeps one. The bay's console at the top of the left
# corridor (cell 2,12) read as a terminal at a dead end (fault 5).
QUIET_CELLS = {"cargo": [(2, 12)]}

# The growth ring's trays, redrawn from a small set of hand-drawn states
# instead of one stamped motif: what grows above each tray's rim, three ways
# each (studio review, R2-02). Letters: a-e foliage steps 1-5, w/x/X warm 1-3
# (dead stalks), y/Y hazard 1-2 (yellowing), s soil (warm 0), p a replant
# plug (warm 2), t/T a pale tag. Rows 0-8 of the tile; the rim (row 9) and
# the box below keep their paint. The story holds: Bank A's
# dead trays stay dead - stalks that stand with the pith gone - and the
# trays at the die-off front are yellowing; Bank B's mats sprout.
TRAY_DEAD = (2, 2)
TRAY_LIVE = {(1, 2)}
TRAY_MAT = {(3, 2), (4, 2)}
TRAY_PARTS = {
    "leafy": [
        ["................",
         "................",
         "......cd.dc.....",
         "....cbdcbccbd...",
         "...bccbbcbbcbc..",
         "...abbabbabbab..",
         "....aabaabaab...",
         "...sasssasssas..",
         "...ssssssssssss."],
        ["................",
         ".....d....d.....",
         "....cdc..cdc....",
         "...cbcbccbcbc...",
         "...bcbbcbbcbbc..",
         "...abbabbabbab..",
         "....abaabaabaa..",
         "...ssasssasssas.",
         "...ssssssssssss."],
        ["................",
         "................",
         "................",
         ".....dc...cd....",
         "...cbccbdcbccb..",
         "..bcbbabcbbabcb.",
         "..abaabaabaabaa.",
         "...sassssassas..",
         "...ssssssssssss."],
    ],
    "leafy_pair": [
        ["................",
         "................",
         ".....d.....d....",
         "....cbc...cbc...",
         "...cbbbc.cbbbc..",
         "...abcba.abcba..",
         "....aba...aba...",
         "...ssassssassss.",
         "...ssssssssssss."],
        ["................",
         ".....d..........",
         "....cdc....d....",
         "...cbcbc..cbc...",
         "...bbcbb.cbcbc..",
         "...abbba.abbba..",
         "....aba...aba...",
         "...ssassssassss.",
         "...ssssssssssss."],
        ["................",
         "................",
         "................",
         "....d...d...d...",
         "...cbc.cbc.cbc..",
         "...bcb.bcb.bcb..",
         "...aba.aba.aba..",
         "...sassasssasss.",
         "...ssssssssssss."],
    ],
    "seedling": [
        ["................",
         "................",
         "................",
         "................",
         "................",
         "....c...c...c...",
         "...cbc.cbc.cbc..",
         "...sasssasssass.",
         "...ssssssssssss."],
        ["................",
         "................",
         "................",
         "................",
         ".....d.....d....",
         "...c.cb..c.cb...",
         "...bcba..bcba...",
         "...sasssssasss..",
         "...ssssssssssss."],
        ["................",
         "................",
         "................",
         "................",
         "................",
         "....c.......c...",
         "...cbc..b..cbc..",
         "...sasssassass..",
         "...ssssssssssss."],
    ],
    "wilting": [
        ["................",
         "................",
         "......Yy.yY.....",
         "....ybxcbxybx...",
         "...bxcbbxbbcby..",
         "...abbabbabbab..",
         "....aabaabaab...",
         "...sasssasssas..",
         "...ssssssssssss."],
        ["................",
         "................",
         "................",
         "....Yy..yY.y....",
         "...ybxyYbxybxy..",
         "...bxcbbxbbcbx..",
         "...abxabbaxbab..",
         "...sasssasssas..",
         "...ssssssssssss."],
        ["................",
         "................",
         "......cd..yY....",
         "....cbdcbxybx...",
         "...bccbbcxbyby..",
         "...abbabbxbxab..",
         "....aabaabaax...",
         "...sasssasssxs..",
         "...ssssssssssss."],
    ],
    "wilted": [
        ["................",
         "................",
         "................",
         "....X.....X.....",
         "....x.X...xX..X.",
         "....x.x..x.x..x.",
         "...Yx..x.x..xx..",
         "...swxsswsxssws.",
         "...ssssssssssss."],
        ["................",
         "................",
         ".....X....X.....",
         ".....x..X.x..X..",
         "...X.x..x.x..x..",
         "...x.x.x..x.x...",
         "...x..xx..xx.x..",
         "...swxssswxssws.",
         "...ssssssssssss."],
        ["................",
         "................",
         "................",
         "......X...X.....",
         "...X..x...x..X..",
         "...x..x..x...x..",
         "...x.x...x..x...",
         "...sxxxxsswssss.",
         "...ssssssssssss."],
    ],
    # Harvested, or replanted and nothing came up (chapter 2: "nothing
    # germinated in the replant plugs").
    "empty": [
        ["................",
         "................",
         "................",
         "................",
         "................",
         "................",
         "................",
         "...sssssTtsssss.",
         "...sssssssssss.."],
        ["................",
         "................",
         "................",
         "................",
         "................",
         "................",
         "................",
         "...spssspssspss.",
         "...ssssssssssss."],
        ["................",
         "................",
         "................",
         "................",
         "................",
         "..........T.....",
         "..........t.....",
         "...sswssssssss..",
         "...ssssssssssss."],
    ],
    "mat_sprouts": [
        ["................",
         "...e...e...e....",
         "..ece.ece.ece...",
         "...c...c...c....",
         ".....e...e...e..",
         "....ece.ece.ece.",
         ".....c...c...c..",
         "................",
         "................"],
        ["................",
         "....e....e......",
         "...ece..ece..e..",
         "....c....c..ece.",
         "..e....e.....c..",
         ".ece..ece..e....",
         "..c....c..ece...",
         "..........c.....",
         "................"],
        ["................",
         "..e....e....e...",
         ".ece..ece..ece..",
         "..c....c....c...",
         "................",
         "....e....e....e.",
         "...ece..ece..ec.",
         "....c....c....c.",
         "................"],
    ],
    "mat_leafy": [
        ["...dd..dd..dd...",
         "..dccd.ccd.dccd.",
         "..bccb.cbc.bcb..",
         "...bb..bb...bb..",
         "..dd..dd..dd....",
         ".dccd.ccd.dccd..",
         ".bccb.cbc.bcb...",
         "..bb..bb...bb...",
         "................"],
        ["....dd...dd.....",
         "..ddccd.dccdd...",
         ".dccbccdccbccd..",
         ".bcbbcbbcbbcbb..",
         "..bb.bbabb.bba..",
         ".dd...dd...dd...",
         "dccd.dccd.dccd..",
         "bccb.bccb.bcb...",
         ".bb...bb...bb..."],
        ["..dd....dd..dd..",
         ".dccd..dccddccd.",
         ".bccb..bccbbccb.",
         "..bb....bb..bb..",
         "....dd.......dd.",
         "...dccd..dd.dccd",
         "...bccb.dccdbccb",
         "....bb..bccb.bb.",
         ".........bb....."],
    ],
    "mat_cut": [
        ["................",
         "................",
         "................",
         "....w...w...w...",
         "................",
         "................",
         "..w...w...w.....",
         "................",
         "................"],
        ["................",
         "................",
         "................",
         "..w.....w...w...",
         "................",
         "....w.......w...",
         "..........w.....",
         "................",
         "................"],
        ["................",
         "................",
         "...w......w.....",
         "................",
         ".......w.....w..",
         "................",
         "...w......w.....",
         "................",
         "................"],
    ],
}
# A tray's plant rows (above its soil) and how far each tray's copy may
# wander: a column or so either way, a row shorter, a column wider or
# narrower - and 1-3 leaf tips hang over the front lip of a growing tray.
TRAY_SOIL_ROWS = 2
TRAY_JITTER_X = (-1, 0, 1)
TRAY_JITTER_H = (-1, 0, 0)
TRAY_JITTER_W = (-1, 0, 0, 1)
TRAY_OVERHANG = (1, 3)
TRAY_OVERHANG_STATES = {"leafy": "ab", "leafy_pair": "ab", "wilting": "yx", "mat_leafy": "bc"}
TRAY_INK = {
    "a": ("foliage", 1), "b": ("foliage", 2), "c": ("foliage", 3), "d": ("foliage", 4), "e": ("foliage", 5),
    "w": ("warm", 1), "x": ("warm", 2), "X": ("warm", 3), "y": ("hazard", 1), "Y": ("hazard", 2),
    "s": ("warm", 0), "p": ("warm", 2), "t": ("steel", 8), "T": ("steel", 6),
}
# Per row of a bank, the odds of each state: rows drift in crop stage.
TRAY_ROWS = {
    "live": [{"leafy": 5, "leafy_pair": 3, "seedling": 1}, {"leafy": 3, "leafy_pair": 3, "seedling": 3},
             {"leafy": 1, "leafy_pair": 2, "seedling": 5}],
    "mat": [{"mat_leafy": 6, "mat_sprouts": 2}, {"mat_leafy": 3, "mat_sprouts": 4}, {"mat_leafy": 1, "mat_sprouts": 6}],
}
TRAY_GAPS = (1, 2)  # harvested trays per row

# Pipes on the deck end in something: into the wall through a collar, in a
# floor flange with its dark ring, or at a valve box; a clamp holds each run
# down every SEAM_EVERY px. Horizontal and vertical pipe tiles (atlas); the
# pipe body is the tile's rows (or columns) 4-11.
PIPES_H = {(3, 1), (0, 2), (7, 2)}
PIPES_V = {(4, 1), (8, 2)}
PIPE_ELBOW = (5, 1)
# The cells, clinical (studio review, R2-07): a cool rubber mat on the
# room's steel with a groove every fourth row, a drain channel along the
# back wall and a grate, a worn path from the gate to the trough; props two
# steps off the mat with a lit top-left edge and a SHARED_DARKEST contact
# shadow. The cells are numbered on from the crew's side of the partition
# (chapter 3: "the numbering does not restart on the pen side"): DV-4's is
# 07. Which cell is DV-4's and which stands empty comes from the scene's
# AutoLights metadata (warm_pen, empty_pen), which room_lighting reads too.
# The plates run in order down each column, the columns left to right,
# from 07; the empty cell has no plate and takes no number (R3-06 part B:
# it is the top of column A, so the column reads bare, 07, 08, 09).
PEN_FIRST_NUMBER = 7
PEN_MAT_STEP = 3
PEN_GROOVE_EVERY = 4
PEN_GRATE = ["141", "141", "141"]
# The worn path (R3-07): a band 5-7 texels wide - its half-width wandering
# between these with coarse noise - a step up from the mat, its outer
# PEN_PATH_EDGE texels broken by finer noise so no edge runs straight, and
# the grooves scuffed shallower at its edge and out under its middle. At a
# 2.4-px half-width cut by noise it read as a crack.
PEN_PATH_WIDTH = (2.5, 3.5)
PEN_PATH_EDGE = 1.5
PEN_PATH_BREAK = 0.4  # share of the edge zone left at the mat's own step
PEN_LAYOUT_SEED = 11  # one layout for the mat, the props and the plates

# One landmark per room, so each has a silhouette to remember it by, all
# without touching the layout. The bay: a gantry crane over the belt (a
# Sprite2D above the actors, drawn here from the palette; its shadow a
# second sprite on the deck), its trolley over the BIO-6 containers - world
# px: the beam's centre x and its span. The growth ring: a nutrient tank
# on the north wall over the end of the dosed line, between two wall
# fittings and clear of the sample bay's cabinets (studio review, BUG-01) -
# world px, x0, y0, x1, y1. The holding
# row: a wall of CCTV screens over a built-in handler's ledge.
GANTRY = {"cargo": {"x": 296, "top": 132, "bottom": 216, "trolley": 170}}
TANK = {"growth": {"box": (497, 6, 527, 31)}}
CCTV_WALL = {"holding": {"x0": 72, "x1": 344}}

OBJECT_MARGIN = 1  # texels of paint kept around everything standing on a floor
PLATE_DARKER = 0.2  # share of corridor plates laid a step darker
SCUFFS = (0, 3)  # scuff clusters per plate
SHADOW_OFFSET = (3, 4)  # down-right, world px
SHADOW_NEAR = 2  # texels this close to the caster take the deeper tier
# Hazard paint sits below the hero tier (studio review, R2-04): every stripe
# texel on the calmed ramp; within HAZARD_NEAR world px of a fitting's frame
# - where its hero pool lands - two steps further down, so the lit fitting
# is the loudest thing there.
HAZARD_NEAR = 40
# The holding row's gate reads by its lit glass edge, not by its stripe:
# world x, y0, y1 of the line (the containment glass's west edge).
GATE_GLASS = {"holding": (368, 128, 224)}
# CARGO C is floor paint now, not a glowing sign (R2-04): the bay's name in
# drawn stencil capitals inside a painted box, worn - world px of the text's
# top-left (inside one deck plate, clear of the spawn), and the seed of its
# wear.
FLOOR_STENCIL = {"cargo": {"text": "CARGO C", "at": (154, 300), "seed": 9}}
# 7x10 stencil capitals, strokes two texels wide. The breaks are where a cut
# stencil needs its bridges: the A's apex, the stem off the R's bowl, the O's
# top and bottom.
STENCIL_GLYPHS = {
    "A": ("..#.#..", ".##.##.", ".##.##.", "##...##", "##...##",
          "#######", "#######", "##...##", "##...##", "##...##"),
    "C": ("..#####", ".######", "##.....", "##.....", "##.....",
          "##.....", "##.....", "##.....", ".######", "..#####"),
    "G": ("..#####", ".######", "##.....", "##.....", "##..###",
          "##..###", "##...##", "##...##", ".######", "..#####"),
    "O": (".##.##.", "###.###", "##...##", "##...##", "##...##",
          "##...##", "##...##", "##...##", "###.###", ".##.##."),
    "R": ("##.###.", "##.####", "##...##", "##...##", "##.####",
          "##.###.", "##.##..", "##..##.", "##...##", "##...##"),
}
STENCIL_ADVANCE = 9  # a glyph and a two-texel gap
STENCIL_SPACE = 4
STENCIL_PAD = 4  # glyphs to the box's painted line
# The paint's steps on hazard_calm: at 3 and 2 the name sat at about 1.1:1
# on the dark deck (round 2 sign-off) - worn, but it should still be read.
STENCIL_INK = 5
STENCIL_BOX = 3
MAX_COLOURS = 64

BAYER4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32)


# ---------------------------------------------------------------------------
# Reading the paint and the room.

def patched_master(raw: Path) -> np.ndarray:
    art = Image.open(raw).convert("RGB")
    assert art.size == MASTER_SIZE, (raw, art.size)
    x0, y0, x1, y1 = WATERMARK_BOX
    patch = art.crop((x0 + PATCH_SHIFT, y0, x1 + PATCH_SHIFT, y1))
    art.paste(patch, (x0, y0))
    return np.asarray(art).astype(np.float32)


def per_cell_median(master: np.ndarray) -> np.ndarray:
    """Each world pixel is the channel median of the master pixels over it
    (two or three a side, since 1365/640 is not whole)."""
    mh, mw = master.shape[:2]
    xs = np.round(np.arange(W + 1) * mw / W).astype(int)
    ys = np.round(np.arange(H + 1) * mh / H).astype(int)
    span = 3
    stack = np.full((H, W, span, span, 3), np.nan, np.float32)
    for dy in range(span):
        rows = np.minimum(ys[:-1] + dy, mh - 1)
        row_ok = (ys[:-1] + dy) < ys[1:]
        for dx in range(span):
            cols = np.minimum(xs[:-1] + dx, mw - 1)
            col_ok = (xs[:-1] + dx) < xs[1:]
            block = master[rows][:, cols]
            ok = row_ok[:, None] & col_ok[None, :]
            stack[:, :, dy, dx] = np.where(ok[..., None], block, np.nan)
    return np.nanmedian(stack.reshape(H, W, span * span, 3), axis=2)


def cells(scene: str, layer: str) -> dict:
    return room_tilemap.read_layer(ROOT / "scenes" / ("%s.tscn" % scene), layer)


def tile_pixels(atlas: np.ndarray, coords: tuple[int, int]) -> np.ndarray:
    ax, ay = coords
    return atlas[ay * TILE:(ay + 1) * TILE, ax * TILE:(ax + 1) * TILE]


def _dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    out = mask.copy()
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            out |= _shift(mask, dx, dy)
    return out


def _shift(mask: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """The mask moved by (dx, dy), empty where it moved in from outside."""
    out = np.zeros_like(mask)
    h, w = mask.shape
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = mask[ys, xs]
    return out


def room_masks(scene: str, layers: list[str], atlas: np.ndarray) -> dict:
    """Where the room's floor, walls, objects, void and lights are, per texel."""
    m = {name: np.zeros((H, W), bool) for name in
         ("floor_cells", "steel_floor", "pen", "wall", "covered", "casters", "space", "luminous", "mats")}
    panel = np.zeros((H, W), np.int32)
    for (x, y), (_src, ax, ay, _alt) in cells(scene, "FloorAndWalls").items():
        if x * TILE >= W or y * TILE >= H:
            continue
        box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
        coords = (ax, ay)
        if coords in FLOOR_PANELS:
            m["floor_cells"][box] = True
            m["steel_floor"][box] = coords in STEEL_FLOORS
            m["pen"][box] = coords == PEN_FLOOR
            panel[box] = FLOOR_PANELS[coords]
        elif coords not in FLAT:
            m["casters"][box] = True
            m["wall"][box] = True
        if coords in SPACE:
            m["space"][box] = True
        elif coords in WINDOW:
            pane = tile_pixels(atlas, coords)[..., :3].astype(np.float32).mean(axis=-1) < PANE_LUMA
            m["space"][box] |= pane[: H - y * TILE, : W - x * TILE]
        if coords in LUMINOUS:
            m["luminous"][box] = True
        if coords in MATS:
            m["mats"][box] = True
    for layer in layers:
        for (x, y), (_src, ax, ay, _alt) in cells(scene, layer).items():
            if x * TILE >= W or y * TILE >= H or (ax, ay) in VINE_TILES:
                # A vine lies on the deck: the plates go over its paint, and
                # grow_fronds draws it again, rooted.
                continue
            opaque = tile_pixels(atlas, (ax, ay))[..., 3] >= 128
            opaque = opaque[: H - y * TILE, : W - x * TILE]
            box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
            m["covered"][box] |= opaque
            m["wall"][box] &= ~opaque
            if (ax, ay) not in FLAT:
                m["casters"][box] |= opaque
            if (ax, ay) in LUMINOUS:
                m["luminous"][box] |= opaque
    # The dosing station covers its whole footprint (the dead-tray tiles it is
    # painted over leave their corners clear).
    room = next((r for r, (s, _l) in ROOMS.items() if s == scene), None)
    if room in DOSING_STATION:
        ox, oy = DOSING_STATION[room]
        station = (slice(oy, oy + DOSING_SIZE), slice(ox, ox + DOSING_SIZE))
        m["covered"][station] = True
        m["casters"][station] = True
    m["wall"] &= ~m["space"]
    # The repaint wanders a texel off the grid: keep a margin of paint around
    # every object so an edge is never shaved off.
    m["plate"] = m["floor_cells"] & ~_dilate(m["covered"], OBJECT_MARGIN)
    m["panel"] = panel
    m["stripes"] = [(x, y, tuple(coords), layer == "FloorAndWalls")
                    for layer in ["FloorAndWalls"] + layers
                    for (x, y), (_s, *coords, _a) in cells(scene, layer).items()
                    if tuple(coords) in STRIPES and x * TILE < W and y * TILE < H]
    return m


def frame_rects(scene: str) -> list[tuple[int, int, int, int]]:
    """The fittings' frames (x, y, w, h, world px): each interaction
    anchor's metadata/frame_rect in the scene."""
    text = (ROOT / "scenes" / ("%s.tscn" % scene)).read_text(encoding="utf-8")
    return [tuple(int(float(v)) for v in m.groups())
            for m in re.finditer(r"metadata/frame_rect = Rect2\(([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)\)", text)]


def anchors(scene: str) -> list[tuple[float, float]]:
    """World positions of the room's interaction anchors, from the scene."""
    text = (ROOT / "scenes" / ("%s.tscn" % scene)).read_text(encoding="utf-8")
    found = []
    for block in re.split(r"\n(?=\[node )", text):
        if 'parent="InteractionAnchors"' not in block.split("\n", 1)[0]:
            continue
        pos = re.search(r"\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)", block)
        if pos:
            found.append((float(pos.group(1)), float(pos.group(2))))
    return found


# ---------------------------------------------------------------------------
# Colour: de-light, hue pull, lock.

def emissive_mask(rgb: np.ndarray, luminous: np.ndarray) -> np.ndarray:
    mx = rgb.max(axis=-1) / 255.0
    mn = rgb.min(axis=-1) / 255.0
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    lit_tile = luminous & (mx > EMISSIVE_LUMINOUS[0]) & (sat > EMISSIVE_LUMINOUS[1])
    loud = (mx > EMISSIVE[0]) & (sat > EMISSIVE[1]) & ~lit_tile
    spots = np.zeros_like(loud)
    for mask, limit in ((loud, EMISSIVE_MAX_AREA), (lit_tile, EMISSIVE_MAX_AREA_LUMINOUS)):
        for region in _regions(mask):
            if len(region) <= limit:
                ys, xs = zip(*region)
                spots[list(ys), list(xs)] = True
    return spots


def _regions(mask: np.ndarray, four: bool = False) -> list[list[tuple[int, int]]]:
    """The mask's 8-connected (or 4-connected) regions, as lists of (y, x)."""
    steps = [(0, 1), (0, -1), (1, 0), (-1, 0)] if four else \
        [(dy, dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
    seen = np.zeros_like(mask)
    out = []
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        seen[y, x] = True
        todo, region = [(y, x)], []
        while todo:
            cy, cx = todo.pop()
            region.append((cy, cx))
            for dy, dx in steps:
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < H and 0 <= nx < W and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    todo.append((ny, nx))
        out.append(region)
    return out


def _box_mean(values: np.ndarray, weight: np.ndarray, size: int) -> tuple[np.ndarray, np.ndarray]:
    """Weighted box mean of values over size x size, and the weight inside."""
    def integral(a):
        return np.pad(a, ((1, 0), (1, 0))).cumsum(0).cumsum(1)

    half = size // 2
    iv, iw = integral(values * weight), integral(weight.astype(np.float64))
    y0 = np.clip(np.arange(H) - half, 0, H)
    y1 = np.clip(np.arange(H) + half + 1, 0, H)
    x0 = np.clip(np.arange(W) - half, 0, W)
    x1 = np.clip(np.arange(W) + half + 1, 0, W)

    def box(i):
        return i[y1][:, x1] - i[y0][:, x1] - i[y1][:, x0] + i[y0][:, x0]

    total, count = box(iv), box(iw)
    return total / np.maximum(count, 1e-9), count


def de_light(lab: np.ndarray, field_mask: np.ndarray, keep: np.ndarray) -> np.ndarray:
    """Take out the paint's baked light, measured on the room's metal (its
    deck and walls, which should read the same everywhere): the lightness
    averaged over DELIGHT_BOX relative to the room's mean is divided out
    within DELIGHT_CLAMP, and the colour the light cast - a red door's glow,
    a green bloom, a purple band - is subtracted as the averaged colour's
    departure from the room's own."""
    L = lab[..., 0]
    field, count = _box_mean(L, field_mask, DELIGHT_BOX)
    room_mean = L[field_mask].mean()
    known = count > 4
    factor = np.where(known, np.clip(field / room_mean, *DELIGHT_CLAMP), 1.0)
    out = lab.copy()
    out[..., 0] = np.where(keep, L, L / factor)
    for channel in (1, 2):
        tint, _ = _box_mean(lab[..., channel], field_mask, CAST_BOX)
        cast = np.where(known, tint - lab[..., channel][field_mask].mean(), 0.0)
        out[..., channel] = np.where(keep, lab[..., channel], lab[..., channel] - cast)
    return out


def ramp_hues(room: str) -> dict[str, float]:
    """Each paint ramp's hue: the mean direction of its steps' hues."""
    table = palette.ramps(room)
    hues = {}
    for name in palette.PAINT_RAMPS:
        lab = palette.to_oklab(np.array(table[name], float))
        a, b = lab[:, 1].mean(), lab[:, 2].mean()
        hues[name] = (np.degrees(np.arctan2(b, a)) + 360.0) % 360.0
    return hues


def pull_hues(lab: np.ndarray, room: str, keep: np.ndarray) -> np.ndarray:
    """Turn every coloured texel's hue part of the way to its nearest ramp's."""
    L, C, Hh = palette.lch(lab)
    centres = np.array(list(ramp_hues(room).values()))
    diff = (centres[None, None, :] - Hh[..., None] + 180.0) % 360.0 - 180.0
    nearest = np.take_along_axis(diff, np.abs(diff).argmin(axis=-1)[..., None], axis=-1)[..., 0]
    hue = np.radians(Hh + np.where((C > 0.02) & ~keep, HUE_PULL * nearest, 0.0))
    out = lab.copy()
    out[..., 1] = C * np.cos(hue)
    out[..., 2] = C * np.sin(hue)
    return out


class EnvCanvas:
    """The room as ramp steps: the ramp each texel is on and how far up it."""

    def __init__(self, room: str):
        self.room = room
        self.table = palette.ramps(room)
        self.names = list(self.table)
        self.lengths = np.array([len(self.table[n]) for n in self.names])
        self.ramp = np.zeros((H, W), np.int16)
        self.step = np.zeros((H, W), np.int16)
        order = [(ri, step) for ri, n in enumerate(self.names) for step in range(len(self.table[n]))]
        self.entries = np.array(order, np.int16)
        self.entry_lab = palette.to_oklab(np.array(
            [self.table[self.names[ri]][step] for ri, step in order], float))

    def index(self, name: str) -> int:
        return self.names.index(name)

    def shift(self, mask: np.ndarray, delta: int) -> None:
        self.step[mask] = np.clip(self.step[mask] + delta, 0, self.lengths[self.ramp[mask]] - 1)

    def put(self, mask: np.ndarray, name: str, step) -> None:
        self.ramp[mask] = self.index(name)
        self.step[mask] = step

    def nearest(self, lab: np.ndarray, emissive: np.ndarray, ramps=palette.PAINT_RAMPS) -> tuple:
        """(ramp, step) of the nearest allowed entry per texel, in OKLab. Only
        a light source may take an entry above the environment's ceiling."""
        allowed = np.isin(self.entries[:, 0], [self.index(n) for n in ramps])
        low = allowed & (self.entry_lab[:, 0] <= palette.ENV_MAX_L)
        flat = lab.reshape(-1, 3)
        hot = emissive.reshape(-1)
        best = np.zeros(len(flat), np.int32)
        for start in range(0, len(flat), 20000):
            chunk = flat[start:start + 20000]
            d = ((chunk[:, None, :] - self.entry_lab[None, :, :]) ** 2).sum(-1)
            d = np.where(np.where(hot[start:start + 20000, None], allowed[None, :], low[None, :]), d, np.inf)
            best[start:start + 20000] = d.argmin(axis=1)
        picked = self.entries[best]
        shape = lab.shape[:-1]
        return picked[:, 0].reshape(shape), picked[:, 1].reshape(shape)

    def lock(self, lab: np.ndarray, emissive: np.ndarray) -> None:
        self.ramp, self.step = self.nearest(lab, emissive)

    def code(self) -> np.ndarray:
        return self.ramp.astype(np.int32) * 16 + self.step

    def rgb(self) -> np.ndarray:
        lut = np.zeros((len(self.names) * 16, 3), np.uint8)
        for ri, name in enumerate(self.names):
            for step, rgb in enumerate(self.table[name]):
                lut[ri * 16 + step] = rgb
        return lut[self.code()]


# ---------------------------------------------------------------------------
# Passes on the locked room.

def lay_plates(canvas: EnvCanvas, lab: np.ndarray, masks: dict, seed: int) -> None:
    """Deck plates on every open floor texel: one flat step per plate, a dark
    seam and a lit lip on the top and left edges, bolts in the corners, and
    a few scuffs."""
    rng = random.Random(seed)
    plate, panel = masks["plate"], masks["panel"]
    masks["seams"] = np.zeros((H, W), bool)
    no_light = np.zeros((H, W), bool)
    for size in (32, 16):
        inset = 3 if size >= 32 else 2
        for py in range(0, H, size):
            for px in range(0, W, size):
                box = (slice(py, py + size), slice(px, px + size))
                mine = plate[box] & (panel[box] == size) & ~masks["pen"][box]
                if not mine.any():
                    continue
                tone = np.median(lab[box][mine], axis=0)
                # Decks are metal: whatever light or bloom the paint left on
                # a plate, it is laid in the room's steel.
                ramp, step = canvas.nearest(tone[None, None, :], no_light[:1, :1], ramps=("steel",))
                step = int(step[0, 0]) - (1 if size >= 32 and rng.random() < PLATE_DARKER else 0)
                full = np.zeros((H, W), bool)
                full[box] = mine
                canvas.ramp[full] = ramp[0, 0]
                canvas.step[full] = max(0, step)
                edge = np.zeros((H, W), bool)
                edge[py, px:px + size] = True
                edge[py:py + size, px] = True
                lip = np.zeros((H, W), bool)
                lip[min(py + 1, H - 1), px + 1:px + size] = True
                lip[py + 1:py + size, min(px + 1, W - 1)] = True
                canvas.shift(full & edge, -2)
                canvas.shift(full & lip & ~edge, 1)
                masks["seams"] |= full & edge
                for bx, by in ((px + inset, py + inset), (px + size - 1 - inset, py + inset),
                               (px + inset, py + size - 1 - inset), (px + size - 1 - inset, py + size - 1 - inset)):
                    if by < H and bx < W and full[by, bx]:
                        bolt = np.zeros((H, W), bool)
                        bolt[by, bx] = True
                        canvas.shift(bolt, 2)
                for _ in range(rng.randint(*SCUFFS)):
                    sx, sy = px + rng.randint(3, size - 5), py + rng.randint(3, size - 5)
                    scuff = np.zeros((H, W), bool)
                    for _t in range(rng.randint(2, 4)):
                        if sy < H and sx < W:
                            scuff[sy, sx] = True
                        sx += rng.choice((0, 1))
                        sy += rng.choice((0, 1)) if sx == px else rng.choice((0, 0, 1))
                    canvas.shift(scuff & full & ~edge & ~lip, -1)


def pen_meta(scene: str) -> dict:
    """The scene's pen metadata (on its AutoLights node): world points."""
    text = (ROOT / "scenes" / ("%s.tscn" % scene)).read_text(encoding="utf-8")
    out = {}
    for key in ("warm_pen", "empty_pen"):
        found = re.search(r"metadata/%s = Vector2\(([-\d.]+), ([-\d.]+)\)" % key, text)
        if found:
            out[key] = (float(found.group(1)), float(found.group(2)))
    return out


def pen_boxes(scene: str) -> list[dict]:
    """Every cell: its box (world px), its number (None for the empty one,
    which has no plate), whether it is DV-4's ('warm') or the empty one, and
    where its trough, grate, bedding and feed tray go - one seeded layout,
    shared by the mat and the props."""
    fw = cells(scene, "FloorAndWalls")
    floor = {(x, y) for (x, y), (_s, ax, ay, _a) in fw.items() if (ax, ay) == PEN_FLOOR}
    groups, seen = [], set()
    for start in sorted(floor):
        if start in seen:
            continue
        todo, group = [start], []
        seen.add(start)
        while todo:
            cx, cy = todo.pop()
            group.append((cx, cy))
            for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                if (nx, ny) in floor and (nx, ny) not in seen:
                    seen.add((nx, ny))
                    todo.append((nx, ny))
        groups.append(group)
    meta = pen_meta(scene)

    def holds(box, point):
        return point is not None and box[0] <= point[0] < box[2] and box[1] <= point[1] < box[3]

    pens = []
    for group in groups:
        xs, ys = [c[0] for c in group], [c[1] for c in group]
        box = (min(xs) * TILE, min(ys) * TILE, (max(xs) + 1) * TILE, (max(ys) + 1) * TILE)
        pens.append({"box": box, "warm": holds(box, meta.get("warm_pen")),
                     "empty": holds(box, meta.get("empty_pen"))})
    pens.sort(key=lambda p: (p["box"][0], p["box"][1]))
    number = PEN_FIRST_NUMBER
    for pen in pens:
        if pen["empty"]:
            pen["number"] = None
        else:
            pen["number"], number = number, number + 1
    warm = [pen["number"] for pen in pens if pen["warm"]]
    assert not pens or warm == [PEN_FIRST_NUMBER], \
        "DV-4's cell must be the first numbered one, %02d (it would be %s)" % (PEN_FIRST_NUMBER, warm)
    for pen in pens:
        rng = random.Random(PEN_LAYOUT_SEED * 1000 + (pen["number"] or 0))
        left, top, right, bottom = pen["box"]
        # The trough on the back wall, the grate on the other side of it,
        # the feed tray beside the trough, the bedding in a front corner.
        trough_x = left + rng.randint(4, max(4, right - left - 15))
        pen["trough"] = (trough_x, top + 3)
        far = trough_x - left > (right - left) // 2
        pen["grate"] = (left + 4 if far else right - 8, top + 3)
        feed_x = trough_x + 13 if trough_x + 22 < right else trough_x - 11
        pen["feed"] = (feed_x, top + 5)
        corner_left = rng.random() < 0.5
        pen["bedding"] = (left + 3 if corner_left else right - 16, bottom - 12)
        pen["gate"] = ((left + right) // 2 + rng.randint(-6, 6), bottom - 1)
    return pens


def lay_pen_mats(canvas: EnvCanvas, scene: str, masks: dict, seed: int) -> None:
    """Pen floors in a cool rubber mat (studio review, R2-07; they read as
    barn planks): the room's steel with a groove a step down every fourth
    row, a drain channel along the back wall, a 3x3 grate, and in an
    occupied cell a path worn a step up from the gate to the trough. The
    empty cell's mat is a step lighter and unworn."""
    pens = pen_boxes(scene)
    if not pens:
        return
    steel = canvas.index("steel")
    rng = random.Random(seed)
    for pen in pens:
        left, top, right, bottom = pen["box"]
        area = np.zeros((H, W), bool)
        area[top:bottom, left:right] = True
        mat = area & masks["pen"] & masks["plate"]
        base = PEN_MAT_STEP + (1 if pen["empty"] else 0)
        canvas.ramp[mat], canvas.step[mat] = steel, base
        rows = (np.arange(H)[:, None] - top) % PEN_GROOVE_EVERY == PEN_GROOVE_EVERY - 1
        canvas.step[mat & rows] = base - 1
        if not pen["empty"]:
            (gx, gy), (tx, ty) = pen["gate"], pen["trough"]
            mid = ((gx + tx + 5) // 2 + rng.randint(-5, 5), (gy + ty) // 2 + rng.randint(-4, 4))
            dist = _polyline_distance([(gx, gy), mid, (tx + 5, ty + 5)])
            wide = _value_noise(seed + pen["number"], 8)
            half = PEN_PATH_WIDTH[0] + (PEN_PATH_WIDTH[1] - PEN_PATH_WIDTH[0]) * wide
            band = mat & (dist <= half)
            edge = band & (dist > half - PEN_PATH_EDGE)
            broken = edge & (_value_noise(seed * 7 + pen["number"], 3) < PEN_PATH_BREAK)
            # The grooves go with the band: gone under it, and where its edge
            # breaks the mat shows at its own step, the groove scuffed out.
            canvas.step[band & ~broken] = base + 1
            canvas.step[broken] = base
        drain = np.zeros((H, W), bool)
        drain[top + 1, left + 1:right - 1] = True
        canvas.step[mat & drain] = 1
        gx, gy = pen["grate"]
        for dy, row in enumerate(PEN_GRATE):
            for dx, ch in enumerate(row):
                if mat[gy + dy, gx + dx]:
                    canvas.step[gy + dy, gx + dx] = int(ch)


def _value_noise(seed: int, spacing: int) -> np.ndarray:
    """Smooth noise in 0-1 over the room: a random grid, bilinearly filled."""
    rng = np.random.RandomState(seed)
    gh, gw = H // spacing + 2, W // spacing + 2
    grid = rng.rand(gh, gw)
    fy = np.arange(H) / spacing
    fx = np.arange(W) / spacing
    y0, x0 = fy.astype(int), fx.astype(int)
    ty, tx = (fy - y0)[:, None], (fx - x0)[None, :]
    a, b = grid[y0][:, x0], grid[y0][:, x0 + 1]
    c, d = grid[y0 + 1][:, x0], grid[y0 + 1][:, x0 + 1]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def _edge_distance(mask: np.ndarray, reach: int) -> np.ndarray:
    """Roughly how far inside (positive) or outside (negative) the mask each
    texel is, in texels, capped at reach."""
    out = np.zeros(mask.shape, np.float32)
    inside, outside = mask.copy(), ~mask
    for r in range(1, reach + 1):
        inside = inside & _shift(inside, 1, 0) & _shift(inside, -1, 0) & _shift(inside, 0, 1) & _shift(inside, 0, -1)
        out += inside
        outside = outside & ~_dilate(mask, r)
        out -= outside
    return out + np.where(mask, 0.5, -0.5)


def _polyline_distance(points) -> np.ndarray:
    """Each texel's distance to the nearest point of the polyline."""
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    dist = np.full((H, W), np.inf, np.float32)
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        vx, vy = x1 - x0, y1 - y0
        t = np.clip(((xs - x0) * vx + (ys - y0) * vy) / (vx * vx + vy * vy), 0, 1)
        dist = np.minimum(dist, np.hypot(xs - (x0 + t * vx), ys - (y0 + t * vy)))
    return dist


def _near_polyline(points, width: float) -> np.ndarray:
    return _polyline_distance(points) <= width


def _break_runs(mask: np.ndarray, longest: int) -> np.ndarray:
    """The mask with every straight run of more than `longest` texels, on a
    row or a column, cut every longest + 1."""
    out = mask.copy()
    for grid in (out, out.T):
        for line in grid:
            run = 0
            for i in range(len(line)):
                run = run + 1 if line[i] else 0
                if run > longest:
                    line[i] = False
                    run = 0
    return out


def _straight_edges(moss: np.ndarray, deck: np.ndarray) -> list[tuple[int, int, int, int]]:
    """Every straight moss-to-deck edge longer than MOSS_RUN texels: (axis,
    line, start, length), `line` the row (axis 0) or column (axis 1) of the
    edge's moss texels, which run from `start` for `length`."""
    found = []
    for axis, (m, d) in enumerate(((moss, deck), (moss.T, deck.T))):
        for below in (True, False):
            # The deck below (or right of) the moss, or above (left of) it.
            edge = (m[:-1] & d[1:]) if below else (d[:-1] & m[1:])
            for line in range(edge.shape[0]):
                row, run = edge[line], 0
                for i in range(len(row) + 1):
                    if i < len(row) and row[i]:
                        run += 1
                        continue
                    if run > MOSS_RUN:
                        found.append((axis, line if below else line + 1, i - run, run))
                    run = 0
    return found


def moss_cover(room: str, masks: dict, seed: int) -> tuple[np.ndarray, np.ndarray]:
    """(cover, region): where the root mats' moss lies, and the mats it may
    lie on - each mat covered to MOSS_COVER, dense by the trays and the wall
    base, bare along the walk line."""
    mats = masks["mats"] & ~masks["covered"]
    floor = (masks["floor_cells"] | masks["mats"]) & ~masks["covered"] & ~masks["wall"]
    wobble = (_value_noise(seed, 4) - 0.5) * 2 * MOSS_EDGE
    # The mat cells, and past their edge where the wobble reaches.
    region = ((_edge_distance(mats, 4) + wobble > 0) | mats) & floor
    field = np.zeros((H, W))
    for i, (spacing, weight) in enumerate(MOSS_OCTAVES):
        field += (_value_noise(seed + 10 + i, spacing) * 2 - 1) * weight
    # Roots come out of the trays and hug the wall: dense within reach of both.
    anchor = masks["covered"] | masks["wall"]
    near = np.full((H, W), np.inf)
    reach = anchor.copy()
    for r in range(MOSS_DENSE_NEAR + 1):
        near[reach & np.isinf(near)] = r
        reach = _dilate(reach, 1)
    stretch = 0.25 + 0.75 * _value_noise(seed + 15, MOSS_PULL_SPACING)
    field += np.where(np.isfinite(near), MOSS_DENSE_PULL * stretch * (1 - near / (MOSS_DENSE_NEAR + 1)), 0)
    path = np.zeros((H, W), bool)
    for line in FOOTPATHS.get(room, []):
        path |= _near_polyline(line, FOOTPATH_WIDTH + 2)
    # The bare line's own edge wanders outward, never in.
    worn = path | (_near_polyline_any(FOOTPATHS.get(room, []), FOOTPATH_WIDTH + 4)
                   & (_value_noise(seed + 20, 3) < 0.5))
    field[worn] = -1e9
    cover = np.zeros((H, W), bool)
    for part in _regions(region, four=True):
        ys, xs = zip(*part)
        values = field[ys, xs]
        cut = np.quantile(values, 1 - MOSS_COVER)
        cover[ys, xs] = values > cut
    return cover & region, region


def _beads(mask: np.ndarray) -> np.ndarray:
    """The mask's runs as beads: two texels on, one off, on rows and columns."""
    out = mask.copy()
    for grid in (out, out.T):
        for line in grid:
            run = 0
            for i in range(len(line)):
                run = run + 1 if line[i] else 0
                if run == 3:
                    line[i] = False
                    run = 0
    return out


def _strands(room: str, rng: random.Random, floor: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """(strand, lit): the root mat's unbroken strands (MOSS_STRANDS), and the
    texels on their west side that catch the light."""
    strand = np.zeros((H, W), bool)
    lit = np.zeros((H, W), bool)
    for (x, y), (x1, y1) in MOSS_STRANDS.get(room, []):
        total = y - y1
        run = rng.randint(*MOSS_STRAND_JOG)
        while y >= y1:
            wide = (y - y1) > total / 2
            for dx in ((0, 1) if wide else (0,)):
                if floor[y, x + dx]:
                    strand[y, x + dx] = True
            if floor[y, x - 1] and rng.random() < 0.35:
                lit[y, x] = True
            y -= 1
            run -= 1
            if run == 0:
                # A jog of a texel, drifting toward the end; the corner filled
                # so the strand never breaks.
                step = 1 if x1 > x else (-1 if x1 < x else rng.choice((-1, 1)))
                if floor[y + 1, x + step]:
                    strand[y + 1, x + step] = True
                x += step
                run = rng.randint(*MOSS_STRAND_JOG)
    return strand, lit


def _near_polyline_any(lines, width: float) -> np.ndarray:
    near = np.zeros((H, W), bool)
    for line in lines:
        near |= _near_polyline(line, width)
    return near


def _clump_shape(rows: list[str], flip: bool) -> list[str]:
    """A clump's rows, maybe mirrored, lit on its top row's leftmost texel:
    the light comes from the upper left either way."""
    rows = [r[::-1] if flip else r for r in rows]
    first = rows[0].index("2")
    rows[0] = rows[0][:first] + "3" + rows[0][first + 1:]
    return rows


def grow_moss(canvas: EnvCanvas, room: str, masks: dict, seed: int) -> None:
    """The root mats as moss grown over the deck (studio review, R2-02; the
    growth ring review, F5): patches over less than half of each mat, from a
    thin source band along Bank B's first row, broken to bare deck under
    Bank A and held off the dosing station's base; flat moss 1 with a dark
    underside where a patch ends on the deck; hand-drawn clumps with a lit
    rim - cushions at a cluster's heart, smaller clumps looser at its rim,
    satellites past its edge; beads of moss in the plate seams beside the
    patches; and one unbroken strand from Bank B to Bank A across the walk
    line and dry deck."""
    if not masks["mats"].any() or "moss" not in canvas.names:
        return
    rng = random.Random(seed)
    moss = canvas.index("moss")
    cover, region = moss_cover(room, masks, seed)
    # The paint's leftovers on the mats - its greens - go back to deck.
    steel = canvas.index("steel")
    left = region & (canvas.ramp != steel)
    if left.any():
        deck_step = int(np.median(canvas.step[region & (canvas.ramp == steel) & ~masks["seams"]]))
        canvas.ramp[left], canvas.step[left] = steel, deck_step
    deck_ramp, deck_step_was = canvas.ramp.copy(), canvas.step.copy()
    floor = (masks["floor_cells"] | masks["mats"]) & ~masks["covered"] & ~masks["wall"]
    # The source: a thin, ragged band along Bank B's first row.
    if room in MOSS_SOURCE:
        edge, (sx0, sx1) = MOSS_SOURCE[room]
        for x in range(sx0, sx1):
            for dy in range(1, rng.randint(*MOSS_SOURCE_DEPTH) + 1):
                if floor[edge - dy, x]:
                    cover[edge - dy, x] = True
    # Breaks to bare deck in the band under Bank A's third row.
    if room in MOSS_BREAK_BAND:
        top, bottom = MOSS_BREAK_BAND[room]
        x = rng.randint(4, MOSS_BREAK_EVERY)
        while x < W:
            width = rng.randint(*MOSS_BREAK_WIDTH)
            cover[top:bottom, x:x + width] = False
            x += MOSS_BREAK_EVERY + rng.randint(-4, 4)
    # Held off the dosing station's base: 1-3 texels of bare deck under it.
    if room in DOSING_CELL:
        cx, cy = DOSING_CELL[room]
        for x in range((cx - 1) * TILE, (cx + 1) * TILE):
            cover[(cy + 1) * TILE:(cy + 1) * TILE + rng.randint(1, 3), x] = False
    # Moss in the cracks: beads - two texels on, one off - along the seams
    # beside the cover.
    seam_moss = masks["seams"] & region & ~cover & _dilate(cover, MOSS_SEAM_REACH)
    seam_moss &= _value_noise(seed + 30, 3) > 0.35
    seam_moss = _beads(_break_runs(seam_moss, MOSS_SEAM_RUN))
    strand, lit_strand = _strands(room, rng, floor)
    flat = (cover | seam_moss | strand) & floor
    deck = floor & ~flat
    canvas.ramp[flat], canvas.step[flat] = moss, 1
    # A patch's underside: where it ends on the deck below it.
    underside = flat & _shift(deck, 0, -1)
    canvas.step[underside] = 0
    canvas.step[lit_strand & flat] = 2
    # Clumps, in Poisson-disc clusters on the cover.
    body = np.zeros((H, W), bool)
    lit = np.zeros((H, W), bool)
    centres = []
    ys, xs = np.nonzero(cover)
    order = list(range(len(ys)))
    rng.shuffle(order)
    for i in order:
        y, x = int(ys[i]), int(xs[i])
        radius = rng.uniform(*MOSS_CLUSTER_RADIUS)
        if all((y - cy) ** 2 + (x - cx) ** 2 >= max(radius, cr) ** 2 for cy, cx, cr in centres):
            centres.append((y, x, radius))
    near, far = MOSS_CLUMP_SPACING
    for cy, cx, radius in centres:
        placed = []
        want = rng.randint(*MOSS_CLUSTER_CLUMPS)
        for attempt in range(60):
            if len(placed) >= want:
                break
            heart = attempt == 0 and rng.random() < MOSS_CUSHION_ODDS
            rows = _clump_shape(rng.choice(MOSS_CUSHIONS if heart else MOSS_CLUMPS), rng.random() < 0.5)
            h, w = len(rows), len(rows[0])
            if attempt == 0:
                oy, ox = cy - h // 2, cx - w // 2
            else:
                reach = rng.uniform(2, radius)
                angle = rng.uniform(0, 2 * np.pi)
                oy, ox = int(cy + reach * np.sin(angle)) - h // 2, int(cx + reach * np.cos(angle)) - w // 2
            if oy < 0 or ox < 0 or oy + h + 1 >= H or ox + w >= W:
                continue
            spacing = near + (far - near) * min(1.0, np.hypot(oy + h / 2 - cy, ox + w / 2 - cx) / radius)
            if any(oy - spacing < py + ph and py - spacing < oy + h and
                   ox - spacing < px + pw and px - spacing < ox + w for py, px, ph, pw in placed):
                continue
            cells_ = [(oy + dy, ox + dx) for dy, r in enumerate(rows) for dx, c in enumerate(r) if c != "."]
            inside = sum(cover[p] for p in cells_)
            if inside < 0.75 * len(cells_) or not all(floor[p] for p in cells_):
                continue
            placed.append((oy, ox, h, w))
            for dy, r in enumerate(rows):
                for dx, c in enumerate(r):
                    if c != ".":
                        body[oy + dy, ox + dx] = True
                        lit[oy + dy, ox + dx] = c == "3"
    # Satellites: a texel or three just past a patch's edge, on the deck.
    edge = floor & ~flat & _dilate(flat, 2)
    ys, xs = np.nonzero(edge)
    for _ in range(int(len(ys) / MOSS_SATELLITE_EVERY)):
        i = rng.randrange(len(ys))
        for dy, row in enumerate(rng.choice(MOSS_SATELLITES)):
            for dx, c in enumerate(row):
                y, x = int(ys[i]) + dy, int(xs[i]) + dx
                if c != "." and y < H and x < W and floor[y, x]:
                    canvas.ramp[y, x], canvas.step[y, x] = moss, rng.choice((1, 2))
    under = _shift(body, 0, 1) & ~body & floor
    canvas.ramp[under], canvas.step[under] = moss, 0
    canvas.ramp[body], canvas.step[body] = moss, 2
    # A clump's lit rim: its whole top row, the light from the north.
    rim = body & ~_shift(body, 0, 1)
    canvas.step[rim | (body & lit)] = 3
    # No moss edge runs straight against the deck: bite any long one back
    # to the deck under it every few texels, until none is left.
    for _ in range(20):
        grown = (canvas.ramp == moss) & floor
        long_edges = _straight_edges(grown, floor & ~grown)
        if not long_edges:
            break
        for axis, line, start, length in long_edges:
            for i in range(start + 3, start + length - 2, MOSS_RUN - 1):
                y, x = (line, i) if axis == 0 else (i, line)
                if strand[y, x]:
                    # The strand stays whole: bite its neighbour instead.
                    y, x = (y, x + 1) if axis == 0 else (y + 1, x)
                    if strand[y, x] or not floor[y, x]:
                        continue
                canvas.ramp[y, x], canvas.step[y, x] = deck_ramp[y, x], deck_step_was[y, x]
    else:
        raise SystemExit("grow_moss: straight moss edges remain")


def stamp_stripes(canvas: EnvCanvas, masks: dict, atlas: np.ndarray) -> None:
    """Hazard stripe cells from the tile art, texel for texel, each atlas
    colour mapped to its nearest ramp step."""
    bright = np.ones((TILE, TILE), bool)  # the stripes' amber is paint, but full strength
    for x, y, coords, on_floor in masks["stripes"]:
        tile = tile_pixels(atlas, coords)
        ramp, step = canvas.nearest(palette.to_oklab(tile[..., :3].astype(float)), bright,
                                    ramps=("steel", "hazard"))
        box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
        h, w = canvas.ramp[box].shape
        show = tile[:h, :w, 3] >= 128
        if on_floor:
            # A stripe painted on the deck goes under whatever stands on it.
            show &= ~masks["covered"][box]
        canvas.ramp[box] = np.where(show, ramp[:h, :w], canvas.ramp[box])
        canvas.step[box] = np.where(show, step[:h, :w], canvas.step[box])


def dress_trays(canvas: EnvCanvas, scene: str, layers: list[str], atlas: np.ndarray, seed: int) -> None:
    """Each grow tray gets a state (TRAY_PARTS) - by bank, by the row's crop
    stage, a harvested gap or two per row - and one of its three drawings,
    mirrored or not, nudged a column, a row shorter, a column wider or
    narrower, with leaf tips over the lip; no two neighbours in a row come
    out alike. It is drawn over the paint above the rim; a live tray's old
    plant is first cleared back to the deck it stood against."""
    rng = random.Random(seed)
    trays = {}
    for layer in layers:
        for (x, y), (_s, ax, ay, _a) in cells(scene, layer).items():
            if (ax, ay) == TRAY_DEAD or (ax, ay) in TRAY_LIVE or (ax, ay) in TRAY_MAT:
                trays[(x, y)] = (ax, ay)
    if not trays:
        return
    by_row = {}
    for (x, y), kind in trays.items():
        by_row.setdefault(y, []).append((x, kind))
    live_rows = sorted(y for y, row in by_row.items() if any(k in TRAY_LIVE or k == TRAY_DEAD for _x, k in row))
    mat_rows = sorted(y for y in by_row if y not in live_rows)
    for y, row in by_row.items():
        row.sort()
        bank = "live" if y in live_rows else "mat"
        order = live_rows if bank == "live" else mat_rows
        odds = TRAY_ROWS[bank][min(order.index(y), len(TRAY_ROWS[bank]) - 1)]
        grown = [x for x, k in row if k != TRAY_DEAD]
        gaps = set(rng.sample(grown, min(len(grown), rng.randint(*TRAY_GAPS)))) if grown else set()
        dead_x = [x for x, k in row if k == TRAY_DEAD]
        front = {x for x in grown if dead_x and 0 < x - max(dead_x) <= 2}
        last = None
        for x, kind in row:
            if kind == TRAY_DEAD:
                state = "empty" if rng.random() < 0.18 else "wilted"
            elif x in front:
                state = "wilting"
            elif x in gaps:
                state = "empty" if bank == "live" else "mat_cut"
            else:
                names = list(odds)
                state = rng.choices(names, [odds[n] for n in names])[0]
            for _ in range(20):
                look = (state, rng.randrange(len(TRAY_PARTS[state])), rng.random() < 0.5,
                        rng.choice(TRAY_JITTER_X), rng.choice(TRAY_JITTER_H), rng.choice(TRAY_JITTER_W))
                # A neighbour's twin is a different look only if it sits a
                # cell away (a gap between them): never side by side.
                if last is None or look != last[1] or x - last[0] > 1:
                    break
            rows = _tray_rows(look, rng)
            _draw_tray(canvas, x, y, kind, rows, atlas)
            last = (x, look)


def _tray_rows(look: tuple, rng: random.Random) -> list[str]:
    """A tray's drawing for one look (state, variant, flip, dx, dh, dw):
    the plant rows moved and resized, the soil left where it is, and leaf
    tips over the lip (rows 9-10) on a growing tray."""
    state, variant, flip, dx, dh, dw = look
    rows = [r[::-1] if flip else r for r in TRAY_PARTS[state][variant]]
    soil = TRAY_SOIL_ROWS if not state.startswith("mat") else 0
    plant, base = rows[:len(rows) - soil], rows[len(rows) - soil:]
    if dw:
        # A column wider (the middle one twice) or narrower (it goes).
        mid = TILE // 2
        plant = [(r[:mid] + r[mid] + r[mid:])[:TILE] if dw > 0 else r[:mid] + r[mid + 1:] + "." for r in plant]
    if dx:
        plant = [("." + r[:-1]) if dx > 0 else (r[1:] + ".") for r in plant]
    if dh < 0:
        # A row shorter: its top row goes.
        top = next((i for i, r in enumerate(plant) if r.strip(".")), None)
        if top is not None and top < len(plant) - 1:
            plant = plant[:top] + ["." * TILE] + plant[top + 1:]
    out = plant + base
    ink = TRAY_OVERHANG_STATES.get(state)
    if ink:
        lip = ["." * TILE, "." * TILE]
        for _ in range(rng.randint(*TRAY_OVERHANG)):
            col = rng.randint(4, TILE - 4)
            lip[0] = lip[0][:col] + ink[0] + lip[0][col + 1:]
            if rng.random() < 0.5:
                lip[1] = lip[1][:col] + ink[1] + lip[1][col + 1:]
        out = out + lip
    return out


def _draw_tray(canvas: EnvCanvas, cx: int, cy: int, kind, rows: list[str], atlas: np.ndarray) -> None:
    x0, y0 = cx * TILE, cy * TILE
    if kind not in TRAY_MAT:
        # Clear the old plant: its texels take the deck beside the tray.
        opaque = tile_pixels(atlas, kind)[..., 3] >= 128
        # A deck texel beside the tray, clear of plate seams and bolts.
        deck = (int(canvas.ramp[y0 + 3, x0 + TILE - 1]), int(canvas.step[y0 + 3, x0 + TILE - 1]))
        for ty in range(9):
            for tx in range(TILE):
                if opaque[ty, tx] and y0 + ty < H and x0 + tx < W:
                    canvas.ramp[y0 + ty, x0 + tx], canvas.step[y0 + ty, x0 + tx] = deck
    for ty, row in enumerate(rows):
        for tx, ch in enumerate(row):
            if ch == "." or y0 + ty >= H or x0 + tx >= W:
                continue
            name, step = TRAY_INK[ch]
            canvas.ramp[y0 + ty, x0 + tx] = canvas.index(name)
            canvas.step[y0 + ty, x0 + tx] = step


def solid_tiles(scene: str) -> set:
    """Atlas coords the room's own TileSet gives a collision polygon: what
    the player cannot walk through, so what may stand up in 3/4."""
    text = (ROOT / "scenes" / ("%s.tscn" % scene)).read_text(encoding="utf-8")
    return {(int(a), int(b)) for a, b in re.findall(r"(?m)^(\d+):(\d+)/0/physics_layer_0/polygon_0/points", text)}


def pipe_ends(canvas: EnvCanvas, scene: str, layers: list[str], seed: int) -> None:
    """Finish every pipe run: an end that meets a wall gets a wall collar,
    the rest alternate between a floor flange and a valve box; clamps every
    SEAM_EVERY px along the run."""
    rng = random.Random(seed)
    fw = cells(scene, "FloorAndWalls")
    pipes = {}
    for layer in layers:
        for (x, y), (_s, ax, ay, _a) in cells(scene, layer).items():
            if (ax, ay) in PIPES_H or (ax, ay) in PIPES_V or (ax, ay) == PIPE_ELBOW:
                pipes[(x, y)] = (ax, ay)
    steel = canvas.index("steel")
    accent = canvas.index("hazard")

    def put(px, py, ramp, step):
        if 0 <= px < W and 0 <= py < H:
            canvas.ramp[py, px], canvas.step[py, px] = ramp, step

    def wall(cx, cy):
        cell = fw.get((cx, cy))
        return cell is None or ((cell[1], cell[2]) not in FLOOR_PANELS and (cell[1], cell[2]) not in FLAT)

    for (cx, cy), kind in sorted(pipes.items()):
        x0, y0 = cx * TILE, cy * TILE
        horizontal = kind in PIPES_H
        vertical = kind in PIPES_V
        # Clamps: a dark strap with a lit edge and two bolts, mid-tile on
        # every other tile.
        if horizontal and cx % 2 == 0:
            for py in range(y0 + 3, y0 + 13):
                put(x0 + 8, py, steel, 1)
                put(x0 + 9, py, steel, 6)
            put(x0 + 8, y0 + 3, steel, 7)
            put(x0 + 8, y0 + 12, steel, 7)
        if vertical and cy % 2 == 0:
            for px in range(x0 + 3, x0 + 13):
                put(px, y0 + 8, steel, 1)
                put(px, y0 + 9, steel, 6)
            put(x0 + 3, y0 + 8, steel, 7)
            put(x0 + 12, y0 + 8, steel, 7)
        if not (horizontal or vertical):
            continue
        steps = ((1, 0), (-1, 0)) if horizontal else ((0, 1), (0, -1))
        for dx, dy in steps:
            if (cx + dx, cy + dy) in pipes:
                continue
            # This side of the run is open: what does it end in?
            if wall(cx + dx, cy + dy):
                _pipe_collar(put, steel, x0, y0, dx, dy)
            elif rng.random() < 0.5:
                _pipe_flange(put, steel, x0, y0, dx, dy)
            else:
                _valve_box(put, steel, accent, x0, y0, dx, dy)


def _pipe_collar(put, steel, x0, y0, dx, dy):
    """Where the pipe enters a wall: a wide collar, lit on top."""
    if dx:
        ex = x0 + (13 if dx > 0 else 0)
        for px in range(ex, ex + 3):
            for py in range(y0 + 2, y0 + 14):
                put(px, py, steel, 6 if py == y0 + 2 else (2 if py == y0 + 13 else 4))
    else:
        ey = y0 + (13 if dy > 0 else 0)
        for py in range(ey, ey + 3):
            for px in range(x0 + 2, x0 + 14):
                put(px, py, steel, 6 if px == x0 + 2 else (2 if px == x0 + 13 else 4))


def _pipe_flange(put, steel, x0, y0, dx, dy):
    """A pipe going down through the deck: a collar and a dark ring."""
    if dx:
        ex = x0 + (12 if dx > 0 else 1)
        for py in range(y0 + 2, y0 + 14):
            put(ex - 1 if dx > 0 else ex + 2, py, steel, 0)
        for px in range(ex, ex + 2):
            for py in range(y0 + 3, y0 + 13):
                put(px, py, steel, 7 if py == y0 + 3 else (2 if py == y0 + 12 else 5))
        put(ex + (2 if dx > 0 else -1), y0 + 8, steel, 0)
    else:
        ey = y0 + (12 if dy > 0 else 1)
        for px in range(x0 + 2, x0 + 14):
            put(px, ey - 1 if dy > 0 else ey + 2, steel, 0)
        for py in range(ey, ey + 2):
            for px in range(x0 + 3, x0 + 13):
                put(px, py, steel, 7 if px == x0 + 3 else (2 if px == x0 + 12 else 5))


def _valve_box(put, steel, accent, x0, y0, dx, dy):
    """A valve box at the pipe's end: a lit-edged box and its wheel."""
    bx = x0 + (9 if dx > 0 else (1 if dx < 0 else 4))
    by = y0 + (9 if dy > 0 else (1 if dy < 0 else 4))
    for py in range(by, by + 7):
        for px in range(bx, bx + 7):
            edge_lit = px == bx or py == by
            edge_dark = px == bx + 6 or py == by + 6
            put(px, py, steel, 6 if edge_lit else (1 if edge_dark else 3))
    for px, py in ((bx + 3, by + 2), (bx + 2, by + 3), (bx + 4, by + 3), (bx + 3, by + 4)):
        put(px, py, accent, 3)
    put(bx + 3, by + 3, steel, 1)


def dress_pens(canvas: EnvCanvas, scene: str, seed: int) -> None:
    """What is in the cells (studio review, R2-07). Each occupied cell: a
    wall trough with its water line, a feed tray, a bedding pad in a front
    corner, claw scuffs by the gate, and its number on the header bar.
    DV-4's cell (07): the bedding pushed into a corner nest with the hollow
    it lies in, scuffs massed along the glass where it paces, the feed tray
    knocked askew, its number lit. The empty cell: no bedding, a dry trough
    ringed with residue, and a bare bracket over a clean patch where the
    plate hung."""
    pens = pen_boxes(scene)
    if not pens:
        return
    rng = random.Random(seed)
    ink = {"warm": canvas.index("warm"), "steel": canvas.index("steel"),
           "glass": canvas.index("glass"), "void": canvas.index("void")}

    def put(px, py, ramp, step):
        if 0 <= px < W and 0 <= py < H:
            canvas.ramp[py, px], canvas.step[py, px] = ink[ramp], step

    for pen in pens:
        left, top, right, bottom = pen["box"]
        _trough(put, *pen["trough"], water=not pen["empty"])
        if pen["empty"]:
            continue
        fx, fy = pen["feed"]
        _feed_tray(put, fx, fy, rng, askew=pen["warm"])
        if pen["warm"]:
            _nest(put, right - 17, top + 12, rng)
            # It paces along the glass.
            for _ in range(rng.randint(8, 12)):
                _scuff(put, left + rng.randint(1, 6), rng.randint(top + 4, bottom - 6), rng)
        else:
            _bedding(put, *pen["bedding"], rng)
            for _ in range(rng.randint(3, 4)):
                gx, gy = pen["gate"]
                _scuff(put, gx + rng.randint(-10, 8), gy - rng.randint(4, 10), rng)


# The muster plates (holding row, Fittings (1, 3)): lit floor markers at
# the assembly point, nothing anyone interacts with. The repaint gave each
# two lit squares, and ten of them - a 3x2 block and a row - read as a grid
# of faces (R3-07). One lamp per plate: a round lens in a framed plate, the
# room's steel (cold, like the light room_lighting gives it), a glint at
# its top-left; the frame in lay_plates' language, a lit lip up and left,
# a dark one down and right, a seam all round. Steel steps.
MUSTER_TILE = (1, 3)
MUSTER_PLATE = [
    "2222222222222222",
    "2555555555555532",
    "2544444444444432",
    "2545444444445432",
    "2544444444444432",
    "2544446666444432",
    "2544468877644432",
    "2544468777644432",
    "2544467777644432",
    "2544467777644432",
    "2544446666444432",
    "2544444444444432",
    "2545444444445432",
    "2544444444444432",
    "2333333333333332",
    "2222222222222222",
]


def muster_plates(canvas: EnvCanvas, scene: str, layers: list[str]) -> None:
    """Every muster plate cell painted from MUSTER_PLATE, one lamp each."""
    steel = canvas.index("steel")
    for layer in ["FloorAndWalls"] + layers:
        for (cx, cy), (_s, ax, ay, _a) in cells(scene, layer).items():
            if (ax, ay) != MUSTER_TILE or cx * TILE >= W or cy * TILE >= H:
                continue
            for dy, row in enumerate(MUSTER_PLATE):
                for dx, ch in enumerate(row):
                    x, y = cx * TILE + dx, cy * TILE + dy
                    if x < W and y < H:
                        canvas.ramp[y, x], canvas.step[y, x] = steel, int(ch)


def pen_plates(canvas: EnvCanvas, scene: str, seed: int) -> None:
    """Each cell's plate on the bar - or, for a top cell, the wall face - over
    it: drawn after the face, which would paint over the top cells' plates."""
    ink = {"steel": canvas.index("steel"), "glass": canvas.index("glass"), "void": canvas.index("void")}

    def put(px, py, ramp, step):
        if 0 <= px < W and 0 <= py < H:
            canvas.ramp[py, px], canvas.step[py, px] = ink[ramp], step

    for pen in pen_boxes(scene):
        x, y = pen_plate_at(pen)
        _id_plate(put, x, y, pen["number"], lit=pen["warm"], bare=pen["empty"])


def pen_plate_at(pen: dict) -> tuple[int, int]:
    """Where a cell's 11x7 plate hangs: centred over it on its header."""
    left, top, right, _bottom = pen["box"]
    return (left + right) // 2 - 5, top - 11


def plate_digits(x: int, y: int, label) -> list[tuple[int, int]]:
    """The texels of a plate's label (3x5 glyphs, four texels to a glyph),
    plate at (x, y): a cell's number, two digits, or a string of letters
    and digits (the containers' "B6", R3-03)."""
    text = "%02d" % label if isinstance(label, int) else label
    out = []
    for i, ch in enumerate(text):
        for dy, row in enumerate(GLYPHS_3X5[ch]):
            out += [(x + 2 + i * 4 + dx, y + 1 + dy) for dx, bit in enumerate(row) if bit == "1"]
    return out


def _shadow(put, x, y, w, h):
    """A prop's contact shadow: SHARED_DARKEST down its right side and
    along its bottom, a texel out."""
    for py in range(y + 1, y + h + 1):
        put(x + w, py, "steel", 0)
    for px in range(x + 1, x + w + 1):
        put(px, y + h, "steel", 0)


def _id_plate(put, x, y, number, lit=False, bare=False):
    """The cell's plate on its header bar, 11x7: its number in 3x5 digits,
    void on steel - DV-4's lit. A cell with no plate shows its bare bracket
    and the clean patch the plate kept from the grime."""
    if bare:
        for py in range(y + 1, y + 6):
            for px in range(x + 1, x + 10):
                put(px, py, "steel", 4 if 1 < py - y < 5 and 1 < px - x < 9 else 3)
        put(x, y + 3, "steel", 5)
        put(x + 10, y + 3, "steel", 5)
        return
    for py in range(y, y + 7):
        for px in range(x, x + 11):
            edge = py in (y, y + 6) or px in (x, x + 10)
            put(px, py, "steel", 4 if py == y else (1 if edge else 2))
    for px, py in plate_digits(x, y, number):
        put(px, py, "glass" if lit else "void", 5 if lit else 4)


def _trough(put, x, y, water=True):
    """A wall trough, 10x4, on the back wall: a steel 6 lip, the water line
    with one bright glint - or, dry, a residue ring round the basin."""
    for px in range(x, x + 10):
        put(px, y, "steel", 6)
    for py in range(y + 1, y + 4):
        put(x, py, "steel", 6)
        put(x + 9, py, "steel", 3)
    for px in range(x + 1, x + 9):
        put(px, y + 3, "steel", 3)
        if water:
            put(px, y + 1, "glass", 4)
            put(px, y + 2, "steel", 2)
        else:
            put(px, y + 1, "steel", 1 if px in (x + 1, x + 8) else 2)
            put(px, y + 2, "steel", 1)
    if water:
        put(x + 2, y + 1, "glass", 5)
    _shadow(put, x, y, 10, 4)


def _feed_tray(put, x, y, rng, askew=False):
    """A feed tray, 8x5, steel 5 with a lit top-left edge and two or three
    pellets. Knocked askew, its lower half sits a texel over."""
    for py in range(y, y + 5):
        shift = 1 if askew and py >= y + 3 else 0
        for px in range(x, x + 8):
            lit = py == y or px == x
            put(px + shift, py, "steel", 7 if lit else (3 if py == y + 4 or px == x + 7 else 5))
    for _ in range(rng.randint(2, 3)):
        put(x + rng.randint(2, 5), y + rng.randint(1, 2), "warm", 4)
    _shadow(put, x + (1 if askew else 0), y, 8, 5)


# A quilted pad, 12x8, warm steps: the top and left edges lit (5), the
# bottom and right dark (3), a stitched border of dashes inside them, a
# sheen on each of its two puffs - and no dark centre. The soft-cornered
# oval with a warm 2 hollow it replaces read as a bread roll (R3-07).
BEDDING = [
    "555555555555",
    "543443443443",
    "544444444443",
    "534544444433",
    "544444445443",
    "534444444433",
    "543443443443",
    "333333333333",
]


def _bedding(put, x, y, rng):
    """A bedding pad from BEDDING, a couple of loose strands - and its shadow."""
    for dy, row in enumerate(BEDDING):
        for dx, ch in enumerate(row):
            put(x + dx, y + dy, "warm", int(ch))
    for _ in range(2):
        put(x + rng.choice((-1, 12)), y + rng.randint(2, 6), "warm", 4)
    _shadow(put, x, y, 12, 8)


NEST_STRANDS = 11


def _nest(put, x, y, rng):
    """DV-4's bedding, pushed into the corner and heaped, 15x11: a warm 3
    heap with a ragged rim, straw strands radiating from the shallow hollow
    it lies in - lit (warm 4) toward the light, up and left, dark (warm 2)
    on the far side - the hollow a step below the heap and no deeper, and
    strands dragged out across the mat. The heap round a warm 2 dish half
    its width read as a burnt hole (R3-07)."""
    cx, cy, rx, ry = x + 7, y + 5, 7.5, 5.5

    def inside(px, py, slack=0.0):
        nx, ny = (px - cx) / rx, (py - cy) / ry
        return nx * nx + ny * ny <= 1.0 + slack

    for py in range(y, y + 11):
        for px in range(x, x + 15):
            if inside(px, py, rng.uniform(-0.2, 0.1)):
                put(px, py, "warm", 3)
    # The hollow: a shallow 5x3 dish where it lies.
    for py in range(cy - 1, cy + 2):
        for px in range(cx - 2, cx + 3):
            if (px - cx) ** 2 / 6.25 + (py - cy) ** 2 / 2.25 <= 1.0:
                put(px, py, "warm", 2)
    # Straw from the dish's rim out to the heap's edge, a texel past it
    # here and there.
    for k in range(NEST_STRANDS):
        angle = (k + rng.uniform(-0.3, 0.3)) * math.tau / NEST_STRANDS
        dx, dy = math.cos(angle), math.sin(angle)
        # Lit toward the light, dark only where the heap shades itself, and
        # left as heap between - all dark on one side spun a pinwheel.
        step = 4 if dx + dy < 0.1 else (2 if dx + dy > 0.9 else 3)
        reach = rx * rng.uniform(0.8, 1.15)
        t = 2.6
        while t <= reach:
            px, py = int(round(cx + dx * t)), int(round(cy + dy * t * ry / rx))
            if inside(px, py, 0.15):
                put(px, py, "warm", step)
            t += 0.7
    for _ in range(8):
        sx, sy = x + rng.randint(-5, 14), y + rng.randint(10, 15)
        put(sx, sy, "warm", 4)
        put(sx + rng.choice((-1, 1)), sy + rng.choice((0, 1)), "warm", 3)


def _scuff(put, x, y, rng):
    """A claw scuff: a 3-4 texel diagonal scratch, lighter than the mat."""
    step = rng.choice((1, -1))
    for k in range(rng.randint(3, 4)):
        put(x + k, y + k * step if step > 0 else y - k, "steel", 5)


def prop_footprints(scene: str, layers: list[str], atlas: np.ndarray) -> np.ndarray:
    """Where the standing props are, texel for texel, from the tile art's own
    alpha (not dilated: a face must stay inside its prop). Only props the
    player bumps into stand up: a walkable one drawn with a front face would
    be a box the player walks through."""
    mask = np.zeros((H, W), bool)
    # Grow trays paint their own box (tray_boxes): no second face over it.
    standing = FACE_TILES & solid_tiles(scene) - ({TRAY_DEAD, PLUG_TRAY} | TRAY_LIVE | TRAY_MAT | LIT_TRAYS)
    for layer in layers:
        for (x, y), (_src, ax, ay, _alt) in cells(scene, layer).items():
            if (ax, ay) not in standing or x * TILE >= W or y * TILE >= H:
                continue
            opaque = tile_pixels(atlas, (ax, ay))[..., 3] >= 128
            box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
            h, w = mask[box].shape
            mask[box] |= opaque[:h, :w]
    return mask


def extrude_faces(canvas: EnvCanvas, footprints: np.ndarray) -> None:
    """Each prop's front face, column by column inside its footprint: the
    bottom texel a near-black base line, the rows above it the prop's body
    FACE_DARKER steps down, a lit lip over them."""
    steel = canvas.index("steel")
    structural = [canvas.index(n) for n in FACE_BODY_RAMPS]
    for region in _regions(footprints, four=True):
        if len(region) < FACE_MIN_AREA:
            continue
        inside = set(region)
        ys = [y for y, _ in region]
        rows = FACE_ROWS_TALL if max(ys) - min(ys) + 1 >= 2 * TILE else FACE_ROWS
        body = [(int(canvas.ramp[y, x]), int(canvas.step[y, x])) for y, x in region
                if int(canvas.ramp[y, x]) in structural]
        if not body:
            continue
        ramp, step = max(set(body), key=body.count)
        top = int(canvas.lengths[ramp]) - 1
        bottoms = {}
        for y, x in region:
            bottoms[x] = max(bottoms.get(x, -1), y)
        for x, yb in bottoms.items():
            height = 0
            while (yb - height, x) in inside:
                height += 1
            if height < FACE_MIN_COLUMN:
                continue
            n = min(rows, height // 3)
            lip = yb - n - 1
            canvas.ramp[lip, x], canvas.step[lip, x] = ramp, min(top, step + 1)
            for fy in range(yb - n, yb):
                canvas.ramp[fy, x], canvas.step[fy, x] = ramp, max(0, step - FACE_DARKER)
            canvas.ramp[yb, x], canvas.step[yb, x] = steel, 0


def lift_blockers(canvas: EnvCanvas, room: str, footprints: np.ndarray) -> None:
    """The standing props a step or two up their own ramps (BLOCKER_LIFT),
    the top edge more than the body, capped at the environment's ceiling."""
    lift = BLOCKER_LIFT.get(room)
    if lift is None:
        return
    body_steps, rim_steps = lift
    ceiling = np.zeros(len(canvas.names), np.int16)
    for (ri, step), lab in zip(canvas.entries, canvas.entry_lab):
        if lab[0] <= palette.ENV_MAX_L:
            ceiling[ri] = max(ceiling[ri], step)
    structural = np.isin(canvas.ramp, [canvas.index(n) for n in FACE_BODY_RAMPS])
    body = footprints & structural
    rim = body & ~_shift(footprints, 0, 1)
    for mask, steps in ((body & ~rim, body_steps), (rim, rim_steps)):
        top = ceiling[canvas.ramp[mask]]
        canvas.step[mask] = np.maximum(canvas.step[mask], np.minimum(canvas.step[mask] + steps, top))


def quiet_cells(canvas: EnvCanvas, room: str, emissive: np.ndarray) -> None:
    """A QUIET_CELLS prop's lights - anything off the steel ramp: its
    status lamp is a warm dot, not an emissive one - painted in the prop's
    own commonest steel step."""
    steel = canvas.index("steel")
    for x, y in QUIET_CELLS.get(room, []):
        box = (slice(y * TILE, (y + 1) * TILE), slice(x * TILE, (x + 1) * TILE))
        on_steel = canvas.ramp[box] == steel
        lit = np.zeros((H, W), bool)
        lit[box] = ~on_steel | emissive[box]
        body = canvas.step[box][on_steel & ~emissive[box]]
        if not lit.any() or body.size == 0:
            continue
        canvas.put(lit, "steel", int(np.bincount(body).argmax()))


def contact_shadow(canvas: EnvCanvas, masks: dict) -> None:
    """A hard shadow down-right of everything standing: two tiers, deeper
    within SHADOW_NEAR texels of the thing that casts it."""
    casters = masks["casters"]
    reach = np.zeros((H, W), bool)
    dx, dy = SHADOW_OFFSET
    for sy in range(dy + 1):
        for sx in range(dx + 1):
            reach |= _shift(casters, sx, sy)
    shade = reach & masks["plate"] & ~casters
    near = shade & _dilate(casters, SHADOW_NEAR)
    canvas.shift(shade & ~near, -1)
    canvas.shift(near, -2)


def calm_hazard(canvas: EnvCanvas, frames, emissive: np.ndarray, masks: dict) -> None:
    """Every stripe moves onto the calmed hazard ramp, step for step, so the
    pattern survives and only its volume drops; near a fitting it drops two
    steps more - under the fitting's hero pool even a one-texel lit lip on a
    stripe outshone the fitting, so there is none.
    A stripe cell is paint however bright the repaint made it: the emissive
    guard (for real lights in the paint) does not cover it."""
    calm = canvas.index("hazard_calm")
    stripe_cells = np.zeros((H, W), bool)
    for x, y, _coords, _floor in masks["stripes"]:
        stripe_cells[y * TILE:(y + 1) * TILE, x * TILE:(x + 1) * TILE] = True
    stripes = (canvas.ramp == canvas.index("hazard")) & (stripe_cells | ~emissive)
    canvas.ramp[stripes] = calm
    near = np.zeros((H, W), bool)
    for fx, fy, fw, fh in frames:
        near[max(0, fy - HAZARD_NEAR):min(H, fy + fh + HAZARD_NEAR), max(0, fx - HAZARD_NEAR):min(W, fx + fw + HAZARD_NEAR)] = True
    # An upright stripe run that touches nothing frames nothing - the bay's
    # free-standing post (R3-07) - and takes the near step whatever its
    # distance from a fitting: it kept the loud step for framing nothing.
    posts = sorted((x, y) for x, y, coords, _floor in masks["stripes"] if coords == HAZ_V)
    runs: list[list[tuple[int, int]]] = []
    for cell in posts:
        if runs and runs[-1][-1] == (cell[0], cell[1] - 1):
            runs[-1].append(cell)
        else:
            runs.append([cell])
    for run in runs:
        if any(masks["casters"][max(0, y * TILE - 1):min(H, (y + 1) * TILE + 1),
                                max(0, x * TILE - 1):min(W, (x + 1) * TILE + 1)].any() for x, y in run):
            continue
        for x, y in run:
            near[y * TILE:(y + 1) * TILE, x * TILE:(x + 1) * TILE] = True
    down = stripes & near
    canvas.step[down] = np.maximum(canvas.step[down].astype(np.int32) - 2, 0).astype(canvas.step.dtype)


# ---------------------------------------------------------------------------
# Chapter 1's case, drawn (round 3, R3-03). What the seal log and the CCTV
# still say was words only: the stripe laid over C-17's hazard mark, the
# melt line from cradle 2-4 to the transfer lock, one set of boot prints in
# and out, the boundary Mara stood behind, and the containers' name. Paint
# only, in the bay, after the stripes are calmed - no tile, collision,
# anchor or frame_rect moves. World px and cells.
CASE_ROOM = "cargo"
BIO6_TILE = (2, 1)
# (a) The seal stripe: one warm run, hazard 3, over the lower ends of the
# chevrons, corner to corner of C-17's stripe row; the console stands on it.
CASE_BAND = {"x": (48, 159), "y": (107, 108)}
# (b) Cradle 2-4: a belt cell on lane 2 (row 11; the containers' row 10 is
# lane 1 - build_life.LANES), beside lane 2's one held container. build_life
# holds this cell and the hatch's so no slat crawls through them.
CASE_CRADLE = (17, 11)
# (c) The transfer lock: lane 2 runs west, so its lock shuts the belt's west
# end, the lane's first cell, over the end post.
CASE_HATCH = (4, 11)
# The melt line's deck row: the first below the rail's foot (rows 189-191)
# and its lip (192). Cells 6-7's planters hang their fronds over it; they
# stay in front. The line reaches from the hatch's edge to the cradle's middle.
CASE_LINE_Y = 193
# (e) The boundary across the aisle, painted: east of the free-standing post,
# west of where Mara stands (her frame starts at x 392), from the belt's
# shadow to the deck plates' seam.
CASE_BOUNDARY = {"x": (340, 341), "y": (193, 255)}
# (d) Boot prints, PRINT_SIZE each, a pair as ((x, y), (x, y)) of top-left
# texels: in along the line from the cage side (east), on the deck south of
# it; the stop pair on the rail's foot at the cradle, north of it; then back
# out toward the aisle. A print is a step above what it stands on, never
# above PRINT_TOP, the deck's lit step.
CASE_PRINTS = [
    ((313, 195), (317, 196)), ((302, 195), (306, 196)), ((291, 195), (295, 196)),
    ((275, 190), (281, 190)),
    ((284, 196), (288, 197)), ((298, 200), (302, 201)), ((311, 203), (315, 204)),
]
PRINT_SIZE = (2, 3)
# Two steps up: one step over the deck's plate (steel 3 to 4) is six points
# of luma on this blue steel and vanished at the follow zoom; two is the
# lip's and the bolts' step, the deck's lit step, and PRINT_TOP holds it there.
PRINT_LIFT = 2
PRINT_TOP = 5
RAIL_FOOT = (189, 192)  # lane 2's rail foot and lip: the one covered place a print may stand
# (f) The containers' faces: the clean face in its cell (x, y, w, h), the
# stencil's top-left, the HOLD tag (rust 3). room_life's status lamp sits at
# the face's top right, (13, 3).
CASE_LABEL = (2, 3, 12, 8)
CASE_STENCIL = ("B6", (3, 4))
CASE_TAG = (11, 6, 2, 3)


def bio6_cells(scene: str, layers: list[str]) -> list[tuple[int, int]]:
    return sorted((x, y) for layer in layers for (x, y), (_s, ax, ay, _a) in cells(scene, layer).items()
                  if (ax, ay) == BIO6_TILE)


def case_geometry(scene: str, layers: list[str]) -> dict:
    """Where the case's marks are, world px, for art_metrics' case check:
    the cradle's frame, the hatch, the line (x0, y, x1), the prints, the
    band, the boundary and the containers' faces (x, y, w, h each)."""
    cx, cy = CASE_CRADLE
    hx, hy = CASE_HATCH
    lx, ly, lw, lh = CASE_LABEL
    return {
        # A container's body in its cell: rim row 2, the band to row 13, its
        # shadow on 14 - the frame is the footprint the body left.
        "cradle": (cx * TILE + 2, cy * TILE + 2, 12, 12),
        "hatch": (hx * TILE, hy * TILE + 1, TILE, 14),
        "line": (hx * TILE + TILE, CASE_LINE_Y, cx * TILE + TILE // 2 - 1),
        "prints": CASE_PRINTS,
        "band": CASE_BAND,
        "boundary": CASE_BOUNDARY,
        "labels": [(x * TILE + lx, y * TILE + ly, lw, lh) for x, y in bio6_cells(scene, layers)],
    }


def case_dressing(canvas: EnvCanvas, room: str, scene: str, layers: list[str], masks: dict) -> None:
    """Chapter 1's case on the bay's deck (see CASE_*): the stripe over the
    hazard mark, the empty cradle with its clamps open, the shut transfer
    lock, the melt line between them, the boot prints, the boundary, and
    the containers' clean B6 faces. The line and the prints stay at or
    below the deck's lit step; the work keeps the light."""
    if room != CASE_ROOM:
        return
    steel = canvas.index("steel")
    covered = masks["covered"]
    geo = case_geometry(scene, layers)

    def put(x, y, ramp, step):
        if 0 <= x < W and 0 <= y < H:
            canvas.ramp[y, x], canvas.step[y, x] = canvas.index(ramp), step

    def deck(x, y):
        """Open deck: the room's steel with nothing standing on it. The
        rail's foot counts - the stop pair stands on it."""
        return (0 <= x < W and 0 <= y < H and canvas.ramp[y, x] == steel
                and (not covered[y, x] or RAIL_FOOT[0] <= y <= RAIL_FOOT[1]))

    # (a) The stripe over the hazard mark: laid over the chevrons, not under.
    (bx0, bx1), (by0, by1) = CASE_BAND["x"], CASE_BAND["y"]
    for y in range(by0, by1 + 1):
        for x in range(bx0, bx1 + 1):
            if not covered[y, x]:
                put(x, y, "hazard", 3)
    # (b) Cradle 2-4: the frame, a dark bed, the two rails the container sat
    # on, and the clamp jaws standing open - a tick swung out from each
    # corner over the rail's dark rows (beside the lane's lit edge a tick
    # was lost).
    fx, fy, fw, fh = geo["cradle"]
    fx1, fy1 = fx + fw - 1, fy + fh - 1
    for y in range(fy, fy1 + 1):
        for x in range(fx, fx1 + 1):
            put(x, y, "steel", 6 if x in (fx, fx1) or y in (fy, fy1) else 2)
    for y in (fy + 3, fy1 - 3):
        for x in range(fx + 1, fx1):
            put(x, y, "steel", 4)
    for ex, sx in ((fx, -1), (fx1, 1)):
        for cy, sy in ((fy, -1), (fy1, 1)):
            for k in range(3):
                put(ex + k * sx, cy + k * sy, "steel", 7)
    # (c) The transfer lock: a shut hatch across the lane's end - two leaves
    # in a frame, a lock bar across both, hinge knuckles on the frame.
    hx, hy, hw, hh = geo["hatch"]
    hx1, hy1 = hx + hw - 1, hy + hh - 1
    for y in range(hy, hy1 + 1):
        for x in range(hx, hx1 + 1):
            put(x, y, "steel", 6 if x in (hx, hx1) or y in (hy, hy1) else 3)
    for y in range(hy + 1, hy1):
        put(hx + 7, y, "steel", 1)
        put(hx + 8, y, "steel", 1)
    for y in (hy + 6, hy + 7):
        for x in range(hx + 2, hx1 - 1):
            put(x, y, "hazard_calm", 4)
        put(hx + 1, y, "steel", 7)
        put(hx1 - 1, y, "steel", 7)
    for y in (hy + 2, hy1 - 2):
        put(hx, y, "steel", 7)
        put(hx1, y, "steel", 7)
    # (d) The melt line: one texel of rust, its scorch a void texel under it,
    # dead straight from under the cradle to the hatch's foot. Where a frond
    # hangs over the deck the line passes behind it.
    lx0, ly, lx1 = geo["line"]
    for x in range(lx0, lx1 + 1):
        if deck(x, ly) and not covered[ly, x]:
            put(x, ly, "rust", 1)
        if deck(x, ly + 1) and not covered[ly + 1, x]:
            put(x, ly + 1, "void", 1)
    # (e) The boot prints: a pair shares one step, PRINT_LIFT over the
    # brightest deck under it.
    pw, ph = PRINT_SIZE
    for pair in CASE_PRINTS:
        boxes = [[(px + dx, py + dy) for dy in range(ph) for dx in range(pw)] for px, py in pair]
        assert all(deck(x, y) for box in boxes for x, y in box), ("a boot print off the deck", pair)
        step = min(PRINT_TOP, int(max(canvas.step[y, x] for box in boxes for x, y in box)) + PRINT_LIFT)
        for box in boxes:
            for x, y in box:
                put(x, y, "steel", step)
    # (f) The boundary: two texels of the calmed hazard paint across the
    # aisle, bridging the plate seams rather than filling them.
    (bx0, bx1), (by0, by1) = CASE_BOUNDARY["x"], CASE_BOUNDARY["y"]
    for y in range(by0, by1 + 1):
        for x in range(bx0, bx1 + 1):
            if deck(x, y) and not covered[y, x] and canvas.step[y, x] > 0:
                put(x, y, "hazard_calm", 4)
    # (g) The containers' faces: the paint's garbled glyphs and ochre smears
    # cleared to the body's step, a stencilled B6, a HOLD tag.
    text, (sx, sy) = CASE_STENCIL
    tx, ty, tw, th = CASE_TAG
    lx, ly = CASE_LABEL[:2]
    for x0, y0, w, h in geo["labels"]:
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                put(x, y, "steel", 8)
        cell_x, cell_y = x0 - lx, y0 - ly
        for x, y in plate_digits(cell_x + sx - 2, cell_y + sy - 1, text):
            put(x, y, "steel", 1)
        for y in range(cell_y + ty, cell_y + ty + th):
            for x in range(cell_x + tx, cell_x + tx + tw):
                put(x, y, "rust", 3)


def gate_glass(canvas: EnvCanvas, room: str) -> None:
    """The holding gate's glass edge: one lit texel line down it."""
    if room not in GATE_GLASS:
        return
    x, y0, y1 = GATE_GLASS[room]
    glass = canvas.index("glass")
    for y in range(y0, y1):
        canvas.ramp[y, x], canvas.step[y, x] = glass, 4


# The boundary aisle's replant plug trays (chapter 2: "nothing germinated
# in the replant plugs"; growth ring review, F2): flat dry soil a step dark,
# a few pale cracks, and a lattice of empty plug pockets - dark 2x2 holes,
# each with a lit rim on its south side - with nothing growing in any of
# them. Atlas coords of the tile, its soil box in the cell, the lattice's
# pocket columns and rows (the pockets' top-left, in the cell).
PLUG_TRAY = (11, 2)
PLUG_SOIL = (2, 1, 14, 10)  # x0, y0, x1, y1 in the cell
PLUG_POCKETS = ((3, 6, 9, 12), (2, 6))
PLUG_CRACKS = (3, 5)


# The dosing station (chapter 2): the growth ring's landmark. It stood as a
# manifold fused onto the head of Bank A's third row, a tray and a half wide,
# lost among a hundred trays at the establishing zoom (round 2 sign-off). It
# stands now at the head of the aisle against the west wall, a row clear of
# Bank A, on tiles (2..3, 10..11) - DOSING_STATION, world px, DOSING_SIZE a
# side - with the riser running down from its foot: a dose tank two tiles
# tall (collars painted, a return gauge on its face, a sight glass with the
# dyed dose a little over half way), a rack on a back plate - the header out
# of the tank's shoulder, the bypass tee and flanged spool under the rust
# hand-wheel upstream of the injector with its ochre wheel and sight glass
# of the dyed feed - the cold return from the tank's foot to a capped
# offtake with its gauge, and a work lamp leaning in from the corner post.
# Everything stays inside the footprint: a tall part painted over a
# walkable tile would stand in front of the player. The glass, the dose and
# the lamp's lens are drawn again above the light map (dosing_glow ->
# build_life -> room_life). DOSING_CELL is the footprint's front-right cell
# (the moss is held off the station's foot).
DOSING_CELL = {"growth": (3, 11)}
DOSING_STATION = {"growth": (32, 160)}
DOSING_SIZE = 32
# The terminal at Bank A's head keeps its readout of the feed.
DOSING_TERMINAL = {"growth": (2, 8)}
# A hand-wheel, 7x7: a rim lit on top (L), darkening round to its foot (M,
# D), four spokes (S) into a darker hub (H). The 7x5 rosette before it had
# the brightest texel at its hub and read as a flower (R3-07).
DOSING_WHEEL = ["..LLL..",
                ".L.S.L.",
                "L..S..M",
                "LSSHSSM",
                "M..S..D",
                ".M.S.D.",
                "..DDD.."]
DOSING_WHEEL_STEPS = {"L": 5, "M": 4, "D": 2, "S": 3, "H": 1}
# The terminal beside it shows its readout (it was a dead black screen): two
# lines of figures and a trace on the glass ramp, drawn into the screen at
# this offset in the terminal's cell. Letters: glass steps.
DOSING_READOUT_AT = (6, 3)
DOSING_READOUT = [
    "00000000",
    "04403440",
    "00000000",
    "03301210",
    "02334443",
]


def _line(x0: int, y0: int, x1: int, y1: int) -> list[tuple[int, int]]:
    """The texels of a straight line, end to end."""
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    return [(int(round(x0 + (x1 - x0) * k / n)), int(round(y0 + (y1 - y0) * k / n))) for k in range(n + 1)]


# Where the growth ring's bank lights pool (room_lighting's banks: each
# same-row run of lit trays), rims and pipe tops catch the lamps (studio
# review, R2-03): a lip two steps up. The lit trays' atlas coords, how far
# the pool reaches past its run, the rows a tray's rim may sit on, and a
# horizontal pipe tile's top row.
LIT_TRAYS = {(1, 2), (3, 2), (4, 2)}
POOL_REACH = (8, 10, 24)  # px past the run's ends, above it, below its top
RIM_LIFT = 2
# A tray's box, by the tile art's colours: the inner dark, the shadow band,
# the body, the frame, and the lip that catches the lamps. From this row of
# the tile down.
TRAY_BOX_ROWS = (9, 16)
TRAY_LIP = (107, 122, 140)
TRAY_BOX_STEPS = {(5, 6, 10): 0, (18, 21, 28): 1, (46, 58, 74): 4, (70, 84, 102): 5, TRAY_LIP: 6}
PIPE_TOP_ROW = 4


# The bay's greenery grows out of something (studio review, R2-06). The
# painted sprigs floated off their pots - one by 16 px - so the vine cells
# (VINE_S, VINE_D) are laid over with deck plates like any floor, and each
# vine cell next to a planter gets its frond back, drawn from its own tile
# art (FROND_INK by the tile's colours), leaning toward the cell and rooted
# a texel inside the top of the planter's bush. The scene keeps no vine
# without a planter (test_art_assets).
VINE_TILES = {(9, 1), (10, 1)}
PLANTER_TILE = (8, 1)
FROND_INK = {(35, 74, 57): ("foliage", 2), (99, 168, 91): ("foliage", 4)}
# Every planter grew the tile's one straight stalk, leaning the same way: at
# the establishing zoom a row of identical green wedges (round 3 polish).
# Each frond is drawn now from its own seed: FROND_LENGTH texels of stem
# arching out as it rises, a leaflet every other texel on alternating sides,
# the tip lit - and held within FROND_OVERHANG of its own pot.
FROND_LENGTH = (8, 13)
FROND_ARCH = (0.15, 0.55)
FROND_OVERHANG = 2


def frond_shape(rng: random.Random, right: bool) -> list:
    """[(dy, dx, (ramp, step))] from the root, dy up (negative): a fern
    frond - a stem arching out as it rises, pairs of pinnae on every other
    row shortening to the tip, their upper edges lit."""
    lean = 1.0 if right else -1.0
    length = rng.randint(*FROND_LENGTH)
    arch = rng.uniform(*FROND_ARCH)
    start = rng.uniform(0.1, 0.3)
    widest = rng.choice((2, 3, 3))
    phase = rng.randint(0, 1)
    out = {}
    x = 0.0
    for i in range(length):
        t = i / max(1, length - 1)
        x += lean * (start + arch * t * t * 2.0)
        sx, sy = int(round(x)), -i
        out[(sy, sx)] = ("foliage", 2 if t < 0.6 else 3)
        if i >= 1 and i < length - 1 and (i + phase) % 2 == 0:
            reach = max(1, int(round(widest * (1.0 - t) ** 0.7)))
            for k in range(1, reach + 1):
                # The pinna on the lean's side catches the light.
                out.setdefault((sy, sx + int(lean) * k), ("foliage", 4 if k == reach else 3))
                out.setdefault((sy, sx - int(lean) * k), ("foliage", 3 if k == reach else 2))
    out[(-(length - 1), int(round(x)))] = ("foliage", 4)
    return [(dy, dx, v) for (dy, dx), v in out.items()]


def grow_fronds(canvas: EnvCanvas, scene: str, layers: list[str], atlas: np.ndarray,
                masks: dict, seed: int) -> None:
    rng = random.Random(seed)
    foliage = canvas.index("foliage")
    kinds = {}
    for layer in layers:
        for xy, (_s, ax, ay, _a) in cells(scene, layer).items():
            kinds.setdefault(xy, set()).add((ax, ay))
    planters = {xy for xy, k in kinds.items() if PLANTER_TILE in k}
    for (cx, cy), k in sorted(kinds.items()):
        vine = sorted(k & VINE_TILES)
        pots = [(cx + dx, cy + dy) for dy in (1, 0, -1) for dx in (0, -1, 1) if (cx + dx, cy + dy) in planters]
        if not vine or not pots:
            continue
        px, py = pots[0]
        right = cx > px or (cx == px and rng.random() < 0.5)
        bush = [(y, x) for y in range(py * TILE, py * TILE + TILE // 2)
                for x in range(px * TILE, (px + 1) * TILE) if canvas.ramp[y, x] == foliage]
        if not bush:
            continue
        top = min(y for y, _ in bush)
        crown = sorted(x for y, x in bush if y == top)
        # Rooted in the crown near its middle, so the frond can arch either
        # way and still end over its own pot.
        root_y = top + 1
        root_x = crown[len(crown) // 2] + rng.choice((-1, 0, 1))
        pot = (slice(py * TILE, (py + 1) * TILE), slice(px * TILE, (px + 1) * TILE))
        in_pot = np.zeros((H, W), bool)
        in_pot[pot] = True
        left_edge, right_edge = px * TILE - FROND_OVERHANG, (px + 1) * TILE - 1 + FROND_OVERHANG
        for ty, tx, (ramp, step) in frond_shape(random.Random(seed * 7919 + cx * 131 + cy), right):
            y, x = root_y + ty, root_x + tx
            if not (0 <= y < H and 0 <= x < W) or not left_edge <= x <= right_edge:
                continue
            # Over the deck or its own bush - never over another fitting.
            if masks["covered"][y, x] and not in_pot[y, x]:
                continue
            canvas.ramp[y, x], canvas.step[y, x] = canvas.index(ramp), step
        # The stem where it enters the bush.
        canvas.ramp[root_y, root_x], canvas.step[root_y, root_x] = foliage, 1


def bank_pools(scene: str, layers: list[str]) -> np.ndarray:
    """Where the bank lights pool: around each same-row run of lit trays."""
    lit = {xy for layer in layers for xy, (_s, ax, ay, _a) in cells(scene, layer).items()
           if (ax, ay) in LIT_TRAYS}
    pool = np.zeros((H, W), bool)
    side, above, below = POOL_REACH
    for cx, cy in lit:
        if (cx - 1, cy) in lit:
            continue
        end = cx
        while (end + 1, cy) in lit:
            end += 1
        pool[max(0, cy * TILE - above):min(H, cy * TILE + below),
             max(0, cx * TILE - side):min(W, (end + 1) * TILE + side)] = True
    return pool


def tray_boxes(canvas: EnvCanvas, scene: str, layers: list[str], atlas: np.ndarray) -> None:
    """Every grow tray's box from its own tile, each part of it on a fixed
    steel step (TRAY_BOX_STEPS by the tile's colour) - the paint under them
    was light grey, the brightest thing in the room - and inside a bank's
    pool its lip RIM_LIFT steps up: the room's highlight tier."""
    steel = canvas.index("steel")
    top = len(canvas.table["steel"]) - 1
    pool = bank_pools(scene, layers)
    kinds = {TRAY_DEAD, PLUG_TRAY} | TRAY_LIVE | TRAY_MAT | LIT_TRAYS
    for layer in layers:
        for (cx, cy), (_s, ax, ay, _a) in cells(scene, layer).items():
            if (ax, ay) not in kinds:
                continue
            tile = tile_pixels(atlas, (ax, ay))
            for ty in range(TRAY_BOX_ROWS[0], TILE):
                for tx in range(TILE):
                    colour = tuple(int(v) for v in tile[ty, tx, :3])
                    if tile[ty, tx, 3] < 128 or colour not in TRAY_BOX_STEPS:
                        continue
                    y, x = cy * TILE + ty, cx * TILE + tx
                    if y >= H or x >= W:
                        continue
                    step = TRAY_BOX_STEPS[colour]
                    if colour == TRAY_LIP and pool[y, x]:
                        step = min(top, step + RIM_LIFT)
                    canvas.ramp[y, x], canvas.step[y, x] = steel, step


TRAY_SHADOW = 2  # rows of darkest deck under a tray's front (growth ring review, F6)


def tray_shadows(canvas: EnvCanvas, scene: str, layers: list[str], masks: dict) -> None:
    """A tray sits on the deck: under every tray's front, TRAY_SHADOW rows of
    the deck (or moss) at its darkest - the runs floated before."""
    kinds = {TRAY_DEAD, PLUG_TRAY} | TRAY_LIVE | TRAY_MAT | LIT_TRAYS
    floor = (masks["floor_cells"] | masks["mats"]) & ~masks["covered"] & ~masks["wall"]
    steel = canvas.index("steel")
    moss = canvas.index("moss") if "moss" in canvas.names else -1
    for layer in layers:
        for (cx, cy), (_s, ax, ay, _a) in cells(scene, layer).items():
            if (ax, ay) not in kinds:
                continue
            for dy in range(TRAY_SHADOW):
                y = (cy + 1) * TILE + dy
                if y >= H:
                    continue
                for x in range(cx * TILE + 1, (cx + 1) * TILE):
                    if not floor[y, x]:
                        continue
                    if canvas.ramp[y, x] == steel:
                        canvas.step[y, x] = min(int(canvas.step[y, x]), 1 if dy == 0 else 2)
                    elif canvas.ramp[y, x] == moss:
                        canvas.step[y, x] = 0


def bank_lips(canvas: EnvCanvas, scene: str, layers: list[str]) -> None:
    """The top edge of a pipe inside a bank's pool, RIM_LIFT steps up."""
    pool = bank_pools(scene, layers)
    steel = canvas.index("steel")
    top = len(canvas.table["steel"]) - 1
    lift = np.zeros((H, W), bool)
    for layer in layers:
        for (cx, cy), (_s, ax, ay, _a) in cells(scene, layer).items():
            if (ax, ay) in PIPES_H:
                lift[cy * TILE + PIPE_TOP_ROW, cx * TILE:(cx + 1) * TILE] = True
    lift &= pool & (canvas.ramp == steel)
    canvas.step[lift] = np.minimum(canvas.step[lift] + RIM_LIFT, top)


# The bay's pipe runs took the paint's highlight at the steel ramp's step 7
# on two rows the length of the wall: the longest bright band in 03 and in
# the key art, over the work (R3-07). Their top step goes one down, room by
# room - the inverse of bank_lips, which lifts the ring's pipes inside a
# bank's pool.
PIPE_RUN_DOWN = {"cargo": 1}
PIPE_TOP_SHARE = 0.1  # the top step is a band, not a flange's stray texel


def dim_pipe_runs(canvas: EnvCanvas, room: str, scene: str, layers: list[str], atlas: np.ndarray) -> None:
    """The steel of every horizontal pipe cell at or above the runs' top
    step - the highest step at least PIPE_TOP_SHARE of the runs' texels
    share - down by PIPE_RUN_DOWN; the tile's own texels only, not the deck
    round it."""
    if room not in PIPE_RUN_DOWN:
        return
    run = np.zeros((H, W), bool)
    for layer in layers:
        for (cx, cy), (_s, ax, ay, _a) in cells(scene, layer).items():
            if (ax, ay) not in PIPES_H or cx * TILE >= W or cy * TILE >= H:
                continue
            opaque = tile_pixels(atlas, (ax, ay))[..., 3] >= 128
            box = (slice(cy * TILE, (cy + 1) * TILE), slice(cx * TILE, (cx + 1) * TILE))
            h, w = run[box].shape
            run[box] |= opaque[:h, :w]
    run &= canvas.ramp == canvas.index("steel")
    if not run.any():
        return
    counts = np.bincount(canvas.step[run], minlength=16)
    top = max(s for s in range(16) if counts[s] >= PIPE_TOP_SHARE * counts.sum())
    high = run & (canvas.step >= top)
    canvas.step[high] = np.maximum(canvas.step[high].astype(np.int32) - PIPE_RUN_DOWN[room], 0).astype(canvas.step.dtype)


def plug_trays(canvas: EnvCanvas, scene: str, layers: list[str], seed: int) -> None:
    """The replant plug trays as dead ground where nothing came up: they
    read as a lit grille, then as more wilted trays (growth ring review)."""
    rng = random.Random(seed)
    warm, steel = canvas.index("warm"), canvas.index("steel")
    trays = sorted({xy for layer in layers for xy, (_s, ax, ay, _a) in cells(scene, layer).items()
                    if (ax, ay) == PLUG_TRAY})
    sx0, sy0, sx1, sy1 = PLUG_SOIL

    def put(x, y, ramp, step):
        if 0 <= x < W and 0 <= y < H:
            canvas.ramp[y, x], canvas.step[y, x] = ramp, step

    for cx, cy in trays:
        x0, y0 = cx * TILE, cy * TILE
        for y in range(y0 + sy0, y0 + sy1):
            for x in range(x0 + sx0, x0 + sx1):
                put(x, y, warm, 0)
        for gy in PLUG_POCKETS[1]:
            for gx in PLUG_POCKETS[0]:
                for dy in range(2):
                    for dx in range(2):
                        put(x0 + gx + dx, y0 + gy + dy, steel, 0)
                put(x0 + gx, y0 + gy + 2, warm, 1)
                put(x0 + gx + 1, y0 + gy + 2, warm, 1)
        # A few cracks in the dry soil, between the pockets.
        for _ in range(rng.randint(*PLUG_CRACKS)):
            x, y = x0 + rng.randint(sx0, sx1 - 1), y0 + rng.randint(sy0, sy1 - 1)
            if canvas.ramp[y, x] == warm and canvas.step[y, x] == 0:
                put(x, y, warm, 2)


def dosing_glow(room: str) -> list[list[int]]:
    """The station's texels that glow, [x, y, r, g, b]: the sight glasses,
    the gauges and the lamp's lens (room_life draws them above the map)."""
    if room not in DOSING_STATION:
        return []
    table = palette.ramps(room)
    glow: list = []
    dosing_station(EnvCanvas(room), room, glow)
    return [[x, y] + list(table[ramp][step]) for x, y, ramp, step in glow]


def dosing_station(canvas: EnvCanvas, room: str, glow: list | None = None) -> None:
    """The dosing station over its footprint (see DOSING_STATION), and the
    terminal's readout. `glow` collects (x, y, ramp, step) of what glows."""
    if room not in DOSING_STATION:
        return
    ox, oy = DOSING_STATION[room]
    size = DOSING_SIZE
    foot = oy + size - 1

    def put(x, y, ramp, step, lit=False):
        step = max(0, min(int(step), len(canvas.table[ramp]) - 1))
        canvas.ramp[y, x], canvas.step[y, x] = canvas.index(ramp), step
        if lit and glow is not None:
            glow.append((x, y, ramp, step))

    def stamp(x0, y0, rows, ink):
        for dy, row in enumerate(rows):
            for dx, ch in enumerate(row):
                if ch != ".":
                    ramp, step, lit = ink.get(ch, ("steel", int(ch) if ch.isdigit() else 0, False))
                    put(x0 + dx, y0 + dy, ramp, step, lit)

    def pipe_h(x0, x1, y, lit=7):
        for x in range(x0, x1):
            put(x, y, "steel", lit)
            put(x, y + 1, "steel", lit - 2)
            put(x, y + 2, "steel", 2)

    def pipe_v(x, y0, y1):
        for y in range(y0, y1):
            put(x, y, "steel", 6)
            put(x + 1, y, "steel", 3)

    def flange(x, y):
        for dx in range(-1, 3):
            put(x + dx, y, "steel", 7)
            put(x + dx, y + 1, "steel", 2)

    rust = {k: ("rust", v, False) for k, v in DOSING_WHEEL_STEPS.items()}
    ochre = {k: ("hazard", v, False) for k, v in DOSING_WHEEL_STEPS.items()}
    # The deck under it.
    for y in range(oy, oy + size):
        for x in range(ox, ox + size):
            put(x, y, "steel", 2)
    # The dose tank against the wall: a cylinder with a specular line at the
    # ramp's top step (R3-07: the station is the plate's work, and in luma
    # its pool sat a point under a lit tray's).
    tx0, tx1 = ox + 1, ox + 13
    shade = [2, 4, 6, 7, 8, 7, 5, 5, 4, 3, 2, 1]
    for y in range(oy + 3, foot - 1):
        for i, x in enumerate(range(tx0, tx1)):
            put(x, y, "steel", shade[i])
    for y in (oy + 6, oy + 17, foot - 4):
        for i, x in enumerate(range(tx0, tx1)):
            put(x, y, "hazard", 3 if 2 <= i <= 5 else 2)
    for row, (a, b, step) in enumerate([(3, 9, 8), (2, 10, 7), (1, 11, 6)]):
        for x in range(tx0 + a, tx0 + b):
            put(x, oy + row, "steel", step)
    for i, x in enumerate(range(tx0 + 1, tx1 - 1)):
        put(x, foot - 1, "steel", 3 if i < 6 else 1)
    # Its sight glass: the dyed dose a little over half way.
    gx, level = tx0 + 7, oy + 14
    for y in range(oy + 8, foot - 5):
        put(gx - 1, y, "steel", 1)
        put(gx + 2, y, "steel", 2)
        if y == level:
            put(gx, y, "hazard", 5, True)
            put(gx + 1, y, "hazard", 5, True)
        elif y > level:
            put(gx, y, "hazard", 4, True)
            put(gx + 1, y, "hazard", 3, True)
        else:
            put(gx, y, "glass", 0)
            put(gx + 1, y, "glass", 1)
    # The return gauge on its face.
    stamp(tx0 + 2, oy + 9, [".ggg.", "g.gng", "gggg.", ".ggg."],
          {"g": ("glass", 5, True), "n": ("steel", 0, False)})
    put(tx0 + 2, oy + 9, "steel", 6)
    put(tx0 + 6, oy + 9, "steel", 6)
    put(tx0 + 2, oy + 12, "steel", 3)
    put(tx0 + 6, oy + 12, "steel", 3)
    # The rack's back plate.
    lx = ox + size - 1
    for y in range(oy + 5, foot - 1):
        for x in range(tx1 + 1, lx):
            put(x, y, "steel", 4 if y == oy + 5 else (3 if (x + y) % 11 else 4))
    for x in range(tx1 + 2, lx, 6):
        put(x, oy + 7, "steel", 5)
        put(x, foot - 3, "steel", 5)
    # The header, its collars unbroken.
    hy = oy + 9
    pipe_h(tx1, ox + size - 2, hy)
    for x in range(tx1 + 3, ox + size - 2, 6):
        for y in range(hy - 1, hy + 4):
            put(x, y, "hazard", 3 if y == hy - 1 else 2)
    # The bypass: tee, spool, flanges, under the rust hand-wheel.
    # Each wheel sits on its spindle, one texel of stem showing under it.
    bx = ox + 15
    stamp(bx - 3, hy - 8, DOSING_WHEEL, rust)
    put(bx, hy - 1, "steel", 4)
    pipe_v(bx, hy + 3, foot - 2)
    flange(bx, hy + 9)
    flange(bx, foot - 3)
    # The injector, its ochre wheel, its sight glass of the dyed feed.
    ix = ox + 20
    stamp(ix - 1, hy - 8, DOSING_WHEEL, ochre)
    put(ix + 2, hy - 1, "steel", 4)
    stamp(ix, hy + 3, ["66666", "67FF6", "6FFF5", "6fff4", "64443", "22222"],
          {"F": ("hazard", 5, True), "f": ("hazard", 4, True)})
    pipe_v(ix + 2, hy + 9, foot - 2)
    flange(ix + 2, foot - 3)
    # The cold return to its capped offtake and gauge.
    ry = foot - 9
    pipe_h(tx1, ox + size - 3, ry, lit=6)
    stamp(ox + size - 4, ry - 2, ["777", "7g7", "555", "222"], {"g": ("glass", 4, True)})
    # The work lamp.
    for y in range(oy, foot):
        put(lx, y, "steel", 5 if y < foot - 1 else 2)
    for x in range(lx - 5, lx):
        put(x, oy, "steel", 6)
    stamp(lx - 6, oy + 1, ["66775", "6EEE5"], {"E": ("hazard", 5, True)})
    # The seam along the deck.
    for x in range(ox, ox + size):
        put(x, foot, "steel", 0)
    # The terminal at Bank A's head: its readout.
    if room in DOSING_TERMINAL:
        tx, ty = DOSING_TERMINAL[room]
        sx, sy = tx * TILE + DOSING_READOUT_AT[0], ty * TILE + DOSING_READOUT_AT[1]
        glass = canvas.index("glass")
        for dy, row in enumerate(DOSING_READOUT):
            for dx, ch in enumerate(row):
                canvas.ramp[sy + dy, sx + dx], canvas.step[sy + dy, sx + dx] = glass, int(ch)


def wear_noise(w: int, h: int, cell: int, rng: random.Random) -> np.ndarray:
    """Smooth 0..1 noise: seeded values on a coarse grid, blended between -
    worn paint goes in patches, not in single texels."""
    grid = np.array([[rng.random() for _ in range(w // cell + 2)]
                     for _ in range(h // cell + 2)])
    fy, fx = np.mgrid[0:h, 0:w] / cell
    iy, ix = fy.astype(int), fx.astype(int)
    ty, tx = fy - iy, fx - ix
    top = grid[iy, ix] * (1 - tx) + grid[iy, ix + 1] * tx
    bottom = grid[iy + 1, ix] * (1 - tx) + grid[iy + 1, ix + 1] * tx
    return top * (1 - ty) + bottom * ty


def floor_stencil(canvas: EnvCanvas, room: str) -> None:
    """The bay's name painted on the deck (R2-04): stencil capitals in the
    calmed hazard paint inside a painted box, worn in patches - thinner
    where the noise is high, gone where it is highest - and never filling a
    plate seam."""
    if room not in FLOOR_STENCIL:
        return
    spec = FLOOR_STENCIL[room]
    rng = random.Random(spec["seed"])
    calm = canvas.index("hazard_calm")
    steel = canvas.index("steel")
    x0, y0 = spec["at"]
    marks = []  # (x, y, step)
    x = x0
    for ch in spec["text"]:
        if ch == " ":
            x += STENCIL_SPACE
            continue
        for gy, row in enumerate(STENCIL_GLYPHS[ch]):
            marks += [(x + gx, y0 + gy, STENCIL_INK) for gx, c in enumerate(row) if c == "#"]
        x += STENCIL_ADVANCE
    left, top = x0 - STENCIL_PAD, y0 - STENCIL_PAD
    right = x - (STENCIL_ADVANCE - 7) - 1 + STENCIL_PAD
    bottom = y0 + 9 + STENCIL_PAD
    for bx in range(left, right + 1):
        marks += [(bx, top, STENCIL_BOX), (bx, bottom, STENCIL_BOX)]
    for by in range(top + 1, bottom):
        marks += [(left, by, STENCIL_BOX), (right, by, STENCIL_BOX)]
    noise = wear_noise(right - left + 1, bottom - top + 1, 3, rng)
    for mx, my, step in marks:
        worn = noise[my - top, mx - left]
        if worn > 0.8:
            continue
        # Paint bridges a seam rather than filling it.
        if canvas.ramp[my, mx] == steel and canvas.step[my, mx] == 0:
            continue
        if worn > 0.58 or rng.random() < 0.05:
            step -= 1
        canvas.ramp[my, mx], canvas.step[my, mx] = calm, step


def vote_out_specks(canvas: EnvCanvas, mask: np.ndarray) -> None:
    """A texel unlike all eight neighbours takes their most common value."""
    code = canvas.code()
    padded = np.pad(code, 1, mode="edge")
    around = np.stack([padded[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
                       for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy])
    lonely = mask & (around != code[None]).all(axis=0)
    for y, x in zip(*np.nonzero(lonely)):
        values, counts = np.unique(around[:, y, x], return_counts=True)
        winner = int(values[counts.argmax()])
        canvas.ramp[y, x], canvas.step[y, x] = winner // 16, winner % 16


def face_geometry(scene: str, room: str) -> tuple[np.ndarray, np.ndarray]:
    """Per world column: the top and bottom (world px) of the north wall's
    face, or -1 where the column has no wall above a walkable row."""
    fw = cells(scene, "FloorAndWalls")
    tops = np.full(W, -1, np.int32)
    bottoms = np.full(W, -1, np.int32)
    tallest = FACE_MAX.get(room, FACE_DEFAULT)
    for cx in range(W // TILE):
        first = None
        for cy in range(H // TILE + 1):
            cell = fw.get((cx, cy))
            if cell is not None and ((cell[1], cell[2]) in FLOOR_PANELS or (cell[1], cell[2]) in FLAT):
                first = cy
                break
        if not first:
            continue
        bottom = first * TILE
        tops[cx * TILE:(cx + 1) * TILE] = bottom - min(tallest, bottom)
        bottoms[cx * TILE:(cx + 1) * TILE] = bottom
    return tops, bottoms


def face_mask(tops: np.ndarray, bottoms: np.ndarray) -> np.ndarray:
    ys = np.arange(H)[:, None]
    return (tops[None, :] >= 0) & (ys >= tops[None, :]) & (ys < bottoms[None, :])


def scene_lamps(scene: str) -> list[float]:
    text = (ROOT / "scenes" / ("%s.tscn" % scene)).read_text(encoding="utf-8")
    found = re.search(r"\nlamps = PackedVector2Array\(([^)]*)\)", text)
    if not found:
        return []
    values = [float(v) for v in found.group(1).split(",") if v.strip()]
    return values[0::2]


COLUMN_LETTERS = "ABC"
LETTERS_3X5 = {
    "A": ["010", "101", "111", "101", "101"],
    "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"],
}
DIGITS_3X5 = {
    "0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "011", "001", "111"],
    "4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
    "6": ["011", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "110"],
}
# One face for every 3x5 label: the column letters (B is what the
# containers' stencil needs) and the digits.
GLYPHS_3X5 = {**LETTERS_3X5, **DIGITS_3X5}


def draw_face(canvas: EnvCanvas, room: str, scene: str, masks: dict, tops, bottoms) -> np.ndarray:
    """The north wall's face in steel steps, its window band and fixtures;
    returns the room's new space mask (the face is wall, not void, except
    where its window band looks out)."""
    face = face_mask(tops, bottoms)
    steel = canvas.index("steel")
    top = np.maximum(tops, 0)[None, :]
    bottom = bottoms[None, :]
    ys = np.arange(H)[:, None]
    xs = np.arange(W)[None, :]
    step = np.full((H, W), FACE_STEP, np.int16)
    step = np.where(ys == top, FACE_STEP + 2, step)
    step = np.where(ys == top + (bottom - top) // 2, FACE_STEP - 1, step)
    body = (ys > top) & (ys < bottom - 3)
    step = np.where(body & (xs % SEAM_EVERY == 0), FACE_STEP - 2, step)
    step = np.where(body & (xs % SEAM_EVERY == 1), FACE_STEP + 1, step)
    for k in (1, 2, 3):
        step = np.where(ys == bottom - 4 + k, FACE_STEP - k, step)
    canvas.ramp[face] = steel
    canvas.step[face] = np.clip(step, 0, 8)[face]
    space = masks["space"] & ~face
    if room in WINDOW_BAND:
        y0, sill = WINDOW_BAND[room]
        full = (bottoms - np.maximum(tops, 0)) >= FACE_MAX.get(room, FACE_DEFAULT)
        band = np.zeros((H, W), bool)
        band[y0:sill, :] = full[None, :]
        band &= face
        space |= band
        canvas.ramp[y0 - 1, full] = steel
        canvas.step[y0 - 1, full] = FACE_STEP + 2
        canvas.ramp[sill, full] = steel
        canvas.step[sill, full] = max(0, FACE_STEP - 3)
        canvas.step[sill + 1, full] = FACE_STEP + 1
    fixtures(canvas, room, scene, tops, bottoms)
    return space


def _window_tiles(scene: str) -> np.ndarray:
    """Texels of WINDOW tiles."""
    mask = np.zeros((H, W), bool)
    for (x, y), (_src, ax, ay, _alt) in cells(scene, "FloorAndWalls").items():
        if (ax, ay) in WINDOW and x * TILE < W and y * TILE < H:
            mask[y * TILE:(y + 1) * TILE, x * TILE:(x + 1) * TILE] = True
    return mask


def pen_groups(scene: str) -> list[tuple[int, int]]:
    """World x ranges of the pens, from the columns their floor tiles fill."""
    columns = sorted({x for (x, _y), (_s, ax, ay, _a) in cells(scene, "FloorAndWalls").items()
                      if (ax, ay) == PEN_FLOOR})
    groups = []
    for x in columns:
        if groups and x == groups[-1][1]:
            groups[-1] = (groups[-1][0], x + 1)
        else:
            groups.append((x, x + 1))
    return [(a * TILE, b * TILE) for a, b in groups]


WALL_N = (5, 0)
FIXTURE_SPACING = 6
FIXTURE_THROW = 38  # room_lighting: where a wall light's pool lands, below it


def wall_fittings(scene: str) -> list[tuple[int, int]]:
    """Where a room without painted lamps hangs its wall lights (world px):
    the same rule as room_lighting._spawn_fixtures - along each run of
    WALL_N cells, sorted, every FIXTURE_SPACING-th cell from the middle of
    the first stride, at the cell's centre and four px down - except over a
    holding cell, whose pool would land on the cell's floor: the cells have
    their own lights (studio review, R2-07)."""
    fw = cells(scene, "FloorAndWalls")
    wall = [(x, y) for (x, y), (_s, ax, ay, _a) in fw.items() if (ax, ay) == WALL_N]
    remaining = set(wall)
    out = []
    while remaining:
        todo = [remaining.pop()]
        run = []
        while todo:
            cx, cy = todo.pop()
            run.append((cx, cy))
            for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                if (nx, ny) in remaining:
                    remaining.remove((nx, ny))
                    todo.append((nx, ny))
        for count, (cx, cy) in enumerate(sorted(run), start=1):
            if (count - 1) % FIXTURE_SPACING == FIXTURE_SPACING // 2:
                x, y = cx * TILE + TILE // 2, cy * TILE + TILE // 2 + 4
                land = fw.get((x // TILE, (y + FIXTURE_THROW) // TILE))
                if land is not None and (land[1], land[2]) == PEN_FLOOR:
                    continue
                out.append((x, y))
    return out


# The lamp's head over the ledge, in steel steps ('.' keeps the wall): a
# cap, a rim lit from above, the shade darkening down to where it meets the
# ledge. The repaint's domes were brown, with a bright dot on top and a red
# band across - over the amber lens under the ledge they read as faces
# peering over the rail (round 3 polish). The lens stays the one warm line.
LAMP_HEAD = [
    "......6666......",
    "....67777776....",
    "...6555555554...",
    "..655555555443..",
    ".64444444444332.",
    "6333333333333221",
]
LAMP_HEAD_CLEAR = (10, 8)  # half-width and height of the painted dome cleared


def lamp_head(canvas: EnvCanvas, lx: int, ledge: int) -> None:
    """Clear the repaint's dome over the ledge back to the wall (each row
    from the wall beside it) and draw LAMP_HEAD on the ledge, centred on lx."""
    steel = canvas.index("steel")
    half, height = LAMP_HEAD_CLEAR
    for y in range(max(0, ledge - height), ledge):
        src = max(0, lx - half - 3)
        for x in range(max(0, lx - half), min(W, lx + half + 1)):
            canvas.ramp[y, x], canvas.step[y, x] = canvas.ramp[y, src], canvas.step[y, src]
    w = len(LAMP_HEAD[0])
    for dy, row in enumerate(LAMP_HEAD):
        y = ledge - len(LAMP_HEAD) + dy
        for dx, ch in enumerate(row):
            x = lx - w // 2 + dx
            if ch != "." and 0 <= x < W and 0 <= y < H:
                canvas.ramp[y, x], canvas.step[y, x] = steel, int(ch)


def fixtures(canvas: EnvCanvas, room: str, scene: str, tops, bottoms) -> None:
    steel = canvas.index("steel")
    accent = canvas.index(palette.ROOM_ACCENT[room])

    def put(x, y, ramp, step):
        if 0 <= x < W and 0 <= y < H:
            canvas.ramp[y, x], canvas.step[y, x] = ramp, step

    if not scene_lamps(scene):
        # A wall light wherever the room's lighting hangs one, so every
        # glow on the wall has its fitting: a lit hood edge, the dark hood,
        # the lens in the room's accent.
        hood = [".5555555.", "511111115", ".4555554."]
        for fx, fy in wall_fittings(scene):
            for dy, row in enumerate(hood):
                for dx, ch in enumerate(row):
                    if ch == ".":
                        continue
                    ramp = accent if dy == 2 else steel
                    put(fx - 4 + dx, fy - 3 + dy, ramp, int(ch))

    if room == "cargo":
        # Lamp housings under the ledge: a dark hood with lit ends, and the
        # amber lens row the lamp's pool falls from.
        for lx in scene_lamps(scene):
            x0 = int(round(lx)) - 4
            t = int(tops[min(W - 1, max(0, int(lx)))])
            if t < 0:
                continue
            lamp_head(canvas, int(round(lx)), t)
            for dx in range(8):
                put(x0 + dx, t + 1, steel, 1)
                put(x0 + dx, t + 2, steel, 5 if dx in (0, 7) else 2)
                put(x0 + dx, t + 3, steel, 1)
                if 1 <= dx <= 6:
                    put(x0 + dx, t + 4, accent, 5 if 2 <= dx <= 5 else 4)
    elif room == "growth":
        # The irrigation manifold: a pipe along the face, clamped every
        # SEAM_EVERY px, with a valve wheel every VALVE_EVERY px and a damp
        # stain running down under each.
        for x in range(W):
            t, b = int(tops[x]), int(bottoms[x])
            if t < 0 or b - t < 12:
                continue
            py = t + (b - t) * 2 // 3 - 1
            clamp = x % SEAM_EVERY in (15, 16)
            put(x, py, steel, 7 if not clamp else 3)
            put(x, py + 1, steel, 5 if not clamp else 2)
            put(x, py + 2, steel, 1)
        wheel = ["..545..", ".5...5.", "5..4..5", "4.424.4", "5..4..5", ".5...5.", "..545.."]
        # Between the wall lights, never under one.
        for vx in range(80, W - 32, VALVE_EVERY):
            t, b = int(tops[vx]), int(bottoms[vx])
            if t < 0 or b - t < 12:
                continue
            cy = t + (b - t) * 2 // 3
            for dy, row in enumerate(wheel):
                for dx, ch in enumerate(row):
                    if ch != ".":
                        put(vx - 3 + dx, cy - 4 + dy, accent, int(ch))
            for dy in range(4, 4 + 3):
                if cy + dy < b - 3:
                    put(vx, cy + dy, accent, 1)
    elif room == "holding":
        # Cell-number plates over each pen: a dark plate with a lit top
        # edge, the number in the room's cold accent.
        # A letter per column of cells: the cells carry the numbers now,
        # running on from the crew's side (R2-07).
        for letter, (x0, x1) in zip(COLUMN_LETTERS, pen_groups(scene)):
            cx = (x0 + x1) // 2
            t = int(tops[min(W - 1, cx)])
            if t < 0:
                continue
            px, py = cx - 5, t + 6
            for dy in range(7):
                for dx in range(11):
                    edge = dy in (0, 6) or dx in (0, 10)
                    put(px + dx, py + dy, steel, 6 if dy == 0 else (2 if edge else 0))
            for dy, row in enumerate(LETTERS_3X5[letter]):
                for dx, bit in enumerate(row):
                    if bit == "1":
                        put(px + 4 + dx, py + 1 + dy, accent, 4)


def frame_viewports(canvas: EnvCanvas, space: np.ndarray, face: np.ndarray) -> None:
    """Every big stretch of open space outside the face reads as a window: a
    lit frame on its top edge (and its left, if it stands upright), a dark
    sill under it (and a dark right edge), two-texel mullions every
    SEAM_EVERY px across its length (a lit texel and a dark one), and no
    more than STARS_PER_BAY stars between two mullions. Small panes in
    window tiles keep their paint."""
    steel = canvas.index("steel")
    void = canvas.index("void")
    for region in _regions(space):
        if len(region) < 64:
            continue
        ys = np.array([y for y, _ in region])
        xs = np.array([x for _, x in region])
        mask = np.zeros((H, W), bool)
        mask[ys, xs] = True
        upright = (ys.max() - ys.min()) > (xs.max() - xs.min())
        edges = [(_shift(mask, 0, -1), FACE_STEP + 2), (_shift(mask, 0, 1), max(0, FACE_STEP - 3))]
        if upright:
            edges += [(_shift(mask, -1, 0), FACE_STEP + 1), (_shift(mask, 1, 0), max(0, FACE_STEP - 2))]
        for ring, step in edges:
            ring = ring & ~mask & ~face
            canvas.ramp[ring] = steel
            canvas.step[ring] = step
        along = (np.arange(H)[:, None] if upright else np.arange(W)[None, :]) % SEAM_EVERY
        bars = mask & (along < 2)
        canvas.ramp[bars] = steel
        canvas.step[bars & (along == 0)] = FACE_STEP + 1
        canvas.step[bars & (along == 1)] = max(0, FACE_STEP - 1)
        glass = mask & ~bars
        for bay in _regions(glass):
            lit = [(y, x) for y, x in bay if canvas.ramp[y, x] == void and canvas.step[y, x] >= 3]
            for y, x in lit[STARS_PER_BAY:]:
                canvas.step[y, x] = 1


def gallery(canvas: EnvCanvas, room: str, space: np.ndarray) -> np.ndarray:
    """The crowd's window in the band: a dim warm gallery behind the glass -
    its back wall darker above, a lit rail, the deck lighter below - and no
    stars. The glass, mullions and sill over the figures are GalleryPane's."""
    if room not in GALLERY:
        return space
    x0, x1 = GALLERY[room]
    y0, sill = WINDOW_BAND[room]
    warm = canvas.index("warm")
    box = (slice(y0, sill), slice(x0, x1))
    canvas.ramp[box] = warm
    canvas.step[box] = 0
    rail = y0 + (sill - y0) * 2 // 3
    canvas.step[rail, x0:x1] = 2
    canvas.step[rail + 1:sill, x0:x1] = 1
    out = space.copy()
    out[y0:sill, x0:x1] = False
    return out


def gallery_pane(canvas: EnvCanvas, room: str) -> Image.Image:
    """The glass in front of the gallery crowd, drawn over the figures at
    one texel per world pixel: a faint cool tint, two 45-degree sheen
    streaks, the band's mullions, and the sill and its lit lip, opaque,
    covering the figures' cut waists. Placed at (x0, band top) in the
    scene (GalleryPane, z above the crowd)."""
    x0, x1 = GALLERY[room]
    y0, sill = WINDOW_BAND[room]
    steel = canvas.table["steel"]
    w, h = x1 - x0, sill + 2 - y0
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(sill - y0):
        for x in range(w):
            px[x, y] = steel[6] + (40,)
    for offset in (14, 18):
        for y in range(sill - y0):
            x = offset + (sill - y0 - 1 - y)
            if 0 <= x < w:
                px[x, y] = steel[FACE_STEP + 4] + (104,)
    open_x0, open_x1 = GALLERY_OPEN.get(room, (0, 0))
    for x in range(w):
        along = (x0 + x) % SEAM_EVERY
        if along < 2 and not open_x0 <= x0 + x < open_x1:
            for y in range(sill - y0):
                px[x, y] = steel[FACE_STEP + 1 if along == 0 else max(0, FACE_STEP - 1)] + (255,)
        px[x, sill - y0] = steel[max(0, FACE_STEP - 3)] + (255,)
        px[x, sill - y0 + 1] = steel[FACE_STEP + 1] + (255,)
    return img


def gantry_sprites(room: str, canvas: EnvCanvas):
    """The bay's gantry crane at one texel per world pixel: a lattice beam
    spanning the belt north to south, an end truck at each end, a
    hazard-striped trolley over the containers and its hook on a cable; and
    its shadow, the same shape in a flat dark, for the deck. Returns (sprite,
    shadow, top-left in world px)."""
    g = GANTRY[room]
    steel = canvas.table["steel"]
    # The trolley's stripes in the calmed hazard paint, like every stripe on
    # the deck (R2-04): the bay has one hazard hue.
    hazard = canvas.table["hazard_calm"]
    w, h = 28, g["bottom"] - g["top"] + 20
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx = w // 2

    def put(x, y, rgb):
        if 0 <= x < w and 0 <= y < h:
            px[x, y] = tuple(rgb) + (255,)

    # The beam: two chords and a lattice between them.
    top, bottom = 4, h - 6
    for y in range(top, bottom):
        put(cx - 4, y, steel[7])
        put(cx + 3, y, steel[1])
        for x in range(cx - 3, cx + 3):
            put(x, y, steel[3])
        k = (y - top) % 8
        put(cx - 3 + min(k, 5), y, steel[5])
        put(cx + 2 - min(k, 5), y, steel[2])
    # End trucks.
    for yy in (0, h - 8):
        for y in range(yy, yy + 6):
            for x in range(cx - 10, cx + 10):
                edge_lit = y == yy or x == cx - 10
                edge_dark = y == yy + 5 or x == cx + 9
                put(x, y, steel[6] if edge_lit else (steel[1] if edge_dark else steel[4]))
        for x in (cx - 8, cx + 7):
            put(x, yy + 5, steel[0])
    # The trolley, striped, over the containers.
    ty = g["trolley"] - g["top"]
    for y in range(ty, ty + 12):
        for x in range(cx - 7, cx + 7):
            stripe = hazard[3] if (x + y) % 4 < 2 else steel[1]
            edge_lit = y == ty or x == cx - 7
            edge_dark = y == ty + 11 or x == cx + 6
            put(x, y, steel[6] if edge_lit else (steel[1] if edge_dark else stripe))
    # The hook on its cable, hanging toward the viewer.
    for y in range(ty + 12, ty + 19):
        put(cx, y, steel[7])
    for x, y in ((cx - 1, ty + 19), (cx, ty + 20), (cx + 1, ty + 19), (cx + 1, ty + 18)):
        put(x, y, hazard[4])
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    alpha = img.getchannel("A").point(lambda a: 80 if a else 0)
    shadow.paste(Image.new("RGBA", (w, h), (6, 7, 12, 255)), (0, 0), alpha)
    return img, shadow, (g["x"] - cx, g["top"] - 4)


def nutrient_tank(canvas: EnvCanvas, room: str) -> None:
    """The growth ring's tank: a drum on the north wall over the end of the
    dosed line - three tones round it, rings, a lid, a sight gauge with its
    green level, and an outlet down into the line."""
    if room not in TANK:
        return
    x0, y0, x1, y1 = TANK[room]["box"]
    steel = canvas.index("steel")
    green = canvas.index("foliage")
    width = x1 - x0
    for y in range(y0, y1):
        for x in range(x0, x1):
            u = (x - x0) / max(1, width - 1)
            tone = 6 if u < 0.2 else (5 if u < 0.45 else (4 if u < 0.75 else 2))
            if (y - y0) % 10 == 0:
                tone -= 2
            canvas.ramp[y, x], canvas.step[y, x] = steel, max(0, tone)
    for x in range(x0 + 1, x1 - 1):
        canvas.ramp[y0 - 1, x], canvas.step[y0 - 1, x] = steel, 7
        canvas.ramp[y1, x], canvas.step[y1, x] = steel, 0
    gx = x0 + width * 2 // 3
    for y in range(y0 + 4, y1 - 4):
        canvas.ramp[y, gx], canvas.step[y, gx] = steel, 1
        canvas.ramp[y, gx + 1], canvas.step[y, gx + 1] = (green, 4) if y > y0 + (y1 - y0) // 3 else (steel, 1)
    # The lid's corners are rounded off.
    for x in (x0, x1 - 1):
        canvas.ramp[y0, x], canvas.step[y0, x] = steel, 1
    # The outlet: a collar under the drum and a short neck into the line.
    cx = (x0 + x1) // 2
    for y in range(y1 + 1, y1 + 4):
        for x in range(cx - 2, cx + 2):
            canvas.ramp[y, x], canvas.step[y, x] = steel, (6 if x == cx - 2 else (2 if x == cx + 1 else 4))
    for x in range(cx - 3, cx + 3):
        canvas.ramp[y1 + 1, x], canvas.step[y1 + 1, x] = steel, 5


def cctv_wall(canvas: EnvCanvas, room: str, tops) -> None:
    """The holding row's watch wall: a row of small screens on the north
    face - each a dark bezel round a dim cyan picture of a pen - over a
    built-in handler's ledge at the face's foot."""
    if room not in CCTV_WALL:
        return
    steel = canvas.index("steel")
    glass = canvas.index("glass")
    x0, x1 = CCTV_WALL[room]["x0"], CCTV_WALL[room]["x1"]
    t = int(tops[x0])
    if t < 0:
        return
    for sx in range(x0, x1 - 14, 34):
        for y in range(t + 5, t + 14):
            for x in range(sx, sx + 14):
                bezel = y in (t + 5, t + 13) or x in (sx, sx + 13)
                canvas.ramp[y, x] = steel if bezel else glass
                canvas.step[y, x] = (6 if y == t + 5 else 1) if bezel else (1 if (x + y) % 3 else 2)
        for x in range(sx + 3, sx + 11):
            canvas.ramp[t + 9, x], canvas.step[t + 9, x] = glass, 3
    # The ledge, the wall lights tucked under it.
    for x in range(x0 - 4, x1 + 4):
        canvas.ramp[t + 15, x], canvas.step[t + 15, x] = steel, 7
        canvas.ramp[t + 16, x], canvas.step[t + 16, x] = steel, 4


def band_mullions(canvas: EnvCanvas, room: str, tops, bottoms) -> None:
    """The window band's mullions - two texels every SEAM_EVERY px, a lit one
    and a dark one - and no more than STARS_PER_BAY stars in a bay."""
    if room not in WINDOW_BAND:
        return
    y0, sill = WINDOW_BAND[room]
    steel = canvas.index("steel")
    void = canvas.index("void")
    full = (bottoms - np.maximum(tops, 0)) >= FACE_MAX.get(room, FACE_DEFAULT)
    band = np.zeros((H, W), bool)
    band[y0:sill, :] = full[None, :]
    along = np.arange(W)[None, :] % SEAM_EVERY
    bars = band & (along < 2)
    canvas.ramp[bars] = steel
    canvas.step[bars & (along == 0)] = FACE_STEP + 1
    canvas.step[bars & (along == 1)] = max(0, FACE_STEP - 1)
    glass = band & ~bars & (canvas.ramp == void)
    for bay in _regions(glass):
        lit = [(y, x) for y, x in bay if canvas.step[y, x] >= 3]
        for y, x in lit[STARS_PER_BAY:]:
            canvas.step[y, x] = 1


def deep_space(canvas: EnvCanvas, space: np.ndarray, seed: int) -> None:
    """Flat dark navy - through a window no taller than a hand, a dithered
    fall-off only read as mesh - and sparse single-texel stars of three
    brightnesses."""
    void = canvas.index("void")
    canvas.ramp[space] = void
    canvas.step[space] = 1
    rng = np.random.RandomState(seed)
    count = int(W * H * STAR_DENSITY)
    xs, sy = rng.randint(0, W, count), rng.randint(0, H, count)
    level = rng.choice(STAR_STEPS[0], count, p=STAR_STEPS[1])
    for x, y, lv in zip(xs, sy, level):
        if space[y, x]:
            canvas.step[y, x] = lv


# ---------------------------------------------------------------------------

def build_room(room: str, scene: str, layers: list[str], raw: Path, atlas: np.ndarray, seed: int):
    rgb = per_cell_median(patched_master(raw))
    masks = room_masks(scene, layers, atlas)
    emissive = emissive_mask(rgb, masks["luminous"]) & ~masks["space"]
    lab = palette.to_oklab(rgb)
    field = (masks["steel_floor"] | masks["wall"]) & ~masks["covered"] & ~emissive
    lab = de_light(lab, field, emissive)
    lab = pull_hues(lab, room, emissive)
    canvas = EnvCanvas(room)
    canvas.lock(lab, emissive)
    lay_plates(canvas, lab, masks, seed)
    grow_fronds(canvas, scene, layers, atlas, masks, seed + 7)
    tray_boxes(canvas, scene, layers, atlas)
    dress_trays(canvas, scene, layers, atlas, seed + 3)
    pipe_ends(canvas, scene, layers, seed + 4)
    lay_pen_mats(canvas, scene, masks, seed + 1)
    dress_pens(canvas, scene, seed + 5)
    muster_plates(canvas, scene, layers)
    grow_moss(canvas, room, masks, seed + 2)
    stamp_stripes(canvas, masks, atlas)
    footprints = prop_footprints(scene, layers, atlas)
    quiet_cells(canvas, room, emissive)
    lift_blockers(canvas, room, footprints)
    extrude_faces(canvas, footprints)
    contact_shadow(canvas, masks)
    plug_trays(canvas, scene, layers, seed + 6)
    tray_shadows(canvas, scene, layers, masks)
    bank_lips(canvas, scene, layers)
    dim_pipe_runs(canvas, room, scene, layers, atlas)
    calm_hazard(canvas, frame_rects(scene), emissive, masks)
    # After the stripes are calmed: the case's stripe is laid over them.
    case_dressing(canvas, room, scene, layers, masks)
    # Its wheels, collars and dose are hazard paint on purpose, the room's
    # warm accent on the duty.
    dosing_station(canvas, room)
    gate_glass(canvas, room)
    floor_stencil(canvas, room)
    vote_out_specks(canvas, masks["wall"] & ~emissive)
    tops, bottoms = face_geometry(scene, room)
    face = face_mask(tops, bottoms)
    masks["space"] = draw_face(canvas, room, scene, masks, tops, bottoms)
    nutrient_tank(canvas, room)
    cctv_wall(canvas, room, tops)
    masks["space"] = gallery(canvas, room, masks["space"])
    deep_space(canvas, masks["space"], seed + 100)
    band_mullions(canvas, room, tops, bottoms)
    frame_viewports(canvas, masks["space"] & ~face, face)
    pen_plates(canvas, scene, seed + 5)
    return canvas, lab, masks


def check(img: np.ndarray, name: str) -> None:
    colours = len(np.unique(img.reshape(-1, 3), axis=0))
    blocks = img.reshape(H, OUT_SCALE, W, OUT_SCALE, 3)
    uniform = (blocks == blocks[:, :1, :, :1]).all(axis=(1, 3, 4)).mean()
    print("  %s: %d colours, %.1f%% uniform 2x2 blocks" % (name, colours, uniform * 100))
    assert colours <= MAX_COLOURS, (name, colours)
    assert uniform == 1.0, (name, uniform)


def fit(lab: np.ndarray, room: str) -> None:
    """Print ramps fitted to the de-lit paint: per hue family, the family's
    lightness quantiles and the median colour at each."""
    L, C, Hh = palette.lch(lab.reshape(-1, 3))
    a, b = lab.reshape(-1, 3)[:, 1], lab.reshape(-1, 3)[:, 2]
    families = {
        "steel": (C < 0.02) | ((C < 0.05) & (Hh >= 180) & (Hh < 330)),
        "warm": (C >= 0.02) & (C < 0.07) & (Hh >= 30) & (Hh < 120),
        "hazard": (C >= 0.07) & (Hh >= 40) & (Hh < 110),
        "foliage": (C >= 0.04) & (Hh >= 110) & (Hh < 178),
        "glass": (C >= 0.05) & (Hh >= 178) & (Hh < 245),
        "rust": (C >= 0.06) & ((Hh < 40) | (Hh >= 330)),
    }
    print("fit %s" % room)
    for name, m in families.items():
        if m.sum() < 50:
            continue
        qs = [1, 6, 18, 38, 60, 80, 92, 98.5] if name == "steel" else [4, 20, 40, 60, 80, 96]
        steps = []
        for lv in np.percentile(L[m], qs):
            near = m & (np.abs(L - lv) < 0.03)
            rgb = palette.from_oklab(np.array([lv, np.median(a[near]), np.median(b[near])]))
            steps.append(tuple(int(round(v)) for v in rgb))
        print("  %-8s %5.1f%% %s" % (name, m.mean() * 100, steps))


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    raw_dir = Path(args[0]) if args else MASTERS
    OUT.mkdir(parents=True, exist_ok=True)
    atlas = np.asarray(Image.open(ATLAS).convert("RGBA"))
    for index, (room, (scene, layers)) in enumerate(ROOMS.items()):
        raw = raw_dir / ("%s_backdrop_master.png" % room)
        if not raw.exists():
            print("missing %s" % raw)
            return 1
        canvas, lab, _masks = build_room(room, scene, layers, raw, atlas, seed=7 + index)
        if "--fit" in sys.argv:
            fit(lab, room)
            continue
        img = np.kron(canvas.rgb(), np.ones((OUT_SCALE, OUT_SCALE, 1), np.uint8))
        check(img, room)
        out = OUT / ("%s_backdrop.png" % room)
        Image.fromarray(img).save(out)
        print("wrote %s" % out)
        if room in GALLERY:
            gallery_pane(canvas, room).save(PANE_OUT)
            print("wrote %s" % PANE_OUT)
        if room in GANTRY:
            gantry, shadow, corner = gantry_sprites(room, canvas)
            gantry.save(GANTRY_OUT)
            shadow.save(GANTRY_SHADOW_OUT)
            print("wrote %s at %s" % (GANTRY_OUT, corner))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
