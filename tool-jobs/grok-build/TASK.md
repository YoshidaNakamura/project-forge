# GB-GC1: gate numbers from the feedback form CSV

GOAL: make `python -I tools/test_check_completion_code.py` print `CHECKER TESTS PASSED` by changing ONLY `tools/check_completion_code.py` (function `main`). Today it prints `CHECKER TESTS FAILED: 9`; all 9 are in section 5 of the test file.

CONTEXT: the 26 December gate counts STRANGERS who finished: rows of the form's CSV whose "Do you know the person who made this game?" cell is "No". Section 5 of the test (written first, do not edit it) wants in `--csv` mode:
- `--known-column M`: column index of that answer. A row is a stranger when the cell, stripped and lower-cased, equals "no"; known when it holds any other non-empty text; unanswered when the cell is empty or the row is too short.
- Only rows whose code is valid, not a duplicate, and of kind full_run (FRG) or shift_one (FS1) are counted for the gate. Progress codes, blanks, invalid codes and duplicates never are.
- When `--known-column` is given, print exactly one line just before the SUMMARY line: `GATE strangers_full=%d strangers_shift_one=%d known_full=%d known_shift_one=%d unanswered=%d`. Without the flag print nothing new.
- `--skip-header`: skip the first CSV row. Without it the behaviour is as today.
- Flags may come in any order after `--csv FILE`. The SUMMARY line stays last with the same fields and the same counts as today.

CONSTRAINTS: do not edit, add or delete any test. Do not touch any other file except your report. Do not change classify(), repair(), the encoders or the per-code output lines. Standard library only. Keep the non-CSV call (`main([code, code, ...])`) exactly as it is.

DONE WHEN: you ran `python -I tools/test_check_completion_code.py` and the last line is `CHECKER TESTS PASSED`. Paste that last line in the report. If you cannot run Python, say so and do not claim it passed.

REPORT: write `tool-jobs/grok-build/KET-QUA.md` (max 20 lines): what changed, line numbers, the test's last line, anything unsure. Commit both files to this branch (claude/gate-count).
