# GB-SR1

SealC17's CollisionShape2D now has its own RectangleShape2D_sealz, size (32, 44), position (0, -10). Room zone Rect2(80, 80, 32, 44).

Why: the drawn seal is Rect2(80, 80, 32, 32) and the anchor sits on its bottom edge (96, 112). The zone is that rectangle extended 12 px down, the same step as the terminal in f3be538 (frame height 32 became 44, shape offset y=-10). Centre = (96, 112)+(0, -10) = (96, 102). Width stays 32 because the 6 px touch margin is inside the 12 px reach. Bottom y=124 still covers (96, 132) at distance 8. Right edge x=112 stays 16 px from the lamp column x=128, so the lamp keeps focus.

Shared RectangleShape2D_s1s4c (24, 24) and RectangleShape2D_deskz (48, 44) unchanged. Anchor position, meta, unique_id, and every other node unchanged.

Checks: Python replay of tests/test_seal_reach.gd against the scene. Godot is not installed.
- out_of_reach 0. Worst samples (74, 73) and (118, 73) at sqrt(85) = 9.219544457292887.
- (96, 72) distance 8, (84, 73) distance 7, (108, 73) distance 7, (96, 132) distance 8.
- bound Rect2(76, 76, 40, 52) encloses the zone. No overlap with lamp (116, 100, 24, 24), terminal (480, 64, 48, 44), mara (388, 204, 24, 24), or cctv (500, 252, 24, 24).
- stolen 0. Nearest lamp-column point (128, 88) is 16 px away.
- Walkway cells (5, 4) atlas (2, 0) and (6, 4) atlas (0, 0) have no collision polygon. Seal cells (5, 5) and (6, 5) are machinery atlas (13, 0), which has one.

Not run: `godot --headless --path . --editor --quit` and `godot --headless --path . --script res://tests/run_tests.gd`. No godot binary. Not TESTS PASSED.
