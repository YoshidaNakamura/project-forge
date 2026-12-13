# GB-SR3

SealC17 CollisionShape2D keeps RectangleShape2D_sealz. Size is now (24, 44), position (-4, -10). Room zone Rect2(80, 80, 24, 44), end (104, 124).

Why: round 2 ended at x 108, which is 9 px from x 117, inside the 12.5 px probe, so walking down the lamp strip entered the seal first. Four pixels come off the right only. Left stays x 80, top y 80, bottom y 124. Centre = (96, 112)+(-4, -10) = (92, 102); half of (24, 44) is (12, 22). Edge 104 is the furthest even pixel still more than 12.5 px from x 117 (distance 13). Edge 104.5 would sit exactly on 12.5 and fail the new check. The grid now runs to x 112; its worst point (112, 73) is sqrt(8^2+7^2)=sqrt(113)=10.63014581273465, inside the 12 px reach.

Shared RectangleShape2D_s1s4c (24, 24) and RectangleShape2D_deskz (48, 44) unchanged. Anchor position, meta, unique_id, and every other node unchanged. The lamp stays Rect2(116, 100, 24, 24).

Checks: Python replay of tests/test_seal_reach.gd against the scene file. Godot is not installed.
- out_of_reach 0. Worst grid point (112, 73) at 10.63014581273465.
- (96, 72) distance 8, (84, 73) distance 7, (108, 73) distance 8.06225774829855, (96, 132) distance 8.
- bound Rect2(76, 76, 40, 52) encloses the zone. end.x 104 <= old end.x 108. No overlap with lamp, terminal (480, 64, 48, 44), mara (388, 204, 24, 24), or cctv (500, 252, 24, 24).
- stolen 0. Nearest stolen-scan point (117, 80) is 13 px away. (118, 92) reaches the lamp at distance 8 and the seal at distance 14. Nearest (128, y) on the lamp's reach (y 88..136) is 24 px from the zone.

Not run: `godot --headless --path . --editor --quit` and `godot --headless --path . --script res://tests/run_tests.gd`. No godot binary. Not TESTS PASSED. Tile collision was not re-parsed; the diff does not touch tile layers (GB-SR1: walkway (5,4) and (6,4) open, seal (5,5) and (6,5) solid).
