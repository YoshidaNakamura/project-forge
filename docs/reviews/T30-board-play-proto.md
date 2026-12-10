# T30: board-as-play prototype (T28 proposals 2 then 1), behind one switch

Branch `claude/board-play-proto`, from `claude/b102-candidate` a11c7fa, 10-11/12/2026. Merged into nothing.

## The switch

- `SettingsService.board_play_v2()`: feature `board_play_v2`, which no export preset carries; the harness pins `board_v2_forced` (0/1, -1 = ask the build). Off, every code path is b102's: the suite and plain RUN_CERT pass unchanged.
- To try it in a build: add `board_play_v2` to a preset's custom features (do NOT ship it that way before a real-player check).

## What changes when it is on

Proposal 2 (no live per-slot tell):
- Slot tabs and the FILE pane read "N pinned" in ink, never OK-green, never "holds/short". A card pinned where its clue does not count sounds (board_pin) and reads (PINNED) like one that does; no "does not answer" line.
- The FILE plate's frame never goes green; it says "ENTER open the report" once the shift's chain allows filing.
- Also removed, because they are the same tell: the evidence card's "B case board · SLOT" (now "B case board") and the board opening on the card's slot, and the board jumping to FILE when the case first holds.
- A refused filing: "The record does not hold yet: N of M slots short." (count, no slot names; R3-01 keeps a number). "Not yet collected: <clue>" is unchanged: it is about gathering, not placing (open question below).

Proposal 1 (links the player draws, checked in threes):
- CONNECTIONS is a picker: a piece, a verb (the shift's own, each once), a second piece. ESC steps back one pick; ENTER on a link already made takes it off. Any two different pieces of the shift with any of its verbs can be drawn: wrong links included, saved and restored.
- `true_link_count()` checks the links against the authored allowed_relations. At 3 true links CONNECTIONS stamps "THREE LINKS HOLD" (x2 at 6), naming none. Links still do not gate filing or the ending.

## Evidence

- Test first: tests/test_t30_board_play_v2.gd, red (16 failures + 3 missing functions) at 07d2676, green after.
- Full headless suite TESTS PASSED; check_translations 0 hard misses x8 (6 new strings, my translations, no native read); CJK faces re-cut (test_cjk_coverage green).
- RUN_CERT plain PASSED (26 shots). RUN_CERT `--board-v2` PASSED en and `--lang=vi` (29 shots): each shift draws one wrong + three true links by key, sees the stamp, no slot green, files the true conclusion, good ending.
- Pictures (1280x720, cloud software renderer): /mnt/project-files/forge/board-play-proto/ ({en,vi}-01..05). Tool: tools/capture_board_v2.gd `-- --lang=vi`.

## Fresh-context review (read-only, real tests run): 0 blocking

- Fixed: removing a link and watching the stamp told which links were true. A stamp once earned now stays (`stamps_earned()`, the most sets of three held); it is recounted only on load, so remove + save + reload still leaks (costly; Obra Dinn-style locking would close it). Test added red first.
- Fixed: a mouse click on the hint row's ESC pair closed the board mid-link; it now steps back like ESC. The hint row still reads "ESC close" (left as is).
- Stated choice: a save made with the switch on that holds a wrong link does not load in a build with it off (the board's restore refuses it and the snapshot resets). No preset carries the switch, so only testers can meet it.
- Not changed: the report panel shows ready / "N of M short" per conclusion as you pick, and BoardReadyCue sounds when the report opens with a case that files: that is the filing moment.

## Decisions and what was left out

- Kept: "Not yet collected" names a missing clue (scope was slots). Kept: the report-ready chime when the report opens with a filable case (it is the filing moment).
- Not done: real-player check (T28 says this must come before any ship); real GPU look; pad play of the picker; mouse beyond the shared list click; VISUAL_CHECK, EXIT_GATE, exports.
- Balance: shift one offers 6 pieces x 6 verbs x 5 pieces = 180 links, 6 true; a stamp needs 3.

## T30b (11/12, Asus after a real-GPU look + Grok G-BD1 + Copilot CP-T30)

- (1) Locks: when the unchecked true links reach the shift's check size, the first that make it up LOCK: shown as HOLDS (list tag, readout), cannot be taken off (refused with a line). The stamp counts locked sets (`stamps_earned` = locked / size), and the locks are saved (`board.locked`, only with the switch on), so stamp - take off - reload no longer tells anything (Copilot CP-T30, major: red on f4d8831 x3, green now). The T30 "sticky stamp" is gone.
- (2) At most 4 unchecked links (`CaseBoardState.MAX_DRAFTS`). With 4, a fifth is refused at its first piece, a true one too: accepting a link only when it would lock would itself tell.
- (3) Check size is data: `board.link_check` in content/chapter_1.json = 2, chapter_2/3 = 3 (default 3). Stamp words: TWO / THREE LINKS HOLD (`STAMP_WORDS`, "%d LINKS HOLD" otherwise).
- (4) CONNECTIONS has its own key row: "UP/DOWN choose · ENTER pick or take off · ESC close", mid-link "ENTER pick · ESC back" (+ CLICK forms). Off: b102's row.
- (5) progress.json `board_log` (switch on only): {t unix s, ch, op draw/remove/lock, link from|verb|to, true}, last 400 kept, written at once without counting a save. Not in any code, form or link (form_url takes explicit arguments).
- Fresh review: 0 blocking. Fixed: restore kept the board's own locks instead of the save's (red x2 -> green). Left for Minh: the log's plain "true" field lets a player who opens progress.json read whether a link is true (it was asked for; alternative: log only the link and work truth out later from the content). Turning the switch off drops the log on the next save.
- Evidence: suite TESTS PASSED; RUN_CERT plain PASSED (26); --board-v2 PASSED en + vi (1 wrong + check-size true links by key per shift, locks, log, good ending); 0 hard miss x8 (10 new strings, my translations); CJK re-cut. Shots: /mnt/project-files/forge/board-play-proto/{en,vi}-01..06.
