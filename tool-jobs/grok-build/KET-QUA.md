GB-MS2

scripts/app/milestone_ping.gd:15-17 INTRO_SKIPPED := 9, FIRST_MOVE := 10. Lines 27-28 names intro-skipped, first-move. SITE still "".

scripts/app/main.gd:719-723 _on_intro_finished reads intro.ended_by_skip() before _drop_intro(), then MilestonePing.note(INTRO_SKIPPED) only when that is true.

scripts/player/player_controller.gd:14 preloads MilestonePing. Lines 85-86 _noted_first_move. Lines 124-126 in _stride: when real speed is above speed * WALK_FLOOR, note FIRST_MOVE once; later ticks are one bool.

tests/ not edited. Other milestones untouched. Same note() guards: empty SITE, web only, demo only, not store, once per page load.

Godot: NOT RUN (no godot binary on this machine).
