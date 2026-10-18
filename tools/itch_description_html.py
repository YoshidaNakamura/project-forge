"""The itch page body as HTML, from docs/store/itch-page.md.

itch's description field is a rich-text editor; pasting Markdown there loses
the headings and lists. This turns the page body (from "Paste from here down"
to the next rule) into the small HTML subset itch keeps: paragraphs, h2
headings, bulleted lists, bold and code.

Run: .venv/Scripts/python.exe tools/itch_description_html.py [out.html]
"""
from __future__ import annotations

import html
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PAGE = ROOT / "docs" / "store" / "itch-page.md"
MARKER = "> Paste from here down into the description field."


def inline(text: str) -> str:
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", text)


def body_html(markdown: str) -> str:
    body = markdown.split(MARKER, 1)[1].split("\n---\n", 1)[0].strip()
    out = []
    for block in re.split(r"\n\s*\n", body):
        lines = block.strip().split("\n")
        if lines[0].startswith("### "):
            out.append("<h2>%s</h2>" % inline(lines[0][4:].strip()))
            continue
        if lines[0].startswith("- "):
            items: list[str] = []
            for line in lines:
                if line.startswith("- "):
                    items.append(line[2:].strip())
                else:
                    items[-1] += " " + line.strip()
            out.append("<ul>%s</ul>" % "".join("<li>%s</li>" % inline(i) for i in items))
            continue
        out.append("<p>%s</p>" % inline(" ".join(line.strip() for line in lines)))
    return "\n".join(out)


def main() -> int:
    result = body_html(PAGE.read_text(encoding="utf-8"))
    if len(sys.argv) > 1:
        Path(sys.argv[1]).write_text(result, encoding="utf-8")
    else:
        sys.stdout.reconfigure(encoding="utf-8")
        print(result)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
