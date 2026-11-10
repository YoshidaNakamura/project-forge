# Web build: what a visitor downloads before the title (measured 09/11/2026)

Teardown 85 fault 3 and oss backlog item 3: the seconds before the first frame
may be where a stranger leaves. This is the size, and the time it takes on a
few connections. The first tables are **estimated from sizes** and leave out
starting the engine; the section "Timed in a browser" (10/11) has the
measured seconds to the first frame.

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

## Timed in a browser (10/11/2026 17:42-17:46, build 71)

Build 71's `build/web` (exported from 387e3a3) served by
`tools/serve_web_throttled.py`: every file gzip level 6, as itch serves it,
with one bandwidth cap shared by all downloads, and no cache. Opened in the
Claude app's own browser (Chromium) on the Asus (i5-12500H, 8 GB). "First
frame" is the moment the loading overlay (`#status`) goes away, read from
`performance.now()` (ms since the page was asked for).

| Cap | Download done (wasm 10.0 MB + pck 8.7 MB, gzip) | First frame | Start after download |
|---|---|---|---|
| none (localhost) | 1.2 s | **3.2 s** | 2.0 s |
| 10 Mbps | 16.1 s | **20.3 s** | 4.2 s |
| 3 Mbps | 51.9 s | **56.0 s** | 4.1 s |

- The estimate above (15 s at 10 Mbps) left out starting the engine: about
  2-4 s on this machine after the last byte. On a 10 Mbps line a visitor
  waits about 20 s; on 3 Mbps about a minute.
- Not modelled: network latency (round trips), itch's own CDN and
  compression, a slower or busier computer, other browsers. One run each.
- Not done: the loading screen saying the size. It is HTML before the game
  loads, so its words would be English only; the game's rule is no new
  player-visible words without all 9 languages.

To repeat: `python -I tools/serve_web_throttled.py build/web 8772 10`, open
http://127.0.0.1:8772/index.html in a fresh tab (a new port is a new cache),
and in the console poll `#status` until it is hidden, reading
`performance.now()`.
