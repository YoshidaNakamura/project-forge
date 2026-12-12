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

Shift-one codes (build 67, teardown 85 fault 10): the closing card of shift
one shows FS1-XXXX-XXXX, so a tester who stops after shift one can still send
a counted response. A different prefix and a different check tag, so neither
kind ever validates as the other. They are counted apart: the 30/11 gate
counts only FRG codes (a run played to its end). Layout, 40 bits:
  version 2 (= 2, never a full-run code's 1) | filed report 2 (3 = none) |
  canonical 1 | refused-pin bucket 2 | language 4 | pad 1 | reserved 2 |
  salt 14 | check 12
check = top 12 bits of SHA-256("FORGE-S1-1:%d" % payload).

Progress codes (FP1): where a player stopped, on the pause menu and the
title's SETTINGS. Version 3, tag FORGE-P-1:, prefix FP1. Layout, 40 bits:
  version 2 (= 3) | milestone 4 | shift 2 | reserved 1 | language 4 |
  pad 1 | salt 14 | check 12

Run:  python tools/check_completion_code.py FRG-XXXX-XXXX FS1-XXXX-XXXX [...]
      python tools/check_completion_code.py --csv responses.csv --column 2
      SUMMARY progress= counts FP1 stops; repaired= counts ok codes fixed by one look-alike.
"""
import csv
import hashlib
import re
import sys

VERSION = 1
ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
LOOKALIKES: dict[str, str] = {
    "G": "6",
    "6": "G",
    "B": "8",
    "8": "B",
    "S": "5",
    "5": "S",
    "Z": "2",
    "2": "Z",
    "D": "0",
    "0": "DQ",
    "Q": "0",
}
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


# Version 2, not 1: the version field sits where a full-run code keeps its
# own version (1), so even a bare body (no prefix) can never pass for the
# other kind - on top of the different check tag (build 67 review).
S1_VERSION = 2
S1_TAG = "FORGE-S1-1:"
S1_PREFIX = "FS1"
# A typed prefix: FS1, or FSI / FSL / F51 slips.
S1_PREFIXES = re.compile(r"^F[S5][1IL]")


def _s1_check(payload: int) -> int:
    digest = hashlib.sha256((S1_TAG + str(payload)).encode("utf-8")).digest()
    return int.from_bytes(digest[:2], "big") >> 4


def encode_shift_one(report: int, canonical: bool, refused: int, lang: str, pad: bool, salt: int) -> str:
    fields = [
        (S1_VERSION, 2),
        (report if 0 <= report <= 2 else 3, 2),
        (1 if canonical else 0, 1),
        (refused_bucket(refused), 2),
        (LANGS.index(lang) if lang in LANGS else 15, 4),
        (1 if pad else 0, 1),
        (0, 2),
        (salt & 0x3FFF, 14),
    ]
    payload = 0
    for value, width in fields:
        payload = (payload << width) | value
    value = (payload << 12) | _s1_check(payload)
    chars = "".join(ALPHABET[(value >> (35 - 5 * i)) & 31] for i in range(8))
    return "%s-%s-%s" % (S1_PREFIX, chars[:4], chars[4:])


def _compact(code: str) -> str:
    return code.strip().upper().replace(" ", "").replace("-", "")


def _normalise_s1(code: str) -> str:
    """The 8-character body of a shift-one code. A prefix is only read off
    an 11-character code, so a bare body that happens to start FS1 stays
    whole."""
    text = _compact(code)
    if len(text) == 11 and S1_PREFIXES.match(text):
        text = text[3:]
    return text.translate(str.maketrans({"O": "0", "I": "1", "L": "1"}))


def decode_shift_one(code: str) -> dict:
    compact = _compact(code)
    if len(compact) == 11 and not S1_PREFIXES.match(compact):
        return {"ok": False, "why": "format"}
    text = _normalise_s1(code)
    if len(text) != 8 or any(c not in ALPHABET for c in text):
        return {"ok": False, "why": "format"}
    value = 0
    for c in text:
        value = (value << 5) | ALPHABET.index(c)
    payload, check = value >> 12, value & 0xFFF
    if _s1_check(payload) != check:
        return {"ok": False, "why": "check"}
    salt = payload & 0x3FFF
    rest = payload >> 14
    reserved = rest & 3
    pad = (rest >> 2) & 1
    lang = (rest >> 3) & 15
    bucket = (rest >> 7) & 3
    canonical = (rest >> 9) & 1
    report = (rest >> 10) & 3
    version = (rest >> 12) & 3
    if version != S1_VERSION or reserved != 0:
        return {"ok": False, "why": "version"}
    return {
        "ok": True,
        "kind": "shift_one",
        "report": report,
        "canonical": bool(canonical),
        "refused_bucket": bucket,
        "lang": LANGS[lang] if lang < len(LANGS) else "?",
        "pad": bool(pad),
        "salt": salt,
    }


P1_VERSION = 3
P1_TAG = "FORGE-P-1:"
P1_PREFIX = "FP1"
P1_PREFIXES = re.compile(r"^FP[1IL]")
MILESTONES = [
    "NONE",
    "BEGAN",
    "FIRST_COMMIT",
    "BOARD_OPENED",
    "SHIFT1_FILED",
    "SHIFT2_FILED",
    "SHIFT3_FILED",
    "ENDING",
]


def _p1_check(payload: int) -> int:
    digest = hashlib.sha256((P1_TAG + str(payload)).encode("utf-8")).digest()
    return int.from_bytes(digest[:2], "big") >> 4


def encode_progress(milestone: int, shift: int, lang: str, pad: bool, salt: int) -> str:
    fields = [
        (P1_VERSION, 2),
        (max(0, min(7, milestone)), 4),
        (max(0, min(2, shift)), 2),
        (0, 1),
        (LANGS.index(lang) if lang in LANGS else 15, 4),
        (1 if pad else 0, 1),
        (salt & 0x3FFF, 14),
    ]
    payload = 0
    for value, width in fields:
        payload = (payload << width) | value
    value = (payload << 12) | _p1_check(payload)
    chars = "".join(ALPHABET[(value >> (35 - 5 * i)) & 31] for i in range(8))
    return "%s-%s-%s" % (P1_PREFIX, chars[:4], chars[4:])


def _normalise_p1(code: str) -> str:
    text = _compact(code)
    if len(text) == 11 and P1_PREFIXES.match(text):
        text = text[3:]
    return text.translate(str.maketrans({"O": "0", "I": "1", "L": "1"}))


def decode_progress(code: str) -> dict:
    compact = _compact(code)
    if len(compact) == 11 and not P1_PREFIXES.match(compact):
        return {"ok": False, "why": "format"}
    text = _normalise_p1(code)
    if len(text) != 8 or any(c not in ALPHABET for c in text):
        return {"ok": False, "why": "format"}
    value = 0
    for c in text:
        value = (value << 5) | ALPHABET.index(c)
    payload, check = value >> 12, value & 0xFFF
    if _p1_check(payload) != check:
        return {"ok": False, "why": "check"}
    salt = payload & 0x3FFF
    rest = payload >> 14
    pad = rest & 1
    lang = (rest >> 1) & 15
    reserved = (rest >> 5) & 1
    shift = (rest >> 6) & 3
    milestone = (rest >> 8) & 15
    version = (rest >> 12) & 3
    if version != P1_VERSION or reserved != 0:
        return {"ok": False, "why": "version"}
    return {
        "ok": True,
        "kind": "progress",
        "milestone": milestone,
        "milestone_name": MILESTONES[milestone] if milestone < len(MILESTONES) else "?",
        "shift": shift,
        "lang": LANGS[lang] if lang < len(LANGS) else "?",
        "pad": bool(pad),
        "salt": salt,
    }


def classify(code: str) -> dict:
    """A pasted code read as a full run (FRG), a shift-one stop (FS1), or a
    progress stop (FP1). An 11-character code is read by its prefix; a bare
    8-character body is tried as each kind, and the version field lets at most
    one pass."""
    compact = _compact(code)
    if len(compact) == 11 and S1_PREFIXES.match(compact):
        return decode_shift_one(code)
    if len(compact) == 11 and P1_PREFIXES.match(compact):
        return decode_progress(code)
    # A bare body is read whole: decode() strips a leading FRG, which would
    # eat the start of a body that happens to begin FRG.
    full = decode("FRG" + compact if len(compact) == 8 else code)
    if full.get("ok"):
        return dict(full, kind="full_run")
    if len(compact) == 8:
        shift_one = decode_shift_one(code)
        if shift_one.get("ok"):
            return shift_one
        progress = decode_progress(code)
        if progress.get("ok"):
            return progress
    return full


def repair(code: str) -> dict:
    result = classify(code)
    if result.get("ok"):
        return result
    compact = _compact(code)
    if len(compact) == 11:
        prefix = compact[:3]
        raw_body = compact[3:]
    elif len(compact) == 8:
        prefix = None
        raw_body = compact
    else:
        return result
    trans = str.maketrans({"O": "0", "I": "1", "L": "1"})
    body = raw_body.translate(trans)
    if len(body) != 8 or any(c not in ALPHABET for c in body):
        return result
    stripped = code.strip()
    has_dashes = "-" in stripped.upper().replace(" ", "")

    def assemble(new_body: str) -> str:
        if prefix is not None:
            if has_dashes:
                return "%s-%s-%s" % (prefix, new_body[:4], new_body[4:])
            return prefix + new_body
        return new_body

    winners: list[tuple[dict, int, str, str, str]] = []
    for i in range(8):
        old = body[i]
        for new_c in LOOKALIKES.get(old, ""):
            if new_c == old:
                continue
            new_body = body[:i] + new_c + body[i + 1:]
            cand = classify(assemble(new_body))
            if cand.get("ok"):
                winners.append((cand, i + 1, old, new_c, new_body))
    if len(winners) != 1:
        return result
    cand_result, pos, x, y, rep_body = winners[0]
    kind = cand_result.get("kind", "full_run")
    if kind == "full_run":
        pfx = "FRG"
    elif kind == "shift_one":
        pfx = S1_PREFIX
    else:
        pfx = P1_PREFIX
    out = dict(cand_result)
    out["repaired"] = "%s-%s-%s" % (pfx, rep_body[:4], rep_body[4:])
    out["repair"] = "pos %d: %s->%s" % (pos, x, y)
    return out


def main(argv: list) -> int:
    codes = []
    # Parallel to `codes` only when --known-column is set. None means no GATE line.
    known_cells = None
    if argv[:1] == ["--csv"]:
        column = int(argv[argv.index("--column") + 1]) if "--column" in argv else 0
        known_column = (
            int(argv[argv.index("--known-column") + 1]) if "--known-column" in argv else None
        )
        if known_column is not None:
            known_cells = []
        skip_header = "--skip-header" in argv
        with open(argv[1], encoding="utf-8", newline="") as handle:
            reader = csv.reader(handle)
            if skip_header:
                next(reader, None)
            for row in reader:
                if len(row) > column:
                    codes.append(row[column])
                    if known_cells is not None:
                        # Empty and a row too short for the answer are both unanswered.
                        cell = row[known_column] if known_column < len(row) else ""
                        known_cells.append(cell)
    else:
        codes = argv
    seen = set()
    valid = invalid = duplicates = shift_one = blank = progress = repaired = 0
    strangers_full = strangers_shift_one = 0
    known_full = known_shift_one = unanswered = 0
    trans = str.maketrans({"O": "0", "I": "1", "L": "1"})
    for index, code in enumerate(codes):
        # An empty cell is a tester with no code (they answer question 2),
        # not a bad code.
        if not code.strip():
            blank += 1
            continue
        result = repair(code)
        kind = result.get("kind", "")
        # The body the code was read from, so the same code pasted with and
        # without its prefix is one key (build 67 review, round 2).
        if result.get("ok") and result.get("repaired"):
            rep_compact = _compact(result["repaired"])
            body = rep_compact[3:] if len(rep_compact) == 11 else rep_compact
        else:
            compact = _compact(code)
            body = compact[3:] if len(compact) == 11 else compact
        key = (kind, body.translate(trans))
        dup = " DUPLICATE" if result.get("ok") and key in seen else ""
        rep = " REPAIRED" if result.get("ok") and result.get("repaired") else ""
        if not result.get("ok"):
            invalid += 1
        elif dup:
            duplicates += 1
        elif kind == "shift_one":
            shift_one += 1
        elif kind == "progress":
            progress += 1
        elif kind == "full_run":
            valid += 1
        if result.get("ok") and not dup and result.get("repaired"):
            repaired += 1
        seen.add(key)
        print(code, result, dup + rep)
        # 26/12 gate: a valid, non-duplicate full run or shift-one stop only.
        if (
            known_cells is not None
            and result.get("ok")
            and not dup
            and kind in ("full_run", "shift_one")
        ):
            answer = known_cells[index].strip().lower()
            if answer == "no":
                if kind == "full_run":
                    strangers_full += 1
                else:
                    strangers_shift_one += 1
            elif answer:
                if kind == "full_run":
                    known_full += 1
                else:
                    known_shift_one += 1
            else:
                unanswered += 1
    if known_cells is not None:
        print(
            "GATE strangers_full=%d strangers_shift_one=%d known_full=%d known_shift_one=%d unanswered=%d"
            % (strangers_full, strangers_shift_one, known_full, known_shift_one, unanswered)
        )
    # The beta's count (01/11: fifty real responses), read every day. `valid`
    # is full runs only (FRG) - the 30/11 gate; shift-one stops (FS1) apart.
    print(
        "SUMMARY valid=%d invalid=%d duplicate=%d shift_one=%d blank=%d progress=%d repaired=%d"
        % (valid, invalid, duplicates, shift_one, blank, progress, repaired)
    )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
