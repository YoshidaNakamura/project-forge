"""Checks for tools/check_completion_code.py: kinds counted apart, and one
mistyped look-alike character recovered (11/11 readiness review).

The form's count is the beta's gate. Two faults it guards against: a progress
code (FP1) counted as a full run, and a response lost because the player read
G for 6 in the pixel font. Run:  python -I tools/test_check_completion_code.py
"""
import contextlib
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_completion_code as c  # noqa: E402

FAILS = []


def check(ok: bool, what: str) -> None:
    if not ok:
        FAILS.append(what)


def run(codes: list) -> tuple:
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        rc = c.main(list(codes))
    lines = out.getvalue().strip().splitlines()
    return rc, lines[:-1], lines[-1] if lines else ""


def summary(line: str) -> dict:
    return {k: int(v) for k, v in (part.split("=") for part in line.split()[1:])}


# Vectors made with the file's own encoders (11/11): each mistyped form has
# exactly one look-alike substitution that validates.
FRG_GOOD, FRG_BAD = "FRG-DR80-04G2", "FRG-0R80-04G2"   # pos 1: 0->D
FS1_GOOD, FS1_BAD = "FS1-K000-06VF", "FS1-KD00-06VF"   # pos 2: D->0
FP1_GOOD, FP1_BAD = "FP1-TS20-0770", "FP1-T520-0770"   # pos 2: 5->S
NO_REPAIR = "FRG-D20D-06BQ"                              # no candidate validates

# 1. The vectors are what they claim to be.
check(c.encode("destroy_weapon", 3, 3, "vi", False, 1) is not None, "encode still callable")
for good, kind in ((FRG_GOOD, "full_run"), (FS1_GOOD, "shift_one"), (FP1_GOOD, "progress")):
    check(c.classify(good).get("ok") is True and c.classify(good).get("kind") == kind, "%s is a valid %s" % (good, kind))
for bad in (FRG_BAD, FS1_BAD, FP1_BAD, NO_REPAIR):
    check(c.classify(bad).get("ok") is False, "classify() still refuses %s (classify is unchanged)" % bad)

# 2. Kinds are counted apart; the first five fields keep their order.
rc, lines, last = run([FRG_GOOD, FS1_GOOD, FP1_GOOD, "", "FRG-AAAA-AAA"])
check(rc == 0, "main returns 0")
check(last.startswith("SUMMARY valid="), "SUMMARY line is last (%r)" % last)
check([p.split("=")[0] for p in last.split()[1:]] == ["valid", "invalid", "duplicate", "shift_one", "blank", "progress", "repaired"],
      "SUMMARY fields in order, two new ones appended (%r)" % last)
s = summary(last) if last.startswith("SUMMARY") and "repaired=" in last else {}
check(s.get("valid") == 1, "a progress code is not a full run: valid=1 (%r)" % last)
check(s.get("shift_one") == 1 and s.get("progress") == 1, "shift_one=1 progress=1 (%r)" % last)
check(s.get("invalid") == 1 and s.get("blank") == 1 and s.get("repaired") == 0, "invalid=1 blank=1 repaired=0 (%r)" % last)
check(not any("REPAIRED" in line for line in lines), "a correct code is never marked REPAIRED")

# 3. repair(): one look-alike character, each kind, prefixed and bare.
check(hasattr(c, "repair") and hasattr(c, "LOOKALIKES"), "repair() and LOOKALIKES exist")
if hasattr(c, "repair") and hasattr(c, "LOOKALIKES"):
    want = {"G": "6", "6": "G", "B": "8", "8": "B", "S": "5", "5": "S", "Z": "2", "2": "Z", "D": "0", "Q": "0"}
    for key, value in want.items():
        check(sorted(c.LOOKALIKES.get(key, "")) == sorted(value), "LOOKALIKES[%s] == %s" % (key, value))
    check(sorted(c.LOOKALIKES.get("0", "")) == ["D", "Q"], "LOOKALIKES['0'] is D and Q")
    check(len(c.LOOKALIKES) == 11, "no other look-alike pairs (%d keys)" % len(c.LOOKALIKES))

    for good, bad, kind, note in ((FRG_GOOD, FRG_BAD, "full_run", "pos 1: 0->D"),
                                  (FS1_GOOD, FS1_BAD, "shift_one", "pos 2: D->0"),
                                  (FP1_GOOD, FP1_BAD, "progress", "pos 2: 5->S")):
        r = c.repair(bad)
        check(r.get("ok") is True and r.get("kind") == kind, "repair(%s) is a valid %s" % (bad, kind))
        check(r.get("repaired") == good, "repair(%s) names the corrected code %s (got %r)" % (bad, good, r.get("repaired")))
        check(r.get("repair") == note, "repair(%s) says %r (got %r)" % (bad, note, r.get("repair")))
        same = dict(r); same.pop("repaired", None); same.pop("repair", None)
        check(same == c.classify(good), "the repaired result carries the corrected code's facts")
        check("repaired" not in c.repair(good) and c.repair(good) == c.classify(good), "repair() leaves a correct code alone")
        check(c.repair(bad.lower().replace("-", " ")).get("repaired") == good, "lower case and spaces are read as before")
    bare = c.repair(FRG_BAD[4:].replace("-", ""))
    check(bare.get("ok") is True and bare.get("repaired") == FRG_GOOD, "a bare 8-character body is repaired too (got %r)" % bare)

    # No candidate, a format failure, and two mistyped characters: not repaired.
    for hopeless in (NO_REPAIR, "FRG-AAAA-AAA", "hello", "FRG-0R80-0462"):
        r = c.repair(hopeless)
        check(r.get("ok") is False and "repaired" not in r, "repair(%s) stays invalid" % hopeless)
        check(r == c.classify(hopeless), "...with classify()'s own failure")

    # More than one valid candidate: refused. classify() is replaced, so the
    # rule is tested without hunting for a real collision.
    real = c.classify
    try:
        c.classify = lambda code: ({"ok": True, "kind": "full_run"} if c._compact(code)[-8:] in ("GR8004G2", "0R80046Z") else {"ok": False, "why": "check"})
        r = c.repair("FRG-0R80-04G2")
        check(r.get("ok") is False and "repaired" not in r, "two valid candidates: not repaired (got %r)" % r)
        c.classify = lambda code: ({"ok": True, "kind": "full_run"} if c._compact(code)[-8:] == "0R80046Z" else {"ok": False, "why": "check"})
        r = c.repair("FRG-0R80-04G2")
        check(r.get("ok") is False, "a candidate two characters away is never tried (got %r)" % r)
    finally:
        c.classify = real

    # 4. main(): repaired codes are marked, counted in their kind, and a
    # mistyped copy of a code already seen is a duplicate.
    rc, lines, last = run([FRG_BAD, FS1_BAD, FP1_BAD, NO_REPAIR])
    s = summary(last) if "repaired=" in last else {}
    check(s == {"valid": 1, "invalid": 1, "duplicate": 0, "shift_one": 1, "blank": 0, "progress": 1, "repaired": 3}, "three repaired, one lost (%r)" % last)
    check(sum(1 for line in lines if line.rstrip().endswith("REPAIRED")) == 3, "three lines end with REPAIRED")
    check(lines and FRG_GOOD in lines[0], "the line shows the corrected code")
    rc, lines, last = run([FRG_GOOD, FRG_BAD, "frg dr80 04g2"])
    s = summary(last) if "repaired=" in last else {}
    check(s.get("valid") == 1 and s.get("duplicate") == 2 and s.get("repaired") == 0, "a mistyped copy of a seen code is a duplicate (%r)" % last)
    check(len(lines) == 3 and "DUPLICATE" in lines[1] and "REPAIRED" in lines[1], "the duplicate line carries both markers (%r)" % (lines[1] if len(lines) > 1 else ""))

# 5. The 26/12 gate (docs/store/ROADMAP-vi.md section 2) counts STRANGERS:
# rows whose "Do you know the person who made this game?" cell is "No".
# Written by Claude (System Asus) 12/12/2026 before the code, after Copilot
# CP-CNT1 found the script gave no such number and nothing tested --csv with
# FS1 and FRG rows mixed.
import csv as _csv
import tempfile


def run_csv(rows: list, extra: list) -> tuple:
    with tempfile.NamedTemporaryFile("w", suffix=".csv", delete=False, encoding="utf-8", newline="") as handle:
        _csv.writer(handle).writerows(rows)
        path = handle.name
    try:
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            rc = c.main(["--csv", path] + extra)
    finally:
        os.unlink(path)
    lines = out.getvalue().strip().splitlines()
    return rc, lines


def gate(lines: list) -> dict:
    found = [line for line in lines if line.startswith("GATE ")]
    if len(found) != 1:
        return {}
    return {k: int(v) for k, v in (part.split("=") for part in found[0].split()[1:])}


FRG_2 = c.encode("accept_command", 2, 1, "en", False, 77)
FRG_3 = c.encode("redirect", 3, 0, "en", False, 4242)
FS1_2 = c.encode_shift_one(1, True, 0, "en", False, 99)
FS1_3 = c.encode_shift_one(2, False, 1, "en", False, 1234)
for made, kind in ((FRG_2, "full_run"), (FRG_3, "full_run"), (FS1_2, "shift_one"), (FS1_3, "shift_one")):
    check(c.classify(made).get("ok") is True and c.classify(made).get("kind") == kind, "test vector %s is a valid %s" % (made, kind))
check(len({FRG_GOOD, FRG_2, FRG_3}) == 3 and len({FS1_GOOD, FS1_2, FS1_3}) == 3, "test vectors differ")

ROWS = [
    ["Timestamp", "Your code", "Do you know the person who made this game?"],
    ["t1", FRG_GOOD, "No"],                 # stranger, full
    ["t2", FRG_2.lower(), " no "],          # stranger, full (case and spaces)
    ["t3", FRG_3, "Friend or family"],      # known, full
    ["t4", FS1_GOOD, "No"],                 # stranger, shift one
    ["t5", FS1_2, "I know them online"],    # known, shift one
    ["t6", FS1_3, ""],                      # no answer, shift one
    ["t7", FRG_GOOD, "No"],                 # duplicate of t1: not a second stranger
    ["t8", "", "No"],                       # no code
    ["t9", FP1_GOOD, "No"],                 # a progress code is not a finish
    ["t10", "FRG-AAAA-AAA", "No"],          # invalid
    ["t11", FS1_GOOD.replace("-", " ")],    # duplicate of t4, short row
]
rc, lines = run_csv(ROWS, ["--column", "1", "--known-column", "2", "--skip-header"])
g = gate(lines)
check(rc == 0, "--known-column run returns 0")
check(bool(g), "exactly one GATE line is printed (%r)" % [l for l in lines if l.startswith("GATE")])
check(lines and lines[-1].startswith("SUMMARY valid="), "SUMMARY is still the last line")
check(len(lines) >= 2 and lines[-2].startswith("GATE "), "GATE sits just before SUMMARY")
check(list(g.keys()) == ["strangers_full", "strangers_shift_one", "known_full", "known_shift_one", "unanswered"], "GATE fields in order (%r)" % list(g.keys()))
check(g.get("strangers_full") == 2, "two strangers finished the full game (%r)" % g)
check(g.get("strangers_shift_one") == 1, "one stranger finished shift one (%r)" % g)
check(g.get("known_full") == 1 and g.get("known_shift_one") == 1, "people the dev knows are counted apart (%r)" % g)
check(g.get("unanswered") == 1, "a finish with no answer is neither stranger nor known (%r)" % g)
s = summary(lines[-1]) if lines and "repaired=" in lines[-1] else {}
check(s.get("valid") == 3 and s.get("shift_one") == 3 and s.get("duplicate") == 2, "SUMMARY counts are unchanged by the gate line (%r)" % s)
check(s.get("invalid") == 1 and s.get("blank") == 1 and s.get("progress") == 1, "header skipped: invalid=1 blank=1 progress=1 (%r)" % s)

# Without --known-column nothing new is printed; without --skip-header the
# header cell is read as a (bad) code, as before.
rc, lines = run_csv(ROWS, ["--column", "1"])
check(not any(line.startswith("GATE") for line in lines), "no GATE line without --known-column")
s = summary(lines[-1]) if lines and "repaired=" in lines[-1] else {}
check(s.get("invalid") == 2 and s.get("valid") == 3, "old call unchanged: the header counts as invalid (%r)" % s)

# Flag order must not matter.
rc, lines = run_csv(ROWS, ["--skip-header", "--known-column", "2", "--column", "1"])
check(gate(lines).get("strangers_full") == 2, "flags in another order give the same gate")


if FAILS:
    for fail in FAILS:
        print("FAIL:", fail)
    print("CHECKER TESTS FAILED: %d" % len(FAILS))
    sys.exit(1)
print("CHECKER TESTS PASSED")
