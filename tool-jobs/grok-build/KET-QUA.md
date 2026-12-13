# GB-SR2

SealC17 CollisionShape2D keeps RectangleShape2D_sealz. Size is now (28, 44), position (-2, -10). Room zone Rect2(80, 80, 28, 44), end (108, 124).

Why: round 1 was Rect2(80, 80, 32, 44), ending at x 112, four pixels past the old edge x 108. Those four pixels are cut off the right only, so the left edge stays on the seal at x 80. Centre = (96, 112)+(-2, -10) = (94, 102); half of (28, 44) is (14, 22). Height 44 and offset y -10 are unchanged, so the top stays y 80 and the bottom stays y 124.

Shared RectangleShape2D_s1s4c (24, 24) and RectangleShape2D_deskz (48, 44) unchanged. Anchor position, meta, unique_id, and every other node unchanged. The lamp stays Rect2(116, 100, 24, 24).

Checks: Python replay of tests/test_seal_reach.gd against that zone. Godot is not installed.
- out_of_reach 0. Worst grid point (116, 73) at sqrt(113) = 10.63014581273465 (dx 8 to x 108, dy 7 to y 80).
- (96, 72) distance 8, (84, 73) distance 7, (108, 73) distance 7, (96, 132) distance 8.
- bound Rect2(76, 76, 40, 52) encloses the zone. end.x 108 <= old end.x 108. No overlap with lamp, terminal (480, 64, 48, 44), mara (388, 204, 24, 24), or cctv (500, 252, 24, 24).
- stolen 0. (121, 92) reaches the lamp at distance 8 and the seal at distance 13. Nearest (128, y) on the lamp's reach is 20 px from the zone.

Not run: `godot --headless --path . --editor --quit` and `godot --headless --path . --script res://tests/run_tests.gd`. No godot binary. Not TESTS PASSED. Tile collision was not re-parsed; the diff does not touch tile layers (GB-SR1: walkway (5,4) and (6,4) open, seal (5,5) and (6,5) solid).
