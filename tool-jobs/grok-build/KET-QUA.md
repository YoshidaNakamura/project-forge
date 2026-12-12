GB-GC1. Only `main` in `tools/check_completion_code.py` changed. No test file was edited.

CSV flags after the file, any order: `--column` (default 0), `--skip-header` (skip the first row), `--known-column N`.

A gate row is valid, not a duplicate, and kind full_run or shift_one. The answer cell is stripped and lower-cased: `no` is a stranger, any other text is known, empty or a short row is unanswered. Progress, blank, invalid and duplicate rows are not counted.

With `--known-column`, one line is printed immediately before SUMMARY: `GATE strangers_full=%d strangers_shift_one=%d known_full=%d known_shift_one=%d unanswered=%d`. Without that flag, and for `main([code, code, ...])`, the output is unchanged.

Lines: flag read 384-402, tally 443-462, GATE print 463-467. SUMMARY text is still 470-473.

Ran `python3 -I tools/test_check_completion_code.py` (`python` is not on PATH; same `-I` flag).
Last line: CHECKER TESTS PASSED

Unsure: nothing.
