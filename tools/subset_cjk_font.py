"""Cut the CJK fallback faces down to the characters the game prints.

Forge Pixel draws Latin, Vietnamese and Cyrillic; Chinese and Japanese come
from Fusion Pixel 12px (TakWolf, SIL OFL 1.1, no Reserved Font Name), set as
Forge Pixel's fallback by scripts/app/font_fallbacks.gd. The full faces hold
tens of thousands of glyphs; the game prints a few hundred. This keeps, for
each face, every character in that language's story overlay and interface
file, the language names the LANGUAGE picker shows, and the CJK punctuation
a translation reaches for, plus every printable ASCII character and every
character Forge Pixel draws that Fusion Pixel has (it lacks only the soft
hyphen, ‹ › € ≤ ≥, which stay Forge Pixel's). In Chinese and Japanese the face leads and
draws Latin and digits too (scripts/app/font_fallbacks.gd, T12): its own
Latin is drawn to sit beside its Han and kana, Forge Pixel's capitals
stood half their height. Keeping all of Forge Pixel's characters means a
licence, a code or a language name never changes face mid-word.

Run after a zh_CN or ja translation changes (tests/test_cjk_coverage.gd
fails until it is):

    .venv/Scripts/python.exe tools/subset_cjk_font.py \
        --zh <fusion-pixel-12px-proportional-zh_hans.otf> \
        --ja <fusion-pixel-12px-proportional-ja.otf>

Before a translation exists, --common also keeps each language's everyday
characters (GB 2312's first-level hanzi; kana and JIS X 0208's first-level
kanji), so a translator has the characters to write with; the final cut
drops back to what the translation prints.

Out: assets/fonts/fusion_pixel_zh_hans.otf, assets/fonts/fusion_pixel_ja.otf.
The full faces are not kept in the repo; their licences are
(assets/fonts/licenses/fusion-pixel/).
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


# The cut face's line must never be taller than Forge Pixel's: a font's
# fallbacks count in its ascent and descent (Font.get_height takes the
# largest), so a taller fallback grows every line in every language. The
# engine rounds a dynamic face's metrics up at each size, so they sit just
# under Forge Pixel's at the three text sizes (12, 15 and 18 px): 860 and
# 240 at 1200 units to the em round to 9 + 3, 11 + 3 and 13 + 4, against
# Forge Pixel's 9 + 3, 11.25 + 3.75 and 13.5 + 4.5. The CJK glyphs stand
# 10 px over the baseline at 12 px, so their top row is the row Forge
# Pixel's capital marks use, the bottom air row of the line above.
ASCENT, DESCENT = 860, -240


def common(code: str) -> set[str]:
    """A language's everyday characters, from the national standards' first
    levels as Python's codecs carry them."""
    chars: set[str] = set()
    def rows(codec: str, first: range, second: range) -> None:
        for a in first:
            for b in second:
                try:
                    chars.add(bytes([a, b]).decode(codec))
                except UnicodeDecodeError:
                    pass
    if code == "zh_CN":
        rows("gb2312", range(0xA1, 0xAA), range(0xA1, 0xFF))   # symbols, full-width forms
        rows("gb2312", range(0xB0, 0xD8), range(0xA1, 0xFF))   # first-level hanzi
    else:
        rows("euc_jp", range(0xA1, 0xA9), range(0xA1, 0xFF))   # symbols, kana
        rows("euc_jp", range(0xB0, 0xD0), range(0xA1, 0xFF))   # first-level kanji
    return {c for c in chars if len(c) == 1}


ASCII = {chr(cp) for cp in range(0x21, 0x7F)}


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
    font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = ASCENT, DESCENT, 0
    os2 = font["OS/2"]
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = ASCENT, DESCENT, 0
    os2.usWinAscent, os2.usWinDescent = ASCENT, -DESCENT
    font.save(out)
    if missing:
        print("  not in %s: %s" % (source.name, "".join(missing)))
    return len(keep), out.stat().st_size


def main(argv: list[str]) -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--zh", type=Path, help="Fusion Pixel 12px zh_hans face (.otf)")
    parser.add_argument("--ja", type=Path, help="Fusion Pixel 12px ja face (.otf)")
    parser.add_argument("--common", action="store_true",
                        help="also keep the language's everyday characters (before a translation exists)")
    args = parser.parse_args(argv)
    drawn = forge_pixel_chars()
    for code, source in (("zh_CN", args.zh), ("ja", args.ja)):
        if source is None:
            continue
        # The ASCII space stays Forge Pixel's 3 px: Fusion Pixel's is 6 px, half
        # an em, and opened every gap in a CJK line ("O  送信", "2  号").
        chars = (wanted(code) | ASCII | drawn | (common(code) if args.common else set())) - {" "}
        count, size = cut(source, chars, OUT[code])
        print("%s: %d characters -> %s (%d KB)" % (code, count, OUT[code].relative_to(ROOT), size // 1024))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
