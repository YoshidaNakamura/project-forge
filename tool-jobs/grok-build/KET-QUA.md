NO FINDINGS

Godot: NOT RUN (no `godot` binary here). Diff reviewed: `origin/main` ec6e096...`origin/claude/board-play-proto` 7ccb959, 25 files.

Turning the flag on does not reject a build-102 save. Those saves hold only key links. `restore` accepts them, then `_lock_if_due` locks complete sets (shift 1 size 2). Pins and filing stay; links do not gate `can_submit`. A locked link cannot be taken off.

Save/reload on a v2 board: `snapshot` writes `board.locked` only while the flag is on (`case_board_state.gd:281`). `restore` puts those keys back, then locks more only if leftover true links still fill a set (`case_board_state.gd:360`). The set locks on the draw that completes it, so a normal save already has it. Reload does not add or drop a stamp.

One save does reset, and only after a wrong link meets a flag-off build. `restore` returns false at `case_board_state.gd:330`. `main.gd:4378` falls back to chapter start and the shift starts over. Main refuses that same link; only this branch can write it, and only with the flag on. The suite already asserts it (`test_t30_board_play_v2.gd:103`). No preset carries `board_play_v2`, so the 47 itch saves do not hit it unless a later build turns the flag off after they have drawn one.

`link_check`: chapter_1.json 2, chapter_2.json 3, chapter_3.json 3. `link_threshold` takes int or float. A missing value stays 3.

Input: mid-link ESC steps back one pick (`case_board.gd:583`), then closes. `open_board` still closes the board. At 4 unchecked links a fifth is refused and an unchecked link still comes off. No path leaves the board up with no way out.

Flag off matches b102 for a b102-shaped save: snapshot keys stay `placements` and `relations`, no `board_log`, no stamp, slot price stays n/minimum, cards still name a slot, a wrong link is refused.

Strings: vi, ja and zh_CN msgstr for the new lines are filled. Those glyphs are in forge_pixel (vi) and the fusion cuts (ja added 詞; zh cmap unchanged).
