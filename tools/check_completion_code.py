"""Completion codes: the reference implementation, and the checker.

A completion code is shown on the run's sign-off card (FRG-XXXX-XXXX) and
pasted by the player into the feedback form. It proves the run was played to
an ending and carries the few facts the beta's gates need - no personal data,
nothing sent anywhere by the game. The game's encoder
(scripts/app/completion_code.gd) must agree with this file bit for bit;
tests/test_completion_code.gd holds vectors made here.

Layout, 40 bits, most significant first:
  version 2 | ending 2 | true conclusions 2 | refused-pin bucket 2 |
  language 4 | pad 1 | reserved 1 | salt 14 | check 12
The first 28 bits are the payload; check = top 12 bits of
SHA-256("FORGE-CC-1:%d" % payload). Crockford base32, 8 characters.

The web build's code is readable by anyone, so this filters typos and casual
fakes; it is not security.

Run:  python tools/check_completion_code.py FRG-XXXX-XXXX [...]
      python tools/check_completion_code.py --csv responses.csv --column 2
"""
import csv
import hashlib
import sys

VERSION = 1
ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
ENDINGS = ["accept_command", "blame_workers", "destroy_weapon", "redirect"]
LANGS = ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
TAG = "FORGE-CC-1:"


def refused_bucket(count: int) -> int:
    if count <= 0:
        return 0
    if count <= 2:
        return 1
    if count <= 5:
        return 2
    return 3


def _check(payload: int) -> int:
    digest = hashlib.sha256((TAG + str(payload)).encode("utf-8")).digest()
    return int.from_bytes(digest[:2], "big") >> 4


def encode(ending: str, true_count: int, refused: int, lang: str, pad: bool, salt: int) -> str:
    fields = [
        (VERSION, 2),
        (ENDINGS.index(ending), 2),
        (max(0, min(3, true_count)), 2),
        (refused_bucket(refused), 2),
        (LANGS.index(lang) if lang in LANGS else 15, 4),
        (1 if pad else 0, 1),
        (0, 1),
        (salt & 0x3FFF, 14),
    ]
    payload = 0
    for value, width in fields:
        payload = (payload << width) | value
    value = (payload << 12) | _check(payload)
    chars = "".join(ALPHABET[(value >> (35 - 5 * i)) & 31] for i in range(8))
    return "FRG-%s-%s" % (chars[:4], chars[4:])


def _normalise(code: str) -> str:
    text = code.strip().upper().replace(" ", "")
    if text.startswith("FRG"):
        text = text[3:]
    text = text.replace("-", "")
    return text.translate(str.maketrans({"O": "0", "I": "1", "L": "1"}))


def decode(code: str) -> dict:
    text = _normalise(code)
    if len(text) != 8 or any(c not in ALPHABET for c in text):
        return {"ok": False, "why": "format"}
    value = 0
    for c in text:
        value = (value << 5) | ALPHABET.index(c)
    payload, check = value >> 12, value & 0xFFF
    if _check(payload) != check:
        return {"ok": False, "why": "check"}
    salt = payload & 0x3FFF
    rest = payload >> 14
    reserved = rest & 1
    pad = (rest >> 1) & 1
    lang = (rest >> 2) & 15
    bucket = (rest >> 6) & 3
    true_count = (rest >> 8) & 3
    ending = (rest >> 10) & 3
    version = (rest >> 12) & 3
    if version != VERSION or reserved != 0:
        return {"ok": False, "why": "version"}
    return {
        "ok": True,
        "ending": ENDINGS[ending],
        "true_count": true_count,
        "refused_bucket": bucket,
        "lang": LANGS[lang] if lang < len(LANGS) else "?",
        "pad": bool(pad),
        "salt": salt,
    }


def main(argv: list) -> int:
    codes = []
    if argv[:1] == ["--csv"]:
        column = int(argv[argv.index("--column") + 1]) if "--column" in argv else 0
        with open(argv[1], encoding="utf-8", newline="") as handle:
            for row in csv.reader(handle):
                if len(row) > column:
                    codes.append(row[column])
    else:
        codes = argv
    seen = set()
    valid = invalid = duplicates = 0
    for code in codes:
        result = decode(code)
        key = _normalise(code)
        dup = " DUPLICATE" if result.get("ok") and key in seen else ""
        if not result.get("ok"):
            invalid += 1
        elif dup:
            duplicates += 1
        else:
            valid += 1
        seen.add(key)
        print(code, result, dup)
    # The beta's count (01/11: fifty real responses), read every day.
    print("SUMMARY valid=%d invalid=%d duplicate=%d" % (valid, invalid, duplicates))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
