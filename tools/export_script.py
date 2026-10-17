"""Write the game's whole text as one readable script, for reviewers.

The story lives in content/*.json, spread across interactions, clues,
thresholds, reports and endings - readable to the game, not to a person.
This tool lays it out in play order, chapter by chapter, the way a player
meets it: the briefing, the duties, every fitting and person with what
reaching it says, the alarms, the evidence each finding files, the
conclusions offered on the report, the closing card; then the final
question and the four endings. The answer key (which conclusion is the
true one, what each clue supports) is kept to a section at the end, so a
reviewer can read as a player first.

Run:  .venv/Scripts/python.exe tools/export_script.py
Out:  docs/script/project_forge_script.md
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONTENT = ROOT / "content"
OUT = ROOT / "docs" / "script" / "project_forge_script.md"


def load(name: str) -> dict:
    return json.loads((CONTENT / name).read_text(encoding="utf-8"))


def quote(text: str) -> list[str]:
    return ["> " + line if line else ">" for line in str(text).split("\n")]


def chapter_section(number: int, ch: dict, key: list[str]) -> list[str]:
    out = ["", "---", "", "## Shift %d - %s" % (number, ch.get("title", "")), ""]
    out += ["**The question this shift asks:** " + ch.get("central_question", ""), ""]
    out += ["*Room sound:* " + ch.get("ambience_caption", ""), "", "**Action budget:** %s actions that advance time." % ch.get("action_budget", "?"), ""]
    brief = ch.get("briefing", {})
    out += ["### Briefing (%s)" % brief.get("speaker", ""), ""] + quote(brief.get("text", "")) + [""]
    if brief.get("time_rule"):
        rule = brief["time_rule"].replace("{actions}", str(ch.get("action_budget", "?")))
        out += ["### How the shift runs (its own page, after the briefing)", ""] + quote(rule) + [""]
    out += ["### Duties shown on the HUD", ""]
    out += ["- " + d.get("label", "") for d in ch.get("duties", [])] + [""]

    clues = {c["id"]: c for c in ch.get("clues", [])}
    out += ["### What the player can do", ""]
    out += ["Each entry is a fitting or a person in the room. *Commit* entries spend an action and advance the shift's clock; *read* entries are free. Conditions say what must have happened first.", ""]
    for it in ch.get("interactions", []):
        kind = it.get("kind", "")
        cost = "commit - advances time" if it.get("advances_time") else "free"
        out += ["#### %s (%s, %s)" % (it.get("target", it.get("id", "")), kind, cost), ""]
        conds = []
        if it.get("requires"):
            conds.append("needs: " + ", ".join(it["requires"]))
        if it.get("forbids"):
            conds.append("closed once: " + ", ".join(it["forbids"]))
        if conds:
            out += ["*" + "; ".join(conds) + "*", ""]
        if it.get("prompt"):
            out += ["Prompt: \"%s\"" % it["prompt"], ""]
        if it.get("confirmation"):
            conf = it["confirmation"]
            conf_text = conf if isinstance(conf, str) else json.dumps(conf, ensure_ascii=False)
            out += ["Confirmation: \"%s\"" % conf_text, ""]
        if it.get("text"):
            out += quote(it["text"]) + [""]
        for cid in it.get("grant_clues", []):
            clue = clues.get(cid)
            if clue:
                src = clue.get("source", {})
                src_label = src.get("label", "") if isinstance(src, dict) else str(src)
                out += ["*Evidence filed:* **%s** (from %s)" % (clue.get("title", cid), src_label), ""] + quote(clue.get("body", "")) + [""]
    out += ["### Alarms during the shift", ""]
    for th in ch.get("thresholds", []):
        out += ["**After action %s - %s**" % (th.get("at_action", "?"), th.get("hud_text", "")), ""]
        if th.get("caption"):
            out += ["*Caption:* " + th["caption"], ""]
        if th.get("npc_line"):
            out += ["%s:" % th.get("npc_speaker", "")] + quote(th["npc_line"]) + [""]
    others = [c for c in ch.get("clues", []) if not any(c["id"] in it.get("grant_clues", []) for it in ch.get("interactions", []))]
    if others:
        out += ["### Other evidence records", ""]
        for clue in others:
            out += ["**%s**" % clue.get("title", clue["id"]), ""] + quote(clue.get("body", "")) + [""]
    board = ch.get("board", {})
    out += ["### The case board", "", "Slots the player fills before filing:", ""]
    for slot in board.get("slots", []):
        if isinstance(slot, dict):
            out.append("- **%s** - accepts %s" % (slot.get("label", slot.get("id", "")), ", ".join(slot.get("accepts", []))))
    out += ["", "### Conclusions offered on the report (the player files one)", ""]
    for i, rep in enumerate(ch.get("reports", []), 1):
        out += ["%d. %s" % (i, rep.get("label", ""))]
        key.append("- Shift %d, conclusion %d: %s%s" % (number, i, "**TRUE** (canonical)" if rep.get("is_canonical") else "false",
                   "; needs clues " + ", ".join(rep.get("required_clues", [])) if rep.get("required_clues") else ""))
    out.append("")
    cc = ch.get("conclusion_copy", {})
    if cc:
        out += ["### After filing - %s" % cc.get("title", ""), ""] + quote(cc.get("body", "")) + [""]
        if cc.get("command_line"):
            out += ["COMMAND:"] + quote(cc["command_line"]) + [""]
        if cc.get("npc_line"):
            out += quote(cc["npc_line"]) + [""]
    end = ch.get("chapter_end", {})
    if end:
        out += ["### Closing card - %s" % end.get("title", ""), ""] + quote(end.get("body", "")) + [""]
    for clue in ch.get("clues", []):
        if clue.get("supports"):
            key.append("  - clue \"%s\" supports: %s" % (clue.get("title", clue["id"]), ", ".join(clue["supports"]) if isinstance(clue["supports"], list) else clue["supports"]))
    return out


def main() -> int:
    order = load("chapters.json").get("chapters", [])
    paths = [Path(str(p).replace("res://", "")) for p in order] if order else sorted(CONTENT.glob("chapter_*.json"))
    lines = [
        "# Project Forge - the full script",
        "",
        "Generated by tools/export_script.py from content/*.json - do not edit by hand.",
        "",
        "A night-shift detective game on an ark ship, in three shifts (about forty minutes). The player is a records auditor: walking, reading and arranging evidence on a case board are free; committing to a finding spends one of a limited number of actions and advances the shift. Each shift ends when the player files one conclusion; no shift says whether it was right. After the third, the game asks one final question with four answers, and the ending depends on the answer and on how many of the three filed conclusions were true. Characters: the auditor (the player, unnamed); Mara Vale (she/her), a cargo worker in Bay C; I. Ilyan, the bay supervisor (heard only on a recording); Dr. Sofi Rask (they/them), the growth ring's scientist; Ester Holm (she/her), the archive keeper in the holding block; Adeyemi, the supervisor of the later shifts; DV-4, a held subject in the holding row; Command, the authority above them all.",
        "",
    ]
    key: list[str] = []
    for number, rel in enumerate(paths, 1):
        lines += chapter_section(number, json.loads((ROOT / rel).read_text(encoding="utf-8")), key)
    endings = load("endings.json")
    prompt = endings.get("prompt", {})
    lines += ["", "---", "", "## The final question - %s" % prompt.get("title", ""), ""] + quote(prompt.get("body", "")) + [""]
    for choice in endings.get("choices", []):
        lock = " *(open only if all three filed conclusions were true)*" if choice.get("requires_all_canonical") else ""
        lines += ["- **%s**%s - %s" % (choice.get("label", ""), lock, choice.get("consequence", ""))]
        if choice.get("detail"):
            lines += ["  " + choice["detail"]]
    lines.append("")
    for eid, ending in endings.get("endings", {}).items():
        lines += ["### %s%s" % (ending.get("title", eid), " (the good ending)" if ending.get("is_good") else ""), ""]
        for card in ending.get("cards", []):
            lines += quote(card) + [""]
        if ending.get("final_line"):
            lines += quote(ending["final_line"]) + [""]
    lines += ["", "---", "", "## Answer key (read last)", ""] + key + [""]
    lines += ["Endings by choice: " + ", ".join("%s -> %s" % (k, v) for k, v in endings.get("mapping", {}).items()), ""]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print("wrote %s (%d lines, %d words)" % (OUT, len(lines), len(" ".join(lines).split())))
    return 0


if __name__ == "__main__":
    sys.exit(main())
