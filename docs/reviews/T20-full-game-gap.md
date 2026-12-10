# T20: full game (3 shifts), what shifts 2 and 3 have and what is missing to sell

Report only, no code. Read at `claude/b101-stranger` fec9dab, 10/12/2026. Every claim cites file:line; "not found" means a grep of the repo found nothing.
Sizes: S = under a day, M = 1-3 days, L = over 3 days or waits on people/calendar.

## 1. What shifts 2 and 3 have in the repo

| | Shift 2 "Growth Ring B" | Shift 3 "Holding Row" |
|---|---|---|
| Listed in the run | content/chapters.json:4 | content/chapters.json:5 |
| Case (question, aha) | content/chapter_2.json:2-6 | content/chapter_3.json:2-6 |
| Content | 7 clues :55, 8 interactions :178, 3 duties, 3 reports :475 | 7 clues :55, 12 interactions :183, 3 duties, 3 reports :545 |
| Map | scenes/growth_ring.tscn (chapter_2.json:4), tools/build_growth_ring.gd | scenes/holding_row.tscn (chapter_3.json:4), tools/build_holding_row.gd |
| Art | backdrop AI-derived, approved (assets/provenance.csv:37); tiles :2 | backdrop AI-derived, approved (assets/provenance.csv:38); tiles :2 |
| Evidence board | chapter_2.json:372, slots :415 | chapter_3.json:433, slots :476 |
| Shift end | chapter_2.json:525-529 | chapter_3.json:598-602 |
| Music | growth_music.ogg (chapter_2.json:532) | holding_music.ogg (chapter_3.json:605) |

- Endings: 4 choices, 4 endings, 1 good, written for three shifts (content/endings.json:2, choices :11-44, endings :45-84).
- Tests: 32 of 195 files in tests/ name shift 2 or 3. Whole run to the good ending: tools/playtest_run.gd:6 (RUN_CERT); last pass on this branch per docs/reviews/T16-b101-stranger-fixes.md:12.
  Ending chain: tests/test_run_ending_flow.gd. Fair deduction: tests/test_story_fair_play.gd; blind solver 9/9/9 (docs/SESSION-LOG.md:2262).
  Resume across shifts: tests/test_chapter_boundary_resume.gd.
- Content verdict: shifts 2 and 3 are complete and playable; no content item is missing for a 3-shift game.

## 2. Missing to sell on itch (paid Windows download)

| # | Gap | Size | Depends on |
|---|---|---|---|
| G1 | Decide what "full game" is. itch says 3 shifts (docs/store/itch-page.md:301); roadmap and Steam draft plan paid = shifts 1-4, 1.0 = 5 (docs/store/ROADMAP-vi.md:24,26; docs/store/steam-page.md:9,29,47). No chapter_4 (content/chapters.json:2-6). | S (Minh) | none |
| G2 | A "sell" build: the full Windows build still shows the beta FS1 code and form key after shift one (docs/store/gates-b100-candidate.md:39-40). Only portal/Epic hide it (scripts/app/settings_service.gd:66-67); form link at scripts/app/main.gd:99, follow line :89. | S | G1 |
| G3 | Fresh full Windows export plus HP-only gates (VISUAL_CHECK, EXIT_GATE, exe run). Last Windows push is build 92 (docs/store/builds.md:35); builds 93-99 are web demo only (:36-41). | M | G2 |
| G4 | People who finish all 3 shifts: 0 strangers have finished even shift one (docs/SESSION-LOG.md:5207-5208). | L | G3 |
| G5 | Founder listening review of the shift 2 and 3 music is still pending (assets/provenance.csv:17-18). | S | none |
| G6 | itch page for a paid game: Windows file hidden since 30/11 (docs/store/itch-page.md:332-334); shift 2 and 3 screenshots taken down (:335-336); price and copy follow G1. | S | G1, G3 |
| G7 | 8 translations are machine-made, not read by native speakers (docs/store/steam-page.md:12,41). Either label them or get native reads. | S label / L read | none |

## 3. Extra for Steam

| # | Gap | Size | Depends on |
|---|---|---|---|
| S1 | No store choice found in docs/store; the decision date was 23/11 (docs/store/store-compare-vi.md:1). | S (Minh) | none |
| S2 | Steam account, 100 USD fee, 30-day wait before release (docs/store/ROADMAP-vi.md:30,45). | S work, 30 days | S1 |
| S3 | No Steam code in scripts/ (grep "steam": only vent steam, scripts/presentation/room_lighting.gd:259). Achievements are logged but sent nowhere: backend returns false (scripts/app/achievement_tracker.gd:3-4,25-28). A Steam preset + SDK plugin is needed for achievements; I believe a plain Steam build works without the SDK. | M-L | G2, S1 |
| S4 | Store art: 5 capsules, library art, screenshots at least 1920x1080 (docs/store/steam-page.md:54-67); current captures are 1280x720 (:67). | M | G1 |
| S5 | Steam page text out of date (Early Access 1-4 shifts, docs/store/steam-page.md:9,29,47). | S | G1 |

## 4. Three biggest risks

1. **Length vs price.** The whole game is about 35-45 min (docs/CONTEXT.md:21), against a 3-5 h plan (:20) and 7.99-9.99 USD (docs/store/steam-page.md:10). I believe Steam refunds anything played under 2 h, so a player can finish and still refund.
2. **No market proof.** The gate was 50 real feedbacks by 30/11 (docs/store/ROADMAP-vi.md:21); on 04/12 the log still says 0 strangers finished shift one (docs/SESSION-LOG.md:5207). A price set with no player data is a guess.
3. **Thin play, strong story.** R4: player agency 5, board as play 4, "would recommend for the writing, not as a deduction game" (docs/reviews/r4-story-eval.md:35,38). Shift 3 fairness was fixed (docs/SESSION-LOG.md:2262), but those play scores were never re-measured (not found in docs/reviews). Reviews of a paid game may say this.

Shortest path to itch: G1 -> G2 -> G3 -> G6, with G5 alongside; G4 is the real gate before setting a price.
