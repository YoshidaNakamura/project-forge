# GB-MP1: two more anonymous milestone pings (first pin, report opened)

GOAL: make `tests/test_milestone_ping_board.gd` pass without breaking any other test.

CONTEXT (read these):
- `scripts/app/milestone_ping.gd`: how pings work; see FORM_OPENED, INTRO_SKIPPED, FIRST_MOVE and NAMES.
- `scripts/app/main.gd`: `_open_report()` (about line 3547), and where INTRO_SKIPPED / FORM_OPENED are sent.
- `scripts/ui/case_board.gd`: `_pin(slot_id, node_id)` (about line 541) and its callers.
- `tests/test_milestone_ping_board.gd`: the spec. `tests/test_milestone_ping_intro.gd`: the earlier job of the same kind.

WHY: the web demo's only stranger session reached "board-opened" and never "shift1-filed". Nothing is counted between those two, so we cannot tell where the player stopped.

CHANGE:
1. `milestone_ping.gd`: add `const FIRST_PIN := 11` and `const REPORT_OPENED := 12` with a one-line comment like the others; add `11: "first-pin"` and `12: "report-opened"` to NAMES. Do not renumber or rename anything.
2. Send `MilestonePing.note(MilestonePing.FIRST_PIN)` when a card has really been pinned on the case board by the player (the slot accepted it, i.e. after `board.place_node` succeeded). Not on a refused pin, not when a save is loaded or the board is rebuilt, not on unpin.
3. Send `MilestonePing.note(MilestonePing.REPORT_OPENED)` in `main.gd` when the report really opens: after the early returns of `_open_report()` (no report UI, dialogue visible), not before them.

CONSTRAINTS:
- Do not edit any file under `tests/`. Do not add, remove or skip tests.
- No new files except this job's `tool-jobs/grok-build/KET-QUA.md`. No new translations (pings have no player-facing text).
- Do not touch save data, ProgressService milestones or achievements: these two are pings only.
- Keep the change small (about 10 lines). GDScript uses tabs.
- Commit to THIS branch only (`claude/ping-pin-report`). Do not open a PR, do not touch main.

DONE WHEN: the change is committed and pushed to this branch, and `tool-jobs/grok-build/KET-QUA.md` lists: files changed with line numbers, exactly where each ping is sent and why that spot, which paths were checked NOT to ping (refused pin, load, unpin, blocked report), and what you could not run (say so plainly if you cannot run Godot).
