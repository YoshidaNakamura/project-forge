# R3-06 part B — the story edits, ready for one yes

Round 3 (docs/reviews/round3.md, R3-06) found story text that leans on things
the game never shows. Part A (house-rule errors) shipped in sprint A. Part B
changes what a player reads, so it waits for the founder. It is fully
prepared on branch `r4-story` and **nothing is merged**.

## How to answer

- **"đồng ý hết"** (yes to all): merge `r4-story` into main. That is the whole job.
- **Drop some**: name the numbers. Each number is exactly one commit, its own
  test included, and each one reverts cleanly on its own or together with any
  others (checked: every single revert, 1 + 1b together, 2 + 3 + 6 together,
  and all seven at once, which returns the content to main's exactly).

| # | What it changes for a player | Commit | Its check | To drop |
|---|---|---|---|---|
| 1 | The good ending hands the log to Ester Holm, someone you met, not a "surveillance technician" nobody meets | `7146df3` | tests/test_story_good_ending.gd | `git revert 7146df3` |
| 1b | Optional: one line from Mara in the good ending | `c05d370` | (measured by test_text_fits_panels) | `git revert c05d370` |
| 2 | The 90 seconds missing at 02:41 are on the row board before Holm claims them | `33bfd66` | tests/test_story_holm_setup.gd | `git revert 33bfd66` |
| 3 | Mara's alarm line stops spoiling the optional "stay with Mara" scene | `9a9a8bc` | tests/test_story_mara_alarm.gd | `git revert 9a9a8bc` |
| 4 | The three optional scenes show their best line, written but never shown until now | `ab26751` | tests/test_story_side_channels.gd | `git revert ab26751` |
| 5 | The cell plates in the holding row run in order; the walk names cells that exist | `7a2f589` | tests/test_cell_plates.gd | `git revert 7a2f589` |
| 6 | Small fixes: the shift-end lines, Adeyemi's new title, the scapegoat ending's last card | `4079f0d` | tests/test_story_consistency.gd | `git revert 4079f0d` |

`20e5900` adds tests/story_lookup.gd, the lookups the checks share, in its own
commit so that no item's revert takes it with it.

## Every edit, before and after

The texts below are copied out of main (`464b15f`) and the branch by a script,
not retyped. In the AFTER column the new words are in bold so they are easy to
find; take the bold away and the text is exactly what the game shows.

### Shift one — Cargo Bay C (content/chapter_1.json)

| # | Where | BEFORE | AFTER | Why |
|---|---|---|---|---|
| 3 | Mara's line when the alarm sounds (action 3, every player) | There it is. That tone means the bay stops and somebody signs for the stop — I have signed four, and I was not on shift for two of them, and I signed anyway, because the alternative is a hearing and a hearing costs the whole crew a rotation. This one they will want signed before wake cycle. | There it is. That tone means the bay stops and somebody signs for the stop. **My badge opened the cage, so the sheet comes to me, and they will want it signed before wake cycle.** | The four signatures are what "stay with Mara" spends an action to reveal; the alarm gave them away for free. The new line is true at that moment: she has just admitted going in at 23:18, and the audit cache later shows the cage opened on her badge. |
| 3 | "Stay with Mara" (optional, linger_mara) | She talks to the cage frame more than to you. Four stop-orders signed in two years — two of them for shifts her berth log shows her asleep through, because a signature closes a stop and a hearing stands the whole crew in one room with Command. You ask why they keep signing. She looks at you the way you would look at someone who asked why the deck is metal. | She talks to the cage frame more than to you. Four stop-orders signed **since her transfer** — two of them for shifts her berth log shows her asleep through, because a signature closes a stop and a hearing stands the whole crew in one room with Command. You ask why they keep signing. She looks at you the way you would look at someone who asked why the deck is metal. | Her clue says "since her transfer"; the scene said "in two years". One span now. |
| 4 | Pull the berth receipt (optional, pull_berth_receipt) | BERTH TRANSFER 88-C · three cryo numbers, surname ILYAN · general stack to protected wake-tier · APPROVED, Command chain · no charge recorded. Dated the same week the K-BLACK extension on his card was struck through. You put it back at the angle you found it. | BERTH TRANSFER 88-C · three cryo numbers, surname ILYAN · general stack to protected wake-tier · APPROVED, Command chain · no charge recorded. Dated the same week the K-BLACK extension on his card was struck through. **Three berths: his wife and two children. Nothing on it is irregular. That is what it cost.** You put it back at the angle you found it. | The scene's payoff ("That is what it cost.") was written into a clue no panel shows. Now the player reads it. |
| 6 | END OF SHIFT ONE card | Bay C is sealed and Mara Vale is still logged as the subject of incident SB-17. The board over the lock has read the same thing all shift: BAY C · LANE 2 · CLEAR. | Bay C is sealed and Mara Vale is still logged as the subject of incident SB-17. **The lamp by the seal has shown green all shift:** BAY C · LANE 2 · CLEAR. | The bay has no board over its lock. It does have the backlit SEAL C-17 sign by the seal, which throws a green light (room_lighting's SignSeal). |

### Shift two — Growth Ring B (content/chapter_2.json)

| # | Where | BEFORE | AFTER | Why |
|---|---|---|---|---|
| 4 | Trace the return line (optional, trace_return_line) | The return line runs eleven metres past the reclaim junction it is labelled for and tees into a capped offtake — gauge fitted, valve locked from the far side. Whatever share of the ring's water Command draws, it is drawn after the growth has been through it. | The return line runs eleven metres past the reclaim junction it is labelled for and tees into a capped offtake — gauge fitted, valve locked from the far side. Whatever share of the ring's water Command draws, it is drawn after the growth has been through it. **Whoever holds that key is measuring what the water carries out.** | The payoff (someone is measuring what the growth puts in the water) lived only in the hidden clue. |
| 4 | Stay for the midnight cull (optional, press_rask) | Rask kills the strongest third of Bank B while you watch and logs it as die-off. Fourth cull this cycle. A slower success, they say, is the only kind this ring survives — and they write tomorrow's die-off rate before tonight's is counted. They do not ask you to leave. They ask you not to round their numbers up. | Rask kills the strongest third of Bank B while you watch and logs it as die-off. Fourth cull this cycle. A slower success, they say, is the only kind this ring survives — and they write tomorrow's die-off rate before tonight's is counted. **The programme reads the losses as underperformance and raises the dose.** They do not ask you to leave. They ask you not to round their numbers up. | The cruel turn (Rask's sabotage makes the programme push harder) was hidden. Placed before the last two sentences so Rask's request still closes the scene. |
| 6 | END OF SHIFT TWO card | Ring B is logged and sealed for survey. The status board over the lock has read the same thing all shift: RING B · SECOND GROWTH · ON SCHEDULE. | Ring B is logged and sealed for survey. **The index terminal has read the same thing all shift:** RING B · SECOND GROWTH · ON SCHEDULE. | The ring has no board over its lock; the index terminal is the thing in the room you read. |

### Shift three — Holding Row (content/chapter_3.json, plus the room's art)

| # | Where | BEFORE | AFTER | Why |
|---|---|---|---|---|
| 6 | Adeyemi's recorded briefing | Nine days on from Ring B. Block G is already under Class 3 hold, so you work it held: release the transfer rack, cross-check tonight's handler clearances, walk the row. The MV-series crew badge in at wake cycle and I want the row signed before they do. | **Adeyemi again — they moved me with the stock.** Nine days on from Ring B. Block G is already under Class 3 hold, so you work it held: release the transfer rack, cross-check tonight's handler clearances, walk the row. The MV-series crew badge in at wake cycle and I want the row signed before they do. | Adeyemi was "Ring Supervisor" in shift two and is "Block Supervisor" here without a word. Now the move is deliberate, and it quietly says the people follow the stock. |
| 2 | Read the board over the lock (free, open from the start) | BLOCK G — HOLDING ROW — WITHIN TOLERANCE. It has read that since before you came on shift, and the block has been held the whole time. | BLOCK G — HOLDING ROW — WITHIN TOLERANCE. It has read that since before you came on shift, and the block has been held the whole time. **Under it, the row camera's log: ninety seconds missing at 02:41, filed as a media fault.** | Holm later says "the ninety seconds missing off the row camera at 02:41 are hers, made to look like a fault". Nothing had shown that gap. Now the player can find it first, and her line lands as a confession. |
| 5 | Walk the holding row (walk_holding_row) | Eleven cells agree with the board. Cell 4 is a silhouette on frosted glass and cell 11 is a mass figure and a sound. Cell 7 is on its service cycle with the window clear, and the animal inside is grooming one forearm the way something does when nothing is wrong. The shutter drops while you are still writing. | **Ten** cells agree with the board. **Cell 14** is a silhouette on frosted glass and cell 11 is a mass figure and a sound. Cell 7 is on its service cycle with the window clear, and the animal inside is grooming one forearm the way something does when nothing is wrong. The shutter drops while you are still writing. | No plate in the room says 4. This is the chapter whose clue is a count that does not match, so the walk's own count must match: 10 agreeing + cells 14, 11, 7 = the 13 numbered plates (the 14th cell stands empty, with no plate). |
| 5 | The cell plates (holding_backdrop.png, from holding_row.tscn's AutoLights `empty_pen` and build_backdrops.pen_boxes) | Column A read **08, 07**, 09, 10; column B 11, 12, *(bare)*, 14, 15; column C 16–20. No 13. | Column A reads *(bare)*, **07, 08, 09**; column B 10–14; column C 15–19. | DV-4 stays in cell 07. The empty cell moves to the top of column A (paint and light only: the scene's layout and collision are untouched), and every column now counts down in order. |

### The ending (content/endings.json)

| # | Where | BEFORE | AFTER | Why |
|---|---|---|---|---|
| 1 | The good door's detail on the final choice ("Put it where it cannot be erased") | The surveillance deck keeps an audit trail Command cannot reach into. Everything you have is timestamped. Copied there, it stops being your word. | **Ester Holm's archive copies every write to a store** Command cannot reach into. Everything you have is timestamped. Copied there, it stops being your word. | There is no surveillance deck in the game. Shift three established that the store Command cannot erase is Holm's archive. |
| 1 | ENDING — ON THE RECORD, card 1 | The surveillance technician does not ask what it is. She takes the log, checks the timestamps against her own, and writes it to the trail Command has never been able to reach into. It takes eleven minutes. | **Ester Holm** does not ask what it is. She takes the log, checks the timestamps against her own, and **files it by number in the store** Command has never been able to reach into. It takes eleven minutes. | The good ending is now paid by a person the player met; "files it by number" answers her parting "Do not put my name in the report. Put the number in." |
| 1b | ENDING — ON THE RECORD, a new card 3 (after "...it is in a hearing") | *(none — the ending had four cards)* | MARA: A hearing. Every modified badge in one room with Command, and this time it is Command that loses the rotation. | Optional. Mara gets a last word, and the hearing she feared becomes Command's problem. See note 1 before deciding. |
| 6 | ENDING — SCAPEGOAT, card 3 | The programme loses nothing. It was never short of stock — that was the finding you filed in Block G, in your own words, three hours ago. | The programme loses nothing. It was never short of stock. **Block G said so, on a strip you released yourself.** | "In your own words" was false for a player who filed a different conclusion in shift three. Every run that reaches the end released the rack, so the new line is true for everyone. |

## Pictures

All in the branch's tree, under `build/` (ignored by git, so they are not in
the commits). Before = main's art and text, after = this branch.

- The cells, whole, before | after: `build/scratch/r306b_pairs/cells_whole_pair.png`
- The empty top-left cell up close (3x), before | after: `build/scratch/r306b_pairs/cells_top_left_x3.png`
- The 07_holding_row view (the player at cell 7), before | after: `build/scratch/r306b_pairs/07_holding_row_pair.png`
- DV-4's close-up, before | after: `build/scratch/r306b_pairs/18_close_dv4_pair.png`
- The final choice on the good door: `build/scratch/r306b_before/final_choice.png` → `build/scratch/r306b_after/final_choice.png`
- The good ending's cards, typed out: `build/scratch/r306b_after/ending_card_1.png` … `ending_card_5.png` and `sign_off.png` (before: `r306b_before/ending_card_1-4.png`)
- Golden sets: `build/golden/r306b_before/` and `build/golden/r306b/` (14_room_holding_whole shows every plate)

What the eye says: the plates now read in order in every column, DV-4's lit 07
is where it was, and the empty cell at the top of column A reads as the empty
cell did before (dry trough, no bedding, no worn path, no light, a faint bare
bracket under the "A"). The column-B cell that used to be empty now has its
bedding, water, light and plate 12. The good door's detail fits in two lines;
each ending card fits the ceremony column with room to spare.

## Notes for the call

1. **1b and 3 together.** "This time it is Command that loses the rotation"
   leans on the idea that a hearing costs the crew a rotation. Before (3),
   Mara said that in her alarm line; after (3), it is only in a clue no panel
   shows, so a player reads "the rotation" without its setup. The line still
   reads, but if the founder keeps both, a variant that is set up for every
   player would be: *"MARA: A hearing. Every modified badge in one room with
   Command, and this time it is Command that signs for the stop."* (her alarm
   line, after (3), says "somebody signs for the stop"). Not applied: R3-06
   gave the wording, and the founder decides.
2. **Shift two's closing line is meant to sting.** The index terminal's status
   reads ON SCHEDULE while its assay inside reads TRIAL FAILED. That is the
   chapter's answer (the failure is the design), not a contradiction.
3. **The cells' other dressing re-scatters.** Each cell's props are laid out by
   a seed that follows its number, and the bedding, scuffs and crumbs draw from
   one random stream across the cells, so emptying the first cell re-scatters
   the rest. DV-4's cell keeps its nest, feed tray and plate where they were;
   only its pacing scuffs and crumbs move (496 texels). In all, 12,066 of
   230,400 texels change, every one inside the cell block (x 384–604,
   y 37–335). The cargo and growth backdrops, the gallery pane, the gantry and
   life.json rebuild byte-identical.
4. **Noticed, not changed (outside R3-06).** The locker read says lockers 1–8,
   harness pegs 9–12 and "the numbering does not restart on the pen side",
   while the cells start at 07, so 07–12 exist on both sides. That predates
   this work; it is worth one line in a later word pass.
5. **When this merges:** re-shoot the store screenshots that show changed
   words or plates (08_final_choice shows the old "surveillance deck" detail,
   10_mara_alarm the old alarm line, 07_holding_row / 14_room_holding_whole /
   plate_holding the old plates), add the CONTEXT.md entry, and re-run
   RUN_CERT on the merge: main has three new commits since this branch's base
   (wayfinding, report header, glyphs). None of them touches a file this
   branch touches, and a test merge with main at `17982ce` went through
   without a conflict and passed the suite.

## Gates run on this branch

- Suite (headless): TESTS PASSED on the branch head, no SCRIPT ERROR or Parse
  Error in the log (the engine ERROR lines are the suite's own garbage-input
  fixtures and a pre-existing "no tile at (8, 3)" from test_room_reachability,
  present on main too). tests/run_tests.gd's SKIP list untouched.
- Test merge into main at `17982ce` (a throwaway detached worktree, no refs
  moved): no conflict, headless import, suite TESTS PASSED.
- The new checks fail on main's content and art: the five story checks on 16
  points, test_cell_plates on exactly the four faults round 3 named (08 above
  07, the missing 13 and the 20, "Cell 4", a count of 14 against 13 plates).
- test_text_fits_panels green at 100%, 125% and 150%, the ceremony column
  included; the words lint in test_content_loader green.
- build_backdrops check(): holding 38 colours, 100% uniform 2x2 blocks;
  `art_metrics.py backdrops` OK for all three rooms; headless --import before
  every capture.
- RUN_CERT (keyboard): RUN_CERT PASSED, full run to the good ending, 26 shots;
  the run reaches the new first card. (Run before the tests were split into
  per-item files; the game's content and art are byte-identical since.)
- Music lock: all nine assets/audio/*.ogg match ogg_md5_r4.txt;
  AUDIO_METRICS_OK.
