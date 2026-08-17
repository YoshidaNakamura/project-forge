# Prototype Artifact Checklist

## Visual contract
- Virtual resolution: 640×360; integer 2× test window at 1280×720.
- Pixel grid: 16×16 tiles; nearest-neighbor filtering; no smoothing.
- Palette: 20 opaque colors maximum. Anchors: void `#090B12`, steel `#202936`, edge `#465466`, cyan `#28D7D0`, amber `#F2A93B`, alarm red `#E34B4B`, plant dark `#234A39`, plant light `#63A85B`, paper `#D7D2BA`.
- Room footprint: 40×22.5 tiles visible in one fixed camera; playable floor is 32×15 tiles.
- Readability: terminal, Mara, seal C-17, and surveillance station each use a distinct silhouette plus a text/icon marker.
- Lights: maximum three PointLight2D nodes and one CanvasModulate. No normal maps, shadows, bloom dependency, or flashing faster than 3 Hz.
- Escalation: action 3 changes status lamps green→amber and removes one crowd loop; action 5 changes lamps amber→red, closes one bulkhead, and labels REPORT REQUIRED.

## Minimum modular tile list
1. steel floor plain
2. steel floor seam horizontal
3. steel floor seam vertical
4. hazard stripe horizontal
5. hazard stripe vertical
6. wall north
7. wall south
8. wall west
9. wall east
10. inner corner
11. outer corner
12. cargo rail horizontal
13. cargo rail vertical
14. sealed bulkhead closed
15. sealed bulkhead open
16. terminal base
17. terminal cyan screen
18. crate small
19. BIO-6 container
20. pipe horizontal
21. pipe vertical
22. pipe elbow
23. vent fan frame A
24. vent fan frame B
25. planter base
26. vine overlay sparse
27. vine overlay dense
28. window frame
29. starfield window
30. status lamp green/amber/red strip

## Sprites and frames
- Player sheet: 16×24 per frame; idle 2 frames and walk 4 frames for each of four directions; 24 frames total.
- Mara sheet: 16×24 per frame; idle 2 frames for four directions plus guarded idle 2 frames facing south; 10 frames total.
- Crowd strip: three 12×20 silhouettes, two-frame walk each; non-interactive and behind glass/rail.
- Surveillance image: one original 320×180 still, monochrome blue-gray, with visible BIO-6 on Lane 2, Mara outside the boundary, and text `23:14:02`.
- Signs sheet: `CARGO C`, `SEAL C-17`, `AUDIT`, `EXIT`, terminal icon, camera icon, warning triangle, leaf/air icon. Critical text remains duplicated in UI.

## Layout review
- Spawn at bottom-left beside SHIFT IN.
- Seal C-17 at upper-left.
- BIO-6 lane crosses center.
- Mara stands center-right with clear 24 px empty silhouette margin.
- Terminal at upper-right.
- Surveillance station at lower-right.
- Greenery grows from two machinery planters and one pipe seam; it never obscures collision or interaction markers.
- Background crowd crosses behind the north observation glass, producing density without interactable ambiguity.

## Founder visual review (1× / 2×)

Founder approved the Cargo visual direction on 2026-08-17 after reviewing the captured 640×360 preview and its integer 2× presentation.

- **Criterion A (industrial + neon + plants + space window): FOUNDER APPROVED.**
- **Criterion B (seal / terminal / Mara / surveillance quickly identifiable): FOUNDER APPROVED.**

This approval covers visual direction and the regenerated Cargo assets. It does not replace the remaining hands-on interaction, lights-off, or accessibility smoke checks.

| Check | 1× | 2× | Notes |
| --- | --- | --- | --- |
| Pixel grid / nearest-neighbor | ☑ | ☑ | approved from captured 1× framebuffer and integer 2× presentation |
| Palette / mood readable | ☑ | ☑ | founder-approved Criterion A |
| Terminal / Mara / seal / surveillance distinct | ☑ | ☑ | founder-approved Criterion B |
| BIO-6 lane + surveillance clue readable | ☐ | ☐ | pending hands-on founder smoke |
| Lights optional (targets readable with lights off) | ☐ | ☐ | pending hands-on founder smoke |
| Greenery does not block interactions | ☐ | ☐ | pending hands-on founder smoke |

### Agent preview (2026-08-16)

Captured `docs/prototype/cargo-visual-upgrade-1x.png` at 640×360 from `res://scenes/cargo_room.tscn` (Godot 4.7.1, Compatibility/GL). 1280×720 was reviewed as integer 2× of that same framebuffer, not a second render. This is **not** founder approval.

- **Criterion A (industrial + neon + plants + space window): PASS.** Metal plating, pipes, hazard stripes, and crates read industrial. Cyan `SEAL C-17`, amber `AUDIT`, red `EXIT`, green status lamps, and the terminal screen supply neon accents. Multiple planter/vine clusters are visible. North glass and the east window band show a framed starfield.
- **Criterion B (four targets in ~3s): PASS.** Seal (labeled `SEAL C-17` + warning triangle + lamps), terminal (labeled `AUDIT` + cyan screen), Mara (distinct humanoid sprite, center-right), and surveillance (dark console + camera icon, lower-right) each have a silhouette and a text or icon marker. Surveillance is the quietest of the four (icon + screen, no word label). This is an agent still-frame judgment, not a timed founder playtest.

## Art authorship note

Placeholder art was authored as **original procedural pixel art** via `tools/generate_prototype_art.py` (Python / Pillow). No AI image generators. No tracing of the founder GPT-Image reference. Provenance: `assets/provenance.csv`.

## Accessibility smoke (pending founder)

Pending founder smoke: keyboard-only (WASD/arrows, E, B, Tab/Enter/Esc), text scale 100/125/150%, reduced lights to 50%, captions for every listed cue. Automated contract covers input actions, caption keys, and clue body text.
