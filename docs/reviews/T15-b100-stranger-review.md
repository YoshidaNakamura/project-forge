# T15: build 100 candidate, read as a stranger (cfa2424)

Reviewer: fresh-context cloud thread (rule 3 layer 2, AGENTS section 5). I did not read
the b100 diffs or the other threads' reports before playing. Report only: nothing was fixed.

**Verdict: 0 blocking, 7 non-blocking.**

## How it was played

- Build: `claude/b100-candidate` @ `cfa2424`, Godot 4.7.1-stable Linux, `--editor --quit` import first.
- **Software renderer:** cloud container, Xvfb, no GPU (llvmpipe/OpenGL). Colours, shaders and
  frame pacing may differ from a real machine; layout and text do not.
- Path = the web demo's own switches: `demo_shift1` + `opening_trial` pinned on (as the "Web Demo"
  preset sets them), intro cutscene ON (first run), then title, intro, opening lines, shift one,
  board, report, filing, the demo end card, then O with the browser tab refused.
- Driver: a copy of `tools/playtest_run.gd --demo` (not committed) that (a) lets the intro and the
  opening play out on their own timers instead of skipping them, (b) asks for each task the way a
  player's E does (`_on_interaction_requested(target)`, so every COMMIT confirmation shows and
  is confirmed with ENTER), and (c) takes a shot every time the visible text changes and holds
  for 10 frames, and logs every visible Label/RichTextLabel/Button with its font size, on-screen
  scale, box, line-count overflow and width overflow. Copy:
  `/mnt/project-files/forge/b100-review/review_play.gd` (+ `picker.gd` for the first-run language picker).
- Runs: en, vi, ja at 640x360 and at 1280x720. 42 to 51 shots per run, 275 shots in all, plus the
  first-run language picker at both sizes. All in `/mnt/project-files/forge/b100-review/<size>/<lang>/`,
  each run with `review_log.json` (every text on every shot, with its measurements).
- Limits: the driver does not walk (the worker stays at the spawn point, the WALK audit covers
  walking); it does not open each evidence card on the board, so the report's "NOT YET READ" line
  in the shots is a harness artefact, not a finding; the free read (seal lamp) did not show a
  shot; whether O really opens a browser tab can only be tested in a browser.

## Numbers

| Measure | 640x360 | 1280x720 |
|---|---|---|
| Smallest text (font size on screen) | **12 px** (every Label on the path; titles 36 px) | **24 px** (titles 72 px) |
| Glyph size of that 12 px font (measured on pixels) | cap height 7 px, x-height 5 px | cap height 14 px, x-height 10 px |
| Labels whose text is wider than their box / has more lines than shown | 0 of 500 label readings (en 173, vi 174, ja 153) | 0 of 451 (en 145, vi 148, ja 158) |
| Labels left off-screen once settled | 0 (the evidence toast is part off-screen only while it slides in, e.g. vi 33 vs 34) | 0 |
| UI strings in vi/ja identical to English (letters, not keys) | 0 (only `ENTER ▼`, a key) | 0 |
| Screens that repeat with nothing new | 0 | 0 |

Smallest drawn (non-Label) text found in the code on this path is 12 px too (`draw_string` sizes);
the only smaller size, 9 px, is the pause menu's progress code, which is not on this path.
The intro's skip hint box ends 2 px below the 360 px edge (y 346 + 16); its glyphs are not cut.

Not counted as issues: the "CARGO C" floor sign is English art in every language; key names
(ENTER, ESC, WASD, E, B, O, R) stay in Latin letters by design; a code read with O for 0 is
accepted by the checker (`tools/check_completion_code.py` maps O to 0, I and L to 1).

## Does a stranger understand O sends the code?

**Probably yes, but only from the key row.** The end card says it twice: the body line
"O send it - opens the form with the code filled in" (vi "O gửi mã - mở form góp ý, mã đã điền sẵn",
ja "O 送信 - コード入力済みのアンケートを開く") and the key row `[O] open the form` /
`[O] mở form góp ý` / `[O] アンケートを開く`. The key row draws O as a keycap, the body line does
not, so the body line reads as a bare letter (in vi it can read as a word). The key row only shows
once the text has finished typing. When the tab is refused, the card says what to do instead in all
three languages ("Note it down, then type it into the feedback form on the game's page"), and the
key row says `[O] no tab opened`. Only a test with a real new player settles this. See N3.

## Issues

Every issue has its screenshot in `/mnt/project-files/forge/b100-review/issues/` and the
original shots in the run folders.

| # | Level | What a stranger meets | Where (shot) |
|---|---|---|---|
| N1 | non-blocking | The opening says "Walk with the arrow keys" (vi "các phím mũi tên", ja "矢印キー"), then the key row under the room says `W A S D move`. Both work (InputMap: WASD + arrows), but the two screens disagree about which keys. | `issues/N1-N2-…-en.png`; 640x360/en/18_auto, 19_ch1_room (same in vi, ja) |
| N2 | non-blocking | "Do tonight's three tasks" next to a counter `ACTIONS 0/7`. The checklist has 3 tasks, the counter 7 actions, and filing spends the 7th (6/7 → 7/7). A stranger can read "three tasks" as "three actions". | same sheet; 640x360/en/18_auto, 33_auto, 40_auto |
| N3 | non-blocking | The end card's send line starts with a bare "O" with no keycap, in all three languages; only the key row has the keycap, and it appears after the typing ends. | `issues/N3-send-line-bare-O-en-vi-ja.png`; en 48, vi 49, ja 42 `_demo_end_card` |
| N4 | non-blocking | ja: the report's unread note joins card names with an ASCII ", " while the names contain "、": `未読：架台2-4、23:14に空, 一段上の操作者欄, …`. The list's borders are hard to see. | `issues/N4-ja-unread-list-ascii-comma.png`; 640x360/ja/38_ch1_report |
| N5 | non-blocking | ja: the checklist (top right) has 0 px between lines at 640x360; the kanji of one line touch the next. Readable, cramped. | `issues/N5-ja-objectives-no-leading-x4.png`; 640x360/ja/33_auto |
| N6 | non-blocking | All body text is a 12 px pixel font: x-height 5 px at 640x360. Fine at 1280x720 (10 px x-height); only hard to read if the browser shows the canvas at native 640x360. | `issues/N6-12px-font-cap7-xheight5-x8.png` |
| N7 | non-blocking | The intro promises "After Bay C they rotate you: Growth Ring B, then G" and "Ilyan reads every line"; the demo ends after Bay C. The end card does say "This demo covers only shift one, the first of the game's three shifts", so the promise is disclosed, not broken. | `issues/N7-intro-promises-ring-B-G.png`; 640x360/en/12_auto |

## Path the shots cover (640x360/en numbering; other runs differ by a few)

00 language picker (first run) · 01-02 title · 03-14 intro, six frames (each shot while typing and
once whole) · 15-18 the four opening lines · 19 room with the first-step hint · 20-21 case board ·
22-33 the six COMMITs, each confirmation and its NEW EVIDENCE toast · 34 room after work ·
35 FILE tab · 36-38 report, conclusion chosen · 39 FILED stamp · 40-41 report filed card ·
42-48 END OF SHIFT ONE card filling up, with code · 49-50 O pressed, tab refused.
