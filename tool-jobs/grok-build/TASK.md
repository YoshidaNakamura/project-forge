# TASK GB-MS1 (11/12/2026, from System Asus). Read-only review. You run in a cloud copy of this repo.

The C:\Users\minhn\... paths in your instructions map to this repo: tool-jobs/AGENTS.md and tool-jobs/grok-build/TASK.md.
Write your result to tool-jobs/grok-build/KET-QUA.md, commit ONLY that file to this branch (claude/milestone-pings) and push. Do not open a pull request. Do not change any other file.

Review the change `git diff b1bf922 e52d458` (commits 083f1b1 and e52d458). It adds scripts/app/milestone_ping.gd (one anonymous GoatCounter pixel request per game milestone per page load, web demo only, off while SITE is ""), hooks it in scripts/app/main.gd (_record_milestone and _open_form), and tests/test_milestone_ping.gd.

Check:
1. Can a ping ever leave a desktop build, a non-demo web build, a store build (SettingsService.store_build()), or a build with SITE ""?
2. Does the URL ever carry anything about the player (codes FS1/FRG/FP1, minutes, ids, locale)?
3. Can JavaScriptBridge.eval here throw or block the game if the request is blocked (adblock, offline)?
4. Did the _open_form rewrite change its old behaviour (return value, form_opener path, empty url)?
5. Would the tests fail if the hook lines were removed or a guard dropped?

OUTPUT in KET-QUA.md: at most 6 findings, each: severity | file:line | what goes wrong | how to reproduce. Or "NO FINDINGS". Max 250 words. Then stop.
