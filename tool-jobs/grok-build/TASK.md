# TASK GB-MS2 (11/12/2026 20:05 Brisbane) - code to make red tests green

REAL QUESTION: 47 real web players, 0 feedback. Copilot CP-FUN1 found ~55-60 s of intro text before a new player can move. We want to MEASURE whether players skip the intro and whether they ever move, not guess.

GOAL: make `tests/test_milestone_ping_intro.gd` pass (it fails 8 assertions now) without breaking any other test.
1. `scripts/app/milestone_ping.gd`: add `const INTRO_SKIPPED := 9` and `const FIRST_MOVE := 10`, NAMES 9:"intro-skipped", 10:"first-move". Keep every existing guard (empty SITE, web only, demo only, not store, once per page load).
2. `scripts/app/main.gd` `_on_intro_finished` (around line 718): when the intro ended by skip (`intro.ended_by_skip()`, read it BEFORE `_drop_intro()`), call `MilestonePing.note(MilestonePing.INTRO_SKIPPED)`. Not when it ran out.
3. First move: call `MilestonePing.note(MilestonePing.FIRST_MOVE)` the first time the player character really moves (real velocity above the existing walk threshold, e.g. in `scripts/player/player_controller.gd` `_physics_process` or a signal main already gets). Cheap: once per page load is already enforced by note(); do not add per-frame work beyond one bool check.

CHECK: if you can run Godot 4.x: `godot --headless --path . --editor --quit` then `godot --headless --path . --script res://tests/run_tests.gd`; last line must be `TESTS PASSED`. If you cannot run Godot, write NOT RUN.

DO NOT: edit any file under tests/, change SITE (must stay ""), touch other milestones, open a PR, merge, or push to another branch. Push your commit to THIS branch (claude/milestone-pings).

REPORT: `tool-jobs/grok-build/KET-QUA.md` on this branch: files and lines changed, test result or NOT RUN, max 20 lines.
