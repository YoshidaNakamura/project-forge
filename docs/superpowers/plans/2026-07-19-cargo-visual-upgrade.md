# Cargo Visual Upgrade Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild Chapter 1 Cargo presentation so a stranger’s screenshot reads industrial + neon + plants + space window, and seal / terminal / Mara / surveillance are identifiable within ~3 seconds, while staying true 2D top-down.

**Architecture:** Keep the existing procedural art pipeline (`tools/generate_prototype_art.py` → PNGs → `tools/build_cargo_room.gd` → `scenes/cargo_room.tscn` / `player.tscn`). Upgrade tile density, character silhouettes, signs, and layout painting only. Do not change ChapterState, InteractionController, or content JSON gameplay rules. Preserve `target_id` metas and collision layer 2.

**Tech Stack:** Godot 4.7.x, GDScript, Python 3 + Pillow, existing headless test runner (`tests/run_tests.gd`).

**Spec:** `docs/superpowers/specs/2026-07-19-cargo-visual-upgrade-design.md`

---

## File map

| File | Responsibility |
|------|----------------|
| `tools/generate_prototype_art.py` | Emit denser original PNGs from palette (no AI, no tracing) |
| `assets/art/cargo_tiles.png` | 256×256 / 16×16 modular atlas |
| `assets/art/worker.png` | Player sheet 96×96, 16×24 frames |
| `assets/art/mara.png` | Mara sheet 80×72, 16×24 frames |
| `assets/art/crowd_strip.png` | Background crowd 72×20 |
| `assets/art/signs.png` | Sign/icon strip 256×32 |
| `assets/art/surveillance.png` | Keep unless silhouette work requires regen; 320×180 |
| `assets/art/light_cookie.png` | Soft light cookie if needed |
| `assets/art/cargo_tileset.tres` | TileSet resource rebuilt by builder |
| `tools/build_cargo_room.gd` | Paint denser room; wire sprites/lights; keep anchors |
| `scenes/cargo_room.tscn` | Output of builder |
| `scenes/player.tscn` | Worker sprite attachment (builder may touch) |
| `assets/provenance.csv` | Honest rows for regenerated assets (`review-required`) |
| `docs/prototype/artifact-checklist.md` | Visual review notes |
| `tests/test_art_assets.gd` | Dimension / palette / interaction-meta smoke (new) |

---

### Task 1: Add failing art-contract tests

**Files:**
- Create: `tests/test_art_assets.gd`
- Modify: none (auto-discovered by `tests/run_tests.gd`)

- [ ] **Step 1: Write the failing / baseline contract test**

Create `tests/test_art_assets.gd`:

```gdscript
extends RefCounted

const ArtLoader = preload("res://scripts/content/content_loader.gd")

func run(a) -> void:
	_assert_png_size(a, "res://assets/art/cargo_tiles.png", 256, 256)
	_assert_png_size(a, "res://assets/art/worker.png", 96, 96)
	_assert_png_size(a, "res://assets/art/mara.png", 80, 72)
	_assert_png_size(a, "res://assets/art/crowd_strip.png", 72, 20)
	_assert_png_size(a, "res://assets/art/signs.png", 256, 32)
	_assert_png_size(a, "res://assets/art/surveillance.png", 320, 180)
	var room := load("res://scenes/cargo_room.tscn") as PackedScene
	a.is_true(room != null, "cargo_room.tscn loads")
	var root := room.instantiate()
	var expected := {
		"SealC17": "seal_c17",
		"CargoTerminal": "cargo_terminal",
		"Mara": "mara",
		"SurveillanceStation": "surveillance_station",
	}
	for node_name in expected.keys():
		var area := root.get_node_or_null("InteractionAnchors/%s" % node_name) as Area2D
		a.is_true(area != null, "anchor exists: %s" % node_name)
		if area == null:
			continue
		a.equals(area.collision_layer, 2, "%s layer 2" % node_name)
		a.equals(String(area.get_meta("target_id", "")), expected[node_name], "%s target_id" % node_name)
	var lights := 0
	for child in root.get_children():
		if child is PointLight2D:
			lights += 1
	a.is_true(lights <= 3, "at most 3 PointLight2D (got %d)" % lights)
	root.free()


func _assert_png_size(a, path: String, w: int, h: int) -> void:
	var img := Image.new()
	var err := img.load(path)
	a.equals(err, OK, "load %s" % path)
	if err != OK:
		return
	a.equals(img.get_width(), w, "%s width" % path)
	a.equals(img.get_height(), h, "%s height" % path)
```

- [ ] **Step 2: Run tests (expect PASS on current assets if sizes already match; treat as baseline)**

```powershell
$Godot = "C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe"
& $Godot --headless --path . --script res://tests/run_tests.gd
```

Expected: `TESTS PASSED` (this task locks the contract before visual changes). If `Image.load` fails on `res://` paths in `--script` mode, switch the helper to `FileAccess.get_file_as_bytes` + `img.load_png_from_buffer` — keep the same size asserts.

- [ ] **Step 3: Commit**

```powershell
git add tests/test_art_assets.gd
git commit -m "test: lock cargo art dimensions and interaction anchors"
```

---

### Task 2: Upgrade tile atlas density

**Files:**
- Modify: `tools/generate_prototype_art.py`
- Modify: `assets/art/cargo_tiles.png` (regenerated)

- [ ] **Step 1: Enhance tile painters in the generator**

In `tools/generate_prototype_art.py`, upgrade the tile functions for at least:

- steel floor / seams (more rivet/panel noise without exceeding palette)
- hazard stripes (higher contrast amber/void)
- walls/corners (thicker edge highlights)
- pipes / vents / planters / vines (clearer plant-vs-steel separation)
- window + starfield tiles (readable star pixels on void)
- status lamp strip (distinct green / amber / red cells)

Keep atlas **256×256**, tile size **16×16**, indices aligned with `tools/build_cargo_room.gd` enum `T` (FLOOR=0 … STATUS=29). Do not reorder ids without updating the builder in the same change set.

- [ ] **Step 2: Regenerate PNGs**

```powershell
python tools/generate_prototype_art.py
```

Expected: rewrites `assets/art/*.png` including `cargo_tiles.png`.

- [ ] **Step 3: Palette check**

```powershell
python -c "from PIL import Image; im=Image.open('assets/art/cargo_tiles.png').convert('RGBA'); colors=len({p[:3] for p in im.getdata() if p[3]>0}); print(colors); assert colors<=20"
```

Expected: prints a number `<= 20` and exits 0.

- [ ] **Step 4: Commit**

```powershell
git add tools/generate_prototype_art.py assets/art/cargo_tiles.png
git commit -m "feat: densify cargo tile atlas for industrial mood"
```

---

### Task 3: Upgrade character, crowd, and sign sheets

**Files:**
- Modify: `tools/generate_prototype_art.py`
- Modify: `assets/art/worker.png`, `mara.png`, `crowd_strip.png`, `signs.png`

- [ ] **Step 1: Strengthen silhouettes in the generator**

Update sprite drawing so:

- Worker helmet/suit reads darker industrial; cyan accent small and consistent
- Mara silhouette differs (coat/hairline) and guarded south frames stay distinct
- Crowd remains 12×20 silhouettes, two-frame walk, readable behind glass
- Signs include clear `SEAL C-17`, terminal glyph, camera glyph, warning triangle, leaf/air glyph; text pixels must not depend on missing font glyphs (extend any 3×5/5×7 fonts used)

Keep sheet sizes: worker 96×96, mara 80×72, crowd 72×20, signs 256×32.

- [ ] **Step 2: Regenerate**

```powershell
python tools/generate_prototype_art.py
```

- [ ] **Step 3: Run art contract tests**

```powershell
$Godot = "C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe"
& $Godot --headless --path . --script res://tests/run_tests.gd
```

Expected: `TESTS PASSED`.

- [ ] **Step 4: Commit**

```powershell
git add tools/generate_prototype_art.py assets/art/worker.png assets/art/mara.png assets/art/crowd_strip.png assets/art/signs.png
git commit -m "feat: clarify cargo character and sign silhouettes"
```

---

### Task 4: Rebuild denser cargo room layout

**Files:**
- Modify: `tools/build_cargo_room.gd`
- Modify: `scenes/cargo_room.tscn`
- Modify: `assets/art/cargo_tileset.tres` (if builder rewrites it)
- Modify: `scenes/player.tscn` only if sprite wiring changes

- [ ] **Step 1: Update layout painting for mood density**

In `tools/build_cargo_room.gd`, repaint Floor/Machinery/Signage so the room includes:

- denser pipe/vent/planter clusters that do **not** cover interaction stand tiles
- north or east starfield window band
- BIO-6 lane still readable across center
- signs near seal, terminal, Mara approach, surveillance
- keep anchors approximately:
  - SealC17 ~(96,112) `seal_c17`
  - CargoTerminal ~(496,96) `cargo_terminal`
  - Mara ~(400,216) `mara`
  - SurveillanceStation ~(512,264) `surveillance_station`
- keep ≤3 `PointLight2D` + `CanvasModulate`
- nearest texture filter on layers/sprites

- [ ] **Step 2: Rebuild room headlessly**

```powershell
$Godot = "C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe"
& $Godot --headless --path . --script res://tools/build_cargo_room.gd
```

Expected: prints `build_cargo_room: OK`, exit 0.

- [ ] **Step 3: Import + full tests**

```powershell
& $Godot --headless --path . --editor --quit
& $Godot --headless --path . --script res://tests/run_tests.gd
```

Expected: exit 0, `TESTS PASSED`.

- [ ] **Step 4: Commit**

```powershell
git add tools/build_cargo_room.gd scenes/cargo_room.tscn scenes/player.tscn assets/art/cargo_tileset.tres
git commit -m "feat: rebuild denser Cargo room layout"
```

---

### Task 5: Provenance + checklist notes

**Files:**
- Modify: `assets/provenance.csv`
- Modify: `docs/prototype/artifact-checklist.md`

- [ ] **Step 1: Refresh provenance rows**

For every regenerated art path, set:

- `creation_date` to the regeneration date (`2026-07-19` or actual day)
- `tool_or_source` = procedural pixel script (Pillow)
- `ai_use` = `None`
- `status` = `review-required` (do **not** forge `approved`)
- keep honest modification notes (“visual upgrade pass; denser industrial mood”)

- [ ] **Step 2: Update artifact checklist**

In `docs/prototype/artifact-checklist.md`, note that a denser visual pass was applied and founder 1×/2× mood review is still required for criteria A/B.

- [ ] **Step 3: Commit**

```powershell
git add assets/provenance.csv docs/prototype/artifact-checklist.md
git commit -m "docs: record cargo visual upgrade provenance"
```

---

### Task 6: Visual acceptance + export smoke

**Files:**
- Modify: `docs/prototype/artifact-checklist.md` (pass/fail notes only)
- Optional evidence: screenshots under `docs/prototype/` only if the team wants them committed (not required)

- [ ] **Step 1: Launch for visual review**

```powershell
$Godot = "C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64_console.exe"
& $Godot --path .
```

Or launch `build/windows/ProjectForgePrototype.exe` after re-export.

Review at 640×360 and 1280×720.

- [ ] **Step 2: Record A/B results in checklist**

Mark explicitly:

- Criterion A (industrial + neon + plants + space window): PASS/FAIL
- Criterion B (four targets in ~3s): PASS/FAIL

If FAIL, fix generator/layout (Tasks 2–4) before continuing — do not weaken the criteria.

- [ ] **Step 3: Re-export Windows smoke**

```powershell
New-Item -ItemType Directory -Force build/windows | Out-Null
& $Godot --headless --path . --export-debug "Windows Prototype" build/windows/ProjectForgePrototype.exe
if (-not (Test-Path build/windows/ProjectForgePrototype.exe)) { throw "export missing" }
```

Expected: exe exists; templates already installed from prior session.

- [ ] **Step 4: Final tests + commit**

```powershell
& $Godot --headless --path . --script res://tests/run_tests.gd
git add docs/prototype/artifact-checklist.md
git commit -m "docs: record cargo visual acceptance notes"
git push origin HEAD
```

Expected: `TESTS PASSED`; branch tip pushed.

---

## Spec coverage checklist

| Spec requirement | Task |
|------------------|------|
| Denser industrial + neon + plants + starfield | 2, 4 |
| Top-down only; no isometric; no tracing | All tasks (constraints) |
| Four targets readable in ~3s | 3, 4, 6 |
| ≤3 lights + CanvasModulate | 4 + test in 1 |
| Keep anchor metas / layer 2 | 1, 4 |
| Procedural Pillow; honest provenance | 2, 3, 5 |
| Import + tests + export smoke | 4, 6 |

## Placeholder scan

Plan contains concrete paths, commands, enum constraints, and commit messages. No TBD/TODO steps.
