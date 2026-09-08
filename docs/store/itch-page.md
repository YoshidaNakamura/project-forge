# itch.io page — Project Forge

Everything the page needs, ready to paste. Assets are built by
`tools/capture_screenshots.gd` and `tools/build_cover_image.py` into
`build/store/`; rebuild them rather than editing the PNGs by hand.

---

## Page fields

**Title**
```
Project Forge
```

**Short description / tagline** (shown under the title and in listings, 120 chars)
```
A night-shift detective game about paperwork. Read the deck, arrange the evidence, file a conclusion nobody confirms.
```

**Classification**: Games
**Kind of project**: HTML (playable in browser)
**Release status**: Released
**Pricing**: No payments — tick *Donations accepted* underneath

**Genre**: Adventure
**Tags**: `detective`, `mystery`, `investigation`, `pixel-art`, `sci-fi`, `story-rich`, `narrative`, `singleplayer`

**Uploads**
| File | Setting |
|---|---|
| `project-forge-web.zip` (13 MB) | tick **This file will be played in the browser** |
| `project-forge-windows.zip` (40 MB) | platform: Windows |

**Embed options** for the web upload:
- Viewport dimensions: **1280 × 720**
- Fullscreen button: **on**
- Mobile friendly: **off** (it needs a keyboard)
- SharedArrayBuffer support: **off** — the build uses Godot's single-threaded
  web template precisely so this is not needed. Turning it on adds
  cross-origin isolation headers the game does not want.

**Cover image**: `build/store/project-forge-cover-630x500.png`
**Screenshots**, in this order:
1. `project-forge-screenshot-1-cargo-bay-1280x720.png`
2. `project-forge-screenshot-2-shift-log-1280x720.png`
3. `project-forge-screenshot-3-case-board-1280x720.png`
4. `project-forge-screenshot-4-growth-ring-1280x720.png`

---

## Page body

> Paste from here down into the description field.

You are a night-shift worker on an ark ship, and your job is paperwork. Verify a
seal. Reconcile a manifest. Confirm a lane. Log only what you can prove.

The trouble is that the record and the deck disagree, and the record is the one
that gets filed.

**Three shifts, about forty minutes.** No combat, no dexterity, no fail screen.
There is no clock on the wall either — only a shift counter that moves when you
do something that counts. Walking, reading and arranging evidence are free.
Committing to a finding is not, and the bay changes around you as the count
climbs.

### What you actually do

- **Read what is physically there.** The order two coats of paint were laid in.
  Ink sitting under a printed line instead of over it. A drag mark on the deck
  with no turn anywhere along it.
- **Arrange it on a case board.** Who, in what order, and why the record was
  written the way it was. The board only ever offers you evidence you have
  actually collected — it will not hand you the answer.
- **File a conclusion you can defend.** More than one conclusion fits what you
  have found. The game will not tell you which one was right.

### The three shifts

**One — Cargo Bay C.** A sealed lane, a container that went out through it, and
a breach logged against the badge of the one person who can prove she went in
afterwards.

**Two — Growth Ring B.** A hydroponics deck where the supply loop, the boundary
trays and the growth index do not agree about what is being grown, or for whom.

**Three — Holding Row, Block G.** A block under hold, a transfer rack to
release, and a set of handler clearances issued to names you have already read
somewhere else tonight.

### Controls

`WASD` or arrow keys to move · `E` to interact · `B` for the case board ·
`Enter` to confirm · `Esc` to close a panel · `R` at the end to start again

Your shift is saved as you go, so you can close the tab and come back.

### Honest notes

This is the first three shifts of a longer case, and it ends the way a shift
ends rather than the way a story does — you file what you found and the ship
carries on. The game deliberately never tells you whether a conclusion was
correct; that reckoning belongs to the end of the full run, which is still being
written. If that would annoy you, it is better to know now.

Every asset here is original and generated procedurally from code in the
project's own repository — the pixel art, the room layouts, the ambience and the
cues. Nothing is AI-generated, traced, or taken from an asset pack.

Made with Godot 4.

---

## Upload steps

1. Create a free account at itch.io, then **Dashboard → Create new project**.
2. Fill the fields above. Set *Kind of project* to **HTML** before uploading, or
   the browser-play checkbox will not appear.
3. Upload `project-forge-web.zip` first and tick *This file will be played in
   the browser*, then `project-forge-windows.zip`.
4. Set the embed options above, add the cover and the four screenshots.
5. Save as **Draft** and open the draft link. Play the first minute in the
   browser — the title card, the briefing, one committed action — before
   touching the visibility setting.
6. Only then set visibility to **Public**.

## Rebuilding the assets

```powershell
$Godot = "C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe"
& $Godot --headless --path . --export-release "Web" build/web/index.html
& $Godot --headless --path . --export-release "Windows Prototype" build/windows/ProjectForgePrototype.exe
.venv/Scripts/python.exe tools/verify_export.py
& $Godot --path . --script res://tools/capture_screenshots.gd
.venv/Scripts/python.exe tools/build_cover_image.py
.venv/Scripts/python.exe tools/package_store_assets.py
```
