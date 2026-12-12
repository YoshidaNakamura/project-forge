# Store page text: draft for the paid 3-shift game (12/12/2026)

Replaces the Steam draft of 01/11 (Early Access, prices and dates there are void: shift 4 dropped 18/11, full 3-shift release, store not chosen yet; roadmap v4 item 7).
Draft by Muse (M-ST1, 12/12 00:4x) from a closed fact list; every sentence checked by Asus against the repo: 3 chapters `content/chapter_1..3.json` (Cargo Bay C, Growth Ring B, Holding Row; `action_budget` 7 each), 4 endings `content/endings.json`, sound captions `settings_service.gd`, 8 translations `localization/ui.*.po`, handover-tape intro `scripts/ui/intro_cutscene.gd`.
Not stated on purpose: total play length (not measured), price, date, achievements (Epic only), music (being replaced), what shifts 2-3 uncover. Trailer and screenshots: later (need new music).

## Short description (max 300 characters)
Project Forge is a pixel-art detective game set on a ship. As the night auditor you work three shifts, seven logged actions each, pinning and linking evidence for a report filed under your name.

## Long description
You take over the night audit on a ship. The auditor before you left a handover tape. Three shifts follow, in Cargo Bay C, Growth Ring B and Holding Row. In the first, a seal is broken in Cargo Bay C and the log blames a worker.

Each shift gives you seven actions: COMMITs logged under your name, and the report you file to end it. Walking, reading and the case board cost nothing. Pin evidence to the board, link it, and file your report at the end of the shift. Your report goes up the chain of command, so log only what you can prove.

After the third shift you make one last decision about the log. There are four endings.

## Features
- Three shifts: Cargo Bay C, Growth Ring B, Holding Row.
- Seven actions per shift, the last one your report; walking, reading and the board are free.
- Pin and link evidence, then file a report each shift.
- One final decision about the log; four endings.
- Keyboard, mouse and gamepad; captions for sounds.

## About this game (AI disclosure, verbatim)
The story and code were written with an AI assistant (Claude); the room backdrops, portraits and cover are AI images (Gemini); the music is four CC0 tracks by human composers from OpenGameArt (SRG774, Joth, Tsorthan Grove, Memoraphile); sound, type and interface are made by the game's own scripts; the translations are machine-made.

## Languages
English, Vietnamese, Japanese, Simplified Chinese, Spanish, French, German, Brazilian Portuguese and Russian. Translations are machine-made.

## Open points (Asus)
- 12/12: Grok Build GB-SP1 checked every claim against the repo (claude/eos-backend 1dddde1, tool-jobs/grok-build/KET-QUA.md); Asus re-checked by grep. Fixed 3: "the bay supervisor reads every line" (false in all 3 shifts: reports go to Command, shifts 2-3 are briefed by Adeyemi), "every action is a COMMIT" (6 COMMITs + 1 SUBMIT), and the AI credit wording (now matches scripts/ui/credits_panel.gd). Layer 2 (buyer read) and layer 3 (price) still NOT CHECKED as a page.
- Quality: CHƯA KIỂM with real readers (3-layer rule). Layer 2 (fresh-context buyer read) and layer 3 (price vs similar games) not done.
