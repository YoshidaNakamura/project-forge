# Prototype Requirement Checklist

- [x] Godot 4.x, GDScript, true 2D top-down, local-only. — PASS (Godot 4.7.1; `project.godot` 640×360 CanvasItem stretch; no network/backend)
- [x] One cargo room, one controllable worker, one NPC, one terminal, one static surveillance image. — PASS (`scenes/cargo_room.tscn` + headless boot/playthrough tests)
- [x] Exactly four clues, six meaningful actions, thresholds at actions 3 and 5, six board nodes. — PASS (`content/chapter_1.json` + `test_prototype_playthrough.gd`)
- [x] Three duties, two report hypotheses, one neutral prototype conclusion. — PASS (content + `conclusion_copy`; report tests)
- [x] Correct interpretation and plausible-wrong interpretation are both authored; report does not reveal correctness. — PASS (`command_coverup` / `mara_sabotage`; `test_report_service.gd` asserts no `is_canonical`/`correct` exposure)
- [x] Movement, reading, board arrangement, hints, pause, and settings do not advance time. — PASS (free-read `action_count` stays 0 in `test_chapter_state.gd`; only six authored interactions set `advances_time`)
- [x] Interaction result applies atomically; duplicate interaction cannot duplicate action count or clue. — PASS (`test_chapter_state.gd` / evidence registry tests)
- [x] Stable checkpoint follows each meaningful action; backup and chapter-start fallback work. — PASS (`test_checkpoint_service.gd` corrupt-current→backup and corrupt-both→chapter_start)
- [ ] Original placeholder art tests dark industrial ark, neon signage, integrated greenery, crowd density, and mystery. — PENDING (founder visual review at 1×/2×; art present, mood not claimed)
- [x] Founder GPT-Image reference is neither shipped nor traced. — PASS (no reference asset in tree; provenance states procedural/original)
- [ ] Provenance exists for every art/audio artifact. — FAIL (ledger covers all 15 `assets/art`+`assets/audio` files, but all rows remain `review-required`; founder approval not granted — do not forge `approved`)
- [x] Distinct ambience, action, clue, board-ready, and warning sounds exist with captions. — PASS (audio files + `accessibility_captions.json` + `test_accessibility_contract.gd`)
- [ ] Keyboard movement/interact/board path passes; 150% text has no critical clipping. — PENDING (founder playtest; not run interactively this session)
- [x] No clue or state is communicated only by color or audio. — PASS (automated accessibility contract: captions + clue body text; reduced-lights smoke still PENDING founder)
- [ ] Eight fresh participants receive no facilitator explanation. — PENDING (revision-log: sessions not run)
- [ ] Action-time gate is at least 5/8. — PENDING (not run)
- [ ] Evidence-backed conclusion gate is at least 5/8. — PENDING (not run)
- [ ] Brute-force count is at most 2/8. — PENDING (not run)
- [x] Ten-minute content authoring is at most 12 work hours after tools exist. — PASS (`docs/prototype/content-authoring-trial.md`: 0.02 active hours)
- [ ] Sight, sound, feel, and mystery gates in this plan are recorded. — PENDING (not run; revision-log blocked)
- [ ] At most two revision loops; a remaining failed gate produces kill/pivot. — PENDING (human gates unrun — cannot enter revision arithmetic)
- [x] No combat, multiplayer, backend, full VO, ending production, five-chapter production, six-NPC cast, Steam integration, localization, analytics, or production content pipeline. — PASS (scope/forbidden path scan clean; placeholder rg clean)

## Verification run (2026-07-19)

### Automated
- Clean import: PASS after fix — deleted `.godot`, `Godot_v4.7.1-stable_win64_console.exe --headless --path . --editor --quit` exit 0. Initial crash (`EXITCODE=-1073741819`) was caused by Godot treating `provenance.csv` / `playtest-observation.csv` as `csv_translation`; fixed with `assets/provenance.csv.import` `importer="keep"` and `docs/.gdignore`.
- Headless tests: PASS — `TESTS PASSED`, exit 0 (`--script res://tests/run_tests.gd`).
- Provenance scan: FAIL — missing rows: none (after adding `assets/art/cargo_tileset.tres`); unapproved: all 15 rows `review-required` (expected; not forged to `approved`).
- Scope/forbidden scan: PASS — no out-of-scope paths; placeholder rg: no hits in `content` / `scripts` / `scenes` / `docs/prototype`.
- Consistency scan: PASS — interface names consistent; clue/threshold IDs match `content/chapter_1.json`; all 42 unique `res://` paths resolve on disk.

### Manual / blocked
- Keyboard critical path: PENDING — founder (interactive Godot playthrough not run this session; six-action flow covered by headless `test_prototype_playthrough.gd` only).
- Checkpoint corruption recovery: PASS (automated) — `test_checkpoint_service.gd` covers corrupt current→backup and corrupt both→chapter_start; no live userdata `checkpoint.json` present to corrupt safely.
- Windows export: BLOCKED — No export template found at:
  - `C:/Users/minhn/AppData/Roaming/Godot/export_templates/4.7.1.stable/windows_debug_x86_64.exe`
  - `C:/Users/minhn/AppData/Roaming/Godot/export_templates/4.7.1.stable/windows_release_x86_64.exe`
  (`--export-debug "Windows Prototype"` failed; `build/windows/ProjectForgePrototype.exe` not produced.)
- Eight-participant gates: PENDING — not run
- Sight/sound/feel/mystery: PENDING — not run

### Gate arithmetic
- Action-time pass count ≥ 5/8: PENDING (not run)
- Evidence-backed conclusion count ≥ 5/8: PENDING (not run)
- Brute-force count ≤ 2/8: PENDING (not run)
- Authoring active hours ≤ 12: PASS — 0.02 h (authoring trial doc)
- Target identification count ≥ 6 for all four targets: PENDING (not run)
- Both escalations noticed count ≥ 5: PENDING (not run)
- Audio distinction count ≥ 6: PENDING (not run)
- Pressure rating 4–5 count ≥ 5: PENDING (not run)
- Movement felt timed count ≤ 2: PENDING (not run)
- Command-before-breach interpretation count ≥ 5: PENDING (not run)

### Experiment decision
**BLOCKED — cannot declare prototype successful.**

Software/automated checks are largely green (clean import, headless tests, scope/consistency). Experiment success is blocked pending founder playtest + provenance approval + export templates. Do not invent playtest data; do not treat unrun gates as fail/kill/pivot.

Founder must complete:
1. Install Godot 4.7.1 Windows export templates; re-run export smoke
2. Approve or revise provenance for art/audio (status → approved)
3. Run eight fresh participants per playtest-protocol; fill observation CSV + revision-log gates
4. Manual keyboard playthrough + recovery + 150% text / reduced lights smoke if not done
