# Music provenance (Minh picked by ear 12/12/2026)

All four are human-made, CC0 1.0 (public domain dedication), from OpenGameArt.org. CC0 needs no credit; the game credits the composers anyway (scripts/ui/credits_panel.gd). Licence line checked on each page 12/12/2026 01:5x: "License(s): CC0". No AI mention on any page. Content ID: no evidence found (Muse M-MU2, 12/12; not a guarantee).

| Game file | Track | Composer | Page | Source file (kept byte-for-byte, outside the repo) | sha256 of source |
|---|---|---|---|---|---|
| cargo_music.ogg (shift 1) | Airy | SRG774 | https://opengameart.org/content/dark-sci-fi-audio-pack | https://opengameart.org/sites/default/files/airy_0.mp3 | 2880297bb0bace79448ea47732aa7db78ea526663ce2791d733e353b6f8adf87 |
| growth_music.ogg (shift 2) | Contemplation | Joth | https://opengameart.org/content/contemplation-0 | https://opengameart.org/sites/default/files/Contemplation.mp3 | 283962d3a975c93613c46cda30c9f0816176ae3e2899f961591a49e2d41b4bf3 |
| holding_music.ogg (shift 3) | Dark Ambient Drone #2 (loop) | Tsorthan Grove | https://opengameart.org/content/dark-ambient-drone-2 | https://opengameart.org/sites/default/files/dark_ambient_drone_2_loop.flac | dbbe8a56f020766dc22e00cfb8ba85913c3602f61a1761db0306e74c69e60002 |
| finale_music.ogg (ending) | I Do Know | Memoraphile (You're Perfect Studio) | https://opengameart.org/content/i-do-know | https://opengameart.org/sites/default/files/I_Do_Know_by_Memoraphile_CC0.ogg | 770304804ba5db3a0defc3e78a2bf5d9da97032cb18155e96973536c50349a09 |

Sources stored byte-for-byte at C:\Users\minhn\dev\music-src\oga-2026-12-12 (Asus). Also there, not used yet: low_breeze_loop.flac (Low Breeze, Tsorthan Grove, CC0, https://opengameart.org/content/low-breeze), Minh undecided (lobby?).

Processing (the only change: loudness matched to the old tracks, format for Godot):
ffmpeg -i <source> -af "loudnorm=I=-17.3:TP=-6:LRA=11" -ar 44100 -ac 2 -c:a libvorbis -q:a 5 <game file>
Measured after: -16.6 / -17.1 / -17.4 / -18.9 LUFS integrated, true peak <= -5.5 dBTP (old tracks -17.2 to -17.4).
