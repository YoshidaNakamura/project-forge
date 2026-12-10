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
