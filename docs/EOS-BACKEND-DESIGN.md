# EOS achievements backend: design (Asus, 12/12/2026, branch claude/eos-backend, not merged)

Only needed if Minh picks Epic First Run (roadmap v4 item 6; Epic made achievements mandatory for First Run, checked 05/11).
What exists: `scripts/app/achievement_tracker.gd` records 13 achievements (data/achievements.json, each with an `eos_id`) and offers each unlocked id to a backend: `backend.unlock(game_id) -> bool`. `true` = the store accepted it; `false` keeps it pending and `flush_pending()` offers it again later. Today the default backend always says `false`.

## The piece to build: `scripts/app/eos_achievement_backend.gd`
- `extends RefCounted`; `func _init(sdk: Object = null, list_path := "res://data/achievements.json")`.
- `func unlock(game_id: String) -> bool`: map game id -> `eos_id` from the list; return `false` (and do not call the SDK) when the sdk is null, lacks a method, is not logged in, or the id is unknown; else return `bool(sdk.unlock([eos_id]))`.
- The `sdk` is an adapter with exactly three methods, so the EOS plugin can be swapped without touching the backend or its tests:
  - `is_logged_in() -> bool`
  - `product_user_id() -> String` (unused by the backend today; the adapter needs it for EOS calls)
  - `unlock(eos_ids: Array) -> bool`
- main.gd: create the backend and call `achievements.set_backend(...)` only when `AchievementTracker.enabled()` (epic_achievements feature). itch / CrazyGames builds must not load any EOS code.

## Not decided yet (research job, then Minh)
- Which EOS plugin for Godot 4.7 (read source and licence before installing; pin the version). Candidate to check first: the open-source "epic-online-services-godot" GDExtension.
- Login flow (Epic launcher exchange code vs. dev auth tool for testing).
- Icons for 13 achievements (locked/unlocked), Dev Portal entries (Minh, ~1 h 30).

## Red tests
`tests/test_eos_achievement_backend.gd` (Claude, before the code). The implementer must not edit it.
