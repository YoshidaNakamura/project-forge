# GB-SR3 (round 3 of GB-SR1): SEAL C-17 must be in reach from every side of the drawn seal

Read `tool-jobs/AGENTS.md` first and follow it.

## GOAL
Make `tests/test_seal_reach.gd` pass without breaking any other test.

## WHY
An outside playtest of shift one (13 Dec) walked up to the seal's glowing sign
from the walkway above it and pressed E: nothing happened. Only the spot below
the seal works. The seal's reach zone is a 24x24 box under the drawn seal
instead of covering the seal. The same defect was fixed for the AUDIT TERMINAL
in commit f3be538 (read that diff as the model).

## ROUND 2
Your zone Rect2(80, 80, 32, 44) passed the first test, but a cross-review found
that it reaches down the open column right of the seal: a player walking down
to the SEAL LAMP (drawn at x 115-127) enters the seal's zone first and E acts
on the seal while standing at the lamp. The test now also requires: the zone
ends no further right than x 108 (where the old zone ended), and no spot with
x >= 121 reaches both the lamp's zone and the seal's. The right-hand margin of
the "against the seal" grid is now 4 px. Adjust the sub-resource size and the
shape offset; keep everything else from round 1.

## ROUND 3
Your zone Rect2(80, 80, 28, 44) still reaches the strip x 117-120, which is on
the drawn lamp: walking down that column the seal is entered first. The test
now requires that NO point with x >= 117 (y 60..140) is within 12.5 px of the
seal's zone, and the "against the seal" grid has no right-hand margin (x up to
112). Narrow the zone from the right only; keep its left, top and bottom edges.

## CONTEXT
- `scenes/cargo_room.tscn`: node `InteractionAnchors/SealC17` (Area2D at
  (96, 112), meta `frame_rect = Rect2(80, 80, 32, 32)`); its child
  `CollisionShape2D` uses the shared sub-resource `RectangleShape2D_s1s4c`
  (24x24). `InteractionAnchors/CargoTerminal` shows the fixed pattern: its own
  `RectangleShape2D` sub-resource plus a `position` offset on the shape node.
- `InteractionAnchors/SealLamp` sits right of the seal with zone
  Rect2(116, 100, 24, 24); it must stay exactly as it is.
- `tests/test_seal_reach.gd`: the acceptance test. Read it fully.

## CONSTRAINTS
- Change only `scenes/cargo_room.tscn`. Give SealC17's CollisionShape2D its
  OWN RectangleShape2D sub-resource and, if needed, a `position` offset.
  Do not change the shared `RectangleShape2D_s1s4c`, `RectangleShape2D_deskz`,
  the Area2D's position, any meta, any other node, or any unique_id.
- Do not edit, skip or delete any test. Do not touch `tests/`, `scripts/`,
  `tools/`, `docs/`, `localization/`, `content/`.
- The zone must be an unrotated, unscaled rectangle that stays inside
  `Rect2(80, 80, 32, 44).grow(4)`, ends at x <= 108, overlaps no other anchor's zone, and is not
  within 12 px of any point (128, y) that is within 12 px of the lamp's zone.
- No commit of anything except the scene change and `KET-QUA.md`.

## DONE WHEN
`godot --headless --path . --editor --quit` then
`godot --headless --path . --script res://tests/run_tests.gd` prints
`TESTS PASSED`. If you cannot run Godot, say so plainly in the report and give
the arithmetic that shows each assertion of the test holds.

## REPORT
Write `tool-jobs/grok-build/KET-QUA.md` (max 30 lines): the sub-resource and
offset you chose and why, the zone rectangle in room coordinates, which checks
you ran and their real output, and what you did NOT run. Commit and push to
this branch (`claude/seal-reach`).
