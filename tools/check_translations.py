"""Check one language's translation against the English before it ships.

The gate each phase of docs/i18n-plan.md passes (Checks). For a language
code it reads the story-text overlay, localization/content/<code>/, against
the English export (localization/content/en/, tools/export_content_strings.py)
and, when there is one, the interface catalogue localization/ui.<code>.po.

Hard misses - exit 1:
  - an overlay key English does not have (a typo, or a line since removed),
    or a value that is not a string;
  - a code (BIO-6, C-17, K-BLACK, C0-ASH, OH-0092...), number, time
    (23:12), {token} or %s / %d in the English that the translation does
    not carry unchanged; in de, es, fr, pt_BR, ru and vi a decimal comma in
    the translation (4,1) counts as the English decimal point (4.1);
  - the shift rule's two cues: when ui.<code>.po translates "COMMIT" or
    "Walking, reading and the case board", the translated time rule must
    contain those words, or the HOW THE SHIFT RUNS card loses its colours;
  - in ui.<code>.po, a key name (ENTER, ESC, LEFT, a single capital...) or
    a key's cost tag (ENTER!, ESC~, ENTER#) the English hint has and the
    translation lacks: the hint row draws keycaps from them.
Reported, not failed:
  - untranslated keys: missing, empty, or identical to the English (a line
    of codes and names alone is allowed to stay as it is);
  - a name from the plan's never-translated list the English has and the
    translation does not (a case ending may have changed it on purpose);
  - a confirmation without its " — " or " - " (the commit tab is the words
    before it);
  - length: each file's ratio to the English, and the lines that grew most -
    test_text_fits_panels measures the real fit, per language.

Run:  python tools/check_translations.py vi
      python tools/check_translations.py vi --root tests/fixtures/localization/content
"""
from __future__ import annotations

import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONTENT_ROOT = ROOT / "localization" / "content"
UI_DIR = ROOT / "localization"

CODE = re.compile(r"(?<![A-Za-z0-9])[A-Z][A-Z0-9]*-[A-Z0-9-]*[A-Z0-9](?![A-Za-z0-9])")
# Bounded by ASCII letters and digits only, not \b: in Japanese and Chinese a
# time sits against a kana or a Han character ("23:10から"), which \b counts
# as a word character.
TIME = re.compile(r"(?<![A-Za-z0-9])\d\d:\d\d(?![A-Za-z0-9])")
NUMBER = re.compile(r"(?<![A-Za-z0-9.-])\d+(?:[.-]\d+)*(?![A-Za-z0-9-])")
TOKEN = re.compile(r"\{[a-z_]+\}")
FORMAT = re.compile(r"%[sd]")
KEY_NAMES = ["LEFT", "RIGHT", "UP", "DOWN", "ENTER", "ESC", "TAB", "SPACE"]
TAGS = "!~#"
NAMES = ["Mara Vale", "Sofi Rask", "Ester Holm", "Ilyan", "Adeyemi", "DV-4"]
CUES = ["COMMIT", "Walking, reading and the case board"]
LONGEST = 8
DECIMAL_COMMA = frozenset({"de", "es", "fr", "pt_BR", "ru", "vi"})
DECIMAL_COMMA_IN_TEXT = re.compile(r"(?<=\d),(?=\d)")


def _is_key(word: str) -> bool:
    bare = word.rstrip(TAGS)
    parts = [p for p in bare.split("/") if p]
    if not parts:
        return False
    # A lone A or I is an article or a pronoun; as keys they only come in
    # W/A/S/D.
    if len(parts) == 1 and parts[0] in ("A", "I"):
        return False
    return all(p in KEY_NAMES or re.fullmatch(r"[A-Z0-9]", p) for p in parts)


def hint_keys(text: str) -> set[str]:
    """The keys a hint line opens its segments with, as key_hint_row.gd reads
    them: segments split by " · " or a run of spaces, each led by keys joined
    by "/" or "or", a key's cost tag kept on it."""
    keys: set[str] = set()
    for segment in re.split(r" · |\s{2,}", text):
        words = segment.strip().split(" ")
        seen = False
        for word in words:
            if _is_key(word):
                keys.add(word)
                seen = True
            elif word in ("or", "/") and seen:
                continue
            else:
                break
    return keys


def protected(text: str) -> Counter:
    """The tokens a translation must carry unchanged, with their counts."""
    found: Counter = Counter()
    codes = CODE.findall(text)
    found.update(codes)
    rest = CODE.sub(" ", text)
    times = TIME.findall(rest)
    found.update(times)
    rest = TIME.sub(" ", rest)
    found.update(NUMBER.findall(rest))
    found.update(TOKEN.findall(text))
    found.update(FORMAT.findall(text))
    return found


def missing_tokens(english: str, translated: str, code: str = "") -> list[str]:
    want = protected(english)
    have = protected(translated)
    if code in DECIMAL_COMMA:
        normalized: str = DECIMAL_COMMA_IN_TEXT.sub(".", translated)
        have = have | protected(normalized)
    return sorted(token for token, count in want.items() if have[token] < count)


def only_codes_and_names(text: str) -> bool:
    rest = CODE.sub("", TIME.sub("", text))
    for name in NAMES:
        rest = rest.replace(name, "")
    return not re.search(r"[A-Za-z]{3,}", rest)


def read_po(path: Path) -> dict[str, str]:
    sys.path.insert(0, str(ROOT / "tools"))
    from extract_ui_strings import read_po as parse  # noqa: E402 - the one .po reader
    return parse(path)


def check_content(code: str, root: Path, english_root: Path, ui: dict[str, str]) -> tuple[list[str], list[str], dict]:
    hard: list[str] = []
    soft: list[str] = []
    stats = {"keys": 0, "translated": 0, "untranslated": 0, "files": 0}
    lengths: list[tuple[float, str, str]] = []
    folder = root / code
    for english_file in sorted(english_root.rglob("*.json")):
        rel = english_file.relative_to(english_root).as_posix()
        english = json.loads(english_file.read_text(encoding="utf-8"))
        overlay_file = folder / rel
        overlay = json.loads(overlay_file.read_text(encoding="utf-8")) if overlay_file.exists() else {}
        if not isinstance(overlay, dict):
            hard.append(f"{code}/{rel}: not a JSON object")
            continue
        stats["files"] += 1 if overlay_file.exists() else 0
        for key, value in overlay.items():
            if key not in english:
                hard.append(f"{code}/{rel}: {key} is not a key of the English")
            elif not isinstance(value, str):
                hard.append(f"{code}/{rel}: {key} is not a string")
        en_total = 0
        tr_total = 0
        untranslated = []
        for key, line in english.items():
            stats["keys"] += 1
            value = overlay.get(key)
            if not isinstance(value, str) or not value.strip() or (value == line and not only_codes_and_names(line)):
                untranslated.append(key)
                continue
            stats["translated"] += 1
            for token in missing_tokens(line, value, code):
                hard.append(f"{code}/{rel}: {key} drops {token!r}")
            for name in NAMES:
                if name in line and name not in value:
                    soft.append(f"{code}/{rel}: {key} does not carry the name {name!r}")
            # The tab is cut at " \u2014 ", " - " or " \u2015\u2015 " (dialogue_panel): Chinese
            # uses " - " and Japanese two U+2015, Forge Pixel's U+2014 being a narrow Latin dash.
            if key.endswith(".confirmation") and " \u2014 " in line and " \u2014 " not in value and " - " not in value and " \u2015\u2015 " not in value:
                soft.append(f"{code}/{rel}: {key} has no ' \u2014 ', ' - ' or ' \u2015\u2015 ' (the commit tab is the words before it)")
            if key == "briefing.time_rule":
                for cue in CUES:
                    shown = ui.get(cue, "")
                    if cue in line and shown and shown not in value:
                        hard.append(f"{code}/{rel}: {key} does not contain {shown!r}, "
                            f"ui.{code}.po's \"{cue}\" (the rule card colours those words)")
            en_total += len(line)
            tr_total += len(value)
            lengths.append((len(value) / max(1, len(line)), f"{rel}: {key}", f"{len(line)} -> {len(value)}"))
        stats["untranslated"] += len(untranslated)
        if untranslated:
            shown = ", ".join(untranslated[:6]) + (f" ... (+{len(untranslated) - 6})" if len(untranslated) > 6 else "")
            soft.append(f"{code}/{rel}: {len(untranslated)} of {len(english)} untranslated: {shown}")
        if en_total:
            soft.append(f"{code}/{rel}: length {tr_total / en_total:.2f}x the English over its translated lines")
    lengths.sort(reverse=True)
    for ratio, where, sizes in lengths[:LONGEST]:
        if ratio > 1.3:
            soft.append(f"grew {ratio:.2f}x ({sizes} chars): {where}")
    for extra in sorted(folder.rglob("*.json")) if folder.exists() else []:
        rel = extra.relative_to(folder).as_posix()
        if not (english_root / rel).exists():
            hard.append(f"{code}/{rel}: no English file of that name")
    return hard, soft, stats


def check_ui(code: str, ui: dict[str, str]) -> tuple[list[str], list[str], dict]:
    hard: list[str] = []
    soft: list[str] = []
    translated = {k: v for k, v in ui.items() if v}
    for msgid, msgstr in translated.items():
        if Counter(FORMAT.findall(msgid)) != Counter(FORMAT.findall(msgstr)):
            hard.append(f"ui.{code}.po: {msgid!r} changes its %s / %d")
        for token in missing_tokens(msgid, msgstr, code):
            if not FORMAT.fullmatch(token):
                hard.append(f"ui.{code}.po: {msgid!r} drops {token!r}")
        for key in sorted(hint_keys(msgid)):
            if key not in msgstr.replace("·", " ").split():
                hard.append(f"ui.{code}.po: {msgid!r} drops the key {key!r}")
        for opening in ("[B] ", "[ ] "):
            if msgid.startswith(opening) and not msgstr.startswith(opening):
                hard.append(f"ui.{code}.po: {msgid!r} must open with {opening!r} (the duty list reads it)")
    stats = {"strings": len(ui), "translated": len(translated)}
    if ui and len(translated) < len(ui):
        soft.append(f"ui.{code}.po: {len(ui) - len(translated)} of {len(ui)} untranslated")
    return hard, soft, stats


def main(argv: list[str]) -> int:
    args = [a for a in argv if not a.startswith("--")]
    root = CONTENT_ROOT
    if "--root" in argv:
        at = argv.index("--root")
        if at + 1 >= len(argv):
            print("--root needs a folder")
            return 2
        root = (ROOT / argv[at + 1]).resolve()
        args = [a for a in args if a != argv[at + 1]]
    if len(args) != 1:
        print(__doc__.split("\n\n")[-1].strip())
        return 2
    code = args[0]
    if code == "en":
        print("en is the source; nothing to check")
        return 0
    english_root = CONTENT_ROOT / "en"
    if not english_root.exists():
        print("localization/content/en is missing: run tools/export_content_strings.py")
        return 1
    po = UI_DIR / f"ui.{code}.po"
    ui = read_po(po) if po.exists() else {}
    if not (root / code).exists() and not po.exists():
        print(f"no translation for {code}: neither {root.relative_to(ROOT) if root.is_relative_to(ROOT) else root}/{code}/ nor {po.relative_to(ROOT)}")
        return 1
    hard, soft, stats = check_content(code, root, english_root, ui)
    ui_hard, ui_soft, ui_stats = check_ui(code, ui)
    hard += ui_hard
    soft += ui_soft
    for line in soft:
        print(f"  note: {line}")
    for line in hard:
        print(f"  MISS: {line}")
    print(f"{code}: story {stats['translated']}/{stats['keys']} lines translated in {stats['files']} file(s); "
        f"interface {ui_stats.get('translated', 0)}/{ui_stats.get('strings', 0)}; {len(hard)} hard miss(es)")
    return 1 if hard else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
