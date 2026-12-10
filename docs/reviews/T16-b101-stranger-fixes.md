# T16: build 101 candidate, fixes for the T15 stranger review (N3, N1, N2, N5)

Branch `claude/b101-stranger`, from `cfa2424` (build 100 candidate). Review: `docs/reviews/T15-b100-stranger-review.md` on `544ceea`.

| # | Fix | Test |
|---|---|---|
| N3 | Demo end card: the send line's leading key (O, pad Y) is drawn as a keycap like the key row (`DialoguePanel.lead_key_line` / `lead_key_cap()`; main sets it for the card, follows a device change; gone when the tab is refused). `body_label.text` keeps "O send it ..." | `tests/test_t16_stranger_fixes.gd` N3 (en/vi/ja x keyboard/pad) |
| N1 | Opening line 2 "Walk with arrow keys or WASD." (x9); the room key strip shows `W A S D / ↑ ← ↓ →  move` (pad: one stick) | N1 + strip fits 640 px |
| N2 | Opening line 3 "Three tasks, top right. Then file the report." (x9): says where the 3 tasks are; the counter keeps its own word (ACTIONS / LƯỢT / 行動). Stays in lo77's budget (30 words, under 20 s). | N2 + lo77/lo85/options-fit updated |
| N5 | Duty list rows are the face's own height (`HudCanvas.duty_row_height`): 14 px in ja/zh, 12 px elsewhere. | N5 rows as drawn (`duty_row_tops`) |

Checks (cloud, Godot 4.7.1, Xvfb/opengl3 software renderer): test-first red 76 -> green; full suite TESTS PASSED; check_translations 0 hard misses x8; CJK faces re-cut (zh 1388, ja 1286 chars; Fusion Pixel 2026.10.16, fontTools 4.60.1) then `--editor --quit`; RUN_CERT plain / --opening / --lang=vi (26 shots), --demo and --demo --lang=ja PASSED. Fresh-context review: 0 blocking, 4 non-blocking, all 4 fixed (cap test hangs from the line's first character, rows-as-drawn test, line cleared on the next card, de Sie form).

Before/after sheets en/vi/ja at 640x360: `/mnt/project-files/forge/b101-stranger/`.

Not checked: real GPU (VISUAL_CHECK fixtures for poses that show the opening lines, the key strip or a ja duty list will differ and must be rebuilt on the real machine), browser/itch frame, real pad, native read of the new lines.
