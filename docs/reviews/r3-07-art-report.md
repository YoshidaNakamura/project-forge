# R3-07, the "land now" half: prop repaints and the luma measure

Round 3 review item R3-07, split as its SHARPER FIX asked. This is the
paint and the measurement. The night lift (ambients, shadow_lift, MAP_GAIN,
the hero-light multipliers, the bay's LAMP_THROW / LAMP_ENERGY) is untouched
and waits on the founder's before/after decision; the pairs for it are under
`build/golden/r3/pairs/` (build/ is ignored; re-make them with the steps at
the end).

## What changed

Paint only in `tools/build_backdrops.py` - no tile, collision, anchor or
frame_rect moved:

- `muster_plates()`: every MUSTER_PLATE cell (1, 3) is repainted from a
  16x16 stamp with one round lens in a framed plate, the room's steel. The
  ten plates (a 3x2 block and a row of four) read as a grid of two-eyed
  faces before.
- The pen path: a 5-7 texel band (half-width 2.5-3.5, wandering with coarse
  value noise) a step up from the mat, its outer 1.5 texels broken by finer
  noise, the grooves gone under it and scuffed to the mat's step where the
  edge breaks. It was a 2.4-px streak cut by noise - a crack.
- `_bedding`: a 12x8 rectangular quilted pad, lit top and left edges, a dark
  bottom and right, a dashed stitch line inside the edges, a sheen on each
  puff, no dark centre. It was a soft oval with a warm 2 hollow - a bread roll.
- `_nest`: a warm 3 heap with a 5x3 hollow one step down and no deeper, straw
  strands (warm 4 toward the light, warm 2 only where the heap shades itself)
  radiating from the hollow's rim to the ragged edge, strands dragged out on
  the mat. It was a heap round a dish half its width - a burnt hole.
- `DOSING_WHEEL`: a 7x7 hand-wheel (rim lit on top, darkening to its foot,
  four spokes, a darker hub), each on one texel of spindle. The 7x5 rosette
  with the brightest texel at its hub read as a flower. The dose tank gets a
  specular line at the ramp's top step (see the ring plate below).
- `calm_hazard`: an upright stripe run (HAZ_V) that touches no caster frames
  nothing and takes the near step (two more down) whatever its distance from
  a fitting. The bay's free-standing post at cells (20, 13-14) goes from
  hazard_calm 4 to 2. The rule also caught the growth ring's post at
  (20, 10-11), which stood two-toned (its top cell already at 2 from a
  frame, its foot at 4); it is 2 throughout now.
- `dim_pipe_runs()`: in the bay (PIPE_RUN_DOWN), every horizontal pipe
  texel at or above the run's top step (the highest step that at least 10%
  of the run shares - step 7, the two-row highlight) goes one step down.
  The inverse of `bank_lips`.

`scripts/presentation/room_lighting.gd`: the muster light is cold
(0.62, 0.72, 0.91) at energy 0.15 (was COST's exact amber at 0.32).
`tests/test_pen_lights.gd` holds it there: energy <= 0.15, hue at least
30 degrees from UiPalette.COST's (it is 183 degrees off), blue over red.

`tools/art_metrics.py`: `capture_report` and `plate_report` measure Rec.709
luma (`_luma`) instead of max(R, G, B). Luma targets: median 28-38, p99
>= 170, corners <= 14. New per-shot checks: deck separation (the three
commonest luma values in 12's unlit deck window (400, 470, 520, 560) at
least 4 apart), cast floor (Mara's median in 12 at least 8 over the deck
beside her, (830, 385, 900, 430)) and brightness order (the pipe run's mean
luma at most 0.6x the subject pool's, the brightest 40x40 cell inside the
subject's box, in 03 and key_cargo). All luma checks print PASS/WARN and
never exit nonzero this round. Enforced as before: the backdrops (<= 64
colours, 100% uniform 2x2, the moss checks) and the plates' subject being
the brightest 40x40 cell. Note: the old max-channel plate targets were
already red on the main tree's store (p99 164/166 < 200, corners 21/23 >
20), so the subject check is the only plate check that was green and
enforced; it stays enforced.

## Measured (Rec.709 luma, HUD masked on gameplay shots)

Before = the main tree's `build/screenshots` and `build/golden/store`
(2026-09-28); after = this tree's re-shoot.

| shot | median | p99 | corners | notes |
|---|---|---|---|---|
| 03_cargo_bay | 23.2 -> 23.1 | 134.2 -> 132.5 | 14.1 -> 14.1 | pipe run mean 91.9 -> 87.8, subject pool 127.2 -> 127.2 at (380, 260): **0.72x -> 0.69x** (target <= 0.60x, WARN) |
| 06_growth_ring | 22.7 -> 22.8 | 215.2 -> 216.1 | 10.7 -> 10.7 | |
| 07_holding_row | 19.7 -> 18.9 | 134.7 -> 128.0 | 13.8 -> 13.8 | the amber muster glow was a highlight source |
| 12_room_cargo_whole | 17.2 -> 17.2 | 109.8 -> 109.9 | 8.2 -> 8.2 | deck separation [8, 10, 11], 1 apart (WARN); Mara 20.5 -> 20.8 vs deck 17.1, +3.7 (WARN, needs +8) |
| 13_room_growth_whole | 23.0 -> 23.0 | 186.0 -> 187.7 | 13.3 -> 13.3 | |
| 14_room_holding_whole | 18.5 -> 17.7 | 96.6 -> 94.6 | 14.7 -> 14.7 | |
| key_cargo | 37.2 -> 37.2 | 178.1 -> 175.2 | 18.1 -> 18.1 | pipe run 93.8 -> 90.1, subject pool 163.2 at (820, 600): **0.57x -> 0.55x** (PASS) |

Plates (`art_metrics.py plates build/golden/r3`, exit 0):

| plate | median | p99 | corners | brightest 40x40 cell |
|---|---|---|---|---|
| 08_plate_bay | 27.7 | 136.7 | 9.1 | 132 at (220, 400), on the SEAL console - OK |
| 09_plate_ring | 23.5 | 185.6 | 13.4 | 131 at (140, 280), on the dosing station - OK |
| plate_holding | 23.3 | 125.7 | 11.9 | 155 at (660, 460), in DV-4's cell - OK |

The ring plate is the one that moved: measured in luma, the main tree's
plate had a lit tray of the lower bank (127 at (260, 460)) a point over the
station's pool (124 at (140, 280)) - the max-channel measure had favoured
the station's amber. The new wheels took the station to 126; the tank's
specular line (one column of the cylinder's shade at step 8, the next at 7)
takes it to 131. That is a paint change to the work itself, recorded here
so it is not mistaken for a light change.

Backdrops (`art_metrics.py backdrops`, exit 0): cargo 39 colours, growth
48, holding 38, all 100% uniform 2x2; growth root mat cover 44/46/46%,
straight edges 0, repeat 0.00, green on mat 0, moss/front luma 40/47, twin
trays 0.

Grid: share of screen blocks one colour, HUD plates left out, best of the
grid's four offsets. 4x4 (one world px at the follow zoom): 03 86.2 -> 86.2%,
06 85.6 -> 85.5%, 07 89.5 -> 89.4%. 2x2: 95.3 -> 95.3%, 94.8 -> 94.8%,
96.6 -> 96.6%. The acceptance's "95% of the 4-px grid" is not met by the
before images either under this measure: the hero layer (the 2-texel cast,
signs, icons, glints, the bracket) is off the 4-px grid by design (CONTEXT
6d, two densities). The re-shoot is on the same grid as before to 0.1%.

## What the eye says (4x crops, `build/scratch/crop.py`)

- Muster plates (07, plate_holding): six framed plates, one pale square lens
  each under a faint cold pool - floor markers. No faces.
- Path: a lighter band about six texels wide from the gate toward the trough,
  edges broken, no grooves under it - a worn track, not a crack. Its edges are
  still stepped in 4-px runs at the follow zoom; a soft band is as soft as one
  ramp step allows.
- Pad: a rectangular grey-tan pad, lit top edge, a dashed border - a stitched
  mat. Not a bread roll. Under the cold pen light the warm ramp reads grey.
- Nest: at 4x a straw heap with lit strands up-left and a small pressed
  centre. At game scale it is a dark heap in the cell's back corner: DV-4's
  pool lands on the floor's middle, not the corner. No longer a burnt hole,
  but it does not read as straw from a distance - a note for the lighting pass.
- Wheels: a rust and an ochre hand-wheel, rim, four spokes, dark hub, on
  their spindles over the header. Wheels.
- Post (03): the free-standing stripe is a dull post in the dark; the SEAL
  console keeps the frame's light.
- Pipe run (03, key art): the two-row highlight is a step lower; the run still
  reads as a pipe with clamps and is still the longest bright band in 03's
  upper frame, because the gallery lamps' pools land on it (LAMP_THROW 42).

## Open, for the founder's lighting round

- 03's pipe run is at 0.69x of the subject pool, not 0.60x. Paint took it
  from 0.72x; the rest is the lamps' pools on the pipe. The review's lever
  is LAMP_THROW per room (56 in cargo) or cargo's LAMP_ENERGY 0.9 -> 0.5 -
  lighting, not landed here.
- The luma targets (medians 23 / 23 / 19 against 28-38; 12's deck at
  8/10/11, one apart; Mara +3.7 over the deck against +8) are WARN and stay
  so until the night lift. The suggested first levers (the SHARPER FIX):
  respace ROOM_STEEL's four darkest steps, shadow_lift only below the
  ambient, Mara's key light 0.1 -> ~0.3.

## Pairs

`build/golden/r3/pairs/<name>_pair.png` (before | after, labelled), with the
singles beside them as `<name>_before.png` / `<name>_after.png`, for
03_cargo_bay, 06_growth_ring, 07_holding_row, 12_room_cargo_whole,
13_room_growth_whole, 14_room_holding_whole, 08_plate_bay, 09_plate_ring,
plate_holding and key_cargo. The "before" images are the main tree's
`build/screenshots` and `build/golden/store` of 2026-09-28.

To remake: `build_backdrops.py`, then - in a checkout with no editor open -
`godot --headless --path . --import` (the import cache does not refresh
under `--script`; a re-shoot without it shows the old textures, which cost
one round here), then `capture_screenshots.gd` and
`capture_golden.gd -- r3 store`, then `art_metrics.py captures ...` and
`art_metrics.py plates build/golden/r3`.

## Gates run

- `build_backdrops.py`: three rooms, <= 64 colours, 100% uniform 2x2.
- `art_metrics.py backdrops`: OK, exit 0. `art_metrics.py plates build/golden/r3`: all three subjects OK, exit 0.
- `tests/run_tests.gd` (headless, full suite): TESTS PASSED, twice - after
  the script and test changes, and again on the final art.

# R3-03

Chapter 1's case, drawn: the FIX PLAN as the SHARPER FIX amended it. Paint
only - no tile, collision, anchor or frame_rect moved; `git diff --stat`
lists the four art files and the four tools, nothing else (life.json came
out byte-identical: six lamps, as test_room_life holds).

## What changed

`tools/build_signs_hd.py`, `build_surveillance()`: the lit BIO-6 box is
gone. Cradle 2-4 is a one-texel outline in the lane colour round nothing,
its tag `2-4` in ink where the name was, a bright three-texel tick swung out
from each corner for the open clamps; the shut lane lock is a bright
two-texel bar across the picture's west edge (lane 2 runs west), `L2`
moved three texels right of it; Mara keeps her place past BOUND and gets a
3x2 hand cart beside her (a lit rail, a lane-colour body, two wheel dots).
CAM 04 / BOUND / STILL 23:14:02, the 64x48, the palette and the scanlines
on picture rows only are as they were; the docstring says what it shows
and why. The signs atlas did not move (same regions; sync_scenes wrote no
scene).

`tools/build_backdrops.py`: `case_dressing()` after `calm_hazard()`, in the
bay only, from the CASE_* constants beside it, with `case_geometry()` as
the one source art_metrics measures against:

- (a) the seal stripe: one run of hazard 3 on rows 107-108, x 48-159, over
  the lower ends of C-17's chevrons, corner to corner of the stripe row;
  the console stands on it (its covered texels are skipped).
- (b) cradle 2-4 on belt cell (17, 11) - lane 2, row 11, beside lane 2's one
  held container - a steel 6 frame the size of a container's body
  (x 274-285, y 178-189) round a steel 2 bed with the two steel 4 rails the
  container sat on, and a steel 7 tick swung out from each corner over the
  rail's dark rows. (The first ticks sat mid-height beside the lane's lit
  edge and vanished; the corners match the still.)
- (c) the transfer lock across lane 2's west-end cell (4, 11): a steel 6
  frame, two steel 3 leaves on a dark seam, a hazard_calm 4 lock bar with
  steel 7 bolts across both, knuckles on the frame; the RAIL_V end post
  under it is the lock's foot.
- (d) the melt line: rust 1 on deck row 193, dead straight from under the
  cradle's middle (x 279) west to the post at the hatch's foot (x 80), a
  void 1 scorch texel under it. Row 193 is the first below the rail's foot
  and lip and the only straight deck row from any cradle east of cells 6-7
  to the belt's end: those cells' planters begin at row 193 and their
  fronds hang over rows 192-199, so the line passes behind two ferns (8 of
  its 200 texels), painting no foliage texel.
- (e) seven pairs of 2x3 boot prints, in along the line from the cage side
  (east) on the deck south of it (x 291-318, rows 195-198), the stop pair on
  the rail's foot at the cradle north of it (rows 190-192), and three pairs
  back out toward the aisle (down to row 206). A pair shares one step,
  PRINT_LIFT (2) over the brightest deck under it and never above PRINT_TOP
  (5): one step over the plates (steel 3 to 4) is six points of luma on this
  blue steel and vanished at the follow zoom; two is the lips' and bolts'
  step, the deck's lit step. The line and the prints stay at or below it.
- (f) the boundary: hazard_calm 4, two texels wide at x 340-341, from the
  belt's shadow (193) to the plate seam at 255, east of the free-standing
  post and 50 px west of Mara's frame; it bridges the seams.
- (g) all six BIO-6 faces (five on lane 1, one on lane 2; the gantry hides
  the middle one in the key art, hence the review's "four") cleared to the
  body's steel 8, a steel 1 `B6` stencil (3x5, rows 4-8 of the cell), a 2x3
  rust 3 HOLD tag; room_life's lamp keeps its corner. `plate_digits` now
  takes a string as well as a cell number and reads GLYPHS_3X5, the column
  letters (the 3x5 B was already there for the bank columns) and the digits.

`tools/build_life.py`: `belt_strip()` holds the cradle and hatch cells with
the containers; belt.png rebuilt, no slat crawls through either (checked
on the running belt, below).

`tools/art_metrics.py`, `backdrops`: a `cargo case` line, enforced (exit 1):
the melt line (every rust-1 texel within three rows of row 193 is on it, it
spans hatch to cradle, longest unbroken run >= 40); the prints (2x3 blocks
of one steel step with at least 60% of their four-connected steel ring
below them, paired into stances 3-6 texels apart sideways and at most a row
apart, each print in one pair; >= 5 pairs with a texel within 4 of the
line); ochre (OKLab C >= 0.07 at hue 40-110) on the six faces; and the band
unbroken where the console does not stand.

## Measured

- surveillance.png: 0 texels of the old fill (84, 98, 116) inside the
  picture rect (11..33, 8..16) - 0 anywhere in the 64x48 (the vignette pass
  moves Mara's body off the exact value). `_test_sign_regions` green in the
  suite.
- `art_metrics.py backdrops` (exit 0): cargo 40 colours (was 39), growth 48,
  holding 38, all 100% uniform 2x2; growth moss as before. cargo case: melt
  line straight, run 158 (>= 40), span x 80-279 on row 193, 8 texels behind
  fronds; prints 14 in 7 pairs, 5 near (>= 5), top step 5; ochre on 6
  faces 0; band missing 0 - OK. (The detector finds exactly the 14 prints
  painted, no false print on the deck round them.)
- `build_backdrops.check()`: 40/48/38 colours, 100% uniform 2x2.
- `tests/run_tests.gd` (headless, full suite): TESTS PASSED, on the final
  art (test_room_reachability, test_art_assets incl. _test_sign_regions,
  test_room_life among them).
- `capture_golden.gd -- r3b store`: key_cargo frames agree with the first on
  99.06 / 99.16 / 98.88% of their overlap. `build_title_art.py` (from that
  key_cargo): 98.74% of 4x4 blocks one colour (>= 98%), wrote
  title_backdrop_key.png.
- `art_metrics.py plates build/golden/r3b` (exit 0): 08_plate_bay median
  27.7, p99 140.2 (was 136.7), corners 9.7 (was 9.1), brightest 132 at
  (220, 400) on the SEAL console - OK; 09_plate_ring 131 at (140, 280) OK;
  plate_holding 155 at (660, 460) OK - both unchanged.
- `art_metrics.py captures` (Rec.709 luma, HUD masked; before = the R3-07
  re-shoot): 03_cargo_bay median 23.1 -> 23.2, p99 132.5 -> 139.4 (the seal
  band), corners 14.1 -> 14.2, pipe run 87.8 / pool 126.8 = 0.69x (WARN, as
  before); 10_mara_alarm median 18.1, p99 174.3, corners 13.9;
  key_cargo median 37.2 -> 37.3, p99 175.2 -> 175.4, corners 18.1 -> 18.3,
  pool 163.2 -> 154.9 at (820, 600): the faces' ochre and glyph clutter were
  part of the pool's brightness, the clean faces' dark stencil takes eight
  points - pipe/pool 0.55x -> 0.58x, still PASS; 12_room_cargo_whole
  unchanged (17.2 / 111.8 / 8.2).

## What the eye says (4x-8x crops, `build/scratch/crop.py`, in-game with the belt running)

- 10_mara_alarm, monitor at 4x: CAM 04 / BOUND, the lock bar at the lane's
  end, L2, the empty outline tagged 2-4 with four bright ticks off its
  corners, the boundary, Mara and her cart, STILL 23:14:02. The outline is
  faint under the CRT band; the tag and the ticks carry the emptiness.
- 03_cargo_bay and 10_mara_alarm, the cradle at 5x: a framed dark slot on
  lane 2 with the lane's seams running up to its frame and none inside it;
  the line ends under its middle; the corner ticks read as brackets.
- 03_cargo_bay, the west end: the hatch is a framed plate with a tan bar
  across the lane's end over its post; the dark red line arrives at the
  post (its middle passes under the prompt plate in this shot).
- 03_cargo_bay, the seal: the amber run along the bottom of the chevron
  strip, corner to corner, behind the console - a stripe laid over the
  hazard mark. Loud, on purpose: it is the seal's own evidence, and the
  plate's brightest cell stays on the console.
- 10_mara_alarm, the prints at 5x: pale 2x3 pairs along the line's shadow
  strip and a trail heading off toward the aisle - footprints. In 03 they
  sit in the gantry's shadow and read faintly there.
- Labels at 6x (backdrop, 03, key art): a clean B6 and a red tag on every
  face, the green lamp in the corner; no smear, no backwards C.
- key_cargo: the empty slot and the clean faces show; the line shows only
  as its last rows at the frame's bottom edge (the key art ends at world
  y 194.5 and the line is on 193). Reframing the key art is the title's
  composition (round 2 sign-off) and is left alone.

## Pairs

`build/golden/r3b/pairs/<name>_pair.png` (before | after, labelled; singles
beside them): 03_cargo_bay, 10_mara_alarm, key_cargo, 08_plate_bay,
surveillance_8x, monitor_in_10_4x, backdrop_case_2x, backdrop_seal_4x,
backdrop_labels_6x. "Before" is the R3-07 state: this tree's previous
captures, the main tree's 10_mara_alarm, and the committed still and
backdrop. `build/scratch/r303/` holds the helper scripts (box.py, grid.py,
rows.py, prints_dbg.py, pairs_r303.py).

## Gates run

- `build_backdrops.py`, `build_life.py`, `build_signs_hd.py`; `godot
  --headless --import` before each re-shoot.
- `art_metrics.py backdrops` OK, exit 0; `art_metrics.py plates
  build/golden/r3b` OK, exit 0; `build_title_art.py` exit 0.
- `tests/run_tests.gd`: TESTS PASSED.
- Not run: RUN_CERT and WALK_AUDIT - paint and a held belt cell only; no
  scene, collision, anchor or gameplay change.
