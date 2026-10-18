"""Cut the CJK fallback faces down to the characters the game prints.

Forge Pixel draws Latin, Vietnamese and Cyrillic; Chinese and Japanese come
from Fusion Pixel 12px (TakWolf, SIL OFL 1.1, no Reserved Font Name), set as
Forge Pixel's fallback by scripts/app/font_fallbacks.gd. The full faces hold
tens of thousands of glyphs; the game prints a few hundred. This keeps, for
each face, every character in that language's story overlay and interface
file, the language names the LANGUAGE picker shows, and the CJK punctuation
a translation reaches for - and nothing Forge Pixel already draws, so a
Latin letter or a digit never changes face mid-line.

Run after a zh_CN or ja translation changes (tests/test_cjk_coverage.gd
fails until it is):

    .venv/Scripts/python.exe tools/subset_cjk_font.py \
        --zh <fusion-pixel-12px-proportional-zh_hans.otf> \
        --ja <fusion-pixel-12px-proportional-ja.otf>

Out: assets/fonts/fusion_pixel_zh_hans.otf, assets/fonts/fusion_pixel_ja.otf.
The full faces are not kept in the repo; their licence is, beside the cuts
(assets/fonts/OFL-fusion-pixel.txt).
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from check_translations import read_po  # noqa: E402

FONTS = ROOT / "assets" / "fonts"
OUT = {"zh_CN": FONTS / "fusion_pixel_zh_hans.otf", "ja": FONTS / "fusion_pixel_ja.otf"}
# The picker names every language in itself, whatever language is chosen.
PICKER_NAMES = "简体中文日本語"
# Punctuation and spaces a Chinese or Japanese translation uses that Forge
# Pixel does not draw: full-width and ideographic forms.
CJK_PUNCTUATION = "、。〈〉《》「」『』【】〔〕〜・ー…‥！＂＃％＆＇（）＊＋，－．／：；＜＝＞？［］＿｛｜｝～　"


def forge_pixel_chars() -> set[str]:
    text = (FONTS / "forge_pixel.fnt").read_text(encoding="utf-8")
    return {chr(int(m)) for m in re.findall(r"^char id=(\d+)", text, re.M)}


def strings_in(value) -> list[str]:
    if isinstance(value, str):
        return [value]
    if isinstance(value, dict):
        return [s for v in value.values() for s in strings_in(v)]
    if isinstance(value, list):
        return [s for v in value for s in strings_in(v)]
    return []


def wanted(code: str) -> set[str]:
    chars = set(PICKER_NAMES) | set(CJK_PUNCTUATION)
    for path in sorted((ROOT / "localization" / "content" / code).glob("*.json")):
        for text in strings_in(json.loads(path.read_text(encoding="utf-8"))):
            chars |= set(text)
    po = ROOT / "localization" / f"ui.{code}.po"
    if po.exists():
        for text in read_po(po).values():
            chars |= set(text)
    return {c for c in chars if not c.isspace() or c == "　"}


def cut(source: Path, chars: set[str], out: Path) -> tuple[int, int]:
    font = TTFont(source)
    cmap = font.getBestCmap()
    keep = sorted(ord(c) for c in chars if ord(c) in cmap)
    missing = sorted(c for c in chars if ord(c) not in cmap)
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.notdef_outline = True
    options.glyph_names = False
    options.hinting = False
    sub = subset.Subsetter(options)
    sub.populate(unicodes=keep)
    sub.subset(font)
    font.save(out)
    if missing:
        print("  not in %s: %s" % (source.name, "".join(missing)))
    return len(keep), out.stat().st_size


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--zh", type=Path, help="Fusion Pixel 12px zh_hans face (.otf)")
    parser.add_argument("--ja", type=Path, help="Fusion Pixel 12px ja face (.otf)")
    args = parser.parse_args(argv)
    drawn = forge_pixel_chars()
    for code, source in (("zh_CN", args.zh), ("ja", args.ja)):
        if source is None:
            continue
        chars = wanted(code) - drawn
        count, size = cut(source, chars, OUT[code])
        print("%s: %d characters -> %s (%d KB)" % (code, count, OUT[code].relative_to(ROOT), size // 1024))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
