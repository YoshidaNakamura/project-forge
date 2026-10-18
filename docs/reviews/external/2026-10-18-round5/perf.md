
Now let me read the per-frame hot paths and shaders.
Now the shaders and remaining hot scripts.
cargo_room.tscn
growth_ring.tscn
holding_row.tscn
main.tscn
player.tscn
ui
scenes/cargo_room.tscn:lamps = PackedVector2Array(136, 26, 232, 26, 328, 26, 440, 26, 520, 26)
scenes/cargo_room.tscn:3
scenes/growth_ring.tscn:3
scenes/holding_row.tscn:3
scenes/player.tscn:1
# Godot 4 / WebGL2 — per-frame & web-export hotspots (8 findings)

**1. `scripts/presentation/room_lighting.gd:451` — every painted room re-renders its light SubViewport every frame (`UPDATE_ALWAYS`)**
The room-sized (≥640×360) target is cleared and redrawn with ~20–40 additive mirror sprites (each running the `pixel_glow` dFdx/dFdy shader) even when the room, the player and the lights are all still. On WebGL2 that's an extra render target pass + copy/blend full-room pass, per room, forever. Fix: `UPDATE_ONCE` + `buf.request_update()` only in the frames lights actually animate; render nothing when `steady` just settles or the room is out of view. **Impact: high** — biggest single GPU cost in the export.

**2. `scripts/presentation/room_lighting.gd:316–355` — `_process` writes every animated light and `_sync_mirrors` every mirror, unconditionally**
Even with `steady` (reduced motion) the loop recomputes wobble, then writes `light.energy = base * 1.0` to every light and re-syncs ~25 mirror sprites (`to_local()`, `get_meta()`, `modulate`, each dirtying a canvas item). Fix: when `steady`, write once and skip the loop; when not, skip writes when the new value is within epsilon of the old, and skip mirrors whose light hasn't moved. **Impact: high (multiplies finding 1)**.

**3. `scripts/presentation/room_life.gd:136–139` — two `queue_redraw()` every frame, always**
`_lit` and `_glow` redraw per frame even when `steady`, and `_draw_lit`/`_draw_glow` do dictionary lookups and allocate Colors/draw_rects per repaint — while a drip changes for 0.24 s every 1.5–4 s, fans at 10 fps. Fix: queue only when the drawn frame index changes (lamp step, fan frame, chase step, drip segment); steady → never after the first paint. **Impact: medium**.

**4. `scripts/presentation/interest_glint.gd:48–50` — every visible glint redraws every frame**
Each live interaction carries one Node2D whose 2.6 s cos-twinkle repaints a handful of rects per frame, per glint — N redraw passes × per frame. It redraws even when `level() <= 0.02`. Fix: quantize the level (it's pixel art) and redraw only when the quantized step changes, or animate `self_modulate.a` instead of repaints. **Impact: medium** in crowded rooms.

**5. `scripts/presentation/npc_presence.gd:134` — a String is built and compared per frame per NPC**
`("idle_%s"/"talk_%s") % _shown` allocates a String each frame for every cast member, plus the `is_talking()` dialogue speaker check. Fix: three cached animation keys per facing (`idle/talk` × facing), computed only when `_shown` or talking state flips. **Impact: low–medium** (reduce churn × NPC count).

**6. `scripts/presentation/target_marker.gd:135–155` — `_hidden_corners()` allocates every frame**
While visible, each frame rebuilds `_corners()` (4×2 Rect2s in an Array) to test overlaps, even when the bracket and player are motionless. Fix: cache corners; recompute only when `_box`, `_acquire`, or the player's grid position changes. **Impact: low**.

**7. `scripts/presentation/room_camera.gd:164` → `scripts/presentation/hero_lod.gd:28` — shared `ShaderMaterial` uniform written every frame**
`HeroLod.set_zoom()` calls `set_shader_parameter("coarse", …)` each frame from `_frame()`; a dirty shared material re-uploads uniforms for every dressed cast sprite that draws with it. Fix: early-out unless `coarse` actually changes across the `COARSE_BELOW` threshold. One-line fix. **Impact: low–medium**.

**8. `scripts/ui/hud_canvas.gd:51–62` — HUD repaints whole panel while the controls strip (or any flash) is alive**
Any `_process` tick with `controls_alpha() > 0` or a ≤700 ms flash queue-redraws the full three-plate `_draw()`, which re-measures several strings with `font.get_string_size` each repaint. Fix: once the string content is known (text changes rarely), cache measured widths; restrict flash redraws to the affected segment. **Impact: low–medium** (matters most during the onboarding strip's fade).

Not counted as risks: shaders have no costly per-pixel loops (Bayer/dither math is fine); `board_canvas.gd:198`'s `TextParagraph.new()` only runs on redraw/navigation; footstep `load()` hits Godot's resource cache; per-room node creation happens once in `_ready`, not per frame. The dominant web-export risk is clearly findings 1+2 — the always-rendering light map — followed by the per-frame redraw cascade in 3–4.
