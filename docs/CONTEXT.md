# Project Forge — Working Context

Single-file handoff. Read this first; it should be enough to resume work without
re-reading the repo. Last updated **2026-08-26** (takeover assessment session).

---

## 1. What this project is

A single-player, no-combat 2D top-down mystery in Godot 4 — a self-coined
**"Duty Route Mystery"**. You play a night-shift worker on an overcrowded
post-apocalyptic pioneer ark; routine maintenance duties slowly reveal that the
colonisation mission is cover for an ecological weapons programme.

Signature mechanic: **action-based soft time**. A per-chapter counter of
*meaningful actions* (6 in Chapter 1). Movement, reading and arranging evidence
are free, so the game never punishes thinking. Escalation runs
GREEN → AMBER (action 3) → RED (action 5).

- Full intended scope: Windows/Steam, 3–5 hours, 5 chapters, 6 NPCs, 4 endings.
- **What exists in this repo: Chapters 1, 2 and 3**, ~35–45 minutes end to end.
  Ch1 "Cargo Bay C / Seal Breach"; Ch2 "Growth Ring B / Second Growth";
  Ch3 "Holding Row, Block G / Common Stock".
- Design spec: `docs/superpowers/specs/2026-07-16-project-forge-design.md`
- Master plan (2,840 lines): `docs/superpowers/plans/2026-07-16-project-forge-prototype.md`

### The case in Chapter 1
Container BIO-6 goes on HOLD at 23:10. At 23:12 a Command key (`C0-ASH`)
authorises Lane 2 under class `K-Black`, which cargo staff cannot issue. At 23:14
surveillance shows BIO-6 already moved, with worker **Mara Vale** *outside* the
boundary. At 23:18 her badge opens the outer cage; at 23:19 a breach incident is
opened against her. The seal's outer stripe sits *on top of* the hazard mark, so
C-17 was rebuilt after the container moved. **Truth: Command moved BIO-6 before
the record existed and used Mara's later entry to conceal it. She is framed.**

---

## 2. Environment — verified working on this machine, 2026-08-26

Godot had been uninstalled from this PC; it was reinstalled this session.

| Component | State |
|---|---|
| Godot 4.7.1-stable | **Installed** via winget (portable, user scope) |
| Python 3.11 / 3.12 | Present |
| Pillow, numpy | **Missing** — needed only to regenerate art/audio |
| ffmpeg 8.1.1 | Present (needed for OGG encoding) |
| uv 0.11.19 | Present |
| Godot export templates | **Installed** (4.7.1) — `.exe` builds |

Godot binary (use the `_console` variant so stdout is visible):

```
C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe
```

### Commands that matter

```powershell
$Godot = "C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe"

# 1. Import pass — MANDATORY once on a fresh clone, or nothing loads
& $Godot --headless --path . --editor --quit

# 2. Test suite (prints TESTS PASSED / TESTS FAILED: n; exit 0 / 1)
& $Godot --headless --path . --script res://tests/run_tests.gd

# 3. Play it
& $Godot --path .

# Regenerate assets (needs Pillow + numpy + ffmpeg), in this order:
python tools/generate_prototype_art.py
python tools/generate_prototype_audio.py
python tools/generate_prototype_music.py   # the score; asserts its own audio metrics
# The painted rooms: backdrops from the scenes' tiles, the cast, the signs.
.venv/Scripts/python.exe tools/build_backdrops.py
.venv/Scripts/python.exe tools/build_cast_hd.py
.venv/Scripts/python.exe tools/build_signs_hd.py
# The room scenes are the source of truth (BUG-01): tools/build_*_room.gd
# refuse to run over a painted room; `-- --overwrite` rebuilds the unpainted
# room from scratch and loses everything the painted room carries.

# Export. The preset names are exactly these - a wrong name FAILS WITHOUT A
# NONZERO EXIT, leaving the previous binary in place looking freshly built.
& $Godot --headless --path . --export-release "Web" build/web/index.html
& $Godot --headless --path . --export-release "Windows Prototype" build/windows/ProjectForge.exe

# Then always: does the build contain what it needs, and is it current?
.venv/Scripts/python.exe tools/verify_export.py
```

The test runner takes **no arguments** — to run a single suite you edit the
`SKIP` constant at `tests/run_tests.gd:3`. There is no CI anywhere.

---

## 3. Verified state (evidence, not assertion)

Run this session on Godot 4.7.1:

- Import pass: **exit 0**, clean.
- Test suite: **`TESTS PASSED`, exit 0.** (JSON parse errors printed during the
  run are intentional — a fixture feeds corrupt saves to exercise recovery.)
- Boot smoke: **exit 0**; renders correctly at a true 1280×720.
- **Full Chapter 1 playthrough driven through Main's real interaction path
  (`request_target → confirm → commit_interaction`) completes**: 6/6 actions,
  all 4 clues granted, escalation flags fire (`amber_alarm`, `red_lockdown`),
  board fills, report submits, `chapter_complete = true`.

So the rules engine, content pipeline, save format and core loop genuinely work.
What was thin was everything the *player* sees - see 5a for what has since been
fixed - and everything needed for chapter 2, which is still open.

---

## 4. The blocking decision — read before planning any new feature

This prototype was **designed as a measurement experiment with a kill switch**,
not as the first slice of the game. From the plan: *"Running is necessary but is
not success."* Ten gates must pass across **eight fresh, un-briefed
participants**; a clean run with one failed behavioural gate is a failed
experiment, and the mandated outcome is kill/pivot rather than continue.

**Status: `docs/prototype/revision-log.md:17` — Decision: blocked.**
`playtest-observation.csv` holds 8 participant rows and **not one data point**.
The playtest has never been run. Every human gate is `pending`.

> Building Chapter 2 before this gate resolves is exactly the move the project's
> own design forbids. The cheapest next step is the playtest, not more code.

Caveat worth knowing: the one gate marked PASS (authoring cost, 0.02 hours) came
from an **AI agent re-texting Chapter 1's existing targets in 52 seconds without
ever booting the game**. It does not measure human authoring cost.

---

## 5. Findings, ranked

### First, a correction — read this before trusting any "the ending is broken" claim

Accusing Command (the truth) and accusing Mara (the framed innocent) produce
**byte-identical endings**. I verified this by running both paths. It is tempting
to call that a broken climax. **It is not — it is the specified design.**

Both quotes are from `docs/superpowers/specs/2026-07-16-project-forge-design.md`,
which is written in Vietnamese:

- Line 141: *"Report lưu pillar conclusion của chương nhưng không tiết lộ
  đúng/sai."* (The report stores the chapter's pillar conclusion but does not
  reveal right or wrong.)
- Line 306: *"Game không xác nhận correctness tại report của từng chapter; việc
  Redirect xuất hiện chỉ là payoff ở final synthesis."* (The game does not confirm
  correctness at each chapter's report; Redirect appearing is only the payoff at
  the final synthesis.)

The architecture defers all payoff: each chapter stores a *pillar conclusion*, and
after Chapter 5 an **ending resolver** reads all five pillars plus a final choice
to select one of four endings. The player's choice **is** recorded — verified,
`report_service.gd:42,51` persists it into the checkpoint. `is_canonical` is
deliberately never exposed, and two tests exist specifically to enforce that
(`test_report_service.gd:41,76`).

**The practical consequence for the playtest:** the "reached an evidence-backed
conclusion" gate cannot be scored from what the player sees, because the game is
built to tell them nothing. The facilitator must read the submitted hypothesis out
of the save file. Plan the session that way.

### 5a. Fixed on branch `fix/pre-playtest-blockers` (2026-08-26, staged, not committed)

Every item below was reproduced first, fixed, then re-verified by running the game.
The suite is green and a full scripted playthrough still completes (6/6 actions,
4 clues, report submitted, chapter complete).

1. **Accusation screen showed raw internal ids.** `report_panel.gd` now takes the
   authored `reports` (and `clues`) from chapter content via `configure()` and
   renders the real sentence - *"Command moved BIO-6 before the breach record,
   then used Mara's later entry to conceal the transfer."* - plus a
   `CONCLUSION n OF m` indicator. The unreviewed-evidence warning likewise shows
   clue **titles** instead of ids. The hardcoded id list is gone, which also
   removes one of the chapter-2 coupling sites.
2. **False "checkpoint damaged" warning on the second launch.**
   `load_with_recovery()` now returns a `damaged` array listing only candidates
   that existed on disk *and* failed; `main.gd` shows the notice only when that
   array is non-empty. A missing `checkpoint.json` on a fresh start is absent,
   not corrupt. The notice also clears when the briefing is dismissed, and was
   moved to y=56 so it cannot collide with the dialogue.
3. **No collision anywhere.** `build_cargo_room.gd` now adds a physics layer to
   the TileSet and a full-tile collision polygon to a deliberate `SOLID_TILE_NAMES`
   set (walls, glass, bulkheads, terminals, crates, BIO-6, planters). **RAIL_H
   and RAIL_V are deliberately excluded** - the rail lane spans the full width at
   y=10-11 with anchors on both sides, so a solid rail would sever the room.
   Verified: the player driven at (-600,-600) for 65 ticks now stops at (37, 214)
   instead of leaving the map at (-526,-302).
4. **A placed board card could not be removed.** `CaseBoardState` gained
   `is_placed()` and `remove_node()`; `case_board.gd` makes Enter a toggle, and
   the option line says `[ON BOARD - ENTER REMOVES]` / `[ENTER PLACES]`.
   Covered by a new `_test_remove_node_rules` case.
5. **Nothing ended the chapter.** `_present_chapter_end()` shows a terminal
   *END OF CHAPTER 1* card once `is_prototype_complete()`, and re-presents it if
   dismissed, so controls stay locked and the participant knows the session is over.
6. **The board's placement summary was raw JSON.** `_placement_summary()` renders
   `ACTOR: C0-ASH access  SEQUENCE: 23:14 transfer, Reordered seal marks  MOTIVE:
   K-Black override` instead of `JSON.stringify(placements)`.
7. **`playtest-observation.csv` was malformed** (25 header fields, 26 per row).
   All rows are now 25.

Also fixed while in there, all found by looking at real captures:

- **UI drew *underneath* room sprites.** The panels are Controls under a plain
  `Node`, sharing the world canvas, so machinery painted over dialogue text.
  They now carry `z_index = 100` (notice 101). The HUD is a CanvasLayer and still
  draws on top, so the board and report panels were reflowed into y=52..324 to
  stay clear of it and of the caption row.
- **The briefing overflowed off-screen** and collided with the accessibility
  caption. The dialogue panel gained a `Backdrop` ColorRect and enough height for
  all 8 lines, with `scroll_active = false`.
- **The dead `Submit` button** now has `focus_mode = 0` so it can never take focus,
  and reads `ENTER to SUBMIT` since it is not clickable.
- **Repo hygiene:** `.godot/` added to `.gitignore`; a new `.gitattributes`
  (`* text=auto eol=lf`) ends the permanent `.import` line-ending churn - those
  14 files are no longer perpetually dirty; the 31 generated `.uid` files are now
  tracked as Godot 4.4+ expects.

**New regression guard:** `tests/test_room_reachability.gd` flood-fills the
walkable tiles from the player spawn and asserts all four interaction anchors are
reachable. It was falsified before being trusted - sealing the rail lane
wall-to-wall makes it fail with `TESTS FAILED: 2`, naming `seal_c17` and
`cargo_terminal`.

### Still open before the playtest

- Interior collision is **boundary-plus-major-props only**. Pipes, vents, vines,
  rails and floor markings remain walkable by design. A believability pass over
  interior props is possible but must re-run the reachability test.
- The room never reacts to escalation - GREEN/AMBER/RED look identical; no script
  touches the status lamp, the lights, or the CanvasModulate.
- No y-sorting: the player draws at a fixed z-index, so depth behind props is wrong.
- No interaction highlight or "press E" prompt; `nearby_targets` is tracked and discarded.
- No title screen, pause, options, or key rebinding (the design doc asks for rebinding).

### 5b. Chapter 2 is now possible (2026-08-26, session 3, pushed)

The engine used to accept only Chapter 1's exact shape, so items 8-13 below were
hard blockers on ever writing a second chapter. That is fixed and on `main`:

- `content_loader.gd` fixed counts became structural minimums; thresholds only
  need to be positive and strictly increasing; **`action_budget` is derived** from
  the interactions that advance time and published on the loaded chapter.
- `checkpoint_service.gd` takes `configure_chapter(id, budget, thresholds)`
  instead of hardcoding `cargo_seal_breach`, a ceiling of 6 and literal ids.
- `hud.gd` reads the budget and the authored `hud_text` (the old hardcoded prose
  had already drifted from the content).
- `case_board.gd` derives its slots from the chapter's board schema.
- `main.gd` exposes `chapter_path`; threshold barks read `npc_speaker`.

Proven: a chapter with 4 duties / 5 clues / 7 nodes / 3 reports / thresholds
`[2, 4]` loads and its saves validate. Guarded by
`_test_other_chapter_shapes_load` in `tests/test_content_loader.gd`, which was
falsified before being trusted.

**Export templates are now installed** and `build/windows/ProjectForgePrototype.exe`
(107 MB) builds and launches clean:
`godot --headless --path . --export-release "Windows Prototype" build/windows/ProjectForgePrototype.exe`

### Still hardcoded (was: blocks chapter 2 - now mostly cleared)
8. **The content loader hard-rejects any chapter that isn't exactly Chapter 1's
   shape**: 3 duties / 4 clues / 6 interactions / 6 board nodes / 2 reports,
   thresholds at actions 3 and 5. A chapter with 5 clues cannot load.
9. **The save layer is welded to Chapter 1** — `checkpoint_service.gd` hardcodes
   `CHAPTER_ID = "cargo_seal_breach"` and rejects action counts above 6.
10. **~24 hardcoded coupling sites**, 8 of them hard blockers (chapter path at
   `main.gd:66`, slot ids at `case_board.gd:11`, hypothesis ids at
   `report_panel.gd:5`, the `"MARA"` speaker literal at `main.gd:235`, …).
11. **The loader validates structure but never playability.** A typo in an
   interaction's `target` loads clean, boots, and makes the chain unwinnable with
   no error. Six distinct classes of unwinnable chapter pass validation today.
   *A reachability validator is the highest-leverage thing to build before
   authoring any new content.*
12. ~~**The tile atlas contract is hand-duplicated in three places.**~~
    **Resolved 2026-08-31.** `generate_prototype_art.py` now owns the order in one
    named list (`CARGO_TILE_ORDER`) and emits `assets/art/tile_manifest.json` as
    part of its normal run. `build_cargo_room.gd` lost its `enum T` and its
    hardcoded `Rect2(208,16,16,16)`: it paints by name (`_set_cell(layer, x, y,
    "CRATE")`), derives the status-lamp region from the manifest, and refuses to
    build — `push_error` plus a non-zero exit — if the manifest is missing,
    malformed, or short a tile the room needs. `tests/test_tile_manifest.gd`
    asserts the manifest is well-formed and covers every name the builder
    publishes in its own `REQUIRED_TILES`, so the test cannot drift from the
    builder. Regenerating the room across the change reproduced
    `cargo_room.tscn` byte-for-byte apart from Godot's per-run `unique_id=`.
    A second room builder can now be written against tile *names*.
13. **`assets/art/cargo_tileset.tres` is written but never loaded.**
    `build_cargo_room.gd:13,72` uses it as a `ResourceSaver.save` target; nothing
    anywhere loads it, because the scene embeds its own by-value TileSet copy
    (`cargo_room.tscn:46-47`). So tile physics or custom data authored into the
    `.tres` would never reach the game — while the provenance ledger makes the
    file look authoritative. Two divergent copies, one of them live.

### Repo hygiene
14. `.gitignore` is only `.worktrees/` + `build/`. Missing `.godot/`; and 31
    generated `.uid` files are untracked (Godot 4.4+ expects these committed).
15. No `.gitattributes`, so Godot rewrites all 14 `.import` files with different
    line endings on every fresh import — a permanently dirty `git status` whose
    diff is empty under `git diff -w`.
16. No `requirements.txt` / lockfile for the Python tooling; versions exist only
    as prose in a dated plan document.
17. ~~`scenes/cargo_room.tscn` is **generated** by `tools/build_cargo_room.gd`
    ... the next build silently reverts.~~ Settled by BUG-01 (2026-09-24): the
    painted room scenes are the source of truth. The three room builders are
    far behind them and now refuse to run over a painted room (a scene with a
    `Backdrop` node) unless given `-- --overwrite`.

### Genuine strengths — do not refactor these away
- The five core state classes (`ChapterState`, `EvidenceRegistry`,
  `CaseBoardState`, `ReportService`, `InteractionController`) are engine-free,
  take `configure()` from JSON, and are genuinely generic. The rot is confined to
  four presentation/persistence files.
- The state-layer tests are production grade: 21 malformed-restore payloads for
  the registry alone, each asserting a rejected restore leaves zero partial
  mutation.
- `_write_text_atomic` + backup-before-write in `checkpoint_service.gd:199-222`.
- Referential-integrity checking in `content_loader.gd:256-344`.
- **Asset provenance is clean and documented** (`assets/provenance.csv`): every
  art and audio file is original, procedurally generated (Pillow / offline
  synthesis), no AI generation, no traced references. This is real commercial
  protection — keep the ledger current.
- Accessibility is the strongest part of the presentation layer: data-driven
  captions with a de-dup policy, keyboard-only throughout, no colour-only
  information, confirm-before-time-advances.

### Known documentation drift
The plan files' checkboxes are **dead metadata** — 0 of 121 ticked in the master
plan and 0 of 23 in the cargo plan, despite all that work having shipped. **Git
history is the only authoritative completion record.** `requirement-checklist.md`
is frozen at 2026-07-19 and its provenance FAIL was overtaken by the founder
approval of 2026-08-17.

---

## 6. Suggested order of work

Everything above this line is history; this is what is actually left.

1. ~~itch.io page assets~~ - **done.** Everything the page needs is in
   `docs/store/itch-page.md`, and the assets it names are rebuilt by
   `tools/capture_screenshots.gd`, `tools/build_cover_image.py` and
   `tools/package_store_assets.py` into `build/store/`.
2. **Minh creates a free itch.io account.** The only step nobody else can do.
3. Upload following the steps in `docs/store/itch-page.md` - set *Kind of
   project* to HTML before uploading or the browser-play checkbox never
   appears, and leave SharedArrayBuffer support OFF, since the single-threaded
   web template exists precisely so it is not needed.
4. After it is up: the free release IS the playtest. Watch what people actually
   do rather than running the eight-participant session the old plan called for.

The original gate - an eight-participant playtest before any new chapter - was
answered a different way: a free browser release reaches more people, costs
nothing, and produces the same evidence.

## 6b. Authoring a new chapter

1. Write `content/chapter_N.json`. Copy the shape of `chapter_2.json`; the loader
   now takes any counts (>=1 duty, >=1 clue, >=2 interactions, >=2 reports) and
   derives `action_budget` from the interactions that advance time.
   **Every relation used in `board.allowed_relations` must appear in at least one
   clue's `supports` array** - that rejection message is easy to misread.
2. Build its room with a builder modelled on `tools/build_growth_ring.gd`, which
   reads tile names from `tools/tile_atlas.gd`. New tiles go in
   `CARGO_TILE_ORDER` in the Python generator - never hardcode an atlas index.
3. Register it in `content/chapters.json`. **Nothing reaches a chapter that is
   not registered**, including the reachability test.
4. **After regenerating art, run the Godot import pass before rebuilding a room**
   (`--headless --path . --editor --quit`) or the room paints from the stale
   texture and every new tile comes out as atlas background.
5. Run the suite. `test_room_reachability` flood-fills every registered chapter's
   room and fails if an anchor is walled off.

---

## 6b-1. Two bugs that shipped, and what they say about the tests

Both were found on 2026-09-08 by audit subagents that left probe scripts in
`tools/`, and both had survived the whole suite:

- **Chapters 2 and 3 were unplayable.** Every room brings its own Player node;
  advancing a chapter froze the old one, and the `interaction_requested`
  connection went with it. `_wire_signals` is guarded to run once, so it could
  not remake it. Pressing interact from Chapter 2 onward did nothing at all.
  The suite missed it because **every test drove InteractionController
  directly**. `tests/test_player_wiring.gd` now goes through the player's own
  signal, in every registered chapter.
- **Closing the tab between shifts sent you back a shift.** Advancing wrote the
  chapter-start save but left the live checkpoint naming the finished chapter,
  and resuming reads the live one first. Guarded by
  `tests/test_chapter_boundary_resume.gd`.

The lesson worth carrying: testing the rules is not testing the game. When a
guard is added, ask which layer it exercises, and whether a player's keypress
actually travels that path.

## 6b-2. Guards that will fail on you, and why they exist

Run the suite before believing anything. These four bite for reasons that are
not obvious from their names:

- `test_text_fits_panels.gd` - measures every authored string against the real
  geometry and font metrics of the panel that shows it. A Label with autowrap
  silently stops drawing at its bottom edge, so over-long copy loses its last
  sentence *in the shipped build only*. Every clue body in all three chapters
  was being cut off on the case board before this existed. If it fails, either
  shorten the copy or resize the panel - do not raise `TOLERANCE_PX`.
- `test_room_reachability.gd` - walks every registered chapter's room. A solid
  tile spanning the width makes the game unwinnable and looks fine in a
  screenshot.
- `test_board_gating.gd` - the board must not offer evidence the player has not
  collected, in any chapter. It once handed over the answer at action 0.
- `test_title_screen.gd` - the title must not offer to CONTINUE a shift nobody
  has played, and the end of the run must name the way back to the start.
- `test_ending_resolver.gd` and `test_run_ending_flow.gd` - the payoff. Every
  choice reaches a distinct authored ending, the good one is closed to anyone
  who filed a wrong conclusion, and the run actually arrives at the question.
- `test_player_wiring.gd` and `test_chapter_boundary_resume.gd` - see 6b-1.

`tools/verify_export.py` is not a test but belongs in the same habit: it loads a
built pack into an empty project and asks the engine whether each runtime path
resolves, and refuses a build older than the newest source file.
**Never byte-scan a `.pck` for path strings** - converted resources are not
stored under their source path and a naive search reports them missing. That
produced one false alarm already.

## 6c. What a read-through of the shipped chapters found

A critic pass over Chapters 1 and 2, played as a player rather than read as
data, found four presentation faults that outweighed anything the writing did.
All four are fixed; they are recorded here because they are the failure modes
this codebase is prone to.

1. **The case board handed over the answer.** It listed every authored clue body
   and every allowed relation from action 0, including "command_access
   contradicts mara". Now gated on the evidence registry, guarded by
   `tests/test_board_gating.gd`.
2. **Any action that fired a threshold had its own text discarded**, so Mara's
   only denial and the line joining Chapter 2 back to BIO-6 never reached the
   screen. Presentations now queue.
3. **Threshold captions came from a Chapter 1 table**, announcing "Bay C sealed"
   in hydroponics.
4. **The board rendered slot ids, not the authored prompts**, so every question
   both chapters wrote was dead text.

It also named a structural tell worth keeping in mind for Chapter 4: in
Chapters 1 and 2 the canonical conclusion needed the LAST two clues and the
false one the FIRST two, so the right answer could be picked without reading it.
Chapter 3 deliberately breaks that - its canonical conclusion needs the
chapter's first clue and a late one - along with the rest of the template:
thresholds at 1 and 4 rather than 3 and 5, the NPC interviewed fifth rather than
third, four `advances_time: false` examine targets (the first free reading in
the game, which both earlier chapters promised and never provided), three
hypotheses rather than two, and hypotheses with **different** `required_slots`
so arranging the board is choosing the case rather than passing a gate.

---

## 6d. Art rules — the house style (studio review, 2026-09-24)

A six-role studio review (art director, character, environment, UI, technical
art, QA), a lead/producer debate and a creative director's plan set these.
The plan's work items (ENV-01..05, LIGHT-01..02, CAST-01..03, TECH-01,
BUG-01..02, UI-01) are logged in section 7 as they land.

- **Two densities, on purpose.** The environment - backdrop paint, every
  procedural overlay, light banding, dither cells, halos, contact shadows,
  motes, steam, transition cells - sits on the 640x360 world grid, one texel
  per world pixel (the Gemini masters' own grain is 1365/640 = 2.13 master
  px; the tile atlas is 16 px per 16-px tile). The hero layer - the cast,
  signs, icons - is two texels per world pixel (32x48 sprites at scale 0.5).
  The session-16 entry that called the backdrops "two texels per world
  pixel" was wrong. The camera and sprite visuals snap to half a world
  pixel, which keeps both grids whole on screen. A 32-px atlas that would
  unify the densities is a post-release option.
- **One source of colour.** tools/palette.py: each room's steel (nine
  steps), shared ramps (warm, hazard, foliage, glass, rust, void) and the
  derived calm-hazard ramp; interface tokens. Value ladder: environment a
  step below the cast, the cast below interactables and signs, emissives on
  top; the environment shares only the darkest step (the cast's outline,
  10,11,18) and the shadow hue with the cast.
- **Pixel art stays pixel art.** No Gaussian blur, no Lanczos in any tool
  that makes in-game art: verify_export.py lints tools/build_*.py and
  generate_icon.py (ART_LINT_OK). Its allow-list names the marketing tools
  (store images may resample) and three in-game builders still waiting for
  their pass (portraits, icon, title art) - remove each when it lands.
- **Judge by numbers as well as the eye.** tools/art_metrics.py: backdrops
  at most 64 colours and 100% uniform 2x2 blocks; captures' gameplay-area
  brightness (targets: median 35-45/255, p99 >= 200, corners <= 20).
  tools/capture_golden.gd shoots the same poses every time (rooms whole,
  close-ups on the cast, DV-4 and the first sign, no HUD) into
  build/golden/<label>/; compare against build/golden/before.
- **Layout and collision do not change in an art pass.** Depth, landmarks
  and dressing are backdrop paint or non-colliding overlays. The one
  batched Gemini session (3/4 re-layout, flat-lit re-rolls, key art) has
  its prompts ready in docs/gemini_briefs.md.
- **The scene is the source of truth for a room** (BUG-01). Tile layout,
  anchors, sprites and presentation nodes live in scenes/*.tscn; the art
  builders read the scenes (build_backdrops.py paints from their tiles),
  never the other way round. tools/build_*_room.gd are kept for history
  and refuse to overwrite a painted room.
- **Every interaction anchor frames its fitting.** Each anchor carries
  metadata/frame_rect, the visual bounds of the thing it stands for, in
  room pixels; the target bracket sits two pixels off it and leaves out a
  corner that would cross the player; the interest glint sits just above
  it. A new interaction needs a visible thing to frame (test_art_assets
  checks every anchor has one, near it).
- **Mounted things show their mounts.** A sign stands on its bracket or
  legs, a camera hangs on its arm with a shadow on the wall, a screen is a
  monitor with a bezel and a stand. Nothing floats at head height, nothing
  lies on the floor unless it is on the floor. Signs come from
  build_signs_hd.py, whose signs_hd.json the rooms' AtlasTextures must
  match (test_art_assets).

---

## 7. Session log

- **2026-08-26 (session 1)** - Takeover assessment. Cloned the repo, reinstalled
  Godot 4.7.1, ran import + tests + boot + a scripted full playthrough, captured
  live 1280x720 screenshots, audited all subsystems. No production code changed;
  this file added.
- **2026-08-26 (session 2)** - Fixed all seven playtest blockers on branch
  `fix/pre-playtest-blockers`, plus the UI layering, briefing overflow and repo
  hygiene problems found while verifying. Added `tests/test_room_reachability.gd`
  and falsified it before trusting it. Suite green, playthrough green.
  **49 files staged; nothing committed or pushed.**
- **2026-08-26 (session 3)** - Committed and pushed sessions 1-2 (`bfd5155`), then
  generalised the engine so chapters beyond the first can exist (`60117c1`).
  Installed Godot export templates and produced a working Windows build.
  Direction set with Minh: ship a tight paid game rather than the 5-chapter plan.
- **2026-08-31 (session 4)** - Free-platform-first: itch.io, browser-playable, no
  Steam fee until there is an audience. Added a Web export (single-threaded
  template, no cross-origin headers needed) and verified it boots, renders and
  takes keyboard input. Authored **Chapter 2 - Growth Ring B / Second Growth**
  from three parallel drafts, built its room, wired chapter-to-chapter
  progression and killed the tile-index duplication. Both chapters now play end
  to end.
- **2026-08-31 (session 5)** - Authored **Chapter 3, Holding Row / Common Stock**
  from three parallel drafts and built its room, including DV-4 - the one
  engineered organism the design permits showing directly. Fixed the four
  presentation faults above first, because a chapter built on a board that gives
  away its own answer is wasted work. Conclusions now accumulate across chapters
  and the run closes by reading them back. Three chapters play end to end.
- **2026-09-07 (session 6)** - Rewrote **Chapter 1**, which was the weakest thing
  in the game and the first thing anyone touches: its wrong answer refuted itself
  at action 2, and it told the player its conclusions where chapters 2-3 hand over
  objects. Added a **title screen and a restart path** - the game had neither, and
  a browser player who finished had no way back short of clearing site data.
  Then found and fixed the larger thing the title work exposed: **every clue body
  in all three chapters was being cut off on the case board**, and the report
  panel clipped every conclusion the player was about to sign. Panels resized,
  the closing run split into one card per filed conclusion, and both faults are
  now held down by `test_text_fits_panels.gd`. `verify_export.py` also refuses
  stale builds, after it passed a Windows binary twenty minutes out of date.
  Three commits pushed: `7de824d`, `2b6ed32`, `375e08e`.
- **2026-09-08 (session 6, continued)** - Built the store package. Screenshots
  are taken from the running game by `tools/capture_screenshots.gd`, which drives
  Main through real state the way a keypress does; the cover is a 3x crop of a
  staged frame with type set on it, deliberately not generated, because the
  procedural-asset provenance ledger is the game's legal footing if it is ever
  sold. Page copy, tags, embed settings and upload steps are in
  `docs/store/itch-page.md`. Commits `71b151d` and `987a9b1`.

  Known weak spot, not yet addressed: the Holding Row room (chapter 3) reads
  as flat next to the cargo bay and the growth ring - large unbroken tan
  blocks. It is deliberately kept off the store page. If there is art time
  later, that room is where it should go.
- **2026-09-08 (session 7)** - Ran a six-lens adversarial audit against
  "sellable" (36 findings, 12 survived refutation) and acted on the top of it.
  **The run has an ending now**: `content/endings.json`, a pure
  `scripts/core/ending_resolver.gd`, and a final-choice panel - four authored
  choices, four endings, one good, gated on having filed every conclusion
  correctly. Scoped to three chapters using the spec's own ids, per the logged
  decision to ship tight rather than five chapters.

  Also this session: a pause menu with volume and the controls written down;
  pillar verdicts recorded so the resolver has inputs; the holding-deck floor
  fixed and seven sleep-wing tiles laid in; and the two shipped bugs in 6b-1.

  **Every one of the audit's twelve surviving findings is now closed**, and
  spec section 15's Chapter Replay exists (see 2026-09-10). Chapter 4/5
  remain deliberately out of scope per the logged tight-game decision.
- **2026-09-09 (session 7, continued)** - The interface now keeps the
  briefing's promise: a pulsing bracket over the focused target
  (`scripts/presentation/target_marker.gd`, born and buried with each room), a
  hint line that prices E before the keypress (COMMIT / FREE / NOT YET /
  ALREADY LOGGED - "blocked" outranks "spent" because "nothing more here"
  would be a lie on a half-done terminal), and a duty panel on the HUD ticking
  off the shift. All guarded by `tests/test_target_prompt.gd`, falsified five
  ways. Also: `build/.gdignore` keeps Godot's importer out of build artifacts.
  Falsification lesson recorded: a break that CRASHES a test mid-run leaves
  the suite green while asserting nothing - the falsify harness now treats any
  SCRIPT ERROR as not-caught, and tests null-check before dereferencing.
- **2026-09-09 (session 7, later)** - Closed audit findings 5, 8, 9 and 12,
  each falsified: the board-ready cue now asks the loaded chapter instead of
  Chapter 1's two hardcoded report ids (it was dead in chapters 2-3); the
  board prices every slot against its minimum (ACTOR 1/1) and wears the
  chapter's `central_question` as its title, which the report panel repeats
  above the conclusion; the tension bed follows chapter threshold state in
  both directions (no more Chapter 1 lockdown playing over Chapter 2's quiet
  open, and a mid-lockdown restore gets its bed back) - the leak guard
  asserts on the NODE, because the pure function resets with the chapter
  whether or not the bed was told; and a total save loss is announced on the
  recovery banner while the title demotes CONTINUE to BEGIN, with a
  no-crying-wolf guard for genuinely fresh launches.
- **2026-09-09 (session 7, night)** - Closed the last two audit findings.
  The **shift log** (L): every presented line, re-readable, riding the
  checkpoint, bounded at 200 entries, new page per chapter; confirmation
  prompts deliberately absent. And the deep one - **time is a resource now**.
  Every chapter offers eight advancing actions against an authored budget of
  seven: five core, the report, and two optional side-channels that are
  mutually exclusive through one shared flag. The lockdown threshold moved to
  budget-minus-one and sets `report_only`, which every world action forbids -
  so the worst legal spend is core+optional+report and the funnel can never
  close before the core chain is complete. `tests/test_time_is_spent.gd`
  explores EVERY legal order per chapter and proves: no reachable dead end,
  no overspend, real scarcity, and at least two runs with different evidence.
  Completion changed from "meter full + report" to "report filed", or a
  frugal filer would stand in a shift that refuses to end - falsified.
  The optional clues are decorative (spec 11, `valid_for_report: false`):
  no board node, excluded from the unreviewed warning, re-readable in the
  shift log. Ch2's Rask culls their own programme; ch3's Holm names the
  unerasable store - the same store the Redirect ending uses, so the good
  ending's mechanism is now seeded in play. Falsification note: two breaks
  aimed at ch1 turned out genuinely harmless because the funnel alone
  guarantees safety there; the fragile chapter is ch2, where both optionals
  unlock early - re-aimed breaks produced the designed "reachable dead ends"
  failure. Know which chapter is fragile before trusting a green falsify run.
- **2026-09-10 (session 8)** - **Chapter Replay** (spec section 15). After a
  first ending, the title card and the closing card both offer 1/2/3: go back
  to that shift keeping only the conclusions filed BEFORE it, replay forward,
  reach a new ending. `scripts/app/progress_service.gd` holds what outlives
  every wipe - endings found, the last run's record, and the one-shot replay
  request that rides progress.json across the scene reload (memory forgets;
  disk does not). R (new game) deliberately does NOT clear endings found.
  The title footer trades its tagline for "ENDINGS FOUND n of 4" once one
  exists. Guarded end to end by `tests/test_chapter_replay.gd` - wrong shift
  two, bad ending, replay shift two, good ending, both on the record -
  falsified five ways (inherit-too-much, never-unlock, request-survives,
  digits-before-ending, record-dropped). All caught.
- **2026-09-10 (session 8, continued)** - **The game has a score.**
  `tools/generate_prototype_music.py`: four pieces, procedural sine-partial
  voices, one mode per chapter (A aeolian / D dorian / B aeolian) plus a
  two-chord finale for the decision screen. Rendered circularly so loops are
  seamless by construction, and the generator ASSERTS its own audio physics:
  peak, RMS window, DC, spectral centre, high-band share, mono fold, seam -
  and, learned the hard way, band balance: the first render put 87% of its
  energy below 120 Hz, which laptop speakers simply do not reproduce. That
  lesson is an assert now (low<=55%, 120-1000Hz>=40%).
  Playback: `music_audio` per chapter (pass-through like ambience_audio),
  MusicBed on the Music bus, the score DUCKS -60dB while the tension bed
  speaks (different keys - one owner `_sync_music_duck`, called from the
  live threshold path too, which the first guard run proved was missed), and
  the final choice stops the alarm and plays the finale at full voice.
  Founder listening review pending - files sent 2026-09-10; provenance rows
  added as review-required. If the ears say no: content `music_audio` keys
  and the finale call are the only couplings.
- **2026-09-10 (session 8, later)** - Founder locked the score in and named a
  loud chug over it; measurement agreed exactly (cargo bed -22dB RMS, belt
  AM at 2.7Hz). Beds are now pinned by RMS (`settle_rms`), the belt is an
  eighth as loud at 0.9Hz, the score stands 8dB proud, and any ambience
  louder than -25dB RMS refuses to render. Then release identity: the game
  stops calling itself Prototype (config/name, tab title), ships its own
  icon (`tools/generate_icon.py` - the hazard triangle at stamp size,
  legible at 16px), boots to a dark plate instead of the engine logo, and
  the exe is ProjectForge.exe (all references updated - verify, packager,
  docs). And the target hint gained a fourth honest state: a side-channel
  excluded by the one you took says THE SHIFT MOVED PAST THIS - it used to
  claim ALREADY LOGGED, which was false. Falsified both ways.
- **2026-09-10 (session 9)** - Clarity batch, each piece falsified. The HUD
  state line resets to GREEN — ROUTINE in configure(), so chapter 2 stops
  wearing chapter 1's lockdown text. The board's relations focus lists the
  connections as built ("ON THE BOARD: Mara Vale — was at — Cargo Bay C")
  instead of a bare count. A refused report names the gap - uncollected
  evidence by title, short slots by count - through the board's own counting
  rule (`case_board_state.valid_evidence_count`, the ONE owner both the gate
  and the message call). And the REAL reload seams were probed in a windowed
  engine with Main as current_scene: replay-digit and pause-R both survive
  an actual reload_current_scene (chapter, pillars, unpause, endings-kept
  all verified live). The exe embeds the game icon - confirmed by
  extracting it back out of the binary, not by trusting the export.

- 2026-09-10 (session 9, cont.): store page gains screenshot 5 - the final
  choice screen with Redirect visibly LOCKED (pillars true/false/true,
  "You do not have the standing to make this stick"). It sells the four
  endings claim better than any sentence. First cut generated the shot from
  a throwaway probe while package_store_assets demanded the file forever -
  a fresh clone would have broken the store pipeline. Moved generation home:
  capture_screenshots.gd now has a "final_choice_panel" step that tears down
  Main and stages the panel standalone via EndingResolver, so every artifact
  the packager requires is reproducible from the repo alone. Verified by
  deleting the PNG and regenerating end-to-end (capture -> cover -> package).

- 2026-09-11 (session 10): the founder set a visual reference (dense pixel
  station: near-black ambient, warm lamp pools, neon, greenery) and granted
  full tooling; the constraint held - no AI imagery in the game, the look is
  matched procedurally. Three fronts shipped: (1) ambience buzz fix - the
  beds carried noise plateaus and a designed 200/201.2Hz beating hum inside
  the score's register (165-295Hz); 140-700Hz is now band-stopped -18dB
  before the RMS settle, with a generator assert (<=10% in that band) and
  byte-identical tension beds proving RNG discipline. (2) AutoLights
  (scripts/presentation/room_lighting.gd): rooms scan their own tile layers,
  cluster luminous tiles, spawn PointLight2D + additive halo per cluster
  (no bloom in gl_compatibility), ceiling fixtures pace the top-wall runs
  and throw pools onto the aisle, signs become neon, the player carries a
  helmet light. Ambients dropped to ~0.24-0.30 from 0.67-0.75. (3) UI skin:
  ui_panel.png 9-slice steel plate on every panel backdrop (recovery notice
  still PanelContainer, unplated), title_backdrop.png starfield behind the
  title. All textures from generate_prototype_art.py, deterministic.

- 2026-09-11 (session 10, cont.): the founder chose to accept AI-art risk
  for graphics (asked explicitly; warned about the provenance shield and
  Steam/itch policies; he picked AI-art anyway). First deliverable: store
  key art. fal.ai was locked (exhausted balance - founder must top up at
  fal.ai/dashboard/billing for the sprite/tileset phase), so the cover was
  generated through the founder's own Gemini account via Chrome, from a
  full art-director brief (subject/composition/lighting/style/palette/
  negatives; no text - generators butcher type). Master lives at
  assets/art/keyart/cover_master.png; tools/build_cover_ai.py patches the
  Gemini watermark with neighbouring floor, recomposes to 630x500, and
  sets the title in Arial Narrow Bold + Consolas (the game's type). It
  passed the 315x250 thumbnail test. Provenance row marked AI-generated
  and founder-approved; itch-page.md now carries a mandatory honest AI
  disclosure section. Gemini brief (V1 cargo bay) recorded here: high
  three-quarter overhead cargo bay at night shift, lone worker with
  shoulder lamp lower-left in amber pool, crates/conveyors/vines, teal
  screens, one red accent, near-black blue ambient, dense 16-bit pixel
  clusters, upper third reserved as negative space, absolutely no text.

- 2026-09-11 (session 10, cont. 2): spec 17.3 lands - a TEXT SIZE row in
  the pause menu (100/125/150%, clamped steps, snap on load) persisted in
  settings.json, applied to the HUD and the dialogue panel (board/report
  keep authored sizes; their fit logic is the tested contract). Menu row
  height 26->22 so five rows fit the 112px tray - the fifth row used to
  overlap the hint line, caught by a probe screenshot before it shipped.
  Three falsifications all bite (row missing, snap leak, restyle dropped).

- 2026-09-11 (session 10, cont. 3): the paintover pipeline - the founder's
  reference quality, on the game's own layouts. Each room is rendered as a
  bright "layout plate" (no HUD/player/marker/lights, runtime sprites
  hidden; scratchpad render_layout_plates probe), repainted by Gemini
  image-to-image under a strict keep-the-exact-layout brief, watermark
  patched and resized by tools/build_backdrops.py, then drawn as a 0.5-
  scale Backdrop Sprite2D UNDER everything. Tile layers keep cells and
  collision, only visible=false - the level is still the level. AutoLights
  gains painted_backdrop mode: ambient lifts to near-white (the art
  carries the night), fixtures and steady pools stop spawning, animated
  accents (flicker/breathe) stay at half energy. Verified: markers, signs
  and NPCs align on the paint in all three rooms; walk audit 18/18 on
  real keys; suite green; both exports rebuilt (web 21MB); store repacked.
  Backdrop masters + processed copies in assets/art/backdrops/, provenance
  rows AI-marked (derived from project-owned renders).

- 2026-09-11 (session 10, cont. 4): the title screen wears the key art -
  tools/build_title_art.py crops the cover master's 16:9 upper region
  (dark sky keeps the wordmark legible), blends 30% night blue, adds a
  corner vignette; title_screen.tscn now points at title_backdrop_key.png.
  Store cover, title and rooms are one visual family. The procedural
  starfield (title_backdrop.png) remains generated for future window use.

- 2026-09-11 (session 11): contact shadows ground every character on the
  painted floors - shadow_soft.png from the art generator, spawned under
  the player (player.tscn, behind its sprite) and under each room NPC by
  AutoLights (_ground; CrowdBehindGlass excluded - it stands behind
  glass). Headless note for future probes: a SceneTree-script probe that
  reads the tree during _initialize measures BEFORE deferred adds flush,
  so AutoLights children read as zero there; windowed captures are the
  truth for anything spawned at _ready.

- 2026-09-11 (session 11, cont.): THE GAME IS ON ITCH.IO AS A DRAFT.
  gsmstudio.itch.io/project-forge (project 4997301), staged end-to-end
  with the founder's approval up to Draft: cover, five screenshots,
  description, tags, genre Adventure, AI disclosure Yes/Graphics, embed
  1280x720 + fullscreen, mobile off. Builds pushed with butler
  (channels html + windows; html auto-flagged browser-playable; creds
  in ~/.config/itch/butler_creds; future updates are one butler push
  per channel). Verified live: the title screen boots inside the itch
  embed. Form lessons: the description must be written into the
  game[description] textarea (the redactor layer does not sync from
  script edits), itch selects lazy-load their options, and files reach
  inputs by catching the dynamically created input before its native
  click. Remaining: the founder plays the draft and flips visibility
  to Public - deliberately his hand, not automated.

- 2026-09-11 (session 12): the founder rejected the draft as amateur
  ("high-school team product"; the bar he set is a professional studio).
  Diagnosis accepted and correct: the game had systems but no MOTION -
  the single loudest amateur tell. First game-feel wave shipped: the
  worker sheet's 24 frames (drawn 2026-08, never wired) now drive a
  4-direction walk cycle with idle breathing; footsteps land on stride
  frames (2 procedural taps, pitch-jittered); every panel arrives with a
  120ms UiMotion.pop fade-settle and an air cue; dialogue reveals at 300
  chars/s (accept still dismisses instantly - reveal never gates input,
  so every test keeps its semantics); each shift fades in from black
  (decorative, state switches first); painted rooms carry 20 drifting
  additive dust motes; the title backdrop swells over 36s and the prompt
  pulses. New SFX appended AFTER all existing generator jobs - the old
  OGGs re-render byte-identical PCM (ffmpeg serial noise reverted).
  Proven by a 101-frame GIF recorded from the real windowed game via
  injected input (lesson: ui_accept is bound by KEYCODE - physical-only
  Enter events sail past it; WASD is bound physical).

- 2026-09-11 (session 12, cont.): juice wave. Three cues appended RNG-safe
  (stamp, board_tick, board_pin); UiMotion grows cue()/closed() one-shots.
  A commit now lands: stamp cue, 2px room punch (elastic settle), HUD
  counter pulses 1.18->1.0. Thresholds hit with a 4px punch on top of
  their existing stinger. Board navigation ticks, placing evidence pins,
  lifting it ticks back, relations pin. Board/log/pause dismissal breathes
  out (ui_close). All decorative; suite untouched and green.

- 2026-09-11 (session 12, cont. 2): presentation wave. Endings now arrive
  as a verdict: present_ceremony() restyles the same dialogue panel the
  tests watch - 30px centred title in the ending's colour (good ends
  warm green, everything else rust), reveal slowed to 90 chars/s; both
  the queued ending cards and the closing card route through it, and
  _style_normal() restores the panel on the next ordinary line. NPC
  lines carry a speaker portrait: a bottom-right badge cut from the
  shared silhouette sheet (face crop 66,2,12x12) with each character's
  established room tint (Mara plain, Rask warm-grey, Holm cool) -
  exactly how the rooms already cast these people. Ilyan stays voice-
  only by design. Probes verified both looks; suite green throughout.

- 2026-09-11 (session 12, cont. 3): drama wave. The state line is a
  traffic light (routine green, first threshold amber, lockdown red -
  severity from authored threshold ORDER, no keyword games), thresholds
  breathe one flash of their colour over the screen on top of the punch,
  and the chapter-advance stable save announces itself with a quiet
  PROGRESS SAVED toast. Lesson re-learned the hard way: never inject a
  function definition mid-function - the tail of _on_threshold_changed
  briefly lived inside _flash.

- 2026-09-11 (session 12, cont. 4): the case board becomes a board.
  board_canvas.gd draws the focus ring as five columns - placed evidence
  as pinned cards with slot prices (n/m), the focused column bordered
  amber and offering a sliding 3-card ghost window of what UP/DOWN
  cycles, the pick bracketed cyan; FILE stands as its own column. The
  lower half stays the full evidence readout (first cut starved it to
  two lines - reading clues IS the game; reverted to the split board/
  desk layout). Pure draw layer over the untouched state machine: the
  old labels keep their text updates hidden, every board test reads
  state, suite green with zero test edits.

- 2026-09-12 (session 12, cont. 5): the filing screen files. report_canvas
  draws every authored conclusion as a full-text card (heights measured
  per label, up to three wrapped lines), the pick bracketed amber with a
  cursor, count top-right, question up top - no more one-paragraph
  carousel. Same pure-look contract as the board: state machine and
  hidden label text untouched, suite green. The store page's case-board
  screenshot was swapped for the new card board (old row deleted, new
  upload moved into position 3) and the page saved.

- 2026-09-20 (session 13): tools/playtest_run.gd - the pre-publish run
  certification. Plays one full run to the good ending and checks 17
  milestones: title, each chapter's briefing drain, board open/close on
  real B/ESC, the final choice, the good-ending resolve, the ceremony,
  and the closing card that holds the screen. Runs HEADLESS by default
  (founder asked for no game windows stealing focus; windowed runs are
  now opt-in occasions, batched and announced - the probe skips
  screenshots when there is no viewport texture). The build stands
  certified 17/17. Hard-won probe lessons, encoded in the tool: the
  dialogue panel's dismiss() is a silent hide - the dismissed signal
  rides only the real input path, so probes must tap real keys and give
  each tap a frame to land; a raw commit_interaction fills the dialogue
  queue with no presenter kick (in real play the confirm dialog's
  dismissal is that kick), so the probe kicks _on_dialogue_dismissed
  only when the panel is hidden and the queue is loaded; and the
  headless suite's habit of pairing dismiss() with a manual handler
  call is a harness convention, not a game behavior.

- 2026-09-22 (session 14): the front door becomes a menu. The title screen
  listed keys ("ENTER —", "R —", "1/2/3 —"); it now offers entries you move
  through with UP/DOWN and confirm with ENTER, drawn in the same card
  language as the board and the filing screen (title_menu.gd over
  title_screen.gd's entries array). The shortcuts survive untouched, and
  ENTER on an untouched menu still continues - so every older test and
  every player habit lands where it always did. PromptLabel stays as the
  plain-text mirror the tests assert on, built from the same entries so
  there is one source of truth. New guard test_title_menu.gd, falsified:
  making ENTER ignore the cursor fails "ENTER on NEW GAME starts over".
  Two traps re-encountered: a nonexistent method (peek vs
  peek_chapter_id) aborts a test file mid-run and the suite still says
  PASSED - always grep SCRIPT ERROR alongside the verdict; and layout
  bugs can be caught by arithmetic instead of eyes - the first cut grew
  the menu upward from y=328 and would have overlapped the footer at 312,
  proven in Python before any window opened. Founder asked for no game
  windows during work (2026-09-20); all verification here was headless.

- 2026-09-23 (session 15, Opus 5.5): the founder's third "high-school team"
  verdict read as a signal that the polish waves were aimed wrong. Root
  cause found: the game had NO font and NO theme - every label was the
  engine's default web sans, sized 12-34 in a 640x360 frame, i.e. doubled
  on screen. Fixed at the root:
  * Forge Pixel (tools/generate_pixel_font.py): an original proportional
    pixel face, 7px caps, slashed zero, wide em dash, interface marks;
    BMFont out, global theme assets/ui/forge_theme.tres, every size in the
    game snapped to the face's grid (12 body / 24 heading / 36 verdict /
    48 logo) - 42 sites. Specimen reviewed as an image, no window.
  * Dialogue: from a 75%-of-screen void to a compact bottom box - amber
    name tab riding the edge, framed portrait, reading column, blinking
    continue mark, confirmation price in amber with key hints; endings
    leave the box for a centred card over a veiled room. Box grows upward
    with the accessibility text size. text_fits_panels still measures
    every authored line against the real geometry: all fit.
  * HUD: labels keep their words (tests read them); hud_canvas.gd draws
    the instrument panel - accent-barred status plate with a 7-segment
    action gauge (spent segments take the alarm colour), status lamp,
    duty checklist plate, framed key chip; captions fade after 4s; the
    lower band stands down under any dialogue.
  * Title: shadowed pixel logotype, tracked amber subtitle
    (FontVariation spacing_glyph), hairline, menu on a legibility plate.
  Two process fixes that matter as much: capture tools now park their
  window at the screen's far corner with WINDOW_FLAG_NO_FOCUS (founder
  asked for no windows; renders are unaffected), and the title menu's
  typed-owner bug shipped to the draft yesterday was caught by the first
  such render - headless tests never run _ready, so never saw it.

- 2026-09-23 (session 15, cont.): speaker portraits. The 12x12 sprite-face
  crops scaled 4x read as placeholders inside the new dialogue frame.
  Gemini generated ONE sheet with all three (Mara Vale: late 20s, platinum
  hair, warm brown skin, cyan badge, guarded; Rask: older hydroponics
  worker, knit cap, green apron - the script never genders Rask, so the
  brief asked for androgynous; Holm: 40s, severe bun, round glasses, cool
  blue) - one sheet so the style cannot drift. tools/build_portraits.py
  finds each frame against the sheet's white margin, cuts inside the
  border, squares on the face, patches the watermark from the wall above
  (the first patch source, the shoulder, left a dark seam), and stores
  160x160 drawn at 80 - 1:1 on screen at 2x. Dialogue body now starts at
  x=114 beside the face; text-fit test still green. Also: dialogue
  visibility_changed now drives the HUD band directly, so any path that
  opens the box clears the caption from under it. Note: a Gemini "share"
  click created a public link to the portrait sheet (game art only, no
  personal data). Deleted 2026-09-23 on the founder's yes; his three older
  links on that page were left alone.

- 2026-09-23 (session 15, cont. 2): each shift opens on a chapter card -
  SHIFT n (amber, tracked), the chapter title at 2x, an amber hairline,
  and the central question, held on black ~2.4s then faded
  (scripts/ui/chapter_card.gd, spawned from _present_briefing). Pure
  presentation: skipped when Main is not in a live tree (headless tests
  see no change), the briefing is already open beneath it, and a confirm
  key lifts the card early AND is consumed, so skipping the card never
  skips the briefing. Suite, run certification and walk audit green with
  the card in the flow. Store page on itch now shows the new-look
  screenshots (old five + two old-UI GIFs replaced; shot 2 is the played
  Mara alarm moment).

- 2026-09-23 (session 15, cont. 3): the cast became three people. Rask and
  Holm had been Mara's sprite sheet with a modulate tint (Holm darkened to
  45%) - one silhouette in three colours. build_cast() in the art
  generator draws each to match their portrait: Mara (platinum tousled
  hair, brown skin, charcoal coat, cyan badge, amber rim), Rask (knit cap,
  grey tufts, olive shirt, stained green apron, green rim), Holm (black
  bun, glasses glint, high black collar, blue rim). Same 80x72 layout as
  the old mara.png so every room's SpriteFrames regions stay valid; the
  tint lines are gone. Procedural, original. Also: Main.chapter_cards
  switch - the capture tool turns chapter cards off, since its shots land
  half a second into a shift and the card would be the whole frame.

- 2026-09-23 (session 15, cont. 4): the player got a readable silhouette -
  hi-vis amber bands at chest, waist, arms and shins (the one colour on
  the deck that is always the player's), helmet lamp and visor, two-tone
  suit, arms swinging against the stride; same 96x96 sheet layout, so the
  walk animation wiring is untouched. The final choice sits over the key
  art (translucent plate), so title, cover and the decision share one
  night. Suite, run certification and walk audit green.

- 2026-09-23 (session 16): the case board redrawn as a desk. The five-column
  layout truncated every card at the new font ("Cradle 2-4, empty at",
  "Mara Val — Cargo Ba") - the core mechanic's screen could not show what
  was on it. Now: tabs across the top, one per focus, each slot with its
  price (green once it holds); the focused slot's authored prompt under
  them (slot_prompts existed all along and were never drawn); left pane
  THE CASE - every slot and its pins in full; right pane the offers -
  EVIDENCE (pick marked, PINNED tags), CONNECTIONS (two-line entries, MADE
  tags), FILE (per-slot readiness, holds/short, and a call that says
  what ENTER will do). EvidenceText moved 179 -> 208 to make room; the
  worst readout (all six links placed) is 7 lines, the box holds 8, and
  text_fits_panels agrees. Relation verbs got ONE owner,
  case_board.verb_words() ("before / after", "moved / accessed", "was
  at") - the canvas, the readout and test_report_ready all ask it; new
  guard "an authored verb id must not leak into the readout", falsified
  (raw ids fail all three chapters). Key hint now names what the keys do:
  tab / evidence / pin or unpin.

- 2026-09-23 (session 16, cont.): the shift log reads as a dossier. Each
  entry: a marker, the speaker in tracked caps, the words indented under
  it. Who speaks sets the look - the player's own record in amber with a
  pointer, recorded supervisors in cold blue-grey, the cast with an inline
  24px face (build_portraits.py now also writes *_thumb.png, downsampled
  there so it draws 1:1 beside the pixel font without softening either)
  and their portrait colour. Raw words untouched: test_shift_log reads the
  body text and stays green. Probe lesson: commit_interaction() skips the
  confirmation path that writes the log - drive probes through
  request_target + confirmed, as the capture tool does.

- 2026-09-23 (session 16, cont. 2): evidence arrives as a card. On
  clue_acquired, Main hands the HUD the clue's title, its source label and
  its first board slot; hud.show_evidence() slides a plated card in under
  the duty checklist - NEW EVIDENCE (tracked amber), the title, "from
  <source>", "B case board · <SLOT>" - holds 3s and slides out; a second
  clue replaces rather than stacks. The sound caption stays (it describes
  a sound, for players who cannot hear it). Headless-safe: the HUD stub
  in tests has no show_evidence and Main checks.

- 2026-09-23 (session 16, cont. 3): the first frame on itch is the game's.
  The web build takes seconds to arrive and those seconds were a browser's
  default grey progress bar on black. tools/build_boot_splash.py renders
  the logotype in Forge Pixel (4x, drop shadow), the tracked amber
  subtitle and a quiet "the night shift is loading" onto the night navy;
  project boot_splash shows it (nearest filtering), and the web preset's
  head_include restyles the loader's <progress> into a thin amber bar.
  Checked against a mock page carrying the exported CSS and splash at 40%.

- 2026-09-23 (session 16, cont. 4): the pause menu speaks the instrument
  language. pause_canvas.gd paints behind the menu's labels: volumes as
  the HUD's ten-segment gauge (amber on the chosen row, steel otherwise,
  OFF at zero), text size as three chips - a bar at its lowest step had
  read as empty, as if broken - and the controls and footer as keycaps
  beside what they do (the Controls/Footer labels keep their words,
  hidden). Row labels vertically centred so names, meters and values
  share a line. Patch lesson: a single-tab string replace also matches the
  tail of the same line indented deeper - line-based edits for GDScript.

- 2026-09-23 (session 16, cont. 5): the four doors, all in view. The final
  choice was a carousel of one - the locked door was only discovered by
  scrolling onto it, which undercut the design note in final_choice.gd
  itself ("a door the player can see and cannot open"). choice_canvas.gd
  now stands every option in a row of numbered cards: the pick raised and
  lit with a notch pointing at the detail beneath, the gated option in
  rust with a drawn padlock and a LOCKED tag. The existing labels read the
  pick out in full below the row (Counter and Rule retired from view);
  test_text_fits_panels re-measured the moved labels and passes.

- 2026-09-23 (session 16, cont. 6): THE ROOMS, AT LAST. The UI had been
  rebuilt screen by screen while the room - what the player looks at nine
  tenths of the time - still read as a prototype: the whole room on screen
  at once (a person 24px tall at 720p), a perforated deck on every floor
  cell (noise, no floor, no objects), flat even light. Five changes:
  1. room_camera.gd on every room's Camera2D: zoom 2 (four screen pixels
     per art pixel, whole-number scaling), eased follow, clamped to the
     room, lifted while the dialogue panel is up so speakers stand above
     it. Main._frame_dialogue sets it from the dialogue's visibility.
  2. The screen-space panels (Dialogue, CaseBoard, Report, RecoveryNotice)
     moved onto a Panels CanvasLayer (layer 2): as plain Controls in the
     default canvas they rode the camera (the dialogue drew at 2x off the
     screen edge - caught by the capture, now guarded in test_main_boot,
     falsified). Main resolves them via _panel(), tolerant of test stubs.
  3. Light map (room_lighting.gd painted mode + light_map.gdshader): a
     room-sized SubViewport cleared to the ambient night, every
     PointLight2D in the room mirrored into it as an additive sprite each
     frame (engine cull mask zeroed), multiplied over the room from z 40 at
     2x headroom so lamps lift the paint above its own value; screen-space
     vignette in the same shader. Emissive things (backlit signs, icons,
     halos, lamp cones) sit above at z 41-45. Why not CanvasModulate +
     lights: the painted backdrop is ONE canvas item, and an item takes at
     most ~15 lights - the cargo room spawns 46. Painted lamps now pool:
     `lamps` export (cargo: five fixtures found by blob detection).
  4. build_backdrops.py floor pass: floor cells from the rooms' own tile
     layers (object pixels by atlas alpha, dilated) rebuilt as bevelled
     deck plates over an outlier-rejected smooth field of the paint's
     light, contact shadows cast down-right by everything standing on the
     floor. Root mats keep their paint. Deterministic (seeded grain;
     rebuilt twice, identical md5). Masters reproduce the old assets
     bit-for-bit, so the pipeline runs from art_masters/ again.
  5. The player redrawn in the cast's hand (short dark hair, a face, slate
     jacket, amber arm bands, the cover's cyan chest lamp) - the helmeted
     banded figure read as a striped post at the new camera. Signs redrawn
     as backlit panels (SEAL C-17 / AUDIT / EXIT, emissive) and CARGO C as a
     stencil on the deck (z 1, walked over). Clear colour now night navy.
  Verified: suite green, RUN_CERT full run to the good ending, walk audit
  18/18 on real keys, all captures viewed. Provenance: backdrop rows added,
  worker/signs rows updated, four malformed rows (stray commas) repaired.

- 2026-09-23 (session 16, cont. 7): the establishing shot. The close
  camera took away the one look at a room's layout the old full-room view
  gave. Each shift now opens wide: room_camera.establish(hold) frames the
  whole room at zoom 1, holds past the title card (4.0s from the briefing,
  the card is gone at ~3.35s), then eases 2.2s onto the player. snap_to_target
  cuts it short (tools stage by teleport). Main._establish_room is
  presentation-only, off with chapter_cards like the card itself. Probe
  frames at 3.6/4.6/5.4/6.8s viewed; suite, RUN_CERT, walk audit 18/18.
  Also: _fade_in_room() had drifted under _wire_player's doc comment -
  back at the end of _spawn_room where it runs.

- 2026-09-23 (session 16, cont. 8): the void, and the verb.
  The void: the repaint drew the starfield tiles as a dense scatter of
  bright specks - under the cargo lamps it read as gravel, right where the
  eye lands first. build_backdrops.py now paints deep space into STAR cells
  and into the panes of WINDOW cells (atlas-dark pixels, eroded a pixel off
  the frame): navy fall-off, sparse stars in three temperatures, the
  brightest with a faint cross. Frames keep their paint; still bit-for-bit
  deterministic.
  The verb: committing - the one irreversible act, the shift moving on -
  was answered only by a sound and a counter. time_pulse.gd runs two amber
  rings off the committed object on the art's own pixel grid (z 46, above
  the light map) and room_camera.punch() pushes the zoom 3.5% in and back.
  Only when the event advances time: chapter_state's event now carries
  advances_time (additive field). Probe frames viewed; suite + RUN_CERT.

- 2026-09-23 (session 16, cont. 9): the cast notices you. At the close
  camera the NPCs read as cardboard - facing the lens whatever the player
  did. npc_presence.gd (attached by Main._give_cast_presence to every room
  sprite with an authored idle_s from an 80x72 cast sheet) builds idle_n/e/w
  from the same sheet - the directions build_cast always drew and the rooms
  never used - and turns the person toward the player within 56px, back to
  south when they leave, after a 0.18s settle so nobody twitches. DV-4 and
  the crowd are untouched. Probe: Mara idle_w/e/n/s at four sides, idle_s
  out of range.

- 2026-09-23 (session 16, cont. 10): small motion. step_dust.gd - three
  specks off the heel where a boot lands (player_controller._scuff, left in
  the room, pixel grid, under the light map so it shows only in light). The
  room camera leads a walking player by 18px, eased (velocity-based; snaps
  clear it). Suite, RUN_CERT, walk audit 18/18.

- 2026-09-23 (session 16, cont. 11): the vents breathe. room_lighting
  _vent_steam: every VENT_A/VENT_B cell gets a five-wisp CPUParticles2D
  (glow_soft, rising, swelling, fading; seeded per cell so no two vents
  breathe in step), drawn at GLOW_Z over the light map at 0.2 peak alpha -
  under the map it vanished entirely in the dark between pools. The belt
  stays still on purpose: BIO-6 is on HOLD in the fiction.

- 2026-09-23 (session 16, cont. 12): glints. At the close camera most
  interactions are off screen, and a player cannot ask about a console they
  never saw (holding row has nine). interest_glint.gd: a one-pixel dot over
  each live interaction with a slow twinkle to a small plus - amber where
  acting costs time, pale cyan where reading is free, a dim grey dot where
  something must come first; spent and closed go dark. Same _target_state
  as the bracket (Main._refresh_interest runs at the top of
  _refresh_target_prompt); the focused target's glint steps aside for the
  bracket; anchors the room already marks with an Icon* sprite get none.
  Pixel grid, z 44 over the light map, phase seeded by position. Probe:
  nine glints in holding row with the right states. RUN_CERT, walk 18/18.

- 2026-09-23 (session 16, cont. 13): the closing shot. When the run
  resolves, room_camera.withdraw(7.0) eases the frame back to the whole
  room (the establishing shot in reverse) behind the ending ceremony; the
  ceremony veil is 0.84 (was 0.93) so the room reads faintly behind the
  verdict, and the dialogue lift is off while an ending holds (the
  ceremony fills the screen - the lift showed a black band under the room).
  Presentation only (off with chapter_cards). Suite + RUN_CERT.

- 2026-09-23 (session 16, cont. 14): the duty list is a checklist. The
  HUD canvas draws each duty with a real box - outlined while pending,
  filled routine-green with a pixel tick once done, the done line dimmed so
  the eye goes to what is left. DutyLabel keeps the "[ ]/[x]" words (tests
  read them) and is hidden; the canvas sizes by the label's font size so
  the text-size setting still applies.

- 2026-09-23 (session 16, cont. 15): the prompt chip speaks in keys and
  colours. The HUD canvas draws the E as a keycap (the pause menu's cap
  style) and the words in the colour of what pressing it does - amber
  spends time, cyan reads free, steel is "not now". TargetHint keeps the
  words for the tests and stays hidden; set_lower_band_hidden no longer
  re-shows it (it did, and the label ghosted over the drawn chip).

- 2026-09-23 (session 16, cont. 16): the title answers the mouse. On itch
  a player's first move is a click, and a menu that ignored it read as
  broken. title_menu.row_at (the same geometry _draw lays out, robust before
  the first layout pass) + title_screen.select; Main's title branch selects
  the row under the pointer and activates it on a left click, exactly as
  ENTER. Hint reads "ENTER or CLICK to confirm". test_title_screen gains
  _test_click_starts_the_shift (falsified: click ignored -> 2 failures).

- 2026-09-23 (session 16, cont. 17): read before you move on. ENTER during
  the typewriter used to dismiss the line outright - a fast reader lost the
  end of a paragraph, or confirmed an action before its last words were
  out. Now the first press (or a left click) finishes the line and the next
  one moves on. A click also advances free text, but a commit is only ever
  confirmed by the key - a stray click must not spend the shift.
  test_main_boot encodes press-to-finish then press-to-dismiss (falsified:
  3 failures). RUN_CERT and walk audit unaffected (they re-press).

- 2026-09-23 (session 16, cont. 18): the front door breathes. The title's
  key art gets fourteen warm square-pixel motes turning up through the lamp
  pool at its lower left (title_screen._ready, behind every word). The fine
  grid visible on the title backdrop is in the source art itself (checked
  against title_backdrop_key.png at 4x), not a scaling artefact.

- 2026-09-23 (session 16, cont. 19): one way to say "press this". The HUD
  and pause menu drew keycaps; the case board, shift log and final choice
  still spelled their keys out in text. key_hint_row.gd (a HintKeys node
  beside each hint label) reads the label's words and colour, hides it, and
  draws the same line as keycaps - arrow keys as pixel arrows - using the
  grammar the hints are already written in (segments by " · " or a run of
  spaces; keys LEFT/RIGHT/UP/DOWN/ENTER/ESC/TAB/SPACE or one capital,
  joined by "/" or "or"; a keyless segment is a quiet note).
  test_key_hints pins the grammar on the three real hint lines.

- 2026-09-23 (session 16, cont. 20): the filing screen. The Submit was a
  decorative Button on the left half of the screen with "ENTER to SUBMIT"
  in plain text (nothing connected to it - a click did nothing). It is now
  a Label read by a HintKeys row on a full-width amber plate the report
  canvas draws: [ENTER] SUBMIT - TIME ADVANCES - CANNOT REVISE. The
  conclusions stand in a column, so UP/DOWN now move through them as well
  as LEFT/RIGHT (labelled beside "1 of 2"); test_report_keys pins it
  (falsified). report_panel's handled-marking is guarded like the
  dialogue's (a panel outside the tree raised SCRIPT ERRORs).

- 2026-09-23 (session 16, cont. 21): the root mats, gently. Growth ring's
  mats were the last loud floor: seedling dots at full contrast. The floor
  pass now pulls mat pixels halfway toward the mat's own smooth field
  (MAT_SOFTEN 0.5), keeping full paint wherever an outlier blob survives a
  5px opening - the painted shrubs. Still bit-for-bit deterministic.

- 2026-09-23 (session 16, cont. 22): the room hears the klaxon. When a
  threshold fires (and on boot/advance/restore, via _sync_tension_bed),
  Main._apply_room_alert passes the fired count and the HUD's severity
  colour to room_lighting.set_alert: the night takes a cast of the alarm
  colour, beacons turn over every other painted lamp (a hard |sin|^4
  sweep, faster at lockdown), and the whole night throbs toward the alarm
  colour on the same rhythm so it is felt anywhere in the room. Beacons are
  mirrored into the light map like any light; replacing them removes their
  mirrors (a freed light in _mirrors raised "previously freed instance" in
  RUN_CERT - caught, fixed, and _sync_mirrors now reads the ref untyped).
  _punch (the threshold jolt) moved the room container, which carries the
  camera - so it moved nothing on screen and shifted physics under the
  player; it now tweens the camera's offset. chapter_card no longer sets a
  size on a full-rect root (an anchor warning in every run).

- 2026-09-24 (session 16, cont. 23): full screen. There was no way to take
  the screen in the Windows build. settings_service gains fullscreen
  (persisted in settings.json; a non-bool value is ignored) and
  apply_display (skipped headless); Main applies it at boot on desktop only
  - a browser gives the page the screen only from inside a keypress or a
  click. The pause menu gains a DISPLAY row (WINDOW / FULL SCREEN chips,
  pause_canvas._draw_chips now shared with TEXT SIZE, which stays the last
  row); F11 or ALT+ENTER toggles anywhere Main hears input. The pause rows
  hint is a HintKeys keycap row too. test_pause_and_settings covers the
  round trip, garbage, and the row (falsified: not persisted -> fails).

- 2026-09-24 (session 16, cont. 24): a moving picture for the store.
  tools/capture_trailer.gd plays (not stages) an 8.5s timeline in the real
  Main - establishing shot from the whole bay, a walk to Seal C-17, the
  commit with its ring, the evidence card and the shift log - capturing
  every sixth physics frame into memory (writing PNGs mid-run stalled the
  loop and duplicated half the frames; caught by the GIF writer merging
  them). tools/build_trailer_gif.py drops the black fade-in frames and
  writes build/store/project-forge-gameplay-640x360.gif: the game's own
  640x360 (an exact half of the capture, pixel text stays crisp), 10 fps,
  one 128-colour palette for the clip, no dithering - 84 frames, 4.9 MB
  (800x450/15fps was 11 MB: a camera moving in every frame compresses
  badly).
  Follow-up the same night: itch.io refuses screenshots over 3 MB. The
  establishing shot moves the whole frame every frame and could not fit, so
  the clip is now the walk to the seal, the commit and its aftermath
  (capture from 0.6s, after the room's fade): 61 frames, 2.48 MB, and
  build_trailer_gif.py fails the build if it ever comes out over 3 MB.

- 2026-09-24 (session 16, cont. 25): the store page wears the game. The
  draft page was itch's default white theme with a grey box behind "Run
  game". Theme (draft, via the page's Edit theme): BG #05080d, BG2 #0c121b,
  text #d4dbe3, links/headers/buttons amber #f2b85c, header font Pixel,
  body Lato medium, screenshots in the sidebar - with the gameplay GIF
  first (itch saves screenshot order only on the form's Save; a move-up
  alone does not persist). tools/build_store_banner.py writes the banner
  (960x240: the logotype at 6x over a darkened band of the key art) and the
  embed backdrop (640x360 - itch draws it at natural size, centred, in a
  frame the embed's size - the mark above the centre where "Run game"
  sits). Still Draft; the founder decides Public.
  Description (draft page) updated the same night: Controls gains "F11 for
  full screen" and "the title menu and the dialogue answer a click too";
  Honest notes now name the dialogue portraits as AI-assisted alongside the
  backdrops and cover (they were added after the notes were written).

- 2026-09-24 (session 16, cont. 26): credits, and the engine's licence.
  Godot is MIT: its notice must travel with every copy, and the game had
  no credits at all. credits_panel.gd (C on the title, or a click on the
  "C credits" keycap drawn in the title's lower right) shows the game and
  maker, what was made for it, what was AI-assisted (the store page says
  so; now the game does too), and Engine.get_license_text() in a centred
  scrolling column - the engine's own text, so it cannot drift from the
  build. ESC/ENTER/C/click close it. Label lesson: set autowrap_mode
  before size - an unwrapped label clamps its size up to the full line and
  the width is lost. test_title_screen: C opens, the MIT notice is there,
  ESC closes, the title stays up (falsified: C ignored).

- 2026-09-24 (session 16, cont. 27): gamepad. The input map overrode
  ui_accept/ui_cancel with keyboard-only events, which removed Godot's pad
  defaults - a pad could not play at all. project.godot now binds: left
  stick + D-pad to move, A interact/confirm, B back, START pause (both
  ui_cancel), Y case board, X shift log (new `shift_log` action; the
  keyboard's L stays a keycode check, which tests and players send), SELECT
  new game in the pause menu and on the closing card (not on the title -
  the menu's NEW GAME entry is there). InputGlyphs (class) names keys for
  the device last used (Xbox layout words; WASD -> LS; one-pass line
  rewording so ESC->B never becomes Y); input_device_watch.gd (child of
  Main, PROCESS_MODE_ALWAYS so a paused menu updates too) calls
  refresh_glyphs on the `input_glyphs` group when the device changes -
  KeyHintRow, HUD canvas (prompt chip), pause canvas, title menu (hint +
  credits cap), dialogue (confirm hint); the evidence card reads it at
  show time. Stick drift under 0.5 does not flip the hints. X on the title
  opens the credits. test_input_glyphs holds the words and the bindings
  (falsified: dropping interact's pad A fails). Captures of title, room,
  confirm and board in pad mode viewed.
  Store (draft) the same night: Metadata > Classification now says inputs
  Keyboard / Gamepad (any) / Xbox controller, average session "About a
  half-hour" (it said "A few seconds"), language English, accessibility
  Subtitles (the sound captions; no rebinding, so not "Configurable
  controls"). The description gains a gamepad paragraph.
  Embed and banner, later that night: the embed was 640x360 (the log said
  1280x720 - it had drifted). 640 on the page is the game at 1x and small;
  960 would be a 1.5x scale and the 1px Forge Pixel type would render
  uneven. 1280x720 is the exact 2x, and itch widens the page column to fit
  it - but it TILES the embed backdrop, so the backdrop is now 1280x720
  (logotype 8x) and the banner 1280x320 to match the wider column.
  Tool runs note: windowed tools play audio; while the founder sleeps,
  run them with --audio-driver Dummy.

- 2026-09-24 (session 16, cont. 28): every shift ends on a ceremony. The
  closing card of shifts one and two was a plain dialogue box. It now takes
  the screen the way the run's ending does, smaller: the camera draws back
  to the whole room (_withdraw_camera), the card is a present_ceremony in
  SHIFT_END_ACCENT amber (neither verdict colour), the HUD steps aside
  (dialogue.is_ceremony() joins _sync_hud_visibility's covered list), and
  the continue line is re-worded for the pad ("Press A to begin").
  Found on the way: ending cards and the sign-off were measured by
  test_text_fits_panels against the dialogue box, but shown in the
  ceremony's 420x120 column - a card could pass and still lose its last
  line. The test now measures them (and the new shift-end cards) against
  CEREMONY_BODY, read from dialogue_panel.gd; all fit.

- 2026-09-24 (session 16, cont. 29): the recorded briefings get a face.
  Every shift opens on a supervisor's recording, and its portrait slot
  stood empty - the one speaker without a face read as a missing asset.
  recording_face.gd draws a recording's face in the portrait frame: a
  faint scope grid, a REC lamp blinking once a second, and a 13-bar amber
  waveform that moves (two incommensurate swings per bar, a centre-weighted
  envelope) while the line is still revealing and lies flat once it is out;
  "AUDIO LOG" beneath. The dialogue shows it for any speaker whose tag ends
  "recorded" (all three briefings), keeping the body's portrait layout.

- 2026-09-24 (session 16, cont. 30): nothing from the last shift leaks
  into the next. The run cert's first frame of shift two showed shift
  one's NEW EVIDENCE card (the report commit's clue, sliding for 3s) and
  its "[Shift marker...]" cue caption over the growth ring. hud.configure
  (called on every advance) now frees a lingering evidence card, and
  advance_to_next_chapter shows the new room's ambience caption, so each
  shift opens on the sound of its own deck.

- 2026-09-24 (session 16, cont. 31): the keys, for a first-time player.
  Most itch players skip the briefing's text. On a fresh run (not a
  continue), once shift one's briefing is dismissed, the HUD shows a
  controls strip where the prompt chip sits - [W][A][S][D] move, [E]
  interact, [B] case board, [L] shift log, [ESC] pause - as keycaps in the
  pad's words on a pad (START for pause), for 25s, fading over the last
  second; the prompt chip takes the spot whenever there is something to
  press at. Presentation only (Main._offer_controls needs a live tree).
  Probe note: tools that add Main in _initialize and then call boot() boot
  twice, and the second boot sees the first one's chapter_start save as a
  record (_had_save_at_boot) - a harness artefact, not a game path.

- 2026-09-24 (session 16, cont. 32): the run's closing sequence is one
  ceremony end to end. Between the last shift's closing card and the final
  question, the filed conclusions ("ON FILE IN YOUR NAME - SHIFT ONE") were
  plain dialogue boxes over the withdrawn room - two ceremonies with a
  panel of body text between them. _queue_dialogue takes an optional
  accent (alpha > 0 presents a ceremony); the synthesis cards are now
  "ON FILE - SHIFT n" in RECORD_ACCENT steel. The fit test measures the
  filed-conclusion cards against the ceremony column too; all fit.

- 2026-09-24 (session 16, cont. 33): depth. The player was always drawn
  over the cast (tree order): standing north of Mara, their boots covered
  her head. The three room roots now have y_sort_enabled; a person further
  south stands in front (origins differ from feet by 4px between the
  player and the cast sheets - a small bias, accepted). Y-sorting exposed
  an ordering the tree had hidden: IconWarn sits a little above SignSeal
  and was now drawn under it, half the triangle gone - caught in the
  capture. Icons now take EMISSIVE_Z + 1 over signs, and glints z 47 over
  both (a signal must not hide behind a sign). Suite, RUN_CERT, walk 18/18.
  Closing card on a pad: "Press SELECT to start a new shift." and
  PAD_REPLAY_PROMPT (the title's REPLAY SHIFT entries - a pad has no
  digits); the fit test measures the pad sign-off too.

- 2026-09-24 (session 16, cont. 34): the run certification plays on a pad.
  `godot --path . --script res://tools/playtest_run.gd -- --pad` sends every
  key the run presses as the pad button that stands for it (ENTER->A,
  ESC->B, B->Y, L->X, arrows->D-pad) through Input.parse_input_event; the
  closing-card check accepts "Press SELECT". RUN_CERT PASSED on the pad
  and on the keyboard: all three shifts, the board, the report, the final
  choice and the good ending, driven by pad input end to end.

- 2026-09-24 (session 16, cont. 35): each room's air. room_lighting gains
  mote_color/mote_amount exports: the bay keeps its warm dust (20), the
  growth ring drifts pale-green spores (30, a touch stronger), the holding
  row a thin cold dust (12). Under the light map, so they show only where
  a pool of light catches them.

- 2026-09-24 (session 16, cont. 36): a steady camera. For players whom
  motion makes unwell: settings.steady_camera (persisted; non-bool ignored)
  and a CAMERA row in the pause menu (MOVING / STEADY chips, before TEXT
  SIZE, which stays last; the menu's lower blocks moved down 18-22px to
  fit seven rows). Steady: no establishing zoom (the room opens at the
  close frame), no withdrawal at a shift's or the run's end, no push on a
  commit, no lead ahead of a walk, no threshold jolt. Main._room_camera()
  hands every caller a camera that already knows the setting.
  test_pause_and_settings covers persistence, the row, and the camera
  holding its frame (falsified: establish ignoring steady -> fails).

- 2026-09-24 (session 16, cont. 37): the chapter card cuts in. Frame-by-
  frame the card's 0.35s fade-in showed the room, the HUD and the briefing
  through it for its first frames. The card is now black at once and only
  its words fade in (WORDS_IN). And the briefing, opened under the card,
  used to finish typing while hidden: the card now emits `lifted` as it
  starts to leave and Main restarts the briefing's reveal
  (dialogue.restart_reveal), so the recorded voice is "heard" - REC lit,
  waveform moving - as the establishing shot opens (probed by wall clock:
  59 chars at 2.62s, 172 at 3.00s, speaking).

- 2026-09-24 (session 16, cont. 38): settings from the title. A player had
  to start a run to reach the volumes, full screen or the steady camera.
  The title menu now ends with SETTINGS, which opens the pause menu over
  the title in title mode (pause_menu.open(true)): heading SETTINGS, footer
  "[ESC] back" only, and R does not start a new game there (the title's
  own NEW GAME does). test_title_menu updated to the new entry counts and
  walks SETTINGS open and closed from the menu. RUN_CERT keyboard + pad.

- 2026-09-24 (session 16, cont. 39): the pointer. The OS arrow over the
  game read as a window left open on it. tools/build_cursor.py draws a
  12x12 arrow on the art grid at 2x (ink fill, dark outline, amber tip) ->
  assets/ui/cursor.png (provenance row added); input_device_watch sets it
  as the custom arrow and keeps it in its place: shown on mouse motion,
  hidden on a key press or pad button (headless untouched).

- 2026-09-24 (session 16, cont. 40): the title's key hint as keycaps. It
  was the last hint line still spelled out in words ("UP / DOWN to choose
  ENTER or CLICK to confirm"). KeyHintRow's drawing is now static
  (draw_line_of_keys(canvas, font, text, rect, size, ink) and its helpers
  take the canvas), the node's _draw calls it, and TitleMenu draws
  "UP/DOWN choose · ENTER confirm · or click" through it in its faint ink
  (on a pad the arrows stay, ENTER reads A, and
  there is no click). Suite, RUN_CERT
  keyboard + pad.

- 2026-09-24 (session 16, cont. 41): the cast at the rooms' density. The
  painted backdrops are two texels per world pixel (scale 0.5); the cast
  was one - chunky figures on a fine floor, the mixed-pixel tell. New
  tools/build_cast_hd.py draws every character at 32x48, shown at scale
  0.5 (same 16x24 world footprint): hand-authored part maps (a letter per
  material and tone), composed by a small rig, then contact shadows (light
  from the upper left) and a coloured outline (each edge a deep shade of
  what it outlines). worker.png 384x192: rows S E N W, idle 0-1, blink
  2-3, an eight-frame stride 4-11 (player_controller: WALK_FPS 18, steps
  on 0 and 4, IDLE_LOOP breath-and-blink). mara/rask/holm.png 160x144 in
  build_cast's layout at 2x plus blink frames in row 2, drawn from their
  portraits (Mara's white crop and teal badge, Rask's cap, stubble, rolled
  sleeves and apron, Holm's bun and glasses) with each portrait's rim
  light on the upper body. creature.png 64x48: DV-4 as an animal. Rooms:
  regions x2, sprites scale 0.5; npc_presence rebuilds every idle as one
  breath-and-blink loop with per-frame durations and a random start;
  room_lighting._ground undoes the parent's scale for the contact shadow.
  generate_prototype_art.py no longer builds the cast; test_art_assets
  checks the new sizes. Provenance rows review-required (new drawings).
  Suite, RUN_CERT keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 42): the bay's signs at the rooms' density.
  tools/build_signs_hd.py draws signs_hd.png (256x64): SEAL C-17 / AUDIT /
  EXIT as backlit wall signs in a 5x7 face with a halo in a lit well,
  CARGO C as a bold deck stencil, the four marker icons as small outlined
  tags (the warning triangle was a flat 28x20-world-pixel sticker; now
  10x8), and the status lamp as its own bezel with the green lamp lit (it
  was a tinted floor tile). surveillance.png is redrawn 128x72 (was
  320x180 at scale 0.2 - five texels a world pixel, aliasing). All at
  scale 0.5; icons re-placed against the smaller signs; SignAudit's light
  now amber and StatusLamp's green, like the things that cast them. The
  gallery crowd is crowd_hd.png from build_cast_hd (four frames, three
  faceless workers walking in place), replacing two images embedded in
  cargo_room.tscn. generate_prototype_art no longer writes surveillance.

- 2026-09-24 (session 16, cont. 43): the room's drawn effects on the art's
  texel (half a world pixel). The focus bracket's corners are rects two
  texels thick with a one-texel dark keyline (were 1.6-px draw_lines); the
  interest glint rests as a five-texel diamond and flares into a four-
  point star with the diagonals catching; the commit rings and the step
  dust rasterise on texels (five specks now, not three). The status lamp
  and its light moved to x 121 - the seal's bracket covered its green
  lamp. Note: a GDScript parse error in step_dust (untyped inference)
  printed SCRIPT ERROR yet the suite reported PASSED - always grep the
  suite output for SCRIPT ERROR, as the checks here do.

- 2026-09-24 (session 16, cont. 44): the case board reads as a case file.
  tools/build_ui_icons.py draws assets/ui/evidence_icons.png - seven 10x10
  white icons (person, place, time, object, terminal, dialogue, image) -
  and board_canvas.icon_kind() picks one per entry: its board type, or for
  evidence the kind of source it came from (dialogue and person sources
  share the speech bubble). Drawn before every title in the evidence list
  (amber on the pick, ink on the pinned, faint otherwise) and before every
  pinned value in the case pane. test_text_fits_panels now checks every
  board label fits beside its icon in both panes (the canvas clips).

- 2026-09-24 (session 16, cont. 45): highlights roll off instead of
  clipping. Holm read as a white mask: the light map lifts paint up to 2x,
  and a pale face in the alcove's light (and the player's chest lamp, when
  you walk up to talk) went past 1.0 in every channel. light_map.gdshader
  now has a shoulder (uniform, 0.8): past it the brightest channel rolls
  off toward 1.0 and all three are scaled by the same factor, so a lit
  face or lamp pool keeps its hue instead of bleaching (probed: her face
  (255,255,250) before, skin-toned after; the bay's painted indicator
  lamps now show green/amber/red instead of white). Holm's skin base
  deepened (178,136,120), her lenses darker; the alcove light eased (0.28,
  lifted to y 34); room_lighting._ground honours a per-character
  metadata/key_energy (Holm 0.15).

- 2026-09-24 (session 16, cont. 46): hands to the work. E at something
  turns the worker to it (the probe's overlapping area gives the target's
  side) and plays a two-frame reach - worker.png is now 448x192 with
  columns 12-13: from behind the elbows lift to a wall panel, in profile
  the near arm reaches forward, from the front the forearms fold to the
  hands at the work. The reach holds while what E opened holds the
  controls (the log line, a commit prompt), lasts at least REACH_MIN 0.5 s
  when nothing does, and walking off ends it at once. test_player_controller
  covers the columns, the hold, the release into idle, and the walk-off.
  RUN_CERT keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 47): the CCTV still is a live feed.
  scripts/presentation/cctv_screen.gdshader on the SurveillanceScreen: a
  brighter scan band rolling down every 3.2 s, a faint per-row shimmer
  re-rolled ten times a second, and the REC dot blinking a second on, a
  second off - all on the texture's own texels.

- 2026-09-24 (session 16, cont. 48): the cast talk. dialogue_panel gains
  line_speaker() (whose line is up - "" when closed, asking a question or
  holding a ceremony) and is_revealing(). Main gives each NpcPresence the
  name its lines are presented under (MaraSprite -> MARA) and the panel;
  while the line is theirs they play talk_<facing> - the breath's two
  frames in an uneven speech rhythm - for as long as it types and at least
  TALK_MIN 1.2 s, so a short line still reads as said. New
  tests/test_cast_talks.gd (falsified: TALK_MIN 0.1 fails it).

- 2026-09-24 (session 16, cont. 49): whole pixels on any screen; the store
  refreshed. DISPLAY is now WINDOW / FILL / CRISP (settings.display_mode,
  persisted as "display"; the old "fullscreen" bool still loads, as FILL).
  CRISP is full screen with Window.CONTENT_SCALE_STRETCH_INTEGER: filling
  a 1536x864 laptop screen scales the art by 2.4 and its pixel columns go
  uneven; CRISP draws 2x with a border (probed: the viewport renders
  1280x720 inside the 1536x864 window). F11 returns to the last full-screen
  style. Settings over the title now sit on a near-black shade (the
  wordmark and the title menu showed through the plate). test_pause_and_
  settings walks the three modes, persistence, legacy and garbage values.
  Also: the itch draft's screenshots replaced - the new GIF (2.42 MB) then
  cargo bay, Mara's alarm, the board with icons, the growth ring, the
  final choice - all with the new cast and signs; order saved; still Draft.
  Builds pushed (html/windows). test_player_controller's walk-off no longer
  plays a footstep outside a running tree.

- 2026-09-24 (session 16, cont. 50): the growth ring's root mats calmer -
  MAT_SOFTEN 0.5 -> 0.72 in build_backdrops (the seedling dots pulled
  further toward the mat's own field; plants untouched). At the close
  camera the floor was the loudest thing in the room. (Tried and reverted
  the same night: re-cutting the mats' painted plant clumps as pixel-art
  bushes - the clumps are small and the detector found mostly one core and
  a pipe; not worth its complexity.)

- 2026-09-24 (session 16, cont. 51): sound captions wear a speaker mark.
  The pixel face's serifed I beside "[" read "[Irrigation" as "[[rrigation".
  hud.show_caption now shows a bracketed caption without its brackets and
  puts assets/ui/sound_icon.png (9x7, tools/build_ui_icons.py) against the
  centred text's left edge - a child of the label, so it fades with it.
  The authored captions (and the accessibility contract) keep their
  brackets.

- 2026-09-24 (session 16, cont. 52): the evidence card speaks the board's
  language. New scripts/ui/evidence_icon.gd (class EvidenceIcon): the icon
  sheet, its order, kind_for(node_type, source_kind) and texture(kind) -
  board_canvas now asks it, and hud.show_evidence takes a kind: the card
  puts the found thing's icon (amber) before its title. Its hint line is
  keycaps like every other hint ([B] case board  SEQUENCE; Y on a pad),
  drawn by KeyHintRow.draw_line_of_keys into a control sized by the new
  KeyHintRow.line_width and kept at its own width at the left.

- 2026-09-24 (session 16, cont. 53): a glint across the wordmark.
  scripts/ui/title_shine.gdshader on the title's PROJECT FORGE: every 7 s a
  slanted two-step band crosses the letters in 0.9 s on the 640x360 canvas
  grid (pixel art at any window scale), tinting them toward the game's
  amber by each pixel's own brightness - white letters cannot take more
  white, and the dark shadow does not catch it. (Probe note: shader TIME
  is not Time.get_ticks_msec(); to catch a sweep, shorten `period`.)

- 2026-09-24 (session 16, cont. 54): the cast are solid. The player walked
  through Mara, Rask and Holm. Main._give_footprint puts a StaticBody2D
  (circle r 5, layer 1) at each cast member's feet, in the room rather than
  under the half-scale sprite. Walk audit 18/18 with them in place (every
  anchor, the three people's included, still reached on real keys);
  test_cast_talks checks Mara's footprint, its place and layer, and that
  the crowd behind the glass gets none.

- 2026-09-24 (session 16, cont. 55): nobody is a statue. NpcPresence: with
  the player out of reach, every 7-14 s a cast member glances to one side
  for 1.4-2.6 s and back (random per person, so a room never turns in
  step). PlayerController: standing 9 s with the controls free, the worker
  glances aside for 1.4 s and back; moving, a reach, or an open panel
  resets the wait. Tests: test_cast_talks._test_glances,
  test_player_controller._test_glance.

- 2026-09-24 (session 16, cont. 56): the shift log on a shade. A capture
  showed the HUD through the log's see-through plate - an artefact of the
  capture opening the log without Main's _sync_player_controls (the L key
  path hides the HUD), now fixed in the capture step. The Shade ColorRect
  (near-black, 0.9) under the plate stays: the room behind the transcript
  was still busy enough to fight the text. capture_screenshots gains two steps -
  11_shift_log_panel (the log after Mara's alarm) and 12_report_panel -
  so both screens are reviewed with the rest.

- 2026-09-24 (session 16, cont. 57): the HUD marks what just changed. The
  pip a commit spends lights white-hot and cools to the gauge's colour; a
  duty ticked since the last look lights its row in the done green and
  fades - both over 0.7 s (hud.pip_flash_msec, hud.duty_flash_msec, drawn
  by hud_canvas while lit). A duty that loads already ticked (a restored
  save, a new shift's first look) does not flash. Probed a moment after
  committing the seal: pip and row lit.

- 2026-09-24 (session 16, cont. 58): the itch draft refreshed again - GIF
  (2.61 MB) and the five screenshots recaptured with the night's changes
  (speaker-mark captions, calmer growth ring, HUD flashes), old six
  replaced, order saved, still Draft; html + windows builds pushed.

- 2026-09-24 (session 16, cont. 59): transitions in ordered dither. New
  scripts/presentation/dither_fade.gdshader (4x4 Bayer threshold against a
  `progress` uniform, cells of `cell` pixels). The chapter card now lifts
  in it - its words fade in 0.2 s, then the black breaks up over 0.6 s in
  2-interface-pixel cells onto the room - and Main._fade_in_room (the room
  arriving without a card) uses it too, in world pixels. Probed a new game
  by wall time: card at 2.2 s, checkered dissolve at 2.56-2.88 s, room at
  3.15 s. (The machine lost power mid-probe; the work was intact and
  finished the next session.)

- 2026-09-24 (session 16, cont. 60): people are talked to, things are
  handled; impacts are felt. PlayerController.people (filled by Main from
  the room's cast - their anchors share the voice name, "mara") - E at a
  person turns the worker to them with the hands down; the reach is for
  things. Main._rumble on every _punch while a pad is in hand: a light
  buzz for a commit (weak 0.24, 0.19 s), a heavier thud for an alarm
  (weak 0.48 / strong 0.36, 0.35 s); independent of the steady camera.
  Tests: the person case in test_player_controller, Mara in the player's
  people in test_cast_talks. RUN_CERT keyboard + pad.

- 2026-09-24 (session 16, cont. 61): an icon that is the game. The amber
  hazard triangle read as a system warning on a taskbar. tools/generate_
  icon.py now cuts the worker's head and shoulders from the HD sprite at
  1:1 onto a 32x32 plate (steel rim, stepped steel-blue backlight - an
  amber one matched the hair's brown at 16 px), nearest-scales it to
  64/128/256 and boxes it down to 16/24/48; icon.png (256, config/icon and
  the web favicon) and icon.ico (seven sizes, the Windows exe via
  modify_resources). Checked on dark and light taskbars at every size.

- 2026-09-24 (session 16, cont. 62): a commit's question shows its price.
  The confirmation was a big box holding one amber line and its keys in
  words. Now dialogue_panel draws the keys as keycaps ([ENTER] commit
  [ESC] back, right-aligned where KeyHint's words sat - KeyHint keeps the
  text, hidden) and, a line under the price, the HUD's own gauge: the
  shift's spent pips in amber, the one this commit spends breathing, and
  "n/7 after this". Main passes spent/budget with the question (a copy of
  the interaction data). test_key_hints covers the confirmation line's
  parse and when the keycaps and the gauge show.

- 2026-09-24 (session 16, cont. 63): DV-4 reads as an animal. Its 2x
  redraw still looked like a machine - a grey barrel under an amber cross.
  dv4_frame now draws a sagging belly, a mottled hide and a spine
  highlight, a thick neck into the low head, a rounded snout with a
  nostril over the working lip, a small ear, a short tail, legs bending at
  the hock on dark hooves, and one girth strap with its paper tag (the
  flank strap that made the cross is gone). The frames differ by the lip,
  a foot, the ear and the tail.

- 2026-09-24 (session 16, cont. 64): a studio review. The founder asked for
  the art to be judged the way a studio would, from several seats, and for
  the pixel art to go up another level. A workflow ran six role reviewers
  over a pack of 33 captures (build facts and constraints in its index),
  then a lead artist and a producer took positions on all 48 issues, then
  a creative director ruled: the sprites, signs, font and lighting code are
  near studio grade; the rooms are not - soft AI paint (41k-87k colours)
  under crisp sprites, a floor plan instead of a place, light everywhere
  and so nowhere. Fourteen work items in order; the rules they set are
  section 6d. Result JSON in the session scratchpad (studio_review.json).

- 2026-09-24 (session 16, cont. 65): ENV-01, the rooms become pixel art.
  tools/build_backdrops.py rebuilt: the masters are read per world pixel
  (channel median of the 2-3 master pixels over each), de-lit (lightness
  over the room's metal averaged over 56 px and divided out within
  0.8-1.25; the colour a glow cast, averaged over 32 px, subtracted - the
  red door, the growth ring's purple band and green bloom, the yellow
  corner are gone), hue-pulled halfway to the nearest ramp, and locked to
  the room's palette (tools/palette.py) in OKLab with no dither. Then, in
  ramp steps: deck plates (one steel step per plate, dark seam and lit lip
  top and left, corner bolts, scuffs), pens in ribbed rubber matting
  (they were a brown brick pattern), root mats as moss (a carpet with a
  noisy edge, hand-drawn tufts in density patches, a path worn to the
  metal), hazard stripes stamped from the tile art (two-texel stripes the
  paint could not hold), a hard two-tier contact shadow, stripes more than
  16 px from an anchor moved to the calm-hazard ramp, single-texel specks
  in the walls voted out, and deep space redrawn (dithered navy, one-texel
  stars). Each texel becomes a 2x2 block of the unchanged 1280x720 asset.
  Colours 63,189 / 86,887 / 40,934 -> 42 / 40 / 38; 2x2 uniform 17-26% ->
  100% (asserted in the builder and by tools/art_metrics.py). New:
  tools/palette.py, tools/art_metrics.py, tools/capture_golden.gd, the
  pixel-art lint in verify_export.py, docs/gemini_briefs.md. Moss arrived
  early (plan ENV-04 step 2): locking the mats without it made them static.
  Suite green; RUN_CERT keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 66): ENV-02, the north wall stands up. The
  gallery crowd stood on the wall's top with its legs over the star band -
  people floating in space. build_backdrops.py now draws the north wall as
  a face in 3/4: per column, the rows directly above the first walkable row
  (24 px; 32 in the bay) in steel steps - a lit ledge, panels with a seam
  every 32 px, a break at half height, a three-step shadow at the floor.
  Fixtures from the palette: the bay's lamp housings under the painted
  lamps (x read from the scene's RoomLighting) with an amber lens row; the
  growth ring's irrigation manifold, clamped, with a valve wheel every 96
  px; a cell-number plate over each holding pen (01-03, from the pen floor
  columns). The bay's face is an observation window: one band of glass
  (rows 38-51, sill at 52) with two-texel mullions and at most three stars
  a bay; in it, the gallery (x 280-360) looks into a dim warm room. The
  crowd moved down to (320, 49), cut at the waist in build_cast_hd (eyes and
  the gallery's warm rim added), and GalleryPane (gallery_pane.png, 80x16,
  z 2) draws the glass tint, sheen, mullions and an opaque sill over the
  figures. The east slits are framed as tall windows with transoms. Space
  in windows is flat navy now (a dither fall-off read as mesh). The cargo
  builder (tools/build_cargo_room.gd) is far behind the scene - running it
  would undo the painted rooms and the HD cast - so the pane was added to
  the scene directly, as the earlier presentation passes were; plan item
  BUG-01 settles who owns what. test_art_assets checks the pane's size and
  that the crowd ends at the sill. Suite, RUN_CERT keyboard + pad, walk
  audit 18/18.

- 2026-09-24 (session 16, cont. 67): ENV-03, props stand on the floor.
  Everything in the rooms was drawn as a top face only - a floor plan. The
  backdrop builder now cuts a 3/4 front face into the bottom rows of every
  standing prop's own footprint (the tile art's alpha, undilated, so
  collision cannot change): a near-black base line where it meets the
  deck, three rows (five on props two tiles tall) of the prop's body two
  steps darker, a lit lip over them; the contact shadow falls below. The
  body is the prop's commonest steel or warm step - measured over the whole
  prop, so a planter's leaves or a container's label never colour its face.
  Faces go on consoles, bulkheads, crates, BIO-6, planters, trays,
  cabinets, lockers, racks, berths and shelves (FACE_TILES); pipes (thin,
  lying along the deck), stripes, vents, vines, mats, grates, the belt and
  the glass stay flat. Suite, RUN_CERT keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 68): LIGHT-01, light on the room's grid.
  light_map.gdshader reads the map once per world pixel (the 640x360
  viewport's texel centres), so light never changes inside a room texel.
  The plan also cut the light into four steps with a world-anchored Bayer
  fringe (pixel_dither.gdshaderinc, the house 4x4 matrix); a lead-artist
  agent judged six A/B variants (golden captures with the new light
  options of capture_golden.gd) and signed off smooth, texel-snapped light:
  steps drew contour rings across the plates and the fringe read as grit
  on four-pixel texels. The steps stay in the shader, off (band_enabled).
  New pixel_glow.gdshader for halos, lamp cones, floor glows, beacons,
  steam and motes: corners snapped to whole world pixels, the texture read
  at each world pixel's centre, three hard rings, and only the outermost
  edge in a plain 50% checker (hard rings alone read as badges where glows
  overlap). Halos capped (HALO_MAX 1.3); windows onto space light the room
  without a halo (the smudge the lead flagged on the east hull). Growth and
  holding hang their wall lights on the face now (four px down, where the
  backdrop draws each fitting - build_backdrops.wall_fittings uses the
  same rule), so no glow on a wall is without its lamp; the growth valves
  moved between them. Contact shadows are a hard 12x4 two-tone oval at one
  texel per world pixel (tools/build_fx_px.py; shadow_soft.png retired from
  the generator, player.tscn and the lighting); motes are one world pixel;
  vent steam draws under the light map (gone in the dark, not a grey smudge).
  Flicker and breathe swing at most an eighth of their energy (the rare
  deep dip is now a small one), and on the steady camera - which stands for
  reduced motion - lights hold still and beacons glow instead of sweeping;
  Main passes the setting to AutoLights when the room's alarm state is
  applied and when the pause menu's camera row changes. The alarm's night
  throb is kept out of the (optional) steps. Suite, RUN_CERT keyboard +
  pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 69): LIGHT-02, the work is the brightest
  thing in the room. Grow trays, planters and vines light as banks - one
  long, low pool per same-row run (map_squash stretches the cookie along the
  row, 0.55 of its height), one breathing phase, no halo - so the growth
  ring reads as lit rows with dark aisles instead of an even green haze.
  Hero pools: a warm (0.98, 0.80, 0.52) pool 8 px north of each duty's
  anchor - 1.3 on the first duty still open, 0.8 on the others, 0.5 once
  done (times the room's energy_scale / 2). Duties name no anchor, so
  Main._light_objectives traces each through the interaction that completes
  it and calls AutoLights.set_objectives on every duty refresh and once the
  room stands (from _apply_room_alert). Ambients moved blue-violet at the
  same brightness: bay (0.29, 0.31, 0.44), ring (0.26, 0.33, 0.40), row
  (0.26, 0.31, 0.46). A cool shadow lift in the light map keeps the darks
  readable; the vignette is softer (corner 0.70, from 0.55 of the reach).
  Metrics (art_metrics captures) after: bay median 36 / p99 190, ring 27 /
  135, row 23 / 184; the plan's 35-45 median and p99 >= 200 are met only in
  the bay - the ring and the row are darker rooms by design now, and their
  brightest pixels are paint under light, not emissive. Suite, RUN_CERT
  keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 70): CAST-01, the cast reads against the
  room. build_cast_hd.py: jackets in planes (a lit shoulder and chest patch
  on the light's side, the far side a step down, a shadow under the chest,
  the waist drawn in, a dark hem over the belt) for the worker, Mara and
  Holm (Rask's shirt and rolled sleeves likewise); arms with an elbow
  crease and a cuff row; trousers with a knee catching the light, a shin
  crease and a cuff break; boots with a toe glint and a sole. A value
  floor: no clothing base under luma 48 (the worker's and Mara's trousers,
  Holm's uniform lifted). The outline is selective now - on the lit top and
  left edges a lighter shade (the touched material's -1 at 0.35 to the
  outline colour), so the light side is not boxed in; bottom and right
  keep the deep one. A seam pass darkens the lower of two near-equal dark
  materials where they meet (hem on trousers, hair on collar). Rims are
  fixed to the portrait's side of the screen - a west frame is the east
  one flipped and only then lit (it used to flip the rim to the far side)
  - and run to the knees (44 rows); the worker has a cool night rim on his
  right. build_cast_hd.py --preview prints each figure's value floor and
  per-material base-tone share and fails above 50% (now 38-46%). Sheet
  sizes unchanged. Suite, RUN_CERT keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 71): CAST-02, the cast as people. Black
  silhouettes told nobody apart; now (build_cast_hd.py --preview writes
  silhouettes_1x/4x) Holm is tallest - head two texels up, torso two rows
  longer (lengthen()), a coat skirt over the belt, arms drawn in; Rask is
  broad and stooped - torso a column wider each side (widen()), head a
  texel lower and, in profile, forward, arms set lower; Mara is
  square-shouldered (her shoulders a texel past her arms) on a wider
  stance. LAYOUT holds each figure's leg, arm, torso and head placement.
  Hair and faces: the worker's crown tufts, a sheen arc and locks dipping
  into the forehead; Mara's crop without the top knob, asymmetric, the
  fringe swept over her right brow, the sides shaved grey, her eyes a texel
  closer; Holm's blue-black hair with a sheen and steel-rimmed glasses over
  visible eyes (an edge-on arm in profile), her neck showing under the
  collar; Rask's eyes under the brim. Mouths are three texels of skin
  shadow at most. _blink closes 'E' only - it used to erase Rask's grey
  stubble ('e'). Portraits: box-averaged (no Lanczos) and cut to ~24
  colours seeded from each sprite's ramps and rim (k-means in OKLab, no
  dither, specks voted out) at 160, the cast's density; halving to 80 was
  tried and lost Holm's glasses and every eye. build_portraits.py is off
  the lint's allow-list. DV-4: seven frames (224x48) - a four-frame breath
  that swells the barrel, then a three-frame lift of the head toward the
  glass; legs taper to the hoof, the front ones bulge at the knee, the hind
  ones step back at the hock; hooves notched at the toe; the hide patched,
  the belly notched, the spine's highlight riding the barrel's top; a
  heavier jaw, a drooping ear, a wet eye. New creature_presence.gd (Main
  attaches it to a sprite with "browse") rebuilds the animations from the
  sheet, breathes, lifts the head when the player is within 84 px (the pen
  keeps people a stride off) and lowers it when they go; tested in
  test_cast_talks. Suite, RUN_CERT keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 72): ENV-04, rooms with things in them.
  build_backdrops.py dresses each room at one texel per world pixel from
  the palette. Growth trays: nine hand-drawn states (TRAY_PARTS) - Bank A's
  dead trays keep their story (standing stalks, the pith gone; a few
  cleared), the two trays past the die-off front yellow, the live ones
  leafy / paired / seedling by each row's crop stage; Bank B's mats leafy or
  sprouting with a harvested gap or two a row; random mirroring. The
  replant plugs keep their paint (nothing germinated). Pipes end in
  something - a wall collar, a floor flange with its dark ring, a valve box
  - and are clamped every other tile. The pens each hold two or three of
  bedding, a trough (water or dry), a feeder, claw scuffs, with an ID plate
  on the header bar; DV-4's has its trough with a water line; one pen is
  empty, bedding stripped and the tag bracket bare. Landmarks: a gantry
  crane over the bay's belt, trolley over the BIO-6 containers (gantry.png
  at z 30 above the actors, its shadow at z -5 - both from the builder, in
  cargo_room.tscn); a nutrient tank rising up the growth ring's wall over
  the services cabinets; a wall of CCTV screens over a handler's ledge on
  the holding row's north face. The plan's "stray 2x2 markers" are crate
  tiles, and solid: they stay crates (turning them into floor hatches
  would draw a flat thing the player bumps into). The 3/4 faces of
  ENV-03 now go only on props the room's TileSet makes solid
  (solid_tiles(): a walkable prop with a front face would be a box you
  walk through). Suite, RUN_CERT keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 73): TECH-01, texels hold still in motion.
  room_camera eases its own aim (Godot's smoothing off) and rests the frame
  on half a world pixel whenever the zoom is whole (1 or 2) - one texel of
  the cast, half one of the room, so both grids land on whole screen
  pixels; the zoom never leaves 1 or 2 outside the establishing move. The
  commit punch is a half-pixel kick toward the work for two frames plus a
  two-frame lift of the light map's gain (AutoLights.flash), not a zoom;
  Main's impact jolt tweens camera.jolt, which is snapped with the frame.
  The player's body moves in floats (physics, the walk audit) but its
  Sprite2D is set to half a world pixel each physics step
  (PlayerController._snap_sprite); the cast, DV-4 and the crowd stand still.
  The title's key art no longer swells: build_title_art.py builds it
  1288x724 (box-averaged, off the lint's allow-list) and the title drifts
  it by whole canvas pixels over a 644x362 rect. The evidence card slides
  in whole pixels. dither_fade.gdshader (on the shared Bayer include) opens
  out from a focus - the player for a room arriving, the middle for a card
  - in one-world-pixel cells over 0.8 s; the ceremony's veil now comes down
  the same way. Scaling: in a window (the web canvas) whole-pixel stretch
  is the default within 15% of a whole multiple of 640x360
  (SettingsService.near_whole_scale, re-picked on resize); FILL stays
  fractional by choice. F3 shows the frame meter (scripts/ui/frame_meter.gd;
  it prints each second too). Measured on this machine's Intel integrated
  GPU, desktop build, uncapped: 1.1-1.3 ms a frame in all three rooms (the
  v-synced 30 fps reading was the parked, unfocused window's throttle).
  The browser check on a laptop is still to do. Tests: the kick and the
  half-pixel rest (test_pause_and_settings), the sprite snap
  (test_player_controller), near-whole scaling. Suite, RUN_CERT keyboard +
  pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 74): BUG-01, world placement. The target
  bracket frames the fitting: every anchor in the three rooms carries
  metadata/frame_rect (visual bounds, room px; the seal console, the
  terminals, the cast's sprites, DV-4, the plug trays at the growth front,
  the sample bay's cabinets and tag rack, the lockers); TargetMarker.show_at
  takes it, puts its origin at the frame's centre and the corners on
  frame.grow(2) on whole world pixels, and leaves out any corner whose arms
  would cross the player's sprite (the top two stay if all four would);
  no frame, the old 26 px square. The interest glints sit just above the
  frame - the grey '+' in the old 06 was the boundary aisle's locked glint
  hanging over bare moss. The CCTV is a monitor on a stand behind its desk
  (surveillance.png 64x48: outline, 2-texel bezel, keyline, the screen's
  glow on the lower bezel; SurveillanceScreen at (512,240) with its foot on
  the desk's back edge), its picture redrawn smaller with every label clean
  (scanlines and vignette on the picture rows only): CAM 04, BOUND, L2,
  BIO-6, STILL 23:14:02 laid digit-texel-colon-texel-digit; the 3x5 '6'
  closed its bowl; cctv_screen.gdshader rolls its band inside the picture
  only. EXIT stands on two legs on the open bulkhead's lintel (552,202);
  the camera is Cam04, hung from the ceiling beam right of the lamp on an
  arm, with a texel of shadow on the wall, lit by the room (no longer an
  emissive icon); the head-height leaf is deleted. The holding row's ration
  notice exists at last: a pinned sheet between two watch screens (RATION,
  LINE 9, the feed schedule, a curled corner). The growth ring's nutrient
  tank moved off the sample bay's cabinets onto the wall over the end of
  the dosed line. signs_hd.json records every sign's region and
  test_art_assets checks the rooms against it and that every anchor has a
  frame near it; test_target_prompt checks the seal's bracket and the
  player-avoiding corner. Captures: tools/capture_pose.gd stands the
  player beside a cast member, level and facing them, on the nearest line
  their body fits (read from the room's solid tiles - a room booted that
  frame has no tile bodies in the physics space), used by capture_golden
  and capture_screenshots; capture_golden logs any pose the physics moved.
  The room builders refuse to run over a painted room (the scenes are the
  source of truth; section 6d). Suite, RUN_CERT keyboard + pad, walk audit.

- 2026-09-24 (session 16, cont. 75): BUG-02, the text and the overlays.
  The dialogue lays a line out whole before typing it
  (VC_CHARS_AFTER_SHAPING): a partial line starts at its final x and wraps
  where it will end up, the ceremony's centred lines included; the typing
  holds 0.12 s after a full stop, a comma or a dash that ends a clause. The
  evidence card stands aside while anything modal is up - its clock stops -
  and comes back for the rest of its time when the room is the screen again
  (hud.clear_transients / restore_transients from Main's HUD sync). "I.
  Ilyan" is joined by a no-break space in the content; the pixel face has a
  U+00A0 record (it fell through to the engine's face); test_text_fits_panels
  checks the text server never breaks there. The ending titles use the em
  dash. Keycaps are one UiDraw.draw_keycap (scripts/ui/ui_draw.gd): filled
  rects only on a floored origin - edge, face, a one-pixel highlight, a
  two-pixel lip - in the key rows, the HUD's chip and strip and the pause
  menu; UiDraw.frame replaces the stroked outlines there (a stroke is half
  a pixel either side of the edge). The final choice's cards are 110 tall:
  the locked door carries its reason under its label over a one-pixel rust
  hatch, its footer "ENTER locked" struck through; ENTER at it shakes the
  card two pixels three times and flashes the padlock; the pick says "ENTER
  commit". The reading column is 400 px in the dialogue (centred without a
  face; the whole box for a text too long for it - dialogue_panel
  .column_width, shared with the fit test), the shift log and the board's
  readout. A commit's question has its own 300x44 plate at canvas y 300:
  the question, the gauge with "n/m after this", the keys at the right; the
  tab says COMMIT; the camera does not lift for it. Suite, RUN_CERT
  keyboard + pad, walk audit 18/18.

- 2026-09-24 (session 16, cont. 76): UI-01, the interface's identity. One
  palette: tools/palette.py UI_TOKENS, emitted as scripts/ui/ui_palette.gd
  (UiPalette; `palette.py --emit-gd`) - COST amber (the signs' amber, one
  value; it means "spends the shift" and nothing else), FREE cyan, FOCUS
  near-white with a 3-px marker (every selection: title, board tabs and
  rows, settings rows and chips, report, the final pick), HEAD steel, INK,
  DIM, FAINT, OK, DANGER rust, ALERT red, and the speakers' rim colours;
  every UI script's local colour constants point at it. Key rows take tags:
  "ENTER!" (cost, amber words), "ESC~" (free, cyan), a note "~time holds
  here" (free); test_key_hints holds the grammar. Speaker tabs: steel edge,
  the name in the speaker's rim light; the log's own lines in focus white.
  The evidence card and the recorder's waveform are cyan (free), the
  credits' heads steel. One frame for every panel: assets/ui/panel_9*.png
  (build_ui_icons.py) through UiFrame.apply - a 2-px bevel lit top-left,
  notched corners, a header tab in amber (report, final choice, a commit's
  question) or cyan (log, board, a line being read, pause). The title: a
  drawn wordmark (tools/build_wordmark.py: FORGE in 8-px stencil capitals,
  top-lit steel, amber rivets, a 2-px drop; PROJECT tracked above), the
  glint shader over it, at the top of a left column on a gradient scrim over
  the left 40%; the menu plain words with a plate only behind the focused
  one, "erases your record" only on NEW GAME focused, in rust. The final
  choice's cards (120 tall): a 24-px wide-face numeral, a 16x16 emblem
  (assets/ui/choice_emblems.png: envelope, stamp, switch, drive), the door
  in two lines, and one dim consequence line (content/endings.json
  "consequence", passed through EndingResolver.choices). The icon's 16 and
  24 are hand-placed, 48 is the 16 at three, nothing resampled -
  generate_icon.py is off the lint allow-list.

- 2026-09-24 (session 16, cont. 77): CAST-03, the walk and the talk. The
  worker's south and north walk (build_cast_hd._worker_base) draws its arm
  swings instead of sliding the arm part: W_ARM_S_*_FWD (the arm opposite
  the forward foot two rows longer and a texel wider, the hand a texel in
  under its cuff) and W_ARM_S_*_BACK (two rows shorter, the hand hidden
  behind the hip); the head rides a frame behind the body's bob; on the two
  contact frames the hips, jacket and arms settle a texel over the planted
  leg; a boot high in its swing shows its sole with the toe hanging
  (lifted()). WALK_FPS stays 18 after the A/B against 14: the side stride
  carries the planted foot back ~7 world px a step while the body covers 21
  at 18 fps and 27 at 14 - 18 skates least; speed is untouched. The NPC
  sheets gained row 3 (160x192): talking S, E and W - the head dipped a
  texel, the mouth open from 2x1 to 2x2 in the deep skin (MOUTHS) - and
  npc_presence plays rest and talking frames at 0.12-0.2 s, so only the head
  and mouth move while a line is theirs (from behind, the breath stands
  in). test_art_assets holds the new sheet size.

- 2026-09-24 (session 16, cont. 78): ENV-05, pixel life. The captions'
  machinery moves, at one texel per world pixel: scripts/presentation/
  room_life.gd (attached by Main to each painted room as RoomLife) reads
  assets/art/life/life.json and belt.png from tools/build_life.py (which
  reads the scenes' tiles and the palette). The bay's belt slats creep a
  whole world pixel every 1/8 s (lane 1 east, lane 2 west, masked off the
  held BIO-6 containers; under the gantry's shadow, lit by the light map),
  and each container's status lamp blinks on its own seeded 0.7-1.3 s beat;
  the growth ring's dosed line drips at seven clamps - a cyan pixel falls
  3-5 px and splashes in three frames every 1.5-4 s - and its wall grow
  lamps pulse in two steps; the holding row's floor fans turn in three
  frames and the watch bank's six screens run a chase. Lamps and screens
  draw above the light map, the rest under it. The steady camera holds
  every strip on its first frame (belt still, lamps on, no drips, fans
  stopped, no chase). test_room_life covers the three rooms, the belt's
  whole-frame step and the hold.

- 2026-09-24 (session 16, cont. 79): a second studio review. With round 1's
  fourteen items in, a workflow ran five seats (art director, UI/UX,
  character pixel artist, environment and lighting, QA visual tester) over
  a pack of 43 captures, a debate stage ruled on their conflicts and
  shortlisted 32 issues, and a plan stage wrote ten items with specs and
  numeric acceptance (R2-01..R2-10). The ruling: round 1 made the world real
  pixel art; what still reads as amateur is the two images a store visitor
  sees first, the value hierarchy (hazard stripes louder than the
  objective), cast defects, UI token slips and a one-key save wipe. This
  pass fixes exactly those and re-shoots the store page; it adds nothing
  new and uses no AI (the key art becomes a composed in-engine capture).
  Order: R2-10 (the blocker), R2-04, R2-02, R2-03, R2-06, R2-07, R2-05,
  R2-08, R2-09, R2-01 last. World hazard paint stays on palette.py's hazard
  ramp; CAUTION is a UI-only token. Result JSON: studio_review_r2.json in
  the session scratchpad.

- 2026-09-24 (session 16, cont. 80): R2-10, save safety. The pause menu's
  first R only asks (three seconds, "R again - erase this record / ESC keep
  it"; any other key keeps it, still paused); a pad's BACK resumes; Q saves
  the shift and returns to the title. On the title NEW GAME asks the same
  way, and the desktop build gains QUIT (not on the web). Footers: the ways
  back on the left in cyan, the destructive key alone at the right in rust;
  the controls legend is a framed reference with flat keycaps.

- 2026-09-24 (session 16, cont. 81): R2-04, hazard paint below the hero
  tier. build_backdrops.calm_hazard(): every stripe texel on hazard_calm
  (the anchor exemption is gone), two steps further down within
  HAZARD_NEAR 40 world px of an anchor's frame_rect (read from the scene by
  frame_rects()). The spec's lit top edge was tried and dropped: under the
  hero pool it became the brightest texel on the stripe. gantry.png's
  yellow block maps to hazard_calm by luma rank. The holding gate: the
  glass light sits 8 px east (LUMINOUS_TILES offset) so its cyan lands on
  the cell floor, and gate_glass() paints a one-texel glass line down the
  containment glass's west edge. room_lighting: each hero light at its
  anchor's frame centre, texture_scale from an optional hero_scale meta,
  HERO_CURRENT cargo 1.3 / growth and holding 1.6, cargo's pool warm.
  CARGO C left signs_hd (SignCargo, stencil_sign; build_signs_hd.
  sync_scenes() rewrites the rooms' AtlasTexture regions whenever the
  atlas moves) and is deck paint: floor_stencil() draws 7x10 stencil
  capitals (two-texel strokes, bridges at the A's apex, the R's stem and
  the O's top and bottom) in a one-texel box, hazard_calm 3 and 2, worn in
  patches by seeded value noise (thinner above 0.58, gone above 0.8) and
  never filling a plate seam - at (154, 300), inside one plate, clear of
  the spawn, with the plate seams falling on the C|A gap and the O's
  bridge. Measured: stripe texels flanking SEAL C-17 p90 126 / 165 (were
  233), SEAL letters max 220; the holding gate's stripe median 56 (was
  130), khaki, not lime; the brightest 40x40 in 03 is the player in the
  seal's pool. art_metrics' capture targets (median 35-45, p99 >= 200) were
  already off on the golden poses before this pass - the rooms have been
  deliberately darker since ENV-02; noted, not chased.

- 2026-09-24 (session 16, cont. 82): R2-02, the growth ring's floor. The
  root mats were a flat green carpet of one stamp. palette.py gains
  ROOM_RAMPS - the growth ring's own 'moss' ramp (olive, hue ~100, sat
  <= 0.35) - and moss no longer touches foliage, which is for crops.
  build_backdrops.grow_moss() is rewritten: moss_cover() cuts a two-octave
  value noise (16 px x8, 4 px x2), pulled up within 6 texels of trays and
  the wall in stretches, at the level that covers 44% of each mat; the walk
  line (FOOTPATHS) stays bare for its width + 2, its edge wandering outward
  only. On the cover: flat moss 1 with a moss 0 underside where a patch ends
  on the deck, six hand-drawn clumps (MOSS_CLUMPS, lit on the top-left) in
  Poisson-disc clusters (radius 10-14, 3-9 clumps, tight at the heart and
  loose at the rim), short broken runs of moss in the plate seams beside the
  cover (lay_plates records masks["seams"]), a chain of moss blobs across dry
  deck at the boundary aisle (MOSS_RUNNERS - chapter 2's clue), and a little
  moss where the dosed line drips (DRIP_CELLS moved here; build_life reads
  them). Any moss edge against the deck straight for more than 6 texels is
  bitten back to the deck. The paint's leftover greens on the mats are
  cleared. Trays: three hand-drawn drawings per state, a random flip, a
  column's nudge, a row shorter, a column wider or narrower, 1-3 leaf tips
  over the lip, and no two neighbours alike. plug_trays(): the boundary's
  replant plug trays are dark dry soil with empty pockets, pale cracks,
  collapsed stalks over the lip and a fallen tag (they read as a lit grille).
  dosing_manifold(): a header, two hand-wheels and a pump box with a sight
  glass beside the terminal, which shows a readout (it read as a second
  screen). Ruled against the spec, for the story: Bank A stays dead (chapter
  2: dying along a straight edge, "Bank A stays dark") and the plug trays
  keep their pockets ("nothing germinated in the replant plugs").
  art_metrics' backdrops mode now fails (exit 1) unless every mat is 40-50%
  moss, no moss edge runs straight past 6 texels, the moss mask has no
  autocorrelation peak above 0.5 within 12 texels, no foliage lies on a
  mat, the moss is darker than the trays' fronts and no two trays side by
  side are identical: 44/45/46%, 0, 0.00, 0, 35 < 39, 0.

- 2026-09-24 (session 16, cont. 83): R2-03, the growth ring's light. Grow
  trays light white (0.88, 0.96, 0.80) - the leaves carry the green - under
  the bay's blue-violet night (ambient 0.31, 0.33, 0.47), energy_scale 2.0
  like the other rooms. Lamp bars: build_life.lamp_bars() finds each run of
  lit trays; room_life draws a 1-px bar on the emissive layer along its back
  edge - pale tube, lit ends, a steel-2 mount gap at every tray - at alpha
  0.82 / 1.0 on the wall lamps' two steps (held on with the steady camera).
  tray_boxes() repaints every tray's box from its own tile, each tile colour
  on a fixed steel step (the paint had left them light grey, the brightest
  thing in the room), with the lip two steps up inside a bank's pool
  (bank_pools; bank_lips does the same for pipe tops): the highlight tier.
  The wall fixtures run at 0.25 here (FIXTURE_ENERGY_ROOM) and the current
  duty's pool at 2.1, and the manifold's bench and header are a step
  lighter, so the whole-room shot's brightest 40x40 is the dosing fitting
  (105 vs 103). Jacket hue 209 in 06 vs 222 in 03. 06 median 30 / p99 176,
  09 31 / 227, g13 33 / 196 - under the 35-45 median target: every lift
  that reached it (wall lamps, a brighter night, wider bank pools) made a
  bank row the brightest thing, and the ring opens on dead, dark Bank A.

- 2026-09-24 (session 16, cont. 84): R2-06, the bay cleaned up. The painted
  sprigs floated off their pots (one by 16 px). Vine cells (VINE_S, VINE_D)
  are floor to the backdrop now - the plates go over their paint - and
  grow_fronds() draws each vine cell's frond again from its own tile art,
  leaning toward the cell and rooted a texel inside its planter's crown,
  never over another fitting. Four vine cells left the scene: two touching
  no planter, one in Mara's frame, one more with no planter.
  test_art_assets holds every vine to a planter. IconWarn is gone (node,
  AtlasTexture, build_signs_hd; the atlas regions shifted and synced), the
  sign test counts seven. Whole texels: SignSeal (96.25, 88.25), SignAudit
  (496.25, 72.25), IconTerm (514, 71.25), StatusLamp (121, 104.25);
  test_art_assets asserts (position + offset * scale - size * scale / 2) * 2
  is whole for every half-scale sprite in every room, and the SEAL plate
  shows no odd-width run in 03 or 08. Glints: COST or FREE, fading from
  nothing to a four-point star with a core 60% toward white and back out; a
  locked interaction shows none (a grey cross read as a stray cursor).

- 2026-09-25 (session 16, cont. 85): R2-07, the holding pens. The cells
  read as a barn (warm plank mats). build_backdrops: pen_boxes() lays out
  every cell once (its box, number, trough, grate, feed tray, bedding and
  gate - one seeded layout for the mat, the props and the plate), reading
  which cell is DV-4's and which stands empty from the scene's AutoLights
  metadata (warm_pen, empty_pen; room_lighting reads the same).
  lay_pen_mats(): a cool rubber mat on holding steel 3 (the empty cell 4)
  with a groove a step down every fourth row, a drain channel along the
  back wall, a 3x3 grate, and a path worn a step up from the gate to the
  trough in every occupied cell. dress_pens(): a wall trough with its water
  line and one glint, a feed tray with pellets, a quilted bedding pad in a
  front corner, claw scuffs by the gate - each prop with a lit top-left edge
  and a SHARED_DARKEST contact shadow. Cell 7 (DV-4's): its straw pushed
  into a corner nest with the hollow it lies in, 8-12 scuffs along the
  glass where it paces, the feed tray knocked askew, its number lit (the
  digits drawn above the light map by room_life, from life.json's
  lit_texels). The empty cell: no bedding, a dry trough ringed with
  residue, a bare bracket over a clean patch. The cells are numbered on
  from the crew's side of the partition (chapter 3: "the numbering does not
  restart on the pen side") - DV-4's is 07, the rest 08-20 - on 11x7 plates
  drawn after the wall face (pen_plates), and the column plates over them
  carry letters (A-C) instead of 01-03. room_lighting: a light per occupied
  cell shaped to its floor (PenLight1.., cold 0.70/0.82/1.0 at 0.35),
  DV-4's warm at 1.25, the empty cell dark; no wall lamp hangs over a cell
  (the same rule in wall_fittings and _spawn_fixtures) - their pools made
  the top cells the brightest. The night is (0.31, 0.37, 0.55). New
  test_pen_lights. Measured: DV-4's floor in 07 median 51 (was 18); in g14
  cell 07 is 45 against 24-32 for the rest. 07 median 32, corners 21: a
  brighter night to reach 35 pushes the corners past 20 - noted.

- 2026-09-25 (session 16, cont. 86): the growth ring reviewed. A lean
  workflow (three seats on five or six images each, no code - the first run
  hit the session limit reading everything) and a lead ruled six fixes; all
  landed. F1: the dosing manifold read as a '00' display - now a header
  pipe with collars out of the cell both ways (behind the terminal; along
  Bank A's first tray, dropping into its soil), a tee and flanged spool
  turning down toward Bank B under a rust-red spoked wheel (the bypass), the
  injector under an ochre wheel with a sight glass (the feed to half
  height) and a gooseneck work lamp; the lamp head and the feed's line glow
  above the light map (life.json "glow", which also carries cell 7's
  digits); the cell's old screen tile left the scene (the tray under it
  keeps it solid); drawn after calm_hazard so its hazard paint stays. F2:
  the plug trays are flat dry soil with a 4x2 lattice of empty pockets and
  no stalks, their boxes from tray_boxes (prop_footprints no longer
  extrudes faces over trays). F3: Bank A's lit leafy run is dead trays in
  the scene - no lamp or tray light anywhere in Bank A. F4: dark paint gets
  its own light, never the night: a spill (0.3) on the aisle south of each
  lit run (BANK_SPILL), a fill (0.11) over the mat (ROOM_FILLS); the duty's
  pool is the work lamp's warm (1.0, 0.88, 0.70) at 2.8 and 1.5x wider
  (hero_scale 1.35); the far index screen at half (SCREEN_SCALE_ROOM). F5:
  the moss ramp's darks toward green, its rim warmer; clumps lit along
  their whole top row; cushions at cluster hearts, satellites past patch
  edges; seam moss in beads; breaks every ~20 px in the band under Bank A;
  a thin source band along Bank B's first row and one unbroken strand
  (MOSS_STRANDS) from Bank B's nearest tray to the boundary trays across
  the walk line; no drip moss (it implied the dose feeds SG-2); moss held
  1-3 px off the station's base. F6: grow lamps are a tube per three trays
  under a dark housing with caps, hung at the joints; two rows of darkest
  deck under every tray front; the 09 plate poses the player on the walk
  line, clear of the lamps. Now: g13 median 35 / p99 207, the duty the
  brightest 40x40 (110, level with the brightest bank); 09 37 / 205 /
  corners 16 (all targets met); 06 33 / 190.

- 2026-09-25 (session 16, cont. 87): R2-05, the cast. The worker's head
  moves with his torso on the S/N walk (a head a frame behind pumped the
  neck two texels); only the crown's tufts lag a frame, a texel at most
  (_tufts_lag). The portraits are 80x80 - boxed from the master to 160 and
  exactly 2:1 - one texel per canvas pixel, nearest-filtered in the
  dialogue's slot (PortraitRect was LINEAR), 21-24 colours, 100% on the
  2-px grid in 10; FIXES in build_portraits restores what the halving lost
  (Mara's right eye white); test_art_assets holds them to 80x80. DV-4's
  frame is 40 wide (creature.png 280x48; creature_presence FRAME_SIZE; the
  scene's regions): the animal drawn DV4_SHIFT in, its snout and rump
  outlined in all seven frames, its legs tapering at DV4_TAPER; --preview
  fails if a frame touches its edge columns; cell seven's frame_rect fits
  it (399, 172, 18, 16); room_lighting._ground reads shadow_size and
  shadow_offset metadata and DV-4 casts a 22x5 two-tone oval. The talking
  E/W heads go on after the near arm (the dipped chin came down over the
  shoulder, a jacket texel on the jaw); --preview checks every talking head
  is its breath-B head plus the mouth, by material. rim_light lights only
  the silhouette - the texel inside the first outline from the light's
  side, per row (it striped the inside of Mara's legs). Holm's zip is a
  dark accent (72, 76, 94) under one glint at the collar. Mara: white hair
  in locks with grooves and a sheen, lock tips breaking the outline on the
  swept side, an undercut of checkered stubble tapering to the nape, brows
  short and high, a warm eye white beside each pupil, a flat idle mouth;
  her hair ramp dimmed (base 168) and her key light 0.1, so it stays about
  205 luma under the bay's lamps, below the CCTV's 208.

- 2026-09-25 (session 16, cont. 88): R2-08, the interface's tokens and
  panels. CAUTION (228, 212, 104) is the HUD's middle alarm step (hud.gd
  STATE_AMBER), never a cost; COST is left to what spends the shift (the
  gauge fills in COST through caution, ALERT in lockdown; the report's
  submit bar is "ENTER!"-tagged, exact COST; TargetHint COST; the
  dialogue's continue marker FREE). Neutral hint words are DIM on every
  screen (key_hint_row.pair_tint: the row lends only its alpha); FAINT only
  for what is disabled or decorative - the board's unfocused labels, the
  final choice's consequences, the title's 'credits', hint and flavour line,
  the credits notice are DIM; test_ui_palette holds every content token to
  4.5:1 on PANEL. A speaker whose colour sits within 20 degrees of COST's
  hue (Mara) is written in INK, the colour going to a FOCUS_MARKER-px marker
  on the name tab (speaker_name_color, _mark_tab). One panel frame
  (panel_9.png; the cost/free variants and the tab fleck are gone): a
  (42, 52, 70) outline, a two-texel 45-degree notch, a lit inner line top
  and left, a dark one bottom and right, an opaque fill; the HUD plates at
  0.96; the final choice's plate solid; the sound caption on a plate of its
  own, 6 px round the words and the mark, fading with them. The log: its
  records are headed by what they found (the evidence's title) or the
  fitting's name (Main._log_headings, keyed by the record's words, so the
  transcript and the save are untouched), a DIM marker alone otherwise;
  headings DIM tracked caps, bodies INK, 6 px between entries; the
  RichTextLabel's bar still scrolls but is invisible under a square one
  drawn on whole pixels (a 1-px FAINT track, a 4-px steel grabber with a
  HEAD top). Every interaction anchor carries metadata/display_name; the
  play prompt reads "[E] SEAL C-17 · COMMIT — TIME ADVANCES", the name in
  INK. The report: "1 of 2" and UP/DOWN keycaps with a DIM 'choose', a
  FOCUS marker, the options wrapping at 440. Settings and pause meters are
  ten 19-px segments (METER_W 208), the chips whole-pixel wide (CHIP_GAP 8):
  u_settings/u_pause 100% on the 2-px grid. The title's scanline is left to
  R2-01, which replaces the title art.

- 2026-09-25 (session 16, cont. 89): R2-09, the final choice and the
  ending ceremony. The hint row: "LEFT/RIGHT~ consider" (free), "ENTER!
  commit" (COST) on an open door and "ENTER# locked" on the locked one - a
  new shut tag in key_hint_row: the cap faded, the words FAINT, struck
  through - so no amber shows while a shut door has focus (endings.json
  hint / hint_locked). The cards (choice_canvas.card_rows): no lift; rows
  shared by all four - numeral and emblem, the door in up to two lines, a
  1-px FAINT rule at one y (the lowest label + 6), then the consequence
  (DIM) or the reason (INK), and a footer 6 px above the bottom edge
  ("ENTER commit" COST on the open pick, "ENTER locked" struck FAINT on the
  locked door); all four 130 tall, bottom at 230. Focus is a 1-px FOCUS
  ring 2 px outside the card, the FOCUS marker on its left edge and a FOCUS
  caret; rust and the hatch mean locked only, and the hatch is masked 2 px
  round every line of words and the padlock. The archive's emblem is
  stacked drives, no second padlock. The intro and the pick's detail sit
  in a centred 400-px column. The ceremony is a full cover: the Veil is
  opaque PANEL, stepped in with dither_fade (spread 0, canvas grid) at
  25/50/75% 125 ms apart, whole at 375 ms, and the title, its rule and the
  typing wait for it (a press skips to the whole card); a ceremony
  presented within VEIL_HELD_MS of one dismissed (the closing card
  re-presented) finds the cover already whole; ceremonies skip the panel's
  pop (it scaled the cover off the grid); the body is left-aligned in a
  centred 400-px column; ceremony_started makes Main sync the HUD away
  (test_run_ending_flow asserts hud.visible is false). Shots: the final
  choice and a real ending mid-typing 100% on the 2-px grid, the typing
  shot 98% PANEL.

- 2026-09-25 (session 16, cont. 90): R2-01, the key art and the store
  images from the game itself - no new AI: frames of the game (whose room
  backdrops are AI-derived, so the provenance says so; the credits'
  AI-assisted line no longer lists the cover). capture_golden.gd has a store mode
  ("-- <label> store"): STORE_SHOTS, each booting its chapter afresh (a
  key pose's hero light and vignette leaked into the next plate before),
  the HUD, the bracket and the glints hidden every frame, RoomLife and the
  lights steady on their first frame, the first duty current; "hero" adds a
  capture-only pool where no duty's is in frame, "vignette": false turns
  the lens off. key_cargo: the cargo bay at the follow zoom, centre
  (300, 104), the auditor at (313, 150) facing the four BIO-6 containers
  under a capture-only warm pool, the gallery's three figures above;
  1288x724 stitched from four frames with the camera moved (2,0), (0,1),
  (2,1) world px (overlaps agree 98.5%; the rest is the gallery figures'
  and the vents' own motion, away from the seams). build_title_art.py
  checks it (99.3% of 4x4 blocks one colour) and writes it as the title's
  backdrop as it is; the title's scrim is 320 px wide and darker (0.92 /
  0.8 at 70%) so FORGE holds over the lit pipe run. 01: median 39, p99
  212, corners 14. The store cover is a native 630x500 crop of the key art
  (build_cover_image.py): the auditor over the lit containers, the
  wordmark block top left at title size on a PANEL 80% scrim fading over
  32 px in a 2x2 ordered dither - not the spec's right-flush crop with the
  gallery and the belt: 436 px part them at this scale, and a 500-px cover
  cannot hold both; FORGE and the subject hold at 315x250 (a check image
  beside it). The banner (1280x320, the band through the gallery window,
  the mark at left on the same scrim) and the embed backdrop (1280x720,
  the frame dimmed, the mark top left) are native crops too;
  build_cover_image and build_store_banner left verify_export's lint
  allow-list. Plates (store mode, framed by measurement over a grid of
  camera centres): 08_plate_bay centre (200, 90), 09_plate_ring (160, 195),
  plate_holding (400, 150); art_metrics.py plates: the subject is the
  brightest 40x40 cell in all three, medians 41/36/37, corners 18/25/20,
  p99 165/199/174 - short of 200: frame-0 life (the grow lamps' dim step)
  and no glints cost the highlights the old follow-camera plates had, and
  the ring's manifold sits at the room's left wall, its pool in the
  frame's corner. capture_screenshots no longer shoots plates.

- 2026-09-25 (session 16, cont. 91): round 2 sign-off - three leads (art,
  UI, QA) looked at the final images; all three said "ship after fixes".
  Fixed: the title lockup no longer sits on the pipe run (key_cargo framed
  at (232, 104): the pipes start 480 px in, the subject is in the right
  half, the wordmark over the dark window band; the title scrim is solid at
  the left edge, 0.97 at 35%, 0.86 at 70%, so no in-world sign ghosts under
  the menu). The cover is a new store pose, cover_mara: Mara and the
  auditor face to face under a capture-only warm pool, the CAM 04 still
  beside them, the wordmark on a full-width dark band across the top (the
  auditor-over-the-containers cover had no hook). Banner 1280x280, its mark
  on even rows. Holding: the cells' lights now read - an occupied cell's
  floor L 26-34 (PEN_LIGHT 2.2, cool), the empty cell 15, DV-4's the
  brightest and warmest (WARM_PEN_LIGHT (1.0, 0.70, 0.42) at 2.4; the
  gate's cyan 0.2) - the blue-black paint takes little from a dim light.
  Growth: the manifold's bracket covers its wheels and lamp (frame_rect
  (32, 119, 34, 25)); its pool warmer (1.0, 0.74, 0.46) at 3.4, still the
  plate's brightest cell. The report files on a second ENTER (armed for
  3 s, "ENTER again to SUBMIT - CANNOT REVISE"), takes no key for 350 ms
  after it opens, and names ESC; the final choice takes no key for 350 ms
  after it opens (code-sent actions - the tests - are exempt; RUN_CERT
  waits like a reader). Prompts lead with a verb by the action's kind
  (INSPECT / USE / VIEW / TALK TO / FILE). The caption plate centres the
  mark and the words together. An unfocused locked card: numeral and title
  in full DANGER, its reason DIM, no key hint (only the focused card has
  one). The board says CONNECTIONS in both places; people are named as the
  board names them (MARA VALE, DR. SOFI RASK, ESTER HOLM). CARGO C painted
  at hazard_calm 5 (box 3). Mara's undercut is one band of stubble, not a
  checker. The gallery pane has no mullion between x 304 and 336 (it cut
  the middle watcher in half). Deferred, with reasons: the establishing
  zoom draws the 2-texel cast and signs at 1 screen px (a world-to-viewport
  render change); moving and rebuilding the manifold as a landmark (layout
  and collision); fern variants and the gallery lamp housings (backdrop
  repaint); hold-to-confirm; a captions setting and a split display row;
  the ceremony title's colour; the SHIFT LOG card's empty gutter.

- 2026-09-28 (session 16, cont. 92): polish on the sign-off's deferred
  list. The shift log's own lines have a face: log_face.gd, in the portrait
  slot like the recording's scope - a log sheet on the dark screen, its
  ruled lines written in as the words come (the dialogue feeds it the
  reveal's share), a tick stamped in the done green when the entry is out,
  and the case board's icon for what the entry is about in its corner
  (Main._log_kind_for: the action whose text the line is). No more empty
  gutter on ~20 cards a run. The ceremony: its title in INK, its colour on
  the rule alone and in tokens (the good ending OK, the others DANGER, a
  shift's close and the filed conclusions HEAD - the orange title read as
  a cost), and "ENTER continue" as keycaps once the words are out. The bay's
  gallery lamps: the repaint's brown domes (a bright dot and a red band over
  the amber lens - faces peering over the rail) are cleared back to the
  wall and drawn as steel heads (LAMP_HEAD), the lens the one warm line.
  Cargo ferns: frond_shape grows each from its own seed - a stem arching
  out as it rises, pairs of pinnae on every other row shortening to the
  tip, lit on the lean's side - held within FROND_OVERHANG of its pot. The
  cast at the establishing zoom: hero_lod.gd/.gdshader - the people (every
  AnimatedSprite2D at 0.5 and the player's sprite) share a material the
  room camera turns coarse under zoom 1.5; each 2x2 block of screen pixels
  then shows one texel, the opaque one nearest the block's mean (fewer than
  two opaque: clear), found from FRAGCOORD so a sprite on a quarter pixel
  still lands on the room's grid; zoom 1 cast 100% on the 2-px grid, zoom
  2 unchanged. Signs, icons and screens keep their texels (at the room's
  density "EXIT" is a smear). Shader lessons on the Compatibility renderer:
  a canvas fragment's COLOR comes in already multiplied by the texture at
  UV (take the modulate from the vertex stage), and TEXTURE passed into a
  helper function read wrong (inline the fetches). Still deferred: the
  manifold as a landmark (layout), a captions setting and clearer DISPLAY
  labels.

- 2026-09-28 (session 16, cont. 93): the growth ring's dosing station -
  the relayout the founder approved. The manifold was fused onto the head of
  Bank A's third row (cell (3, 8), a tray and a half wide) and lost among
  the trays at the establishing zoom. The station stands now at the head of
  the aisle against the west wall on tiles (2..3, 10..11), a row clear of
  Bank A and of the lower banks, the riser running down from its foot: a
  dose tank two tiles tall (painted collars, a return gauge on its face, a
  sight glass with the dyed dose a little over half way), a rack on a back
  plate (the header, the bypass tee and flanged spool under the rust
  hand-wheel upstream of the injector with its ochre wheel and sight glass),
  the cold return to a capped offtake with its gauge, and a work lamp -
  the story's parts (check_supply_loop, trace_return_line) all on show.
  Everything is inside its footprint (a tall part over a walkable tile
  would stand in front of the player). Scene: Banks dead-tray tiles (2,2)
  under the station (solid; build_backdrops.dosing_station paints over
  them, room_masks covers the whole footprint), the riser's top tile
  (2, 11) gone, the anchor at (72, 176) east of it, frame_rect (32, 160,
  32, 32), hero_scale 1.5, display name DOSING STATION (the clues' source
  label too). Cell (3, 8) is a tray again: Bank A's third row is five like
  the two above it; the terminal at its head keeps the feed's readout
  (DOSING_TERMINAL). dosing_glow collects the lit texels from the painter
  itself. art_metrics' mats ignore slivers under a tile's area (the strip
  between the wall and the riser). The ring plate is framed on the station
  (centre (160, 180), the auditor at (88, 176) facing it): the subject the
  brightest cell, p99 200, corners 21, median 33; 06: p99 236 (was 195).
  WALK_AUDIT reaches it in 5.3 s from the spawn.

- 2026-09-28 (session 16, cont. 94): the last two deferred items of the
  round 2 sign-off - a captions setting and clearer DISPLAY labels. The
  pause menu (and the title's SETTINGS) has an eighth row, CAPTIONS, ON or
  OFF as chips, just above TEXT SIZE (still the last row); ON sits left like
  every row's default, RIGHT turns them off. SettingsService.captions()
  persists it ("captions", a bool; anything else is ignored), Main applies
  it at boot and on the menu's captions_changed through
  hud.set_captions_enabled(), and the HUD then shows no caption and drops
  the one on screen (the threshold state and the NPC line still carry an
  alarm). The row hint now says what the chosen row is for, after its keys
  (pause_menu ROW_NOTES): DISPLAY "full screen: FILL stretches to the
  edges, CRISP stays sharp", CAMERA, CAPTIONS, TEXT SIZE and each bus have
  one. KeyHintRow gained align_left: the hint is drawn from the rows' label
  column (x 116), so the keys stay still while the words after them change;
  every note fits the 436-px line. Layout: Rows 64-240, RowsHint 242-260,
  the CONTROLS legend 268-322, the footer unmoved at 334.

- 2026-09-28 (session 16, cont. 95): studio review round 3 - five leads
  (art, UI/UX, narrative/puzzle, feel/SFX, QA/release) read-only, a
  producer's ranked list R3-01..R3-10 and a skeptic's check (all ten hold).
  The full list, evidence, fix plans and acceptance criteria are in
  docs/reviews/round3.md - work from it. Order planned: R3-02 (end-of-run
  keys can wipe a run: R/SELECT/1-3 act from the last closing card on, the
  board opens under the final choice, a finished run comes back as
  CONTINUE, Alt+Enter confirms panels), R3-01 (a refused filing is hidden
  under the report; the board prices every pin, not valid evidence; the
  report opens on the right answer), R3-06 part A (Rask's pronouns in
  chapter_2.json, 'Bank C', 'authoriz', ' - ', ch1 title, 'current build';
  keep camera_2314's source label or make EvidenceRegistry._valid_record
  compare source kind/id only - check whether cont. 93's 'Dosing station'
  label rename already trips it), R3-05, R3-09, R3-08, R3-10 (SFX only;
  every assets/audio/*.ogg must stay byte-identical), R3-03, R3-07 (prop
  repaints and luma metrics now; the night lift only with before/after
  pairs for the founder), R3-04 last. Founder decisions pending: R3-06
  part B (story edits) and R3-04 (itch media and copy; an AI cover or not).
  Nothing of R3 is implemented yet.

- 2026-09-29 (session 16, cont. 96): round 3 sprint A, run as nine agents
  (implement + skeptic verify per code item, the founder's ten-agent cap).
  On main, all gates green (suite, RUN_CERT keyboard + pad, WALK_AUDIT 18):
  61c4506 + cd64ddd R3-02 (sign-off keys only on THE RECORD CLOSES card,
  the decision swallows every press and takes 1-4, saves cleared after
  record_ending, briefing logged once, replay inherits the current
  pillars, F11/Alt+Enter before the panels, exact ui_accept, open guards
  on the commit plate and interact, pad pause footer, new game boots into
  shift one); 2dd0f21 R3-01 (report_readiness + _next_step, NOT READY bar
  and compact reasons in ReviewWarning, the report opens with nothing
  chosen, board prices by valid_evidence_count, slot tabs offer only what
  they accept, camera_2314 -> sequence, REPORT FILED titles, store board
  staged truthfully); 44bd7d3 + 9ff983d R3-06 part A (Rask they/them,
  Bank B, authorisation, dashes, CCTV monitor label, "The shift record
  closes.", a words lint in test_content_loader). Verifier minors left:
  case_board keeps a stale refusal line on reopen (fold into R3-05).
  UNMERGED branches, pushed: r3-art (a018156 R3-07 prop repaints + cold
  muster light + luma metrics as WARN, 351c21e R3-03 chapter 1's case
  drawn; report docs/reviews/r3-07-art-report.md; NOTE: after
  build_backdrops run `godot --headless --path . --import` before any
  capture), r3-audio (4562714 SFX re-voiced, sfx_levels.json,
  tools/audio_metrics.py, commit.wav; .ogg MD5s unchanged; wiring list in
  docs/reviews/r3-10-audio-report.md), r3-store (86d9453 + 04bd3dd GIF
  split palette, 91-96% chroma kept, GIF_OK gate). Web DPR check done on
  the founder's machine: DPR 1.25, the 1280x720 embed renders a 1600x900
  canvas (scale 2.5) - R3-04 step 3 confirmed; fix in sprint B. Next:
  merge the three branches into main (regenerate backdrops/belt on
  conflict), re-run every gate, export, butler push; then sprint B
  (R3-05, R3-09, R3-08, R3-10 wiring, web integer stretch, R3-04
  captures); R3-06 part B and the itch page wait for the founder.

- 2026-10-02 (session 17, cont. 97): sprint A merged into main (0545384
  store, 056b51c audio, e29e5dc art; no conflicts), every gate green on the
  merge (suite, RUN_CERT keyboard + pad, WALK_AUDIT 18, art_metrics
  backdrops, audio_metrics), exported, EXPORT_VERIFIED, butler-pushed
  (itch builds 42, still Draft). Then sprint B: f5f2dfe R3-04 web -
  SettingsService.stretch_for(size, display, web): INTEGER for CRISP, for a
  near-whole window, and in a browser from 2x up; apply_stretch() at boot
  on every platform, apply_window_mode() off the web only; an ESC out of
  browser fullscreen puts the setting back to "window". CONFIRMED in the
  built-in browser on the founder's machine (DPR 1.25, 1280x720 viewport):
  the game is a 2x whole-pixel frame letterboxed in the embed (the first
  look showed the old pck from the browser cache - use a fresh origin when
  re-checking). 1bfa38b R3-04 captures: capture_screenshots waits for the
  typewriter (02/04/10 end on the last word) and the report shot has a card
  in focus. The founder approved an AI-painted cover (brief C, Gemini via
  his Chrome, 2026-10-02): one 1024x765 4:3 candidate exists in his Gemini
  chat "Pixel Art Ark Ship Cover"; downloading it waits for his word; then
  tools/build_cover_ai.py (adapt WATERMARK_BOX/size), provenance row,
  itch AI disclosure unchanged (already Yes). In flight: R3-05 (worktree
  forge-r3-b05, branch r3-05) and R3-09 (forge-r3-b09, branch r3-09), each
  implement + verify; a session cut interrupted both mid-way and they were
  resumed on their partial diffs. Next: merge r3-05 + r3-09, gates, then
  sprint B2 = R3-08 + the R3-10 cue wiring (script drafted:
  scratchpad/sprint_b2.js), then the store set (key art re-staged at the
  empty cradle, cover, banner, GIF, screenshots) and the page - the page's
  media/copy still wait for the founder's yes.

- 2026-10-02/03 (session 17, cont. 98): sprint B landed on main and
  shipped - itch builds 43 (Draft), EXPORT_VERIFIED, every gate green
  (suite, AUDIO_METRICS_OK, RUN_CERT keyboard + pad at 23 shots, WALK_AUDIT
  18). R3-05 (9eb5290 + f884de8): the warm pool and the prompt follow
  Main._next_step ("NOT YET — TALK TO MARA VALE FIRST"), a fourth duty line
  "[B] File the report" once filing is open, closed targets add "· B FILE
  THE REPORT" only then, a refused press knocks the bracket and plays
  ui_refuse, the marker and the pulse take UiPalette tokens, the walk
  stride follows get_real_velocity() with the body FLOATING (WALK_AUDIT
  unchanged), the board clears a stale refusal line on reopen. R3-09
  (d3e6d5f + 6a06646): the dialogue box and column are sized from the
  measured text at the current scale (helpers + box_top()), capped with a
  scroll fallback; the HUD plates, chip and duty plate measure at their
  labels' sizes; test_text_fits_panels runs at 1.0/1.25/1.5; the body
  keeps its descender row and no line runs under the ENTER cap. Known gaps
  recorded: the board and the report do not scale; the 12-px bitmap at
  125% is uneven. The r3-05 x r3-09 merge (5f807b9) was resolved by hand in
  hud.gd / hud_canvas.gd (R3-09's structure carrying R3-05's keyed duty
  line and the chip's leading keycap). R3-08 + R3-10 wiring (f987e4a +
  89a9ffb + 2c214e1): commit.wav on every commit via TimeAdvanceCue
  (time_advance.wav and stamp.wav deleted), the klaxon 0.25 s after the
  stamp, a 0.35 s hold before the SHIFT LOG line (a press ends the hold and
  shows the line; UiMotion.settle stops a running pop), _punch without
  overshoot, _flash gone, hero pools tween, the camera lifts from the
  subjects' rects against the box's real top (test_room_camera), the clue
  cue and caption fire when the card slides in, captions sit above the box
  while a line is up, UiMotion.pop no longer scales (test_ui_motion), the
  FILED stamp holds 0.45 s, the chapter card draws in HEAD/INK with
  PROGRESS SAVED after it lifts, RoomLife.set_alert stops the bay's belt,
  and every new cue is wired (test_cue_wiring; sfx_levels.json flags
  true). The verifier's major: the ring was silent at plate commits
  because the plate stands the bracket down - fixed (89a9ffb). Trailer
  measured: the player's screen y moves -4 px across the commit (was
  ~108), the box is absent for 3 frames; GIF_OK 1.52 MB. Harness facts
  for test writers: nothing added from _initialize is inside the tree
  (no _ready, is_inside_tree() false, UiMotion.pop returns null), and a
  SCRIPT ERROR does not fail the suite - read the log. Left for sprint C:
  the FILED hold's input ordering (a triple-tap can dismiss the conclusion
  unseen), the two create_timer beats are not pausable, the FILED stamp
  has never been captured, and the store set re-staged (key art at the
  empty cradle, title art, banner, plates, screenshots, GIF, package).

- 2026-10-03 (session 17, cont. 99): sprint C shipped - itch builds 44
  (Draft), EXPORT_VERIFIED, suite green (certs ran on the sprint's code:
  RUN_CERT keyboard + pad 26 shots incl. the three FILED stamps). af30899:
  the filed conclusion's card waits for report_panel's filed_closed (a fast
  ENTER inside the 0.45 s hold reaches only the report, which swallows
  it; under the stamp the bar reads FILED — TIME ADVANCES), UiMotion.beat
  = create_timer(s, false, false) for the klaxon delay and the FILED hold
  (pause holds them; test_timed_beats is a source lint - the synchronous
  runner cannot tick timers), playtest_run shoots ch*_stamp. efda7ac +
  8ad8266: the store set re-run (13 screenshots, 10_mara_alarm waits for
  the klaxon caption to fade so the CAM 04 still shows; GIF_OK 1.53 MB;
  plates subject OK x3), build_title_art takes a golden label. 89b25c3 -
  an art-direction call: the key art re-staged at the empty cradle read
  weaker than round 2's composition (the auditor small at the bottom
  edge with cut boots, the lamps and the gallery out of frame, the melt
  line a thin red stroke), so capture_golden's key_cargo, the banner band
  and the brightness-order windows went back to round 2's values and the
  set was re-shot as build/golden/r3d (overlaps 99.0-99.1%, 4x4 98.74%,
  key_cargo median 37.3 / p99 175.4 / corners 18.3 WARN, pipe 0.58x).
  Round 3 code is complete: R3-01, 02, 03, 05, 06A, 07 (props + luma
  measure), 08, 09, 10 and R3-04's tools, GIF and web stretch. Still
  open: the AI cover (approved; one 1024x765 candidate in the founder's
  Gemini chat, download awaiting his word, then build_cover_ai.py and a
  provenance row), the itch page's media and copy (R3-04 step 6, his
  yes), R3-06 part B (his yes), the night lift of R3-07 (his yes with
  before/after pairs). R4 candidates: InputGlyphs flips to pad glyphs on
  a drifting connected controller mid-keyboard-run (raise STICK_WAKE or
  require a button); the board and the report do not scale with TEXT
  SIZE; a native larger font cut for 125%; the report_only blocked
  prompt; the report header's choose/back hints during the FILED hold;
  the night lift.

- 2026-10-16 (session 18, cont. 100): sprint D shipped - itch builds 45
  (Draft), every gate green (suite, RUN_CERT keyboard + pad 26 shots,
  WALK_AUDIT 18, EXPORT_VERIFIED). The session runs on the founder's HP
  (LAPTOP-FTMP0P7B) - he follows it from his Asus through the app, so the
  HP must stay on with its lid open (request_keep_awake for long jobs).
  On main: 08de448 a drifting stick no longer flips the key hints (a stick
  wakes the pad set only past 0.75 held 150 ms, InputGlyphs.tick() per
  frame from the device watch; a button wakes at once, a key or click puts
  the keyboard back; triggers never; RUN_CERT now checks the glyphs on
  every frame and prints each pad's axis peaks); c48165b the report's
  header names no keys under the FILED stamp; 17982ce Main._waiting(): an
  action whose forbidding flag is already set ranks closed, never blocked
  (flags are never cleared), so a fitting the lockdown shut reads THE
  SHIFT MOVED PAST THIS · B FILE THE REPORT; f9f7acb the store shots wait
  for the ENTER mark and the briefing's caption; 2fae55c + 8970f78 TEXT
  SIZE reaches the case board and the report (board_canvas.frame /
  report_canvas.layout at the font's own metrics, exactly today's rects at
  1.0, readout MEASURE x s with a 3-row pane cap, lists scroll to the
  focus with up/down marks, the report shows fewer cards at 150%;
  test_text_fits_panels covers every clue, conclusion and worst-case
  warning) - R3-09's known gap is closed. 4e29fd3 the AI cover (b67ed81):
  art_masters/cover_master.png is Gemini's repaint of key_cargo +
  12_room_cargo_whole (brief C, the prompt as sent in
  docs/gemini_briefs.md, downloaded 2026-10-16 on the founder's word),
  tools/build_cover_ai.py patches the sparkle, re-pixelates to 315x250
  (per-cell median, the split 96-colour palette, strays voted out), draws
  it at 2x and sets the game's wordmark on the PANEL scrim; provenance and
  the store doc's disclosure updated; the tool left verify_export's lint
  allowance. The founder also allowed using other AIs (Codex CLI etc.)
  freely - he signs in himself, nothing paid without his yes.
  Decision material, NOT merged: branch r4-night (a9c4ad7 A targeted:
  ROOM_STEEL's dark steps >= 0.045 OKLab L apart, shadow_lift in full
  under the night, Mara's key shaped (energy 0.65, scale 0.3, 8 px low) -
  deck separation 4 apart, Mara +9.5; b93aca3 B fuller: A + night x1.4,
  vignette 0.55, work lights x1.3 - medians 27-29 in 03/06/07, plates'
  subject still brightest; docs/reviews/r4-night-pairs.md, sheets in
  build/night_pairs; recommendation B with PEN_LIGHT back to 2.2 so DV-4's
  cell keeps its lead) and branch r4-story (R3-06 part B, one commit per
  founder item - 1=7146df3, 1b=c05d370, 2=33bfd66, 3=9a9a8bc, 4=ab26751,
  5=7a2f589, 6=4079f0d - each with its test; preview with every before
  and after in docs/reviews/r3-06b-preview.md; test-merged clean with
  main). Both wait for the founder ("chọn A/B/giữ nguyên"; "đồng ý hết"
  or numbers to drop). Verifier minors left: _waiting() looks one level
  deep (latent, no chapter triggers it); at 150% the report shows one
  card with an empty band under it when a warning is up; THE CASE's
  scroll window can start on entries whose slot name is above it.

- 2026-10-16/17 (session 18, cont. 101): night A, the story evaluation and
  the R4 story pass - itch builds 47 (Draft), every gate green (suite,
  RUN_CERT keyboard + pad 26 shots, WALK_AUDIT 18, plates subject OK x3,
  GIF_OK, EXPORT_VERIFIED). The founder chose night A (def371c: dark steel
  respaced, shadow_lift under the night, Mara's key shaped); builds 46.
  He has not read the story and delegated its judgement, asking for many
  perspectives and other models. tools/export_script.py writes the whole
  text in play order (docs/script/project_forge_script.md, answer key
  last). Readers: Gemini (free) and ChatGPT (free, a BLIND solve: shifts 1
  and 2 right at 9/10, shift 3 WRONG at 7/10) - docs/reviews/external/ -
  and five Claude lenses (mystery editor, narrative designer, prose editor,
  first-time player, consistency/sensitivity); the synthesis is
  docs/reviews/r4-story-eval.md (story ~7-8, play ~5-6; shift 3 unfair;
  all seven R3-06B edits KEEP with tweaks; a ranked pass P1-P8). Merged as
  2b7e5c3 (branch r4-story-pass): R3-06B with the readers' tweaks, P1 shift
  3's false conclusions rewritten so lines every filer reads refute them
  (placard footer ORIG-ACC VG-0009, "VG series closed", the action-0
  ration read no longer answers), P2 reports reordered (true is 2nd, 1st,
  3rd and never the longest), P3 decoys (shift 1's Ilyan conclusion,
  shift 2's "failed food stock", Rask's alarm no longer announces the aha),
  P4 endings true on every path, P5 the prose editor's cuts, P8 "nine
  days" paid off, C0-ASH tied to Command in so many words, eight badges for
  eight lockers. The fairness table and every edit before/after:
  docs/reviews/r4-story-pass.md; tests/test_story_fair_play.gd pins each
  refuting quote to the chain every filer reads. Gate: two fresh blind
  solvers (no answer key) filed the true conclusion in all three shifts
  at 8-9/10; QA held. P6 (side scenes as a visible choice) and P7 (sign-off
  names the first broken shift; the board counts a card only in its
  authored slot) are not done. CLOUD: the founder installed the Claude
  GitHub App ("All repositories"); routines now run on the repo
  (RemoteTrigger create with run_once_at, env_01Bd8LqpqEm8CV4gHnNzqR5V,
  model claude-opus-5-5; ALWAYS follow with update
  {"clear_mcp_connections": true} - create attaches every claude.ai
  connector of his, Gmail/PayPal/Stripe included). The Agent tool's
  "remote" isolation falls back to a local worktree here. First cloud
  run: docs/store/feedback-outreach.md (merged fb343ad; PR #4, opened by
  the routine, closed as merged) - where and how to ask humans (intfiction
  .org beta testing first; QUT games club; a QUT lecturer; itch Get
  Feedback; r/playmygame; optional ~US$50 paid review), ready-to-paste
  drafts and a 6-question form. Nothing posted: posting uses his accounts
  and waits for his word.

- 2026-10-17 (session 18, cont. 102): P6 and P7, built in the CLOUD (a
  one-off routine: Godot 4.7.1 Linux downloaded in the container, the
  headless suite run there, branch claude/r4-p6-p7, 12 minutes) and gated
  here: suite, RUN_CERT keyboard + pad 26 shots, WALK_AUDIT 18,
  EXPORT_VERIFIED; itch builds 48 (Draft). a2ec202 P6: both side scenes of
  each shift open together only after the chain's last step
  (audit_recovered / bay_opened / holm_questioned), and every time rule
  ends "Before you file, there is room for one thing nobody asked you to
  do." (shifts 1-2's rule shortened to "Moving, reading and arranging
  evidence are free; a bracketed COMMIT — TIME ADVANCES moves the shift."
  so the briefing keeps its box); tests/test_side_scene_choice.gd walks
  every order of play. 6af1029 P7a: after the run the sign-off adds "The
  first that did not hold: SHIFT N." when fewer held than were filed
  (tests/test_closing_line.gd; itch-page.md's Honest notes say so).
  ffac601 P7b: the board counts a card only in a slot its clue's authored
  `slots` names (EvidenceRegistry.slots_for reads the definition, never
  the saved record); tests/test_board_slot_rule.gd proves every report is
  fillable at its minimum; RUN_CERT's _fill_board follows the rule. A
  second external blind solve through ChatGPT was attempted and is NOT
  recorded: its personalised chat answered from memory of the earlier
  chat (quoting the replaced conclusions), and the unpersonalised
  temporary chat would not take the file. The gate that stands is the
  two fresh Claude blind solvers (cont. 101). Open for the founder: the
  itch page's media and copy ("thay trang itch"), the human testers
  (docs/store/feedback-outreach.md; intfiction.org first - an account
  needs a week or two of activity before it can open a topic), Public.

- 2026-10-17 (session 18, cont. 103): ROUND 4. A cloud routine ran a
  five-lens studio review of builds 48 (first ten minutes, continuity,
  blind fairness, code and tests, store honesty) with a skeptic per
  P0/P1: docs/reviews/round4.md (P0 1, P1 2, P2 22, P3 14; a lens solved
  all three shifts blind). The P0 was honesty: the store page and the
  outreach drafts said "writing, code, music and sound are mine", while
  every content commit and nearly every code commit carries the Claude
  co-author line. 36693f0 fixes it everywhere it is said: itch-page.md
  (a "How it was made" paragraph and an AI disclosure in three parts -
  text and code written with Claude, images by Gemini, everything else
  made by the repo's scripts; tick graphics, text and code on itch's
  form), feedback-outreach.md (all drafts, the lecturer email - which
  now says it plainly, a QUT reader must not find out after), and the
  in-game credits (MADE_FOR / ASSISTED, measured in Forge Pixel 12 px:
  one line and two). Same commit: the hook leads the page, tagline 117
  chars, status In development, content notes, provenance.csv lists all
  70 shipped files (22 added, time_advance.wav dropped). eb8bcb2 R4-13:
  the settings answer a click (_input ahead of the GUI; left click
  chooses a row and sets it on its track, right click goes back). A
  second cloud routine built groups 2-7 on claude/round4-sprint (merged
  here): 8ac04a4 the filing no longer queues the lockdown's NPC line
  (REPORT FILED -> END OF SHIFT); b9265fe the board tells the truth (a
  pin in a slot its clue does not name shows DOES NOT ANSWER THIS and
  ticks, ACTOR takes no Person, holm_taxonomy also MECHANISM,
  dosing_bypass also DESIGN, the board opens on the last card's slot or
  FILE); 6fb4781 teach the one rule (a HOW THE SHIFT RUNS page with the
  shift's real budget and the board key; a free SealLamp read in Bay C,
  so WALK_AUDIT now counts 19 anchors; L shift log for side-scene
  finds; ONE OF TWO on side-scene chips); 37af502 shift 3 text (the
  handler is MV-06, all three conclusions ask the same four slots, the
  OH-0092 hours line on the chain; a fresh blind solver filed all three
  shifts right); 1997bc0 saves (the board saves on close, a save naming
  an unknown clue falls back to the chapter start, no CONTINUE for a
  save with nothing done); 78189df harness (run_tests fails on any
  unexpected engine error through OS.add_logger, Bay C's empty tile
  cell erased, the loader refuses a flag nothing sets, tools/* out of
  the Windows pck). Gates here: suite, RUN_CERT keyboard and pad (26
  shots), WALK_AUDIT 19, captures, EXPORT_VERIFIED; music byte-identical;
  itch builds 50 (Draft). Left from round 4: group 8 (R4-29..R4-33,
  R4-35). For the founder: the itch page itself still shows the old copy
  and the old disclosure - updating it is his "thay trang itch"; no
  outreach post goes out before that.

- 2026-10-17 (session 18, cont. 104): THE ITCH DRAFT PAGE IS UPDATED (the
  founder's yes): tagline, the new description (docs/store/itch-page.md),
  the AI cover, the gameplay GIF + five screenshots in order, the AI
  disclosure ticked Graphics + Text + Code, and the theme's banner and
  embed backdrop (the backdrop is now unlettered - fb7d4d1, tools/
  build_store_banner.py - because banner and backdrop stack and the mark
  showed twice). itch offers only "Released" as a status here. The
  Secret URL is on the page's DRAFT button; the founder copies it himself
  (the browser tool blocks reading it). A six-question feedback form
  (Google Forms, from feedback-outreach.md (e)) is built in the founder's
  Drive as an UNPUBLISHED draft: "Project Forge playtest feedback",
  docs.google.com/forms/d/1tu3E9HzsyDiazrAYoxLy1SVtr39EnUagfjddOfNO3Bw/edit.
  FREE MODELS: OpenCode (installed by the founder) runs free zen models
  with no login - opencode-cli.exe under AppData/Local/Programs/
  @opencodedesktop/resources, `run --standalone -m opencode/<model>
  --agent plan` (read-only). DeepSeek and Mimo blind-solved all three
  shifts right; GLM scored the writing 8/10 with twelve line edits;
  DeepSeek and big-pickle reviewed the code; a vision model looked at the
  screenshots (docs/reviews/external/2026-10-17-free-models.md, triage
  there). A third cloud routine built the triage plus round 4's group 8
  on claude/polish-sprint (merged, 11b40df): tension-bed tween killed,
  ReportService.restore joins the R4-21 fallback, a refused filing is
  withdrawn, F3 under pause, transcript capped on restore; HUD "[ ] File
  the report - not yet"; side-scene prompts; "Dr Sofi Rask", "Cell 7";
  shift 2 dated; R4-35 a third shift 2 conclusion (rask_sabotage,
  refuted by the unbroken collar paint and the tag stock, pinned in
  test_story_fair_play); GLM's edits; glosses for sublot, ORIG-ACC and
  retention class; RESIDUE on the chain; the full rules page in shift 1
  only; the lamp read states the contradiction; capture_screenshots also
  writes build/screenshots/extra/x1_shift_rules and x2_seal_lamp. Its
  blind solver filed all three right (9/9/9). Gates here: suite, RUN_CERT
  keyboard and pad, WALK_AUDIT 19, captures 14, EXPORT_VERIFIED, music
  byte-identical; itch builds 51 (Draft). Next is people: the founder
  plays it himself first (Public waits for that), then intfiction.org
  (his account), r/playmygame, the QUT club - drafts in
  feedback-outreach.md; he sends them, with the form published.

- 2026-10-18 (session 18, cont. 105): DELEGATE FIRST is now the working
  rule (the founder's words, 18/10): reviews, grading and small edits go to
  free OpenCode models, peer cross-reviews to Codex CLI, long builds to
  cloud routines; Claude directs, triages, gates and ships. Recorded in the
  fable-orchestrator skill (updated package C:\Users\minhn\fable-skills\
  fable-orchestrator.zip, for the founder to upload) and in memory. ROUND 5
  (docs/reviews/external/2026-10-18-round5.md): four free models - a
  vision "first-time player" read (unreliable, nothing taken), DeepSeek on
  pacing (three lines taken: the seal commit stops repeating its card,
  shift 2's offtake says the ring cleans Command's water, Ruin ends on "the
  weapon and the lungs"), Mimo on the store page (copy tightened and
  uploaded to the itch draft; tools/itch_description_html.py makes the
  HTML), GLM on web performance (seven items, implemented by OpenCode
  DeepSeek on oc/r5-perf: steady light map drawn once and re-armed with
  UPDATE_ONCE, redraws only on change in room life, glints, NPC names,
  target marker, hero LOD). Review caught a nonexistent
  SubViewport.request_update() in that pass; tests/test_light_map_steady.gd
  pins the steady path. Codex (gpt-5.6, read-only) cross-reviewed two days
  of scripts: the steady camera's alarm still throbbed - fixed (e9f97ea).
  Gemini CLI and Codex CLI are installed (npm global); Codex was already
  signed in, Gemini needs the founder's Google sign-in once. Gates: suite,
  RUN_CERT keyboard and pad, WALK_AUDIT 19, captures 14, EXPORT_VERIFIED,
  music byte-identical; itch builds 53 (Draft).

- 2026-10-18 (session 18, cont. 106): Gemini CLI now works through a free
  AI Studio key the founder set himself (GEMINI_API_KEY; ~/.gemini
  settings use gemini-api-key; Google sign-in is refused for personal
  accounts). ROUND 6 (docs/reviews/external/2026-10-18-round6.md): Codex
  on the story found two real problems - round 5's cut left the seal's
  "after the cradle emptied" ungrounded (sentence restored) and Ruin's
  "lungs / stored air" paid off nothing (planted: shift 2's tray walk, on
  the chain, now notes the deck's air return draws off the canopy; Ruin
  names it). Gemini on 13 screenshots: two UI items taken and built by
  Codex in a worktree (e1bec6c): the HOW THE SHIFT RUNS page as a card
  (the free work in FREE ink, COMMIT in COST ink, words as authored) and a
  fade at the shift log's clipped edges; review here fixed Codex's
  reading-order bug (doubled text) and a stale label `text`, and
  test_main_boot pins the parsed text. WCAG check: every UiPalette text
  token is AA on the panel except FAINT (2.9:1, only the disabled "ENTER
  locked"). TRAILER (7553695, a7380fb): tools/capture_trailer_video.gd
  (Codex; board stage fixed here) records seven live shots with Movie
  Maker (--write-movie ... --fixed-fps 30) and writes shots.json;
  tools/build_trailer_video.py cuts build/store/project-forge-trailer-
  1280x720.mp4 (26.8 s, real footage, captions in Forge Pixel, the finale
  score). Cut per a Gemini video review (round 7). Gemini's game-feel read
  of raw footage was mostly capture artifacts (each shot's room fade from
  black). PERFORMANCE: tools/perf_probe.gd (native window, vsync off, 600
  frames per room, moving camera): ~2.0 / 1.4 / 1.25 ms average per frame
  in shifts 1/2/3 (500-800 fps uncapped) - large headroom for the web
  build; the round 5 pass gained ~10-15% in shifts 2-3, nothing in shift
  1 (before: 2.0 / 1.6 / 1.35 ms). The hidden browser pane's 26 fps was
  throttling. Builds 54 (Draft). docs/store/outreach-checklist-vi.md is
  the founder's step list for human testers.

- 2026-10-18 (session 18, cont. 107): THE ROOM AMBIENCE IS GONE. The
  founder's first real play-test: the constant hiss in the background was
  far too loud - it was the three room beds (cargo/growth/holding_ambience
  .ogg, noise-like, spectral flatness 0.65-0.74) on the Ambience bus. Removed
  entirely, on claude/remove-ambience: the CargoAmbience player and every
  path that loaded, swapped or looped it (main.gd); "ambience_audio" and the
  room-sound "ambience_caption" from the chapters, and "cargo_ambience" from
  the caption table (cue and alarm captions stay; the chapter change now
  clears the last cue caption instead of showing the room's); the AMBIENCE
  volume row (SettingsService.BUSES, pause_menu ROW_NOTES - seven rows now),
  an old settings file's Ambience volume is simply not read; the Ambience bus
  (default_bus_layout.tres keeps Master, Music, SFX); the three .ogg files,
  their .import files and provenance rows; the bed generation in
  generate_prototype_audio.py (it burns cargo_ambience's three draws so the
  tension-bed record keeps its realisation); verify_export no longer lists
  them; the script export drops its "Room sound" lines (docs/script
  regenerated). tests/test_no_ambience.gd pins it: no player in main or a
  room on an Ambience bus, no chapter with ambience_audio or a room caption,
  no Ambience bus or row, an old settings file loads. Music, tension beds and
  SFX are byte-identical (md5). Gates still owed by the integrator: RUN_CERT
  keyboard and pad, WALK_AUDIT, captures, a fresh export and verify_export.
- 2026-10-18 (session 18, cont. 108): VIETNAMESE, on claude/vi (scheduled
  routine; not merged, no PR). localization/content/vi/ (all five files, the
  same keys as en/) and every msgstr of ui.vi.po, machine-made (AI) in the
  glossary's terms and voice. Fit: 8 lines shortened (card titles, the
  shift-two closing card, the locked note); TESTS PASSED with vi at
  100/125/150%; check_translations vi: 0 hard misses. A fresh copy-editor
  agent's 15 corrections to shift one and the endings are applied (carried
  to the same wording in shifts two and three). tools/export_script.py
  --locale vi writes docs/script/project_forge_script.vi.md from the
  overlay; a fresh agent reading only it, cut before the final question,
  filed all three shifts true (2 / 1 / 3, each with high confidence).
  Credits: a new tr() line, "This translation is machine-made (AI).",
  shown only in a translated build (test_credits_fit measures it above the
  engine heading). test_content_overlay and test_ui_strings now use es as
  the untranslated language. Owed: the founder's review in play.
- 2026-10-18 (session 18, cont. 109): SPANISH (es) AND BRAZILIAN PORTUGUESE
  (pt_BR), on claude/es-pt (scheduled routine; not merged, no PR).
  docs/i18n/glossary-es.md and glossary-pt_BR.md (the Vietnamese
  glossary's structure; Rask by name or verb-carried subject, no "elle" /
  "elu"); localization/content/es/ and content/pt_BR/ (all five files, the
  same keys as en/) and every msgstr of ui.es.po and ui.pt_BR.po, machine-
  made (AI); project.godot lists both. Fit: es 12 lines shortened (the
  three closing cards, shift one's conclusion copy, one card title, the
  shift-two question), pt_BR 2 (two shift-two card titles); TESTS PASSED
  with both at 100/125/150%; check_translations: 0 hard misses each. A
  fresh copy-editor agent per language: es 14 of 15 corrections applied,
  pt_BR 15 plus 3 runners-up (incl. "processo" -> ficha/arquivo/caso),
  carried to shifts two and three. export_script.py has es and pt_BR words;
  docs/script/project_forge_script.es.md and .pt_BR.md; a fresh agent per
  language, reading only its script cut before the final question, filed
  all three shifts true (2 / 1 / 3, high confidence) - no re-run needed.
  test_content_overlay and test_ui_strings use ja as the untranslated
  language. Owed: native review in play.
- 2026-10-18 (session 18, cont. 110): FRENCH AND GERMAN, on claude/fr-de
  (scheduled routine; not merged, no PR). docs/i18n/glossary-fr.md and
  glossary-de.md (vi's structure; quart / Schicht, tableau d'enquête /
  Falltafel, VALIDER / FESTLEGEN; Rask named, never iel / er / sie);
  localization/content/fr/ and de/ (all five files, the same keys as en/)
  and every msgstr of ui.fr.po and ui.de.po, machine-made (AI), the
  credits' line translated. Fit: fr 15 lines shortened (two card titles
  and labels, shift one's and two's closing cards, the next-assignment
  line, shift two's question, the locked note, the redirect consequence);
  de 8 (three card titles and labels, shift three's conclusion card).
  TESTS PASSED with vi, fr and de at 100/125/150%; check_translations fr
  and de: 0 hard misses. A fresh copy-editor agent per language read shift
  one and the endings: its corrections are applied and carried to shifts
  two and three (fr: 'salle' not 'pièce' for a room, the price of Ilyan's
  silence; de: Mara's claim in Konjunktiv, 'Anlage' not 'Beleg', no
  gendered culprit). export_script.py --locale fr / de write
  docs/script/project_forge_script.fr.md and .de.md; a fresh agent per
  language reading only its script cut before the final question filed
  all three shifts true (2 / 1 / 3, high confidence each). Glyphs: none
  missing. Owed: native readers' review in play.
- 2026-10-18 (session 18, cont. 111): RUSSIAN, on claude/ru (scheduled
  routine; not merged, no PR). docs/i18n/glossary-ru.md (the Vietnamese
  glossary's structure; duty-log voice; names in Latin script, indeclinable;
  Rask never gets gendered agreement - present tense, nouns, passive);
  localization/content/ru/ (all five files, the same keys as en/) and every
  msgstr of ui.ru.po (Plural-Forms for ru, kept by extract_ui_strings'
  PLURAL_FORMS), machine-made (AI). Fit: 9 values shortened (shift one's
  filed copy, two closing bodies, the continue line, one consequence);
  TESTS PASSED with ru at 100/125/150%; check_translations ru: 0 hard
  misses. A fresh copy-editor agent's corrections to shift one and the
  endings are applied (one rejected: the ruin card's «обе» is right).
  export_script.py --locale ru writes docs/script/project_forge_script.ru.md;
  a fresh agent reading only it, cut before the final question, filed all
  three shifts true (2 / 1 / 3, high confidence). Credits: "Русский перевод
  выполнен машиной (ИИ)." Forge Pixel carried every glyph used. Owed: a
  native reader's review in play.
- 2026-10-18 (session 18, cont. 112): SIX LANGUAGES MERGED, BUILD 57.
  Earlier the same day (0f5d7a7): the Vietnamese check's three finds - the
  HUD's stale English room caption (hud.tscn CaptionLabel now empty,
  test_no_ambience._test_no_stale_room_caption), the speakers left English
  (extract_ui_strings.collect_speakers puts every content "speaker" in
  ui.pot) and a gap after Ễ/Ẫ (a stacked tone's advance follows the letter,
  test_font_coverage._test_stacked_tones_keep_the_letter_width). Then:
  Forge Pixel draws the Russian alphabet (72eae77; А-я, Ё ё, №; the letters
  shared with Latin are the Latin drawings; 499 glyphs, line unchanged).
  capture_screenshots takes `-- --lang=<code>` (d88186d) into
  build/screenshots/lang/<code>/. claude/es-pt, claude/fr-de and claude/ru
  (three parallel cloud routines, cont. 109-111) merged into main; conflicts
  kept both sides, project.godot's list regenerated by extract_ui_strings.
  The captures found what test_text_fits_panels never measured - words the
  game draws itself: the pause menu's row note ran off the right edge (es,
  pt_BR, de, ru) and AUDIO LOG lost its tail under the scope (es, pt_BR,
  de). New test_drawn_words_fit (the note, chips, legend, footer, REC and
  AUDIO LOG, every offered language); the strings shortened. A free-model
  fairness pass over the fairness table's keys (OpenCode: GLM for pt_BR and
  fr; DeepSeek, Mimo and Big Pickle for es, de and ru ran out of time before
  a verdict) found one real fault: pt_BR's "strip order" read as a start-up
  order ("ordem de arranque" -> "ordem de remocao", 636c065); fr clean.
  Gates on 47b185f+: TESTS PASSED; check_translations 0 hard misses for vi,
  es, pt_BR, fr, de, ru (story 285/290 each, the rest codes and names;
  interface 219/219); RUN_CERT keyboard and pad; WALK_AUDIT 19; 14 store
  shots; EXPORT_VERIFIED; the six reference music files byte-identical.
  Build 57 pushed to the itch Draft (html, then windows). Chinese and
  Japanese wait on one download the founder must approve: Fusion Pixel
  12px (TakWolf, SIL OFL 1.1, no Reserved Font Name). The code is ready on
  the local branch cjk-font (scripts/app/font_fallbacks.gd - both cut faces
  always Forge Pixel's fallbacks, the chosen language's first;
  tools/subset_cjk_font.py - each face cut to the characters its overlay,
  ui.<code>.po and the picker print; tests/test_cjk_coverage.gd). Gemini's
  free tier is 20 requests a day per model; the free OpenCode vision model
  invented seven glyph faults on the Cyrillic specimen, all false at 2x.
- 2026-10-18 (session 18, cont. 113): VIETNAMESE POLISH, on claude/vi-polish
  (scheduled routine; not merged, no PR). Every vi story line and msgstr
  re-read against the English for a player who reads no English: Bank A/B ->
  Luống A/B, CCTV -> camera giám sát, Dr -> Tiến sĩ, "tàu ark" -> con tàu di
  cư (export_script header), field -> ô, cradle -> giá đỡ, rack -> giá hàng
  (never "xuất giá"), cold line -> tuyến lạnh, Command chain -> các cấp Bộ
  Chỉ huy, tolerance -> mức cho phép, flagged -> bị đánh dấu; calques and
  English word order rewritten; glossary-vi.md records each settled term.
  One player-visible literal outside the catalogue - the credits' Fusion
  Pixel heading - now goes through translate() (translated in all six .po).
  A fresh Vietnamese-only reader's complaints applied; a fresh blind solver
  on the cut vi script filed 2 / 1 / 3, high confidence. TESTS PASSED;
  check_translations vi 0 hard misses. Owed: the founder's read in play.
- 2026-10-18 (session 18, cont. 114): SIMPLIFIED CHINESE (zh_CN), on
  claude/zh-cn (scheduled routine; not merged, no PR).
  docs/i18n/glossary-zh_CN.md (ru/vi structure; duty-log voice, 你; names
  and codes Latin; full-width punctuation, U+2015 dash; Rask never 他 / 她 -
  name repeated or zero subject); localization/content/zh_CN/ (all five
  files, the same keys as en/) and every msgstr of ui.zh_CN.po (Plural-Forms
  nplurals=1 via extract_ui_strings' PLURAL_FORMS), machine-made (AI); the
  credits' line "简体中文译文由机器（AI）翻译。". Commit tags use " - " (the
  dialogue panel cuts there too); check_translations now accepts it. Three
  words swapped for ones the GB 2312 level-1 cut draws (琥珀, 半胱, 匍匐;
  渲 in the credits). Fit: no line shortened; TESTS PASSED with zh_CN at
  100/125/150% (test_cjk_coverage bites: a stray 琥 fails it);
  check_translations zh_CN 0 hard misses. A fresh copy-editor agent's 15
  corrections plus 5 runners-up applied and carried (转运记录行, 超控,
  重新签发, …事故仍未结案). export_script --locale zh_CN; a fresh blind
  solver filed all three shifts true (2 / 1 / 3). Owed: a native reader's
- 2026-10-18 (session 18, cont. 115): JAPANESE (ja), on claude/ja
  (scheduled routine; not merged, no PR). docs/i18n/glossary-ja.md (the
  Russian and Vietnamese glossaries' structure; plain-form duty-log voice;
  names in Latin script with particles set solid; 、。「」 and two U+2015
  for a dash, never U+2014; first-level kanji only; Rask never 彼 / 彼女 -
  subject dropped, name repeated, or a noun carries the person);
  localization/content/ja/ (all five files, the same keys as en/) and every
  msgstr of ui.ja.po (Plural-Forms nplurals=1, kept by extract_ui_strings'
  PLURAL_FORMS), machine-made (AI); credits: この日本語訳は機械翻訳（AI）で
  す。 Code: check_translations' time pattern is bounded by ASCII, not \b
  (which reported every "23:10から" as a dropped time), and a " ―― "
  confirmation needs no " — "; dialogue_panel's commit tab also stops at
  " ―― "; test_content_overlay / test_ui_strings use ko as the untranslated
  language. Fit: 13 values shortened (shift one's filed card, the three
  continue lines, shift two's question, three final-choice consequences,
  the closing bodies); TESTS PASSED with ja at 100/125/150% (incl.
  test_cjk_coverage: every character in the cut Fusion Pixel face);
  check_translations ja: 0 hard misses (285/290, interface 219/219). A
  fresh copy-editor agent's corrections to shift one and the endings applied
  and carried (了承 -> 留意, 再認証 -> 証明書を再発行, "the chain" always
  司令部系統; one rejected). export_script.py --locale ja writes
  docs/script/project_forge_script.ja.md; a fresh agent reading only it, cut
  before the final question, filed all three shifts true (2 / 1 / 3, high
  confidence). The ja face is still the --common cut; re-cut it to the
  translation (subset_cjk_font.py) before release. Owed: a native reader's
  review in play.
- 2026-10-19 (session 18, cont. 116): NINE LANGUAGES, BUILD 58. The founder
  approved the Fusion Pixel download and the itch languages note, and asked
  for Vietnamese good enough to send to friends who read no English by
  morning. Chinese and Japanese: Fusion Pixel 12px (OFL, TakWolf) cut by
  tools/subset_cjk_font.py, first to the everyday characters for the
  translators (--common), then to what the translations print (zh_CN 881
  characters, 112 KB; ja 782, 98 KB); its line set just under Forge Pixel's
  at 12/15/18 px (ascent 860, descent 240) - the first cut at 900/300 grew
  every line at 125-150% in every language, since a font's fallbacks count
  in Font.get_height. The credits carry its OFL notice (both presets
  export assets/fonts/licenses/*; verify_export now checks raw .txt as
  files). Three overnight routines: claude/vi-polish (cont. 113: no English
  left for a Vietnamese reader - Luong A/B, camera giam sat, con tau di cu,
  gia do...; a no-English reader's fixes; blind solve 2/1/3),
  claude/zh-cn (cont. 114) and claude/ja (cont. 115), merged by hand
  (check_translations takes ' - ' and ' ―― ' tab cuts; both plural
  rules). The Chinese capture showed the shift log's headings as boxes:
  forge_pixel_wide.tres, a FontVariation, does not lend its base's
  fallbacks, and the resource cache holds only weak references, so a
  variation configured at boot was freed and reloaded bare -
  FontFallbacks now gives the variation the fallbacks and holds every font
  it configures (test_cjk_coverage covers both). playtest_run takes
  `-- --lang=<code>`: RUN_CERT PASSED in all nine (vi also on a pad).
  The itch page now lists the nine languages, says the translations are
  machine-made, and that Chinese and Japanese are set in Fusion Pixel Font
  (the how-it-was-made note had said the font was all the project's own).
  docs/store/gui-ban-be-vi.md: the founder's Vietnamese kit for sending the
  game to friends (secret link, message, keys, five questions). Gates:
  TESTS PASSED; check_translations 0 hard misses x8 (interface 220/220);
  RUN_CERT keyboard + pad; WALK_AUDIT 19; 14 store shots; EXPORT_VERIFIED
  (17 paths); music byte-identical; the web export run locally in the
  browser pane: the picker shows all nine, Vietnamese reaches the title
  and the briefing. Build 58 pushed to the itch Draft.
- 2026-10-19 (session 18, cont. 117, Fable 5.1): FINAL CHECK, BUILD 59.
  The founder asked for a last pass that used tools and models outside
  Anthropic's. Done: (1) the live itch build 58 driven in the founder's
  Chrome as the owner - picker, a click on a picker row chooses it (as
  designed), the pause menu's LANGUAGE row switched to Tiếng Việt and the
  menu re-rendered at once, the choice survived a page reload (user:// in
  IndexedDB); quick key taps through CDP do not move the auditor, so the
  save-after-commit was not exercised in the browser (RUN_CERT covers it in
  the engine). (2) The exported Windows exe launched with --log-file and
  stayed up 14 s with an empty log. (3) Non-Anthropic readers on the
  exported scripts via OpenCode: two DeepSeek replicas as Vietnamese readers
  who know no English, DeepSeek as a mainland Chinese editor and as a
  Japanese editor, GLM (quit after one grep). Every flag read against the
  English first: 20 of 47 accepted, three of them real meaning faults -
  vi return_tap "mà vòng này không có rút ra" (read as "does not pull
  out"), vi shifts 2-3 rule "chỉ XÁC NHẬN mới tốn 7 lượt" (read as each
  commit costing all seven; now "trừ vào"), zh question_holm "有的是一个计数"
  (the idiom "has plenty of"; now "得到的是"). The rest clarity: the Mara
  label "đưa BIO-6 ra bằng con dấu", the true shift-two label "việc nó thất
  bại về năng suất chính là thiết kế đang đạt đủ…", "Trên thẻ các hạng phê
  duyệt", "0,4 phần triệu … 0,2 phần triệu", the rule card "Đi lại, đọc và
  mở bảng chứng cứ" (and ui.vi.po's coloured span with it); zh/ja light
  edits; the CJK faces re-cut (same counts); scripts re-exported.
  docs/reviews/external/2026-10-19-final-check.md keeps the per-model
  counts, the rule ~/.claude/CLAUDE.md now asks for. Gates: TESTS PASSED;
  check_translations 0 hard misses (vi, zh_CN, ja); RUN_CERT en, pad, vi;
  WALK_AUDIT 19; 14 shots; EXPORT_VERIFIED; music byte-identical. Build 59
  pushed to the itch Draft (html, then windows). The web search for Godot
  4.7 web-export regressions found nothing new (the SharedArrayBuffer
  setting on itch, already on since build 1).
- 2026-10-21 (session 18, cont. 118): NO TENSION BED, BUILD 60. The
  founder's last play (build 59, web): "still a chugging sound in the
  background after talking to Mara". What broke: the third commit trips
  alarm_state, and Main ducked the score to -60 dB and looped
  tension_low.ogg (a 55 Hz tone and rumble beating 1.35 times a second;
  tension_high.ogg, 1.9 times, after the lockdown) to the end of the shift -
  the same kind of background drone he had the ambience beds removed for
  (cont. 107). Fix: an escalation is its klaxon alone; the score plays on at
  full voice; _sync_tension_bed now only applies the room's alert and makes
  sure the bed is silent (boot, new shift, restore, live threshold), and
  play_threshold_audio no longer fades a bed in. The two OGGs stay in the
  repo byte-identical, unplayed (provenance notes it). Tripwire: the music,
  tension and polish tests now assert no bed plays and the score is not
  ducked under an alarm, through a restore into a lockdown too (they failed
  first, 8 assertions, before the fix). Earlier detection: the founder's
  ambience complaint (cont. 107) named "background" sound; every looping
  bed should have been audited then, not only the ambience players.
- 2026-10-21 (session 18, cont. 119): A BUG HUNT, BUILD 61. The founder,
  after the tension-bed miss: "it feels like there will always be bugs".
  Four parallel hunters (subagents, read-only, each in one area, every
  finding with a probe that reproduces it) - saves/resume, input/flow,
  audio/visual states, endings/replay - then every finding reproduced here
  before a change, a test first for each. Fixed:
  - finale and ON FILE cards in the language chosen mid-run (ae8bb8c);
  - a replay keeps each earlier shift's newest filing (3222030);
  - input (c66db1f): title and dialogue Controls stopped the mouse (a click
    on BEGIN did nothing); one click on the first-launch picker chose the
    row under the pointer (now select, then click again or ENTER); ESC on
    the title opens SETTINGS; ESC on a typing line or a stepping-in card
    shows it whole instead of skipping it (a commit plate still backs out
    at once); E under a chapter card no longer pages the briefing away;
    keypad ENTER; captions follow a language change; the board-ready chime
    once a shift;
  - saves (1b64247): an emptied checkpoint stopped every later save (the
    writer refused to overwrite what it could not back up); a commit's log
    line and free reads now reach disk at once; pins save as placed.
  Not fixed, low risk for a first 40-minute play (recorded for later): the
  board, report and final choice take keys only (no mouse); a digit on the
  title starts a replay without the erase prompt; closing during the
  REPORT FILED card or the ending loses those cards; the pad's sign-off
  names a title no pad button reaches; the shift log keeps the language it
  was written in; music cuts hard between scores and stops under the
  pause; the scores themselves carry a low 55 Hz drone and pulse (the
  founder's taste to judge - unchanged, byte-identical). The friends' kit
  now says to switch off a Vietnamese IME (Telex swallows W, S, D, E).
  Earlier detection: the suite handed events straight to Main, so GUI
  controls that eat clicks were invisible to it; test_input_reaches_the_game
  now checks no Control on the title or the dialogue stops the mouse.
- 2026-10-26 (session 18, cont. 120): FIRST DELEGATED FIX (Foreman pilot,
  ~/.claude/CLAUDE.md section 11). The founder: from now on let other tools
  and models write the code to save Claude tokens. Claude wrote the test
  first (test_music_under_pause: red on the unchanged code, and red on a
  deliberately wrong fix that made Main itself ALWAYS), then handed the fix
  to DeepSeek V4.1 Flash Free through the OpenCode CLI (build agent; shell,
  web and outside-folder access denied in a worktree opencode.json). It
  added `process_mode = 3` to MusicBed in 38 s. Graded: only main.tscn
  changed, test files' hashes unchanged, TESTS PASSED, RUN_CERT PASSED
  (windowed; headless cannot draw the FILED stamp). The score now plays on
  under the pause menu, so the MUSIC row is heard while it is set; Main and
  the cues still stop. Not shipped: itch is still build 61. Noticed, not
  changed: the pause menu's MUSIC row still describes "the tension under an
  alarm", which no longer plays (since build 61).
- 2026-10-26 (session 18, cont. 121): THE MOUSE, AND THE LAST TITLE TRAPS -
  FOREMAN ROUND 1. The founder: other tools and models write the code, Claude
  plans, tests and grades (~/.claude/CLAUDE.md section 11). Every change
  below began as a test that failed on the unchanged code.
  - Workers. OpenCode (DeepSeek V4.1 Flash Free): edits locked per file in
    a worktree opencode.json, shell/web/outside-folder denied - probed, all
    three hold. Cursor CLI (Composer 2.5, the founder's Pro plan): on native
    Windows its write tool ignores Write() denies and writes outside the
    workspace (probed), so it runs only in WSL with --sandbox enabled
    (outside writes blocked; tests/ still writable - the test-hash gate
    catches that). Computer use cannot type into Cursor (IDE: click only).
  - Mouse on the board, report and final choice (DeepSeek, three in
    parallel, each passed first time): a click picks, a click on what is
    picked is ENTER through the same path (guards, arming, refusals), hover
    moves nothing, no Control stops the mouse, hit areas come from the
    drawing's own helpers. Screenshots against main: largest pixel
    difference 1/255. test_mouse_final_choice / _report / _board.
  - MOUSE_CERT (tools/playtest_mouse.gd, Composer, two rounds + Claude's
    flush): 31 checks through Input.parse_input_event at window coordinates.
    Proven able to fail: CaseBoard set to stop the mouse -> 5 checks failed.
    New ship gate, beside RUN_CERT and WALK_AUDIT.
  - A replay asks before it erases (Composer): over a run in progress a
    digit or ENTER on REPLAY SHIFT arms, the same press again goes; with
    none in progress it goes at once. Pad B on the sign-off returns to the
    title (it named REPLAY SHIFT there but no pad button reached it).
    test_replay_asks_first.
  - Claude: the MUSIC row's note (it named the tension bed, gone since 61);
    the armed NEW GAME ran past its plate in es/fr/de/ru/ja (up to 250 px of
    212) - shorter lines, and test_drawn_words_fit now measures both armed
    entries in every language; the friends' kit says the mouse works there
    and that the game saves after each confirmation.
  - Gates on 5e062ea: TESTS PASSED; RUN_CERT en, pad, vi PASSED (the first en
    run after the catalogue change failed "title visible at boot" once; two
    reruns passed - a first-launch flake, watch it); WALK_AUDIT 19;
    MOUSE_CERT; EXPORT_VERIFIED; music md5 6/6 unchanged.
  - Not done, recorded: closing during REPORT FILED or the ending loses
    those cards; the shift log keeps the language it was written in; scores
    cut hard between shifts and into the finale (a crossfade is audio work
    the suite cannot hear - left for the founder's ear); the 55 Hz drone.
  - Measured: the workers wrote ~600 lines in 4-7 min each; Claude's part was
    the tests, briefs, probes, review and two one-line fixes.
- 2026-11-01 (session 18, cont. 122): ROADMAP V2 AND THE COMPLETION CODE.
  Minh's decisions (relayed by THE SYSTEM): fixed dates, no "about"; open
  beta on itch 09/11 (pay what you want, min 0), >= 50 real responses by
  24/12 counted by completion code; Steam coming-soon in November (fee
  07/11, page 18/11), Early Access 21/01/2027, 1.0 25/03/2027; prices 7.99
  EA, 9.99 at 1.0, 14.99 Case Files bundle (own music, artbook, printable
  case files). docs/store/ROADMAP-vi.md, open-beta-plan-vi.md (dated
  fallback from 10/12), steam-page.md (texts, AI disclosure, EA answers;
  screenshots must be 1920x1080, ours are 1280x720 - recapture at 3x).
  - Completion code FRG-XXXX-XXXX on the sign-off: ending, true
    conclusions, refused-pin bucket (gate 3), language, pad, salt, 12-bit
    check; no personal data, nothing sent. tools/check_completion_code.py is
    the reference and the form checker (--csv). OpenCode's free quota ran
    out ("Free usage limit reached"); Composer 2.5 (Cursor in WSL, sandboxed)
    wrote it against Claude's test and vectors; Claude fixed one line (no
    language chosen -> "en"). zh/ja hint lines reworded to glyphs the
    subset faces hold (the source faces are gone; re-download needs Minh).
    End to end: Main's Vietnamese sign-off printed FRG-DW8X-DE0F, decoded by
    the Python checker to the fields set.
  - Gates on c6b0782: TESTS, RUN_CERT en/pad/vi, WALK_AUDIT, MOUSE_CERT,
    EXPORT_VERIFIED, music 6/6. Build 63 exported, NOT pushed; itch is still
    build 61; main not pushed.
- 2026-11-06 (session 18, cont. 123): BUILD 63 ON ITCH (DRAFT). Minh's
  last exam done; the push he asked for on 03/11 ran from
  docs/store/ship-2026-11-06.md: TESTS, RUN_CERT en/pad/vi, WALK_AUDIT,
  MOUSE_CERT all passed; re-exported, EXPORT_VERIFIED; music 6/6 by md5
  (list now kept in docs/store/music-md5.txt); butler pushed html then
  windows as 63, both processed; commit and zip hashes in
  docs/store/builds.md; main pushed to GitHub (7816434..2466b0c). Play
  check: the itch Draft page 404s logged out (the app's browser is not
  signed in to itch, and Claude does not sign in), so the identical
  build/web files were served on 127.0.0.1 with COOP/COEP and played: the
  picker by mouse (two clicks), the Vietnamese title, BEGIN by click, the
  briefing; the sign-off code from Main decoded by the checker. Still
  Draft: Public, the form, the posts, the price and any store account wait
  for Minh's D1-D4 (docs/store/QUYET-DINH-06-11.md).
- 2026-11-06 (session 18, cont. 124): MINH'S D1-D4, BUILD 64 ON DRAFT.
  Minh chose (relayed by THE SYSTEM): D1 free beta, willingness to pay via
  form question 13; D2 public 07/11, closes 30/11; D3 wait for beta numbers,
  choose the store 23/11 (no achievements, no store account yet); D4 the
  copyright line now in the game and on the itch page, build hashes kept,
  PCK encryption before the paid release. The credits carry "© 2026
  GSMstudio. All rights reserved. Do not decompile or reverse-engineer."
  between the licence notice (now 140 px) and the key hint, English in
  every language; test_copyright_notice red first; all gates passed; build
  64 pushed html then windows, both processed; hashes in builds.md. The
  store docs now say 7-30 November, free, donations off. Minh's morning of
  07/11: play the Draft, Secret URL, publish the form, Public, then post
  everything once from beta-post-pack.md.
- 2026-11-07 (session 18, cont. 125): HANDOVER TO THE ASUS. Minh moved
  Claude's workplace to the Asus (relayed by THE SYSTEM, [CHUYEN-ASUS]);
  this HP session takes no new work. The Asus Game Lab session continues
  from this commit (git pull first).
  - State: build 64 (copyright line) on the itch Draft, html and windows
    both processed; main = origin/main; no worktrees left; repo PRIVATE.
    tools/serve_web.py added (was a scratch script): serves build/web on
    127.0.0.1:8763 with COOP/COEP, to play a build when the Draft page
    404s for a browser not signed in to itch.
  - Waiting on Minh, morning of 07/11 (docs/store/beta-post-pack.md,
    gui-ban-be-vi.md): play the Draft once, copy the Secret URL, publish
    the form (open-beta-plan-vi.md), turn the page Public, paste the © line
    from itch-page.md, then post every channel once (Minh posts, Claude
    does not). Beta free, 07/11 to 30/11.
  - Daily from 07/11, once Minh shares the form's response sheet: count the
    completion codes with `python tools/check_completion_code.py --csv
    <export> --column N` (prints SUMMARY valid/invalid/duplicate). Player
    answers are class C: Claude only, never a free model.
  - Dated: 20/11 fallback check (open-beta-plan-vi.md); 23/11 Minh chooses
    the store (store-compare-vi.md; no achievements and no store account
    before that); 01-03/12 gate decision. PCK encryption before the first
    paid build (D4).
  - Needed on the Asus before the next push: butler (Minh runs `butler
    login`; butler_creds is never copied), Godot 4.7.1 export templates,
    Cursor CLI reinstalled and signed in by Minh, WSL-only with --sandbox
    enabled. OpenCode free is still out of quota; do not subscribe.
  - Lost, recorded: the Fusion Pixel source faces (fusion_x/fusion_dl are
    empty on the HP too). New zh/ja words must use glyphs the cut faces
    hold until Minh approves a re-download from github.com/TakWolf/
    fusion-pixel-font. HP-only list: OneDrive
    AI-Automation\forge-hp-only\README.md.
- 2026-11-07 (Asus, cont. 126): THE ARM SESSION MOVES TO THE ASUS
  (hostname DucMinh; the HP is Minh's own machine now). Clone at feac7c8 =
  origin/main. Import exit 0 in 10 s with no errors; suite TESTS PASSED,
  exit 0, 26 s. butler 15.27.0 (scoop shim, not the HP's
  %LOCALAPPDATA%\butler 15.31.0) is NOT logged in: no butler_creds, so
  `butler status` was not run (it would start a login). Not on the Asus:
  .venv (Pillow, numpy: verify_export and the art tools need it) and all of
  build/ (exports, zips, store assets, screenshots/1920x1080 - the post
  pack's attachment). THE FORM IS NOT READY: Drive's only form is the
  17/10 six-question draft ("Untitled form", 1tu3E9Hz...NO3Bw, last
  modified 2026-10-17 07:24 UTC), with no completion-code question and no
  question 13. docs/store/form-beta-paste.md is the bilingual paste-ready
  version of open-beta-plan-vi.md section 2 (code first, so the checker
  reads `--csv responses.csv --column 1`; the CSV header counts as one
  invalid; regex and the test code FRG-DW8X-DE0F checked). Stale D1
  lines fixed in beta-post-pack.md and itch-page.md.
- 2026-11-07 (Asus, cont. 127): build/ REBUILT ON THE ASUS for the
  morning's posts (THE SYSTEM's request). capture_screenshots at
  --size=1920x1080 (14 shots, all 1920x1080; 05_case_board.png sha256
  801c21f0...) and at 1280x720 (12); Web and Windows exported (exit 0, no
  errors), EXPORT_VERIFIED; package_store_assets made build/store. Nothing
  pushed to itch. HASHES: the zips do NOT match build 64's row in
  builds.md (web e85f72a9..., windows 74b67947...), and that is expected:
  zipfile stores each file's mtime (here 2026-11-07 00:45:48), so a fresh
  export always zips to new bytes. Since be4d258 only docs/ and tools/
  changed, both in exclude_filter, so the exported game is the same
  source. The export itself is deterministic: a second export gave
  byte-identical index.pck (fc8d511f08b4a0ce...), index.wasm, index.js,
  index.html and ProjectForge.exe (e0cf2d8f8acb800a...). Whether those
  equal build 64's files cannot be proven here: build 64's files exist
  only on the HP and on itch (Draft; butler not logged in). builds.md is
  unchanged: it records pushed builds only.
- 2026-11-07 (Asus, cont. 128): THE BETA FORM IS BUILT (Minh chose
  "Claude điền form"). Claude edited Minh's draft form through Claude in
  Chrome: 1tu3E9HzsyDiazrAYoxLy1SVtr39EnUagfjddOfNO3Bw, renamed "Project
  Forge — open beta feedback". The six 17/10 questions were deleted and
  the 17 items of form-beta-paste.md were added, with the bilingual
  description. Checked: a JS diff of all 17 titles, kinds and option counts
  against the spec, all OK. Two typing slips were caught and fixed: Q9
  had lost its first words, and Q12's text had landed on Q11. The preview
  showed the right controls; the Q1 regex rejected "hello" with the
  message and accepted "frg-dw8x-de0f"; no email collection, no
  limit-to-1. NOT published (Minh clicks Publish). Responses are linked
  to a new sheet owned only by Minh: 18iOO2qAYH1niNqT5bXr9XBFgXVCxMTJg4kdSuJllO0c,
  A = Timestamp, B = code. Claude reads it through the Drive connector, so
  the daily count needs no export. FRG-DW8X-DE0F is the test code:
  exclude it from the count. Player answers are class C (Claude only).
  Recipe for Forms editing by extension: Add question (floating toolbar),
  type the title, focus the type listbox's tabindex=0 option, real
  Return, then a synthetic click on the visible [role=option][data-value]
  (0 short, 1 paragraph, 2 multiple choice, 4 checkboxes, 5 scale,
  7 grid); Return in an option field adds the next option. Wait about
  2 s after Add question before typing, or the text lands on the
  previous card.
- 2026-11-08 (Asus, cont. 129): THE BETA IS OPEN. Minh published the form
  himself and approved, in chat, Claude doing the itch page (Public), butler
  login and the stuck tab.
  - The public form link is /forms/d/e/1FAIpQLSd4BLUuYDP4uHtF7KlEW11L3hWhlHxnAFCa5qUVxmbkSlrA_g/viewform:
    200 logged out. The /preview link Minh pasted is the owner's preview.
  - In Minh's Chrome (already signed in to itch as GSMstudio):
    - played the Draft on itch: the language picker, the title, BEGIN, the
      SHIFT ONE card;
    - description: added the OPEN BETA block with the form link at the top,
      Known issues after the content notes, the copyright line at the end
      (via the page's Redactor 2.13: code.set);
    - pricing "$0 or donate" -> No payments (D1);
    - visibility Draft -> Public; Saved.
  - curl logged out: 200; OPEN BETA, the form id, Known issues, the
    copyright line, Run game and Version 64 all present; "Name your own
    price" gone.
  - butler login: itch's own OAuth page (client butler, scope wharf),
    authorised in that Chrome with no password. `butler status
    gsmstudio/project-forge`: html and windows both at version 64. butler
    15.27.0 suggests an upgrade.
  - The form's preview tab would not close (a "Leave site?" prompt), so
    Minh closes it.
  - Real links are filled into beta-post-pack.md and gui-ban-be-vi.md.
  - Posting stays with Minh.
- 2026-11-08 (Asus, cont. 130): THREE-LAYER CHECK (Minh's new rules, relayed
  by THE SYSTEM HP: no "ready" without technical + fresh buyer-eye review +
  price/demand, each reported separately; plus the two product questions).
  docs/store/BAO-CAO-3-LOP-2026-11-08.md:
  - Technical PASS.
  - Buyer-eye FAIL on page metadata, promises, posts and form; play
    borderline PASS. A fresh general-purpose subagent played the web
    build on itch in Chrome.
  - Demand: NO EVIDENCE yet (0 views, 0 responses).
  Claude re-checked the key findings itself:
  - the itch info panel: Status Released, "About a half-hour", Languages
    English only, no Mouse;
  - "7-minute form" in the posts;
  - "some art AI";
  - Steam prices via the appdetails API and A Case of Fraud's 614 reviews;
  - itch tag-detective 4,608.
  Proposed: A text fixes (no code), B build 65 (C-17 guidance, prop
  contrast, crane-pillar draw order, black bars at 125% DPI, ENTER chip
  click). The page stays Public; no posts until Minh decides.
- 2026-11-08 (Asus, cont. 131): BUILD 65 PREPARED, LOCAL ONLY. Branch
  build-65-c17-pointer (2939bc1, NOT pushed, NOT exported) fixes the layer-2
  finding that shift one's seal C-17 was hard to find.
  - scripts/ui/objective_pointer.gd on the HUD: a double chevron in the free
    cyan at the screen's edge toward the step the room's warm light picks.
    Margins: 64 top (below the plates), 30 bottom, 12 sides. Hidden while
    the target is on screen, behind panels and during dialogue; still on
    the steady camera.
  - Main._point_at is called from _light_objectives.
  - Test first: tests/test_objective_pointer.gd.
  - Gates on 2939bc1: TESTS, RUN_CERT keyboard/pad/vi, WALK_AUDIT 19,
    MOUSE_CERT.
  - Capture: side-session-notes/.../build65_pointer_shift1_start.png. The
    first draft, a white triangle, read as the mouse cursor and became the
    chevron.
  - Code and test both by Claude (no worker available), so layer 2 needs
    another reviewer.
  - Waits for Minh's "Duyệt B1"; then export, EXPORT_VERIFIED, butler html
    then windows, builds.md.
  - Night pack for HP: research/thanh-loc-2026-11-08/61-GOI-FORGE.md.
    Reddit rules are UNVERIFIED: the agent's fetches were blocked and the
    Chrome extension refuses reddit.com.
- 2026-11-08 (Asus, cont. 132): BUILD 65 ON ITCH, PAGE AND FORM FIXED. Minh
  typed "Đồng ý cả 3" in this session; HP had chosen release without a
  third review.
  - Build 65 history:
    - review 1 (71-SOAT-BUILD65): 4 faults;
    - fix 06c509d: HUD.occupied_rects, place() walks the arrow back along
      its line until it is clear, tests from the reviewer's repros (old
      logic 26 red);
    - review 2: the 4 faults fixed, 1 new (a faded caption's full-width
      label counted as HUD);
    - fix 6627848: only a showing CaptionPlate counts; tests use a 3 px gap
      independent of CLEARANCE, the real 220x70 card, chip on;
    - not reviewed again (2-round cap).
  - Gates on 6627848: TESTS, RUN_CERT kb/pad/vi, WALK_AUDIT 19, MOUSE_CERT;
    the reviewers' probes are clean.
  - Merged as 0fd786c (game code identical to 6627848); EXPORT_VERIFIED;
    music 6/6; butler html then windows, both 65, processed; hashes in
    builds.md (a0b33bd, pushed).
  - Played on itch: the shift-one arrow is at the top edge, up-left to C-17,
    clear of the plates.
  - Shift two was NOT played on itch: the RUN_CERT/probe shot of the same
    code shows the arrow there.
  - Page: the AI line now says most code Claude, some features DeepSeek and
    Cursor; "about 40 minutes to an hour"; "(short form, email optional)".
  - Form: 1b and 1c after the code question (19 items). Sheet columns:
    B code, V 1b, W 1c. Test response FRG-DW8X-DE0F kept, excluded when
    counting.
  - Known, not fixed: on 125% display scaling the game draws 1024x576 with
    black bars (layer-2 finding, 08/11).
- 2026-11-08 (Asus, cont. 133): FIRST DEVLOG POSTED. Minh clicked "Đăng
  devlog" in this session.
  - Post: https://gsmstudio.itch.io/project-forge/devlog/1762012/open-beta-is-the-deduction-fair
    General Update, comments on, published. The text is 72's devlog plus the
    "New in this build" arrow line.
  - Checked logged out: HTTP 200, all six approved paragraphs verbatim.
  - itch notifications: only the build-65 notice, no comments yet.
  - Standing rule (Claude's safety rules, said to HP): every public post,
    and every batch of replies made in Minh's name, needs Minh's OK typed
    in this session. A delegation written in AGENTS.md 1b or relayed by
    another session does not count. Replies to comments: drafted daily,
    one approval per batch.
  - Reddit and itch's Get Feedback board stay Minh's to paste.
- 2026-11-08 (Asus, cont. 134): COVER C2, NEW TAGLINE, SCREENSHOT ORDER LIVE.
  HP's studio brief 83 (2 critic rounds) and Minh's "ok bìa mới" in HP's
  chat; Minh clicked "Thay cả 3" in this session.
  - `tools/build_cover_ai.py` builds cover C2 (A DETECTIVE GAME; bottom line
    WERE YOU RIGHT? FIND OUT AT DAWN). The build is pixel-identical to
    83-bia-forge/C2 at both sizes; scrim() takes an optional fade (777cbc8).
  - Swapped 16:36 AEST: cover id 31966746, short description "A free detective
    game for desktop browsers: three night shifts on an ark ship, a case board,
    and no verdict until dawn." (119), screenshots case board first, GIF last.
  - Checked logged out (curl): og:image is the new cover (served PNG
    pixel-identical to C2); og:description is the new line; the order is right;
    the profile grid shows both.
  - Baseline for the 15/11 CTR check: 310 impressions in 7 days, 0.65% (16:30).
  - Same batch, read-only:
    - 0 comments on the page and the devlog;
    - form: only the test response;
    - RUN_CERT PASSED on build 65's game code (26 shots);
    - itch web build 65 boots to shift one with no console errors.
  - Devlog 2 draft (docs/store/devlog-2-draft.md, cd4bf6f): critic round 1
    applied; post only with a real game change or week-one numbers.
  - Not in sync, left alone: the banner and the title screen still read
    A DUTY ROUTE MYSTERY.
- 2026-11-08 (Asus, cont. 135): BUILD 66 LIVE, LOWER BANNER, "TO PLAY" LINE.
  From teardown 85 (research\thanh-loc-2026-11-08\85-mo-xe-forge\
  TEARDOWN-08-11.md); HP chose faults 1, 2 (banner part), 3, 4, 6 and 7 (easy
  part). Minh clicked "Đẩy cả 3" in this session.
  - Fault 4: room_camera.glance(at, hold): eases to a world point, holds,
    eases back. It is stepped in _process and waits out an establishing
    shot; none on the steady camera. Main glances at the first step (where
    the edge arrow points) once the shift-one briefing and time rule are read.
    Not on CONTINUE, not in shifts 2-3, not after a finished run on record.
  - Fault 6: a click on the commit plate's ENTER chip confirms, with the open
    guard (dialogue_panel.confirm_chip_rect). Clicks elsewhere, ESC chip
    included, commit nothing.
  - Fault 7: CONTINUE into a shift with actions spent opens on its card and
    room, without the briefing or time rule (both stay logged). Not when the
    recovery banner is up. The chapter card is modal until it lifts.
  - Language picker takes the mouse (click a row, click it again to confirm;
    tests/test_input_reaches_the_game.gd) - nothing to fix.
  - tests/test_first_minutes.gd (7 tests) written from the brief first.
    Review round 1 (fresh subagent): FIX THEN SHIP. Fixed in b1156a0: the
    glance ran unseen under the 4 s wide shot, the recovery banner stuck on
    CONTINUE, a player could walk under the card, a glance after a finished
    run, test gaps. Not re-reviewed (2-round cap; each fix has a test).
  - Gates on b1156a0:
    - TESTS PASSED;
    - RUN_CERT kb, pad and vi (26 shots each);
    - WALK_AUDIT 19;
    - MOUSE_CERT;
    - EXPORT_VERIFIED;
    - music 6/6.
  - Glance shots (fast reader): the camera waits for the wide shot to settle,
    then frames SEAL C-17 for about 1 s.
  - butler 20:48: html #2330338 and windows #2330342, both 66; hashes in
    builds.md.
  - Page:
    - line 2 of the body "To play: click the game once, then use the keyboard
      (or a gamepad). Your progress saves in this browser as you go." (saved
      20:48:59);
    - banner 1280x150 (A DETECTIVE GAME beside the mark, image 31973520,
      theme saved 20:50:35).
  - Inputs to the first COMMIT are NOT re-measured with a person. Estimated
    floor:
    - about 8 fixed inputs: focus click, language, BEGIN, two pages read,
      E, the plate (and its reveal);
    - plus the walk.
    - HP's "under 10" is not reachable by the glance alone.
  - Deferred by HP: fault 5 (prop contrast), the title screen and HUD part of
    fault 2. Faults 8 and 9: kept as they are (Minh). Fault 10 (shift-one
    code): build 67.
- 2026-11-08 (Asus, cont. 136): BUILD 67 LIVE, SHIFT-ONE CODE FS1; FORM Q1
  TAKES IT. Fault 10, which Minh chose via HP. In this session Minh clicked
  "Đẩy build 67", "Sửa form, đẩy 67" and "Thêm cả mô tả".
  - Shift one's closing card adds "SHIFT ONE CODE: FS1-XXXX-XXXX" and
    "Stopping here is fine: paste it into the feedback form on the game's
    page.", in 9 languages. Not shown on other shifts, nor to a player with a
    finished run on record.
  - completion_code.gd encode/decode_shift_one, bit for bit with
    tools/check_completion_code.py:
    - version 2, check tag FORGE-S1-1:;
    - a prefix is read only off 11 characters (FS1, or an FSI/FSL/F51 slip).
    - Fuzzed 30-40k codes of each kind: 0 crossings with FRG.
  - Checker:
    - classify() reads a bare body as FRG first (whole), then FS1;
    - SUMMARY valid= (FRG only, the 30/11 gate) shift_one= blank=;
    - one key per code body, so the same code with and without its prefix
      is a duplicate.
  - Review: 2 rounds (fresh subagents), every finding fixed:
    - the form regex refused FS1;
    - same version bits;
    - a bare FRG body starting FS1;
    - prefix slips;
    - FS1 shown after a finished run;
    - the zh term and a long de line;
    - duplicate keys and blank cells in the checker;
    - the form's description contradicted the new line.
  - The suite caught 丈夫 missing from the ja pixel font; the ja line now uses
    kana.
  - Gates on bb96d1c (game files same as HEAD):
    - TESTS PASSED;
    - RUN_CERT kb, pad, vi, de;
    - WALK_AUDIT 19;
    - MOUSE_CERT;
    - EXPORT_VERIFIED;
    - music 6/6;
    - closing-card shots en/de/vi/ja/ru/zh fit with no scroll.
  - Form (live, checked logged out with curl):
    - Q1 title adds the FS1 code;
    - regex `^\s*([Ff][Rr][Gg]|[Ff][Ss5][1IiLl])-?…`;
    - error text "…or FS1-XXXX-XXXX";
    - the description says "or after shift one, if you stop there".
  - Responses stay in column B.
- 2026-11-09 (Asus, cont. 137): BUILD 68 WORK IN PROGRESS, PAUSED, NOT PUSHED.
  HP asked for the rest of teardown 85 (faults 2, 4, 5, 7) as build 68.
  At 00:37 HP called a stop: the Asus was hot and freezing (Minh, about
  00:20). Nothing is on itch; branch build-68, not merged into main.
  - Done and committed:
    - 58adafb fault 2: title and boot splash say A DETECTIVE GAME; the HUD
      threshold lines say AMBER ALERT / RED ALERT, not ACTION n; the 9 duty
      COMMIT prompts open with the duty's words. 9 languages, 0 hard misses;
      CJK words use only glyphs the subset fonts have (zh 推理游戏 / 封锁警报,
      ja 推理ゲーム / 封鎖警報). The status plate widths pinned in
      test_pause_and_settings follow the new words.
    - 6c885d4 fault 5: build_backdrops lift_blockers (cargo: body +1, top
      edge +2 ramp steps; rim-to-deck contrast 1.14 -> 1.49) and quiet_cells
      (the dead-end console at cell 2,12 loses its lamp); overhead_fade.gd
      fades the gantry to 0.35 over the player; test_bay_readability. The
      rebuild also takes the SealLamp and SurveillanceStation anchors added
      since 16/10 (calm_hazard).
    - d1f83ed fault 7: player_at in the save (room scene + stand); Esc and
      window focus-out save while walking; CONTINUE puts the player there;
      test_resume_stand.
    - 5902953 fault 4: shift one starts at x 88 (was 64), in line with seal
      C-17: holding up alone reaches it. Presses to the first COMMIT,
      counted from code: 8 (10 if each typing line is skipped first). Not
      measured with a person. test_first_step_path.
  - Gates on 5902953: TESTS PASSED; RUN_CERT kb, pad, vi; WALK_AUDIT 19;
    EXPORT_VERIFIED; music 6/6. MOUSE_CERT FAILED, 2 checks: "a bar click
    files the armed report" and "the report goes down once filed" (passed on
    build 67). Not yet diagnosed. First suspect: the new _notification save
    on window focus-out (the cert window has NO_FOCUS), or the save on Esc.
  - Devlog 2 rewritten as "Builds 66 to 68: what changed"
    (docs/store/devlog-2-draft.md), review round 1 done and every finding
    fixed. Not posted: it waits for build 68 on itch and Minh's click.
  - Before/after shots: side-session-notes\...\build68-*.png.
  - Next, when HP says the machine is cool: diagnose MOUSE_CERT (one Godot
    run at a time), then a fresh code reviewer (max 2 rounds), then the
    gates again, then ask Minh to push build 68 and post the devlog.
    A scratch worktree of main sits in the scratchpad (b68/wt_main); remove
    it with `git worktree remove` when done.
- 2026-11-09 (Asus, cont. 138): BUILD 68, STOPPED FOR A RESTART, NOT PUSHED.
  Minh lifted the 00:40 pause (HP, about 00:45); work went on until HP said
  the Asus would restart.
  - 0e7b853 MOUSE_CERT fixed in the tool, not the game: the cert found the
    filing bar after arming the report, and the arm lasts ARM_MS (3 s) of
    real time. The screen-wide search took 1.7 s on a cool Asus and longer on
    a loaded one, so the bar click armed again instead of filing (2 fails, 3
    passes on the same code). With ARM_MS cut to 1 s for the test, the old
    order failed exactly so and the new one passed; ARM_MS is 3000 again.
    Bisect (worktree): 6c885d4 and d1f83ed passed; the failures followed
    machine load, not a commit. MOUSE_CERT PASSED on 0e7b853.
  - The fresh code reviewer (round 1) was stopped by the restart before it
    reported. Its scratch is in scratchpad/review68; its findings are
    unknown. Next: run the review again (max 2 rounds), then every gate
    again (the last full run was on 5902953), then ask Minh to push.
- 2026-11-09 (Asus, cont. 139, night shift): BUILD 68 THROUGH EVERY GATE,
  NOT PUSHED (Minh pushes in the morning).
  - Code review, 2 rounds (fresh subagent):
    - round 1 "fix then ship": the stand came back from a shift-one save
      with nothing done (R4-12); 5 new 150% status-over-duty overlaps from
      the longer ALERT words; a repeated verb in the rack prompt; missing
      tests;
    - all fixed in 9b5c024: the stand only with a record; the threshold
      lines AMBER - / RED - like GREEN - ROUTINE (zh 黄色/封锁, ja 黄色/封鎖);
      tests for focus-out, R4-12 and the props' rim contrast (>= 1.4; build
      67's backdrop measures 1.14 and fails);
    - round 2 "ship", one low finding (pt_BR VERMELHO wider than ACAO n),
      fixed in b4fc9af. 150% overlaps: 4, against 7 on build 67.
    - Left as is: a saved stand is checked to lie in the room, not to be
      walkable; it only matters if a later build moves collision.
  - Gates on b4fc9af (01:28): TESTS PASSED; RUN_CERT kb, pad, vi; WALK_AUDIT
    19; MOUSE_CERT; EXPORT_VERIFIED; music 6/6. Zips: web 137200e2…f18b0,
    windows bd26c29f…585b (record in builds.md at the push).
  - Not checked: a person playing build 68 (layer 2 as a buyer); presses to
    the first COMMIT measured with a person; the focus-out save in a real
    browser.
- 2026-11-09 (Asus, cont. 140, night shift): BUILD 69 ON ITS OWN BRANCH
  (build-69, from build-68), NOT PUSHED; Minh chooses in the morning.
  Two changes from the open-source reading (research\oss-study, 02-09):
  - 38888a6 + afe3c4a: E pressed with nothing in reach is answered - the
    refusal sound and "E · NOTHING IN REACH — WALK CLOSER" where E's prompt
    goes, 2.5 s; not under a panel; 9 languages (study 04, Escoria: every
    verb has a default answer). test_empty_press.
  - a1e2792: the first shift's key strip names move, interact, pause (was
    five keys); B is named by the first find's card, every key by the pause
    menu (studies 05 A Dark Room and 07 Shattered Pixel Dungeon). test_first_strip.
  - Dropped: a short input guard after a line finishes typing (study 02,
    Dialogic) - it would change the decision pinned by test_input_guards
    ("the next press moves on"); left for Minh to decide.
  - Gates on a1e2792's content (01:51): TESTS PASSED; RUN_CERT kb, pad, vi;
    WALK_AUDIT 19; MOUSE_CERT; EXPORT_VERIFIED; music 6/6.
  - build/ now holds build 69's exports. To push build 68, check out
    build-68 and export again first.
  - A stray file `nul` (a reading agent's `cd /d ... 2>nul`) landed in the
    repo at 01:37 and blocked a commit; moved out to the scratchpad.
- 2026-11-09 (Asus, cont. 141, night shift): BUILD 69 THROUGH EVERY GATE
  AFTER 2 REVIEW ROUNDS, NOT PUSHED.
  - Round 1 "ship" with optional finds, all fixed in 0ebf185: the empty-press
    line hid the key strip (now sound only while the strip holds); the line
    came back after leaving a fitting or a panel within 2.5 s (now reset);
    zh/ja read "nothing here, walk forward" (now "within reach, go closer",
    ja plain). Round 2 "ship"; nit left: no test checks the refusal sound
    stays silent under a panel.
  - Gates on 0ebf185 (02:04): TESTS PASSED; RUN_CERT kb, pad, vi; WALK_AUDIT
    19; MOUSE_CERT; EXPORT_VERIFIED; music 6/6. build/ holds build 69.
  - Reading so far: 10 games (oss-study 01-10), SO-TAY-NHA-MAY.md first pass
    (7 patterns, each seen in 2+ games); 3 random citations checked, all right.
- 2026-11-09 (Asus, cont. 142, night shift): BUILD 69 HAS FIVE CHANGES,
  ALL THROUGH EVERY GATE AFTER 2 REVIEW ROUNDS EACH, NOT PUSHED.
  Beyond cont. 141's two:
  - d23c09a test: shift one's checkpoints round-trip through a relaunch
    (every field, pins and a refused pin included; study 10 ink, 08 Mindustry).
  - 06828c6: a first walk that spends nothing is told "FIRST STEP: WALK TO
    <fitting>, THEN PRESS E" once after 40 s (study 08 Mindustry, 07 SPD);
    in the pad's keys (0d2de80).
  - afe2664 + 0d2de80: a save the browser does not keep is told once in the
    recovery banner - at boot when OS.is_userfs_persistent() says the web
    storage is not kept (a web write reports ok from memory), and at any
    checkpoint failure; web build only; never over another banner (studies
    13 Twine, 15 Monogatari). run_tests EXPECTED_ERRORS takes the test's own
    refusal words only.
  - Known, left: on a browser that keeps nothing, Q then CONTINUE shows the
    briefing again (the boot banner reads as a damaged save) - one re-read.
  - Gates on 0d2de80 (02:48): TESTS PASSED; RUN_CERT kb, pad, vi; WALK_AUDIT
    19; MOUSE_CERT; EXPORT_VERIFIED; music 6/6. build/ holds build 69.
  - Reading: 15 games (oss-study 01-15).
- 2026-11-09 (Asus, cont. 143, night shift): HP's oss backlog (THE SYSTEM
  ASUS gathered 50 reads into research\oss-study\FORGE-BACKLOG-TU-OSS.md):
  the S items of its top 5, on build-69, not pushed.
  - 0760464 item 2: the web build's language picker (a first visit's first
    screen) says under its panel "Keys do nothing? Click inside the game
    once." (web only; 9 languages; test_web_click_note with all 9 languages).
    focus_canvas_on_start was already on. 1 fresh review: ship.
  - f220250 item 3: docs/store/web-load-size.md - 19.21 MB compressed (wasm
    10.24, pck 8.89); about 15 s at 10 Mbps, 3 s at 50 Mbps, 96 s on fast 3G.
    From sizes, not a throttled browser timing.
  - Not done: item 4 ("1/3": the duty list already ticks three boxes; a
    number means redrawing the plate - with item 1), item 5 (touches the
    decision pinned by test_input_guards: the owner's call). Item 1 (M) is a
    plan only: ca-dem-2026-11-09\GAME-LAB-KE-HOACH-MUC-1.md.
  - Gates on f220250 (04:38): TESTS PASSED; RUN_CERT kb, pad, vi; WALK_AUDIT
    19; MOUSE_CERT; EXPORT_VERIFIED; music 6/6. build/ holds build 69.
  - Reading: 25 games (oss-study 01-25).
- 2026-11-09 (Asus, cont. 144): BUILD 69 LIVE ON ITCH 11:11 (Minh approved in
  the Game Lab session: push 69, post devlog 2, add 2 form options).
  - butler: html #2336367, windows #2336371, both version 69; zips web
    85dc8fb0…7326, windows 76eded54…e7e (builds.md row 69). main = 0ab05a4,
    pushed (build-69 fast-forwarded).
  - Checked logged out (curl): "Version 69". In the app's own browser (not
    signed in): Run game -> LANGUAGE picker -> English -> SHIFT ONE card ->
    Bay C with ACTIONS 0/7 and the briefing (side-session-notes\
    build69-live-shift1-logged-out-1112.jpg).
  - Devlog 2 text: docs/store/devlog-2-draft.md "Builds 66 to 69: what
    changed" (3 review rounds). NEXT: post it on itch (Chrome, Minh's
    account), then the form: add "Discord Mystery Gamedev" and "Reddit
    r/aigamedev" to "Where did you find the game?", check the sheet columns
    with tools/check_completion_code.py --column 1, screenshot, report HP.
  - Devlog 2 posted ~11:20 (Minh approved in this session), checked logged
    out (http 200, body carries the build 69 lines):
    https://gsmstudio.itch.io/project-forge/devlog/1764191/builds-66-to-69-what-changed
    General update; build 69's two files attached. NEXT: the form options.
  - Form ~11:20 (Minh approved in this session): "Where did you find the
    game?" gained "Discord Mystery Gamedev" and "Reddit r/aigamedev", before
    "Other:"; nothing else changed. Checked 11:22: the sheet export still has
    23 columns (B code, V question 1b, W where-found);
    check_completion_code.py --csv … --column 1 reads FRG-DW8X-DE0F as valid
    (SUMMARY valid=1; the header row counts as invalid). The public viewform,
    fetched logged out, carries both options. Screenshot:
    side-session-notes\form-where-found-2-options-0911.jpg.
  - Embed measured 11:25-11:33 for HP (nothing changed): itch frame is a
    fixed 1280x720. At a 100% scale, logged out, after Run game: 1366x768
    nothing hidden; 1280-wide pages scroll sideways 15 px (7/8 px each side,
    the duty list keeps 4 px); maximized-window heights hide the frame's
    bottom: 80 px at 1366x640 (the dialogue key row), 150 px at 1280x585
    (all but the first two dialogue lines). At 125% the 2x-bordered picture
    (R3-04) loses 8 / 49 px. Proposal, not done: embed 1024x576. Details:
    AI-Automation\research\ca-dem-2026-11-09\GAME-LAB-DO-KHUNG-NHUNG-0911.md.
  - 11:43 itch embed set to 1024x576 (HP's request; Minh approved in this
    session); only Viewport dimensions changed (fullscreen button kept, no
    autostart; the other 44 form fields unchanged). Logged out, after Run
    game: 1366x640 and 1280x585 at 100% now show the whole frame and the
    fullscreen button, no sideways scroll (before: 80 / 150 px hidden, the
    button hidden); 125% fills the frame at the same size, no border.
    The game at 1.6x reads in a downscaled screenshot (not checked at true
    pixels). To undo: Edit game -> Embed options -> 1280 x 720.
- 2026-11-09 (Asus, cont. 145): FIRST FORGE TASK WRITTEN BY CURSOR (Minh
  approved in this session that Forge code may go to Cursor; HP's brief).
  - 0eb6f4f: the web title carries the picker's "Keys do nothing? Click
    inside the game once." (no new string) at (36,310) 484x16, until the
    first key / mouse / pad press; off the web nothing. Oss backlog item 2.
  - Method (Foreman): Claude wrote TASK.md + tests/test_title_web_note.gd
    (red first); Cursor composer-2.5 in WSL (~/projects/forge-cursor-0911,
    only the 5 files the task needs, .cursor/cli.json: Shell denied, write
    only title_screen.gd; --sandbox enabled; privacyMode 2 checked each run).
    Round 1 (88 s wall / 22 s server): all but motion - `event.pressed` on
    InputEventMouseMotion errored. Round 2 (75 s): fixed. Fresh review:
    pass, but the label started visible before configure(); test pinned it,
    round 3 (79 s): fixed. Cursor tokens in 42k / out 4.7k.
  - Gates on the final code: TESTS PASSED; RUN_CERT kb, pad, vi; WALK_AUDIT
    19; MOUSE_CERT; EXPORT_VERIFIED; music 6/6. Local web export checked
    (localhost): a returning visit shows the line, a click takes it away.
  - Known, not fixed (fix rounds used up): on a first visit the picker's
    Enter does not dismiss the title's line (TASK.md guessed it would), so
    the line shows once more until the next press.
  - build/ now holds this unpushed candidate (zips a51078bb... web,
    7b96d37f... windows); build 69 (live) is backed up in the session
    scratchpad b70\build69-backup. Not pushed to itch.
  - AGENTS.md for Cursor: kept out of the repo; a 7-rule copy lives in the
    Cursor workspace template (scratchpad cursor-forge\AGENTS.md).
- 2026-11-09 (Asus, cont. 146): FORGE BATCH 2 WRITTEN BY CURSOR (HP's brief:
  one brief, two S items, same method as cont. 145). Not pushed to itch.
  - f7dd3f6 item 1 (batch 1's leftover): the web title's click line stays
    gone after the picker's Enter. The dismissal is a `static var` in
    title_screen.gd, so the title main.gd rebuilds with
    reload_current_scene after a language is chosen keeps it;
    `static func reset_web_note()` for tests. Checked in the fresh web export
    on a new origin (127.0.0.1:8764): first visit -> picker -> Enter -> title
    without the line; page reload (returning visit) -> line shown
    (side-session-notes\local_ff8a10b4…\batch2-*.jpg).
  - f7dd3f6 item 2, oss backlog 16 (temp file + rename was already there):
    checkpoint_service keeps a second backup checkpoint.backup2.json (saves
    1, 2, 3 -> current 3 / backup 2 / backup2 1); saving the same text
    rotates nothing; a current that does not parse as a Dictionary (garbled,
    an array) is never copied over the backup; recovery reads current,
    backup, backup2, chapter_start; peek and clear know backup2. Tests:
    test_checkpoint_backup2.gd (6 cases), test_title_web_note.gd resets per
    case + the rebuilt-title case. By design (review note): "is a save" means
    parses as a Dictionary, not validate() - at a shift change the current
    still holds the previous chapter's save - so a `{}` current still rotates.
  - Cursor composer-2.5 in WSL (~/projects/forge-cursor-b2: the 2 files +
    TASK.md + AGENTS.md; Shell denied; writes only the 2 files; --sandbox
    enabled; privacyMode 2): ONE run, 84.7 s wall / 18.6 s server, tokens in
    22.5k (+54k cache read) / out 2.8k. Hidden tests all passed on the first
    try, 0 SCRIPT ERROR, 0 fix rounds. Fresh review (Sonnet, short brief:
    TASK.md, diff, tests): SHIP. Claude added one comment block only.
  - Gates on the final code (13:51-13:55): TESTS PASSED; RUN_CERT kb, pad,
    vi; WALK_AUDIT 19; MOUSE_CERT; EXPORT_VERIFIED (17/17 in both builds;
    .venv is absent on the Asus - verify_export ran on pythoncore-3.14).
    build/ holds this candidate (web index.pck 06ad02a0…, index.wasm
    2edab68e…, ProjectForge.exe ff3da5dd…); 0eb6f4f's candidate is backed up
    in this session's scratchpad b2\build-backup-0eb6f4f. Not on itch: HP
    pushes 0eb6f4f and this together, after HP agrees.
  - Claude tokens: ~125k main session (context 113k -> ~240k; most went on
    choosing the items from the 42 KB backlog and CONTEXT and reading the
    code) + 30k reviewer, for ~50 code lines + 7 test cases. No saving
    against batch 1 (~109k for ~55 lines); the Cursor part got cheaper.
- 2026-11-09 (Asus, cont. 147): BUILD 70 LIVE ON ITCH 14:20 (HP approved
  under AGENTS.md 1b: 0eb6f4f + f7dd3f6, no devlog; condition first: an old
  save must still open).
  - Old save check (HP's condition): build 69's own source (git archive
    0ab05a4, scratchpad b2\b69src) played shift one to 2 COMMITs (finds
    pinned, a pin refused, player at 236,300) and saved; the new source
    opened it: no recovery banner, 10 of 10 snapshot fields identical
    (player_at included), re-saving unchanged left checkpoint.json
    byte-identical and the backup untouched; one more action moved 69's
    checkpoint to the backup and 69's backup to backup2. COMPAT write/read
    PASSED. Script + log: side-session-notes\local_ff8a10b4…\
    build70-old-save-check.gd/.log (helpers of test_save_round_trip.gd).
    Headless on the sources, not in a browser: the browser storage layer is
    unchanged since 69.
  - Music 6/6 md5 OK. butler 14:20:39 html #2337439, 14:21 windows
    #2337440, both version 70 (from #2336367 / #2336371); zips in
    builds.md row 70.
  - Logged out: curl 200, "Version 70", embed 1024x576. The app's browser
    (not signed in): Run game -> title with the click line (returning
    visitor) -> click, Enter -> Bay C, ACTIONS 0/7, Ilyan's first briefing
    line (side-session-notes\local_ff8a10b4…\
    build70-live-shift1-first-line-logged-out-1422.jpg).
- 2026-11-10 (Asus, cont. 148): CURSOR BATCH 3 CLOSED WITHOUT A RUN (Game Lab
  chose A). HP's brief asked for oss items 16 (rest) and 11 on grok-4.7-high
  vs composer-2.5. Checked the brief's premise on the code first; neither
  item had M-size work left, so no Cursor run, no tests, no code change.
  - Item 16 was already done: checkpoint_service._write_text_atomic (l. 314)
    writes <file>.tmp, flushes, closes, then DirAccess.rename_absolute (l. 330)
    since 3d8496b / 0ceded0 (2026-07-18); settings_service (l. 413-427) and
    progress_service (l. 154) do the same. Web: rename works on the browser's
    user:// - settings.json is written only by tmp + rename (no fallback),
    and batch 2's fresh web export on a new origin opened a reloaded page
    straight on the title without asking the language again
    (side-session-notes\local_ff8a10b4…\batch2-return-visit-line-shown.jpg).
    The checkpoint itself was not saved and reloaded in a browser (same call).
  - Item 11 not done, by its own guardrail: the COMMIT plate opens only when
    the action is open (request_target -> conditions_met), so it is never
    greyed; every greyed fitting already says why in operation-state words
    (blocked "NOT YET — X FIRST", closed "THE SHIFT MOVED PAST THIS", spent
    "ALREADY LOGGED"); the board's FILE box says "next: <step>" when a step
    is missing. Its one silent case is evidence short, which the guardrail
    forbids naming (the slot counts "1 / 2 short" already stand there). Left:
    a cut chain (_next_step empty) gives the FILE box no line (the report
    says "The shift is not done.") - size S, not done.
  - Claude: one session, ~176k context, no reviewer; weekly use 88% -> 89%.
    Cursor: 0 runs, 0 tokens, no Cursor billing. Notes:
    side-session-notes\local_ff8a10b4…\batch3-premise-check.md. Lesson: check
    a brief's premise on the code before writing TASK.md.
- 2026-11-10 (Asus, cont. 149): OSS BACKLOG CHECKED ON THE CODE; OLD-SAVE
  FIXTURES; CURSOR BATCH 4 (grok-4.7-high vs composer-2.5). Not on itch.
  - HP had the 16 open backlog items checked on the code (verdict + file:line
    under each item in FORGE-BACKLOG-TU-OSS.md). Item 6's "drop unknown ids
    on load" is against R4-21 (1997bc0, pinned by test_save_robustness): HP
    kept R4-21 and chose B.
  - 6b05a1d (Claude): tests/fixtures/checkpoints/build66/67/69/70.json, each
    written by that released build's own source (git archive; 68 was never
    released; shift one, 2 COMMITs, pins, a refused pin, player 236,300), and
    tests/test_old_saves_open.gd: every field back as written, no recovery
    banner, player_at may be new only before 68, the next action commits and
    saves. Replaces cont. 147's by-hand check. A new released build adds its
    fixture with plans\mau-cursor-foreman\lo4\gen_fixture.gd + gen_fixtures.sh.
    Red under a mutant (_restore_snapshot zeroing refused_pins: 4/4 FAIL).
    Note: a mutant dropping the restored transcript is NOT caught - the
    briefing re-logs the same two lines on continue.
  - 3fee2ae (Cursor grok-4.7-high, oss item 17): RUN_CERT `-- --reload`
    (with --pad / --lang=xx): in each shift, after the work and the board
    fill, save, free Main, boot a fresh Main on the same save root, check
    title up, no banner, every snapshot field (sorted JSON) and live chapter
    index / action count / flag keys / clue ids / player position, then file
    on the fresh game; PASSED line ends "with 3 reloads". Plain run unchanged.
    Use it as an extra gate line before an itch push.
  - Grading (same for both models, hidden from Cursor): --reload on the real
    code PASSED; evidence restore dropping a record -> FAILED (evidence, clue
    ids); board restore emptying pins -> FAILED (board); plain run's check
    lines = baseline but frame counts; --reload --pad and --lang=vi PASSED.
    Both models passed all of it first try, 0 fix rounds.
    - grok-4.7-high: 1191 s wall / 1113 s server (run.sh times out at 1200),
      in 117.7k / out 62.1k (55.9k reasoning) / cache 2.07M; +211 -7 lines.
      Sonnet review: SHIP, minors only.
    - composer-2.5: 138 s / 61 s, in 87.5k / out 7.7k / cache 143k; +135 -5.
      Review: SHIP, but "chapter index comes back" compares the runner's own
      _chapter with a copy (composer.diff:148), so it cannot fail. Not merged.
  - Gates on 3fee2ae: TESTS PASSED; RUN_CERT kb, pad, vi; WALK_AUDIT 19;
    MOUSE_CERT; EXPORT_VERIFIED 17/17 web + Windows. build/ holds this
    candidate; build 70 (live) is backed up in this session's scratchpad
    build-backup-b70. verify_export: run with NO arguments (a relative
    build/web/index.pck argument reports "pack failed to load").
  - Not recorded: Cursor's Usage page and the Zed diff shot (computer-use
    request for Zed and Cursor denied); `agent about` shows no usage.
  - Claude: weekly use 89% -> 90% for batch 4; reviewers 115k + 106k
    (subagent tokens). Logs, diffs, TASK.md: plans\mau-cursor-foreman\lo4\.
- 2026-11-10 (Asus, cont. 150): BUILD 71 LIVE ON ITCH 17:27 (HP's brief 16:50
  under AGENTS.md 1b: phone notice + batch 4, no devlog).
  - 387e3a3 (Claude, S): on a phone or tablet the web build's click line
    gives way to the itch page's own words - picker: "Play on a computer -
    phones and tablets aren't supported. On a phone? Send yourself the link
    to open on your computer.", title: the first sentence; a press does not
    hide it. Detection LanguagePicker.phone_web(): web_android / web_ios
    tags, CSS pointer:coarse, or min(screen w,h) < 600; never off the web.
    9 languages; zh/ja reworded to glyphs the cut faces carry (计算机,
    プレイ, モバイル - the cut lacks 脑 遊 ホ ォ). tests/test_phone_note.gd
    (red first). Fresh review (Sonnet): SHIP.
  - Gates on 387e3a3 (17:19-17:24): TESTS PASSED (with test_old_saves_open);
    RUN_CERT kb, pad, vi, --reload (3 reloads); WALK_AUDIT 19; MOUSE_CERT;
    EXPORT_VERIFIED 17/17; music 6/6.
  - Craft Anything Study (new default pre-push check) on the candidate,
    17:25, 5/5 steps, 0 Claude tokens: research\craft-anything-forge-v71-1011.
    Its 390 px shot still shows the click line - it narrows a desktop
    Chrome (fine pointer, wide screen), not a phone. The phone path checked
    in the app's browser emulating a phone (Android UA, pointer coarse,
    375x812): the picker shows the page's two sentences (tiny: the whole
    game is 375 px wide). Not checked on a real phone.
  - butler 17:27 html #2346608, 17:28 windows #2346610, both 71; zips in
    builds.md row 71. Logged out: curl 200, "Version 71", embed 1024x576;
    app's browser: picker (click line, desktop) -> English -> title without
    the line -> Enter -> Bay C, ACTIONS 0/7, Ilyan's first line
    (side-session-notes\local_ff8a10b4…\build71-live-shift1-first-line-
    logged-out-1731.jpg). itch answered 429 once at 17:29; a retry worked.
  - tests/fixtures/checkpoints/build71.json written by 71's own source
    (lo4\gen_fixture.gd; byte-identical to build70.json: the save format did
    not change); test_old_saves_open RELEASED += 71.
- 2026-11-10 (Asus, cont. 151): OSS ITEMS 12 AND 13 (S, Claude), not on itch.
  - c39317d item 12: the case board's row says "[CLICK] pin or unpin" while
    the mouse is in use. InputGlyphs.mouse (a mouse press sets it; a key, a
    pad button or a held stick clears it; motion does nothing), KeyHintRow
    draws CLICK as a cap, case_board joins the glyph group. 9 languages =
    each key row with CLICK for ENTER. tests/test_board_click_hint.gd (red
    first). Fresh review: SHIP + one real minor (a stick waking the pad left
    mouse on) - fixed, and its test case fails without the fix. Seen in a
    real window: side-session-notes\local_ff8a10b4…\item12-board-hint-click-en.png.
    Still open in 12: a mouse_filter audit test.
  - f5b1a9e item 13: tests/test_banned_terms.gd - "duty route" and
    "ACTION n" in ui.pot and content/*.json (+copy); the matcher is checked
    on samples. Still open in 13: a per-box character limit (longest lines
    485 / 512 chars: a decision) and "verbs match in three places".
  - Gates on f5b1a9e (17:37-17:42): TESTS PASSED; RUN_CERT kb, pad, vi,
    --reload; WALK_AUDIT 19; MOUSE_CERT; music 6/6. Not exported: build/
    keeps build 71 (live).
  - Item 3, measured 17:42-17:46 (docs/store/web-load-size.md, "Timed in a
    browser"): build 71 gzip-served by tools/serve_web_throttled.py with one
    shared bandwidth cap, in the app's Chromium on the Asus; first frame =
    the loading overlay gone. No cap 3.2 s; 10 Mbps 20.3 s; 3 Mbps 56.0 s;
    the engine starts 2-4 s after the last byte (the size-only estimate said
    15 s at 10 Mbps). One run each; latency and itch's CDN not modelled.
  - Item 13, second part: tests/test_duty_words_match.gd - each duty's
    COMMIT prompt opens with the duty's label, in the source and every
    content overlay (90/90 pairs); a vi label changed by hand fails it.
    Full suite TESTS PASSED after it. Left in 13: a per-box character limit.
  - itch page as a phone sees it (app's browser emulating Android, 17:50):
    "Version 71", itch's own "This game is not designed to run on your
    device ... or you can try to run it anyway", and the page's "Play on a
    computer - phones and tablets aren't supported" line. Run game opens a
    full-screen layer the pane could not show ("Restore game"), so the
    in-game phone line on itch mobile is not checked (it is checked on
    localhost, 17:26). Shot: side-session-notes\local_ff8a10b4…\
    build71-itch-page-emulated-phone-1752.jpg.
  - Item 12 audit (read-only subagent, 17:55; table in FORGE-BACKLOG-TU-OSS
    item 12): MOUSE_CERT covers the board, report and final choice; the
    language picker, title menu and credits corner, credits panel, chapter
    card, pause/settings and the COMMIT chip had no real-click check. Mouse-
    only branches: board tabs, report card pick, pause menu (sets selected
    directly, right-click = back). Title hover selects rows; board, picker and
    report do not.
  - MOUSE_CERT now opens the shift by a real click on the title's BEGIN
    SHIFT ONE row (was main._dismiss_title()): PASSED; with the click's
    _activate_title_choice() removed from main.gd it FAILS on that line
    (main.gd restored from git).
  - MOUSE_CERT also clicks the language picker (a picker over the game, as
    Main shows it): first click on Español selects and chooses nothing,
    second click chooses "es"; PASSED. With the old one-click-chooses bug put
    back in language_picker.gd it FAILS both lines (file restored from git).
  - MOUSE_CERT also clicks the settings (opened over the title): a click on
    the second row selects it; a right click closes them as ESC does.
    PASSED; with the right-click branch disabled in pause_menu.gd it FAILS
    that line (restored from git).
  - a9c3752 MOUSE_CERT: a click on the title's credits corner opens the
    credits, a click anywhere leaves them; fails with the click-to-leave
    removed from credits_panel.gd (restored). The front-screen checks run
    once before the title click. Still without a click check: chapter card,
    COMMIT chip.
  - Fresh review of the cert and string tests (Sonnet): FIX, minors, all
    taken: the picker check now compares with LANGUAGES[row]'s code (it
    compared the picker with itself) and says it does not cover Main's
    routing to the picker (configure_for_test turns it off);
    test_banned_terms reads wrapped msgids, walks content/ at any depth and
    bounds its counts near today's (232 msgids, 916 story strings).
    MOUSE_CERT PASSED, TESTS PASSED after.
  - MOUSE_CERT commits the first action by a click on the COMMIT plate's
    ENTER chip (E at seal C-17 via _on_interaction_requested, words out, past
    the open guard): plate answered, actions 0 -> 1; PASSED. With the chip
    branch removed from dialogue_panel.gd it FAILS both lines (restored).
    itch: no calls after 17:52 (HP 18:08: itch answers 429/403 to the Asus
    until 11/11 09:00).
  - MOUSE_CERT clicks a shift's card (presented as Main presents it; Main's
    card flow is off under configure_for_test, not covered): a click lifts
    it; fails with the click removed from chapter_card.gd (restored). Every
    surface in the audit table now has a real-click check, except Main's own
    routing to the picker and the card.
  - Second fresh review (chip + card): SHIP, one latent hang (a plate whose
    hold beat never ends would loop the chip step; the cert has no timeout).
    Bounded: CHIP_TICKS_MAX 120, then FAIL "the commit plate settles"; with
    is_revealing() forced true it FAILS instead of hanging (restored).
    Review rounds for the cert work: 2 of 2.
  - NEXT itch push (HP 18:25): carries c39317d (CLICK on the board row; the
    rest of cont. 151 is tests/tools). Before it, run
    AI-Automation\plans\craft_prepush.ps1; not before 11/11 09:00 (itch
    blocks the Asus). HP takes the load timings to Minh as a hypothesis for
    strangers leaving, not a finding.
- 2026-11-11 (Asus, cont. 150): PROGRESS CODE FP1; MUSIC AFTER THE TITLE ON
  THE WEB; TENSION TRACKS OUT OF THE EXPORT. Pushed to GitHub, not on itch.
  - c162c2b (Cursor grok-4.7-high, batch 5; composer-2.5 ran the same task and
    was not merged): progress.json keeps the furthest milestone (0 none ...
    7 ending, never lowered) and a code_salt; the pause menu and the title's
    SETTINGS show "PROGRESS CODE: FP1-XXXX-XXXX" + the existing "Stopping
    here is fine..." line. FP1 = version 3, tag FORGE-P-1:. ja string uses
    進行コード (the subset font has no 捗; fontTools and the full Fusion Pixel
    fonts are not on the Asus). Test tests/test_progress_code.gd.
  - dddeafe: export_presets exclude tension_low/high.ogg (unplayed since
    84936f4). Web pck gzip 8.90 -> 7.61 MB.
  - c863a18 (composer-2.5): the 4 music tracks ship as build/web/music.pck
    (preset "Web Music"; export it with `--export-pack "Web Music"
    build/web/music.pck` after the Web export); scripts/app/music_pack.gd
    fetches it after the title (cached in user://music.pck) and starts the
    music; silent until then. Windows keeps the music inside. Web download
    before the first frame 19.1 -> 14.1 MB gzip. music.pck is 6.6 MB because
    the exporter adds the engine's ICU data again (follow-up). verify_export
    loads a music.pck beside the pack. check_completion_code.py reads FP1.
  - Gates on c863a18: TESTS PASSED; RUN_CERT kb, pad, vi, --reload;
    WALK_AUDIT 19; MOUSE_CERT; EXPORT_VERIFIED 17/17. build/ holds this
    candidate (index.pck + music.pck); build 71 is backed up in the session
    scratchpad build-backup-b71. Before the next itch push run
    plans\craft_prepush.ps1; the push must upload music.pck with the web zip.
  - Official Godot 4.7.1 (WinGet) has no Fallback text server, and its web
    export always packs icudt_godot.dat (include_text_server_data=false,
    text_driver=Fallback and exclude_filter all tried). Custom web template:
    toolchain installed in WSL (research\ca-ngay-2026-11-11\web-template\
    INSTALL-LOG.md), not built yet.
- 2026-11-11 (Asus, cont. 151): THE WEB PRESET USES A FORGE-SIZED ENGINE
  (custom template). Pushed to GitHub, not on itch.
  - Template C:/Users/minhn/dev/godot-templates/forge-web-4.7.1-2d-nothreads-
    release.zip (md5 aadeea047a2951ada77b31fb7cff38b8, README.txt beside it):
    Godot 4.7.1-stable template_release, threads=no, disable_3d=yes,
    optimize=size_extra, 37 of 58 modules off; ICU text server (text_server_adv)
    and navigation_2d KEPT. Built in WSL ~/projects/godot-web-template with
    research\ca-ngay-2026-11-11\web-template\build-adv-nav.sh (log in
    INSTALL-LOG.md). Not on this machine = the Web export fails: rebuild it
    with that script, or clear custom_template/release to use the stock one.
  - Two dead ends, kept for whoever tries again: a Fallback-only template
    shows NO text at all (also with text_driver="Fallback"); dropping
    navigation_2d gives 6,300+ console errors (TileMapLayer navigation).
  - Web download before the first frame (gzip -9): wasm 6.90 + index.pck 3.84
    + js 0.06 = 10.8 MB (stock template 14.1; build 71 on itch 19.1).
    music.pck 6.54 MB gzip still carries ICU (follow-up).
  - Every node/resource type in scenes and scripts is a core 2D class (no 3D,
    nothing from a dropped module); 38 of 39 textures are lossless.
  - Gates with the template (12:21-12:26): TESTS PASSED; RUN_CERT kb, pad, vi,
    --reload (3 reloads); WALK_AUDIT 19; MOUSE_CERT; EXPORT_VERIFIED 17/17.
    These run on the stock Windows binary - only the browser runs exercise
    the template itself.
  - Browser at localhost (app's browser): vi run - dialogue, case board, pause
    menu, code FP1-SG5H-12C5 decodes to BOARD_OPENED/shift 1/vi; ja run -
    paragraph wraps with no line opening on 。or 、, pause menu 進行コード
    FP1-RH0N-2NC5 decodes to BEGAN/shift 1/ja; pt-BR title and first line
    show their accents; music.pck fetched only after the title; 0 console
    errors. Not heard by ear. In this font at 1x, G and 6 look alike.
- 2026-11-11 (Asus, cont. 152): BUILD 72 LIVE ON ITCH 14:19 (Minh's "Cho đẩy
  bản 72" in chat after the checks in cont. 151; no devlog).
  - Build 72 = d993c6f: FP1 progress code (c162c2b), tension tracks out
    (dddeafe), music.pck after the title (c863a18), board CLICK hint
    (c39317d), custom web template (d993c6f).
  - craft_prepush 12:54 with -LiveUrl (no itch.io page call): ĐẠT, Study 4
    widths with no sideways scroll, first screen 0 of 368,808 pixels differ
    from 71 (research\ca-prepush-1111-125420). Fresh verifier (Sonnet):
    0 of 410 classes the template drops are used by the game.
  - Music md5 6/6 (sources). Zips pushed as files (build/store/; 71's moved
    to build/store/71/); the web zip holds 10 files incl. music.pck.
    butler 14:16 html #2353847 (patch 7.85 MiB), 14:19 windows #2353864
    (patch 610 KiB), both 72, both processed (butler status 14:20).
  - Logged out: curl 200, "Version 72", embed 1024x576; frame
    html-classic.itch.zone/html/19193285-2353847; music.pck there answers
    200. App's browser: picker -> English -> SHIFT ONE card -> Bay C,
    ACTIONS 0/7, Ilyan's first line (side-session-notes\local_ff8a10b4…\
    build72-live-shift1-first-line-logged-out-1424.jpg). Music not heard.
  - tests/fixtures/checkpoints/build72.json from 72's own source
    (byte-identical to build71.json: checkpoint format unchanged);
    test_old_saves_open RELEASED += 72; TESTS PASSED.
  - Real people (handover 11:40, not rechecked to spare itch): 0 FRG, 0 FS1;
    at most ~8 strangers have played on itch.
- 2026-11-11 (Asus, cont. 153, Game Lab on Fable 5.2): READINESS REVIEW FOR
  CLOSING THE OPEN BETA (HP's brief; result in AI-Automation\research\
  ca-ngay-2026-11-11\FABLE-KET-LUAN.md). Verdict: NOT YET - 0 of the 15
  stranger completion codes the 30/11 gate needs; the form still holds only
  the test code (14:35).
  - 5 gates on 3537123 (= build 72's game files), 14:31-14:36: TESTS PASSED;
    RUN_CERT kb, pad, vi, --reload (3 reloads); WALK_AUDIT 19; MOUSE_CERT;
    EXPORT_VERIFIED on the shipped files (zip hashes equal builds.md row 72).
    First-frame download re-measured: 10.80 MB gzip.
  - ad1408a (Cursor composer-2.5, batch 7, 95 s, hidden tests green on the
    first run, fresh review: pass): tools/check_completion_code.py counted an
    FP1 progress code in SUMMARY valid= (the gate count) - now progress=;
    repair() recovers one mistyped look-alike character (G/6 B/8 S/5 Z/2 D/0
    Q/0) when exactly one candidate validates, line marked REPAIRED, counted
    in repaired=. Tests: python -I tools/test_check_completion_code.py. The
    game is untouched.
  - Stranger-eye pass (fresh subagent, live build 72, 1366x640): shift one
    done in 11.7 min; page 1,007 words with 125 words of beta/code/form
    before the story; form 20 questions though the page says "short form";
    the room sign says AUDIT where the text says "cargo terminal" (real);
    the clipped COMMIT prompt and the 3 s SUBMIT re-press are most likely
    the harness (frames frozen) - not reproduced.
  - Drafts, NOT applied (need Minh's OK): page top with the story first,
    66-character short description, form split in two parts
    (FABLE-NHAP-TRANG-VA-FORM.md beside the verdict).
- 2026-11-11 (Asus, cont. 154): SHIFT ONE'S CLOSING CARD SAYS SHIFT TWO IS
  NEXT (Minh's choice via HP, option 2 of research\ca-ngay-2026-11-11\
  ITCH-DONG-DAU-NHAP.md). In the repo, not on itch: ships with the next push
  after craft_prepush.
  - main.gd SHIFT_ONE_CODE_HINT is now "Shift two is next. Paste this code in
    the feedback form on the game's page." (was "Stopping here is fine: ...",
    which invited a stop where most strangers are). The pause menu's
    PROGRESS_HINT (pause_canvas.gd) keeps the old text and msgid; ui.pot's old
    entry now points at pause_canvas.gd. 8 translations given by Claude,
    reusing each .po's own words for shift two and the feedback form; zh/ja
    only use characters the cut faces already carry. No right/wrong hint
    (the verdict-at-dawn design of faults 8 and 9 stays).
  - Batch 8 (Cursor grok-4.7-high, 159 s, 40k in / 7k out, first try):
    plans\mau-cursor-foreman\lo8. Hidden test tests/test_shift_one_next.gd
    (red on 7497e76 with 15 failures, green after). Fresh review (Sonnet): SHIP.
  - Gates on the working tree 15:05-15:10: TESTS PASSED; RUN_CERT kb, pad, vi,
    --reload; WALK_AUDIT 19; MOUSE_CERT; export into the scratchpad (build/web
    held build 72 for the Fable session's full web run until 15:50);
    EXPORT_VERIFIED 17/17; check_translations 234/234 in all 8 languages.
    Card captured in vi, fr (longest, one line) and ja (two lines): lo8\
    lo8-card-*.png.
  - Web build played end to end on localhost (subagent, app browser, 512
    inputs, 14:34-15:13): all 3 shifts to an ending (accept_command, 3/3 true;
    the tester's Enter taps took the first final choice); codes read off the
    screen all decode (FP1 x3, FS1-K01A-T37W, FRG-9G0H-RCVB); reload mid
    shift 2 at 5/7 continues there; 0 console errors.
  - 3c3d3b3 (Cursor composer-2.5, batch 7b, in the worktree
    C:\Users\minhn\dev\forge-wt-arm because the main checkout held batch 8's
    uncommitted work): report_panel._process disarms on the frame the 3 s
    two-press window ends, so the bar no longer keeps saying "ENTER again to
    SUBMIT" while a slower ENTER only re-arms (both web testers met it; a
    player slower than 3 s per press could never file). ARM_MS and the
    two-press rule unchanged. Test tests/test_report_arm_expiry.gd; fresh
    review: ship; all 5 gates 15:17-15:23 before the rebase onto 7331cdf,
    TESTS PASSED after it. Not on itch: goes with build 73.
  - Found, not fixed (need new strings in 9 languages or art): the board's
    footer says "ENTER pin or unpin" on the FILE tab too (case_board.gd:73);
    the room sign reads AUDIT where the text says "cargo terminal".
- 2026-11-11 (Asus, cont. 154, Game Lab on Fable 5.2): BUILD 73 LIVE ON ITCH
  15:47 (HP: the SUBMIT bar fault blocks players; Minh's "Đẩy build 73" in
  this session; no devlog).
  - Build 73 = 8844cfd: 3c3d3b3 (the report's bar goes back when its 3 s
    window ends), 7331cdf (batch 8: shift one's closing card says shift two
    is next), ad1408a (tool only). All 5 gates on 8844cfd 15:29-15:35 in the
    worktree C:\Users\minhn\dev\forge-wt-arm (TESTS PASSED, RUN_CERT kb, pad,
    vi, --reload, WALK_AUDIT 19, MOUSE_CERT, EXPORT_VERIFIED); music md5 6/6;
    craft_prepush 15:35 with -LiveUrl: ĐẠT, 0 pixels differ from 72
    (research\ca-prepush-1111-153542). Zips pushed as files from the
    worktree's build/store (hashes in builds.md row 73).
  - butler 15:37 html #2354207 and windows #2354210, both 73.
  - MY MISTAKE, live for about 8 minutes (15:39-15:47): I fetched
    index.pck / index.wasm / music.pck on the new frame path with GET while
    itch still answered {"status":"extracting"}. Each got a 404 that
    Cloudflare cached (cf-cache-status HIT, max-age 2677922 s), so the page's
    frame 19193285-2354207 showed "Failed loading file 'index.pck'" although
    the files were there (a ?cb= query answered 200). Fix: pushed the same web
    zip again 15:46 -> html #2354253 (new path, version still 73).
  - RULE for every push from now on: after butler, poll only
    <page>/html_url/<upload>?sig=... until it names the new build; probe the
    game files with HEAD (not cached), never GET, before the frame is
    announced; then load the frame in a browser.
  - Checked logged out in the app's browser 15:48-15:49: itch page "Version
    73", frame 19193285-2354253, 1024x576, wasm / pck / music.pck all 200,
    title with BEGIN SHIFT ONE and the click line; a save left by build 72
    opened on CONTINUE SHIFT TWO (research\ca-ngay-2026-11-11\
    build73-live-title-logged-out-1549.jpg; the broken state:
    build73-loi-404-cache-1546.jpg).
  - NOT DONE: tests/fixtures/checkpoints/build73.json and RELEASED += 73 in
    test_old_saves_open (lo4\gen_fixture.gd makes it; the checkpoint code is
    unchanged since 72). build/ in the main checkout still holds 72; 73's
    files are in the worktree's build/.
- 2026-11-11 (Asus, cont. 155, Game Lab on Fable 5.2): FAULT SWEEP BY PLAYER
  TYPE on the web build 73 (HP's brief, 17:25). Real people playing in this
  sweep: 0 - every run was a subagent on localhost, so itch's counts did not
  move. Notes and evidence: AI-Automation\research\ca-ngay-2026-11-11\
  quet-loi\ (QUET-LOI-TOM-TAT.md first).
  - 1ef5721 (Cursor grok-4.7-high, batch 9, plans\mau-cursor-foreman\lo9):
    a left click in the room, nothing open, holds the key strip 8 s; a left
    click on the ESC pair of the pause footer, the board's hint row and the
    report's header does what ESC does (resume_at / close_at / back_at).
    Test tests/test_mouse_answers.gd (red with 7 failures). Fresh review:
    ship; debt: _key_pair_rect is copied in case_board.gd and
    report_canvas.gd and belongs in key_hint_row.gd.
  - 0aad546 (Cursor grok-4.7-high, batch 10, lo10; the run timed out at
    1500 s after writing the file): the commit plate widens to 600 px, then
    wraps, and keeps its cost line 4 px clear of the keys. Measured before:
    231 of 648 plates (9 languages x every commit question x 3 text sizes)
    cut the question or had ENTER on the cost words - English too
    ("...into your", "shift log?" lost). Test tests/test_commit_plate_fits.gd.
    Fresh review: ship; debt: unreachable clamps at the end of
    _layout_plate. Japanese and Chinese were measured without the game's
    fallback fonts (a standalone panel); not checked by eye in the game.
  - Gates on the working tree 20:51-20:57 (worktree forge-wt-arm, branch
    sweep/blockers-1111): TESTS PASSED; RUN_CERT kb, pad, vi, --reload;
    WALK_AUDIT 19; MOUSE_CERT; EXPORT_VERIFIED 17/17. The worktree's build/
    now holds this export (a build 74 candidate); NOT pushed to itch, no
    craft_prepush run, build 73 is still what is live.
  - Probes kept with the notes (not in the repo): monkey.gd.txt (random keys
    and clicks at a human pace, a calm ESC/ENTER rescue every 150 inputs:
    3 runs x 3000 inputs, 0 stuck, 0 script errors, shallow coverage) and
    reach_map.gd.txt (where E reaches around each fitting: front and sides
    of the terminal and the CCTV monitor, not the terminal's east side).
  - Found, not fixed: the desk signed AUDIT is "CARGO TERMINAL" in every
    hint (two testers did not connect them; Minh to choose words or sign);
    ENTER five times on the report files it (the second press has no
    minimum gap); a double click on the board's FILE bar opens the report
    and picks the middle card; mashing ENTER passes the end-of-shift card
    and its FS1 code; a canvas that loses focus says nothing; "ONE OF TWO"
    at the terminal took both (grading: left alone). The last five come
    from the Japanese masher run and were not reproduced by hand.
  - Not checked: the itch page at 1280x585 and a click outside the frame on
    itch; one sighting of the game drawn 1.25x too large after the frame
    changed size while the engine started (not repeated on reload).
- 2026-11-11 (Asus, cont. 156, Game Lab on Fable 5.2): SWEEP, SECOND ROUND
  (HP 21:05: Minh chose words over the sign; reproduce the masher run's
  three faults first). Real people playing: still 0 in this sweep.
  - Reproduced on a17f7e0 before any fix: five real ENTER presses in 6 ms
    filed the report; shift one's code card was gone after 2 presses; the
    web export sends WM_WINDOW_FOCUS_OUT on the canvas's blur and the game
    only saved on it.
  - 5d4a79f (Cursor grok-4.7-high, batch 11, plans\mau-cursor-foreman\lo11):
    report_panel.ARM_SETTLE_MS 300 - the filing press waits that long after
    the last filing press while armed, an earlier one restarts the wait, the
    3 s window is not extended; dialogue_panel.hold_dismissal(msec) holds a
    line once its words are out and Main asks it for the card with the FS1
    code (CODE_CARD_HOLD_MS 1500). The second-press-moves-on rule stands for
    every other line. Test tests/test_mash_guards.gd. Adjusted to the new
    rule: test_mouse_report, test_report_refusal (a wait before the filing
    press) and both certified-run tools (OS.delay_msec before it; the
    reviewer showed playtest_mouse clicked twice in one frame).
  - a93ef12 (batch 12, lo12): the fitting under the AUDIT sign is shown as
    AUDIT TERMINAL (scene display_name, ui.pot, 8 .po; the sign's word kept
    in Latin capitals: MAY TRAM AUDIT in vi, AUDIT-TERMINAL in de, and so
    on). The story's three "Cargo terminal" labels in chapter_1.json stand.
    Test tests/test_audit_terminal_name.gd. Wording not yet read by a
    native-language reviewer.
  - Batch 14 (lo14, this commit's parent): on the web, while the canvas is
    without the focus, the title's own line (LanguagePicker.WEB_NOTE) stands
    on a plate at the top over whatever is up (CanvasLayer FocusNote, layer
    128), and goes on FOCUS_IN. One fix round: the first version drew it in
    the engine's default font; now the project theme's (shots in en, vi, ja,
    zh_CN: research\ca-ngay-2026-11-11\quet-loi\dong-nhac-mat-tieu-diem.png).
    Test tests/test_focus_note.gd. Review: no functional fault; debt: font
    size 12 named twice, a few unreachable guards, a nested class in
    main.gd. NOT checked in a real browser (FOCUS_IN on a hidden tab, a page
    that loads unfocused).
  - Fresh reviews: batch 11 fix (the two tools), batch 12 ship, batch 14
    cleanups only. Gates 21:39-21:45 on a93ef12 and 22:00-22:07 with batch
    14: TESTS PASSED; RUN_CERT kb, pad, vi, --reload; WALK_AUDIT 19;
    MOUSE_CERT; EXPORT_VERIFIED 17/17. The worktree forge-wt-arm's build/
    holds that last export: the build 74 candidate. NOT on itch; no
    craft_prepush yet; Minh's OK for the push is to come in this session.
  - The "drawn 1.25x too large" sighting of cont. 155 was the screenshot
    tool: the factor is 1024/800 (its frame), and the game's GL viewport
    read 1280x720 on a 1280x720 canvas while it showed.
  - MY MISTAKE 21:26: I wrote my batch's TASK.md and run script into
    plans\mau-cursor-foreman\lo13, which the other Game Lab session had
    made six minutes before, and overwrote its two files. Told it at once;
    it wrote them again from its context. My batch moved to lo14. Rule: list
    a batch folder before writing into it.
  - Left from the masher run, not done: a double click on the board's FILE
    bar still opens the report and picks a card (it can no longer file);
    "ONE OF TWO" at the terminal takes both (grading: Minh's).
- 2026-11-11 (Asus, cont. 157, Game Lab on Fable 5.2): BUILD 74 LIVE ON ITCH
  22:47 (Minh's "Đẩy build 74" typed in this session; no devlog). Real
  people who have played it: 0 so far.
  - Build 74 = de22aff: the sweep's fixes (1ef5721 mouse answers, 0aad546
    commit plate, 5d4a79f mash guards, a93ef12 AUDIT TERMINAL, d6152f6 focus
    line) and the other Game Lab session's ec64138 (follow line on the last
    card; the CrazyGames variant is behind a feature the itch preset does
    not set) and de22aff (export preset only).
  - Gates on de22aff 22:27-22:34 in the worktree forge-wt-arm with the
    machine free: TESTS PASSED; RUN_CERT kb, pad, vi, --reload; WALK_AUDIT
    19; MOUSE_CERT; EXPORT_VERIFIED 17/17. Music md5 6/6. craft_prepush
    22:36 with -LiveUrl: DAT, 0 pixels differ from 73's first screen
    (research\ca-prepush-1111-223430). Zips from the worktree's build/store,
    web zip checked against the gated export (pck, wasm, music.pck, js the
    same); hashes in builds.md row 74.
  - butler 22:40 html #2356405, 22:41 windows #2356411, both 74. Waited as
    the rule of cont. 154 says, one itch call a minute (ready\wait74.py in
    the session scratchpad): butler status ticked 22:43; the page said
    Version 74 at 22:44; html_url answered {"status":"extracting"} at 22:45
    and 22:46 and named 19193285-2356405 at 22:47. Only then HEAD on
    index.html, index.pck, index.wasm, music.pck, index.js: all 200,
    cf-cache-status DYNAMIC. No GET on a game file before the frame was
    announced.
  - Checked logged out in the app's browser 22:48: page "Version 74", Run
    game, frame src html-classic.itch.zone/html/19193285-2356405/index.html
    at 1024x576, the title drew, no console error. Not played past the title
    on the live page; audio not heard; Firefox and Safari not tried.
  - tests/fixtures/checkpoints/build74.json (lo4\gen_fixture.gd on de22aff:
    shift one, two COMMITs) and RELEASED += 74; test_old_saves_open passes.
  - NOT done: the follow line at the foot of the itch page (HP's ask; it is
    a page change, so it waits for Minh's own OK, and the app's browser is
    not signed in to itch).
- 2026-11-12 (Asus, cont. 158, Game Lab on Fable 5.2): ITCH PAGE, FOLLOW
  LINE 00:40 (HP's ask; Minh's "Thêm dòng follow" typed in this session).
  Real people who have played build 74: 0 known (analytics not read since
  the push).
  - One paragraph added at the foot of the page body, above the copyright
    line: "Want to hear about the next game? Follow GSMstudio here on
    itch." (the reviewed wording of GIU-NGUOI-CHOI-NHAP.md, section B).
    Done in Minh's Chrome, signed in to itch, on the project's edit page:
    caret set before the copyright paragraph, the sentence typed, ENTER,
    Save ("Saved"). Nothing else on the edit page was touched.
  - Checked logged out 00:41 (curl of the public page against the copy
    taken at 22:44): the line is there once, between "Made with Godot 4."
    and the copyright line; "Version 74" still shows; the rest of the
    description differs only in blank lines between blocks and in the
    order of two attributes on the form link, both from itch's editor
    writing the HTML again. docs/store/itch-page.md has the line.
  - Tool log: the evening's seven Cursor runs (batches 9 to 14) are in
    NHAT-KY-CONG-CU.csv with ly_do opening "tokClaude=?" (HP's new rule;
    no per-batch count of Claude tokens was kept). No Zed diff shots were
    taken for these batches.
- 2026-11-12 (Asus, cont. 159, Game Lab on Fable 5.2): ITCH PAGE, GAMEPLAY
  GIF FIRST, 12:40 (HP's ask; Minh's "Thêm GIF" clicked in this session).
  Real people: 0 strangers known to have finished build 74; 65 views and 18
  browser plays in 30 days (read 11:21).
  - forge-loop-v2-560.gif (HP's cut of real footage, 6.6 s, 560x315) added
    to Screenshots in Minh's Chrome and moved to first place; the six older
    entries keep their order; Save said "Saved". Checked logged out 12:41:
    seven screenshots, the GIF first, served file byte-identical to the
    source, page text the same. Not watched playing in a browser.
  - One slip, put right before saving: a click on "Move up" landed on a
    neighbour's "Move down" while the list was still moving, and swapped
    two of the old pictures; moved back, and the saved order was checked
    against the copy taken before.
  - The 7 days for views to plays run from 12/11 12:40; read on 19/11.
    docs/store/itch-page.md has the record.
  - From 12/11 the intro video is Game Lab's job (HP hands over; files in
    AI-Automation\research\video-forge-2026-11-12\).
- 2026-11-12 (Asus, cont. 160, Game Lab on Fable 5.2): TRAILER V3 AND ITS
  GIF ON ITCH, 13:06 (HP relays Minh's wish for a better trailer; Minh's
  "Dùng v3" clicked in this session). Real people who have seen v3: 0.
  - forge-trailer-v3.mp4 (30.0 s, 1080p, -15.9 LUFS) in
    AI-Automation\research\video-forge-2026-11-12\: a new Movie Maker
    capture (build/v3cap/capture_v3.gd, ignored; copy beside the video)
    with four pins made on camera and the amber threshold firing on
    camera, the game's Music bus held shut so only its cues are recorded;
    cuts on the measured onsets of the Pixabay track; words in the game's
    pixel font; the game's cues under the music. One fresh-context review
    (the last of two rounds): better than v2, fix then ship; three of
    five points taken, two declined, reasons in BRIEF.md. The fixed cut
    was not reviewed again and nobody has heard it.
  - Its 8 s GIF is first in Screenshots since 13:06, the v2 GIF second;
    checked logged out, byte-identical. The MP4 itself is posted nowhere.
  - No game code changed. tools/capture_trailer_video.gd is untouched.
  - 13:44, Minh's "Xóa GIF v2" clicked in this session: the v2 GIF taken
    off the page (it sat second, a near twin of v3). Checked logged out
    13:45: seven screenshots, v3 first, the six older ones in order.
- 2026-11-12 (Asus, cont. 161, Game Lab on Fable 5.2): BUILD 74'S WEB
  EXPORT PLAYED THROUGH ALL THREE SHIFTS IN A BROWSER, 17:02-17:28 (HP
  relays Minh's "game lab làm tiếp"; one job, chosen for the number "FRG
  codes from strangers", which stands at 0). Real people in this: 0. Read
  16:15: 67 views, 18 browser plays, 0 new codes, 0 comments, 0 followers.
  No game code changed; nothing pushed to itch; no page changed.
  - Why: no browser run, by a person or an AI, had ever gone past the
    start of shift three; RUN_CERT is desktop only.
  - How: build/web (the gated export of 22:34 on 11/11) on localhost with
    tools/serve_web.py, the app's browser at 1024x576, keyboard, English,
    played knowing the answers. Shift three from a save made by a copy of
    tools/playtest_run.gd that stops as shift three opens
    (build/s3save/gen_s3.gd, ignored) and put into the page's IndexedDB;
    then shifts one and two from an empty browser. Notes, shots and the
    save: research\ca-ngay-2026-11-11\quet-loi\CA3-TOI-THE-CUOI-WEB-74.md.
  - Held: all three shifts, the final choice, the ending cards and the
    sign-off; FRG-FG02-KVQ2 and FS1-K00D-ZJP0 read off the screen pass
    tools/check_completion_code.py; a reload mid shift one offers CONTINUE
    SHIFT ONE; USE AUDIT TERMINAL and the whole COMMIT question show; the
    focus line shows on a fresh page and goes at the first click.
  - THE HOLE, from the code to the form (no real person has reached it):
    the game cannot copy the code (no clipboard call anywhere) though its
    card says "Paste it"; the form link on the itch page has no target, so
    it opens over the tab the game runs in (clicked on the live page 17:13,
    signed in as the owner); after a reload the FRG code is shown nowhere;
    SETTINGS shows an FP1 code with milestone ENDING, which the checker
    counts as progress, not as a finished run. The itch frame's allow list
    has no clipboard-write.
  - Proposed, NOT done, Minh's call: on the page, the form link in a new
    tab and "Note it down, then type it" for "Paste it" (whether itch
    keeps target="_blank" is not known); count FP1/ENDING as finished;
    build 75 for the card's own wording.
  - THE 1.25x SIGHTING IS REAL, and cont. 156's "it was the screenshot
    tool" is wrong: at 17:17, right after a viewport change and a reload,
    the game laid everything out 1.25 times too large (duty list, COMMIT
    plate and dialogue cut at the right and bottom) while canvas 1280x720,
    CSS 1024x576, dpr 1.25, GL buffer and GL viewport 1280x720 read the
    same as on the good load that followed. Once in seven loads; one
    deliberate retry did not bring it back. Guess, not checked: the
    stretch is picked from a root size that is stale when the frame
    changes size during boot (settings_service.apply_stretch). Not known
    whether it can happen in itch's fixed frame.
  - One fresh-context verifier ran the five checks again (all agreed) and
    caught three overstatements in the note, since put right. Two spots in
    shift two answer NOTHING IN REACH to a player standing against the
    object (the dosing station from the pipe column; the boundary aisle
    from anywhere but left of the striped post).
- 2026-11-12 (Asus, cont. 162, Game Lab on Fable 5.2): ITCH PAGE, THE FORM
  LINK OPENS A NEW TAB, 19:57 (Minh's "Sửa trang itch" clicked in this
  session; HP's relay of his "duyệt phương án A" at 19:3x was not taken as
  the OK). Real people: 0 strangers known to have finished build 74.
  - Two changes in the description (cont. 161's hole): target="_blank" on
    the feedback-form link, which itch keeps, and "Note it down, then type
    it into the feedback form (opens in a new tab; 8 quick questions" for
    "Paste it into the feedback form (8 quick questions".
  - Done in the editor with real typing over a selection set by script;
    the target attribute and one non-breaking space the typing left were
    set on the node and reached the form's textarea at the next real key.
    Before Save the textarea's text had the fingerprint expected from the
    old page with only the two swaps.
  - Checked logged out 19:58 (same fingerprint, screenshots and Version 74
    as before) and by a click on the live page as the owner: the form came
    up in a second tab, the game's page stayed. docs/store/itch-page.md
    has the record. The page's "Updated" stamp moved to 09:56 UTC.
  - Not done: the game's own "Paste it" lines (build 75, Minh's call);
    whether an FP1 code with milestone ENDING counts as finished (Minh has
    not decided).
- 2026-11-13 (Asus, cont. 163, Game Lab on Fable 5.2): THE COUNT FOR THE
  30/11 GATE TAKES FP1 CODES AT MILESTONE ENDING, 00:25 (Minh left the call
  to Game Lab; his words came through HP, not typed in this session). Real
  people: 0 strangers known to have finished (last read 12/11 16:15).
  - A stranger's form row with no FRG code but a valid FP1 code whose
    milestone is ENDING counts as "reached an ending, which one unknown",
    in a line of its own; the gate is FRG + FP1-ENDING, always written as
    two numbers. By row, columns B and X; two FP1 rows with one salt are
    one browser (the salt is kept in progress.json); an FRG code and an
    FP1 code cannot be tied to one person, so the second number may
    overlap the first. ENDING is recorded when the final choice is
    committed (main.gd, _record_milestone(ProgressService.ENDING)), before
    the ending cards.
  - No code changed: tools/check_completion_code.py already prints
    milestone_name per code; its SUMMARY still has only progress=. The
    rule and the list of studio test codes:
    research\ca-ngay-2026-11-11\quet-loi\SO-NGUOI-THAT-1211.md; the
    decision: thanh-loc-2026-11-08\DECISIONS.md, 13/11. Not yet run on a
    real stranger's row (the sheet has one row, a test code).
- 2026-11-13 (Asus, cont. 164, Game Lab on Fable 5.2 as coordinator only):
  THE NIGHT OF 13/11, 01:54-05:20: A BUILD 75 CANDIDATE AND FIVE MORE FIXES,
  NOTHING ON ITCH (HP relays Minh's order for the night; Fable's weekly
  share stood at 79%, so four Opus leads in turn wrote the specs and hidden
  tests and graded, Cursor wrote all game code, 10 runs, quota not out).
  Real people: 0 strangers known to have finished; nobody played tonight.
  - BUILD 75 CANDIDATE = 2c467e5 (all gates there, 02:52; its export kept
    apart with hashes in the session scratchpad): 308c7e1 the three code
    lines say "Note it down, then type it" for "Paste" in 9 languages (and
    the pause hint gets its # i18n mark, without which the next string
    extraction would have dropped it from 8 .po files); 2c467e5 the FRG
    code is kept in progress.json and shown again in SETTINGS and the pause
    menu (old progress files load; portal builds hide it).
  - On top, TIP CANDIDATE = f7ea0fd (all gates again 04:30-04:37, a
    fresh-context review of 2c467e5..f7ea0fd: nothing found): df757a8 the
    FIRST STEP line comes about 26 s in, not 40; c0c666a the second click
    of a double click on the report picks and files nothing (C-2); 5e09f59
    the board's foot row shrinks to fit at text size 150% (ja was cut; ru,
    es, de, fr, vi overflowed too; the old fit test measured the English
    row in every language); e8952a3 shift two's dosing station and boundary
    aisle answer E where they are drawn; f7ea0fd three UI translation
    lines (de, fr, ru) out of 41 machine-review items.
  - No change: C-5 (five mash patterns leave the FS1 card standing; 30
    presses in 5 s still pass it after 1.7 s, by batch 11's design, and the
    FS1 code is then shown nowhere: Minh's call). The 1.25x picture: one
    mechanism reproduced, in the app's hidden browser pane (no animation
    frames, so the canvas keeps its old size after a viewport change); its
    numbers differ from the 12/11 sighting, so not proved the same; no code
    changed. Story text in translation was not touched: 5 of 9 high items
    confirmed against the English wait for Minh
    (plans\mau-cursor-foreman\lo23\DICH-NOI-DUNG-CHO-MINH.md). The ja
    "This browser..." line is wrong but the cut ja font has no ザ.
  - Seen on the tip's web export on localhost (pieces, not one run): the
    first-step timing, the double click with the mouse (the browser does
    mark it), the ja 150% foot row, both shift-two spots, the FRG code on
    the last card and again in SETTINGS after a reload.
  - Game Lab ran the whole suite itself on 2c467e5 (03:05) and on f7ea0fd
    (05:17): TESTS PASSED. The hidden tests of batches 18-22 were only in
    their batch folders; they are in tests/ from this commit (suite passes
    with them). build/ holds f7ea0fd's gated export; this commit adds
    tests and this note only.
  - Not checked: one unbroken web run of the tip from the first screen to
    the last card; a real Chrome, Firefox, Safari, the itch frame; pad and
    7 languages on the web; the FRG code in the pause menu by eye. State
    and evidence: plans\mau-cursor-foreman\lo16\TRANG-THAI.md and lo17-23.
- 2026-11-13 (Asus, cont. 165, Game Lab on Fable 5.2): BUILD 75 LIVE ON ITCH
  10:36 (Minh's "Đẩy bản cuối f7ea0fd" clicked in this session; no devlog).
  Real people who have played it: 0 so far.
  - Build 75 = f7ea0fd: cont. 164's seven changes (note-it-down wording in
    9 languages, the FRG code kept and shown again in SETTINGS, first-step
    line at 26 s, double click on the report, board foot at 150%, shift
    two's reach, three UI translation lines). Gates on f7ea0fd 04:30-04:37
    (lead 3), the whole suite again by Game Lab 05:17; build/ still held
    that export (index.pck a65c9331...).
  - Before the push: music md5 6/6; tools/package_store_assets.py, both
    zips byte for byte the gated export; craft_prepush 10:30 with -LiveUrl:
    DAT, 0 pixels differ from 74's first screen
    (research\ca-prepush-1113-103031). Hashes in builds.md row 75.
  - butler 10:32 html #2370578, windows #2370580, both 75. Waited by the
    rule (wait74.py, one itch call a minute): status ticked 10:32, the page
    said Version 75 at 10:33, html_url answered extracting twice and named
    19193285-2370578 at 10:36. Only then HEAD on index.html, index.js,
    index.pck, index.wasm, music.pck, the audio worklet: all 200,
    cf-cache-status DYNAMIC.
  - Checked logged out in the app's browser 10:37: Version 75, the frame
    src is the new one at 1024x576, Run game drew the language picker, no
    console error; the form link still opens a new tab; seven screenshots.
    Not played past the language picker on the live page (that click is
    one logged-out view and one play in itch's count).
  - tests/fixtures/checkpoints/build75.json (lo4\gen_fixture.gd on the
    pushed source) and RELEASED += 75; test_old_saves_open passes.
  - Not done: a Zed diff shot for batches 16-22; one unbroken run of 75 on
    the live page; real Chrome, Firefox, Safari. The page's "Paste" is gone
    since 12/11 and the game's since this build, so page and game agree.
- 2026-11-13 (Asus, cont. 166, Game Lab on Fable 5.2 as coordinator): THE O
  KEY OPENS THE FEEDBACK FORM WITH THE CODE FILLED IN, IN THE REPO, NOT ON
  ITCH, 15:50-17:28 (P1 of research\dem-1311\CLAUDE-G15.md; Minh's approval
  came through HP). Real people: 0 strangers known to have finished; the
  numbers have not been read since build 75 went up.
  - 94f42f4 (batch 24, Opus lead, Cursor grok-4.7-high, one run): O, and a
    click on its line, on shift one's closing card (FS1), the last card
    (FRG) and SETTINGS / the pause menu (FP1, with the kept FRG code when
    there is one). Main.form_url builds the one address
    (docs.google.com/forms/.../viewform?usp=pp_url&entry.262892784=<FRG or
    FS1>&entry.1607015164=<FP1>), nothing else is sent. Never on a portal
    build. No pad button: a browser does not count one as the player's own
    action. The "note it down" lines stay. Two new strings in 9 languages.
  - 55ffcfa (fix round 1): in Godot 4.7.1 JavaScriptBridge.eval hands a
    JavaScript true back as the int 1, not a bool, so the game said "O no
    tab opened" after every open that had worked. Game Lab found it by
    trying the export in Minh's Chrome (one window.open call, a window
    returned, the form's tab up with the code in its box, and the footer
    wrong); the lead named the cause from the engine source. Now
    Main.js_said_opened reads the answer. tests/test_form_link.gd and
    tests/test_form_open_answer.gd.
  - Seen in a real Chrome, in a stand-in for itch's frame (a cross-origin
    iframe, 1024x576, itch's allow string, no sandbox; build/frame/, not in
    git): by the lead, all three screens by key and two by mouse open the
    form with the code filled and keep their screen, and a press with no
    user action left gets "O no tab opened"; by Game Lab again at 17:26,
    SETTINGS on the 55ffcfa export. No form was filled or sent.
  - TIP CANDIDATE = 55ffcfa: all gates there (lead, 17:14 export), the
    whole suite again by Game Lab 17:27: TESTS PASSED. A fresh reader found
    the 16 new translation lines right.
  - Not checked: OS.shell_open on the desktop build; the pause menu during
    play in a browser; other languages in a browser; Firefox, Safari; the
    live itch frame. Not fixed, seen in passing:
    scripts/ui/language_picker.gd line 46 compares the same kind of eval
    answer with true, so its phone check very likely always says no.
- 2026-11-13 (Asus, cont. 167, Game Lab on Fable 5.2): BUILD 76 LIVE ON ITCH
  18:46 (Minh's "Đẩy build 76" typed in this session; no devlog). Real
  people who have played it: 0 so far.
  - Build 76 = 55ffcfa: build 75 plus the O key that opens the feedback
    form with the code filled in (cont. 166). Gates on 55ffcfa by the lead
    (17:14 export, index.pck ffde10bb...), the whole suite again by Game
    Lab 17:27.
  - Before the push: music md5 6/6; both zips byte for byte the gated
    export; craft_prepush 18:39 with -LiveUrl: DAT, 0 pixels differ from
    75's first screen (research\ca-prepush-1113-183932). Hashes in
    builds.md row 76.
  - butler 18:41 html #2373147, windows #2373148, both 76. Waited by the
    rule (one itch call a minute): status ticked 18:42, the page said
    Version 76 at 18:43 (fetched logged out: the note-it-down line, the
    form link's new tab and seven screenshots all there), html_url named
    19193285-2373147 at 18:46; then HEAD on six files: all 200.
  - ON THE LIVE PAGE, in Minh's Chrome signed in as the owner, 18:48: Run
    game drew the title in the new frame; SETTINGS showed O open the form;
    one real press of O opened the Google form in a second tab with
    FP1-R01S-KGC6 in its progress-code box, and the game's tab stayed on
    SETTINGS still saying O open the form. The form was not filled or
    sent. This is the first check of the key inside itch's own frame. Not
    tried there: the two cards, the mouse, a logged-out browser running
    the game, Firefox, Safari, the Windows build.
  - Seen there: at a 1536-wide window itch's own floating buttons (Add To
    Collection, the jam link) lie over the frame's top right corner and
    cover the end of the PROGRESS CODE in SETTINGS.
  - tests/fixtures/checkpoints/build76.json and RELEASED += 76;
    test_old_saves_open passes.
  - THE GATE FOR THIS KEY (Minh, through HP): 7 days from 13/11 18:46. If
    itch shows 15 or more plays in them and the sheet still has 0 codes
    from strangers, stop spending on measuring. Read on 20/11.
- 2026-11-14 (Asus, cont. 168, Game Lab on Fable 5.2): THE O KEY SEEN ON THE
  LIVE PAGE ON ALL THREE SCREENS; THE PHONE CHECK'S EVAL ANSWER FIXED IN THE
  REPO; A STUDY OF HOW LONG BROWSER PLAYERS PLAY, 16:54-18:10 (HP relays
  Minh's order for the afternoon). Real people, read 17:41: 0 strangers'
  codes (0 FRG, 0 FP1 at ENDING, 0 past shift one; the sheet still holds
  the one test row); itch 30 days 88 views, 23 browser plays (+21, +5
  since 12/11 16:15), 0 comments, 0 ratings; at most 4 of the new plays
  can be strangers'. Nothing pushed to itch today.
  - Build 76 on the live page, Minh's Chrome signed in as the owner (an
    Opus agent; notes and 18 shots in
    research\ca-ngay-2026-11-11\quet-loi\P1-TREN-ITCH-THAT-1411.md):
    inside itch's frame, shift one played to its closing card with quick
    key presses (about 40 minutes: the browser tool cannot hold a key);
    O by key and by mouse on that card, and by mouse in the pause menu,
    each opened the form in a second tab with the screen's code in its box
    and left the game's screen as it was. The last card the same by key
    and by mouse, but on the frame's own files opened as a page, not
    inside the frame. No form filled or sent. Owner plays do not show in
    itch's count (0 plays listed for 14/11).
  - The agent's NEW GAME erased a save that sat in that Chrome's frame
    storage: Vietnamese, start of shift one, no action logged (progress
    code milestone NONE); whose it was is not known. The game there is
    now in English with a shift-one-filed save.
  - Measured on the live page logged out: itch's fixed buttons at the top
    right (the jam badge is the widest) lie 117 px into the frame at a
    1366-wide window, 69 px at 1536, 0 at 1920, when the page is scrolled
    so the frame's top is under them; the agent's shots show the end of
    the duty row "File the report" covered.
  - 8b7c236 (batch 25, Opus lead, Cursor composer-2.5): the same
    eval-returns-an-int fault as cont. 166 sat in
    language_picker.phone_web (`hint == true`: a script error on every
    desktop web load, shown by a one-line run here). One reader now,
    SettingsService.js_true, for all three eval sites;
    tests/test_eval_answers.gd. All gates by the lead; the whole suite
    again by Game Lab 18:01: TESTS PASSED. TIP CANDIDATE = 8b7c236, not on
    itch. Since the fix the coarse-pointer / narrow-screen half of the
    phone check answers for the first time: the lead saw the phone note on
    a first load in the app's zero-size pane; not tried on a real phone.
  - C-5's remainder (30 presses in 5 s pass shift one's card): left as it
    is. With the O key on the card and the progress code in the pause menu
    and SETTINGS a player who mashes past loses nothing that is counted.
  - Shift one asks 91 words on two cards of a new player before control.
  - Market study (three Sonnet readers, one Sonnet adversary, Game Lab
    reopened six sources): research\thi-truong-forge-2026-11-14\BAO-CAO.md.
    Nobody publishes a finish rate for a free 40-60 minute click detective
    game in a browser. Web portal sessions are mostly 30 minutes or less
    (Poki 2026 survey, CrazyGames); where drop-off was counted it is at
    the start; commenters on ten comparable itch games mostly say they
    stop for being stuck, bugs and lost saves; pace or length is named
    twice. Two of five draft claims fell to the adversary, and a fresh
    reader then caught four kinds of fault in the report's first version
    (since put right, not read a second time). For the 30/11 gate: at
    10-30% finishing, 15 finishers needs 50-150 starters; Forge has 23
    plays in 30 days. The study does not show that length is harmless.
  - `C:\Users\minhn\Game Lab` made (a junction project-forge to this
    repo's main checkout) and pinned to Quick access, with the shop
    folder under its new name.
- 2026-11-14 (Asus, cont. 169, Game Lab on Fable 5.2): BUILD 76 PLAYED TO
  THE LAST CARD INSIDE ITCH'S OWN FRAME, AND THE CRAZYGAMES ZIP REBUILT
  FROM MAIN, 18:10-19:13 (HP's two jobs). Real people: 0 strangers' codes
  (read 17:41); CrazyGames 0 plays, nothing submitted.
  - Three Opus agents in turn, in Minh's Chrome as the owner, continued the
    frame's own save with quick key presses (the browser tool cannot hold
    a key: shift two took 29 minutes and about 150,000 presses) through
    shifts two and three to THE RECORD CLOSES at 19:10. There, one press
    of O and one click on its line each opened the form in a second tab
    with the card's code in its box (FRG-FG1R-7P0D, full_run by the
    checker); the itch tab kept the card; the focus line came up because
    the new tab took the focus. No form filled or sent. Notes and shots:
    quet-loi\P1-TREN-ITCH-THAT-1411.md ("Lần 2", "Lần 3"). So every
    screen with the key has now been seen inside the live frame. Still
    not checked: a submitted row arriving in the sheet.
  - On the way: in shift three the character stood stuck on a small box
    under the clearance console (thousands of S, A, D presses did not move
    it; the next agent got out); on the board a mouse click selects and a
    second click a second later pins, two fast clicks pin and unpin.
  - CrazyGames: project-forge-crazygames-web.zip rebuilt 18:13 from
    origin/main 15e740b by the steps of research\dem-1311\G17-KE-HOACH-CG.md
    (10 files, 38,343,593 bytes unpacked, sha256 73cec79a...; the de22aff
    zip kept under another name). Gates 1-9 and 11 passed by the agent
    (suite, export, verify, no outside address in index.html, four frame
    sizes with no code, no form key and no display row, the last card with
    no FRG and no follow line); gate 10 in part (Continue returns to the
    shift, not to the spot); the 7.3 s to the title was measured in the
    app's hidden pane with the frame-timer workaround, so it is not a real
    browser's number. Game Lab checked the zip's files and hash itself.
    Record: research\dem-1311\G17-KET-QUA-DUNG-1411.md. Not submitted;
    what blocks it is Minh's: a friend finishing, the six boxes.
  - 19:2x, Minh's "Chờ gộp lô dịch" clicked in this session: 8b7c236 is
    NOT pushed to itch on its own. The next itch build waits for the
    translation branch dich-cao-75 (Game Lab 2's; Minh has yet to choose
    its variant a or b) and goes up with it, after the gates on the
    merged tip. Build 76 stays live.
- 2026-11-15 (Asus, cont. 170, Game Lab on Fable 5.2): THE TRANSLATION
  BRANCH MERGED (VARIANT B), TIP CANDIDATE 6333c35 FOR BUILD 77, NOT ON
  ITCH, 15:30-16:00 (Minh's "tiếp tục tiến trình project forge" and his
  "Trung tính (b)", both in this session). Real people, read 15:30: 0
  strangers' codes; itch 30 days 89 views, 23 plays, none on 14/11 or
  15/11; 7-day impressions 327 (670 on 12/11). The 20/11 alarm (under 50
  plays: add channels) stands to fire.
  - 6333c35 = 8b7c236 + dich-cao-75 at 93e1740 (Game Lab 2's branch: 13
    lines in 9 translation files, es / pt_BR / fr / ja; Adeyemi's title in
    es and pt_BR in gender-neutral words, Minh's choice). Merged clean by
    an Opus agent; all gates there, RUN_CERT also in es, pt_BR, fr and ja;
    a fresh reader found no wrong line, three weaker ones (pt_BR chapter 1
    "Contra-assinatura da transferência" drops "under the transfer line";
    es chapter 2 "rebase"; ja 閲覧ソフト, stiff, kept because the cut font
    lacks ザ). The whole suite again by Game Lab 16:00: TESTS PASSED.
    Records: plans\mau-cursor-foreman\lo27\. Left as it was: "grabado" /
    "gravado" after Adeyemi's title is still the masculine form.
  - The shift-three "stuck on a box" of cont. 169 is not a trap (batch 26,
    no code change): held keys from 7,374 start points in the three rooms
    found no point that every direction leaves standing; a key pressed and
    released inside one frame moves the body 0 px anywhere, which is what
    the browser tool's quick presses were. Not tried in a real browser.
  - The Sunday tool count for 09-15/11 (108 runs, 73 usable) and today's
    numbers: research\thanh-loc-2026-11-08\82-SO-GAME-LAB-1511.md.
- 2026-11-15 (Asus, cont. 171, Game Lab on Fable 5.2): BUILD 77 LIVE ON ITCH
  16:34 (Minh's "Đẩy build 77" clicked in this session; no devlog). Real
  people who have played it: 0 so far.
  - Build 77 = 6333c35 (cont. 170): build 76, the phone check's eval
    answer (8b7c236) and the 13 translation lines of dich-cao-75, variant
    b. Gates on 6333c35 by the agent (15:58 export, index.pck
    fd9685d7...), the whole suite again by Game Lab 16:00.
  - Before the push: music md5 6/6; both zips byte for byte the gated
    export; craft_prepush 16:28 with -LiveUrl: DAT, 0 pixels differ from
    76's first screen (research\ca-prepush-1115-162809). Hashes in
    builds.md row 77.
  - butler 16:30 html #2391912, windows #2391913, both 77. Waited by the
    rule: the page said Version 77 at 16:31 (fetched logged out: the
    note-it-down line, the form link's new tab, seven screenshots),
    html_url named 19193285-2391912 at 16:34; then HEAD on six files: all
    200.
  - Checked logged out in the app's browser 16:38: Version 77, Run game
    put the new frame in at 1024x576, no console error. The title was not
    made out by eye (the pane was hidden, and Minh's Chrome would not give
    a screenshot); not played on the live page; the new translation lines
    not seen in the game by anyone.
  - tests/fixtures/checkpoints/build77.json and RELEASED += 77;
    test_old_saves_open passes.
  - Still open for a later build: "grabado" / "gravado" after Adeyemi's
    title (masculine); the three weaker lines of cont. 170.
- 2026-11-15 (Asus, cont. 172, Game Lab on Fable 5.2): BUILD 78 LIVE ON ITCH
  22:31 (frame 19193285-2394078). Strangers who have finished the game: 0.
  This build changes words and the Windows file's details only.
  - Minh typed in the Game Lab session on 15/11: "Theo System HP" (itch
    pushes and itch page edits go by AGENTS.md 1b and System HP's weekly
    plan, no typed OK here), "Có, theo ca" (shift 23:00-18:30), and for
    this build "Gộp và đẩy".
  - Build 78 = 2e93773, made by Game Lab 2 on branch build-78-ung-vien
    (Cursor composer-2.5 wrote the .po / json / preset lines; hidden tests
    first; records plans\mau-cursor-foreman\lo29\KET-QUA.md): 12 of the
    MEDIUM translation items (es, pt_BR, de, zh_CN, ja), the three
    "..., recorded" labels in es and pt_BR now end in the noun
    ("grabación" / "gravação"), and the Windows preset carries product
    name, company, description, copyright and version 0.78.0.0. Kept as
    they were, each with a reason in KET-QUA.md: de #23, ja #41, ru #28,
    zh #34 (font lacks 近) and the three weaker lines of cont. 170.
  - Game Lab's own gates on 2e93773, 22:11-22:21
    (plans\mau-cursor-foreman\lo28\gates-28.txt): TESTS PASSED; RUN_CERT
    kb, pad, vi, reload, es, pt_BR, de, ja, zh_CN; WALK_AUDIT; MOUSE_CERT;
    EXPORT_VERIFIED 17/17; the exported exe reads FileVersion 0.78.0.0.
    craft_prepush against build 77's frame: pass, 0 pixels different.
  - After the push: page says Version 78 logged out; six game files 200 on
    the new frame; the frame opens on the language picker with no console
    error. Not seen: a new translation line in the game by eye.
  - tests/fixtures/checkpoints/build78.json (byte-identical to build 77's)
    and RELEASED += 78. tests/test_exe_version_info.gd wants the preset at
    0.<last released + 1>.0.0, so the preset now says 0.79.0.0: bump it in
    the same commit that adds a build to RELEASED.
  - Windows build 77 on the Asus outside the dev tree (15/11 21:22-21:44,
    research\phat-hanh-forge\WINDOWS-77-CHAY-NGUOI.md): opens from a folder
    with Japanese and Russian letters, Minh played 139 s in Vietnamese
    (two duties, save, quit, Continue lands in the same run). Open: the
    whole game on Windows, a clean machine, an exit-time texture leak
    message in the console. The release checklist for Epic is
    research\phat-hanh-forge\CON-THIEU.md.
- 2026-11-17 (Asus, cont. 173, Game Lab on Fable 5.2): a picture gate, a
  CrazyGames zip from build 78, and a Windows export that plays itself.
  Strangers who have finished the game: 0. None of this is in a build.
  - 489434e tools/visual_check.gd (batch 31, Cursor composer-2.5, one run;
    batch 30 on grok-4.7-high ended with no commit after two fix rounds):
    `godot --path . --script res://tools/visual_check.gd` opens a window,
    stages six interface poses (log_line, hud_after_commit, shift_log,
    recording, pause_frame, board_icons), and compares each 640x360 frame
    with tests/fixtures/visual/<pose>.png; any differing pixel fails;
    `-- --update` rewrites the references after an intended change to how
    the HUD, the log, the recording strip, the pause frame or the evidence
    icons are drawn. Not in the headless suite: run it with the gates
    before a push. Game Lab's own run 17/11 00:52: 6 poses, 0 pixels;
    TESTS PASSED. Gaps: the person, place, dialogue and image icons are in
    no pose; another machine or driver may differ with a zero limit.
  - CrazyGames zip rebuilt from da3baac (research\ca-ngay-2026-11-11\
    crazygames\, sha256 80e31b6d..., record plans\mau-cursor-foreman\lo28\
    D-ZIP-CG-BUILD78.md): 11 gates pass, gate 8 only at 1216x684, gate 9
    not run; first screen after 7.3-7.6 s on the 20 Mbps local server,
    measured in the app's hidden browser pane, not in Chrome.
  - A released Windows exe ignores --script (the official templates turn
    path overrides off). A throwaway export of da3baac with
    tools/playtest_run.gd as the main loop (not the shipped file) played
    all three shifts by itself: RUN_CERT PASSED plain, --reload, --lang=vi
    (research\phat-hanh-forge\WINDOWS-78-EXE-TU-CHOI.md). No person has
    played the shipped exe past shift one.
- 2026-11-17 (Asus, cont. 174, Game Lab on Opus 5.5): BUILD 79 LIVE ON ITCH
  09:29 (frame 19193285-2410473), pushed under AGENTS.md 1b (Minh typed
  "Theo System HP" on 15/11). Strangers who have finished the game: 0.
  - Build 79 = 8c376ab (batch 34, Cursor composer-2.5, hidden tests first;
    plans\mau-cursor-foreman\lo34\KET-QUA.md): ru shift-three ORIGIN reads
    ИСТОК and fits its column (tests/test_slot_names_fit_columns.gd; de
    ZUSTÄNDIGKEIT sits 3 px from its count at 100% and is a recorded
    exception there); ru final-choice hint "ENTER! зафиксировать"; the
    custom mouse cursor is handed back in _exit_tree (no texture leak at
    quit; tests/exit_errors_gate.sh, windowed, not in the headless suite);
    the completion code now names the ending's choice (scapegoat and ruin
    encoded as index 0 before: FRG codes collected before build 79 that
    decode to accept_command may be obedience, scapegoat or ruin).
  - Game Lab's own gates on 8c376ab 09:08-09:21
    (plans\mau-cursor-foreman\lo28\gates-79.txt): TESTS PASSED; RUN_CERT
    kb, pad, reload, vi, es, pt_BR, fr, de, ru, zh_CN, ja; WALK_AUDIT;
    MOUSE_CERT; VISUAL_CHECK 6 poses 0 px; EXIT_GATE leaked=0 rs_null=0;
    EXPORT_VERIFIED 17/17; the exported exe run with a throwaway APPDATA
    printed no ERROR line. craft_prepush: pass, 0 pixels different.
  - After the push: page says Version 79; six game files 200 on the new
    frame; the frame loads with no console error.
  - tests/fixtures/checkpoints/build79.json (byte-identical to 78's),
    RELEASED += 79, Windows preset to 0.80.0.0.
  - Same morning, records outside the repo (research\phat-hanh-forge\):
    the shipped build 78 exe needs nothing outside Windows but an OpenGL
    3.3 driver, opens no connection in its first minute, writes a new
    player's data where APPDATA points (WINDOWS-78-CON-MO-1711.md); a
    throwaway self-playing export passed --pad and all 8 languages; the
    store-page draft (TRANG-CUA-HANG-NHAP.md, two review rounds); Epic's
    achievement and image rules (EPIC-ACHIEVEMENTS-VA-ANH.md).
- 2026-11-17 (Asus, cont. 175, Game Lab on Opus 5.5): BUILD 80 LIVE ON ITCH
  11:34 (frame 19193285-2411408), under AGENTS.md 1b. Strangers who have
  finished the game: 0.
  - Build 80 = c516405: 837eb38 (batch 33, Cursor grok-4.7-high) adds
    scripts/app/achievement_tracker.gd and data/achievements.json: 13
    achievements, 1,000 XP (Epic's rule), INERT unless the game runs with
    the feature tag `epic_achievements` (no export preset has it); when
    enabled it derives unlocks from progress.json, writes only
    user://achievements.json and hands ids to a backend (none yet: the EOS
    side needs the owner's Epic account). Tests: test_achievement_list,
    test_achievement_tracker, test_achievement_hooks.
  - 5bbf4ef..c516405 (batch 36, Cursor composer-2.5, one commit per
    language): 25 translation items (29 lines) from the 17/11 adversarial
    review (research\soat-dich-1711\BAO-CAO.md: 121 Sonnet agents, every
    HIGH/MEDIUM finding checked by two skeptics; disputes settled by a
    third judge). Kept as they were: de-ui-3 (pinned by
    tests/test_translation_fixes_75.gd), pt_BR-ch2-1 and de-ch2-3
    (tools/check_translations.py reads a decimal comma as a number
    mismatch), zh_CN-ch3-1 (needs glyphs the cut font lacks).
    tests/test_lo36_translations.gd pins the new lines.
  - Game Lab's own gates on c516405 11:12-11:26
    (plans\mau-cursor-foreman\lo28\gates-80.txt): TESTS PASSED; 11
    RUN_CERT; WALK_AUDIT; MOUSE_CERT; VISUAL_CHECK 6 poses 0 px; EXIT_GATE
    leaked=0 rs_null=0; EXPORT_VERIFIED; the exported exe (throwaway
    APPDATA) printed no ERROR line and wrote no achievements.json;
    check_translations 0 hard misses in all 8 languages. craft_prepush:
    pass, 0 pixels different. After the push: Version 80 logged out, six
    game files 200, no console error.
  - tests/fixtures/checkpoints/build80.json (byte-identical to 79's),
    RELEASED += 80, Windows preset to 0.81.0.0.
  - Waiting on the owner: the shift-one clue command_access says "Three
    lines above the incident" where the cache shows two
    (research\soat-dich-1711\CHO-MINH-LOI-TRUYEN.json); the English story
    is his to change.
- 2026-11-17 (Asus, cont. 176, Game Lab on Opus 5.5): BUILD 81 LIVE ON ITCH
  13:10 (frame 19193285-2411994), under AGENTS.md 1b. Strangers who have
  finished the game: 0.
  - Build 81 = ccfe64f (batch 37, Cursor composer-2.5, no fix round;
    plans\mau-cursor-foreman\lo37\KET-QUA.md): tools/check_translations.py
    reads a decimal comma as the English point in de, es, fr, pt_BR, ru,
    vi (tools/check_decimal_comma.py, 138 checks); 18 chapter-2 prose
    lines use the decimal comma (the capitals tag "2.0 m" keeps the
    point); the 6 MEDIUM items of the review's second pass
    (research\soat-dich-1711\findings-vong2.json). de-ui-3 stays as build
    75 fixed it. tests/test_lo36_translations.gd: its md5 rows for lines
    outside batch 36's targets were updated (batch 37 edited those files);
    such "nothing else changed" pins belong in a batch's hidden folder,
    not in the suite (to move later).
  - Game Lab's gates on ccfe64f 12:46-13:01
    (plans\mau-cursor-foreman\lo28\gates-81.txt): TESTS PASSED; 11/11
    RUN_CERT; WALK_AUDIT; MOUSE_CERT; VISUAL_CHECK 6 poses 0 px;
    EXIT_GATE 0 and 0; EXPORT_VERIFIED; exported exe clean;
    check_translations 0 hard misses in 8 languages; DECIMAL COMMA PASSED
    138. craft_prepush pass, 0 pixels. After the push: Version 81 logged
    out, six files 200, no console error.
  - tests/fixtures/checkpoints/build81.json (identical to 80's), RELEASED
    += 81, Windows preset to 0.82.0.0.
- 2026-11-17 (Asus, cont. 177, Game Lab on Opus 5.5): the picture gate
  widened (not in a build; a tool). Strangers who have finished: 0.
  - ebd2a8f (batch 35, Cursor composer-2.5, two fix rounds;
    plans\mau-cursor-foreman\lo35\KET-QUA.md): tools/visual_check.gd now
    stages 11 poses (adds log_dialogue, log_image, dv4_looks, step_dust,
    hero_coarse); the six old references are byte-identical; limit still
    zero. Mutations caught: the terminal, object, time, dialogue and image
    icons and each presentation face. Game Lab's run 14:35: 11 poses, 0
    pixels; TESTS PASSED.
  - Gaps: the person and place icons are drawn by no shipped screen (no
    slot accepts a place node), so no pose can show them; step_dust shows
    2 pixels of dust; `--only` fails for dv4_looks, step_dust and
    hero_coarse in a cold process (full runs pass); after `-- --update`
    the five new references must be re-compressed losslessly to stay
    under the 600 KB budget of the batch brief.
  - Also 17/11 (records outside the repo): a clue audit of the English
    story (research\soat-truyen-1711\BAO-CAO.md: 3 shifts x 4 lenses, two
    skeptics each): 0 confirmed problems, 11 refuted, 20 LOW; the known
    "Three lines above" count stays with the owner.
- 2026-11-17 (Asus, cont. 178, Game Lab on Opus 5.5): BUILD 82 LIVE ON ITCH
  15:52 (frame 19193285-2412884), under AGENTS.md 1b. Strangers who have
  finished the game: 0.
  - Build 82 = 108e212 (batch 38, Cursor composer-2.5, no fix round;
    plans\mau-cursor-foreman\lo38\KET-QUA.md): near_whole_scale() in
    scripts/app/settings_service.gd used to ROUND the fit scale, so a
    canvas at 1.7-2.0x (CrazyGames' 907x510 frame at devicePixelRatio
    1.25; the itch embed at browser zoom 85-99%; a desktop window a little
    under 2x) took INTEGER stretch and Godot drew it at 1x, half the
    frame. It now uses the floor: integer stretch only at or up to 0.15
    above a whole scale. tests/test_near_whole_one_sided.gd (red on
    466905a in 4 cases, green after); test_pause_and_settings untouched.
    Browser check on localhost: 907x510 at dpr 1.25 fills; 1280x720 as
    before. Cause found by reading code
    (research\phat-hanh-forge\KHUNG-907-1711.md).
  - Game Lab's gates on 108e212 15:29-15:43
    (plans\mau-cursor-foreman\lo28\gates-82.txt): TESTS PASSED; 11/11
    RUN_CERT; WALK_AUDIT; MOUSE_CERT; VISUAL_CHECK 11 poses 0 px; EXIT_GATE
    0 and 0; EXPORT_VERIFIED; exported exe clean; check_translations 8/8;
    DECIMAL COMMA 138. craft_prepush pass, 0 pixels. After the push:
    Version 82 logged out, six files 200, no console error.
  - tests/fixtures/checkpoints/build82.json (identical to 81's), RELEASED
    += 82, Windows preset to 0.83.0.0.
  - Also 17/11 (outside the repo): the achievement tracker switched on in
    a throwaway self-playing Windows export unlocked exactly the 8 ids the
    spec gives for the good-ending path, with and without reloads; without
    the tag no file (research\phat-hanh-forge\ACHIEVEMENTS-E2E-1711.md).
    The CrazyGames zip was rebuilt from build 81 (sha256 716a50e0...);
    gates 8 and 9 pass; it is one build behind again.
  - Later the same afternoon the CrazyGames zip was rebuilt from build 82
    (sha256 cca0270f...): 907x510, 821x462 and 800x450 all fill.
- 2026-11-17 (Asus, cont. 179, Game Lab on Opus 5.5): BUILD 83 LIVE ON ITCH
  17:13 (frame 19193285-2413337), under AGENTS.md 1b. Strangers who have
  finished the game: 0.
  - Build 83 = 73391b1 (batch 39, Cursor composer-2.5, no fix round;
    plans\mau-cursor-foreman\lo39\KET-QUA.md): backlog item 22. Pressing
    the interact key while touching a solid prop that cannot be used now
    says "NOTHING TO USE HERE" (new string, 8 translations, CJK glyphs
    already in the cut fonts); open floor keeps "NOTHING IN REACH — WALK
    CLOSER". Measured by a headless probe: before, every contact spot
    showed WALK CLOSER (shift 1: 321, shift 2: 547, shift 3: 407); after,
    every one shows the new line; open floor 32/32 unchanged
    (research\oss-study\MUC-22-DO-1711.md). tests/test_lo39_translations.gd
    pins the new line. tests/test_lo36_translations.gd and
    test_lo37_translations.gd had their FILE-LAYOUT rows (line count, md5
    of other lines, line numbers) recomputed because a new msgid shifts
    every .po; their pinned translations are byte-identical (Game Lab
    decision, DECISIONS 17/11 16:34; such layout pins are to move out of
    the suite).
  - Game Lab's gates on 73391b1 16:50-17:03
    (plans\mau-cursor-foreman\lo28\gates-83.txt): all pass; the exported
    exe's first run printed the known intermittent "4 ObjectDB instances
    were leaked" / "2 resources still in use" pair at quit (music stream,
    batch 34 saw it in 2 of 17 runs); three reruns printed nothing; no
    texture leak. craft_prepush pass. After the push: Version 83 logged
    out, six files 200, no console error.
  - tests/fixtures/checkpoints/build83.json (identical to 82's), RELEASED
    += 83, Windows preset to 0.84.0.0.
- 2026-11-18 (Asus, cont. 180, Game Lab on Opus 5.5): BUILD 84 LIVE ON ITCH
  02:27 (frame 19193285-2417263; web uploaded 02:22, Windows 02:23), under
  AGENTS.md 1b. Strangers who have finished the game: 0.
  - Build 84 = f415253, three batches since build 83:
    - Batch 40 (8ad34c3, Cursor composer-2.5, no fix round;
      plans\mau-cursor-foreman\lo40\KET-QUA.md): a new export preset
      "Windows Epic" (features epic_store,epic_achievements,
      build/windows-epic/ProjectForge.exe). SettingsService gains
      epic_build() and store_build(); the seven readers in main.gd that hide
      the form link, the codes and the follow line now read store_build().
      portal_build() stays CrazyGames-only, so F11, the DISPLAY row and ESC
      pausing stay on a desktop store build. The itch presets carry no tag
      and behave as before. Two committed tests were refined by Game Lab's
      decision (DECISIONS 17/11 21:00): only "Windows Epic" may carry the
      epic tags; every Windows Desktop preset pins the exe's version
      details. Hidden test: tests/test_epic_store.gd.
    - Batch 41 (ed31d5a): tests/test_lo36_translations.gd and
      test_lo37_translations.gd pin the translated text by key or msgid
      only; the line-count, md5-of-other-lines and raw-line pins named in
      cont. 179 are gone.
    - Batch 42 (77a7781..f415253, one commit per language;
      plans\mau-cursor-foreman\lo42\KET-QUA.md): 17 of the 21 LOW items of
      the translation review (research\soat-dich-1711\SUA-LOW-1811.json)
      fixed in 20 lines; the other 4 are one line (chapter_2
      closure_tags "... >= 2.0 m"), kept as batch 37 set it. The German
      AUTHORITY slot reads BEFUGNIS. tests/test_lo42_translations.gd pins
      the new text. English text unchanged.
  - Game Lab's gates on f415253, ended 18/11 02:15
    (plans\mau-cursor-foreman\lo28\gates-84.txt): TESTS PASSED; RUN_CERT
    11/11 (keyboard, pad, 3 reloads, 8 languages); WALK_AUDIT 19 anchors;
    MOUSE_CERT; VISUAL_CHECK 11 poses; EXIT_GATE PASS (it counted the known
    "2 resources still in use at exit" line, which it does not fail on);
    EXPORT_VERIFIED; ui.pot current (238 strings); music 6 of 6; exe
    FileVersion 0.84.0.0, exported exe run leaked=0; check_translations 8/8,
    0 hard misses (story 285/290, interface 238/238); DECIMAL COMMA 138;
    old saves ONE PASSED. craft_prepush pass against frame
    19193285-2413337. After the push: both channels at version 84 (html
    build 2417263, windows build 2417274), Version 84 on the page logged
    out, six files 200, the frame boots to the language screen; console:
    no error, two WebGL "framebuffer zero size" warnings at first paint.
  - tests/fixtures/checkpoints/build84.json (identical to 83's), RELEASED
    += 84, both Windows presets (Windows Prototype, Windows Epic) to
    0.85.0.0.
- 2026-11-18 (Asus, cont. 181, Game Lab on Fable 5.2): THE SHIFT-ONE WEB
  DEMO, built and gated, NOT on itch (Minh's Q2 of 18/11: the itch page
  becomes this demo on 30/11 and the Windows file comes down; until then the
  full game stays). Strangers who have finished the game: 0; nobody has
  played the demo.
  - Batch 43 (ca254d6, 27b3b4d, 485b7b4, b6fc62d by the lead with Cursor
    grok-4.7-high / composer-2.5; fe26b55 and the test change after it by
    Game Lab; plans\mau-cursor-foreman\lo43\KET-QUA.md). Feature tag
    demo_shift1, presets "Web Demo" (build/web_demo/) and "Web Demo Music".
    SettingsService.demo_build(), pinned in tests by demo_forced. Under the
    tag: shift one plays as in the full game; filing its report leads to a
    card END OF SHIFT ONE with "Shift one is done. This demo covers only
    shift one, the first of the game's three shifts.", the FS1 code (the
    existing kind; kept in progress.json so CONTINUE shows the same code)
    and the keys R new game / O open the form. advance_to_next_chapter
    refuses; the replay digits are off; a replay request boots shift one. A
    save from a later shift is neither read nor written: the title offers
    NEW GAME ("erases your record") and SETTINGS with the notice "This demo
    plays shift one only. Your record from a later shift stays saved. NEW
    GAME erases it." on the title's own label. The later shifts' files still
    ship in the demo pack; they never load. Two new strings, 8 translations
    (ui.pot 240).
  - Test decisions by Game Lab (DECISIONS 18/11): tests/test_epic_store.gd
    pins the first five presets, not exactly five; test_demo_presets.gd
    carries no length/sha pin of the old preset file (a version bump would
    break it); test_demo_shift1.gd presses the replay digit twice, since
    one press only arms (a fresh-context verifier removed the guard at
    main.gd:1160 and the suite stayed green; now 6 failures on that
    mutation). The verifier's other finding is by design: a replay request
    left by the full game clears the saves in the demo too, as the full
    game's own reload would have.
  - Game Lab's gates on fe26b55 11:36-11:50
    (plans\mau-cursor-foreman\lo28\gates-85.txt): all pass, with the Web
    Demo exports added (demo pack 17/17 files). Game Lab's own run of the
    exported demo on localhost in the app's browser pane, real keys from a
    generated late shift-one save: the card and code FS1-G017-DCRB (checker:
    ok, shift_one); ENTER and 2 leave the card; O asks to open the form with
    the code filled in; reload + CONTINUE gives the same card and code; with
    a shift-three save the title shows the notice and the six .json files
    keep their sha256. Not checked: real Chrome, the itch iframe, a pad, R
    on the card, shift one played by hand from NEW GAME in a browser, any
    person. Shift one's reading load: 1,456 story words; no person timed
    (lo43\THOI-GIAN-CA-1.md).
  - Before 30/11: the demo's O key opens the beta form (Main.form_url); if
    the form closes or changes, change the link first. The Windows presets
    stay at 0.85.0.0; no build number was used.
- 2026-11-18 (Asus, cont. 182, Game Lab on Fable 5.2): BUILD 85 LIVE ON ITCH
  17:32 (frame 19193285-2424683; web and Windows uploaded 17:27-17:28),
  under AGENTS.md 1b, on System HP's 16:30 assignment. Strangers who have
  finished the game: 0; 18/11 UTC so far 0 views, 0 plays.
  - Build 85 = ea42b52's game files (HEAD 106af38 adds a test only). One
    batch since build 84, batch 44 (backlog 23;
    plans\mau-cursor-foreman\lo44\TRANG-THAI.md): the opening key strip
    (hud.controls_until_msec) and the FIRST STEP line
    (_first_step_hint_until) last for time played. Main.clock_frame(now_msec,
    paused) is called every frame by DisplayKeys (PROCESS_MODE_ALWAYS);
    time with the tree paused, or a gap over AWAY_GAP_MS (250) between
    frames, moves a deadline that was still running forward by that time.
    Both stay tick deadlines, so the tests that set them directly are
    unchanged. _miss_hint_until is left on the wall clock.
  - Reproduced first on the build 84 web zip (localhost, the app's browser,
    frames fed by a timer because the window was hidden): ESC two seconds
    after the briefing, 35 s in the pause menu, strip gone; the FIRST STEP
    line still came about 22 s later (its beat timers stop with the tree).
    With frames held for 40 s the strip stayed drawn and the line came
    about 23 s later (the engine caps the step after a gap). On ea42b52's
    web export the same two runs keep the strip for its remaining time and
    the line follows it. NOT CHECKED: a really hidden tab in Chrome, the
    itch frame beyond its boot to the language screen.
  - tests/test_play_clock.gd (Game Lab, from the spec; Cursor composer-2.5
    wrote the code, one run, no fix round). Its first version used times
    before the process started (negative ticks) and failed for that
    reason; rewritten on forward timelines with exact equality. Two
    mutations (drop "paused or"; "until > 0") give 6 FAILs. The wiring is
    pinned in the source, as test_first_step_after_strip does: the
    headless runner's nodes are not inside the tree.
  - Fresh-context review, one round: no confirmed finding; its one
    unproven risk (the beat timers after a hidden tab) was run in the
    browser and does not happen; its note that the wiring was unpinned is
    the source pin above.
  - Game Lab's gates on ea42b52, 16:55-17:09
    (plans\mau-cursor-foreman\lo28\gates-85b.txt): TESTS PASSED; RUN_CERT
    11/11; WALK_AUDIT 19 anchors; MOUSE_CERT; VISUAL_CHECK 11 poses;
    EXIT_GATE PASS leaked=0; EXPORT_VERIFIED; ui.pot current (240
    strings); music 6 of 6; exe FileVersion 0.85.0.0, exported exe run
    leaked=0; check_translations 8/8, 0 hard misses; DECIMAL COMMA 138;
    old saves ONE PASSED. craft_prepush pass (0 pixels differ) against
    frame 19193285-2417263. After the push: both channels at version 85
    (html build 2424683, windows build 2424684), "Version 85" on the
    page, six files 200, the frame boots to the language screen.
  - tests/fixtures/checkpoints/build85.json (written by this source,
    identical to 84's), RELEASED += 85, both Windows presets to 0.86.0.0.
  - plans\ca-truc\PHUT-DAU-1811.md: three places in shift one's first
    minute where a new player may not know what to press (AI's own look,
    no fix): a click in the middle of the language screen switches the
    game to French; nothing in words says which way to walk until the
    FIRST STEP line at 26 s; ESC on the briefing closes the page being
    read.
- 2026-11-18 (Asus, cont. 183, Game Lab on Fable 5.2): BUILD 86 LIVE ON ITCH
  23:40 (frame 19193285-2427064; web and Windows uploaded 23:33-23:34),
  under AGENTS.md 1b, on System HP's 21:35 assignment. Strangers who have
  finished the game: 0.
  - Build 86 = edd6f65's game files (HEAD 44b03e8 adds a test case only).
    One batch since build 85, batch 45
    (plans\mau-cursor-foreman\lo45\TRANG-THAI.md; item 1 of
    plans\ca-truc\PHUT-DAU-1811.md): with LanguagePicker.on_web, the first
    left press the language screen receives changes nothing (no select,
    no preview, no sound), on a row or off it, unless a key or pad press
    reached the picker first; after it a click selects and a click on the
    selected row confirms, as before. Off the web nothing changes. No
    string changed.
  - FIRST BATCH CODED BY GITHUB COPILOT, through its desktop app by
    computer-use (System HP 21:35 and 21:45, relaying Minh: on the Asus
    every AI tool is used through its app window, never its CLI; the
    Cursor run.sh template is retired). Copilot saw one folder only,
    C:\Users\minhn\dev\forge-copilot-lo45 (a git archive of scripts,
    scenes, content, localization, project.godot with its own one-commit
    git; no tests, no link to the repo), ran no command and no git. Turns:
    a read-only analysis (45 s; the functions and lines it named match the
    code; it proposed swallowing the first web press), the code (+20 -4,
    the hidden test passed on this turn), one fix round for the comments
    it had deleted. Game Lab wrote the spec and
    tests/test_picker_first_click.gd, applied the patch, ran the tests,
    committed. Tool log: plans\NHAT-KY-CONG-CU.csv, with the comparison to
    Cursor on batch 44.
  - Fresh-context review, one round: nothing against the spec. Three notes,
    NOT fixed: (A) after the window loses and regains focus, the click
    that brings focus back selects a row again; (B) a mouse-only web
    player sees nothing happen on the first click and no words say to
    click again (a new string would be needed; English text is Minh's);
    (C) a phone browser loses one tap. The review's missing test case (a
    key or pad button coming up is not a press) was added (44b03e8).
  - Game Lab's gates on edd6f65, 23:11-23:25
    (plans\mau-cursor-foreman\lo28\gates-86.txt): TESTS PASSED; RUN_CERT
    11/11; WALK_AUDIT 19 anchors; MOUSE_CERT; VISUAL_CHECK 11 poses;
    EXIT_GATE PASS leaked=0; EXPORT_VERIFIED; ui.pot current (240
    strings); music 6 of 6; exe FileVersion 0.86.0.0, exported exe run
    leaked=0; check_translations 8/8, 0 hard misses; DECIMAL COMMA 138;
    old saves ONE PASSED. On the web export (localhost) and on the live
    itch frame: one click on a row leaves the screen in English; on
    localhost the second click selects the row. craft_prepush pass (0
    pixels differ) against frame 19193285-2424683. After the push: both
    channels at version 86 (html build 2427064, windows build 2427065),
    "Version 86" on the page, six files 200, the frame boots to the
    language screen, console without errors. NOT CHECKED: real Chrome,
    "a key first, then a click" in a browser, play past the language
    screen in the itch frame.
  - tests/fixtures/checkpoints/build86.json (written by this source,
    identical to 85's), RELEASED += 86, both Windows presets to 0.87.0.0.
- 2026-11-19 (Asus, cont. 184, Game Lab on Fable 5.2): BUILD 87 LIVE ON ITCH
  12:04 (frame 19193285-2433284; web and Windows uploaded 11:58), under
  AGENTS.md 1b, on System HP's 19/11 07:45 assignment. Strangers who have
  finished the game: 0.
  - Build 87 = fa79331's game files (HEAD 067dc72 adds a reference image
    only). Two batches since build 86, both coded by GitHub Copilot
    through its app (computer-use), spec and tests by Game Lab:
    - Batch 46 (02c8413, fa79331, 067dc72;
      plans\mau-cursor-foreman\lo46\TRANG-THAI.md; item 2 of
      plans\ca-truc\PHUT-DAU-1811.md): on a first walk (the first chapter
      of the list, no COMMIT yet, no finished run) the edge arrow carries
      a small plate with the first step's fitting name
      (ObjectivePointer.label, label_box, label_size, label_rect; Main
      sets it in _point_at and passes the text size). No new string. The
      plate never overlaps the arrow or a HUD rect; with no room it is not
      drawn. Copilot: first turn did not parse (get_theme_default_font on
      a Node2D), fix round 1 passed the hidden test, fix round 2 tightened
      the chapter rule to index == 0.
      tests/fixtures/visual/dv4_looks.png was regenerated with the tool's
      own --update: visual_check pins chapter_paths to the one chapter it
      boots, so shift three is "the first of the list" there and gets the
      plate (TRANSFER TERMINAL). The other ten references are unchanged.
      `--update --only=dv4_looks` fails its stage when run alone (DV-4
      does not lift its head); the full --update run stages it.
    - Batch 47 (d97ceab; ...\lo47\TRANG-THAI.md; review note B of batch
      45): once the web's first click has been swallowed, the line under
      the language panel reads WEB_CLICK_AGAIN, "Click a language, then
      click it again to confirm.", in the language shown, and stays so.
      One new string, eight translations by Copilot (not read by a native
      speaker), ui.pot 241. One fix round (a later key press brought the
      old line back).
  - PHUT-DAU item 3 (a) was withdrawn: ESC on a briefing page does what
    ENTER does (dialogue_panel.gd, the free-text branch), no batch.
  - Fresh-context review, one round: no finding against either spec. Not
    checked by it: the plate with the real HUD at 125/150 % text.
  - Game Lab's gates on fa79331, 11:21-11:34
    (plans\mau-cursor-foreman\lo28\gates-87b.txt): TESTS PASSED; RUN_CERT
    11/11; WALK_AUDIT 19 anchors; MOUSE_CERT; EXIT_GATE PASS leaked=0;
    EXPORT_VERIFIED; ui.pot current (241); music 6 of 6; exe FileVersion
    0.87.0.0; check_translations 8/8, 0 hard misses (interface 241/241);
    DECIMAL COMMA 138; old saves ONE PASSED. VISUAL_CHECK failed on
    dv4_looks (1712 px, the plate) and passed 11 poses after the
    reference update above. The first gate run (gates-87.txt) had a false
    Windows export failure: Game Lab had left a stand-in APPDATA in the
    shell, so Godot found no export templates.
  - OPEN, not from these batches: the exported exe, closed with
    CloseMainWindow after 20 s, printed "4 ObjectDB instances were leaked
    at exit" in the gate run and in 2 of 3 reruns; build 86's exe did the
    same in 3 of 4 runs on the same morning (it gave 0 in its own gate
    run). Cause not looked for yet.
  - In a browser (localhost, the web export): after the first click the
    new line shows, in German it fits on one line; in the room the plate
    reads SEAL C-17 under the arrow, and 封印C-17 in Japanese.
    craft_prepush pass (0 pixels differ) against frame 19193285-2427064.
    After the push: both channels at version 87 (html build 2433284,
    windows build 2433285), "Version 87" on the page, six files 200, the
    frame boots to the language screen, console without errors. NOT
    CHECKED: real Chrome, play in the itch frame past the language screen.
  - From 07:43 to 10:53 the Asus screen could not be driven (empty screen
    capture, input blocked), so no AI tool could be used through its app
    for three hours; under the rule of 18/11 21:45 there is no CLI
    fallback.
  - tests/fixtures/checkpoints/build87.json (written by this source,
    identical to 86's), RELEASED += 87, both Windows presets to 0.88.0.0.
  - Later the same day, the exe leak looked at: with --verbose, 3 runs, 1
    leaked; the four instances are the playing music stream
    (OggPacketSequencePlayback, AudioStreamPlaybackOggVorbis,
    OggPacketSequence, AudioStreamOggVorbis of
    res://assets/audio/cargo_music.ogg). It happens when the window is
    closed while the music is playing; nothing of the game's own objects
    leaks. Not fixed: no player sees it. A fix would stop the music
    players on the close request.
- 2026-11-19 (Asus, cont. 185, Game Lab on Fable 5.2): BUILD 88 LIVE ON ITCH
  15:12 under 1b (strangers who finished: 0), from 1d37899.
  - Batch 48: the click-again line in German and Vietnamese, changed after
    two independent reviews (Grok Bot's Lumine through its app; Game Lab
    2's SOAT-DICH-LO47-GL2.md); edits by GitHub Copilot through its app.
    No code changed since build 87.
  - B2 of CON-THIEU (Minh's "Làm B2"): the gate script (lo28\gates88.sh)
    now exports the "Windows Epic" preset and runs that exe for 20 s on a
    throwaway APPDATA. Epic exe 0.88.0.0, 0 leaked, 0 errors. Seen by
    eye from screen captures: language screen, title, the first briefing
    of shift one; the title is the same as the itch exe's. NOT SEEN in the
    Epic exe: credits, pause menu, end card (the places the store rules
    change). Images: AI-Automation\research\phat-hanh-forge\exe-epic-88\.
  - Gates (lo28\gates-88.txt): all as build 87, VISUAL_CHECK 11 poses.
    VERIFY_demo prints "pack failed to load EXPORT_INCOMPLETE" as it did
    in gates 86 and 87; not looked at.
  - craft_prepush pass (0 pixels) against frame 19193285-2433284. After the
    push: html build 2434544, windows build 2434546, "Version 88", six
    files 200 on frame 19193285-2434544, the frame boots to the title.
  - OPEN, found at this check, not new to 88: the browser console on the
    itch frame prints "stream_peer_gzip.cpp:117 ... Returning: FAILED"
    (also on the build 87 frame). itch serves music.pck with
    Content-Encoding: gzip; music_pack.gd fetches it with HTTPRequest,
    whose accept_gzip is on by default; 20 s after load user://music.pck
    was not in the browser's storage. Guess, NOT PROVEN: the browser has
    already unpacked the body, Godot tries again, the download fails and
    the web build on itch plays without music. Localhost does not gzip, so
    no local check has seen it. Nobody has listened on the itch page.
  - tests/fixtures/checkpoints/build88.json (identical to 87's), RELEASED
    += 88, both Windows presets to 0.89.0.0.
- 2026-11-19 (Asus, cont. 186, Game Lab on Fable 5.2): BUILD 89 LIVE ON ITCH
  15:48 under 1b (strangers who finished: 0), from 542fe73. THE ITCH PAGE
  HAD NO MUSIC: Minh listened on the page and said so.
  - Cause: itch serves music.pck with Content-Encoding: gzip. The browser
    unpacks the body; HTTPRequest's accept_gzip (on by default) made Godot
    unpack it again, which failed (stream_peer_gzip.cpp:117), and
    music_pack.gd threw the download away. Localhost does not gzip, so no
    local check and no gate ever saw it. How long the page was silent is
    not known; the frames of builds 87 and 88 both print the error.
  - Batch 49 (GitHub Copilot through its app, one turn; test first by
    Game Lab): music_pack.gd builds its request in _new_request() with
    accept_gzip off. tests/test_music_pack_no_second_unzip.gd. A fresh
    reviewer (one round, read only): nothing blocking; gaps noted: start()
    using _new_request is pinned by a source count, no test feeds a real
    gzip body.
  - A/B on localhost with a scratch server that sends music.pck gzipped as
    itch does: build 88's export prints the error, the same server without
    gzip does not; build 89's export under gzip prints nothing. On the
    live frame 19193285-2434728: music.pck fetched, console without
    errors, six files 200, boots to the title. NOT CHECKED: nobody has
    heard the music on the page after the fix; "Version 89" on the page.
  - Gates (lo28\gates-89.txt) as build 88, with the Windows Epic export
    (0.89.0.0, 0 leaked). craft_prepush pass (0 pixels) against
    19193285-2434544. html build 2434728, windows build 2434729.
  - OPEN: a gate that serves the web export gzipped, so this cannot come
    back unseen. VERIFY_demo "pack failed to load" still not looked at.
  - tests/fixtures/checkpoints/build89.json (identical to 88's), RELEASED
    += 89, both Windows presets to 0.90.0.0.
- 2026-11-21 (Asus, cont. 187, Game Lab on Fable 5.2): BUILD 90 LIVE ON ITCH
  08:07 under 1b (strangers who finished: 0), from 8c1c266. One change a
  player can meet: the Godot licence notice in the credits scrolls with
  up/down (batch 53).
  - Gates (lo28\gates-90.txt) as build 89; VERIFY_demo now passes (17
    files) after 2f1d0ed. Exes 0.90.0.0, 0 leaked. craft_prepush pass
    (0 pixels) against 19193285-2434728; its first run failed on a 429
    from the itch page, the rerun took -LiveUrl.
  - html build 2451690, windows build 2451741 (2451692 was the folder
    pushed first; the zip was pushed again, same tree). Frame
    19193285-2451690: seven files 200, boots to the title.
  - Seen in Chrome on the itch page: credits open on C; six presses of
    down move the notice from "Copyright (c) 2014" to "EXPRESS OR
    IMPLIED", three presses of up move it back. NOT CLEAR: the wheel.
    The tool's wheel scrolled the itch page and not the notice, and did
    nothing on the bare frame; no real mouse has tried it.
  - tests/fixtures/checkpoints/build90.json (identical to 89's), RELEASED
    += 90, both Windows presets to 0.91.0.0.
- 2026-11-21 (Asus, cont. 188, Game Lab on Fable 5.2): BUILD 91 LIVE ON ITCH
  10:00 under 1b (strangers who finished: 0), from 53c1e15. SHIFT ONE'S TWO
  OPENING CARDS ARE CUT, 91 words to 51. The first real player's words
  (Minh's friend, 20/11): "m dùng nhiều chữ quá"; where they stopped is
  not known. Minh, through System HP: "Cắt đi".
  - Batch 54 (Cursor composer-2.5, two turns; hidden check first by Game
    Lab, kept as tests/check_batch54_cut.py). No sentence is written anew:
    the countersign line moves to the END of the manifest's question as
    Ilyan: "...", the room-for-one line to the end of the audit cache's
    text; the wake-cycle and board-key lines are dropped. Eight
    translations move the same sentences; no native reader has seen them.
  - NOT cut, though the proposal had it dropped: "I am off the floor from
    twenty-three hundred". It is the clue test_story_fair_play pins. So
    51 words, not the proposal's 31.
  - Round 1 put the quote before the question; test_duty_words_match
    wants the duty's words first (Game Lab's brief was wrong, not Cursor).
  - Tests moved to the new text by Game Lab: test_side_scene_choice
    (shift one: the line is at the step that opens the side scenes),
    test_story_polish_text (the rule page is exactly two sentences; the
    reminders' bound stays the old number, 146), test_main_boot (no "(B)"
    on the rule page). Visual references shift_log and recording retaken
    (3670e45). Shifts two and three still say "As before: ... Before you
    file ...".
  - A fresh reviewer (one round, read only): 6 of 6, nothing blocking.
  - Gates lo28\gates-91.txt as build 90 once the two references were
    retaken; craft_prepush pass (0 pixels). html build 2452495, windows
    2452498. Seen in Chrome on the itch page: both cards, three and two
    lines. NOT SEEN: the manifest's question and the audit cache card.
  - tests/fixtures/checkpoints/build91.json (identical to 90's), RELEASED
    += 91, both Windows presets to 0.92.0.0.
- 2026-11-22 (Asus, cont. 189, Game Lab on Fable 5.2): BATCH 55, THE HUD'S
  TOP PLATES (381a3a5), NOT on itch: build 91 stays live. Strangers who
  have finished the game: 0; nobody outside the studio has seen this change.
  - Seen on the Epic exe 0.91 in Vietnamese at TEXT SIZE 150%, shift three
    (22/11 night run, research\phat-hanh-forge\exe-epic-091-mat-2211):
    under RED the status plate ran under the duty plate, and the duty plate
    covered Holm's head. The owner's word on the fix: "Sửa luôn".
  - Cursor grok-4.7-high, two rounds (the first run lost its connection and
    changed nothing). tests/test_hud_plates_apart.gd was written first from
    the brief (lo55	1\TASK.md): 9 languages x 3 chapters x 3 sizes x
    alarm states x 3 duty stages keep 4 px between the plates, on screen,
    the state line whole inside its plate; English at 100% unchanged.
  - How: hud_canvas._plates() lays both plates out together; a state line
    that would come within 4 px of the duty plate wraps and the status
    plate grows down (state_line_rect). Main gives the HUD the bracket's
    canvas rect (set_focus_rect, synced each frame); a plate the bracket
    overlaps is drawn at 0.35 (duty_plate_alpha / status_plate_alpha).
  - A fresh reviewer ran 729 layouts and probes: nothing blocking. Noted,
    not fixed: zh_CN's line rect is up to 3 px shorter than the Label's own
    box (ink stays in the plate); the duty-plate-drops branch is reached by
    no real content; at 0.35 the duty words read at about 2.65:1 (done ones
    1.54:1) until the player steps away.
  - Gates lo28\gates-92.txt as build 91, VISUAL_CHECK 11 poses with no
    reference retaken. The two exe runs counted a leak at exit; it is not
    this batch: build 91's own exe leaks the same way 1 run in 4 (verbose:
    AudioStreamOggVorbis cargo_music.ogg still playing at close). Open.
  - Seen on the new Epic exe (0.92, Vietnamese, 150%): at Holm the duty
    plate fades and he shows through; under RED the line wraps to two lines
    with a gap before the duty plate (research\phat-hanh-forge    lo55-hud-150-2211). Also seen: the "[B] File the report" line arrives
    faded when it is offered while the player still stands at Holm.
    NOT SEEN: the web build, 125%, other languages by eye.
- 2026-11-22 (Asus, cont. 190, Game Lab on Fable 5.2): BUILD 92 LIVE ON ITCH
  16:23 under 1b (System HP's order of 16:15), exports as gated at 381a3a5:
  batch 55, the HUD's top plates. Strangers who have finished the game: 0;
  nobody outside the studio has reported playing build 91 or seen build 92.
  - Seen by eye on the web export before the push (localhost, 800x450
    frame, script keys; a shift-three checkpoint the exe wrote at 5 of 7
    actions put into the page's IndexedDB): Vietnamese 150% - at Holm the
    duty plate fades and he shows through, under RED the line wraps to two
    lines with a gap before the duty plate; Vietnamese 125%, English 125%
    and 150% - RED on one line, plates apart; in English at 150% the duty
    plate does not reach Holm, so it does not fade. 9 shots:
    research\phat-hanh-forge\lo55-web-92-2211.
  - NOT seen: the fade at 125% zoomed in (the camera was still wide in
    both 125% frames); the other seven languages by eye; shifts one and
    two at 125/150% on the web; a real keyboard.
  - Seen and left: under RED at Vietnamese 150% the two-line status plate
    reaches down to the heads of the two people standing at the top of the
    room while the REPORT FILED card is up (no target is focused there, so
    nothing fades).
  - craft_prepush pass (0 pixels, research\ca-prepush-1122-162143). butler
    16:23 html #2464704, windows #2464706, both 92. html_url said
    "extracting" until 16:27:54; six files 200 by HEAD; the page says
    Version 92; the frame 19193285-2464704 shows the title in Chrome.
  - tests/fixtures/checkpoints/build92.json (identical to 91's), RELEASED
    += 92, both Windows presets to 0.93.0.0.
  - Still open: the exe's music stream leak at close (build 91 too).
- 2026-11-26 (Asus, cont. 191, Game Lab on Opus 5.5): BATCH 56, THE EXE NO
  LONGER LEAVES THE MUSIC STREAM AT EXIT (9a8f24d on main; not on itch, it
  rides with the 30/11 demo). Strangers who have finished the game: 0.
  - Seen since build 86: the exported Windows exe, closed from its window,
    sometimes left cargo_music.ogg alive (4 ObjectDB, 2 resources; 2 of 8
    closes on build 92). Repro: AI-Automation\plans\mau-cursor-foreman\lo28\
    leak92.sh <runs> <seconds> (own APPDATA per run, CloseMainWindow).
  - Cursor grok-4.7-high, two rounds. Round 1 waited with a SceneTree timer,
    which the suite forbids outside UiMotion.beat; round 2 waits 0.1 s in a
    PROCESS_MODE_ALWAYS child (QuitWait), so a paused game still closes.
    Window close and the title's QUIT both go through
    Main.silence_for_quit() (every AudioStreamPlayer stopped, stream null).
  - tests/test_silence_for_quit.gd written first from the brief (round 2 of
    the test: Main is not in the tree in the suite, so it pins the seam and
    the QUIT arm, not playback).
  - Measured: 20 closes of the round-2 exe, 0 leaks; close to gone 390 ms.
    A fresh reviewer: nothing blocking. Gates lo28\gates-93.txt as build 92
    except EXE_RUN and EXE_RUN_EPIC now leaked=0.
  - NOT SEEN: a close while the pause menu is open, by eye.
- 2026-11-26 (Asus, cont. 192, Game Lab on Opus 5.5): BATCH 57, THE DEMO'S
  END CARD ASKS BEFORE R ERASES THE RUN (ae1a36b, 250799a on main; not on
  itch, it rides with the 30/11 demo). Strangers who have finished: 0.
  - Why: one R (or pad BACK) on the shift-one demo's end card erased the run
    and its FS1 code, the only number that counts strangers who finish the
    demo (System HP 26/11).
  - Now: the first press turns the key row into "R again erases this run and
    its code", drawn in UiPalette.DANGER, with the pause menu's ui_arm.wav;
    the second press erases as before. The warning stays until the card is
    shown again (no 3 s window, unlike the pause menu and the title). R and
    BACK do nothing while the card's key row is still hidden. The full
    game's sign-off card is unchanged (one R).
  - The warning in nine languages (Cursor; de "Spielstand", ja "今回の記録"
    after review). The warned row, form pair included, fits 600 px in all.
  - Cursor grok-4.7-high, two rounds; tests/test_new_game_confirm.gd and the
    two-press change in tests/test_demo_shift1.gd written first by Game Lab
    (red, then green). Fresh reviewer (Game Lab 2), two rounds: F1 the first
    press was silent and dim, F2 R counted while the row was hidden, F3 two
    translations; all fixed. Left: DANGER also tints the "O open the form"
    pair on the warned row.
  - Gates lo28\gates-94.txt (round 1) and gates-95.txt (round 2) as
    gates-93 but 242 interface strings. The demo candidate is now
    build/web_demo from gates-95 (the gates-93 one is replaced);
    craft_prepush pass, 0 pixels (research\ca-prepush-1126-093422).
- 2026-11-26 (Asus, cont. 193, Game Lab on Fable 5.2): BATCH 58, THE DEMO
  CARD'S WARNING IS REALLY DRAWN IN DANGER (9498fa5 on main; not on itch).
  Strangers who have finished: 0.
  - Seen by eye on the batch 57 candidate (Chrome, Vietnamese): the first R
    changed the words but the row stayed grey. KeyHintRow.pair_tint() keeps
    only the alpha of the row's ink (R2-08), so batch 57's ceremony_ink()
    never reached the screen; its test read the getter, not the drawing.
  - Now the hint grammar has a fourth tag: a key written "R*" is danger, its
    words in UiPalette.DANGER. dialogue_panel.ceremony_row_text() tags the
    warning's key while ceremony_warning is up; the form pair stays DIM;
    ceremony_keys and the .po files are untouched.
  - Cursor grok-4.7-high, one round. tests/test_warning_ink.gd first (red
    7, green): it checks parse() + pair_tint(), what the drawing uses.
    Review by Game Lab 2 with the Copilot app: nothing blocking; N1 taken
    as two renamed assertions (ceremony_ink() is now only a getter).
  - Gates lo28\gates-96.txt as gates-95. The demo candidate is build/web_demo
    from gates-96; craft_prepush pass, 0 pixels
    (research\ca-prepush-1126-113422). Seen in Chrome: the warning in the
    danger orange, "O" pair grey, no "*" drawn
    (research\phat-hanh-forge\demo-lo57-canh-bao-r-2611, shot 04).
  - NOT CHECKED: ui_arm.wav by ear; a real gamepad; the real itch frame.
- 2026-11-30 (Asus, cont. 194, Game Lab on Fable 5.2): THE SHIFT-ONE DEMO IS
  LIVE ON ITCH (html build 2539537, version 93; source 9498fa5, the
  gates-96 candidate). Strangers who have finished the game: 0. Nobody
  real has played the demo yet.
  - Pushed 00:02:53 Asus time by LENH-3011 (AI-Automation\plans\ca-truc):
    six pre-push checks pass (no game file differs 9498fa5..49f9363;
    index.pck 7027436 bytes, EXPORT_VERIFIED; craft_prepush pass, 0 pixels,
    research\ca-prepush-1129-235924). Only the html channel was pushed; the
    windows channel stays at build 92 and Game Lab 2 took the exe off the
    page.
  - itch said "extracting" until 00:13:09 (about ten minutes with no
    playable frame on the page). Then five files 200 by HEAD, the page
    points to 19193285-2539537 only, the bare frame shows the language
    screen and BEGIN SHIFT ONE with no QUIT.
  - Game Lab 2 saved the page text at 00:21 (18 minutes after the push; the
    plan said under 15). Its 21 checks pass on a fresh curl at 00:25; the
    page frame runs the game to the language screen. docs/store/itch-page.md
    has the page as applied.
  - Measured on the live bare frame (AI, script keys, English, 3 runs): a
    reload 150 ms and 1000 ms after the key that opens the closing card, and
    one right after the code was typed out, all kept shift_one_code in
    progress.json; CONTINUE SHIFT ONE led back to the card with the same
    code (plans\ca-truc\DO-FS1-SAU-TAI-LAI-3011.md).
  - tests/fixtures/checkpoints/build93.json (written by this source with
    lo4\gen_fixture.gd; differs from 92's only in the two shortened opening
    transcript lines), RELEASED += 93, both Windows presets to 0.94.0.0,
    docs/store/builds.md row.
  - NOT CHECKED: a real keyboard and a real player on the live demo; a
    play to the closing card inside the page's own frame (script keys do
    not reach it); the O key's form tab; tab close right after the card;
    other browsers; ui_arm.wav by ear; a gamepad.
  - Not on itch: batches 60 (WIP), 63, 70-76 wait on their branches.
- 2026-11-30 (Asus, cont. 195, Game Lab on Fable 5.2): SEVEN BATCHES MERGED
  INTO MAIN, ONE AT A TIME (cfb5677; NOT on itch, which stays at build
  2539537 from 9498fa5). Strangers who have finished the game: 0.
  - Order and merge commits: 63 pad B on a closing card (eeaa354), 70
    CONTINUE brings back REPORT FILED and keeps the shift-one code
    (5e646dd), 71 two pixels of air for Chinese and Japanese (2a8be9f), 73
    the audit cache names SB-17's key (af2ca77), 74 the quit test's
    asserts (72b9f02), 75 the shift log names the briefing's speaker in
    the language (b3ee89c), 76 a reload right after a save keeps it
    (cfb5677). No conflict. The whole suite after each merge: TESTS PASSED
    seven times (AI-Automation/plans/ca-truc/gop-3011/gop.txt).
  - Batch 60's WIP commit 0efeece (suite red on its own) came in as the
    parent of batch 71, which finishes it. Batch 72 is not merged.
  - docs/store/itch-page.md: the old "Page body" is marked not live and its
    save sentence now says what the live page says.
  - NOT CHECKED on the merged tree: the five release gates, a web or exe
    export, any look by eye; batch 76 inside the itch frame and with a real
    keyboard; batch 75 on the exe; a maintainer's read of the whole merged
    diff 7b58064..cfb5677 (each batch was reviewed on its own branch).
- 2026-11-30 (Asus, cont. 196, Game Lab on Fable 5.2): BATCH 78 MERGED, THE
  GATES RUN ON MAIN (a865e9c; NOT on itch, which stays at build 2539537
  from 9498fa5). Strangers who have finished the game: 0.
  - Batch 78 (231c12c, merge a865e9c): submit_report() sets
    _payoff_owed_chapter_id as soon as the report is accepted, so the
    pillar checkpoint already says the REPORT FILED card is owed. Before,
    a tab closed or reloaded in the 0.45 s the stamped report stands made
    CONTINUE open on END OF SHIFT and the conclusion's own card was never
    shown (found by a Copilot read of the merged diff, reproduced with
    gop-3011/probe_b90_hold_close.gd before any fix). Three lines, written
    by Cursor; tests/test_lo78_payoff_owed_at_filing.gd written from the
    spec first. One outside review: one low finding, the gap between the
    two checkpoint writes inside one call, older than this batch, left.
  - The same read of 7b58064..cfb5677 (scripts) found nothing else.
  - Gates on a865e9c, every line as on 1b8b273
    (AI-Automation/plans/mau-cursor-foreman/lo28/gates-98.txt): TESTS
    PASSED, RUN_CERT 11 of 11, WALK_AUDIT 19, MOUSE_CERT, VISUAL_CHECK 11,
    EXIT_GATE leaked=0, six exports rc=0 EXPORT_VERIFIED, both exes
    leaked=0, 8 languages 0 hard misses, old saves 66-93 open.
  - Batch 77 (an opening trial behind the feature opening_trial, branch
    lo77/opening-trial, 00aa58e) is NOT merged; its three lines are
    placeholders until the owner approves each.
  - Owed before the next itch push: the pck size in
    plans/ca-truc/LENH-3011-DAY-DEMO.md is stale (now 7033084);
    craft_prepush.ps1 passes when the Study README has no width line at
    all; icudt_godot.dat is packed in both index.pck and music.pck.
  - NOT CHECKED: a reload inside 0.45 s in a real browser; batches 76 and
    71 by eye on the merged web build; batch 75 on the exe.
- 2026-12-01 (Asus, cont. 197, Game Lab on Fable 5.2): BATCH 79 MERGED, THE
  DEMO KEEPS THE LAST FS1 CODE THROUGH A NEW GAME. Not pushed to itch.
  - Batch 79 (4dd4466, merge a59e3e7): in the demo a new game (R twice on
    the end card, R twice in the pause menu, NEW GAME on the title) forgot
    the FS1 code for good, and the demo's pause menu never showed it
    (Copilot reads B99 and B111, reproduced with
    tests/test_lo79_fs1_code_kept.gd, red 26 before any fix).
    ProgressService keeps last_shift_one_code (progress.json key of the
    same name; an earlier build's shift_one_code is read as the last
    code); forget_shift_one_code() leaves it; in the demo
    stored_completion_code() answers it when no FRG code is kept, so the
    pause menu and SETTINGS on the title show it and O opens the form
    with it. The run's own code is still forgotten, so the next filing
    mints its own. 22 lines by Cursor, one round; the test written from
    the spec first; 7 of 7 mutants caught. One outside review (Copilot,
    read only): nothing that blocks.
  - Gates on a59e3e7, every line as on a865e9c
    (AI-Automation/plans/mau-cursor-foreman/lo28/gates-99.txt): TESTS
    PASSED, RUN_CERT 11 of 11, WALK_AUDIT 19, MOUSE_CERT, VISUAL_CHECK 11,
    EXIT_GATE leaked=0, six exports rc=0 EXPORT_VERIFIED, both exes
    leaked=0, 8 languages 0 hard misses, old saves open. web_demo
    index.pck is now 7033164, web index.pck 7033116.
  - Owed: the end card's warning still reads "R again erases this run and
    its code" though the code now stays in the pause menu (eight
    languages to change); the pause menu draws the FS1 code under
    COMPLETION CODE while the card says SHIFT ONE CODE; a pad-only player
    has no way from the card to the form (B108); O does nothing while the
    card's words are still arriving (B114, not timed). Still owed from
    cont. 196: craft_prepush.ps1 and the second ICU copy.
  - NOT CHECKED: batch 79 on the exe or in a browser (harness only);
    whether a browser keeps user:// between visits inside the itch frame;
    O opening the form tab from inside the itch frame on a real key.
- 2026-12-01 (Asus, cont. 198, Game Lab on Fable 5.2): BUILD 94 IS LIVE ON
  ITCH, the shift-one demo from a59e3e7 (batch 79: the last FS1 code is kept
  through a new game). Web only; the windows channel stays at 92.
  - Pushed 00:27 by System HP's word under AGENTS 1b: butler html channel,
    userversion 94, itch build 2551065 (was 2539537, version 93). The page
    frame pointed to the new build at 00:43; between 00:28 and 00:43 the
    page showed no frame at all while itch extracted (15 minutes). The
    five files answer 200 by HEAD; the public page answers 200 logged out;
    the bare frame opens on the title (BEGIN SHIFT ONE, SETTINGS), no
    console errors.
  - Before the push: gates-99 on a59e3e7; the export carries only the
    feature demo_shift1 (no opening_trial anywhere but this file); Craft
    pre-push PASS, 0 pixels off the live first screen, four widths with no
    sideways scroll; one scripted play of build/web_demo at 127.0.0.1 to
    the end card (FS1-K00Q-YXP3, checker ok), R twice, the code still in
    progress.json as last_shift_one_code and drawn in the pause menu and in
    SETTINGS on the title
    (AI-Automation/research/phat-hanh-forge/lo79-web-0112).
  - Records: tests/fixtures/checkpoints/build94.json (identical to 93's),
    RELEASED += 94, the two Windows presets to 0.95.0.0, a row in
    docs/store/builds.md. Rollback zip of build 93:
    AI-Automation/research/phat-hanh-forge/lui-3011.
  - NOT CHECKED: batch 79 inside the itch page frame or on a real keyboard;
    whether a browser keeps the code between visits inside the itch frame;
    O opening the form tab on a real key; the exe.
- 2026-12-01 (Asus, cont. 199, Game Lab on Fable 5.2): BATCH 80 MERGED,
  progress.json HAS A MIRROR. Not pushed to itch (itch runs build 94).
  - Batch 80 (a48d4cb, merge 320a8ef): progress.json was the only place
    the demo's FS1 code lived; a file handed back cut off or missing loaded
    as nothing and the next save wrote the code away (Copilot read B125,
    reproduced with tests/test_lo80_progress_mirror.gd, red 50 before any
    fix). ProgressService takes a mirror as the checkpoint does (slot
    "progress", SaveMirror on the web): every save writes the same text
    there; a missing or unparseable file with a good mirror is read from
    it, answered as recovered and written again; a file that parses is read
    as before; clear() empties the slot. 47 lines by Cursor, one round; 9
    of 9 mutants caught. One outside review (Copilot B128, read only).
  - KNOWN LIMIT, left on purpose: a file that parses but is OLDER than the
    mirror wins, so a tab closed before IndexedDB took the write is not
    helped. Three scripted reloads on 30/11 (150 ms and later) found the
    code already in the file, and the end card mints a valid code again;
    ordering the two copies needs a revision counter in the file.
  - Gates on 320a8ef, every line as before
    (AI-Automation/plans/mau-cursor-foreman/lo28/gates-100.txt). web_demo
    index.pck is now 7034428, web 7034380; exes 0.95.0.0.
  - Build 94 on itch, looked at with Claude in Chrome
    (AI-Automation/research/phat-hanh-forge/v94-khung-itch-0112): inside
    the itch page frame the keys reached the title straight after Run game
    with no click in the frame, and the progress code was still there after
    a page reload; the extension cannot hold a key, so the room was not
    walked there. On the bare frame (walked with scripted keys) one O sent
    by the extension opened the form tab with entry.262892784 carrying the
    card's code and the first box filled; nothing was typed or sent. After
    R twice the pause menu still drew the code.
  - Owed, unchanged: the warning "R again erases this run and its code"
    now overstates (eight languages); COMPLETION CODE over an FS1 code in
    the pause menu; B108; B114; craft_prepush.ps1; the second ICU copy.
  - NOT CHECKED: O on the end card inside the itch page frame; any of this
    on a keyboard under a person's hands; Firefox, Safari; batch 80 in a
    browser (harness only).
- 2026-12-01 (Asus, cont. 200, Game Lab on Fable 5.2): BATCH 81 MERGED AND
  BUILD 95 IS LIVE ON ITCH, the shift-one demo from b4f2eea (batches 80 and
  81 together). Web only; the windows channel stays at 92.
  - Batch 81 (7cd9a33, merge 2d9b451, finding B126): the pause menu and
    SETTINGS called the demo's FS1 code COMPLETION CODE while the end card
    and the feedback form call it the shift-one code. pause_canvas.gd now
    picks the pattern by the code it holds: FS1 takes the end card's msgid
    "SHIFT ONE CODE: %s", any other code keeps COMPLETION CODE.
    completion_line() on the canvas and the menu answers the line as
    drawn. No new string; b4f2eea is tools/extract_ui_strings.py run
    again, because the msgid now has two sources (reference lines only,
    242 strings, no msgstr changed). 21 lines by Cursor in two rounds (the
    second moved a comment); tests/test_lo81_one_name_for_the_fs1_code.gd
    from the spec first, red 129; 7 of 7 mutants caught after a check of
    the drawn width was added (the first version let a layout that still
    drew the old name through). One outside review (Copilot B129, read
    only): no blocker.
  - Gates on b4f2eea, every line as gates-100
    (AI-Automation/plans/mau-cursor-foreman/lo28/gates-101.txt). The first
    run, on 2d9b451 (gates-101-lan1-2d9b451.txt), had two lines off:
    UI_STRINGS stale (fixed by b4f2eea) and MOUSE_CERT 4 problems, which
    passed 2 of 2 alone and in the second full run; that tool sends real
    mouse events and another session was clicking in an app at the time
    (cause not proven). web_demo index.pck 7035164.
  - Before the push: the export carries only demo_shift1 (opening_trial is
    in no preset); Craft pre-push PASS, 0 pixels off the live first
    screen; one scripted play of build/web_demo at 127.0.0.1 to the end
    card (FS1-K008-S2J9, checker ok), R twice, the pause menu and SETTINGS
    on the title both draw SHIFT ONE CODE: FS1-K008-S2J9, the code is in
    progress.json and in localStorage project_forge.save.v1.progress
    (batch 80 seen in a browser for the first time)
    (AI-Automation/research/phat-hanh-forge/lo81-web-0112).
  - Pushed 11:37 under AGENTS 1b by System HP's word: butler html channel,
    userversion 95, itch build 2557201 (was 2551065, version 94). The page
    showed no frame from 11:38 to 11:56 while itch extracted (19 minutes;
    15 the time before). After: five files 200 by HEAD, the public page
    200 logged out, the frame points to 2557201 only.
  - Records: tests/fixtures/checkpoints/build95.json, RELEASED += 95, the
    two Windows presets to 0.96.0.0, a row in docs/store/builds.md.
    Rollback zip of build 94: AI-Automation/research/phat-hanh-forge/lui-3011.
  - Owed, unchanged: the warning "R again erases this run and its code"
    overstates (eight languages); zh_CN renders SHIFT ONE CODE as
    "第一班完成码" (shift-one completion code), which still carries the
    word the form keeps for the FRG code; B108; B114; craft_prepush.ps1;
    the second ICU copy; an older valid progress.json wins over the mirror.
  - NOT CHECKED: build 95 inside the itch page frame; text sizes 125% and
    150% and the other eight languages in a browser (harness only); any
    of this under a person's hands; Firefox, Safari; the exe.
- 2026-12-01 (Asus, cont. 201, Game Lab on Fable 5.2): BATCH 83 MERGED,
  NOT PUSHED TO ITCH (itch stays at build 95). Real people: 0 FS1 codes
  from outsiders, 0 strangers finished shift one.
  - Batch 83 (2125079, merges 6e921e1 and 88afe47, finding B129hp): every
    save_progress() writes a count, "saves"; at a load, when the file and
    the mirror both parse, the higher count wins; equal or uncounted and
    the file wins as in batch 80. A load never changes the count (a
    recovery writes the file with the mirror's count). Only
    scripts/app/progress_service.gd changed (Cursor composer-2.5, one
    round). tests/test_lo83_newer_mirror_wins.gd: 35 FAIL on be71e27,
    then 0; 11 of 11 mutants caught; gates-102 line for line as gates-101.
  - Review b134 (Copilot through System Asus), ACCEPTED AS LIMITS, not
    fixed: two tabs (the count is per tab: tab A takes NEW GAME, tab B
    still holds the code and saves later and more often, B's mirror wins
    and the old run's code is back; no FS1 code is lost); a count of 2^53
    or more stops rising (damaged or hand-edited text only); a recovery
    says ok when writing the file failed (older than this batch).
  - Batch 82 is NOT in main: five repairs to the opening trial on branch
    lo77/opening-trial (25117da, 6bc5041), waiting for the owner's view
    of the trial exe and of the three sentences. When it is merged, the
    edge arrow's name plate at 150% changes with the switch off too
    (objective_pointer.gd is shared).
  - NOT CHECKED: a real browser (tab closed or F5 right after the end
    card), two tabs; that the browser's file is in fact older than the
    mirror there is still a guess nobody has measured.
- 2026-12-04 (Asus, cont. 202, Game Lab on Fable 5.2): BUILD 96 ON ITCH,
  THE DEMO OPENS WITH THE OPENING SCENE. Real people: 0 strangers finished
  shift one, 0 FS1 codes from outsiders (itch 30 days, read by Game Lab 2
  on 03/12 18:08: 140 views, 42 plays).
  - Why: the owner on 03/12: a game that drops the player into play with
    no intro does not say what to do or what the goal is. He approved the
    three sentences word for word; in-game instruction text is Game Lab's
    to decide through one reviewer (his rule of 03/12).
  - Batches 77, 82 and 85 merged (21c213f; 97d38dd adds a .gdignore).
    The scene shows four lines, ENTER, E or a click ends it:
    "You are the night-shift auditor." / "Night shift, Bay C." /
    "Do tonight's three tasks, then file the report." / the first-step
    line. The goal line is Game Lab's (review b154, Copilot: "checks" was
    easy to misread, so "tasks"). The four strings and "ENTER skip" are in
    ui.pot (246 strings) and the eight .po files (Cursor composer-2.5, two
    rounds; ja and zh_CN skip hints set by hand, the pixel font has no
    glyph for the usual zh word, so zh_CN says "ENTER continue").
  - Only the preset "Web Demo" carries opening_trial. With it on, the
    recorded briefing and the time-rule page are not presented (they go
    to the shift log). Every other preset is as before.
  - Tools: playtest_run.gd and playtest_walk.gd exit 1 on FAILED; the walk
    audit and visual_check.gd take --opening (second picture set,
    tests/fixtures/visual_opening, pose opening_lines).
  - gates-103 on 21c213f: every line passed, with and without --opening.
    Review b155 (Copilot through System Asus): 4 findings, 1 blocker (the
    pack lacked the passing --opening picture runs; gates-103 has them);
    the click-skip guess did not reproduce (MOUSE_CERT_opening). No code
    changed after review.
  - Pushed 00:17 under AGENTS 1b: Craft pre-push PASS, 0 pixels off;
    butler html channel, userversion 96, itch build 2582580 (was 2557201).
    itch extracted until 00:26:55 (ten minutes with no frame on the
    page). After: five files 200 by HEAD, the page points to 2582580
    only, the bare frame shows the scene and ENTER ends it at the
    first-step line; on the page, Run game loads that frame at 1024x576.
  - Records: tests/fixtures/checkpoints/build96.json (identical to 95's),
    RELEASED += 96, the two Windows presets to 0.97.0.0, a row in
    docs/store/builds.md. Rollback zip of build 95:
    build/store/project-forge-web-demo-95.zip.
  - NOT CHECKED: the scene's pace in a foreground browser (the checking
    Chrome ran at about 1 frame a second, so the 19.3 s of the harness
    was not seen); the scene in the other eight languages on a screen;
    ja, vi and zh_CN read by a speaker; text sizes 125% and 150%; a
    picture of the game inside the page frame (screenshots timed out);
    Firefox, Safari; the exe; anything under a person's hands.
  - Owed: the exe and the full web build have no opening scene; the
    itch page text is Game Lab 2's and may need a line about it.
- 2026-12-04 (Asus, cont. 203, Game Lab on Fable 5.2): THE OPENING SCENE IS
  ON IN THE WINDOWS BUILD AND THE FULL WEB BUILD; NOTHING PUSHED (batch 86,
  System HP's note of 02:3x). Real people: 0 strangers have finished shift
  one; nobody can download the exe today (the Windows file has been hidden
  on the itch page since 30/11, the owner's word of 23/11).
  - export_presets.cfg: "Windows Prototype" and "Web" carry opening_trial
    (two lines, Cursor composer-2.5). "Web CrazyGames" and "Windows Epic"
    do not: not asked, still owed if those builds are ever shipped.
  - Tests from the brief (Claude): tests/test_lo86_opening_presets.gd; the
    two rows of OLD in tests/test_epic_store.gd. Red before, green after.
  - Gates on 3d61f23 (02:38 to 03:14, gates-104): suite, 22 full runs with
    and without the scene, walk, mouse and picture checks, exit gate, six
    exports, EXPORT_VERIFIED: all passed. The exported files carry the
    feature (read in the packs: windows exe "opening_trial", web
    "opening_trial", demo "demo_shift1,opening_trial", Epic unchanged).
  - Seen: the full web export on localhost shows the four lines and ENTER
    ends at the first-step line (the browser pane ran slowly again).
  - Review b156 (Copilot through System Asus): OK TO SHIP, 5 findings, 0
    blockers, no code change (dev/bao-2911/b156/TRIAGE.md).
  - Not pushed, System HP agreed 03:2x: a push to the windows channel
    reaches nobody and might unhide the file. The gated exports are kept:
    build/store/project-forge-windows-97-opening-not-pushed.zip (sha256
    ba53d6a8...) and project-forge-web-97-opening-not-pushed.zip
    (ad6ddc7b...). No row in docs/store/builds.md, no build97 fixture.
  - NOT CHECKED: the scene on a screen in the exe (no run opened the
    exported exe and looked); whether butler push unhides a hidden file;
    everything listed under cont. 202.
