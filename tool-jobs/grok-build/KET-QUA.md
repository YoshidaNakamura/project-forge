GB-TR1. Only scenes/cargo_room.tscn changed, plus this report.

CargoTerminal's CollisionShape2D now has its own sub-resource RectangleShape2D_deskz, size Vector2(48, 44), position Vector2(8, -10). RectangleShape2D_s1s4c stays 24x24. The Area2D stays at (496, 96), frame_rect Rect2(480, 64, 48, 32), layer 2. No other node, meta, or unique_id changed.

Why: shift two gives a fitting its own rectangle equal to old_zone.merge(frame). The old zone is Rect2(484, 84, 24, 24) and the desk is Rect2(480, 64, 48, 32), so the merge is Rect2(480, 64, 48, 44). Offset (8, -10) puts the centre at (504, 86). Room zone: Rect2(480, 64, 48, 44), corners (480, 64) and (528, 108).

That rectangle is inside the test bound Rect2(476, 60, 56, 52) and does not meet the other four zones.

Godot is not on this image (which and a search under /opt, /usr/local, and /home/ubuntu found no binary), so the suite was NOT RUN. A Python replay of the test's arithmetic printed:

centre (504.0, 86.0)
zone (480.0, 64.0, 48.0, 44.0) end (528.0, 108.0)
bound (476.0, 60.0, 56.0, 52.0) encloses True
touch area (474.0, 57.0) to (534.0, 103.0), step 2
out_of_reach 0; worst 9.219544457292887 at (474.0, 57.0)
(474, 80) dist 6.0; (534, 80) dist 6.0; (496, 104) inside zone.grow(12)
overlaps seal_c17, seal_lamp, mara, surveillance_station: all False

NOT RUN: godot --headless --path . --editor --quit
NOT RUN: godot --headless --path . --script res://tests/run_tests.gd
tests/, scripts/, tools/, docs/, and localization/ were not edited.
