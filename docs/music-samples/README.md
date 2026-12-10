# Music listening samples (T4 step 2, 10/12/2026)

Listening only. **Not game files**: nothing in assets/, scripts/ or content/ changed.
Rebuild: `python3 docs/music-samples/make_samples.py --mp3-dir <folder>` (numpy + ffmpeg, fixed seed).
Same rule as the game's score: made by code, original, no samples, no AI generation, licence clean.
MP3 copies (for phones): `/mnt/project-files/forge/music-samples/` in the project files.

| File | Length | Loudness | One line |
|---|---|---|---|
| `1_intro_cue_en_65s.ogg` | 66.4 s | -18.7 LUFS | Own intro cue on the **English** frame timings (frames start 0, 9.7, 19.6, 31.0, 42.0, 53.2 s; ends 64.9 s with a tape stop). Cassette hiss and wobble. F1 warm chord + the motif E-C-D-A; F2 cold glass bells; F3 two quiet clocks that never agree (1.00 s vs 1.04 s); F4 the game's 52 bpm heartbeat; F5 harmony steps to chapter 2 then 3 colours; F6 home chord, motif whole, tape stops. |
| `2_shift_A_4min.ogg` | 240 s | -17.4 LUFS | Direction A: today's `cargo_music.ogg` (unchanged, decoded read-only) 0:00-1:12, then **ship room tone only** 1:12-3:00 (hum, air, far chiller relay ticks, rare creak, ~17 dB under the music), at 3:00 a short motif sting ("first clue found") and the music returns from mid-loop until 4:00. |
| `3_shift_B_layers_3min.ogg` | 180 s | -20.1 LUFS | Direction B: a new chapter-1 bed in stems. Base pad + drone all through (8 chords x 9 s, voicing inverted on the second cycle); melody built from the intro motif enters ~0:27, a new variant at 1:00 and 2:00; bell arpeggio fades in from 1:00 ("clue found"); heartbeat from 2:00, 52 rising to 60 bpm ("4 of 7 actions spent"); fade out 2:54. |

Checked by measurement only (Claude cannot listen): durations, peak <= 0.52, no clipping, loudness per 5-10 s window, spectrum (less than 0.2 % above 5 kHz, so nothing shrill). Spectrogram shows the B layers entering at the planned times. **Taste is Minh's call.**

Known limits:
- Sample 1 fits English only. In the game each language runs 45-70 s, so the real cue would be built per frame (one segment per frame, cut on the frame change), not as one fixed file.
- Sample 2's room tone is quiet on purpose; on laptop speakers it may be close to silent. Listen once on headphones and once on the laptop.
- Sample 3 also changes the timbre (soft electric-piano and glass instead of pure sines, plus a room reverb), so it tests two things at once.

**Superseded 10/12**: Minh's music-areas brief replaced these samples (System Asus: they were not sent to Minh). The real pieces are in `assets/audio/*_music.ogg` on branch `claude/music-areas`; see the table at the top of `docs/music-options.md`.
