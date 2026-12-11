# GB-SH23 (read-only, 12/12/2026)

REAL-PERSON QUESTION: a player starting shift 2 or shift 3 reads the briefing and the shift's first lines. Does anything there promise a rule, a person, a place or an outcome that the shift then contradicts or never shows?

DO: same method as GB-IN2 (see docs/reviews/intro-tape-vs-shift1.md on branch claude/roadmap-v4 if you can fetch it; otherwise: quote, promise, verdict, file:line, evidence).
1. Shift 2 (content/chapter_2.json): briefing, time rule, every opening line, the conclusion/filing text. Check each promise against the shift's clues, interactions, action_budget, report_only and the after-filing text.
2. Shift 3 (content/chapter_3.json): same.
3. Cross-shift: anything shift 1 or 2 says will happen later (rotation, reviews, answers to reports, people) that shift 2, 3 or content/endings.json contradicts or never pays off.
Verdicts KEPT, BROKEN, NEVER SHOWN, UNCLEAR. One-line fix per BROKEN line, no new story.

CONSTRAINTS: read only. Edit nothing except tool-jobs/grok-build/KET-QUA.md. No plugins, downloads, pull request.
REPORT: tool-jobs/grok-build/KET-QUA.md: one table per shift, then max 6 lines worst first. Commit only KET-QUA.md and push to this branch. Then stop.
