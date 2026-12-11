# GB-SP1 (read-only fact check, 12/12/2026)

REAL-PERSON QUESTION: will a buyer who reads our store page find a promise the game does not keep?

GOAL: check every factual claim in tool-jobs/grok-build/store-page.md (copy of docs/store/store-page.md from branch claude/roadmap-v4) against the game itself in this repo.

DO:
1. List each claim in tool-jobs/grok-build/store-page.md (copy of docs/store/store-page.md from branch claude/roadmap-v4) about what the game contains or does (shifts, length, endings, languages, board, report, supervisor, saves, controls, AI disclosure, anything countable).
2. For each claim find evidence in the repo (scripts/, data/, scenes/, docs/reviews/T20*): quote the line and give file:line. Mark each claim TRUE, FALSE, PARTLY or NOT FOUND.
3. Special check: the sentence about the bay supervisor reading every line (every report line / every filing). Is that true in shift 1, 2 and 3? Quote the code or data that proves it per shift.

CONSTRAINTS: read only. Do not edit any file except tool-jobs/grok-build/KET-QUA.md. No plugins, no downloads, no pull request.

REPORT: write tool-jobs/grok-build/KET-QUA.md: a table claim | verdict | file:line | quoted evidence; then max 5 lines: the claims a buyer would feel misled by, worst first. Commit only KET-QUA.md to this branch and push. Then stop.
