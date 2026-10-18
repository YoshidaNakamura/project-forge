"""Dump the story's English text as flat key -> line maps, one per file.

The story lives in content/chapter_*.json, content/endings.json and
content/copy/*.json. A translation does not edit those: it is an overlay,
localization/content/<lang>/<file>.json, a flat map from a stable key to
the line in that language, which ContentLoader.localise merges over the
English key by key, falling back to English for any key it lacks
(docs/i18n-plan.md). This tool writes the English map each overlay is made
from, localization/content/en/<file>.json, with exactly the keys
ContentLoader.text_entries reads (tests/test_content_overlay.gd holds the
two to each other):

  title, central_question, briefing.text, briefing.time_rule,
  duties.<id>.label, thresholds.<id>.hud_text / caption / npc_line,
  clues.<id>.title / body / source.label,
  interactions.<id>.prompt / confirmation / text,
  board.nodes.<id>.label, board.slots.<id>.prompt, reports.<id>.label,
  conclusion_copy.title / body / command_line / npc_line (or mara_line),
  chapter_end.title / body / continue_line / final_line;
  endings.json: prompt.title / body / hint / hint_locked / locked_note,
  choices.<id>.label / detail / consequence, endings.<id>.title,
  endings.<id>.cards.<n>; copy/*.json: each key as it is.

Never listed: ids, flags, requires, codes, rooms, music, the design note
(aha) and speakers - a speaker is who speaks, and the faces, the colours
and the log know people by it.

Run:  python tools/export_content_strings.py           (writes localization/content/en/)
      python tools/export_content_strings.py --check   (exit 1 when it is stale)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONTENT = ROOT / "content"
OUT = ROOT / "localization" / "content" / "en"


def _fields(flat: dict, prefix: str, container: dict, fields: list[str]) -> None:
    for field in fields:
        if isinstance(container.get(field), str):
            flat[field if not prefix else f"{prefix}.{field}"] = container[field]


def _listed(flat: dict, prefix: str, items: list, fields: list[str]) -> None:
    for item in items if isinstance(items, list) else []:
        if isinstance(item, dict):
            _fields(flat, f"{prefix}.{item.get('id', '')}", item, fields)


def chapter_map(data: dict) -> dict:
    flat: dict[str, str] = {}
    _fields(flat, "", data, ["title", "central_question"])
    if isinstance(data.get("briefing"), dict):
        _fields(flat, "briefing", data["briefing"], ["text", "time_rule"])
    _listed(flat, "duties", data.get("duties", []), ["label"])
    _listed(flat, "thresholds", data.get("thresholds", []), ["hud_text", "caption", "npc_line"])
    for clue in data.get("clues", []):
        if not isinstance(clue, dict):
            continue
        at = f"clues.{clue.get('id', '')}"
        _fields(flat, at, clue, ["title", "body"])
        if isinstance(clue.get("source"), dict):
            _fields(flat, f"{at}.source", clue["source"], ["label"])
    _listed(flat, "interactions", data.get("interactions", []), ["prompt", "confirmation", "text"])
    board = data.get("board", {})
    if isinstance(board, dict):
        _listed(flat, "board.nodes", board.get("nodes", []), ["label"])
        _listed(flat, "board.slots", board.get("slots", []), ["prompt"])
    _listed(flat, "reports", data.get("reports", []), ["label"])
    if isinstance(data.get("conclusion_copy"), dict):
        _fields(flat, "conclusion_copy", data["conclusion_copy"],
            ["title", "body", "command_line", "npc_line", "mara_line"])
    if isinstance(data.get("chapter_end"), dict):
        _fields(flat, "chapter_end", data["chapter_end"], ["title", "body", "continue_line", "final_line"])
    return flat


def endings_map(data: dict) -> dict:
    flat: dict[str, str] = {}
    if isinstance(data.get("prompt"), dict):
        _fields(flat, "prompt", data["prompt"], ["title", "body", "hint", "hint_locked", "locked_note"])
    for choice in data.get("choices", []):
        if isinstance(choice, dict):
            _fields(flat, f"choices.{choice.get('id', '')}", choice, ["label", "detail", "consequence"])
    for ending_id, ending in (data.get("endings") or {}).items():
        if not isinstance(ending, dict):
            continue
        _fields(flat, f"endings.{ending_id}", ending, ["title"])
        for index, card in enumerate(ending.get("cards", [])):
            if isinstance(card, str):
                flat[f"endings.{ending_id}.cards.{index}"] = card
    return flat


def copy_map(data: dict) -> dict:
    return {key: value for key, value in data.items() if isinstance(value, str)}


def sources() -> list[Path]:
    return sorted(CONTENT.glob("chapter_*.json")) + [CONTENT / "endings.json"] + sorted((CONTENT / "copy").glob("*.json"))


def text_map(path: Path) -> dict:
    data = json.loads(path.read_text(encoding="utf-8"))
    if path.parent.name == "copy":
        return copy_map(data)
    if path.name == "endings.json":
        return endings_map(data)
    return chapter_map(data)


def render(flat: dict) -> str:
    return json.dumps(flat, ensure_ascii=False, indent=2) + "\n"


def main() -> int:
    outputs = {OUT / path.relative_to(CONTENT): render(text_map(path)) for path in sources()}
    total = sum(len(json.loads(text)) for text in outputs.values())
    if "--check" in sys.argv[1:]:
        stale = [p for p, text in outputs.items() if not p.exists() or p.read_text(encoding="utf-8") != text]
        for path in stale:
            print(f"{path.relative_to(ROOT)} is stale: run tools/export_content_strings.py")
        if not stale:
            print(f"localization/content/en is current ({total} strings in {len(outputs)} files)")
        return 1 if stale else 0
    for path, text in outputs.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8", newline="\n")
    print(f"wrote localization/content/en: {total} strings in {len(outputs)} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
