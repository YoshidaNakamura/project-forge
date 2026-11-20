# Batch 54 hidden check: shift one's two opening cards are cut by deleting and
# moving sentences that already shipped; nothing new is written.
# Usage: python -I check_lo54.py <worktree>   (compares with git HEAD~0 of BASE)
import json, subprocess, sys

sys.stdout.reconfigure(encoding="utf-8")
WT = sys.argv[1]
BASE = sys.argv[2] if len(sys.argv) > 2 else "33fa716"
LANGS = ["vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
fails = 0


def check(ok, msg):
    global fails
    if not ok:
        fails += 1
        print("FAIL", msg)


def old(path):
    return json.loads(subprocess.run(["git", "-C", WT, "show", f"{BASE}:{path}"], capture_output=True, check=True).stdout.decode("utf-8"))


def new(path):
    return json.load(open(f"{WT}/{path}", encoding="utf-8"))


def flat_en(d):
    out = {"briefing.text": d["briefing"]["text"], "briefing.time_rule": d["briefing"]["time_rule"]}
    for i in d["interactions"]:
        out[f"interactions.{i['id']}.prompt"] = i["prompt"]
        out[f"interactions.{i['id']}.text"] = i["text"]
    return out


def cut_two(o, n):
    """old = A + R1 + B + R2, new = A + B. Returns (R1, R2) or None."""
    p = 0
    while p < len(n) and p < len(o) and o[p] == n[p]:
        p += 1
    # back up to a sentence start so a shared first letter is not swallowed
    for back in range(0, 40):
        rest = n[p - back:]
        q = o.find(rest, p - back)
        if rest and q > p - back:
            return o[p - back:q], o[q + len(rest):]
    return None


def one(lang, o, n, exact=None):
    bt_o, bt_n = o["briefing.text"], n["briefing.text"]
    cut = cut_two(bt_o, bt_n)
    check(cut is not None, f"{lang}: briefing.text is the old text with one middle and one end sentence removed (got '{bt_n}')")
    if cut is None:
        return
    r1, r2 = cut[0].strip(), cut[1].strip()
    check(len(r1) > 10 and len(r2) > 10, f"{lang}: both removed pieces are sentences ('{r1}' / '{r2}')")
    check(not bt_n.endswith(" "), f"{lang}: briefing.text has no trailing space")
    # sentence 1 moved to the manifest's question
    po, pn = o["interactions.reconcile_manifest.prompt"], n["interactions.reconcile_manifest.prompt"]
    check(pn.startswith(po) and pn != po, f"{lang}: the manifest question still opens with the old question, duty words first (got '{pn}')")
    check(r1 in pn, f"{lang}: the manifest question carries the countersign sentence word for word ('{r1}' not in '{pn}')")
    head = pn[len(po):].split(r1)[0] if r1 in pn and pn.startswith(po) else ""
    check(3 <= len(head) <= 14 and "Ilyan" in head, f"{lang}: after the question it is attributed to Ilyan in a few characters before the quote (got '{head}')")
    check(r1 in pn and len(pn.split(r1)[1]) <= 2, f"{lang}: and nothing follows the quote but its closing mark")
    # the rule page: last two sentences gone
    to, tn = o["briefing.time_rule"], n["briefing.time_rule"]
    check(to.startswith(tn) and len(tn) < len(to) and "{actions}" in tn, f"{lang}: time_rule is a prefix of the old rule with {{actions}} (got '{tn}')")
    dropped = to[len(tn):].strip() if to.startswith(tn) else ""
    check("B" in dropped or "Ｂ" in dropped, f"{lang}: the dropped tail held the board-key sentence ('{dropped}')")
    check("B)" not in tn and "B）" not in tn, f"{lang}: the board-key sentence is gone from the rule")
    # sentence 3 moved to the audit cache's text
    ao, an = o["interactions.recover_audit.text"], n["interactions.recover_audit.text"]
    tail = an[len(ao):].strip() if an.startswith(ao) else ""
    check(an.startswith(ao) and len(tail) > 10, f"{lang}: the audit cache text is the old text plus a sentence (tail '{tail}')")
    check(tail and dropped.endswith(tail), f"{lang}: that sentence is the rule page's old last sentence, word for word ('{tail}')")
    check(tail and dropped != tail, f"{lang}: and the board-key sentence was not moved with it")
    for k in o:
        if k not in ("briefing.text", "briefing.time_rule", "interactions.reconcile_manifest.prompt", "interactions.recover_audit.text"):
            check(n.get(k) == o[k], f"{lang}: {k} is untouched")
    check(set(n) == set(o), f"{lang}: same keys as before")
    if exact:
        for k, v in exact.items():
            check(n[k] == v, f"{lang}: {k} == '{v}' (got '{n[k]}')")


EN = {
    "briefing.text": "Night shift, Bay C. I am off the floor from twenty-three hundred, so you get this recorded: verify seal C-17, reconcile BIO-6 against the manifest, confirm Lane 2. Log only what you can prove.",
    "briefing.time_rule": "Walking, reading and the case board cost nothing. Anything marked COMMIT spends one of tonight's {actions} actions.",
    "interactions.reconcile_manifest.prompt": "Reconcile container BIO-6: accept its transfer line into your shift log? Ilyan: \"Anything already countersigned is already reconciled — do not reopen it.\"",
    "interactions.recover_audit.text": old("content/chapter_1.json")["interactions"][6]["text"] + " Before you file, there is room for one thing nobody asked you to do.",
}
o_en, n_en = old("content/chapter_1.json"), new("content/chapter_1.json")
one("en", flat_en(o_en), flat_en(n_en), EN)
strip = lambda d: json.dumps({**d, "briefing": {**d["briefing"], "text": "", "time_rule": ""}, "interactions": [{**i, "prompt": "", "text": ""} for i in d["interactions"]]}, sort_keys=True)
check(strip(o_en) == strip(n_en), "en: nothing else in content/chapter_1.json changed")
for lang in LANGS:
    p = f"localization/content/{lang}/chapter_1.json"
    one(lang, old(p), new(p))
words = lambda t: len([w for w in t.split() if any(c.isalnum() for c in w)])
print("en words: briefing", words(n_en["briefing"]["text"]), "rule", words(n_en["briefing"]["time_rule"].replace("{actions}", "7")))
print("CHECK PASSED" if fails == 0 else f"CHECK FAILED: {fails}")
sys.exit(1 if fails else 0)
