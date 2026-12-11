# TASK GB-EOS1 (written 12/12/2026 01:0x Brisbane) - code to make red tests green, branch claude/eos-backend only

REAL QUESTION: if Minh picks Epic First Run for the paid 3-shift release (roadmap v4, gate read 26/12), Epic requires achievements; this removes the code risk before he decides.

GOAL: make `tests/test_eos_achievement_backend.gd` pass (red now) without breaking any other test. Follow `docs/EOS-BACKEND-DESIGN.md` exactly:
1. New `scripts/app/eos_achievement_backend.gd` (RefCounted, `_init(sdk: Object = null, list_path := "res://data/achievements.json")`, `unlock(game_id) -> bool` mapping id -> eos_id; false when sdk null / missing methods / not logged in / unknown id).
2. `scripts/app/main.gd`: load and set the backend only inside a branch guarded by `AchievementTracker.enabled()`; no EOS code path on itch builds. Pass `null` as sdk for now (no plugin is installed yet; the adapter comes later).
Do NOT install any plugin, addon or GDExtension, and do not download anything.

CHECK: if you can run Godot 4.x: `godot --headless --path . --editor --quit` then `godot --headless --path . --script res://tests/run_tests.gd`; last line must be `TESTS PASSED`. Otherwise write NOT RUN.
DO NOT: edit anything under tests/, open a PR, merge, or push to another branch. Push your commit to THIS branch (claude/eos-backend).
REPORT: `tool-jobs/grok-build/KET-QUA.md` on this branch, max 15 lines.
