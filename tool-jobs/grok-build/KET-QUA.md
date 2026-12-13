GB-B109. Godot NOT RUN (no binary). Trace only. Not TESTS PASSED.

Changed: scripts/ui/case_board.gd 75-84; scripts/ui/hud.gd 217, 236-240; scripts/app/main.gd 2464-2467. hud_canvas.gd unchanged.

FILE hint: _reword_hint uses focus_order[wrapi(focus_index)] like readout_need. On "report", tr(HINT) or tr(HINT_MOUSE) split on " · "; five parts keep 0,3,4 joined the same way; else the whole row. _fit_hint_font_size still runs after the text. focus_tab -> _refresh -> _reword_hint; refresh_glyphs calls _reword_hint too.

test_file_tab_hint: en/vi/de/ja msgid+msgstr each split to 5 (vi 174-179, de 174-179, ja 175-180; en is the source). short is non-empty (8). ACTOR and sequence stay the full row (16). FILE and the glyph refresh that follows are the short row (16). Label and "report" in focus_order hold. Those 16 were the red checks.

Filed line: show_duties(..., filed) appends "[x] " + tr(FILE_LINE).substr(4) instead of tr(FILE_LINE). _filing_offered and the offer flash run only on the unfiled branch. _refresh_duty_panel passes "submit_report" in chapter.applied_interactions.

commit_interaction applies first (chapter_state.gd:47 appends), then publish -> _on_committed (main.gd:2419) refreshes. The refresh is already after the append, so no second refresh was added.

test_filed_duty_ticked: before, filing_ready and not filed, last line is tr(FILE_LINE). After commit, with no extra refresh, last line is the ticked words; a later refresh stays ticked; line count unchanged (one file line either way). The two red checks were the two ticked equals.

Re-read: test_board_click_hint.gd 113-116 (default focus is actor, full row); test_board_report_scale.gd 106-110 and 344-351 (hint rect is the frame, not the words; shorter FILE text stays at the step's font size); test_wayfinding.gd 128 (FILE_LINE while unfiled); test_story_round4_late.gd 97-104 (FILE_WAIT_LINE, then FILE_LINE, not filed).

hud_canvas.gd 457-460: mark "x" does not widen the column. _draw_duties 384-422 draws "[x]" as a ticked box, not a keycap. No change.

Could NOT check: Godot, so neither new test nor the four existing ones was executed.
