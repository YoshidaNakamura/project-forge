# GB-CC1: the CCTV MONITOR answers from the floor above its console

GOAL: make `tests/test_cctv_reach.gd` pass without breaking any other test.

CONTEXT
- Branch: `claude/cctv-reach`. Godot 4 project. You cannot run Godot; replay the test's arithmetic yourself (Python is fine) and say so.
- `scenes/cargo_room.tscn`: node `InteractionAnchors/SurveillanceStation` (Area2D at (512, 264), target_id `surveillance_station`) has a child `CollisionShape2D` using `RectangleShape2D_s1s4c`, size (24, 24), at shape position (0, 0): zone Rect2(500, 252, 24, 24) in room coordinates.
- The player's probe reaches about 12.5 px. Standing on the open floor directly above the console (x 498-526, y 230-240), behind the drawn "CAM 04" monitor (frame_rect Rect2(496, 216, 32, 24)), E finds nothing. Left, right and below already work.
- The same kind of fix was done for SEAL C-17 on 13/12 (see `git log -3 -- scenes/cargo_room.tscn` and `tests/test_seal_reach.gd`): the seal got its own RectangleShape2D sub-resource and a shape position offset.
- `RectangleShape2D_s1s4c` may be shared by other anchors: do NOT resize a shared sub-resource. Give SurveillanceStation its own new RectangleShape2D sub-resource (new unique id) and, if needed, a `position` on its CollisionShape2D.

CONSTRAINTS
- Edit only `scenes/cargo_room.tscn`. Do not edit any file under `tests/`. Do not move the anchor, change its metadata, its collision layer, or any other node.
- Keep the zone a plain unrotated, unscaled rectangle. The test bounds it: inside Rect2(496, 216, 32, 60) grown by 4, and no other anchor's zone within 26 px of it.
- Smallest change that passes. No new nodes other than the one sub-resource. Keep `load_steps` in the scene header correct.
- Do not commit anything except `scenes/cargo_room.tscn` and `tool-jobs/grok-build/KET-QUA.md`. Push to `claude/cctv-reach` only.

DONE WHEN: every assertion in `tests/test_cctv_reach.gd` holds for the new zone by your own arithmetic, and `tests/test_terminal_reach.gd`, `tests/test_seal_reach.gd`, `tests/test_reach_covers_fitting.gd` still hold (read them; say which checks you replayed).

REPORT: write `tool-jobs/grok-build/KET-QUA.md` (max 25 lines): the new zone as Rect2 in room coordinates, the exact lines changed, the checks replayed with numbers, and anything you could NOT check.
