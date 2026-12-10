# T17: N6 investigated (12 px text, x-height 5 px?). Investigation only, no code change

Question: on itch, does the 12 px body text really reach players at an x-height of 5 px?

1. **Embed size.** Our setting is 1280 × 720 with the fullscreen button on (`docs/store/itch-page.md`, "Embed options"). itch's own docs say "You provide the dimensions of the viewport" (https://itch.io/docs/creators/html5). The cloud cannot open the live dashboard (itch returns 403 through the proxy), so **the value on the live page is not verified**.
2. **Canvas size in the browser.** All web presets use `html/canvas_resize_policy=2` (`export_presets.cfg`). Godot 4.7.1's `platform/web/js/engine/config.js` describes 2 as "Godot will adapt the canvas size to match the whole browser window", meaning the iframe. `library_godot_display.js` sets `canvas.width = innerWidth * devicePixelRatio` whenever hidpi is on. `display/window/dpi/allow_hidpi` is not set in `project.godot`; the 4.7.1 default reads `true` (checked with a headless probe). Result: a 1280 × 720 embed gives a canvas of 1280 × 720 device px at 100% DPR, and 1600 × 900 at 125%.
3. **The game's scale.** The game draws at 640 × 360 (`project.godot`, stretch `canvas_items`). `SettingsService.stretch_for(size, "window", web=true)` returns INTEGER for 1280 × 720, 1600 × 900 and 2560 × 1440, and FRACTIONAL for 1024 × 576 (checked with the same probe). So every DPR of 1.0 or more gives a whole **2x or more** (DPR 1.5 = 1920 × 1080 = 3x); at 2x 12 px text 24 device px tall, with an x-height of about **10 px**, not 5.
4. **Where T15's 5 px comes from.** T15 measured in canvas space (640 × 360). That size only reaches a player when the canvas is 640 × 360 device px: a 640 × 360 CSS frame at DPR 1, or the 1280 × 720 frame at 50% browser zoom (DPR 0.5). In between, for example at 80% browser zoom (DPR 0.8, canvas 1024 × 576), the scale is about 1.6x and the x-height about 8 px.
5. **Conclusion.** With the documented 1280 × 720 embed, players see 2x (x-height 10 px). N6 only matters if the live embed is smaller than 1280 × 720 or the player zooms out.
6. **Checks for the HP and Minh, on the itch page (not code):**
   - (a) In the itch dashboard, under Edit game → Embed options, confirm the viewport is 1280 × 720. If it is smaller, set it to 1280 × 720 there.
   - (b) In Chrome on the game page, open DevTools on the game frame and run `document.querySelector('canvas').width`. 1280 or more means 2x.
   - Nothing in the repo needs to change for N6.
