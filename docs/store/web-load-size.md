# Web build: what a visitor downloads before the title (measured 09/11/2026)

Teardown 85 fault 3 and oss backlog item 3: the seconds before the first frame
may be where a stranger leaves. This is the size, and the time it takes on a
few connections. **Estimated from sizes, not timed in a throttled browser**;
wasm compile time on the visitor's machine is not included.

Build 69 (`build/web`, exported 09/11 02:48 from 0d2de80), gzip level 6 as a
stand-in for what itch serves (the layer-2 review measured 19.7 MB over the
wire on 08/11, which matches the gzip total).

| File | Raw | gzip |
|---|---|---|
| index.wasm (the engine) | 39.51 MB | 10.24 MB |
| index.pck (the game) | 12.07 MB | 8.89 MB |
| index.js and the rest | 0.30 MB | 0.08 MB |
| **Total** | **51.88 MB** | **19.21 MB** |

| Connection | gzip download |
|---|---|
| slow 3G, 0.4 Mbps | about 384 s |
| fast 3G, 1.6 Mbps | about 96 s |
| 4G, 10 Mbps | about 15 s |
| home broadband, 50 Mbps | about 3 s |

What this says, and does not:
- On a phone network the wait is long, but phones are not supported (the
  page's first line says so since 08/11 22:53).
- On a desktop with home broadband the download is a few seconds; the
  layer-2 review saw up to 20 s to the title on a loaded machine, so most of
  that time was probably compile and start, not the network - not measured.
- The engine is more than half of the download and is the same for every
  Godot 4.7 web game; shrinking it is engine work (teardown 85: not worth it
  now). The game's own pack is 8.9 MB compressed: the AI-painted backdrops,
  portraits and music.
- The loading screen already shows a progress bar (export preset head_include);
  it does not say the size. Not changed.

How to measure it for real (next step, not done): open the itch page in
Chrome, DevTools > Network, throttle to "Fast 4G", disable cache, press Run
game, and time from the click to the title's first frame (screen recording).
