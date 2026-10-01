# R3-10 / R3-08 audio: the generator and measurement half

Studio review round 3, item R3-10 (SFX laptop speakers can play) and step 1 of
R3-08 (commit.wav). This is the asset and tooling half: every cue re-voiced and
re-levelled in the generator, a level table, a metrics gate, and the file set
for the decisive screens. The in-game wiring of the new cues is a later code
item; its call sites and gains are listed at the end.

Tree: `forge-r3-audio`, branch `r3-audio`. Nobody here can listen, so every
claim below is a measurement: `tools/audio_metrics.py` and the generator's
`verify_sfx` print the same numbers.

## What changed

- `tools/generate_prototype_audio.py` - SFX only by default (`--sfx-only` says
  it out loud). The ambiences and tension beds moved behind `--beds`, which
  renders into `build/audio_beds/` and can no longer write an `.ogg` under
  `assets/audio`; every run ends by asserting that no shipped `.ogg` changed.
  Each SFX job seeds its own RNG (`job_rng`), pins its level by the loudest
  50-ms RMS to `assets/audio/sfx_levels.json` (`settle_rms50`), and passes the
  score generator's band rule: at most 55% of its energy under 120 Hz, at
  least 40% in 120-1000 Hz. No cue needed an exception.
- `assets/audio/sfx_levels.json` - the one table (R3-10 sharper fix): per cue
  the authored file level (`file_db`), the gain the game should play it at
  (`book_db`), its family and the family target. The generator reads it to
  set levels; the checker reads it for targets and reports call sites that
  drift from `book_db`. Call sites should read from it too (or copy it into a
  const table) when the wiring item lands.
- `tools/audio_metrics.py` - per cue: length, file level, spectral centroid,
  band shares, and for every place the game plays it (parsed from
  `scripts/**/*.gd` `UiMotion.cue(...)` calls and consts, scripts that load a
  path into a named `AudioStreamPlayer`, and `AudioStreamPlayer` nodes in
  `scenes/**/*.tscn`) the level as played. Exit 1 when a cue misses its
  family target by more than 3 dB, when a file's level is not the table's,
  when a file puts more than 55% of its energy under 120 Hz, when a `.wav`
  exists that the table does not list, or when code plays a cue the table
  does not know. `stamp.wav` is marked deprecated and is reported, not gated.
- `scenes/player.tscn` - `StepPlayer.volume_db` -12 -> -6.
- Re-voiced, same file names: `footstep_a/b`, `board_tick`, `board_pin`,
  `ui_open`, `ui_close`, `clue_acquired`, `board_ready`, `time_advance`;
  `warning` keeps its voice and only drops to its target level.
- New files: `commit.wav`, `commit_heavy.wav`, `ui_move.wav`, `ui_arm.wav`,
  `ui_refuse.wav`, with the `.import` sidecars Godot 4.7.1 wrote for them
  (`--headless --import`; the existing sidecars were not touched).

## Decisions

- **time_advance.wav is commit.wav under its legacy name.** main.tscn's
  `TimeAdvanceCue` still loads `time_advance.wav`, so the commit voice plays
  at every commit today, at its target, with no scene change. R3-08 step 1
  then only has to re-point the node at `commit.wav` (keep the node name -
  16 harnesses list it) and drop the stamp one-shot; delete
  `time_advance.wav` at that point. A separate "mechanical tick" would have
  been a third commit sound for one moment.
- **stamp.wav stays, frozen, and is still referenced**: `scripts/app/main.gd:996`
  (`_on_committed`) plays it at -6 dB. Nothing else in `scenes/` or
  `scripts/` names it (choice_canvas.gd's "stamp" is an emblem id). It is no
  longer generated; the metrics tool reports it as deprecated (-29.7 dB as
  played, 85% under 120 Hz) and does not gate it. Until the wiring item, the
  commit moment plays the new commit voice (via TimeAdvanceCue, -18 dB) over
  an inaudible stamp; after it, the stamp is gone.
- **clue_acquired has no target in the review.** I set its family (`clue`) to
  -22 +- 3: heavier than a pin (-26), lighter than the report (-18) - it is a
  notification, and R3-08 step 6 moves it to the moment the evidence card
  slides in.
- **board_tick's two live gains both pass at one file level.** The board and
  title moves play it at -12, un-pinning at -8 (`case_board.gd:183`). At a
  file level of -21.5 dB they land at -33.5 and -29.5, both inside -32 +- 3.
  The table's `book_db` is -10 (-31.5); the checker asks for the four sites
  to be unified there (below).
- **warning keeps its 980-Hz beeps.** The A/E rule was asked of clue_acquired
  and board_ready; an alarm off the score's key is a feature - it should not
  sit inside the music. Its thump and beeps already pass the band rule (30%
  under 120 Hz).
- **No DC test on cues.** The beds' `dc < 1e-3` is meaningless for an 18-ms
  cue (a decaying sine a few cycles long has a mean). The step a DC test
  guards against can only be at the end of a one-shot, so `verify_sfx`
  checks that the last sample is zero (`tail_fade`) instead.

## Before / after, as played

Loudest 50-ms RMS in dBFS, file level + the gain at the call site (the
review's method; my "before" numbers agree with the review's within 0.3 dB).
The SFX bus and Master are at 0 dB in `default_bus_layout.tres`; the player's
SFX slider is not included.

| cue | plays at | before: file / as played | under 120 Hz / note | after: file / as played | target | under 120 Hz |
|---|---|---|---|---|---|---|
| footstep_a | StepPlayer (-12 -> -6) | -29.3 / -41.3 | 58% | -24.0 / **-30.0** | -30 +- 3 | 2% |
| footstep_b | StepPlayer (-12 -> -6) | -30.2 / -42.2 | 60% | -24.0 / **-30.0** | -30 +- 3 | 2% |
| board_tick | case_board.gd:143, title_screen.gd:110/133 (-12) | -40.5 / -52.5 | 71% above 5 kHz | -21.5 / **-33.5** | -32 +- 3 | 1% |
| board_tick | case_board.gd:183 (-8) | -40.5 / -48.5 | | -21.5 / **-29.5** | -32 +- 3 | |
| board_pin | case_board.gd:186/195 (-6) | -28.8 / -34.8 | | -20.0 / **-26.0** | -26 +- 3 | 2% |
| ui_open | UiMotion._cue (-8) | -28.4 / -36.4 | 96% above 5 kHz | -24.0 / **-32.0** | -32 +- 3 | 0% |
| ui_close | UiMotion.closed (-10) | -28.4 / -38.4 | 96% above 5 kHz | -22.0 / **-32.0** | -32 +- 3 | 0% |
| time_advance | TimeAdvanceCue (0) | -12.3 / -12.3 | sine dings 880/620 Hz | -18.0 / **-18.0** | -18 +- 3 | 3% |
| clue_acquired | ClueCue (0) | -9.5 / -9.5 | glide 520-1240 Hz | -22.0 / **-22.0** | -22 +- 3 | 0% |
| board_ready | BoardReadyCue (0) | -11.8 / -11.8 | G3 B3 D4 | -18.0 / **-18.0** | -18 +- 3 | 0% |
| warning | WarningCue (0) | -11.3 / -11.3 | | -16.0 / **-16.0** | -16 +- 3 | 30% |
| stamp | main.gd:996 (-6) | -23.7 / -29.7 | 85% | unchanged, deprecated | (commit) | 85% |
| commit (new) | unwired; book 0 | - | | -18.0 / -18.0 | -18 +- 3 | 3% |
| commit_heavy (new) | unwired; book 0 | - | | -18.0 / -18.0 | -18 +- 3 | 7% |
| ui_move (new) | unwired; book -8 | - | | -24.0 / -32.0 | -32 +- 3 | 2% |
| ui_arm (new) | unwired; book -8 | - | | -24.0 / -32.0 | -32 +- 3 | 1% |
| ui_refuse (new) | unwired; book -8 | - | | -24.0 / -32.0 | -32 +- 3 | 1% |

## Spectral summary per cue (after)

Centroid and share of energy per band (20-120 / 120-1000 / 1000-5000 / above
5000 Hz), from `tools/audio_metrics.py`.

| cue | ms | centroid | low | mid | high | air | voice |
|---|---|---|---|---|---|---|---|
| footstep_a | 95 | 547 Hz | 2.0% | 86.8% | 10.6% | 0.2% | 5-ms heel click 1-3 kHz, 2 ms ahead of a plate ring 262-476 Hz, a sole scuff under both |
| footstep_b | 95 | 651 Hz | 1.6% | 84.1% | 13.8% | 0.1% | the same, plate detuned +4.5% |
| board_tick | 30 | 971 Hz | 1.4% | 85.5% | 9.2% | 3.5% | 3-ms tick over a 430/640/860 Hz body |
| board_pin | 85 | 693 Hz | 2.4% | 88.8% | 5.3% | 2.9% | push-in click, cork body 540/760/1180 Hz, wooden tock 268 Hz |
| ui_open | 100 | 680 Hz | 0.0% | 97.5% | 2.5% | 0.0% | air through a resonance gliding 420 -> 820 Hz, latch tick at the start |
| ui_close | 100 | 822 Hz | 0.1% | 95.0% | 4.6% | 0.3% | the same gliding down 820 -> 420 Hz, latch tick at 78 ms |
| ui_move | 18 | 748 Hz | 1.7% | 90.7% | 5.7% | 1.2% | 2-ms tick, 560/740 Hz body |
| ui_arm | 60 | 884 Hz | 1.0% | 86.5% | 10.8% | 1.4% | tick + 520/700 Hz body, then a higher one (780/1040 Hz) 26 ms later |
| ui_refuse | 110 | 527 Hz | 1.2% | 92.6% | 5.2% | 0.9% | two dull knocks through a 300/268 Hz resonance, no bright edge |
| commit | 95 | 808 Hz | 3.0% | 77.3% | 17.0% | 2.4% | 4-ms click, 15-ms paper slap 1.5-4 kHz, 30-ms chunk through 220-320 Hz (f0 268, Q 2.7), 165-Hz desk mode, return tick at 40 ms |
| commit_heavy | 210 | 625 Hz | 6.9% | 81.8% | 9.8% | 1.4% | the same on a heavier desk: 50-ms chunk 180-250 Hz, 140-Hz mode, 620-Hz latch ring at 92 ms |
| time_advance | 95 | 808 Hz | 3.0% | 77.3% | 17.0% | 2.4% | = commit |
| clue_acquired | 330 | 588 Hz | 0.0% | 97.7% | 2.3% | 0.0% | mallet A4 then E5, 55 ms apart |
| board_ready | 520 | 353 Hz | 0.0% | 99.8% | 0.1% | 0.0% | mallet A3, E4, A4 at 0/70/140 ms, a page settling |
| warning | 700 | 789 Hz | 30.2% | 62.5% | 6.4% | 0.8% | prototype voice kept: thump, three 980-Hz beeps |

## Gates

- `tools/audio_metrics.py` -> `AUDIO_METRICS_OK`, exit 0. Every cue I own
  passes with the gains the code uses today; none depends on a call-site
  change. The only FAIL line is the deprecated `stamp.wav` (not gated).
- MD5 of every `assets/audio/*.ogg`: identical to the reference list before
  the work, after every SFX render, and after the `--beds` dry run (which
  wrote its five files under `build/audio_beds/` only).
- Test suite (`--headless ... res://tests/run_tests.gd`): `TESTS PASSED`.
- `tools/verify_export.py`: its lint half prints `ART_LINT_OK`. Its pack check
  needs a fresh export (the tree's sources are newer than any build) and its
  required paths cover only the `.ogg` beds and `main.tscn`, not the `.wav`
  cues, so it was not run against a pack; nothing here changes what it
  would ask.
- Line endings: all new and edited text files are LF; Godot rewrote no
  existing `.import` sidecar.
- Reproducible: two further renders (one via `--beds`, one with no flags)
  produced byte-identical `.wav` files, so a re-render of one cue can never
  quietly change another.

## Recommended call-site gains (for the code item; not edited here)

The checker prints these as "table says ... change the call site, not the
file". Everything else already plays at `book_db`.

| file:line | cue | today | book_db | as played after |
|---|---|---|---|---|
| scripts/ui/case_board.gd:143 | board_tick | -12.0 | -10.0 | -31.5 |
| scripts/ui/case_board.gd:183 | board_tick | -8.0 | -10.0 | -31.5 |
| scripts/ui/title_screen.gd:110 | board_tick | -12.0 | -10.0 | -31.5 |
| scripts/ui/title_screen.gd:133 | board_tick | -12.0 | -10.0 | -31.5 |
| scripts/app/main.gd:996 | stamp | -6.0 | remove | (R3-08 step 1: commit.wav via TimeAdvanceCue) |

Better than four edits: a small loader (`UiMotion.gain("board_tick")`
reading `sfx_levels.json` once, or the table copied into a const Dictionary
in UiMotion) so the game and the checker share one number.

## Wiring list for the later code item

Gains are `book_db` from the table. Each new cue is a file already; each
line below is a `UiMotion.cue(self, "res://assets/audio/<cue>.wav", <gain>)`
unless said otherwise.

1. `scripts/app/main.gd:996` `_on_committed`: drop the stamp one-shot.
   `scenes/main.tscn:16`: point ext_resource 11 (TimeAdvanceCue's stream) at
   `res://assets/audio/commit.wav`; keep the node name. Then delete
   `assets/audio/time_advance.wav` and `stamp.wav` with their `.import`
   files and their rows in `sfx_levels.json`. commit.wav is 95 ms, so the
   klaxon 0.25 s later (R3-08 step 3, sharper fix) lands clear of it.
2. `scripts/ui/final_choice.gd` `_unhandled_input` (105-131): ui_right and
   ui_left -> `ui_move` -8; ui_accept on a locked choice (the refusal branch,
   ~121-123) -> `ui_refuse` -8; ui_accept on an open choice (the decision)
   -> `commit_heavy` 0.0.
3. `scripts/ui/report_panel.gd` `_unhandled_input` (97-129): ui_left/ui_up
   and ui_right/ui_down (104-113) -> `ui_move` -8; the first ui_accept
   (arming, 114) -> `ui_arm` -8; the filing ui_accept -> `commit_heavy` 0.0;
   ui_cancel (127) -> `UiMotion.closed(self)`.
4. `scripts/ui/pause_menu.gd` `_unhandled_input` (298-337): ui_down/ui_up
   (319-326) -> `ui_move` -8; ui_right/ui_left value nudges (`_adjust`, 339)
   -> `ui_move` -8 after each EFFECTS nudge so the row can be judged by ear;
   R (restart arm) -> `ui_arm` -8. The cue players inherit
   PROCESS_MODE_ALWAYS from pause_menu.tscn (process_mode = 3), so this needs
   a test, not new code (skeptic's note).
5. `scripts/ui/case_board.gd:165-167` ui_cancel: `UiMotion.closed(self)`
   before `hide()`, matching `main.gd:649` for B.
6. R3-05's refused press (main.gd:1825 "REPORT BLOCKED" and the fitting
   refusal) -> `ui_refuse` -8.
7. The acceptance test (headless): each of the above adds an
   `AudioStreamPlayer` with the named stream under the panel - ui_left/
   ui_right at the final choice, ENTER at a locked door, UP/DOWN and the
   first ENTER on the report, a pause-row move, ESC on the board.
8. After wiring, `tools/audio_metrics.py` will pick the new sites up by
   itself (it parses `UiMotion.cue` calls) and gate them against the table;
   flip `"wired": false` off in `sfx_levels.json` as each lands.
