# Privacy note for the itch page (draft OC-PV1, OpenCode DeepSeek V4.1 Flash, 11/12/2026; fact-checked by Asus against milestone_ping.gd)

Use only once SITE is set in scripts/app/milestone_ping.gd and that build is live. Asus fixed one fact: milestone 2 is the first action that spends time, not a filed report. HP caught 11/12 21:58 that m9 intro-skipped and m10 first-move made it 10, not 8: fixed. 13/12 16:07-16:09: build 107 added m11 first-pin and m12 report-opened, so it is 12; text below corrected. Minh said "Sửa đi" in the Asus session 16:09; Asus changed the two phrases in the itch page description and saved; the public page read back at 16:10 with "at most 12 pings" and both new step names (Run game button and the html build link unchanged).

## Privacy (paste under the game description)
The browser demo (not the Windows download) sends at most 12 pings per page load to GoatCounter, a cookie-free, open-source web counter. Each ping carries one step name (began, skipped the intro, first step taken, first action taken, board opened, first card pinned, report opened, shift 1, 2 or 3 filed, ending reached, feedback form opened) plus a random number that keeps the browser from caching the request. There are no cookies, no player ID, no codes, no minutes played, no typed text, and the game itself stores no IP address. The step counts are only used to see where players stop, so the demo can be fixed; an ad blocker stops the pings and changes nothing in the game.

## One-line version
The browser demo sends up to 12 anonymous step pings to GoatCounter. No cookies, no player ID, nothing typed; ad blockers change nothing.

Riskiest claim (OpenCode): keep "the game itself stores no IP"; GoatCounter's server still receives the request and its connection data.
