# GB-MU2 (12/12/2026)

REAL-PERSON QUESTION: a returning web player must hear the NEW music after an update, not a copy of the old music.pck that a browser or CDN cache still holds.

GOAL: make the red test tests/test_music_pack_url_version.gd pass (3 failures now). Read its header: it states the bug and the fix.

DO, in scripts/app/music_pack.gd only:
- add func versioned_url(href: String) -> String: "" stays ""; otherwise append "?v=<pack_key()>" (or "&v=<pack_key()>" when href already has "?").
- in _resolve_url, return versioned_url(str(js_result)) instead of the bare href. Leave the harness override (`url`) unchanged.
- a short ## comment saying why (cache of the same URL), like the file's existing comments.

CONSTRAINTS: do not edit any test. No other file except tool-jobs/grok-build/KET-QUA.md. No plugins. If you can run Godot 4.7.1 headless, run: godot --headless --path . --editor --quit, then godot --headless --path . --script res://tests/run_tests.gd and report the TESTS line; if not, say NOT RUN.
REPORT: tool-jobs/grok-build/KET-QUA.md (what changed, test line). Commit and push to this branch (claude/music-oga). Then stop.
