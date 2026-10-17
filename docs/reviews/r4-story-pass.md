# R4 story pass — fair play, every edit, what was left

The work order was docs/reviews/r4-story-eval.md (seven readers, one
scorecard, a ranked pass). This branch, `r4-story-pass`, starts from main
with R3-06B merged (`a4cad8b`) and implements, one commit per item:

| # | Item | Commit |
|---|---|---|
| 1 | The readers' tweaks to the seven R3-06B edits | `d1d3444` |
| 2 | P1: shift 3 made fair | `c8f4ce3` |
| 3 | P2: the true conclusion no longer first and longest | `51b746d` |
| 4 | P3: decoys for shifts 1 and 2 (and 4b, the shift 2 decoy's required clues) | `0e8660e`, `2c92158` |
| 5 | P4: the endings and filed copy true on every path | `7c5efde` |
| 6 | P5: the prose editor's clarity cuts | `2235e83` |
| 7 | P8: shift 3's briefing pays off "nine days" | `0075b0d` |
| - | the three new tests' `.uid` files (headless import) | `65221f1` |

P6 (both side scenes after the chain's last step) and P7 (sign-off naming
the first wrong shift; slot-checking board) were not done, as ordered.

The script is re-exported (docs/script/project_forge_script.md) and its
blind copy - everything before "## Answer key" - is at
build/scratch/script_no_key.md (git-ignored), ready for a second blind
solve.

## What "every filer has seen" means here

A filer has necessarily read, before the report opens:

- the shift's **briefing**;
- the **prompt and text of every action on the filing's chain** - the
  actions `submit_report` requires, followed back through `requires` to
  the action that `set`s each flag:
  - shift 1: log_seal, reconcile_manifest, question_mara, inspect_camera,
    recover_audit;
  - shift 2: check_supply_loop, walk_tray_banks, question_rask,
    read_index_terminal, open_sample_bay;
  - shift 3: log_transfer_rack, crosscheck_clearance, walk_holding_row,
    resolve_concordance, question_holm;
- the line of every **alarm that fires before the chain is done**: the
  chain is five actions, so the action-3 alarms of shifts 1 and 2 and the
  action-1 alarm of shift 3 always play; the action-6 lockdowns do not (a
  player can file as action 6).

Not counted: the free reads (shift 3's row board, lockers, galley notice,
crew listing), the side channels, and the evidence cards' bodies on the
board - a filer must pin enough cards to fill the slots, not read every
one. Board bodies are cited below as support only, marked *(board)*.

tests/test_story_fair_play.gd computes exactly this set from the content
and checks each false conclusion's refuting lines (the unmarked quotes
below) against it, so a future edit that moves one out of reach fails the
suite; a false conclusion with no listed refutation fails it too. It also checks
the true conclusion is neither in one place in every shift nor the
longest in every shift.

## The fairness table

Conclusions in the order the report offers them. Keys are
`file: path[id].field`.

### Shift 1 — Cargo Bay C (central question: "Who caused the seal breach, and why do the records point to Mara Vale?")

| # | Conclusion (exact label) | Verdict | Lines every filer has read, and what they settle |
|---|---|---|---|
| 1 `mara_sabotage` | Mara Vale went through the cage into C-17, pushed BIO-6 out on a countersign block left lying in the supervisor's tray, and rebuilt the seal behind her; Command sealed the bay to contain the loss. | false | `chapter_1.json: interactions[inspect_camera].text` "Cradle 2-4 empty, clamps standing open, lane lock shut. Mara Vale in the aisle beyond the boundary line with a hand cart, the cage between her and the cradle shut." - at 23:14:02 BIO-6 is already gone and she is outside a shut cage. `interactions[recover_audit].text` "23:14 transfer verified \| 23:16 seal C-17 certificate reissued \| 23:18 outer cage, badge MV-04" - the transfer and the seal's certificate both come before her badge opens the cage. `interactions[question_mara].text` "She went in at 23:18, she says, after the cradle was already empty" - her word, which the still and the cache bear out. *(board: seal_marks "no wheel marks either side" against her hand cart.)* |
| 2 `command_coverup` | BIO-6 left Lane 2 on Command lane power at 23:12 and the seal was recertified at 23:16. The breach filed against Mara's badge at 23:19 came after both: a cover, not a cause. | **TRUE** | Proving chain: (a) `recover_audit.text` "23:12 lane power, Lane 2, key C0-ASH, class K-BLACK \| 23:14 transfer verified \| 23:16 seal C-17 certificate reissued \| 23:18 outer cage, badge MV-04 \| 23:19 incident SB-17 opened against MV-04" - the minute chain; (b) `inspect_camera.text` - the cradle empty at 23:14 with Mara outside; (c) MV-04 is Mara: `question_mara.text` "She went in at 23:18" against the cache's "23:18 outer cage, badge MV-04"; (d) Command's: the cache is "the protected authorisation cache" (`recover_audit.prompt`), its card filed as "The operator field, one level up" (`clues[command_access].title`, on the evidence card every filer is shown), above the bay's supervisor, and the lane ran class K-BLACK, which the supervisor's own desk cannot clear (`reconcile_manifest.text` "K-BLACK is struck through and never replaced"); (e) `log_seal.text` "The stripe was laid after the cradle emptied." So the 23:19 incident follows the transfer and the recertified seal it is said to explain. |
| 3 `ilyan_transfer` | Supervisor Ilyan sent BIO-6 down Lane 2 himself at 23:12 on his own countersign, paid in the three berths on the receipt in his tray, and let the breach fall on Mara's badge. | false | `chapter_1.json: briefing.text` "I am off the floor from twenty-three hundred" - he is gone before 23:12. `interactions[reconcile_manifest].text` "The transfer line is printed over the countersign ink, not under it." - his name was on the page before the transfer; the countersign is a stamp, not an act at 23:12. `reconcile_manifest.text` "CLASS K-BLACK" and "On his card of override classes, K-BLACK is struck through and never replaced." - his desk cannot clear this transfer. `interactions[recover_audit].text` "23:12 lane power, Lane 2, key C0-ASH, class K-BLACK" and "The operator field your manifest left blank is filled in here: a C0 key, Command's own." - the operator is Command's key C0-ASH, not his countersign. What tempts (all on the chain): his countersign, the stamp block, "a berth-transfer receipt for three cryo numbers under his own surname". *(side channel, not counted: the receipt was his price for silence about K-BLACK, "That is what his silence cost." (R4-18))* |

### Shift 2 — Growth Ring B ("Is the biological programme designed to feed the colony, or to replace an ecosystem?")

| # | Conclusion (exact label) | Verdict | Lines every filer has read, and what they settle |
|---|---|---|---|
| 1 `replacement_trial` | SG-2 is an ecosystem-replacement stock run live against the food beds, and its yield failure is the design hitting every printed displacement target. | **TRUE** | Proving chain: (a) `open_sample_bay.text` "The tag stock was printed twelve days before the stock arrived, and no field on it is for food." - its purpose was written before it came, and food is not on it; (b) *(board)* `clues[closure_tags].body` CLOSURE ≤ 10 d, COMPETITOR SUPPRESSION ≥ 95 per cent, DISPERSAL ≥ 2.0 m, SUBSTRATE un-dosed ≤ 12 °C against *(board)* `clues[index_fail].body` canopy closure nine days, competitor seedbank viability 3 per cent, runner dispersal 2.4 m - every "failure" the assay flags is a printed target met; (c) `check_supply_loop.text` "Bank B: bypass spool upstream of the injector, raw reclaim, eleven degrees ... Nobody retrofitted this." - the un-dosed, ≤ 12 °C substrate was built in; (d) `walk_tray_banks.text` "The front has moved two rows since last shift." - run live against Bank A; (e) `question_rask.text` "It is what stands there after the first thing is gone." |
| 2 `contamination_event` | SG-2 is a food stock that failed its trial, 4.1 per cent edible against a minimum of 60, and it escaped into Bank A as a contaminant to be stripped and reseeded. | false | `chapter_2.json: interactions[open_sample_bay].text` "The tag stock was printed twelve days before the stock arrived, and no field on it is for food." - it was never a food stock. `interactions[walk_tray_banks].text` "The root mat crosses dry deck against the drain and against the air." - nothing carried it in; it grows across. `interactions[check_supply_loop].text` "The collar paint is unbroken. Nobody retrofitted this." - its bank was plumbed that way from the fabricator, not by an accident. What tempts (on the chain): the terminal's own verdict, `read_index_terminal.text` "Edible fraction 4.1 per cent ... The terminal recommends termination.", and Rask's action-3 line "Write contamination." |
| 3 `rask_sabotage` (R4-35) | Dr Sofi Rask sabotaged a food trial: they fitted Bank B's un-dosed bypass themselves, so that SG-2 would fail its assay and be stripped out. | false | `chapter_2.json: interactions[check_supply_loop].text` "The collar paint is unbroken. Nobody retrofitted this." - nobody fitted the bypass after the fabricator; `interactions[open_sample_bay].text` "The tag stock was printed twelve days before the stock arrived, and no field on it is for food." - there was no food trial to sink. What tempts: Rask is the ring's scientist, Bank B is the un-dosed bank, and the assay reads TRIAL FAILED. *(side channel, not counted: Rask does slow the second growth by hand - culls filed as die-off - which is not the claim.)* |

### Shift 3 — Holding Row ("Are the modified crew and the holding stock two programmes, or one?")

| # | Conclusion (exact label) | Verdict | Lines every filer has read, and what they settle |
|---|---|---|---|
| 1 `expendable_subjects` | Two programmes, one borrowing from the other: the stock's exposure limit was written after the series split and copied to the crew, so a handler is cleared to a limit written for an animal. | false | `chapter_3.json: interactions[resolve_concordance].text` "The placard's VG-0009 returns two live successors: EV-0114 and OH-0092." and "Under them sits the certificate that closed the VG series into EV and OH" - cell 7's standard and the crew's are one VG accession that the split divided; neither was written after the split and neither copied from the other. `interactions[log_transfer_rack].text` "Each strip's ORIG-ACC footer names the accession it was first shelved under, in a prefix this series stopped using years ago." - what an ORIG-ACC is, and that VG is the old prefix. *(board: cell_placard "Footer: ORIG-ACC VG-0009. The revision stamp reads r1. It has never once been amended."; custody_strip "Accessions are not reissued.")* What tempts: a handler really is cleared to the animal's 40 h (*(board)* clearance_pair, cell_placard), and the cross-check said "two subjects, two standards, no conflict". |
| 2 `records_forgery` | The crew's standard has been purged: OH-0092 went under its retention class when the series split, which is why MV-06's clearance names a standard that will not open. | false | `chapter_3.json: interactions[question_holm].text` "A purge gets a stone with the number still on it. This one got a count." - OH-0092 was not purged. `interactions[resolve_concordance].text` "two live successors: EV-0114 and OH-0092" - it is live. *(board: holm_taxonomy "The OH series header reads 117. The listing renders 116, and there is no tombstone anywhere in it." - an authorisation layer, not a purge.)* What tempts: *(board)* clearance_pair "Retention R-4 ... OH-0092 cannot be opened through the crew listing". |
| 3 `one_programme` | The crew and the stock are two branches of one programme: the standard that sets a handler's hours and the one bolted to cell 7 share an accession older than either series. | **TRUE** | Proving chain: (a) the standard bolted to cell 7 is EV-0114 with "Footer: ORIG-ACC VG-0009" *(board, cell_placard)*, and the archive read names it: `resolve_concordance.text` "The placard's VG-0009"; (b) the standard that sets a handler's hours is OH-0092: `crosscheck_clearance.text` "MV-06: Class 3, forty hours, governing OH-0092." (R4-05), *(board)* clearance_pair "Governing OH-0092 ... Cleared Class 3, forty hours per cycle", and `question_holm.prompt` "Ask Holm what kind of missing OH-0092 is?"; (c) `resolve_concordance.text` "The placard's VG-0009 returns two live successors: EV-0114 and OH-0092. Under them sits the certificate that closed the VG series into EV and OH" - one accession, older than both series; (d) `log_transfer_rack.text` - an ORIG-ACC is the accession a file was first shelved under; *(board)* custody_strip "Accessions are not reissued."; (e) the certificate's "RESIDUE 0" is false - *(board)* concordance_hit defines residue as "any accession that went into both series", and `resolve_concordance.text` says it plainly: "RESIDUE 0: no accession, it says, went into both.", and VG-0009 is in both; (f) what keeps the split standing: Holm's count, not a purge (`question_holm.text`; *(board)* holm_taxonomy). The lineage level says the same: the stock's strip and MV-06's eligibility marker both carry ORIG-ACC VG-0031 *(board)*. |

### Label lengths (P2)

| Shift | True conclusion | The false ones | Where the true one stands |
|---|---|---|---|
| 1 | 173 chars, 2 lines | 196 (Mara), 174 (Ilyan) | 2nd of 3 |
| 2 | 149 chars, 2 lines | 161 | 1st of 2 |
| 3 | 172 chars, 2 lines | 189, 166 | 3rd of 3 |

Before: 236 / 157 / 209 chars, the longest and first in every shift. At
100% every card is two lines, so each shift's whole stack shows at once.

## Every edit, BEFORE -> AFTER

Generated from the content at `a4cad8b` and at the branch head by a
script, not retyped; entries are paired by id, so a reorder shows as one
"(order)" row. The item column names the work order's item ("1 (edit N)"
is the R3-06B edit the tweak belongs to; "P5 re-" is the one-"re-"-form
change).

| Item | File | Where | BEFORE | AFTER |
|---|---|---|---|---|
| P5 re- | chapter_1.json | `aha` | Cradle 2-4 was empty at 23:14 and seal C-17 was re-certified at 23:16, both of them before the 23:19 breach the record is built on. | Cradle 2-4 was empty at 23:14 and seal C-17 was recertified at 23:16, both of them before the 23:19 breach the record is built on. |
| P5 re- | chapter_1.json | `briefing.text` | Night shift, Bay C. I am off the floor from twenty-three hundred, so you get this recorded: verify seal C-17, reconcile BIO-6 against the manifest, confirm Lane 2. Anything already countersigned is already reconciled — do not re-open it. Log only what you can prove. Command wants the bay clear before wake cycle. | Night shift, Bay C. I am off the floor from twenty-three hundred, so you get this recorded: verify seal C-17, reconcile BIO-6 against the manifest, confirm Lane 2. Anything already countersigned is already reconciled — do not reopen it. Log only what you can prove. Command wants the bay clear before wake cycle. |
| 1 (edit 3) | chapter_1.json | `thresholds[alarm_state].npc_line` | There it is. That tone means the bay stops and somebody signs for the stop. My badge opened the cage, so the sheet comes to me, and they will want it signed before wake cycle. | There it is. That tone means the bay stops and somebody signs for the stop, so nobody has to sit a hearing. This one they will want signed before wake cycle. |
| P5 | chapter_1.json | `thresholds[lockdown_state].npc_line` | They have shut us in with it, so whatever you write is the only version of tonight that leaves this bay. I took something out of C-17 at 23:18 and I am not handing it to you, because the minute it is in a report it is theirs and then it is nothing. Write what is on the deck. The deck is not mine and nobody can say I put it there. | They have shut us in with it. Whatever you write is the only version of tonight that leaves this bay, and what I took out of C-17 is not going in it. Write what is on the deck. |
| P5 | chapter_1.json | `clues[manifest_override].body` | BIO-6 sits at HOLD from 23:10 and TRANSFER from 23:12, class K-BLACK, and the operator field is not masked, it is blank — nothing was ever typed there. The supervisor countersign below it is a rubber block, and the printed transfer line runs over the ink, so I. Ilyan's name was on the page before the transfer was. The block is in the open tray at his elbow, and taped to the terminal frame above it is his card of override classes: four with a desk extension in his handwriting, and K-BLACK with an extension struck through and never replaced. | BIO-6 sits at HOLD from 23:10 and TRANSFER from 23:12, class K-BLACK. The operator field is not masked but blank — nothing was ever typed there. The supervisor countersign below it is a rubber block, and the printed transfer line runs over the ink, so I. Ilyan's name was on the page before the transfer was. On his card of override classes, taped above, four classes carry a desk extension in his handwriting; K-BLACK's is struck through and never replaced, so his desk cannot clear a K-BLACK transfer. |
| P5 re- | chapter_1.json | `clues[command_access].body` | The cache carries what the working manifest left blank: 23:12, lane power to Lane 2, key C0-ASH, class K-BLACK. Then 23:14 transfer verified, 23:18 outer cage opened on badge MV-04, 23:19 incident SB-17 opened against MV-04 for loss of seal integrity at C-17. Three lines above the incident, the C-17 seal certificate was re-issued at 23:16. | The cache carries what the working manifest left blank: 23:12, lane power to Lane 2, key C0-ASH, class K-BLACK. Then 23:14 transfer verified, 23:18 outer cage opened on badge MV-04, 23:19 incident SB-17 opened against MV-04 for loss of seal integrity at C-17. Three lines above the incident, the C-17 seal certificate was reissued at 23:16. |
| P3 | chapter_1.json | `interactions[reconcile_manifest].text` | MANIFEST BIO-6 · SUBLOT 6-C · ORIG-ACC VG-0031 \| 23:10 HOLD \| 23:12 TRANSFER \| CLASS K-BLACK \| OPERATOR — \| COUNTERSIGN I. ILYAN. The transfer line is printed over the countersign ink, not under it. The stamp block is in the open tray beside a berth-transfer receipt for three cryo numbers under his own surname. | MANIFEST BIO-6 · SUBLOT 6-C · ORIG-ACC VG-0031 \| 23:10 HOLD \| 23:12 TRANSFER \| CLASS K-BLACK \| OPERATOR — \| COUNTERSIGN I. ILYAN. The transfer line is printed over the countersign ink, not under it. The stamp block is in the open tray beside a berth-transfer receipt for three cryo numbers under his own surname. On his card of override classes, K-BLACK is struck through and never replaced. |
| P5 | chapter_1.json | `interactions[question_mara].text` | She is sitting on the deck with her back against the cage frame, which is where they put you when they want you visible. She went in at 23:18, she says, after the cradle was already empty, and she did not come out empty-handed. What she took she will not name: it is the only thing her crew has, and the moment it is written down it belongs to them and then it stops existing. | She sits on the deck with her back against the cage frame, where they put you when they want you visible. She went in at 23:18, she says, after the cradle was already empty, and she did not come out empty-handed. What she took she will not name: it is all her crew has, and once it is written down it belongs to them and stops existing. |
| P5 re- | chapter_1.json | `interactions[recover_audit].text` | AUDIT CACHE · BAY C \| 23:12 lane power, Lane 2, key C0-ASH, class K-BLACK \| 23:14 transfer verified \| 23:16 seal C-17 certificate re-issued \| 23:18 outer cage, badge MV-04 \| 23:19 incident SB-17 opened against MV-04. The operator field your manifest left blank is filled in here. | AUDIT CACHE · BAY C \| 23:12 lane power, Lane 2, key C0-ASH, class K-BLACK \| 23:14 transfer verified \| 23:16 seal C-17 certificate reissued \| 23:18 outer cage, badge MV-04 \| 23:19 incident SB-17 opened against MV-04. The operator field your manifest left blank is filled in here. |
| P2, P3 | chapter_1.json | `reports.(order)` | command_coverup, mara_sabotage | mara_sabotage, command_coverup, ilyan_transfer |
| P5 | chapter_1.json | `reports[command_coverup].label` | BIO-6 left Lane 2 on Command lane power at 23:12 and the seal was rebuilt and re-certified behind it; the breach filed against MV-04 at 23:19 is not what caused the transfer but the record written to cover one that had already happened. | BIO-6 left Lane 2 on Command lane power at 23:12 and the seal was recertified at 23:16. The breach filed against Mara's badge at 23:19 came after both: a cover, not a cause. |
| 1 (edit 6) | chapter_1.json | `chapter_end.body` | Bay C is sealed and Mara Vale is still logged as the subject of incident SB-17. The lamp by the seal has shown green all shift: BAY C · LANE 2 · CLEAR. | Bay C is sealed and Mara Vale is still logged as the subject of incident SB-17. The green lamp by the seal has read the same thing all shift: BAY C · LANE 2 · CLEAR. |
| P3 | chapter_1.json | `reports[ilyan_transfer].label` | *(none)* | Supervisor Ilyan sent BIO-6 down Lane 2 himself at 23:12 on his own countersign, paid in the three berths on the receipt in his tray, and let the breach fall on Mara's badge. |
| P3 | chapter_1.json | `reports[ilyan_transfer].required_clues` | *(none)* | manifest_override, command_access |
| P3 | chapter_1.json | `reports[ilyan_transfer].required_slots` | *(none)* | actor, sequence, motive |
| P3, P5 re- | chapter_2.json | `thresholds[alarm_state].npc_line` | Write contamination. Contamination has a procedure — sterilise, strip, re-seed, close the file. What is in Bank A has no procedure, because nothing in this ring is failing. | Write contamination. Contamination has a procedure — sterilise, strip, reseed, close the file. Write anything else and the file stays open, and Bank B keeps growing. |
| P5 | chapter_2.json | `clues[closure_tags].body` | The SG-2 tray tags come off print lot 0447-S, dated twelve days before the stock arrived. The printed fields are CLOSURE ≤ 10 d, SUPPRESSION ≥ 95 per cent, DISPERSAL ≥ 2.0 m, SUBSTRATE un-dosed ≤ 12 °C. There is no field for edible mass and no field for protein. | The SG-2 tray tags come off print lot 0447-S, dated twelve days before the stock arrived. The printed fields are CLOSURE ≤ 10 d, COMPETITOR SUPPRESSION ≥ 95 per cent, DISPERSAL ≥ 2.0 m, SUBSTRATE un-dosed ≤ 12 °C. There is no field for edible mass and no field for protein. |
| 1 (edit 4) | chapter_2.json | `clues[rask_culls].body` | Rask's cull ledger, kept inside a maintenance binder: dates, wet weights, and a projected die-off rate written a day ahead of each recorded failure. Rask has been slowing the second growth by hand for a full cycle and filing the damage as contamination losses. The programme reads it as underperformance, and answers by raising the dose. | Rask's cull ledger, kept inside a maintenance binder: dates, wet weights, and a projected die-off rate written a day ahead of each recorded failure. Rask has been slowing the second growth by hand for a full cycle and filing the damage as contamination losses. The programme reads it as underperformance, and answers by planting more of the line. |
| 1 (edit 4) | chapter_2.json | `interactions[trace_return_line].text` | The return line runs eleven metres past the reclaim junction it is labelled for and tees into a capped offtake — gauge fitted, valve locked from the far side. Whatever share of the ring's water Command draws, it is drawn after the growth has been through it. Whoever holds that key is measuring what the water carries out. | The return line runs eleven metres past the reclaim junction it is labelled for and tees into a capped offtake — gauge fitted, valve locked from the far side. Whatever share of the ring's water Command draws, it is drawn after the growth has been through it. Whoever holds the far side is measuring what the water carries out. |
| 1 (edit 4) | chapter_2.json | `interactions[press_rask].text` | Rask kills the strongest third of Bank B while you watch and logs it as die-off. Fourth cull this cycle. A slower success, they say, is the only kind this ring survives — and they write tomorrow's die-off rate before tonight's is counted. The programme reads the losses as underperformance and raises the dose. They do not ask you to leave. They ask you not to round their numbers up. | Rask kills the strongest third of Bank B while you watch and logs it as die-off. Fourth cull this cycle. A slower success, they say, is the only kind this ring survives — and they write tomorrow's die-off rate before tonight's is counted. The programme reads the losses as underperformance and plants more of the line. Rask does not ask you to leave. They ask you not to round their numbers up. |
| P5 | chapter_2.json | `board.slots[mechanism].prompt` | How is it taking the bay? | How is it taking Bank A? |
| P5 (in `0e8660e`) | chapter_2.json | `reports[replacement_trial].label` | SG-2 is an ecosystem-replacement stock run live against the food beds, and its yield failure is the design meeting every printed displacement target exactly. | SG-2 is an ecosystem-replacement stock run live against the food beds, and its yield failure is the design meeting every printed displacement target. |
| P3, P5 re- | chapter_2.json | `reports[contamination_event].label` | A sample line escaped the bay and contaminated the food beds, and the Bank A die-off is a handling failure to be sterilised, stripped and re-seeded. | SG-2 is a food stock that failed its trial, 4.1 per cent edible against a minimum of 60, and it escaped into Bank A as a contaminant to be stripped and reseeded. |
| P3 (4b) | chapter_2.json | `reports[contamination_event].required_clues` | growth_front, dosing_bypass | index_fail, growth_front |
| P5 re- | chapter_2.json | `conclusion_copy.npc_line` | RASK: They will re-seed Bank A in the morning. Come back in nine days and look at where the line is. | RASK: They will reseed Bank A in the morning. Come back in nine days and look at where the line is. |
| 1 (edit 6) | chapter_2.json | `chapter_end.body` | Ring B is logged and sealed for survey. The index terminal has read the same thing all shift: RING B · SECOND GROWTH · ON SCHEDULE. | Ring B is logged and sealed for survey. Over TRIAL FAILED, the index terminal's header has read the same thing all shift: RING B · SECOND GROWTH · ON SCHEDULE. |
| P8 | chapter_3.json | `briefing.text` | Adeyemi again — they moved me with the stock. Nine days on from Ring B. Block G is already under Class 3 hold, so you work it held: release the transfer rack, cross-check tonight's handler clearances, walk the row. The MV-series crew badge in at wake cycle and I want the row signed before they do. | Adeyemi again — they moved me with the stock. Nine days on from Ring B, and the second growth has closed over Bank A. Block G is already under Class 3 hold, so you work it held: release the transfer rack, cross-check tonight's handler clearances, walk the row. The MV-series crew badge in at wake cycle and I want the row signed before they do. |
| P5 re- | chapter_3.json | `thresholds[lockdown_state].npc_line` | They will re-issue the certificate by morning. Certificates are easy. Ask me in a week what the shelf label says. | They will reissue the certificate by morning. Certificates are easy. Ask me in a week what the shelf label says. |
| P1 | chapter_3.json | `clues[cell_placard].body` | Bolted at chest height beside the window: STANDARD EV-0114, CLASS 3 ATMOSPHERE, CLAUSE 4 — CONTINUOUS EXPOSURE NOT TO EXCEED 40 h PER CYCLE. The revision stamp reads r1. It has never once been amended. A specimen does not work shifts. | Bolted at chest height beside the window: STANDARD EV-0114, CLASS 3 ATMOSPHERE, CLAUSE 4 — CONTINUOUS EXPOSURE NOT TO EXCEED 40 h PER CYCLE. Footer: ORIG-ACC VG-0009. The revision stamp reads r1. It has never once been amended. A specimen does not work shifts. |
| P1 | chapter_3.json | `clues[concordance_hit].body` | M-3 CLOSURE CERTIFICATE. VG-0331 closed, redistributed 331 of 331, EV 214, OH 117, RESIDUE 0 — residue being the count of accessions placed into more than one series. Query VG-0009: two live successors, EV-0114 and OH-0092, both ORIG-ACC VG-0009, both resolving to one crate on shelf C-Cold 4. | M-3 CLOSURE CERTIFICATE. VG series closed, redistributed 331 of 331, EV 214, OH 117, RESIDUE 0 — residue being the count of accessions placed into more than one series. Query VG-0009: two live successors, EV-0114 and OH-0092, both ORIG-ACC VG-0009, both resolving to one crate on shelf C-Cold 4. |
| 1 (edit 5) | chapter_3.json | `interactions[read_locker_row].text` | Eight PPE lockers, numbered one to eight, one per MV-series handler. The numbering does not restart on the pen side of the partition. The harness pegs in the handler aisle are nine to twelve. | Eight PPE lockers, one per MV-series handler: six plated 01 to 06, two plates blank. The numbering does not restart on the pen side of the partition. The first cell plate reads 07. |
| P1 | chapter_3.json | `interactions[read_ration_notice].text` | RATION LINE 9 — CYSTEINE SUPPLEMENTED — CONTINUOUS — WITHDRAWAL NOT AUTHORISED. Below it, in the same print, the feed schedule for the row. One notice, two populations, one line. | RATION LINE 9 — CYSTEINE SUPPLEMENTED — CONTINUOUS — WITHDRAWAL NOT AUTHORISED. Below it, in the same print, the feed schedule for the row. The notice is pinned in the crew galley. |
| P1 | chapter_3.json | `interactions[log_transfer_rack].text` | Rack BIO-6, sublot 6-E, released to the cold line under intake class K-BLACK, key C0-ASH. The SG-2 return from HC-9 rides with it. Each strip carries a shelf reference in a prefix this series stopped using years ago. | Rack BIO-6, sublot 6-E, released to the cold line under intake class K-BLACK, key C0-ASH. The SG-2 return from HC-9 rides with it. Each strip's ORIG-ACC footer names the accession it was first shelved under, in a prefix this series stopped using years ago. |
| P1 | chapter_3.json | `interactions[resolve_concordance].text` | The index is filed as equipment rather than as records, so it answers. VG-0009 returns two live successors in two series that are not supposed to share one. Underneath sits a closure certificate that reads RESIDUE 0. | The index is filed as equipment rather than as records, so it answers. The placard's VG-0009 returns two live successors: EV-0114 and OH-0092. Under them sits the certificate that closed the VG series into EV and OH, and it reads RESIDUE 0. |
| P5 | chapter_3.json | `interactions[question_holm].text` | She does not touch the terminal. A fault gets a work order, she says. A purge gets a stone with the number still on it. This one got a count. The ninety seconds missing off the row camera at 02:41 are hers, made to look like a fault, because a fault is the kind of missing nobody convenes over. | She does not touch the terminal. A fault gets a work order, she says. A purge gets a stone with the number still on it. This one got a count. She cut the ninety seconds off the row camera at 02:41 herself and filed them as a fault, because a fault is the kind of missing nobody convenes over. |
| P2 | chapter_3.json | `reports.(order)` | one_programme, expendable_subjects, records_forgery | expendable_subjects, records_forgery, one_programme |
| P2 | chapter_3.json | `reports[one_programme].label` | The crew and the holding stock are two branches of one programme: the standard governing a handler's hours and the standard bolted to cell 7 were shelved under a single accession, before either series existed. | The crew and the stock are two branches of one programme: the standard that sets a handler's hours and the one bolted to cell 7 share an accession older than either series. |
| P1 | chapter_3.json | `reports[expendable_subjects].label` | Command is running the modified crew as live exposure subjects around the holding stock, cleared to a limit written for an animal and filed to purge at term of subject. | Two programmes, one borrowing from the other: the stock's exposure limit was written after the series split and copied to the crew, so a handler is cleared to a limit written for an animal. |
| P1 | chapter_3.json | `reports[expendable_subjects].required_clues` | clearance_pair, holm_taxonomy | cell_placard, clearance_pair |
| P1 | chapter_3.json | `reports[records_forgery].label` | Command falsified the migration certificate to hide that crew and stock records were ever filed together, exactly as it falsified the breach record in Bay C. | The crew's standard has been purged: OH-0092 went under its retention class when the series split, which is why MV-11's clearance names a standard that will not open. |
| P1 | chapter_3.json | `reports[records_forgery].required_clues` | concordance_hit, holm_taxonomy | clearance_pair, holm_taxonomy |
| P1 | chapter_3.json | `reports[records_forgery].required_slots` | origin, mechanism | authority, mechanism |
| P4 | chapter_3.json | `conclusion_copy.body` | Your report enters the Genetics record. Cell 7 stays shuttered. The rack you released reaches the cold line at 05:12 and is signed for by MV-11, whose clearance renews at wake cycle under the standard you named. | Your report enters the Genetics record. Cell 7 stays shuttered. The rack you released reaches the cold line at 05:12 and is signed for by MV-11, whose clearance renews at wake cycle under OH-0092. |
| P4 | endings.json | `choices[accept_command].detail` | Send it up the chain the way every shift log goes up. It is accurate, it is signed, and it is Command's to read. | Send it up the chain the way every shift log goes up. It is complete, it is signed, and it is Command's to read. |
| 1 (edit 6) | endings.json | `endings.scapegoat.cards[3]` | The programme loses nothing. It was never short of stock. Block G said so, on a strip you released yourself. | The programme loses nothing. It was never short of stock, and the crew were always stock. You released the strip that said so. |
| P4 | endings.json | `endings.ruin.cards[2]` | You were right about what it was for. You were wrong about what else it was doing. The ring was the weapon and the lungs, and nobody wrote that down anywhere you were cleared to read. | The tag stock said what it was for. Nothing told you what else it was doing. The ring was the weapon and the lungs, and nobody wrote that down anywhere you were cleared to read. |
| 1 (edit 1b) | endings.json | `endings.redirect.cards[3]` | MARA: A hearing. Every modified badge in one room with Command, and this time it is Command that loses the rotation. | MARA: A hearing. Every modified badge in one room with Command, and this time it is Command that signs for the stop. |

## Tests that follow the content, and the new checks

Pinned old wording or order, updated to the new truth:

- tests/test_story_side_channels.gd - press_rask's payoff is "more of the
  line" (was "the dose"): Bank B is the un-dosed bank.
- tests/test_content_loader.gd - chapter 1 has three reports (was two),
  and the shape fixture, which adds one to chapter 1's, four (was three).
- tests/test_board_report_scale.gd - CARDS_TODAY and STAMP_TODAY, the
  report's card and FILED-stamp rects at 100%: a card is as tall as its
  words, so they follow the new order and labels (shift 1: three
  two-line cards from y 56, 106, 156; shift 3: likewise; every stamp at
  y 68). Updated in items 3, 4 and 6.

Added:

- tests/test_cell_plates.gd `_test_locker_sequence` (item 1) - the locker
  read's plates run from 01 and end one short of the lowest painted cell
  plate, which is the plate it says the cells start from.
- tests/test_story_fair_play.gd (items 2-4) - the table above, checked
  against what a filer is guaranteed to have read; every false conclusion
  must be listed; and the true one is neither in one place in every shift
  nor the longest in every shift.
- tests/test_story_every_path.gd (item 5) - every shift's filed copy and
  closing card, and the three doors open to any record with their
  endings, say none of "you were right", "accurate", "you named", "your
  own words", "the finding you filed"; shift 3's copy names OH-0092.
  Checked failing on the previous content, on exactly the three lines P4
  named.
- tests/test_content_loader.gd's word lint (item 6) - one "re-" form: no
  "re-issu", "re-open", "re-seed", "re-certif". Checked failing on the
  previous chapter 2.
- tests/test_story_nine_days.gd (item 7) - Rask's "nine days" and the
  briefing that keeps it.

## What I chose not to do, and why

- **P6 and P7** - excluded by the order.
- **Report ids kept** although three now name a different claim
  (`expendable_subjects` is now "two programmes", `records_forgery` "the
  standard purged", `contamination_event` "a food stock that failed").
  Ids are save data: a checkpoint's submitted_hypothesis and the run's
  pillars carry them, and ReportService.restore drops an id it does not
  know. Nothing a player sees shows an id.
- **Required clues changed where the claim changed** (beyond the letter
  of the order, said here so it can be reverted alone): shift 3's two
  decoys ask for the cards they lean on (cell_placard + clearance_pair;
  clearance_pair + holm_taxonomy, on AUTHORITY and MECHANISM), and so
  does shift 2's (index_fail + growth_front, commit 4b). Every filer
  holds every report-valid card either way; this only changes which
  titles the report's readiness line names before the chain is done.
- **No separate sentence relating VG-0031 to VG-0009** (the ChatGPT
  triage asked for one). The placard's footer and the archive read now
  make VG-0009 visibly the two standards' origin; VG-0031 stays the
  stock strip's and MV-11's marker's. Both pairs say "one programme", and
  no false conclusion is made true by leaving the relation implicit. If
  a second blind solve stumbles on it, one clause in holm_taxonomy or the
  certificate is the place.
- **"Command" kept in shift 1's true label** rather than "key C0-ASH":
  the shift asks who, and the chain gives it (the protected authorisation
  cache, "one level up", a K-BLACK lane the supervisor cannot clear). The
  second blind solve is the check.
- **The reader's locker wording** is not in the evaluation or the
  external notes, which say only that lockers and cells must share one
  sequence. I wrote it to the painted room: eight lockers stand there
  (tools/build_holding_row.gd, four LOCKER tiles of two doors), the cell
  plates run 07-19 with a bare plate on the empty cell
  (tools/build_backdrops.py PEN_FIRST_NUMBER, test_cell_plates). So: six
  plated 01 to 06, two plates blank, "The first cell plate reads 07." The
  harness pegs 9-12, which collided with cells 09-12, are gone. No art
  changes.
- **The optional tweaks in the evaluation's table** - L3's Holm card 1
  ("Ester Holm takes the log without asking what it is...") and L5's
  sharper 02:41 ("flagged unreadable, media fault, work order raised") -
  are marked optional and were not in the order's list; untouched.
- **Gemini's and ChatGPT's other revisions** (name the oxygen reclaim in
  RUIN, a visceral line for the auditor, the action budget, the good
  ending's last card on concrete objects, translating the tag fields) -
  not ranked by the synthesis; untouched.
- **CONTEXT 6c's "first two clues / last two clues" tell** in shift 1
  (Mara needs seal_marks + manifest_override, the true one camera_2314 +
  command_access) - not reworked; with Ilyan's decoy needing
  manifest_override + command_access the pattern no longer holds across
  the shift's three, and shift 2's no longer holds at all (4b).
- **Must not change** - held: no verdict per shift; Command's refrain;
  "it did not need to."; shift 2's assay-to-tag numbers (4.1/60, 9 d/≤10
  d, 3%/≥95%, 2.4/≥2.0 m, 11°/≤12 °C - only the tag's field name grew
  COMPETITOR); shift 1's minute chain and the hand cart against "no wheel
  marks either side"; the night-3 clock; BIO-6, K-BLACK, C0-ASH,
  ORIG-ACC VG-0031, "Accessions are not reissued", "AMENDED, SB-17",
  Holm's 117 against 116; the named lines; the strict chain (no
  `requires` changed); side scenes never decisive (none is in the fair
  play table).

## Gates run on this branch

- The suite after every item (headless, the runner untouched): TESTS
  PASSED each time; no SCRIPT ERROR or Parse Error; the engine ERROR lines
  are the same five fixtures' as on `a4cad8b` (garbage-JSON loads, a
  missing Sprite2D) plus the known body_test_motion and "no tile at (8,
  3)" lines.
- test_text_fits_panels at 100%, 125% and 150% (it measures every
  dialogue line, card, clue, conclusion and warning at each step): green
  after every item. No box was widened. The tightest of the changed texts
  are shift 1's and shift 2's closing cards, 12 px spare at 150% (the same
  line count as before), and shift 3's briefing, 32 px.
- test_content_loader's word lint green; JSON valid, LF, formatting kept,
  the two no-break spaces in "I. Ilyan" intact.
- Not run here (windowed): RUN_CERT, WALK_AUDIT, the captures. playtest_run
  picks the true conclusion by is_canonical, so the reorder does not break
  it. Store shots whose words changed: 10_mara_alarm (the alarm line), any
  ch1/ch3 report shot (order, three cards in shift 1), 08_final_choice only
  if it shows the plain-submission door's detail.

## After the blind round (2026-10-17)

Both blind readers filed the true conclusion in all three shifts (shift 1
8/10 and 8/10, shift 2 9/10 and 9/10, shift 3 8/10 and 9/10). Both, and the
QA lead, noted that nothing every filer reads ties key C0-ASH to Command,
although the true shift-1 conclusion says "Command lane power". Fixed:
recover_audit now ends "...is filled in here: a C0 key, Command's own.", and
the command_access card adds "C0 is Command's own key series; no desk on
this deck holds one." QA also noted eight lockers against "Eleven badges":
crosscheck_clearance now reads "Eight badges, eight matches." (MV-11 stays
a series number). The blind copy for any further solve should be cut
before "## The final question" - the endings give answers away.

## After round 4 (2026-10-17, branch claude/round4-sprint)

The round 4 review (docs/reviews/round4.md, group 5) changed text the table
quotes; the rows above are updated to match, and no proving line moved off
the chain. R4-05: the cross-check's text now says "MV-06: Class 3, forty
hours, governing OH-0092.", so the hours-to-OH-0092 link is on the chain,
not on the board only. R4-06: the handler is MV-06 (a plated locker's
number), not MV-11, which the locker read had made a cell number. R4-15:
the clearance card leads "Governing OH-0092 (ORIG-ACC VG-0009 per index)."
and keeps the marker's VG-0031. R4-16: shift 3's three conclusions all ask
for ORIGIN, AUTHORITY, MECHANISM and INTENT. R4-14, R4-18 ("That is what
his silence cost.") and R4-34 ("badge MV-04 (VALE, M.)") are wording only.
The must-not-change list holds: no `requires` changed, the minute chain and
every named token are as they were.

## After the polish sprint (2026-10-17, branch claude/polish-sprint)

The free-model reviews' triage (docs/reviews/external/2026-10-17-free-models.md)
and round 4's group 8 changed text the table quotes; the rows above are
updated. R4-35 adds shift 2's third conclusion, `rask_sabotage`, refuted on
the chain by the supply loop's "Nobody retrofitted this." and the tag
stock's line; it changes no `requires` and no proving line. GLM edit 5
made the tag line "...and no field on it is for food." (the pin in
tests/test_story_fair_play.gd follows it); the true shift 2 label reads
"hitting" for "meeting" (GLM 6, which found "meeting" could be read as
"encountering"); the certificate's residue is "any accession that went
into both series", and the archive read now says on the chain that it
claims none did - the lie the player catches, stated where every filer
reads it. GLM 12 ("it did not need to.") is on the must-not-change list
and was not taken. The must-not-change list holds: every code, number and
named token is as it was.
