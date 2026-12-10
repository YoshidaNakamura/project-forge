# T17 / T17b: N6, how big the 12 px text really is on itch (investigation only, no code change)

T17's first version of this file assumed the embed was 1280 × 720, taken from `docs/store/itch-page.md`.
**That was wrong.** System Asus read the live page on 10/12: `.game_frame` is **1024 × 576**.
The embed was changed on 09/11/2026 11:43 at HP's request, with Minh's approval, so the frame fits
1366×640 and 1280×585 laptop windows (`docs/SESSION-LOG.md`, around line 3197). `itch-page.md` is now corrected.

1. **Canvas = frame × DPR.** All web presets use `html/canvas_resize_policy=2`. In Godot 4.7.1,
   `platform/web/js/libs/library_godot_display.js` sets `canvas.width = innerWidth * devicePixelRatio`.
   `allow_hidpi` is true by default (the 4.7.1 probe reads `true`). So a 1024 × 576 frame gives:
   - at 100% display scale: a canvas of 1024 × 576;
   - at 125%: 1280 × 720 (as logged on 08/11: "CSS 1024x576, dpr 1.25 … 1280x720");
   - at 150%: 1536 × 864.
2. **The game's scale.** `SettingsService.stretch_for(size, "window", web=true)`, checked with the probe:
   | Canvas | Stretch | Scale |
   |---|---|---|
   | 1024 × 576 | FRACTIONAL | 1.6x |
   | 1280 × 720 | INTEGER | 2x |
   | 1536 × 864 | — | 2.4x is ≥ 2 on the web, so INTEGER **2x with a border** |
   So on a 100% laptop, the most common case for the 1366-wide screens this embed was chosen for, every itch player sees **1.6x**.
3. **Measured at 1.6x.** Shots are true pixels of a 1024 × 576 window: `tools/_review_play.gd --size=1024x576`,
   Xvfb, software GL, en/vi/ja, end card and checklist, in `/mnt/project-files/forge/b101-stranger/`.
   Counted on the send line, the x-height band is: 1x **5 px**, 1.6x **8 px**, 2x **10 px**.
   The same method gives 5 and 10 at 1x and 2x, which checks it. In ja the CJK face body is 11 / 18 / 22 px.
4. **Blur: none.** Nearest sampling leaves 0% half-tone pixels on the text at every scale.
   **Uneven strokes: yes.** At 1.6x, a stroke one game pixel wide comes out 1 or 2 screen pixels wide,
   depending on where it falls.
   - en send line, horizontal runs: 158 at 1 px, 210 at 2 px.
   - ja: 99 at 1 px, 259 at 2 px.
   - At 2x every run is even (2, 4, 6 …).
   The eye reads this as letters of mixed weight: in "form" and "with", one stem of m or w is thick and the next thin.
   See `N6-stroke-zoom-1x-1.6x-2x-en.png`. Checklist rows (12 px, or 14 px in ja/zh) fall 19.2 or 22.4 px apart,
   so rows alternate 19/20 or 22/23 px (arithmetic, not measured).
5. **Verdict.** Readable: 8 px x-height, sharp edges, no blur. But not crisp: weight is uneven on every line.
   It is not the 5 px T15 feared. That 5 px only happens with a 640 × 360 canvas, for example at 50% browser zoom.

## Options (proposals only; nothing changed)

| Option | Text a 100% laptop player sees | Cost / risk |
|---|---|---|
| A. Keep 1024 × 576 + 1.6x (now) | x-height 8 px, mixed-weight strokes | none |
| B. Force integer 1x with a border inside 1024 × 576 | crisp, but x-height 5 px; picture 640 × 360 in a 1024 × 576 frame | worse to read: **not recommended** |
| C. Embed back to 1280 × 720 | 2x crisp, x-height 10 px | the 09/11 problem returns: bottom 80 / 150 px hidden on 1366×640 / 1280×585 windows. An itch page change (HP + Minh) |
| D. Keep 1024 × 576; tell players "full screen for sharp text" (itch page line; itch's full-screen button is on) | full screen on 1366×768 = 2.13x: ≥ 2 on the web, so INTEGER (probe: 1366×768 and 1920×1080 → INTEGER) → **2x crisp** (1920×1080 = 3x), x-height 10 px | one line on the itch page (HP + Minh). An in-game hint would be a separate code task |
| E. Draw UI text at a whole-pixel size per scale (a 19 px font at 1.6x, or a vector pixel face) | even strokes at any scale | big font and UI work; every fixed box measured at 12 px; not for this build |

**Recommendation: D now**, because it costs a line of page text and fixes the case that matters most
(a player who goes full screen). Keep A as the default. C only if Minh prefers crisp text over the
whole frame fitting on short laptop windows.

Not verified: a real GPU and browser at 1024 × 576. The cloud shots use software GL, but nearest
sampling gives the same pixel pattern on any GPU. Also not verified: whether itch's full-screen button
gives the canvas the whole screen size. The HP should check in DevTools with
`document.querySelector('canvas').width` before and after pressing it.
