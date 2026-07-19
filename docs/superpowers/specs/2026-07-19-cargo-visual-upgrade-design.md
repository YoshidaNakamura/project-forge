# Cargo Visual Upgrade Design

**Status:** Approved for planning (founder brainstorm 2026-07-19)  
**Date:** 2026-07-19  
**Scope:** Prototype Chapter 1 Cargo room presentation only  
**Approach:** Direction 2 — room + characters + interaction readability

## 1. Goals

- Make Bay C read as a denser industrial-noir cargo space: dark steel, cyan/neon accents, greenery integrated into machinery, and a visible starfield window band.
- Keep **true 2D top-down** pixel art at virtual **640×360**, nearest-neighbor filtering, palette capped near **20 opaque colors** (existing prototype anchors preferred).
- Make the four interaction targets recognizable within about **three seconds** by silhouette plus signage/icon (not color- or light-only):
  - Seal C-17 (upper-left)
  - Cargo terminal (upper-right)
  - Mara (center-right, clear empty margin)
  - Surveillance station (lower-right)
- Success criteria (founder-approved):
  - **A:** A stranger viewing a screenshot can tell the room is industrial + neon + plants + space window.
  - **B:** The four interaction points are quickly identifiable without reading body copy.

## 2. Non-goals

- No isometric camera or layout rewrite.
- No tracing or copying the founder’s dense isometric reference image (mood/density/material contrast only).
- No hired external pixel artist in this pass (procedural/scripted art + Godot layout rebuild).
- No new chapters, combat, engine rule changes, or gameplay redesign.
- No full VO, bloom-heavy pipelines, normal maps, or >3 `PointLight2D` nodes.

## 3. Constraints (locked by existing design)

- Engine: Godot 4.x, GDScript, fixed room camera.
- Interaction anchors keep `metadata/target_id` and `collision_layer = 2`; player probe mask stays compatible.
- Anchor positions may nudge slightly for readability but must preserve the playable routing of Chapter 1.
- Existing soft-time / confirmation / report gates remain untouched.
- Provenance ledger must stay honest; new/regenerated assets stay `review-required` until founder approval.

## 4. Visual package

### 4.1 Environment tiles

Upgrade `assets/art/cargo_tiles.png` (16×16 modular atlas) and repaint `scenes/cargo_room.tscn` layers so the room includes:

- Steel floor variants (plain + seams) and hazard stripes
- Wall/corner pieces and cargo rails
- Pipes, vents, planters, vine overlays (never covering interaction stand positions)
- Starfield / window frame band on a non-interactive edge
- Status lamp strip tiles (green / amber / red) available for escalation presentation

### 4.2 Characters and crowd

- `worker.png` and `mara.png`: clearer silhouettes and costume contrast; keep 16×24 frame grid and frame counts unless a controlled sheet expansion is required and documented.
- `crowd_strip.png`: three non-interactive background walkers behind glass/rail.
- Player/Mara remain readable at 1× and 2× window scale.

### 4.3 Signs and props

- `signs.png`: stronger `SEAL C-17`, terminal, camera, warning, and plant/air icons; critical labels remain duplicated in UI text.
- Surveillance still may stay full-res in content/UI; in-room screen can remain a scaled prop if the station silhouette + camera sign is strong enough.

### 4.4 Lighting

Keep at most:

- `CanvasModulate` (cool industrial wash)
- `PointLight2D` SealLight (cyan)
- `PointLight2D` TerminalLight (cyan)
- `PointLight2D` StatusLight (green default; amber/red available for later threshold wiring)

Lights support readability; they must not be the sole channel for target identity.

## 5. Implementation shape

1. Extend `tools/generate_prototype_art.py` (or successor) to emit higher-density original tiles/sprites/signs from the approved palette — no AI image generators, no reference tracing.
2. Rebuild room layout via `tools/build_cargo_room.gd` (or equivalent) so TileMapLayers and sprites match the denser set.
3. Preserve interaction metas, layers, and Main/UI wiring.
4. Update `assets/provenance.csv` rows for regenerated paths; status remains `review-required`.
5. Optionally refresh `docs/prototype/artifact-checklist.md` pass notes for visual review.

## 6. Verification

Before calling the upgrade done:

1. Capture 640×360 and 1280×720 screenshots of Cargo; confirm criteria A and B.
2. Clean Godot import (`--editor --quit`) with no missing resources.
3. Headless suite: `TESTS PASSED`.
4. Windows export smoke still produces a runnable `ProjectForgePrototype.exe`.
5. No gameplay regressions in interaction targeting or modal UI.

## 7. Accepted risks

- Scripted art will still be below a professional pixel artist and below the isometric mood board.
- Full production art pass remains post-playtest / later budget decision.
- Escalation lamp color changes may be visual-only in this pass if wiring already exists elsewhere; new gameplay is out of scope.

## 8. Out of scope follow-ups

- Hiring an artist, isometric conversion, chapter 2+ rooms, UI visual redesign beyond readability needed for targets, walk-cycle polish unless required for silhouette clarity.
