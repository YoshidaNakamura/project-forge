GB-CC1. Zone Rect2(500, 240, 24, 36). Godot NOT RUN (no binary). Not TESTS PASSED.

scenes/cargo_room.tscn only. New sub-resource RectangleShape2D_cctvz, lines 147-148, size (24, 36). SurveillanceStation CollisionShape2D lines 327-328: position (0, -6), shape cctvz. It was shared RectangleShape2D_s1s4c with no position. Anchor stays (512, 264). s1s4c is still (24, 24) on seal_lamp and mara. sealz (24, 44) and deskz (48, 44) unchanged. Header is `[gd_scene format=4]` with no load_steps; none added.

Python replay of test_cctv_reach.gd, REACH 12. Floor x 498-526 step 2, y 230-240 step 2: out_of_reach 0. Worst sqrt(104)=10.198039027185569 at (498, 230) and (526, 230). (488, 264), (536, 264), (488, 254), (536, 254) distance 12. (512, 284) distance 8. Bound Rect2(492, 212, 40, 68) encloses the zone. No overlap; grow(26) misses seal_c17, seal_lamp, cargo_terminal, mara. Height 34 (top 242, same x and bottom) fails: 2 spots, worst 12.165525060596439 at (498, 230).

test_terminal_reach.gd arithmetic: zone Rect2(480, 64, 48, 44), grid out 0, worst 9.219544457292887 at (474, 57). (474, 80) and (534, 80) distance 6. Lamp Rect2(116, 100, 24, 24) and mara Rect2(388, 204, 24, 24) unchanged. Station position still (512, 264); its zone check is exempt. No overlap. Five anchors.

test_seal_reach.gd arithmetic: zone Rect2(80, 80, 24, 44), grid out 0, worst sqrt(113)=10.63014581273465 at (112, 73). (96, 72) dist 8, (84, 73) dist 7, (108, 73) dist 8.062258, (96, 132) dist 8. stolen 0. end x 104 <= 108. (118, 92) lamp 8, seal 14. No overlap with the station.

test_reach_covers_fitting.gd arithmetic, growth_ring.tscn untouched: dosing Rect2(32, 160, 52, 32), worst sqrt(85)=9.219544457292887 at (26, 153); boundary Rect2(256, 128, 68, 52), worst 9.219544457292887 at (250, 121). rask Rect2(476, 220, 24, 24), index Rect2(524, 300, 24, 24), sample Rect2(524, 44, 24, 24). No overlaps.

NOT checked: the GDScript suite. Tile solidity in test_seal_reach (cells (5, 4) and (6, 4) open, (5, 5) and (6, 5) solid) and test_terminal_reach (open_north 0, tile left of the desk walkable). Those tiles were not edited.
