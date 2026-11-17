"""Decimal comma in tools/check_translations.py (batch 37; written from the spec before the change).

Part 1: tools/check_translations.py reads a decimal comma in de, es, fr, pt_BR,
ru, vi as the same number as the English decimal point (4,1 == 4.1).
Everything else stays: codes, times, integers, ja and zh_CN unchanged, a wrong
digit still a miss.

Usage: python check_decimal_comma.py [repo root]   (default: the repo this file is in)
Prints one line per check; "DECIMAL COMMA PASSED n checks" or "... FAILED n of m".
"""
import importlib.util, json, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]).resolve()
spec = importlib.util.spec_from_file_location("check_translations", ROOT / "tools" / "check_translations.py")
ct = importlib.util.module_from_spec(spec)
sys.modules["check_translations"] = ct
spec.loader.exec_module(ct)

COMMA = ["de", "es", "fr", "pt_BR", "ru", "vi"]
POINT_ONLY = ["ja", "zh_CN"]
results = []


def check(label, got, want):
    ok = got == want
    results.append(ok)
    print(("ok   " if ok else "FAIL ") + label + ("" if ok else "  got=%r want=%r" % (got, want)))


def miss(en, tr, code):
    try:
        return ct.missing_tokens(en, tr, code)
    except TypeError as e:  # old signature: no locale argument
        return ["TypeError: %s" % e]


# 1. the comma is the point, in every comma locale
for code in COMMA:
    check(code + " 4,1 == 4.1", miss("Edible fraction 4.1 per cent.", "Anteil 4,1 Prozent.", code), [])
    check(code + " 0,43 == 0.43", miss("a ratio of 0.43 here", "un ratio de 0,43 ici", code), [])
    check(code + " two decimals in one line", miss("4.1 per cent, 2.4 m per cycle", "4,1 x, 2,4 m y", code), [])
    check(code + " point kept is still fine", miss("Edible fraction 4.1 per cent.", "Anteil 4.1 Prozent.", code), [])
    check(code + " wrong digit after the comma is a miss", miss("Edible 4.1 per cent.", "Anteil 4,2 Prozent.", code), ["4.1"])
    check(code + " wrong digit before the comma is a miss", miss("Edible 4.1 per cent.", "Anteil 5,1 Prozent.", code), ["4.1"])
    check(code + " decimal dropped is a miss", miss("Edible 4.1 per cent.", "Anteil vier Prozent.", code), ["4.1"])
    check(code + " 4,1 does not stand in for a bare 4", miss("Edible 4 per cent.", "Anteil 4,1 Prozent.", code), [])
    check(code + " integer 60 still required", miss("a minimum of 60 and 4.1", "Minimum und 4,1", code), ["60"])
    check(code + " codes still required", miss("BIO-6 at 4.1", "bei 4,1", code), ["BIO-6"])
    check(code + " code C-17 kept, comma number ok", miss("C-17 at 4.1", "C-17 bei 4,1", code), [])
    check(code + " OH-0092 and K-BLACK still required", miss("OH-0092 and K-BLACK", "OH-0092", code), ["K-BLACK"])
    check(code + " time 23:14 still required", miss("at 23:14 it read 4.1", "um 4,1", code), ["23:14"])
    check(code + " time kept, comma number ok", miss("at 23:14 it read 4.1", "um 23:14 lag 4,1", code), [])
    check(code + " range 2.4-3 with comma", miss("runs 2.4-3 m", "laeuft 2,4-3 m", code), [])
    check(code + " a comma between a word and a number is not a decimal", miss("rooms 4 and 5", "Raeume 4, 5", code), [])
    check(code + " an English comma-free integer pair is not read as a decimal", miss("rooms 4 and 1", "Raeume 4,1", code), [])
    check(code + " {token} and %s still required", miss("{name} reads %s at 4.1", "liest 4,1", code), ["%s", "{name}"])

# 2. the other locales do not get the rule
for code in POINT_ONLY + ["en", ""]:
    check(repr(code) + " comma is not the point", miss("Edible 4.1 per cent.", "Anteil 4,1 Prozent.", code), ["4.1"])
    check(repr(code) + " point is fine", miss("Edible 4.1 per cent.", "Anteil 4.1 Prozent.", code), [])
# the old two-argument call still works and means no comma rule
check("two-argument call has no comma rule", ct.missing_tokens("Edible 4.1 per cent.", "Anteil 4,1 Prozent."), ["4.1"])

# 3. the real files: swap the point for a comma in the four chapter-2 lines of each
#    comma locale and run the checker as a program (exit 0, 0 hard misses)
EN = json.loads((ROOT / "localization/content/en/chapter_2.json").read_text(encoding="utf-8"))
KEYS = [k for k, v in EN.items() if any(n in v for n in ("4.1", "2.4"))]
check("English chapter 2 has the decimal lines", len(KEYS) >= 3, True)
for code in COMMA:
    tmp = Path(tempfile.mkdtemp(prefix="lo37-dec-"))
    try:
        shutil.copytree(ROOT / "localization/content" / code, tmp / code)
        f = tmp / code / "chapter_2.json"
        d = json.loads(f.read_text(encoding="utf-8"))
        n = 0
        for k in KEYS:
            if k in d:
                new = d[k].replace("4.1", "4,1").replace("2.4", "2,4")
                n += new != d[k]
                d[k] = new
        # at the baseline the lines hold points; after part 2 they already hold commas
        f.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
        r = subprocess.run([sys.executable, "-I", str(ROOT / "tools/check_translations.py"), code, "--root", str(tmp)],
                           capture_output=True, text=True, encoding="utf-8", cwd=str(ROOT))
        last = r.stdout.strip().splitlines()[-1] if r.stdout.strip() else r.stderr[-200:]
        check(code + " real chapter 2 with commas: exit 0 and 0 hard misses", (r.returncode, "0 hard miss" in last), (0, True))
        # a wrong digit in the same file is still caught
        d[KEYS[0]] = d[KEYS[0]].replace("4,1", "4,3")
        f.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
        r2 = subprocess.run([sys.executable, "-I", str(ROOT / "tools/check_translations.py"), code, "--root", str(tmp)],
                            capture_output=True, text=True, encoding="utf-8", cwd=str(ROOT))
        check(code + " real chapter 2 with a wrong digit: exit 1", r2.returncode, 1)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

# 4. the shipped files, as they are, pass in all 8 languages
for code in COMMA + POINT_ONLY:
    r = subprocess.run([sys.executable, "-I", str(ROOT / "tools/check_translations.py"), code],
                       capture_output=True, text=True, encoding="utf-8", cwd=str(ROOT))
    last = r.stdout.strip().splitlines()[-1] if r.stdout.strip() else ""
    check(code + " shipped files: 0 hard misses", (r.returncode, "0 hard miss" in last), (0, True))

bad = results.count(False)
print(("DECIMAL COMMA PASSED %d checks" % len(results)) if not bad else ("DECIMAL COMMA FAILED %d of %d" % (bad, len(results))))
sys.exit(1 if bad else 0)
