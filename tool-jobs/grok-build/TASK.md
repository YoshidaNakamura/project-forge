# TASK GB-MS3 (11/12/2026 20:20 Brisbane) - one fix, red test already written

REAL QUESTION: we will read the intro-skipped count to decide whether the ~60 s intro makes real web players quit; a replay must not pollute it.

Copilot CP-MS3 found (confidence 99%): `scripts/app/main.gd` `_on_intro_finished` (around line 719) sends m9 intro-skipped also when the intro was a replay from the title (WATCH INTRO, `from_title == true`). The test `tests/test_milestone_ping_intro.gd` now fails exactly one assertion: "Replay from the title skipped: no intro-skipped ping".

GOAL: send m9 only when the intro was skipped AND `from_title` is false. Smallest change; keep reading `ended_by_skip()` before `_drop_intro()`.

CHECK: if you can run Godot 4.x: `godot --headless --path . --editor --quit` then `godot --headless --path . --script res://tests/run_tests.gd`; last line must be `TESTS PASSED`. Otherwise write NOT RUN.

DO NOT: edit anything under tests/, change SITE, open a PR, merge, or push to another branch. Push your commit to THIS branch (claude/milestone-pings).

REPORT: `tool-jobs/grok-build/KET-QUA.md` on this branch, max 10 lines.
