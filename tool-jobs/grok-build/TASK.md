# GB-TR1: the AUDIT TERMINAL must be in reach from every side of its desk

Read `tool-jobs/AGENTS.md` first and follow it.

## GOAL
Make `tests/test_terminal_reach.gd` pass without breaking any other test.

## WHY
Two outside playtests of shift one stopped at the audit terminal. Standing
against the desk's left or right side and pressing E says "NOTHING IN REACH -
WALK CLOSER"; only one spot below the desk works. The terminal's reach zone is
a 24x24 box under the desk's lower-left corner instead of covering the desk.

## CONTEXT
- `scenes/cargo_room.tscn`: node `InteractionAnchors/CargoTerminal` (Area2D at
  (496, 96), meta `frame_rect = Rect2(480, 64, 48, 32)`), its child
  `CollisionShape2D` uses the sub-resource `RectangleShape2D_s1s4c` (24x24),
  which every other anchor in the room shares.
- `scenes/growth_ring.tscn` and `tests/test_reach_covers_fitting.gd`: the same
  defect was fixed in shift two's room; use that scene as the model for how an
  anchor gets its own zone.
- `tests/test_terminal_reach.gd`: the acceptance test. Read it fully.

## CONSTRAINTS
- Change only `scenes/cargo_room.tscn`. Give CargoTerminal's CollisionShape2D
  its OWN RectangleShape2D sub-resource and, if needed, a `position` offset.
  Do not change the shared `RectangleShape2D_s1s4c`, the Area2D's position,
  any meta, any other node, `load_steps` beyond what the new sub-resource
  needs, or any unique_id.
- Do not edit, skip or delete any test. Do not touch `tests/`, `scripts/`,
  `tools/`, `docs/`, `localization/`.
- The zone must be an unrotated, unscaled rectangle that stays inside
  `Rect2(480, 64, 48, 44).grow(4)` and overlaps no other anchor's zone.
- No commit of anything except the scene change and `KET-QUA.md`.

## DONE WHEN
`godot --headless --path . --editor --quit` then
`godot --headless --path . --script res://tests/run_tests.gd` prints
`TESTS PASSED`. If you cannot run Godot, say so plainly in the report and
give the arithmetic that shows each assertion of the test holds.

## REPORT
Write `tool-jobs/grok-build/KET-QUA.md` (max 30 lines): the new sub-resource
and offset you chose and why, the zone rectangle in room coordinates, which
checks you ran and their real output, and what you did NOT run. Commit and
push to this branch.
