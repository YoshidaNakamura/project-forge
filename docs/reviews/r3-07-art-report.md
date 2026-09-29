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
