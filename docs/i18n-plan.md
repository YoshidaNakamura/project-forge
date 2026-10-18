# Languages — plan (founder's request, 2026-10-18)

The founder, after his first play: "add a language pack, chosen on first
launch — Vietnamese, Chinese, Spanish… about eight of the world's most
spoken languages". This is the plan the work follows.

## Languages

English stays the source. Proposed targets, in phases:

| Phase | Languages | Script work |
|---|---|---|
| 1 | Tiếng Việt | Forge Pixel gains Vietnamese letters (stacked diacritics) |
| 2 | Español, Português (Brasil), Français, Deutsch | Forge Pixel gains Latin-1 / Latin Extended-A accents |
| 3 | Русский, 简体中文, 日本語 | Cyrillic drawn into Forge Pixel; CJK from an OFL-licensed 12 px pixel font as a fallback (e.g. Fusion Pixel / Ark Pixel), recorded in provenance |

Not planned: Hindi, Bengali, Arabic, Urdu — their scripts need complex
shaping (and Arabic right-to-left layout) that a 12 px bitmap pixel font
cannot carry legibly at 640x360. Revisit only with a vector font and a
larger text size.

## Status (2026-10-19, build 58)

Shipped: Tiếng Việt, Español, Português (Brasil), Français, Deutsch,
Русский, 简体中文, 日本語 - each machine-made (AI), each gated by
check_translations, the fit tests, a copy-edit pass, a blind solve (all
2 / 1 / 3) and a full RUN_CERT in the language. Vietnamese had a second,
deeper pass for players who read no English (CONTEXT cont. 113). Chinese and
Japanese are set in Fusion Pixel Font, cut to the characters they print
(re-run tools/subset_cjk_font.py whenever either translation changes;
test_cjk_coverage fails until it is).

## Architecture

- **Locale.** One setting, `language` (an ISO code), in settings_service:
  saved, restored, applied through `TranslationServer.set_locale`. First
  launch (no settings file) opens a LANGUAGE picker before the title: each
  language written in itself, the OS locale preselected. The pause menu gains
  a LANGUAGE row. Changing it restyles the open surfaces the way TEXT SIZE
  does.
- **Interface strings.** Every player-facing literal in scripts/ui and
  scripts/app goes through `tr()` with an English source string; translations
  live in `localization/ui.<lang>.po` (gettext, imported by Godot). Keys are
  the English text, so English needs no file.
- **Story text.** content/chapter_*.json and endings.json stay English and
  canonical. A translation is an overlay, `localization/content/<lang>/
  chapter_1.json`, keyed by stable paths (`interactions.<id>.text`,
  `clues.<id>.body`, `reports.<id>.label`, `briefing.text`, …). The content
  loader merges the overlay for the current locale and falls back to English
  for any missing key.
- **Never translated:** codes and identifiers (BIO-6, C-17, K-BLACK, C0-ASH,
  VG-0009, OH-0092, EV-0114, MV-04, SB-17, HC-9…), times (23:12), numbers,
  `{actions}`-style tokens, names (Mara Vale, Dr Sofi Rask, Ester Holm,
  I. Ilyan, Adeyemi, DV-4, Command when it is a proper noun).
- **Fonts.** Forge Pixel stays the face; tools/generate_pixel_font.py grows
  the glyphs each phase needs, procedurally, in the same hand. Theme fallback
  fonts carry what Forge Pixel cannot (CJK).

## Checks (each phase is gated by them)

- `tools/check_translations.py`: every overlay key exists in English; every
  code, number, time and token in an English string appears unchanged in its
  translation; no key left in English by accident; a length report.
- `test_text_fits_panels` runs per locale at 100/125/150%.
- The fairness tests stay English; a new test proves each language's overlay
  carries every line the fairness table pins (same keys).
- A blind solve per language by a model that reads that language, on the
  translated script cut before the answer key.
- Human review: Vietnamese by the founder in play; others by native readers
  among the testers where possible.

## Honesty

Translations are machine-made (AI) and the store page and credits say so
per language ("Vietnamese translation reviewed by the developer").

## The core, as built (branch claude/i18n-core)

- `SettingsService.language` (saved; empty until chosen) and `LANGUAGES`;
  `available_languages()` offers English plus every language whose folder
  `localization/content/<code>/` holds a JSON overlay.
- First launch: `scripts/ui/language_picker.gd` before the title when more
  than English is offered (English alone is saved as "en" without asking);
  `configure_for_test` turns it off for the harness and every tool. The
  pause menu's LANGUAGE row sits between DISPLAY and CAMERA.
- Interface: `tr()` throughout scripts/ui and scripts/app;
  `python tools/extract_ui_strings.py` writes `localization/ui.pot`, merges
  every `localization/ui.<code>.po` and lists them in project.godot.
- Story: `python tools/export_content_strings.py` writes the English maps,
  `localization/content/en/`; a translation copies a file to
  `localization/content/<code>/` and replaces the values. The loader merges
  it at each chapter load (Main: at boot and at each new shift).
- Gate: `python tools/check_translations.py <code>` (exit 1 on a hard miss);
  the suite runs `test_text_fits_panels` per offered language and
  `test_translations_ship_clean` over every offered overlay.
- A language goes live by adding its overlay folder (and `ui.<code>.po`,
  then re-running the extractor so project.godot lists it) - nothing else.
