# T28: making the case board real play (proposals only, no code)

Read at `claude/full-sell` 4512d68, 10/12/2026. Answers T20 risk 3: R4 scored player agency 5 and board as play 4 (docs/reviews/r4-story-eval.md:35), "the board checks nothing" and "the true conclusion is listed first and is the longest" (:45-46). Minh decides; nothing here is built.

## What the board does today (from the code)

- A card fits a slot by type (scripts/board/case_board_state.gd:46-62). It counts only in a slot its clue names (:95-127). The slot turns GREEN the moment the count reaches its minimum (scripts/ui/board_canvas.gd:407). Every pin gets a right/wrong answer at once, so trying cards until one turns green works.
- Links: the panel offers only the authored true links (scripts/ui/case_board.gd:236-238); add_relation refuses any other (case_board_state.gd:84-87). No wrong link is possible, and links affect nothing.
- Filing: the player picks one of 2-3 pre-written conclusions (content/chapter_1.json:463). can_submit checks only slot counts and held clues (scripts/report/report_service.gd:21-33), so every conclusion can be filed. The only judgement is at the end: the good door needs all canonical (scripts/core/ending_resolver.gd:48).
- So the player never makes a claim of their own and never learns that a claim was wrong.

## Reference mechanics (my words; sources at the end)

- **Obra Dinn**: the player writes each fate from parts (who, how, by whom). The game confirms correct fates only in batches of three, without saying which three. Lucky guessing is too costly, and a confirmation feels earned [1][2].
- **The Roottrees are Dead**: the player fills a family tree from separate facts (name, photo, role). Correct entries lock in a group; this is from community walkthroughs, and the exact unit is UNVERIFIED [3][4].
- **Shadows of Doubt**: the player pins evidence and draws their own threads. Then they answer a short case form: only the culprit is required, each correct optional field pays a bonus, and a wrong accusation costs money while the real culprit keeps going [5][6].

## Proposal 1: links the player draws, checked in threes (S-M)

- **Mechanic:** offer any card, a verb and a card, wrong links included (e.g. "Mara AUTHORIZED Bay C"). The authored allowed_relations become the answer key. When 3 links on the board are true, the board stamps "THREE LINKS HOLD" without naming them. Wrong links stay until the player removes them.
- **Files:** case_board.gd (link picker), case_board_state.gd (accept any shape, add a `true_links()` count), board_canvas.gd (stamp), content/chapter_*.json (verbs per shift; each shift already has 6 true links, ch1 :430), ui.*.po (stamp line x9).
- **Risks:** test_case_board_state, test_report_ready and test_board_report_scale call add_relation with the authored links; any test that expects a non-allowed link to be refused must change. RUN_CERT _fill_board (tools/playtest_run.gd:715) must draw links. Balance: 3 cards x 5 verbs x 3 cards per shift is about 45 options, so blind tries stay costly. Keep the stamp off the conclusion: no verdict per shift (r4-story-eval.md "Must not change").
- **Measure:** count wrong links drawn, links drawn before the first stamp, and the share of players who reach 6/6. A target of "≤ 25% guess blindly" already exists as gate 3 (docs/store/ROADMAP-vi.md:66).

## Proposal 2: hide the live per-slot tell (S)

- **Mechanic:** a slot shows "2 pinned", not GREEN/faint. The count of valid cards decides only at FILE, and a refused filing says "the record does not hold yet" without naming a slot. Like Obra Dinn, the player learns that something is wrong, not what.
- **Files:** board_canvas.gd:407 and the readout, case_board.gd refusal line, main.gd (the "Short: ACTOR 0/1" refusal line, :3631-3643), ui.*.po.
- **Risks:** test_board_counts, test_board_gating, test_report_refusal and test_board_slot_rule pin today's words and colours. R3-01 (board_canvas.gd:411-414) was a fix for players stuck at "1/1 green but refused". The refusal must therefore still say how many slots fall short, or players stall. This needs a real-player check before it ships.
- **Measure:** refused filings per shift (already bucketed into the code: scripts/app/main.gd:174), and time from the first pin to the filing.

## Proposal 3: write the conclusion from parts (L)

- **Mechanic:** replace the 2-3 paragraphs with one sentence built from slots: WHO [card] did WHAT [verb] BEFORE/AFTER [time card] BECAUSE [card]. Each report keeps its required parts, and the resolver maps the sentence to canonical or not. This removes the "first and longest" tell and makes the filing the player's own claim (Obra Dinn's fate sentence).
- **Files:** report_panel.gd, report_canvas.gd, report_service.gd, ending_resolver.gd (canonical from parts), content/chapter_*.json (part keys per report), endings.json copy, CJK re-cut, ui.*.po.
- **Risks:** this touches the evidence chain that "gives every filer every report-valid card" (r4-story-eval.md, Must not change). test_story_fair_play, test_report_*, test_ending_resolver, test_run_ending_flow, RUN_CERT and the FS1/FRG code (report index) all change. Shift 3's fairness, now 9/9/9 blind (docs/SESSION-LOG.md:2262), must be re-proved.
- **Measure:** blind-solver rerun per shift, the share of right sentences on the first filing, and a form question "Did the conclusion feel like yours?" (1-5).

## Recommendation

Do 1, then 2: together about 3-4 days, and neither changes the story or the endings. Do 3 only if strangers who finish still score agency below 6. All three need real players to measure; today 0 strangers have finished (docs/SESSION-LOG.md:5207).

Sources: [1] https://filmstories.co.uk/features/exploring-return-of-the-obra-dinns-rule-of-three/ [2] https://en.wikipedia.org/wiki/Return_of_the_Obra_Dinn [3] https://steamcommunity.com/app/2754380/discussions/0/734750050411881501 [4] https://gamepretty.com/the-roottrees-are-dead-complete-walkthrough/ [5] https://en.wikipedia.org/wiki/Shadows_of_Doubt [6] https://gamerjournalist.com/how-to-submit-evidence-in-shadows-of-doubt (read 10/12/2026 through a fetch agent, paraphrased).
