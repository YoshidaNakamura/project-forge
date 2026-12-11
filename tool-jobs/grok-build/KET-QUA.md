NO FINDINGS

Checked `git diff b1bf922 e52d458` (083f1b1, e52d458): `scripts/app/milestone_ping.gd`, the hooks in `scripts/app/main.gd`, `tests/test_milestone_ping.gd`, plus `settings_service.gd` and `export_presets.cfg`.

1. A ping cannot leave those builds. `note()` sends only from `enabled()`: site non-empty, web, `demo_build()`, and not `store_build()`. `SITE` is `""`. Only the Web Demo preset is web plus `demo_shift1`. Web and Web Music are not the demo. Web CrazyGames is `store_build()`. Desktop presets are not web. All four cases return before any request.

2. The URL does not carry player data. It is `https://<SITE>.goatcounter.com/count?p=/forge-demo/m<n>-<slug>&e=true&rnd=<0-99999>` with a fixed slug (began, first-commit, board-opened, shift1-filed, shift2-filed, shift3-filed, ending, form-opened). No FS1, FRG, FP1, minutes, id, or locale. Codes and minutes stay on the form URL, which is not this request.

3. `JavaScriptBridge.eval` does not throw into the game or block it when the pixel is blocked or the browser is offline. It runs only after `enabled()`, inside an IIFE whose try/catch sets `Image.src` and returns at once. The load fails later in the browser.

4. `_open_form` is unchanged for the old paths. An empty url still returns false and does not call the opener. A valid `form_opener` is still called and that bool is returned; otherwise `open_form_url`. The ping runs only after that result is true.

5. The tests fail if a hook line or a guard is removed. Dropping either `MilestonePing.note` call fails the source scan and the real-main checks (one form-opened, `m3-board-opened`, empty SITE sends nothing). Dropping web, demo, store, empty-site, or once-per-load fails `_not_outside_web_demo`, `_off_by_default`, or `_web_demo_sends_once`.
