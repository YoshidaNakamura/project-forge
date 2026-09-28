# Studio review, round 3 (2026-09-28)

Five leads (art, UI/UX, narrative and puzzle, game feel and SFX, QA and release) reviewed the game read-only; a producer merged and ranked their 50 findings into R3-01..R3-10, and a skeptic checked each against the repo (all ten hold). Items marked FOUNDER wait for his word. The leads' raw findings are summarised in the rejected list at the end.

## R3-01 [blocker/M] Filing a report: a board that counts like the gate, a refusal you can see, no pre-selected right answer, and a finished payoff card
LENSES: ui-ux,qa-release,narrative-puzzle
FOUNDER: False 

PROBLEM: Filing is the core act of every shift. Today it can end in silence, and the board that feeds it gets wrong what counts. (1) A refused filing is shown in DialoguePanel while ReportPanel stays open. Both panels sit on the Panels CanvasLayer at z_index 100, and ReportPanel is the later sibling. So its opaque full-screen plate covers the refusal, and it also takes ENTER first. The player presses ENTER and the bar arms, presses ENTER again and the bar resets, and nothing else happens. The reason only appears after ESC. (2) The tab prices, their OK-green and the FILE pane's 'holds' count every pin. The gate counts only collected, report-valid evidence. Pin 'Mara Vale' (a Person) and ACTOR shows 1/1 in green with an amber 'ENTER open the report'. Filing is then refused with 'ACTOR holds 0 of 1'. Every slot tab offers people and places, although no ch2/ch3 slot accepts them, and board_pin.wav plays even when place_node() refuses. The evidence card for 'Cradle 2-4, empty at 23:14' points the player to ACTOR, which cannot take a Time node. (3) Sometimes the gap is a step in the action chain. This is the common early filing: mara_sabotage can be placed on the board after action 2 (test_main_commit.gd:175), but submit_report requires audit_recovered. The refusal then says only 'The record will not take this conclusion yet.' (4) The report opens on the canonical conclusion in all three shifts, because it is first in every reports array. ENTER-ENTER files the right answer without reading it. (5) The payoff card after the first filing is titled 'Prototype conclusion'.

EVIDENCE: Checked in the code and the captures. main.gd:1819-1827: the refusal goes to dialogue.present and report_ui stays visible. main.gd:1847-1870: _refusal_text never names a missing chain step. scenes/main.tscn: the Panels order is DialoguePanel, CaseBoard, ReportPanel, and dialogue_panel.tscn and report_panel.tscn both use z_index 100. assets/ui/panel_9.png has an opaque fill (10,14,24,255). report_panel.gd:97-129 consumes ENTER and ESC. tests/test_report_refusal.gd:35 calls _on_report_requested with the report closed, so the suite never sees the cover. board_canvas.gd:114-129 and 256-277 count _placed_in(id).size(). case_board_state.gd:90-113 (valid_evidence_count) skips nodes with no evidence_id. case_board.gd:112-117 offers every available node in every slot, and :185-186 ignores place_node()'s false and plays board_pin. build/screenshots/05_case_board.png (this is store screenshot 3) shows 'ACTOR 1/1' in green at ~(30-147,67) with only Mara Vale pinned (~223,172). run_cert/09_ch3_board.png: AUTHORITY accepts only Evidence, yet it offers Ester Holm and Holding Row, Block G under 'A pin or unpin'. chapter_1.json: clue camera_2314 has slots ['actor','sequence'] but its board node time_2314 is a Time node, and ACTOR accepts only ['Person','Evidence']. main.gd:1880-1885 builds the card's hint from slots[0]. report_panel.gd:40 sets selected_index = 0, and the canonical report comes first at chapter_1.json:453, chapter_2.json:476 and chapter_3.json:548. 12_report_panel.png opens on it. chapter_1.json:482 has 'Prototype conclusion' (ch2:505 and ch3:590 have 'Shift conclusion'), shown as the tab by main.gd:1831-1833. Merges UX-1, FLOW-2, UX-2, NARR-2, NARR-3, UX-5, NARR-5 and COPY-1.

FIX PLAN: 1. One place decides readiness. Add Main.report_readiness(hypothesis_id) -> {ok, lines}, built from three checks: interaction.conditions_met(submit_report); required_clues; and required_slots via board.valid_evidence_count. When a chain step is missing, name it through a new _next_step(action) helper. The helper walks `requires` back to the interaction whose `set` provides each missing flag, and returns the first one whose conditions are met. R3-05 reuses it. _refusal_text becomes a formatter over report_readiness; a chain gap reads like 'The shift is not done: USE CARGO TERMINAL first.'
2. report_panel.gd takes a `readiness` Callable from Main and checks it on open and on every change of selection. If a conclusion is not ready: draw the submit bar as 'NOT READY TO FILE' in DIM, with no amber since nothing will be spent. Write the reasons into the existing ReviewWarning label (canvas 16..624 x 230..296): a HEAD line, the reasons in INK, then the existing unread-evidence note. ENTER does not arm. If it is ready, keep today's amber bar and double ENTER. As a backstop, main._on_report_requested's refusal branch calls a new report_ui.show_refusal(text) instead of dialogue.present.
3. scenes/main.tscn: move DialoguePanel after ReportPanel (before RecoveryNotice). Any line shown over a panel then draws on top and hears keys first. This also covers the ending ceremony in R3-02.
4. board_canvas.gd: make _tab_price, _price_color and _draw_file count with panel.board.valid_evidence_count(id, panel.evidence). Draw 'short' in DIM, not DANGER. Draw the FILE call as KeyHintRow keycaps. When no conclusion is ready, the FILE pane names the next chain step from report_readiness.
5. case_board.gd: in a slot tab, offer only nodes whose type that slot accepts (add CaseBoardState.accepts(slot_id)). People and places stay available in CONNECTIONS. In chapter 1's ACTOR, a pinned Mara Vale gets a DIM 'named — not evidence' tag and does not count. _accept_current checks what place_node() returns. On false: play board_tick at -8 dB, show a DIM line in EvidenceText and skip mark_reviewed.
6. Evidence card: _show_evidence_card hints the first slot in clue.slots that accepts the clue's node type. Content fix: chapter_1.json camera_2314.slots → ['sequence']. content_loader rejects a clue slot that does not accept the type of its board node.
7. Report order (a display change only; the tests select by id or is_canonical): chapter_1.json reports [mara_sabotage, command_coverup]; chapter_3.json [expendable_subjects, records_forgery, one_programme]; chapter_2 unchanged.
8. conclusion_copy.title becomes 'REPORT FILED — SHIFT ONE', '… SHIFT TWO' and '… SHIFT THREE' (chapter_1.json:482, chapter_2.json:505, chapter_3.json:590).

ACCEPTANCE: - Rewrite tests/test_report_refusal.gd to follow the player's own path: open the board, focus FILE, ui_accept, and the report is visible. With ACTOR short, send two KEY_ENTER presses after OPEN_GUARD_MS. Then: report_ui.visible is true, dialogue.visible is false, and report_panel.armed() never becomes true. ReviewWarning is visible and contains 'ACTOR' and the missing evidence's title. chapter.action_count is unchanged.
- Same test with a chain gap: after log_seal, reconcile_manifest, question_mara and inspect_camera, on a board that meets mara_sabotage's slots, the report shows 'CARGO TERMINAL'.
- New tests/test_board_counts.gd, run over every registered chapter:
  - every slot tab's price equals '%d/%d' of valid_evidence_count and the minimum, and is OK-green only at or above the minimum;
  - Mara Vale alone in ACTOR is priced 0/1;
  - no ch2 or ch3 slot tab offers a Person or Place node;
  - a refused placement leaves board.snapshot() unchanged and adds no board_pin player.
- test_content_loader: every clue slot accepts the type of its node (this fails today on camera_2314). The evidence card for camera_2314 reads 'B case board · SEQUENCE'.
- The report panel does not open on the canonical conclusion in chapters 1 and 3.
- After shift one is filed through _on_report_requested, dialogue.speaker_label.text == 'REPORT FILED — SHIFT ONE'.
- The suite stays green, including test_board_gating, test_case_board_state, test_report_keys, test_report_ready and test_text_fits_panels. 05_case_board and 12_report_panel are re-shot in R3-04.

SKEPTIC(holds=True): Every part checks out in the current code and images. (1) main.gd:1819-1827 shows the refusal with dialogue.present while report_ui stays visible. main.tscn orders Panels as DialoguePanel, CaseBoard, ReportPanel, all at z_index 100. ReportPanel's Backdrop is a full-screen 0..640 x 0..360 NinePatch, and panel_9.png's fill is (10,14,24,255), which I measured as opaque. report_panel.gd:97-129 consumes ui_accept and ui_cancel in _unhandled_input, and Godot runs that later-sibling-first. So ENTER only re-arms the report, and the refusal appears only after ESC. test_report_refusal.gd:35 calls _on_report_requested with the report closed, which is why the suite never sees this. (2) board_canvas.gd:114-129 and 256-277 price tabs by _placed_in().size(). case_board_state.gd:100 skips nodes that have no evidence_id. 05_case_board.png, which is store screenshot 3, shows ACTOR 1/1 in green holding only Mara Vale. run_cert/09_ch3_board.png offers Ester Holm and Block G under AUTHORITY, although ch3 slots accept only Evidence and Time. case_board.gd:185-189 plays board_pin and calls mark_reviewed even when place_node() returns false. camera_2314 has slots ['actor','sequence'] but its board node is Time, which ACTOR does not accept, and main.gd:1885 uses slots[0]. (3) test_main_commit.gd:171-176 shows mara_sabotage is board-eligible at action 2 while submit_report requires audit_recovered. In that case _refusal_text:1868-1869 returns only the generic line. (4) All three reports arrays list the canonical conclusion first, and report_panel.gd:40 selects index 0 (see 12_report_panel.png). (5) chapter_1.json:482 is 'Prototype conclusion'. The plan's core is right: one readiness source, reordered panels, counting by valid_evidence_count. There are three gaps, listed in the sharper fix.

SHARPER FIX: (a) ReviewWarning is 608x66 canvas px. At 12 px with the Label default line_spacing of 3, that holds 4 lines. The plan puts a HEAD line, the chain step, every missing clue, every short slot and the unread note there. Opening FILE at action 0 in ch3 (one_programme: 3 required slots, 2 clues and a chain step) needs about 7 lines, so it will clip, which is the exact failure test_text_fits_panels exists to catch. Put all short slots on one line ('short: ORIGIN 0/1 · AUTHORITY 0/1 · MECHANISM 0/2'). Name only the first missing clue, then '+N more'. Add each chapter's worst-case readiness text to test_text_fits_panels against ReviewWarning's box. (b) Reordering the JSON leaves shift two opening on replacement_trial, the canonical answer, and only moves the tell. Instead, open the report with nothing chosen: selected_index = -1, no card focused, the bar reads 'UP/DOWN choose a conclusion' in DIM, and ENTER does nothing until the player picks. That removes the positional tell in every shift with no content edits. Update test_report_keys' 'opens on its first conclusion' assertion to match. (c) tools/capture_screenshots.gd:111 pins 'mara' in ACTOR. Change it to _place('actor','command_access') so the re-shot store board in R3-04 is truthfully green.

## R3-02 [blocker/M] End of the run and input guards: no keypress on the last screens wipes the run, the board never covers the ending, and a finished run does not come back as CONTINUE
LENSES: qa-release,ui-ux
FOUNDER: False 

PROBLEM: (1) main.gd:776 sets _run_complete when the last shift's closing card appears. That is before the ON FILE cards, before the final choice and before record_ending. From then on Main acts on R and pad SELECT (_restart_run: clear_saves + reload). Once any ending has been found, it also acts on 1/2/3 (_request_replay: clear_saves + reload). final_choice.gd consumes only left, right and accept. So on every replay run, pressing '2' on the card numbered 2 deletes the run and reboots into shift two. On a first run, R or SELECT at the decision wipes 40 minutes before the ending is recorded. (2) _can_toggle_board checks only the dialogue and the report. So B (pad Y) at the final choice opens the board, invisible, under the choice's layer 15. After the commit, the ending ceremony draws under the CaseBoard, which also takes ENTER for pin/unpin. (3) After an ending the checkpoint stays on disk. The next launch offers 'CONTINUE SHIFT THREE', replays shift three's card and briefing, walks through the closing cards and offers the one decision again. Every mid-shift CONTINUE also logs the briefing again as the newest log entry. (4) request_replay inherits the last finished run. A conclusion corrected in an unfinished replay therefore reverts if the player replays again from the title — in a game that never says which conclusion was wrong. (5) Alt+Enter, the coded full-screen key, is handled in Main after every panel. Because ui_accept matches non-exactly, each panel reads it as ENTER: it confirms a commit plate, arms or files a report, or commits the final choice. (6) On a pad, A is both interact and ui_accept, and the commit plate has no open guard. Mashing A through Mara's lines requests linger_mara and commits it, which spends an action and closes pull_berth_receipt. On keyboard, E opens a conversation but does not advance it, and the continue mark is a bare '▼'. On a pad, the pause footer draws '[Q] title', which has no pad button, and '[SELECT] new game — erases your record', while SELECT actually resumes. (7) The closing card shows 'ENTER continue', but ENTER re-presents and retypes the same card, whose title repeats the ending's.

EVIDENCE: Checked in the code.
- main.gd:772-790 sets _run_complete at line 776 on the last shift's closing card. main.gd:630-637 then acts on R, JOY_BUTTON_BACK and (once replay_unlocked()) digits 1-3, without checking what is on screen.
- final_choice.gd:105-131 consumes only ui_left, ui_right and ui_accept. build/screenshots/08_final_choice.png shows the card numerals at ~(53,237), (366,237), (674,237) and (982,237).
- main.gd:1506-1511: _can_toggle_board ignores final_choice, shift_log and pause. final_choice.tscn is layer 15 over a full-screen plate. The ceremony is drawn by DialoguePanel, an earlier sibling of CaseBoard on Panels.
- main.gd:833-848 records the ending and leaves the checkpoint in place; nothing at 445-450 clears it. Line 198 then sets _had_save_at_boot, which gives 'CONTINUE SHIFT THREE'. main.gd:285-299 logs the briefing into the transcript that was restored at 1991.
- progress_service.gd:55-60 copies only _last_run_pillars.
- main.gd:563-568 checks F11 and Alt+Enter in _unhandled_input. project.godot's ui_accept is Enter, Space or pad A with no modifiers, and non-exact matching lets Alt+Enter through.
- dialogue_panel.gd:306-313 confirms a commit on ui_accept with no open guard; report_panel.gd:71/116 and final_choice.gd:51/117 have 350 ms guards. Pad A is bound to both interact and ui_accept. dialogue_panel.gd:291 advances on ui_accept or a click only.
- pause_canvas.gd:42-43 draws Q and R. input_glyphs.gd:20-29 maps R to SELECT and has no entry for Q. pause_menu.gd:311 makes SELECT resume; lines 365-378 handle title and restart for keyboard only.
- dialogue_panel.gd:49 and 169-170 show 'ENTER continue' on every ceremony. main.gd:763-765 re-presents the closing card on ENTER. run_cert/12_closing_card.png repeats 'ENDING — ON THE RECORD'.
- Test gaps: test_chapter_replay drives the decision only through final_choice, and test_title_screen.gd:147-155 ties R to _run_complete.
- Merges FLOW-1, INPUT-2, FLOW-4, FLOW-3, INPUT-1, UX-6, PAD-1 and UX-7.

FIX PLAN: 1. main.gd: add _sign_off_up, true only while the card from _present_ending_close is up. Gate lines 630 and 634 on it instead of _run_complete, and update test_title_screen._test_final_card_offers_a_way_back.
2. final_choice.gd _unhandled_input: KEY_1..KEY_4 and KP_1..KP_4 select card n-1 (call _refresh and mark the input handled). ENTER still commits.
3. _can_toggle_board returns false while final_choice, shift_log, pause_menu or title_screen is visible. Call board_ui.hide() in _offer_final_choice and in _on_final_choice. R3-01's reorder of DialoguePanel also keeps the ending on top.
4. Call saves.clear_saves() right after progress.record_ending() in _on_final_choice. In _present_briefing, log the briefing only when _transcript is empty. On CONTINUE into a shift where chapter.is_prototype_complete(), skip the card and the briefing and present the closing card.
5. Change ProgressService.request_replay(index, current := []) to inherit current[0:index] when it holds a pillar for every earlier shift, matched by chapter_id in chapter order; otherwise fall back to _last_run_pillars. Main._request_replay passes its pillars.
6. Handle F11 and Alt+Enter in Main._input, which runs before any _unhandled_input, and call set_input_as_handled. Use exact matching for accept (is_action_pressed('ui_accept', false, true)) at dialogue_panel.gd:291 and 309, report_panel.gd:114, final_choice.gd:116 and case_board.gd:162.
7. Pad and keyboard:
  - present_confirmation records _opened_msec and ignores a non-InputEventAction ui_accept for 350 ms (the report_panel pattern).
  - PlayerController ignores interact for 250 ms after its controls are re-enabled.
  - interact (E) dismisses a plain line, never a commit plate or a ceremony.
  - The continue mark is drawn with KeyHintRow as 'ENTER ▼' (A on a pad).
  - Pause footer on a pad: bind pad Y to title in pause_menu._is_title_key, draw 'Y title', and drop the SELECT/new-game line on a pad (NEW GAME stays on the title).
8. Closing card: present_ceremony gains keys := CEREMONY_CONTINUE and hold := false. _present_ending_close passes the real ways out ('R new game · 1/2/3~ replay', or 'SELECT new game' on a pad) and hold = true, so ENTER and ESC do nothing once the words are out (no re-present, no retype). Title the card 'THE RECORD CLOSES', with the verdict colour on its rule.

ACCEPTANCE: - tests/test_chapter_replay.gd, at the second run's final choice: push KEY_2 (via _digit_key), KEY_R, a JOY_BUTTON_BACK press and open_board through Main. Afterwards progress.json holds no replay request, the checkpoint file exists, final_choice.visible is true with index == 1, and board_ui.visible is false. The same keys on an ON FILE card change nothing.
- test_run_ending_flow: after an ending is committed, saves.peek_chapter_id() is empty. A second boot's title has no 'CONTINUE …' entry and does have REPLAY rows.
- test_shift_log: boot, commit once, then reboot twice through CONTINUE. The briefing appears exactly once in _transcript.
- New replay test: replay shift 2, file it canonically, advance, then call _request_replay(2). The next boot's pillars[1].is_canonical is true.
- With a commit plate up, push KEY_ENTER with alt_pressed through get_viewport().push_input(). chapter.action_count is unchanged and settings.fullscreen() has flipped.
- A JoypadButton 0 press within 350 ms of present_confirmation does not emit confirmed.
- test_input_glyphs: with InputGlyphs.pad = true, every key word pause_canvas draws is a button that pause_menu handles with that action.
- Closing card: its key row contains 'replay' and not 'continue'. ENTER leaves body_label.visible_characters == -1 and emits no ceremony_started.
- RUN_CERT (keyboard and pad) and the suite are green.

SKEPTIC(holds=True): Verified in the code. main.gd:776 sets _run_complete when the last shift's closing card is presented. That is before the ON FILE cards (_queue_synthesis_cards), the final choice and record_ending (main.gd:843). From then on, main.gd:630-637 acts on R, JOY_BUTTON_BACK and, once replay_unlocked(), KEY_1..3, with no check of what is on screen. final_choice.gd:105-131 consumes only ui_left, ui_right and ui_accept. So on a replay run, pressing '2' at the card numbered 2 (the numerals in 08_final_choice.png) calls _request_replay(1), which clears the saves and reloads. _can_toggle_board (main.gd:1506-1511) ignores the final choice (layer 15). The ceremony is drawn by DialoguePanel, an earlier sibling of CaseBoard, so an open board covers it and takes ENTER first. _on_final_choice never clears the checkpoint, so boot() sets _had_save_at_boot at line 198. CONTINUE SHIFT THREE then replays the card and briefing and offers the decision again, which also lets a player collect every ending without replaying a shift. _present_briefing (main.gd:291) logs the briefing again on every CONTINUE, because _log_line only dedupes against the last entry. ProgressService.request_replay (progress_service.gd:55-60) copies only _last_run_pillars. _is_display_key is checked in Main._unhandled_input (main.gd:563), which runs after every panel. project.godot's ui_accept Enter event has no modifiers, and non-exact matching lets Alt+Enter through, so Alt+Enter confirms plates, arms or files reports, and commits the final choice. dialogue_panel.gd:306-313 has no open guard, and pad button 0 is bound to both interact and ui_accept. In the pause footer, Q has no pad name in PAD_NAMES and R becomes SELECT, while pause_menu.gd:311 makes SELECT resume. main.gd:763-765 re-presents the closing card on ENTER, and run_cert/12 repeats the ending's title. The fix plan is correct and complete.

SHARPER FIX: For step 3, use one rule that also covers future modals: _can_toggle_board() returns board_ui.visible or not _is_modal_ui_open(). B can still close an open board. While final_choice is visible, have it mark every key and joypad press handled, not only 1-4, so no run-level key can reach Main even if the _sign_off_up gate regresses. Add to test_run_ending_flow: after an ending and a reboot, the title offers no CONTINUE and progress.endings_seen() does not grow.

## R3-03 [blocker/M] Chapter 1's case, drawn: a CCTV still that agrees with its clue, the empty cradle, the melt line and boot prints, and clean BIO-6 labels
LENSES: narrative-puzzle,art-director
FOUNDER: False 

PROBLEM: The one clue the game draws contradicts the one it writes, from action 0 onward and on the store cover. The CCTV still (surveillance.png) shows a lit box labelled BIO-6 on lane 2 at STILL 23:14:02; its docstring says 'BIO-6 on its lane'. The camera_2314 clue and the inspect_camera text both say 'Cradle 2-4 is empty and its retention clamps are standing open'. Taken literally, the picture says BIO-6 left after Mara's badge opened the cage at 23:18, which is exactly the false conclusion (mara_sabotage). Everything else chapter 1 asks the player to read is missing from the room: the outer stripe laid over the hazard mark, the dead-straight melt line from cradle 2-4 to the transfer lock, and one set of boot prints in and out by the cage (log_seal, seal_marks). docs/store/itch-page.md:71-73 sells exactly these ('A drag mark on the deck with no turn anywhere along it'). Chapters 2 and 3 already paint their clues (the moss strand, Bank A's straight die-off, cell 07). The BIO-6 containers are the subject of the key art and the title screen, and they still carry the AI master's garbled '03'/backwards-C glyphs with ochre smears.

EVIDENCE: Checked in the code and the images.
- tools/build_signs_hd.py:351-406, build_surveillance(): rect(pic, 11, 8, 33, 16) plus glyphs 'BIO-6' beside 'L2'. A 10x zoom of assets/art/surveillance.png shows a lit 'BIO-6' box on L2 over 'STILL 23:14:02'.
- content/chapter_1.json: camera_2314.body and inspect_camera.text ('Cradle 2-4 empty, clamps standing open, lane lock shut').
- Store screenshot 2: the monitor at ~(945-1065,288-368), the box at ~(975-1020,312-330). Store cover: the monitor at ~(495-622,335-412), the most legible in-world text on the cover.
- A grep of tools/build_backdrops.py finds no cradle, melt line, boot print or lock. The build_room() order is at :2912-2952.
- key_cargo.png, zoomed on the containers at ~(740-1050,590-640): '0⊐'-like glyphs and ochre smears. The same containers appear in 03_cargo_bay at ~(1030-1280,505-550) and in 01_title.
- Merges NARR-1 and ART-3.

FIX PLAN: 1. build_signs_hd.build_surveillance():
  - Replace the BIO-6 box with an empty cradle: a 1-texel faint outline in the lane colour, its clamp ticks angled open at both ends, and the tag '2-4' in ink where 'BIO-6' was.
  - Add a bright 2-texel bar across the lane end for the shut lane lock.
  - Keep BOUND and Mara, and add a 3x2 hand cart beside her past BOUND.
  - Keep CAM 04 / BOUND / L2 / STILL 23:14:02, the 64x48 size, the palette, and scanlines on the picture rows only.
  - Update the docstring and rebuild the signs (sync_scenes rewrites the regions if the atlas moves).
2. build_backdrops.py: add a cargo-only case_dressing(canvas, scene) after calm_hazard(). It is paint only: no tile, collision, anchor or frame_rect changes. It paints:
  - (a) at SEAL C-17, one continuous warm band (hazard step 3) across the chevrons' ends, visibly on top of them;
  - (b) cradle 2-4 as an empty frame with two open clamp jaws (steel 6/7), in the containers' lane on a free belt cell rather than over a BIO6 tile, so build_life's container lamps and room_lighting's bio6 light need no change;
  - (c) a 1-texel scorched melt line (rust 1 core, void edge), dead straight along the lane from that slot to a painted transfer-lock hatch at the belt's end;
  - (d) 5-7 pairs of 2x3 boot prints (steel +1, dusty) crossing the line from the cage side and going back;
  - (e) a 2-texel boundary line in hazard_calm across the aisle;
  - (f) the four containers' label faces repainted with a clean 3x5 stencil 'B6' (reuse plate_digits), a small HOLD tag and one status lamp, with no ochre smear.
  Keep the work the brightest thing: the line and the prints stay at or below the deck's lit step.
3. Rebuild the backdrops, run art_metrics backdrops, re-run build_title_art.py (the title art and the final choice's key art), and re-take the golden 03, 08_plate_bay and key_cargo captures.

ACCEPTANCE: - surveillance.png: zero texels of the old box fill (84,98,116) inside the picture rect (11..33, 8..16). The '2-4' tag, the open clamp ticks, the lock bar and the cart are present. test_art_assets._test_sign_regions passes. A 5x crop of the monitor in the re-shot 10_mara_alarm is checked by eye.
- tools/art_metrics.py backdrops gains a cargo 'case' check. It fails unless:
  - a rust-1 melt line runs straight for at least 40 texels from the empty cradle frame to the hatch;
  - at least 5 boot-print pairs lie within 4 texels of the line;
  - apart from the lamp, no texel with OKLab C ≥ 0.07 at hue 40-110 (ochre) sits inside the four container label rects.
- build_backdrops.check() still passes (≤ MAX_COLOURS, 100% uniform 2x2).
- test_room_reachability, test_art_assets and test_room_life are green (nothing moved).
- art_metrics plates: SEAL C-17 is still the brightest 40x40 cell in 08_plate_bay. The re-shot key_cargo shows the slot and the line.

SKEPTIC(holds=True): Verified. build_signs_hd.py:351-406 draws a lit box labelled 'BIO-6' on L2 above 'STILL 23:14:02'. A 10x zoom of assets/art/surveillance.png shows it plainly, with Mara past the boundary and no hand cart. The camera_2314 body and the inspect_camera text say 'Cradle 2-4 empty, clamps standing open, lane lock shut ... Mara with a hand cart'. The monitor is the most legible text on the store cover and appears in store screenshot 2. log_seal's text promises a stripe laid over the hazard mark, a melt line from cradle 2-4 to the transfer lock, and boot prints. No tool paints a cradle, melt line, print or lock (grep of tools/), and 04_shift_log.png shows the seal deck bare while the line describes those marks. A 4x crop of key_cargo shows the containers with '0⊐'-like glyphs and ochre smears; they also appear in 01_title. The problem is real, but the plan puts the case in the wrong place (see the sharper fix).

SHARPER FIX: (1) Lane: the BIO6 tiles sit on row 10, which is lane 1 (build_life LANES, rows 166-170). 'In the containers' lane' would therefore put cradle 2-4 on lane 1, contradicting 'Lane 2', 'Cradle 2-4', the duty 'Confirm transfer lane' and the still's 'L2'. Paint the empty cradle on lane 2 (row 11), and run the line west, since lane 2 runs west, to a lock at the belt's west end. (2) Belt overlay: room_life draws belt.png at z -6 over the backdrop across x 64-576 and y 164-188. build_life.belt_strip masks out only BIO6 tiles, so slats would crawl through the empty cradle frame and across a melt line painted on the slat rows 182-186. Add the cradle cell to belt_strip's `held` mask and rebuild belt.png and life.json. Paint the melt line on the deck strip beside the belt, which is also what log_seal says ('On the deck'). (3) plate_digits formats '%02d' from DIGITS_3X5 and has no letters, so 'B6' needs a 3x5 'B' glyph. (4) Accept the result on an in-game capture with the belt running, not only on the backdrop.

## R3-04 [blocker/M] Rebuild the itch set true to the game: a GIF in its real colours, screenshots with whole lines and a board that files, a cover with a subject, and a web build that stays pixel-true
LENSES: art-director,ui-ux,narrative-puzzle,qa-release
FOUNDER: True When this round's fixes are in, may we replace the draft itch page's media and four lines of its copy? You do the upload, and the page stays Draft. (a) The rebuilt GIF: the same clip in its true colours. (b) Screenshots in this order: the cargo bay; Mara's alarm with her whole line; a case board that would actually file; the growth ring; and the holding row with DV-4. The final-choice card drops out — or tell us which one to drop instead. (c) A cover cropped tighter on Mara and the auditor (2x, taken from the game, no AI), with the corrected CCTV still. (d) Copy: 'tonight' becomes 'this run', since the three shifts span nine days; 'the one person who can prove she went in afterwards' becomes 'a worker who went in afterwards'; web players are told to use the fullscreen button under the game instead of F11. Separately: do you want a painted cover from brief C in docs/gemini_briefs.md (AI-assisted and disclosed, and only if it costs nothing) instead of (c) — yes or no?

PROBLEM: (1) The store GIF is the first moving image on the draft page, and it is grey. build_trailer_gif.py halves each frame with LANCZOS and builds one 128-colour MEDIANCUT palette over frames that are about 99% navy, so it throws away every warm and cyan accent. I measured GIF frames 10, 25, 40 and 55: saturated source pixels (OKLab C > 0.06) drop from chroma 0.088-0.093 to 0.016-0.017, and no frame has a single warm palette entry. The amber commit language, the cyan SEAL sign and the worker's jacket all come out grey. (2) Screenshot 2 (Mara's alarm) stops mid-word at 'the alternative is a hearin'. capture_screenshots.gd waits SETTLE_FRAMES = 30 and never finishes the 300 chars/s typewriter. 02_briefing and 04_shift_log have the same fault. (3) Screenshot 3 is the false-green 'ACTOR 1/1' board (R3-01). (4) The cover's subject is two figures about 90 px tall, about 45 px at browse size. Its brightest, most legible element is the CCTV still that contradicts the clue (R3-03). Two of the five screenshots are text-only UI, and the holding row with DV-4 is never shown. (5) Web build: allow_hidpi is on and the web boot skips apply_display(). On a common 125% Windows laptop (DPR 1.25), a 1280x720 embed therefore draws the 640x360 game at a fractional 2.5x. Texels alternate between 2 and 3 device pixels, and the half-pixel camera rest no longer lands on whole pixels. Settings also stay on FILL after ESC leaves browser fullscreen. All of this is plausible from the code but needs a browser check. (6) The store copy contradicts the game. It says 'names you have already read somewhere else tonight', while shift three opens 'Nine days on from Ring B'. It calls Mara 'the one person who can prove she went in afterwards', but she refuses to prove anything. It tells web players 'F11 for full screen'.

EVIDENCE: - tools/build_trailer_gif.py: line 29 COLORS = 128, line 39 LANCZOS resize, line 50 strip.quantize(MEDIANCUT). The chroma figures were measured on build/store/project-forge-gameplay-640x360.gif against build/trailer/frame_*.png. Visual pair checked: GIF frame 40 shows grey stripes, a grey SEAL sign and a white-grey jacket.
- build/store/project-forge-screenshot-2-mara-alarm-1280x720.png is byte-identical to build/screenshots/10_mara_alarm.png (same MD5); the line is cut at ~(228-318,571).
- tools/capture_screenshots.gd:24 SETTLE_FRAMES, :67-82 _process; dialogue_panel.gd:127 is the reveal speed.
- build/store/project-forge-cover-315x250-check.png: the pair is ~45 px tall.
- project.godot sets no allow_hidpi override; main.gd:169-171 skips apply_display on the web; settings_service.gd:144-147 treats 2.5 as not near whole.
- docs/store/itch-page.md:45-49 (screenshot list), 88-90, 96-97 and 103.
- Merges ART-1, UX-3, ART-4, NARR-9 and WEB-1.

FIX PLAN: Do now (independent of the rest):
1. tools/build_trailer_gif.py:
  - Halve each frame with Image.NEAREST; the frames are exact 2x2 blocks.
  - Build the palette from MEDIANCUT (~200 colours) over the sample strip, plus ~56 fixed accents from tools/palette.py: the hazard, glass, rust and foliage ramps, UI_TOKENS and the cast's jacket and hair ramps. Quantize with no dither.
  - Next to the LIMIT_MB check, add a gate that fails when GIF chroma at source pixels with C > 0.06 is below 80% of the source's, or when any frame has no warm entry.
2. tools/capture_screenshots.gd _process: at SETTLE_FRAMES-6, next to _snap_camera, call main.dialogue._finish_reveal() while is_revealing(). _capture calls push_error if the dialogue is still revealing.
3. Check the web build. In Chrome DevTools at DPR 1.25 and 1.75, capture a frame of the exported web build and measure texel run widths. If they alternate:
  - split SettingsService.apply_display() into apply_stretch(), called at boot on every platform, and the window-mode half;
  - on the web, use CONTENT_SCALE_STRETCH_INTEGER when the canvas scale is ≥ 2, or set display/window/dpi/allow_hidpi.web=false (choose by the capture);
  - in _on_window_resized, reset _display to 'window' when DisplayServer reports windowed.
  Add Vector2i(1600, 900) to test_pause_and_settings._test_near_whole_scale. Check the transfer size in the Network tab before the page goes Public.
Do last (after R3-01, R3-03, R3-05, R3-07 and R3-08 have landed):
4. capture_golden.gd STORE_SHOTS: re-stage key_cargo with the auditor at the empty cradle, facing along the melt line, and the capture-only pool as the key light. build_cover_image.py: crop ~315x250 around the pair from cover_mara and upscale it 2x (nearest) to 630x500, so the pair is ~190 px tall. Keep today's wordmark band.
5. Re-run capture_screenshots.gd, capture_trailer.gd with build_trailer_gif.py, build_title_art.py, build_cover_image.py, build_store_banner.py and package_store_assets.py.
6. After the founder says yes, apply the screenshot set and order and the docs/store/itch-page.md copy edits.

ACCEPTANCE: - build_trailer_gif.py prints and gates:
  - a chroma ratio ≥ 0.80 on every sampled frame (0.18 today);
  - at least one palette entry with R ≥ B+20 in every frame;
  - a file of 3 MB or less.
- The re-shot 02, 04 and 10 are captured with dialogue.is_revealing() false (the tool asserts it). Store screenshot 2 ends on the last word of Mara's line.
- Store screenshot 3 shows only green tabs whose valid_evidence_count meets the minimum (R3-01's test): the pictured board would file.
- Cover: each figure is at least 80 px tall in the 315x250 check. art_metrics plates on the cover find the pair's pool as the brightest 40x40 cell, not the CCTV.
- Web: at DPR 1.25 and 1.75 the captured texel runs are uniform, or the frame is letterboxed at an integer scale. test_pause_and_settings is green.
- After the founder's yes, itch-page.md no longer uses 'tonight' for the whole run or 'F11' for web, and 'prove she went in afterwards' is gone.

SKEPTIC(holds=True): Verified. build_trailer_gif.py uses 128 colours (line 29), LANCZOS (line 39) and MEDIANCUT over a strip that is mostly navy (line 50). I reproduced the loss: on GIF frames 10, 25, 40 and 55, saturated source pixels (OKLab C > 0.06) drop from chroma 0.088-0.093 to 0.016-0.017, a ratio of 0.18, and no frame contains a colour with R ≥ B+20. Frame 40 side by side shows grey stripes, a grey SEAL sign and a grey jacket. capture_screenshots.gd:24 and 67-82 capture after 30 frames while the 300 chars/s reveal is still running. 10_mara_alarm, which is store screenshot 2 (same byte size), ends 'is a hearin'. 02_briefing ends 'reconcile BIO-6 ag'. 04_shift_log stops after two sentences. Store screenshot 3 is the false-green board from R3-01. On the cover the pair is about 94 px tall at 630x500 (about 47 px in the 315x250 check), and the CCTV still is its most legible text. In itch-page.md, 'tonight' (lines 96-97) contradicts the ch3 briefing 'Nine days on from Ring B', and 'F11' is at line 103. The web DPR point is plausible from the code only: canvas_resize_policy=2, no allow_hidpi override, boot skips apply_display, and near_whole_scale(1600x900) is false. The plan rightly makes it check-first. The item needs the founder's decision, as the plan says.

SHARPER FIX: (a) Re-running the capture will not by itself give 'a board that would file'. capture_screenshots.gd:111 stages 'mara' in ACTOR, so change the staging to _place('actor','command_access'); all four clues are collected by then. (b) Rather than calling the private _finish_reveal(), wait until not dialogue.is_revealing() with a frame cap, and assert it. The ▼ then comes out in its natural state. (c) Web: at DPR 1.25 a 1280x720 embed is 1600x900 device pixels, so the only whole-texel option is integer 2x letterboxed inside it. allow_hidpi.web=false only hands a 1.25x smoothed upscale to the browser. Prefer integer stretch on the web whenever the scale is 2 or more and not near-whole.

## R3-05 [major/M] At the fitting: the light and the prompt point to the next step, the HUD says how a shift ends, a refused press gets an answer, and the worker stops walking in place
LENSES: ui-ux,feel-sfx
FOUNDER: False 

PROBLEM: (1) _light_objectives gives the warm 'current' pool to the first open duty's target even when that target is locked. In ch1, after two duties, the brightest pool sits on the CCTV MONITOR, whose prompt reads 'NOT YET — SOMETHING ELSE COMES FIRST' (inspect_camera requires mara_questioned). Mara, the actual next step, gets no pool. Ch2 does the same with the INDEX TERMINAL, which requires rask_questioned. Ch3's first press on DV-4 is a dead 'NOT YET'. (2) Each duty list names 3 of the ~6 required steps. Ch1 leaves out Mara, the second CARGO TERMINAL visit (recover_audit) and filing. Ch2 leaves out Rask and the SAMPLE BAY. Ch3 leaves out the ARCHIVE INDEX and Holm. Once the three boxes are ticked the HUD looks finished, and nothing says a shift ends at the board's FILE tab. (3) E at a blocked, spent or closed target starts the reach, then nothing happens: no sound, and the bracket does not move. request_target's false return is ignored. (4) The worker's animation follows the input, not the motion. Pushing into a console, wall or person plays the full 18-fps stride, with footsteps and dust, while the body stands still. Since the commit targets are solid fittings, this happens at nearly every interaction. The body uses Godot's default grounded (platformer) motion mode. (5) The bracket's FREE cyan (0.157,0.843,0.816) is not UiPalette.FREE, the cyan the glint and the prompt use.

EVIDENCE: Checked. main.gd:1048-1075 (_light_objectives); main.gd:1571-1573 (the blocked prompt). The dependency chains are in content/chapter_1-3.json: inspect_camera requires mara_questioned, read_index_terminal requires rask_questioned, walk_holding_row requires clearance_logged, and submit_report requires audit_recovered / bay_opened / holm_questioned. build/screenshots/07_holding_row.png shows DV-4 bracketed at ~(785-880,312-392) with 'NOT YET — SOMETHING ELSE COMES FIRST' at ~(430-850,646). hud.gd:157-176 writes the duty lines only. main.gd:654-655 ignores request_target's return. player_controller.gd:66-78 animates from the input direction, and :117-124 plays steps on the stride. scenes/player.tscn sets no motion_mode. target_marker.gd:40-45 hardcodes the colours. Merges UX-4, FEEL-4 and FEEL-2.

FIX PLAN: 1. main.gd: _next_step(action), the helper from R3-01. For each required flag that is missing, find the interaction whose `set` provides it. Return it if its conditions are met; otherwise recurse, guarding against cycles.
2. _light_objectives: the 'current' pool goes to the target of _next_step for the first open duty's completing interaction, or for submit_report once every duty is ticked. The locked duty target moves into 'open' (dim).
3. Blocked prompt: 'NOT YET — ' + TARGET_VERBS[kind of the next step] + ' ' + _anchor_name(next target) + ' FIRST', e.g. 'NOT YET — TALK TO MARA VALE FIRST'. If no step is found, keep today's line.
4. hud.show_duties(duties, flags, filing_ready): once submit_report's conditions are met, or report_only is set, add a fourth line 'File the report' with the board keycap (B, or Y on a pad). Closed targets read 'THE SHIFT MOVED PAST THIS · B FILE THE REPORT'.
5. Refusal: when request_target returns false, _on_interaction_requested calls player.cancel_reach() and _target_marker.refuse(). The bracket's corners move ±1 world px four times at 45 ms, then fade to the locked colour over 0.3 s; under the steady camera only the colour changes. Play R3-10's ui_refuse cue if ResourceLoader.exists, otherwise nothing.
6. Acquire: on a new target, the corners start 2 world px out and step in 1 px a frame. Skip this under the steady camera.
7. TargetMarker.COLORS and TimePulse.COLOR come from UiPalette: COST, FREE, DIM for locked and FAINT for spent.
8. player_controller._physics_process: after move_and_slide, compute moved = get_real_velocity().length(). Walk only when moved > speed*0.2, and advance _anim_clock by delta*WALK_FPS*moved/speed. Facing still comes from the input, and steps and dust follow the stride. Set motion_mode = MOTION_MODE_FLOATING in scenes/player.tscn.

ACCEPTANCE: - New tests/test_wayfinding.gd, over every registered chapter:
  - after the actions that tick the first two duties, the target Main passes to AutoLights.set_objectives as current has _target_state == 'commit';
  - the blocked prompt reads exactly 'NOT YET — TALK TO MARA VALE FIRST' at the ch1 CCTV and 'NOT YET — TALK TO DR. SOFI RASK FIRST' at the ch2 index terminal, and names the TRANSFER TERMINAL at ch3's CELL 7 at action 0;
  - once submit_report's conditions are met, the duty text has a fourth line 'File the report';
  - interact at a blocked target spends no action, player.is_reaching() is false on the next frame, and the marker's refused time is set.
- tests/test_player_controller.gd, new _test_blocked_walk: holding move_up into a StaticBody2D for 30 physics ticks starts no footstep and leaves the sprite on an idle column; sliding along a wall advances the stride at no more than the real-speed ratio.
- WALK_AUDIT (tools/playtest_walk.gd) stays 18/18 with FLOATING. test_player_wiring and test_room_reachability are green.
- test_ui_palette: the marker's FREE equals UiPalette.FREE.
- The re-shot 07_holding_row shows the named prompt.

SKEPTIC(holds=True): Verified. main.gd:1048-1075 gives the 'current' pool to the target of the first open duty. After log_seal and reconcile_manifest, that is surveillance_station, whose inspect_camera requires mara_questioned, so its prompt is 'NOT YET — SOMETHING ELSE COMES FIRST' (main.gd:1571-1573). Ch2 does the same with index_terminal, which requires rask_questioned. The duty lists name 3 of about 6 required steps: ch1 leaves out question_mara, recover_audit and filing; ch2 leaves out question_rask and open_sample_bay; ch3 leaves out resolve_concordance and question_holm. hud.show_duties (hud.gd:157-176) never mentions filing. main.gd:654-655 discards request_target()'s return. player_controller.gd:72-78 animates from the input, so pushing into a solid plays the stride and footsteps. player.tscn sets no motion_mode, so the body is GROUNDED, and every room instances it, so one edit reaches all rooms. target_marker.gd's FREE colour (0.157,0.843,0.816) is not UiPalette.FREE (0.549,0.878,0.902), and time_pulse.gd hardcodes its colour. The plan is sound, with two gaps below.

SHARPER FIX: Make the closed-target suffix conditional. _target_state() returns 'closed' for any action that is forbidden but not blocked, for example ch2's press_rask once trace_return_line has set side_channel_spent at action 2, when filing is still four steps away. Append '· B FILE THE REPORT' only when submit_report's conditions are met, using the same filing_ready flag as the HUD's fourth line. When _next_step resolves to submit_report (target 'report_panel', which has no room anchor), set current to '' so no pool is left on a finished fitting.

## R3-06 [major/M] The words: fix the house-rule and continuity errors now; make the story changes to the good ending, Mara's alarm, the side channels and the cell numbers on the founder's word
LENSES: narrative-puzzle
FOUNDER: True Round 3 found story text that contradicts the game. May we make these edits? Say yes to all, or name the numbers you want. (1) The good ending credits Ester Holm and her archive instead of a 'surveillance technician' and 'surveillance deck' that never appear; optionally we also add one line from Mara to that ending. (2) One free read in the Holding Row mentions the 90 seconds missing from the row camera at 02:41, so that Holm's later claim has a setup. (3) Mara's alarm line stops repeating the four signatures that the optional 'stay with Mara' scene reveals. (4) The three optional scenes show their best lines — Ilyan's family on the berth receipt, Rask raising the dose, the return-line key — which are written today but never shown. (5) The holding-row cell plates run in order (DV-4 stays in cell 7), and the walk text names a cell that exists instead of 'cell 4'. (6) Small consistency fixes: the 'board over the lock' at the end of shifts one and two, Adeyemi's two job titles, and the bad ending's 'in your own words' line. The exact wording is in R3-06.

PROBLEM: Part A (errors; no decision needed):
- Rask is 'she' in question_rask and 'he' in press_rask and rask_culls. The house rule is they/them.
- press_rask culls 'Bank C', which does not exist; the ring has Bank A and Bank B.
- 'An authorization layer' and the relation id 'authorized', which VERB_WORDS does not map and so reaches the board as is, break the British spelling ('authorisation cache', 'programme').
- endings.json:61 uses ' - ' where every other line uses an em dash.
- Ch1's title 'Cargo / Seal Breach' breaks the 'Place — Subtitle' pattern of the other two titles.
- camera_2314's source is 'Surveillance station', while the room calls it 'CCTV MONITOR'.
- The latent final_line fallbacks still say 'the end of the current build'.
Part B (story content; the founder decides):
- The good ending credits 'the surveillance technician' and 'the surveillance deck', neither of which ever appears. Ch3 establishes that the store Command cannot erase is Holm's archive (holm_trail, ask_holm_trail).
- Holm claims 'the ninety seconds missing off the row camera at 02:41', which nothing ever sets up.
- Mara's alarm line fires every time at action 3 and already says 'I have signed four… not on shift for two'. The first optional side channel (linger_mara) then repeats it, and the two give different spans ('since her transfer' vs 'in two years').
- The six side-channel clue bodies have no board node, so they are never shown. The best lines ('That is what it cost', 'answers by raising the dose') are lost.
- In the holding row, column A's plates read 08 above 07, and there is no cell 4, yet the walk text names 'Cell 4'. This is the chapter whose clue is a count that does not match.
- The ch1 and ch2 closings mention 'the board over the lock', which neither room has.
- Adeyemi changes job title without comment.
- The scapegoat ending says 'the finding you filed in Block G, in your own words' even after a records_forgery filing.

EVIDENCE: Checked. chapter_2.json:151, 274, 299; tools/build_growth_ring.gd:293 ('Rask at her bench'); chapter_3.json:139; 'authorized' at chapter_1.json:85, 124, 431 and chapter_3.json:88, 531; case_board.gd:23-27 (VERB_WORDS); endings.json:41, 61, 77 (store screenshot 5 shows the 'surveillance deck' line at ~(265-1015,548-592)); '02:41' appears only in chapter_3.json question_holm; chapter_1.json thresholds[0].npc_line, linger_mara and crew_ledger; case_board.gd:239 is the only reader of clue bodies; tools/build_backdrops.py:1030-1036 gives DV-4's pen 07 and numbers the rest from 08 in sort order; build/golden/store/14_room_holding_whole.png column A: 08 at ~(840-858,72-86) above 07 at ~(840-858,202-216); chapter_3.json walk_holding_row ('Cell 4 is a silhouette…'). Merges NARR-4, NARR-6, NARR-7, NARR-8 and NARR-10.

FIX PLAN: Part A (ship now):
- chapter_2.json:274 → 'Rask does not look up. Second growth is a forestry word, they say. It is not what a field does when it recovers. It is what stands there after the first thing is gone.'
- :299 → 'Rask kills the strongest third of Bank B while you watch and logs it as die-off. Fourth cull this cycle. A slower success, they say, is the only kind this ring survives — and they write tomorrow's die-off rate before tonight's is counted. They do not ask you to leave. They ask you not to round their numbers up.'
- :151 'He has been slowing' → 'Rask has been slowing'.
- build_growth_ring.gd:293 comment → 'at their bench'.
- chapter_3.json:139 'authorization' → 'authorisation'; case_board.gd VERB_WORDS gets 'authorized': 'authorised'.
- endings.json:61 ' - that was' → ' — that was'.
- chapter_1.json:3 → 'Cargo Bay C — Seal Breach'; camera_2314.source.label → 'CCTV monitor'.
- The three final_line strings and the main.gd:857 fallback → 'The shift record closes.'
- A lint in tests/test_content_loader.gd over every player-facing string in content/*.json:
  - no he/she/his/her/him in interaction texts that target rask, or in clue bodies that name Rask;
  - no 'Bank C';
  - no 'prototype', 'current build' or 'this build';
  - no 'authoriz';
  - no ' - ' used as a dash.
Part B (after the founder says yes):
- endings.json redirect.detail → 'Ester Holm's archive copies every write to a store Command cannot reach into. Everything you have is timestamped. Copied there, it stops being your word.'
- Redirect card 1 → 'Ester Holm does not ask what it is. She takes the log, checks the timestamps against her own, and files it by number in the store Command has never been able to reach into. It takes eleven minutes.'
- Optional new card after card 2: 'MARA: A hearing. Every modified badge in one room with Command, and this time it is Command that loses the rotation.'
- chapter_3.json read_row_board.text: append 'Under it, the row camera's log: ninety seconds missing at 02:41, filed as a media fault.'
- Ch1 thresholds[0].npc_line → 'There it is. That tone means the bay stops and somebody signs for the stop. My badge opened the cage, so the sheet comes to me, and they will want it signed before wake cycle.' In linger_mara, 'in two years' → 'since her transfer'.
- Side channels, in the text the player actually sees:
  - pull_berth_receipt adds 'Three berths: his wife and two children. Nothing on it is irregular. That is what it cost.' before 'You put it back…';
  - press_rask adds 'The programme reads the losses as underperformance and raises the dose.';
  - trace_return_line adds 'Whoever holds that key is measuring what the water carries out.'
- Cells: build_backdrops.pen_boxes numbers the pens in sort order, with DV-4's at PEN_FIRST_NUMBER (first = 7 minus the warm pen's index), so every column reads in order. walk_holding_row names the frosted cell by a number that is painted, and its count matches the painted cells. Rebuild the backdrops and life.json.
- Consistency:
  - ch1 chapter_end → 'The lamp by the seal has shown green all shift: BAY C · LANE 2 · CLEAR.'; ch2 → 'The index terminal has read the same thing all shift: …';
  - ch3's briefing makes the move deliberate ('Adeyemi again — they moved me with the stock. Nine days on from Ring B…');
  - scapegoat card 3 → 'The programme loses nothing. It was never short of stock. Block G said so, on a strip you released yourself.'

ACCEPTANCE: - Part A: the new test_content_loader lint passes (today it fails on chapter_2.json:151/274/299, chapter_3.json:139, endings.json:61 and the three final_line strings). test_text_fits_panels is green at TOLERANCE_PX 2.
- Part B:
  - a grep of content/ finds no 'surveillance technician' or 'surveillance deck';
  - '02:41' appears in a free read that comes before question_holm;
  - Mara's alarm line and linger_mara share no sentence;
  - each side channel's shown text contains its clue's payoff sentence;
  - a new test checks that every 'cell N' named in chapter_3.json is a number the builder paints, and that the plates in each column increase from top to bottom;
  - test_text_fits_panels is green, the ceremony column included;
  - if the final-choice screenshot is kept, it is re-shot.

SKEPTIC(holds=True): Verified. Ch2 uses the wrong pronouns for Rask: question_rask says 'She does not look up… she says' (line 274); press_rask says 'He kills… Bank C… his numbers' (line 299); rask_culls says 'He has been slowing' (line 151). 'Bank C' appears nowhere else; tools and content know only Banks A and B. The 'authorized' relation id reaches the board through verb_words, which has no entry for it, next to 'authorisation cache' and 'AUTHORISED'; chapter_3.json:139 says 'authorization'. endings.json:61 uses ' - '. Ch1's title is 'Cargo / Seal Breach'. camera_2314's source is 'Surveillance station', but the anchor's display name is 'CCTV MONITOR'. The ch1 and ch2 final_line fallbacks still say 'current build'. Part B: 'surveillance technician' and 'surveillance deck' appear only in endings.json, while holm_trail and ask_holm_trail establish Holm's archive. '02:41' appears only in question_holm. crew_ledger says 'since her transfer' and linger_mara says 'in two years'. The side-channel clue bodies are valid_for_report false and have no board node, so they are never shown. 14_room_holding_whole has 08 above 07 in column A, with plates running 07-20, while walk_holding_row names 'Cell 4'. Only ch3 has a board over the lock (ROW BOARD), yet the ch1 and ch2 closings mention one. Adeyemi is Ring Supervisor, then Block Supervisor.

SHARPER FIX: (1) Guard the source.label change. EvidenceRegistry._valid_record compares the whole source dictionary against the definition. A mismatch silently aborts the evidence restore while the chapter flags still restore, so a checkpoint saved mid-shift-1 would have spent interactions and no clues, and the shift could not be finished. This is harmless while the page is Draft, but either compare only source.kind and source.id, or leave that label and rename only the anchor. (2) The pens sort by column, and DV-4's pen is second in column A, so 'first = 7 − warm index' paints a 06. That falls in the crew-side range cont. 85 reserves ('numbered on from the crew's side'). Instead, make the top-left pen the empty one (the AutoLights empty_pen meta: paint and light only, no layout change). Column A then reads bare, 07, 08, 09, and numbering still starts at 07. (3) The ' - ' lint should skip digit ranges.

## R3-07 [major/L] Art: separate the darks with a luma check, keep the work the brightest thing, and repaint the props that read as the wrong object
LENSES: art-director
FOUNDER: False 

PROBLEM: (1) Value. Outside a light pool the rooms are 1-3 luma steps of near-black.
- Measured (Rec.709 luma, HUD masked): medians of 23.2, 22.7 and 19.7 in 03/06/07, and 16.2, 21.7 and 17.9 in the whole-room shots 12/13/14.
- The unlit deck in 12 at (400-520,470-560) renders at luma 8, 10 and 11: plates, seams and lips 1-3 apart.
- Mara at the establishing zoom (785-815,385-430) has a median of 20.5, against 22.6 for the deck beside her.
- The check that passed all this (art_metrics.capture_report:176, plate_report:200) measures max(R,G,B), which on these blue frames reads ~35 where luma is ~23.
- Causes: light_map.gdshader multiplies by ambients of ~0.3 and adds back only shadow_lift 0.08, and ROOM_STEEL's darkest steps sit close together.
(2) The bay's brightness order is wrong. With LAMP_THROW 42, the lamps' pools land on the pipe run, which becomes the brightest thing in the upper frame of 03, key_cargo, the title and the banner. The free-standing HAZ_V post frames nothing but keeps the brighter calm step.
(3) Props in the holding row read as the wrong thing, right beside ch3's key subject.
- The pen path (PEN_PATH_WIDTH 2.4) is a pale jagged streak that reads as a crack.
- The bedding pads are tan ovals with a dark hollow that read as bread rolls.
- DV-4's nest reads as a burnt hole.
- The ten MUSTER_PLATE tiles each show two lit squares, so together they read as a 3x2 grid of faces. They also glow COST amber (room_lighting LUMINOUS_TILES (1,3) 'muster' = (0.95,0.66,0.23)) although none is interactive. That breaks two house rules: warm light marks the work, and amber marks a cost.
- In the growth ring, the DOSING_WHEELs read as flowers.

EVIDENCE: The luma figures are my own measurements with the project's .venv and art_metrics' HUD mask; they match the art lead's. 07_holding_row: the faces grid at ~(290-480,275-400). plate_holding: the grid at ~(130-320,400-525), paths at ~(700-740,280-560), pads at ~(590-635,95-130) and ~(1150-1200,95-130), the nest at ~(820-890,255-320). room_lighting.gd:86 (muster), :126 MAP_GAIN, :130 VIGNETTE_CORNER, :133-134 LAMP_THROW/LAMP_ENERGY, :173 HERO_CURRENT, :181-182 PEN_LIGHT. light_map.gdshader:43 shadow_lift. build_backdrops.py: :570 PEN_PATH_WIDTH, :1766 _bedding, :1779 _nest. The pipe run is at ~(780-1280,125-160) in 03, at (480-1250,210-250) in key_cargo, and forms the bottom band of the banner. The HAZ_V post is at ~(650-695,305-495) in 03. Merges ART-2, ART-8 and ART-6.

FIX PLAN: Work in this order, keeping all light on the world grid: no smooth per-screen-pixel light (TECH-01).
1. tools/art_metrics.py:
  - capture_report and plate_report measure luma (the existing _luma, Rec.709) instead of max(R,G,B).
  - New TARGETS: median 28-38, p99 ≥ 170, corners ≤ 14.
  - Add a 'deck separation' check for whole-room shots: the three most common luma values in a named unlit deck window are at least 4 apart.
  - Add a 'cast floor' check: a named NPC's median is at least the deck median + 8.
2. Props, as paint in build_backdrops.py:
  - the pen path becomes a 5-7 texel soft band one step lighter, with broken edges (value noise) and the grooves scuffed out under it;
  - _bedding becomes a rectangular quilted pad with a stitched border and a lit top edge, with no dark centre;
  - _nest becomes straw strands (warm 2-4) radiating from a shallow hollow no more than one step below the heap;
  - a new muster_plates() pass repaints each (1,3) cell with one lamp instead of two;
  - dosing_station's wheels become a ring, four spokes and a darker hub.
  In room_lighting, LUMINOUS_TILES (1,3) becomes cold (0.62,0.72,0.91) at 0.15 or less, or is removed.
3. The bay's brightness order:
  - make LAMP_THROW per room (56 in cargo), or drop cargo's LAMP_ENERGY from 0.9 to 0.5, so the pools fall on open deck;
  - paint the top step of cargo's pipe run one step down (the inverse of bank_lips);
  - calm_hazard takes the free-standing HAZ_V post to hazard_calm 1-2 whatever its distance from an anchor.
4. Lift the night:
  - multiply each room's AutoLights ambient by 1.35-1.5 and keep its hue (cargo (0.29,0.31,0.44) → ~(0.41,0.43,0.62));
  - raise shadow_lift from 0.08 to ~0.14 and lower VIGNETTE_CORNER from 0.70 to ~0.55, so the corners stay dark;
  - raise HERO_CURRENT, PEN_LIGHT, WARM_PEN_LIGHT and BANK_ENERGY by ~1.3x (or MAP_GAIN from 2.0 to 2.5) so the work stays the brightest cell;
  - give the cast a floor: a 1-texel rim on the emissive layer at the establishing zoom, or Mara's key light from 0.1 to ~0.3 with her hair still below the CCTV's luma (the cont. 87 rule).
  If deck separation still misses 4 luma, respace ROOM_STEEL's four darkest steps to at least 0.045 OKLab L apart and rebuild the backdrops.

ACCEPTANCE: - art_metrics (luma):
  - medians of 28-38 in 03/06/07, with corners ≤ 14;
  - medians ≥ 22 in 12/13/14;
  - deck separation in 12 at (400-520,470-560): the top three values at least 4 luma apart;
  - Mara in 12 at least 8 above the deck around her.
- art_metrics plates: the subject is still the brightest 40x40 cell in 08_plate_bay, 09_plate_ring and plate_holding. In 03 and key_cargo, the pipe run's mean luma is at most 0.6 × the subject pool's.
- art_metrics backdrops passes: the moss checks, ≤ 64 colours and 100% uniform 2x2.
- test_pen_lights is updated: the muster light is not within 30° of COST's hue. test_room_life and test_art_assets are green.
- The re-shot 03/06/07 keep at least 95% of the 4-px world grid uniform.
- Before/after pairs of 03, 06, 07, 12, 13, 14 and plate_holding are saved under build/golden/r3/.

SKEPTIC(holds=True): My measurements reproduce the numbers. Rec.709 luma medians are 23.2, 22.7 and 19.7 in 03, 06 and 07 (HUD masked), and 16.2, 21.7 and 17.9 in 12, 13 and 14. The unlit deck window in 12 (400-520, 470-560) is dominated by luma 10, 11 and 8. Mara in 12 has a median of 20.5 against 22.6 for the deck beside her. art_metrics.py:176 and 200 measure max(R,G,B), which reads 35, 32 and 35 on the same frames. room_lighting.gd:86 lights MUSTER_PLATE (1,3) in COST's exact amber (0.95,0.66,0.23). 07 and plate_holding show a 3x2 grid of two-eyed plates, pale jagged pen paths, tan bedding ovals and a dark nest. Claim (2) is overstated. In 03 the seal pool is still the brightest 40x40 cell (luma 127, against 112-113 for the pipe). In key_cargo the gallery window (113) and the containers (129) are brighter than the pipe run (94). The pipe is the longest bright band, not the brightest thing. The global lift also reopens a documented decision: cont. 69 recorded 'darker rooms by design', cont. 81 'noted, not chased', and in cont. 83 and 85 every brighter night broke the brightness order or the corners.

SHARPER FIX: Split the item. Land now, as S work with little risk: a cold muster light at 0.15 or less (or none) and one lamp per plate; repaints of the paths, bedding, nest and dosing wheels; the HAZ_V post at calm step 1-2; the cargo pipe run's top step one step down; and art_metrics switched to luma, with the deck-separation and cast-floor checks. Gate the night lift (ambients ×1.35-1.5, shadow_lift, MAP_GAIN or hero lights ×1.3) behind before/after pairs shown to the founder. Try the targeted levers first: respace ROOM_STEEL's four darkest steps and apply shadow_lift only below the ambient. That goes straight at the 8/10/11 deck without reordering the work. Give Mara her floor through her key light (0.1 to about 0.3, hair still below the CCTV's 208) rather than an emissive rim, which would glow above the light map in the dark.

## R3-08 [major/M] The commit moment and the shift's bookends: one stamp, a beat, then the words; no camera lurch; each cue with its picture; the bay stops when Mara says it does
LENSES: feel-sfx,ui-ux
FOUNDER: False 

PROBLEM: (1) The game's signature act happens about 21 times a run and is the centrepiece of the store GIF. It lands in one frame as a pile-up: stamp.wav (-30 dB, 88% of its energy under 120 Hz, so inaudible on laptops), time_advance's two sine dings (880 then 620 Hz, -12 dB), clue_acquired's glide (-10 dB), the log box's ui_open, and on thresholds warning.wav as well. The designed impact is a 0.5-px kick for 2 frames, +10% light for two frames and a 1-px elastic jolt, and the log box swamps all of it. (2) Every line that opens (about 30 a run) lifts the camera 26 world px (~104 px at 720p) and drops it back again, even for a wall fitting that already sits above the box. In build/trailer frames 24 to 30, the whole frame rises about 50 canvas px while the ring expands. (3) The evidence cue and caption fire at the commit, but the card stays hidden until every queued line closes, 5-20 s later. The klaxon's caption is raised under the log box as it opens; set_lower_band_hidden hides it, and it usually expires unseen. (4) UiMotion.pop scales every panel from 0.98 to 1 about its centre for about 8 frames, which draws pixel text off the 2-px grid. Cont. 89 enforced the grid for ceremonies only. (5) When a report is filed, the time pulse lands on whichever fitting was focused last. (6) Bookends: the chapter card draws 'SHIFT n' and its rule in COST amber, the same amber cont. 92 took off the ceremonies. 'PROGRESS SAVED' (2.15 s, on HUD layer 1) plays entirely under the card (layer 30, 2.4 s + 0.6 s). RUN_CERT takes its advance shot on the same tick, so the card has never been reviewed. (7) Mara says 'That tone means the bay stops', yet the belt keeps creeping at 8 px/s through both thresholds, because room_life.gd has no alert input.

EVIDENCE: I measured the levels myself (loudest 50-ms RMS plus the gain the code plays each cue at). main.gd:676-694, 992-997, 1002-1024, 1114-1129, 1133-1143 and 1146-1161; presentation_events.gd:12-18; room_camera.gd:21, 154-156 and 159-164; main.gd:1417-1424 (_frame_dialogue); build/trailer/frame_024-030 (checked tiled); hud.gd:296-311 and 409-420; ui_motion.gd:32-44; chapter_card.gd:25, 48 and 51; main.gd:969-970; tools/playtest_run.gd:107-111, which shows the old room at 0/7 in run_cert/04 and 07; room_life.gd:102-109; chapter_1.json thresholds[0]. Merges FEEL-1, CAM-1, SND-2, UI-1 (the pop), UX-10, CAM-2 (card, toast, capture) and one slice of FEEL-3 (the belt).

FIX PLAN: Every new motion goes through the steady-camera setting (Main._apply_motion_setting) and moves in whole texels.
1. Add commit.wav to tools/generate_prototype_audio.py as an SFX job only (see R3-10's music guard): a 4-ms click, a 30-ms noise chunk through a 220-320 Hz resonance, and a 15-ms paper slap at 1.5-4 kHz, with ≤ 55% of its energy under 120 Hz. TimeAdvanceCue plays it; keep the node name, because 16 harnesses list it. Drop the separate stamp one-shot in _on_committed.
2. The beat, in a live tree only (headless runs are unchanged). After a commit, present the SHIFT LOG line as today, so tests and the log see it at once. Hold the panel at modulate 0 with its reveal paused for 0.35 s, and set camera.dialogue_open only after the hold. The stamp, the ring, the pip flash and the light answer first.
3. Threshold commits play only the klaxon, 0.25 s after the stamp, via a SceneTreeTimer in a live tree. No time_advance or clue cue plays, matching the caption policy in test_accessibility_contract.
4. _punch eases down with TRANS_EXPO and back with TRANS_SINE (no elastic overshoot). Drop _flash, since the room's throb already carries the colour. room_lighting._apply_objectives tweens the hero-pool energies over 0.6 s.
5. Camera: room_camera takes the subjects' world rects, meaning the player's sprite plus either the speaking NpcPresence's sprite or the focused target's frame_rect. It lifts by clamp(subject_bottom + 6 − (view_bottom − PANEL_WORLD), 0, 26), snapped to half a world pixel, and extends limit_bottom only when it lifts.
6. Evidence: hud emits evidence_shown when the card starts to slide in, and Main plays ClueCue and the clue caption at that moment (with a has_signal check for the headless stub). While a dialogue is up, the caption plate moves above the box's top edge (canvas y ≈ 228, right-aligned, clear of the name tab) instead of hiding, and its clock keeps running.
7. UiMotion.pop: no scale. Use the alpha fade plus a 3→0 canvas-px rise in whole steps over 0.12 s.
8. Filing: _time_pulse returns early when the marker is hidden. report_canvas stamps 'FILED' (wide caps in a 1-px COST box) on the chosen card for 0.45 s before the panel hides; this runs in a live tree only, and headless runs hide the panel at once.
9. Bookends: chapter_card.gd draws the label and rule in UiPalette.HEAD and the title in INK. Show 'PROGRESS SAVED' when the card emits lifted. tools/playtest_run.gd waits about 30 frames after advance_to_next_chapter, then shoots the card and the briefing under it.
10. Add RoomLife.set_alert(level), called from Main._apply_room_alert. In the bay, the belt eases from 8 to 0 fps over about 1.2 s, in whole frames, at level ≥ 1 and stays stopped; under the steady camera it stops at once. The other rooms' reactions and the new alarm cues are left for R4.

ACCEPTANCE: - The re-captured trailer (tools/capture_trailer.gd): across the seal commit, the player's screen y moves ≤ 8 px between the commit frame and six frames later (~100 px at 1280x720 today). The SHIFT LOG box is absent for at least 3 frames after the commit frame while the ring expands.
- New tests/test_room_camera.gd: a line at the seal, with the player below it, gives a lift of 0; Mara 30 world px south of the player gives a lift above 0 that is a multiple of 0.5.
- test_accessibility_contract:
  - on a threshold commit only WarningCue starts; TimeAdvanceCue and ClueCue stay silent;
  - ClueCue starts when hud.evidence_shown fires, not at the commit;
  - a caption raised while a dialogue is open is visible.
- A test shows UiMotion.pop leaves scale == Vector2.ONE on every frame; a capture taken mid-open is 100% on the 2-px grid.
- test_ui_palette: the chapter card's label and rule are UiPalette.HEAD. The toast is visible after card.lifted. RUN_CERT has frames of the ch2 and ch3 cards and briefings.
- test_room_life: after set_alert(1), the bay's belt frame stops advancing within 1.5 s (at once under the steady camera).
- commit.wav passes the generator's band check.

SKEPTIC(holds=True): Verified. My measurements of the cue levels agree. At the commit, main.gd:996 plays stamp.wav at -6 dB (-29.7 dB as played, 88% of its energy under 120 Hz). TimeAdvanceCue plays at -12.4 dB, ClueCue at -9.7, WarningCue at -11.6, and dialogue.present's UiMotion.pop adds ui_open, all at once. room_camera._aim adds PANEL_WORLD/2 = 26 world px whenever dialogue_open is set (main.gd:1423), and I measured a 108 screen-px shift between trailer frames 24 and 30. hud.set_lower_band_hidden hides the caption label while any line is up, and its 4.0 + 0.8 s tween keeps running, so '[Amber klaxon…]' and '[Evidence added]' expire unseen. ui_motion.gd:37 scales panels from 0.98 to 1. chapter_card.gd:25, 48 and 51 draw 'SHIFT n' and its rule in COST. The 2.15 s PROGRESS SAVED toast on HUD layer 1 plays under the 3.0 s card on layer 30. run_cert/04_ch2_advance_toast.png actually shows the cargo bay with ch1 duties at 0/7, so the card has never been captured. room_life.gd has no alert input. The plan is good; three points need settling.

SHARPER FIX: (1) Step 3 says the klaxon plays '0.25 s after the stamp', but step 1 makes TimeAdvanceCue the stamp and the acceptance keeps TimeAdvanceCue silent on thresholds. Pick one. I recommend commit.wav on every commit, thresholds included, then the klaxon 0.25 s later, and write test_accessibility_contract that way. (2) During the 0.35 s hold, the transparent panel still receives ui_accept, because dialogue_panel._unhandled_input finishes or dismisses the line. A fast press would then dismiss a line nobody saw. A press during the hold should end the hold and show the whole line, as the veil already does. (3) Compute the lift from the dialogue box's real top edge, not PANEL_WORLD, since R3-09 makes the box grow with the text size.

## R3-09 [major/M] TEXT SIZE at 125% and 150% keeps every line and every plate
LENSES: ui-ux,qa-release
FOUNDER: False 

PROBLEM: The accessibility setting cuts written lines and breaks the HUD, and no test covers it. Only the HUD and the dialogue scale (main.gd:1517-1522). The dialogue box grows by a fixed (s−1)×96 px, while wrapped text grows faster. Measured with the forge_pixel.fnt advances and dialogue_panel's own layout rules (two leads and my own estimate agree):
- ch1's briefing plus its time rule needs 9 lines × 18 = 162 px against 142 at 150%, so the game's only tutorial sentence loses 'forward.';
- ch1's conclusion needs 135 px against 118 at 125%, and 162 against 142 at 150%, so Mara's last line is lost;
- at 150%, ch3's conclusion loses Holm's 'Put the number in.'
hud_canvas.gd:79 measures the state line at 12 px, while hud.gd:450-456 sets it to 15 or 18 px. At 150%, 'ACTION 6 — Archive access flagged; block sealed' runs to x ≈ 702 (at 720p) over a plate that ends at ≈ 504. The prompt chip keeps a 17-px plate and a 12-px keycap under 18-px words. The duty plate grows down over the evidence card's y of 60. tests/test_text_fits_panels.gd measures only at 12 px.

EVIDENCE: dialogue_panel.gd:277-285 (set_text_scale), ~478-481 (height = BOX_HEIGHT + (s−1)*96) and 562-568 (column_width); hud.gd:445-456; hud_canvas.gd:72-85 (_draw_status measures at 12) and 190-197 (chip plate 17 px, keycap 12); hud.gd:389 (card at y 60); settings_service.gd:34 TEXT_SCALES [1.0, 1.25, 1.5]; tests/test_text_fits_panels.gd:22 TOLERANCE_PX 2 and :253-270 (_check_dialogue at the authored size only). Merges UX-8 and A11Y-1.

FIX PLAN: 1. tests/test_text_fits_panels.gd: loop _check_dialogue and the ceremony column over SettingsService.TEXT_SCALES, at font size roundi(12*s) and with dialogue_panel's own box and column formulas, exposed as shared static helpers the way column_width already is. The test must fail first on the three strings above.
2. dialogue_panel._layout: size the box from the measured body height at the current scale (font.get_multiline_string_size at the column width) plus padding, capped at about 190 canvas px. Past the cap, the body scrolls with the ▼ marker, and scroll_active is on only then. At 1.0 the layout stays exactly as it is today.
3. hud_canvas._draw_status: measure ACTIONS, the count and the state line at state_label.get_theme_font_size('font_size'), and scale the plate height and the segment baseline with s. Draw the prompt chip and its keycap at target_hint's size, and the duty plate at duty_label's size. hud.show_evidence places the card at y = max(60, duty plate bottom + 6).
4. Keep three sizes, since the store page promises three. The 12-px bitmap drawn at 125% lands on 2.5 screen px per texel and its strokes come out uneven; a native larger cut from tools/generate_pixel_font.py is noted for R4.

ACCEPTANCE: - test_text_fits_panels passes at 1.0, 1.25 and 1.5 for every dialogue, briefing, conclusion and ceremony string, with TOLERANCE_PX still 2.
- tests/test_pause_and_settings._test_text_scale: at 1.5 the status plate is at least as wide as the state text at 18 px + 10, for every threshold line in all three chapters. At 1.0 the plate and box rects equal today's values.
- Captures at 150% (10_mara_alarm and a ch3 lockdown HUD): a crop script finds no text pixel outside its plate, and the evidence card does not overlap the duty plate.

SKEPTIC(holds=True): Verified. main.gd:1517-1522 scales only the HUD and the dialogue. dialogue_panel.gd:481 sets height = 108 + (s−1)×96, so the body gets 118 px at 125% and 142 px at 150%. I simulated the wrapping with forge_pixel.fnt's advances (lineHeight 12; the import's scaling_mode=2 lets the font scale) and it reproduces the cuts. Ch1's briefing plus time rule needs 9 lines × 18 = 162 px against 142 at 150%. Ch1's conclusion needs 135 px against 118 at 125%, and 162 against 142 at 150%. Ch3's conclusion needs 162 against 142 at 150%. Ch2 fits. hud_canvas.gd:79 measures the state line at 12 px while hud.gd sets 15 or 18. At 18 px, 'ACTION 6 — Archive access flagged; block sealed' ends at about x 700 at 720p over a plate that ends at 504, which I also reproduced. The prompt chip plate is a fixed 17 px with a 12 px keycap. test_text_fits_panels measures only at the scene's 12 px.

SHARPER FIX: column_width() chooses the width from the height, and the plan makes the height depend on the width, so fix the order. The width is MEASURE×s unless the text at that width needs more than the capped height, in which case it is the full box width. The height is the measured lines at the chosen width plus padding, capped. Make the fit test use the same helper. Pass the resulting box top to the room camera (R3-08) so speakers still clear a taller box. The board and report never scale (main.gd:1514-1516) although the store page promises three text sizes. Record that as a known gap for R4, or in itch-page.md.

## R3-10 [major/M] SFX that laptop speakers can play: audible footsteps and UI, the prototype beeps retired, sound on the decisive screens, and a level check
LENSES: feel-sfx
FOUNDER: False 

PROBLEM: Measured as played (loudest 50-ms RMS plus the gain the code uses):
- the 2026-08-26 prototype sine cues are loud: time_advance -12.4 dB, clue_acquired -9.7, warning -11.6, board_ready -12.0;
- everything else is quiet: stamp -29.7, board_pin -34.8, ui_open -36.5, footsteps -41/-42 (StepPlayer at -12 dB) and board_tick -50.
60% of the footsteps' energy and 88% of the stamp's sits under 120 Hz, which laptop speakers do not play. generate_prototype_audio.py has no band check, unlike generate_prototype_music.py:282-283. In a browser, then, walking, the board and the menus are silent, and the loudest things are sine beeps. The decisive screens have no sound at all:
- the final choice: moving, a locked door and the commit;
- the report: moving, arming and filing;
- the pause menu's moves. The tree is paused while it is open, so the volume rows cannot be judged by ear.
Closing the board with ESC plays nothing, while closing it with B plays ui_close.

EVIDENCE: I measured with numpy on assets/audio/*.wav and with the gains in scenes/player.tscn:52 (volume_db -12), case_board.gd:143/183/186, title_screen.gd:110/133, main.gd:996 and ui_motion.gd. final_choice.gd:105-131, report_panel.gd:97-129 and pause_menu.gd:298-362 play no cues. case_board.gd:165-167 closes on ESC without a cue, and main.gd:649 plays ui_close for B. tools/generate_prototype_audio.py:283-400 holds the cue functions. Merges SND-1 and SND-3; the tape loop is deferred.

FIX PLAN: 1. Protect the locked music. Give generate_prototype_audio.py an --sfx-only mode, or split the SFX jobs into their own entry point, so the ambiences and tension beds are never rewritten. Record the MD5 of every assets/audio/*.ogg before and after.
2. Re-voice in the generator:
  - footstep_a/b become a 5-ms heel click (1-3 kHz) over a short plate ring (250-500 Hz); per-room sets are optional, chosen by a footstep_set meta read in PlayerController._step;
  - board_tick, board_pin and ui_open/ui_close get a 400-900 Hz body;
  - retire time_advance's sine dings (R3-08's commit.wav replaces them), and re-voice clue_acquired and board_ready without out-of-key sines; any pitched part sits on A or E;
  - copy the music generator's band check onto every SFX job: ≤ 55% of the energy under 120 Hz and ≥ 40% in 120-1000 Hz.
3. A new UI set, played through UiMotion.cue on the SFX bus:
  - ui_move: report, final-choice and pause-row moves and value nudges;
  - ui_arm: the report's first ENTER and the pause menu's R;
  - ui_refuse: a locked door, shared with R3-05's refusal;
  - commit_heavy: filing and the final decision;
  - UiMotion.closed on every ESC close (case_board.gd:165-167, the report's ESC).
  The pause menu's cue players use PROCESS_MODE_ALWAYS so they sound while the game is paused, and ui_move plays after each EFFECTS nudge.
4. tools/audio_metrics.py, next to art_metrics.py: for each cue, print the loudest 50-ms RMS as played (file RMS plus the volume_db at its call site) and its share under 120 Hz. Exit 1 when a cue misses its target: footsteps -30 ± 3 dB, UI ticks -32 ± 3, pins -26 ± 3, commit -18 ± 3, alarm -16 ± 3, board_ready -18 ± 3. Adjust StepPlayer (to about -4 dB) and the tick call sites to meet them.

ACCEPTANCE: - tools/audio_metrics.py exits 0. Today it would fail on the footsteps, the ticks, the pins and the three sine cues. Every SFX has ≤ 55% of its energy under 120 Hz.
- The MD5 of every assets/audio/*.ogg (music, tension beds and ambiences) is unchanged.
- A headless test: each of these adds an AudioStreamPlayer with the named stream under the panel:
  - ui_left/ui_right at the final choice;
  - ENTER at a locked door;
  - UP/DOWN and the first ENTER on the report;
  - a pause-row move;
  - ESC on the board.
- verify_export.py passes: every runtime audio path resolves.

SKEPTIC(holds=True): My measurements match the claim. As played, the loudest 50-ms RMS is: stamp −29.7 dB (88% under 120 Hz); footsteps −41.3 and −42.2 dB (60-63% under 120 Hz, StepPlayer at −12 dB); board_pin −34.8; ui_open −36.5 and ui_close −38.4, with their dominant energy at 17.6 and 20.8 kHz, effectively inaudible; board_tick −50.3. Against those, the sine cues play at time_advance −12.4, clue_acquired −9.7, warning −11.6 and board_ready −12.0. final_choice.gd, report_panel.gd and pause_menu._unhandled_input play no cues. case_board.gd:165-167 closes silently on ESC, while main.gd:649 plays ui_close for B. generate_prototype_audio.main() writes the ambiences and both tension beds in the same run as the SFX (lines 427-444), so the plan's --sfx-only guard is needed to keep the music lock.

SHARPER FIX: Put every SFX's playback gain in one table, for example a const dictionary in UiMotion or assets/audio/sfx_levels.json. Both the call sites and tools/audio_metrics.py should read it. Today the same file plays at −12 dB and −8 dB from different lines (case_board.gd:143 and 183), and a checker that keeps its own copy of the gains will drift. The pause menu's cue players already inherit PROCESS_MODE_ALWAYS (pause_menu.tscn has process_mode = 3, and UiMotion.cue adds each player as a child), so that step needs a test, not new code.

## Rejected or deferred

- **ART-5 � the rooms read as tile maps at the establishing zoom (props spread evenly, a graph-paper deck)** - The finding is valid, but it goes to R4. It is L effort, and gathering the crates and planters into stacks is a layout change that needs a relayout the founder approves (as in cont. 93). The whole-room view shows for about 4 s per shift, and no store shot uses it. R3-07's luma lift changes how that view reads first.
- **ART-7 � give each chapter its own light key (sodium / violet / clinical)** - Deferred. It re-tunes, by taste, lighting that R2 balanced by measurement (cont. 83, 85, 86, 91). Revisit it once R3-07's luma check exists. The one slip it found, the chapter card's COST amber, is fixed in R3-08.
- **ART-7 � end the run on a still of the ending's place under an 85% veil** - Rejected. It contradicts R2-09's settled rule (cont. 89) that the ceremony is a full opaque cover and nothing of the room stands behind a verdict.
- **ART-9 � glow fringes read as screen-door mesh** - Deferred and minor. The 50% checker fringe was a recorded lead-artist decision (the pixel_glow.gdshader header). Check it again on R3-07's re-shoot before changing a house style.
- **ART-10 � cut the portraits at 96 px, add a speck vote, rim Rask on one side** - Not this round. A 96-px cut is a 1.67 reduction of the 160-px masters, which reverses cont. 87's exact 2:1 rule and brings resampling back. The dialogue layout is built on FACE 80. Rask's all-round rim is a small R4 polish.
- **ART-4 option � a painted AI cover from brief C** - Not scheduled. AI art needs the founder's say, so it is a yes/no inside R3-04's question. The default is the in-engine 2x crop, which needs no AI and no money.
- **UX-9 � the CONNECTIONS tab is never read by filing or the endings** - True: report_service.gd ignores relations. But whether relations should count or the tab should go is a design decision, not a defect fix. After R3-01 the board no longer misreports what the slots count. Raise it with the founder in R4.
- **UX-7 � merge the three ON FILE cards into one and add an n/N counter** - Deferred as pacing polish. The part that reads as a bug, the closing card's false 'ENTER continue' and its retyping, is fixed in R3-02.
- **NARR-10(i) � present the time rule as its own card instead of inside the recorded briefing** - Deferred. It restructures the game's only tutorial line and the fit test around it, for low impact.
- **FEEL-3 beyond the bay's belt � drips, fans and chase stop, the cast startles, new belt_stop/bulkhead cues** - Deferred. It is M effort across three rooms plus new audio. The slice that fixes the contradiction in the story text (the bay's belt stops when Mara says the bay stops) is in R3-08.
- **CAM-2 � release the 4-s establishing hold on first movement; show the withdraw before the veil; crossfade the room tone** - Deferred. The briefing is modal, so few players walk during the hold, and the withdraw hidden under the opaque veil does no harm. The chapter card's colour, the hidden save toast and the missing capture are in R3-08.
- **SND-3 � tape_loop.wav under the recorded briefings** - Deferred: it is a new asset and a matter of taste. The decisive-screen cues from the same finding are in R3-10.
- **UI-1 � flash board lines and counts when a pin changes** - Deferred. R3-01 makes the board's counts and pin sound truthful, and motion on a pin is polish on top of that.
- **SND-1 note � tension_low/high carry 87-98% of their energy under 120 Hz** - Not scheduled because the music is locked. It is passed to the music's owner as information, and R3-10 adds a guard that keeps every .ogg byte-identical.
- **WEB-1 note � the browser fetches a 39.5 MB wasm plus an 8.3 MB pck, not the 17 MB zip** - For information only, not a defect. It is checked in the Network tab as part of R3-04's check before the page goes Public.
