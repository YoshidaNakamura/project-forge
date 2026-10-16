# Gemini briefs — the one batched session

The studio review (2026-09-24) kept Gemini out of the pixel-art pass: the
founder has no time, and everything that pass needed could be done in code
from the stored masters. What code cannot do - give the rooms real 3/4 depth,
re-roll the paint without baked light, repaint the key art from the new look -
waits for ONE session in the founder's browser (free Gemini, his account),
about fifteen minutes. The prompts are ready here so it takes minutes.

Rules that do not change: AI is allowed only for room backdrops, dialogue
portraits and the key art/cover, and every use is disclosed on the store page
and recorded in assets/provenance.csv. Sprites, UI, icons and level design
stay procedural. No paid services.

## Before the session (Claude)

1. Render fresh layout plates of all three rooms from the tile layers (the
   plate captures in tools/capture_screenshots.gd, HUD off) at 1280x720.
2. For brief A only: re-author the tile atlas with 3/4 front faces (tops
   11 px, faces 5 px, per the review) and a 2-3-tile north wall, rebuild the
   rooms with the new rows, re-run test_room_reachability, the walk audit and
   RUN_CERT, THEN render the plates. The layout change is the risky part and
   must be green before any paint is made for it.
3. Put the plates, and the current key art, in a folder the founder can drag
   from.

## A. The rooms in 3/4 view (after the atlas change)

Upload the room's new layout plate, then:

> Repaint this top-down game room as detailed pixel art in an orthographic
> 3/4 top-down view: every object shows its top and its front face, walls
> show their height. Keep every object exactly on its grid cell - same
> positions, same sizes, same layout; do not add, move or remove anything.
> Night-shift industrial spaceship interior, dense and worn. Flat, evenly lit
> albedo: no light sources rendered, no glow, no bloom, no fog, no vignette,
> no colour grading; every object's colour uniform across the room. 16:9.

## B. Flat-lit re-rolls of the current rooms (no layout change)

If A is not done, re-roll the existing layout plates without baked light, so
the de-light pass in build_backdrops.py has nothing to undo:

> Repaint this top-down game room as detailed pixel art. Keep every object
> exactly on its grid cell - same positions, same sizes, same layout; do not
> add, move or remove anything. Flat, evenly lit albedo: no light sources
> rendered, no glow, no bloom, no fog, no vignette, no colour grading; keep
> every object's colour uniform across the room. 16:9.

## C. The key art, from the new look

Upload an establishing capture of the cargo bay taken after the room passes
(build/golden/<label>/12_room_cargo_whole.png, HUD off), then:

> A cinematic pixel-art key art for a quiet detective game set on the night
> shift of an ark ship: a lone auditor in a dark jacket with amber reflective
> bands stands in a vast cargo hall of crates and conveyor belts, one warm
> doorway far off, near-black ambient, warm lamp pools, a few cyan screens.
> Match the pixel style, palette and 3/4 view of this reference capture.
> Leave the top third calm for a title. No text, no logos. 16:9.

**Used 2026-10-02** (founder: "cover AI vô tư"), Nano Banana 2 in the
founder's Gemini, chat "Pixel Art Ark Ship Cover", aspect 4:3, with two
uploads - build/golden/r3b/key_cargo.png and 12_room_cargo_whole.png. The
first send failed ("something went wrong"); the second, "Please try again
and generate the image: the 4:3 pixel-art cover key art described above,
matching the two reference captures I attached", returned the 1200x896
master now at art_masters/cover_master.png (downloaded 2026-10-16 on the
founder's word). The prompt as sent:

> Cover key art for a quiet pixel-art detective game set on the night shift
> of an ark ship, in exactly the pixel style, palette, lighting and 3/4
> top-down view of the two attached reference captures (they are frames
> from the game itself). Composition, 4:3: a lone night-shift auditor - dark
> navy work jacket with amber reflective bands, short dark hair, a clipboard
> under one arm and a small torch - stands in the foreground, three-quarter
> back view turned slightly toward us, filling the lower two thirds of the
> frame. Behind them the vast cargo hall from the references: a sealed
> conveyor lane with amber-and-black hazard stripes and a cyan SEAL lamp, a
> row of white BIO-6 containers, a far warm doorway, near-black ambient with
> warm lamp pools and a few cyan screens. Mood: quiet, bureaucratic,
> suspicious. Keep the top third calm and dark for a title. Crisp pixel art
> with visible square pixels, no anti-aliasing blur, no text, no letters, no
> logos.

tools/build_cover_ai.py redraws it on a 315x250 grid at 2x and sets the
game's own wordmark over it.

## After the session (Claude)

- Save each output to art_masters/ under its existing name (keep the old
  master in git history), run tools/build_backdrops.py (its assertions check
  the colour count and the grid), tools/build_title_art.py and
  tools/build_cover_ai.py, and the golden captures.
- Add or update the provenance rows; keep the store page's AI disclosure.
- If a repaint wanders off the grid (an object moved), reject it and re-roll:
  collision comes from the tile layers, not the paint.
