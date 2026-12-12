# GB-BE1: an empty case board says where evidence comes from

GOAL: make the Godot test suite pass (`TESTS PASSED`), including the new test `tests/test_board_empty_says_how.gd` (written first; do not edit it). Today it fails.

CONTEXT: Godot 4 game. In shift one a player can read a lamp (a free read, it goes to the shift log, it is not evidence), then open the case board and see only "Nothing gathered yet." A tester could not tell how evidence is gathered. The rule: evidence comes from a COMMIT action in the room; a free read only goes to the shift log.

CHANGE (only these files: `scripts/ui/board_canvas.gd`, `localization/ui.pot`, the 8 files `localization/ui.<lang>.po`):
1. In `scripts/ui/board_canvas.gd`, next to `NOTHING_YET`, add `const HOW_TO_GATHER := "..."  # i18n`: one plain English sentence or two, at most 80 characters, containing the word `COMMIT` (capitals) and the words `shift log`. Suggested: "Evidence comes from a COMMIT. A free read goes to the shift log."
2. Add `static func empty_note_lines(font: Font, relations: bool, size: int, width: float) -> PackedStringArray`. With `relations == true` it returns `wrap_lines(font, tr-less NO_LINKS_YET ...)`: only that note. Otherwise it returns the wrapped lines of NOTHING_YET followed by the wrapped lines of HOW_TO_GATHER. Use the existing `wrap_lines`. Because the function is static, take already-translated strings if you need `tr`: the test calls it as `script.empty_note_lines(font, false, 8, width)` with no translation loaded, so it must work as a static call; translate with `TranslationServer.translate(...)`.
3. In `_draw_offers`, when the list is empty, draw every line of `empty_note_lines(font, focus == "relations", int(f["size"]), pane.size.x - 9.0 - 8.0)` one under the other in INK_FAINT, using the same line step the file uses elsewhere for wrapped text (see `words_height` / `LINE_SPACING`). Keep the first line where the single line is drawn today.
4. Add the msgid to `localization/ui.pot` and to each `ui.<lang>.po` (de, es, fr, ja, pt_BR, ru, vi, zh_CN) right after the "Nothing gathered yet." entry, in the same format as its neighbours, msgid and msgstr each on ONE line. Translate naturally. For the word COMMIT and for "shift log", reuse the exact wording each .po file already uses for the msgids "COMMIT" and "shift log".

CONSTRAINTS: do not edit, add or delete any test. Touch no other file except your report. Do not rename or reword NOTHING_YET or NO_LINKS_YET. No new dependencies.

DONE WHEN: `godot --headless --path . --editor --quit` then `godot --headless --path . --script res://tests/run_tests.gd` ends with `TESTS PASSED`. If you cannot run Godot, say so plainly and do not claim it passed.

REPORT: write `tool-jobs/grok-build/KET-QUA.md` (max 20 lines): what changed, the English line you chose, the 8 translations, whether you ran the suite and its last line, anything unsure. Commit to this branch (claude/board-empty-note). Do not push to main.
