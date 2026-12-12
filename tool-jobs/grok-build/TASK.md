# GB-PG1: no GoatCounter ping from a locally served web demo

GOAL: make `tests/test_milestone_ping_local.gd` pass by changing ONLY `scripts/app/milestone_ping.gd`.

CONTEXT: `MilestonePing.enabled()` decides whether the web demo sends its anonymous milestone pixel. Today it is on for every host, so a developer's play test at http://localhost:8763 was counted as a player. The new test (written first, do not edit it) wants:
- `static var host_for_test: Variant = null` (tests only; null = ask the browser).
- `static func page_host() -> String`: `host_for_test` lower-cased when it is not null; otherwise, only when `OS.has_feature("web")`, the page's `location.hostname` from `JavaScriptBridge.eval(..., true)` lower-cased (null answer = ""); otherwise "".
- `static func local_host(host: String) -> bool`: true for "localhost", any name ending in ".localhost", any IPv4 address starting "127.", "0.0.0.0", "::1" and "[::1]", case-insensitive; false for everything else, the empty string included ("localhost.evil.com", "notlocalhost.com" and "1270.0.0.1" are NOT local).
- `enabled()` is also false when `local_host(page_host())`. An empty host keeps pings on.
- Update the file's header comment in one line: never from a page served by the developer's own machine.

CONSTRAINTS: do not edit, add or delete any test. Do not touch any other file except writing your report. Keep the existing public names and behaviour. `page_host()` must not call JavaScriptBridge when `host_for_test` is set or when the engine is not a web build (tests force `web_forced = 1` on a desktop engine). Typed GDScript, tabs, same style as the file. No commit of build output.

DONE WHEN: the file parses and the reasoning in your report shows each assertion of `tests/test_milestone_ping_local.gd` and of `tests/test_milestone_ping.gd` holds. You cannot run Godot in the cloud: say so, do not claim the suite passed.

REPORT: write `tool-jobs/grok-build/KET-QUA.md` (max 25 lines): what changed, line numbers, anything you were unsure of. Commit both files to this branch (claude/ping-not-local).
