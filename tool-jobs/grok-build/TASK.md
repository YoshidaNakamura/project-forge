# GB-MU3 (12/12/2026)

REAL-PERSON QUESTION: same as GB-MU2 (a returning web player must get the new music), without breaking an older guarantee.

STATE: after GB-MU2 (77080a8) the suite prints `TESTS FAILED: 1`:
`ERROR: music_pack's string answer is read as before` (tests/test_eval_answers.gd:104-105). That older test requires scripts/app/music_pack.gd to still contain, literally (tabs as shown):
```
	if js_result == null:
		return ""
	return str(js_result)
```
while tests/test_music_pack_url_version.gd requires that the body of `_resolve_url` contains `versioned_url(` and does NOT contain `return str(js_result)`.

DO, in scripts/app/music_pack.gd only: move the browser question into its own function placed AFTER `_resolve_url` is not required; any order works as long as both tests pass. Suggested shape:
- `func _page_href() -> String:` holds the `JavaScriptBridge.eval(...)` call and ends with the three literal lines above (unchanged reading of the answer).
- `_resolve_url` keeps the harness override and the `on_web` check, then `return versioned_url(_page_href())`.
Keep versioned_url as it is. Keep the existing comments; add one ## line on _page_href saying the answer is a URL string read as before.

CONSTRAINTS: do not edit any test. No other file except tool-jobs/grok-build/KET-QUA.md. If Godot 4.7.1 is not available say NOT RUN; do not claim a pass you did not see.
REPORT: tool-jobs/grok-build/KET-QUA.md. Commit and push to claude/music-oga. Then stop.
