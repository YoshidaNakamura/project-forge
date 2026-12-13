# GB-B109: two small UI truths (FILE tab hint row; "File the report" ticked once filed)

GOAL: make `tests/test_file_tab_hint.gd` and `tests/test_filed_duty_ticked.gd` pass without breaking any other test.

CONTEXT
- Branch: `claude/b109-fixes`. Godot 4 project, GDScript. You cannot run Godot; trace each assertion by hand and say so.
- Both tests are red now: 16 failed checks in the first, 2 in the second. Read the tests first; they are the spec.

PART A - `scripts/ui/case_board.gd`
- `_reword_hint()` (about line 72) sets `HintLabel.text` to `tr(HINT_MOUSE)` or `tr(HINT)`. The row is five parts joined by " · " in every language.
- When the tab in focus is `"report"` (the FILE tab; `focus_order[wrapi(focus_index, 0, focus_order.size())]`, see `readout_need()`), the row must be the same translated string with parts 2 and 3 (evidence; pin or unpin) left out: parts 1, 4, 5 joined by " · ". If the translated string does not split into exactly five parts, keep it whole.
- `_refresh()` already calls `_reword_hint()`, and so does `refresh_glyphs()`; `focus_tab()` calls `_refresh()`. `_fit_hint_font_size()` must still run after the text is set.
- No new translatable string. Do not touch `localization/`.

PART B - `scripts/ui/hud.gd` and `scripts/app/main.gd`
- `hud.show_duties(duties, flags, filing_ready := false)` appends `tr(FILE_LINE)` ("[B] File the report") while the shift can file. After the report is filed the last line must be `"[x] " + tr(FILE_LINE).substr(4)`: ticked, no key, same words, no new string.
- Add a fourth optional parameter (for example `filed := false`) and have `main._refresh_duty_panel()` pass whether `"submit_report"` is in `chapter.applied_interactions`.
- The test commits the report with `main.commit_interaction(...)` and then reads `main.hud.duty_label.text` WITHOUT asking for a refresh: find where commit_interaction already refreshes the duty panel, and if the refresh runs before `applied_interactions` is updated, make sure one runs after. Do not add a refresh that fires every frame.
- Keep `_filing_offered` / `duty_flash_msec` behaviour for the unfiled line exactly as it is. Lighting the tick when it arrives is optional; if you do it, use the existing `duty_flash_msec` key shape (`tr(FILE_LINE).substr(4)`).
- `scripts/ui/hud_canvas.gd` about line 457 widens a line whose bracket holds a key; "[x]" must be drawn like any other ticked duty line. Read it and say whether it needs no change.

CONSTRAINTS
- Edit only `scripts/ui/case_board.gd`, `scripts/ui/hud.gd`, `scripts/app/main.gd` (and `scripts/ui/hud_canvas.gd` only if truly needed). Do not edit anything under `tests/`, `content/`, `localization/`, `scenes/`.
- Smallest change that passes. No refactors, no renamed symbols, typed GDScript like the code around it (tabs for indent). A comment of 1-3 lines above each change saying why, in the style of the file.
- Existing tests that must still hold: `tests/test_board_click_hint.gd`, `tests/test_board_report_scale.gd`, `tests/test_wayfinding.gd`, `tests/test_story_round4_late.gd` (read the lines that mention HINT, FILE_LINE, FILE_WAIT_LINE, show_duties).
- Commit only the script files above and `tool-jobs/grok-build/KET-QUA.md`. Push to `claude/b109-fixes` only.

DONE WHEN: every assertion in the two new tests holds by your trace, and the four existing tests named above still hold.

REPORT: `tool-jobs/grok-build/KET-QUA.md`, max 25 lines: files and line ranges changed, the trace of each new assertion, which existing checks you re-read, and anything you could NOT check.
