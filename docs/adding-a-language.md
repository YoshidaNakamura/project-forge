# Adding a language fast

The order is pot -> po -> font cut -> image check. Steps 1-6 and 8 run in the
cloud. Step 9 (the gates and export) runs on a real machine. `<code>` below
is the Godot locale code, e.g. `ko`, `it`, `pl`, `th`.

The cutscene has no voice: every word on screen is a translatable string. A new
language costs text and a font check, never a recording.

## 0. Before you start: which font path?

| Script of the new language | Font work |
|---|---|
| Latin (it, pl, nl, tr, id, cs...) | None if every letter is in Forge Pixel: Latin-1, Latin Extended-A, Vietnamese, Cyrillic (`tests/test_font_coverage.gd` RANGES). Turkish ı/ş/ğ and Polish ł/ś are in Extended-A. Letters outside those ranges: add them to `tools/generate_pixel_font.py` and the RANGES. |
| Cyrillic (uk, bg...) | Same as above. Check Ukrainian і ї є ґ by eye. |
| Chinese / Japanese variants (zh_TW, ...) | Step 5 cut, plus a new `FACES` entry. |
| Anything else (ko, th, ar, hi...) | A new 12 px pixel fallback face: pick one, check its licence allows a sold game, add it to `FACES` in `scripts/app/font_fallbacks.gd`, and teach `tools/subset_cjk_font.py` to cut it. Arabic and Hebrew also need right-to-left layout: a project of its own, not a fast add. |

## 1. Register the code

- `scripts/app/settings_service.gd` `LANGUAGES`: add `{"code": "<code>", "name": "<name in itself>"}`.
  The LANGUAGE picker offers it only once step 2's overlay folder holds JSON.
- Test and tool lists that name every language. Find them with
  `grep -rln '"zh_CN"' tests tools scripts` and add `<code>` where the list is
  "every language" (e.g. `LANGS` in `tests/test_intro_cutscene.gd`,
  `tests/test_opening_options_fit.gd`, `tools/capture_intro.gd`). Leave lists that
  are about CJK only (`tests/test_cjk_coverage.gd` NAMES) unless the language is CJK.
- `tools/extract_ui_strings.py` `PLURAL_FORMS`: add the gettext rule if the
  language has more than two plural forms or none (ru, zh_CN, ja are the examples).

## 2. Story text: the overlay (pot step for the story)

```
python3 tools/export_content_strings.py --check   # English export current?
mkdir -p localization/content/<code>/copy
```

Copy each file of `localization/content/en/` (and `en/copy/`) to the same name
under `<code>/` and translate the values, never the keys. Missing keys fall back
to English, so you can ship in parts. Codes, numbers, times, `{tokens}` and `%s`
stay exactly as in English.

## 3. Interface text: the .po (pot -> po)

```
touch localization/ui.<code>.po
python3 tools/extract_ui_strings.py        # fills it from ui.pot, adds it to project.godot
python3 tools/extract_ui_strings.py --check
```

Translate every `msgstr`. Start a glossary `docs/i18n/glossary-<code>.md`
(copy the shape of `glossary-vi.md`): the never-translated names, the COMMIT
button word, the duty words. The cutscene lines are the `intro_cutscene.gd`
entries; use the button's own word for COMMIT, as the other languages do.

## 4. Text check

```
python3 tools/check_translations.py <code>
```

It must report **0 hard misses**. It protects digits, so write `2`, not `２`.
Read the "grew most" lines: long ones are where step 6 will fail.

## 5. Font cut (only if step 0 said so)

For a CJK face, with the Fusion Pixel 12 px release zip unpacked and fontTools
4.60.1 in a venv:

```
<venv>/bin/python tools/subset_cjk_font.py --zh <zh_hans.otf> --ja <ja.otf>
```

Re-run it **every time** a CJK `msgstr` changes. Then re-import, or the glyph
test reads a stale cache:

```
godot --headless --path . --editor --quit
```

## 6. Fit and timing tests

```
godot --headless --path . --script res://tests/run_tests.gd
```

The cutscene rules the suite holds for every language:

- each frame fits **4 lines** at 12 px in the 588 px caption box;
- the whole intro runs **45-70 s** at 15 characters a second (CJK counts double).
  Over 70 s: tighten the wording, don't change the speed;
- every text size is a **multiple of 12**. At 15 or 18 px the pixel font doubles
  pixels unevenly: that is how "và" turned into "wà".

## 7. Image check by eye (the step a test can't do)

```
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
  --script res://tools/capture_intro.gd -- --lang=<code>
```

Pictures land in `build/intro/<code>/intro_<n>_<id>.png`. Open all six at 100%
and look for: words past the box, empty boxes (missing glyph), accents cut or
merged, letters of two sizes on one line. Compare with the English set. Glyph
lists pass while the drawn letter is wrong, so this step is required, not optional.

## 8. Story screens

Run the other per-language checks the suite and `docs/i18n-plan.md` name
(`RUN_CERT --lang=<code>` under Xvfb writes 26 shots of the main screens).

## 9. Before it ships (real machine)

- `VISUAL_CHECK`, exports, `verify_export` and the release gates
  (`tools/release_gates.ps1`) on the HP or Asus: the cloud renderer is not the real one.
- A native speaker reads the intro and the first shift. Until then, say
  "machine translation, not checked by a native speaker" in the release note.
