# Music: why it tires on repeat, and three ways to fix it (T4 step 1)

Written 10/12/2026 on branch `claude/music-options` (from `claude/b99-candidate` 3507ca0).
Research and proposal only: **no audio file, script or preset was changed.**
Minh listens to samples before anything is replaced.

## DECISION 10/12: music areas (replaces directions A and B below)

Minh (10/12, via System Asus): "mỗi 1 phần chơi trong game nên có 1 nhạc tương ứng, có nơi yên bình (phòng nhiều cây cối yên bình), có nơi bí ẩn (phòng tối), càng về cuối càng có chút rùng rợn của không gian vũ trụ". Built on branch `claude/music-areas`. Still the game's own generator (`tools/generate_prototype_music.py`): no outside, AI or copyrighted music.

| Part of the game | Track | Mood | Instruments | Shape | Size |
|---|---|---|---|---|---|
| Title screen, language picker | `title_music.ogg` | cosmic, calm (the ship from outside) | wide pad, far glass "stars", the motif on soft piano | 96 s loop | 0.47 MB |
| Intro cutscene (handover tape) | `intro_music.ogg` | the tape: warm, then cold, then two clocks that disagree, the heartbeat, the next decks, home | soft piano motif E-C-D-A, glass, clock ticks, 52 bpm heartbeat, tape hiss and wobble | 6 sections x 16 s; each frame jumps to its own section, so it fits every language (longest frame 14.3 s, de) | 0.79 MB |
| Shift 1, Cargo Bay C | `cargo_music.ogg` | MYSTERY (cold, badly lit) | one melodic voice at a time: A low reed with the motif, B glass on the 52 bpm pulse (soft thumps under it), C a few muted mallet notes | 240 s loop: A 0:00-1:10, rest, B 1:38-2:48, rest, C 3:10-4:08; rests = bay hum, air, chiller relays | 1.95 MB |
| Shift 2, Growth Ring B (plants) | `growth_music.ogg` | PEACEFUL, simple (second pass 10/12: Minh heard two layers clashing) | one soft kalimba over one warm pad, D major chords only, short phrases with long breaths; no flute, no drops, no shadow section | 240 s loop, 3 sections of 64 s + rests (soft air only) | 1.15 MB |
| Shift 3, Holding Row (Block G, dark) | `holding_music.ogg` | MYSTERY turning to COSMIC DREAD | one melodic voice at a time: A low reed with the motif bent down, B bowed glass on the 46 bpm pulse, C the glass motif over a Shepard tone falling forever; the dread is in the beating drone and the clusters, not in a second tune | 240 s loop, 3 sections + rests (deep hum, rumble, far groans of metal) | 1.55 MB |
| Final decision (and the endings after it) | `finale_music.ogg` | COSMIC DREAD, peak | endless falling Shepard tone, 40 bpm heartbeat, chords a tritone apart, the motif in glass as the only tune | 150 s loop, no rests (the one all-music moment) | 0.67 MB |

How it plays:
- A shift's loop is 4 minutes, so a 12-15 minute shift hears each section 3-4 times, apart, instead of one 72 s loop 10-12 times. The rests (room sound only) last at most 45 s by construction (the generator refuses longer: `MAX_REST`), and the loop always comes back to music.
- Every change of piece is a cross-fade (old piece out over 3 s in `MusicTail`, new piece in over 2.5 s); an intro frame change is a 0.4 s cross-fade into that frame's section. The fades run under the pause, like the score.
- The motif E-C-D-A is heard first on the tape, then returns in every piece in that place's instrument (reed in the bay, glass in Holding Row and the finale); among the plants the kalimba plays plain D-major phrases that open with the motif brightened (F#-D-E-A), so the score holds together.
- Web: the demo's `music.pck` carries title + intro + cargo, about 3.2 MB (was 8.66 MB with the ICU copy; 1.05 MB with cargo alone after T5). The full web pack carries all six, about 7.3 MB. Encoded at 32 kHz, Vorbis q1: nothing above ~8 kHz is written, and quiet beds hold up at that rate (Minh's ears decide).
- Hiss guard (10/12): Minh heard harsh hiss in growth ("tiếng rè ... chói tai"). Fixed: growth's fan/trickle noise replaced by air darkened below ~500 Hz; finale's glass an octave lower; pads stop at 4 kHz, glass at 4.5 kHz (intro kept exactly as approved). The generator now refuses any piece but the intro whose encoded file reads above -60 dB with System Asus's command `ffmpeg -i X -af highpass=f=5000,volumedetect -f null -`. Now: title -60.1, cargo -61.4, growth -66.2, holding -66.5, finale -64.7, intro -47.9 (tape hiss, approved).
- One voice guard (10/12, second pass): Minh heard growth as "2 lớp nhạc lồng vào ... chập chập nhau". Every note of a tune is now written into a score with its voice; the generator refuses cargo, growth, holding or finale if two melodic voices are heard at the same moment (pads, drones, the Shepard tone and the pulse thumps are not tunes). All four read 1.
- Known limit: Q to title and a language change reload the whole scene, so the room's piece stops and the title piece fades in (a cut out, a fade in). Not changed: fading before the reload would delay the reload itself.
- Tests: `tests/test_music_areas.gd` (right piece per part, loop lengths, fade and tail, intro sections, quit silences the tail); `tests/test_demo_music_pack_trim.gd` (pack lists, every web preset keeps all six out of index.pck); the generator's own checks (peak, level, spectrum, mono, seam, rests).

---

## Tóm tắt (Vietnamese)

- Cả 4 bản nhạc đang dùng là nhạc do code của game tự tạo (`tools/generate_prototype_music.py`), giấy phép sạch 100%.
- Lý do nghe lâu thì chán: một bản 72 giây lặp y hệt từng mẫu âm thanh, và **cùng một bản** phủ màn hình tiêu đề, cutscene 65 giây, phần mở đầu và cả ca một. Tới lúc chơi, người chơi đã nghe gần hết một vòng; hết ca một là nghe khoảng 10 lần.
- Đề xuất: làm **hướng A** trước (nhạc riêng cho cutscene + khoảng lặng có chủ ý trong ca, miễn phí, gần như không tăng dung lượng web), rồi **hướng B** (nhạc nhiều lớp và nhiều biến thể, vẫn tự tạo bằng code). **Hướng C** (thuê nhạc sĩ hoặc nhạc AI có giấy phép) chỉ dùng nếu Minh nghe mẫu A+B mà vẫn thấy chính âm sắc là vấn đề.

## 1. What is in the game now (verified 10/12 from the repo)

| File | Length | Bitrate | Size | md5 (= docs/store/music-md5.txt) | Where it plays |
|---|---|---|---|---|---|
| cargo_music.ogg | 72.0 s loop | ~112 kbps, 44.1 kHz stereo | 0.96 MB | dd2b4790e963bc12d931729bd5450d25 | Chapter 1 (`content/chapter_1.json` music_audio). Chapter 1 loads at boot, so it also plays under the **title, intro cutscene and opening** |
| growth_music.ogg | 72.0 s loop | ~116 kbps | 1.00 MB | f479755066714f456ee0629938d7a406 | Chapter 2 |
| holding_music.ogg | 72.0 s loop | ~114 kbps | 0.98 MB | f630d0ca34a2a6e0fbe8bad735ad0659 | Chapter 3 |
| finale_music.ogg | 48.0 s loop | ~112 kbps | 0.64 MB | 88cba27b16c088c71cbef4f98fe86d68 | Final decision screen |
| tension_low.ogg / tension_high.ogg | 45 s each | ~115 kbps | 0.61 / 0.62 MB | feaa2f5d… / a37b04f6… | **Not played since 21/10** (founder: background noise). Excluded from exports. |

- Source and licence (`assets/provenance.csv`): all original, made by `tools/generate_prototype_music.py` (numpy sine voices, fixed seed 20260910, ffmpeg/libvorbis). "Original work owned by project". The credits line says music is "made by this game's own scripts". The provenance rows still say **"founder listening review pending"**: Minh's word on 10/12 is the first real listening verdict.
- Web: the 4 tracks ship in `music.pck`, fetched after the title (`scripts/app/music_pack.gd`, preset "Web Demo Music"). The 4 oggs are only **3.6 MB**; SESSION-LOG (cont. ~150, 11/11) says the pack is bigger because Godot's exporter adds the ICU text data again (6.5 MB gzip then). **Measured on build 98 (System Asus, 10/12): music.pck 8.66 MB = ICU 4.80 MB + growth 1.07 + holding 1.05 + cargo 1.03 + finale 0.69.** So 55 % of the pack is not music; another thread is trimming it.
- Windows: music is inside the exe's pack.

## 2. Why it tires on repeat (from the generator code)

1. **Short, frozen loop.** Each chapter bed is 72 s, rendered once with a fixed seed, so every loop is the same down to the sample. Shift one is roughly 12-15 min (CONTEXT.md: 3 chapters ~35-45 min, my estimate per chapter), i.e. **~10-12 identical passes**.
2. **One track covers everything in chapter 1.** Title + intro (65 s in English, up to ~70 s in de/fr) + opening + the whole shift all hear `cargo_music`. By the first step the player has already heard almost a full loop; the intro, which Minh liked, spends the music's one "first listen".
3. **Few events, all recognisable.** Per loop: 4 chords of 18 s each, ~9 single "plink" notes (one every ~7.5 s, positions fixed), a constant 52 bpm sub heartbeat, a drone. The plinks are the only melody, so after 2-3 loops the ear predicts them. The heartbeat never changes tempo, so it becomes a metronome.
4. **Nothing reacts to the game.** Finding a clue, a COMMIT, the action budget running low: the music stays the same (the tension beds that used to react were switched off on 21/10 because they sounded like noise).
5. **No rest.** It never stops, so it cannot come back. Players stop hearing it, then notice it as "the same thing again".
6. **Same timbre in all 4 pieces** (sine partials, pentatonic plinks). Safe on purpose (the generator note says: "its job is to be missable"), but it means chapter 2 and 3 feel like more of the same. This one may not be fixable by code alone; Minh's ears decide (see direction C).

## 3. What games in the same space do (sources read 10/12)

None of these is a 2D no-combat night-shift mystery exactly; they are the closest well-documented cases of quiet, story-first games solving this problem.

- **Firewatch** (narrative walking mystery): music is not a loop under everything. Composer Chris Remo: some tracks are "directly scored to specific conversational moments", chosen by "a system that actually evaluates game state as you progress", and "The same piece of music never plays twice in Firewatch." Between those moments, ambience that "rarely calls attention to itself." Source: [Designing Sound interview, 2017](https://designingsound.org/2017/07/19/firewatch-solitude-and-companionship-through-minimalism-an-interview-with-chris-remo/).
- **Minecraft** (calm, long sessions): in-game tracks play "10 to 20 minutes after any currently playing tracks are finished"; menu music starts after 1-30 s. C418 "intended to make the music as unintrusive to the player as possible". Sources: [Minecraft Wiki, Music](https://minecraft.fandom.com/wiki/Music), [Wikipedia, Music of Minecraft](https://en.wikipedia.org/wiki/Music_of_Minecraft). This is the reference for **deliberate silence**.
- **Mini Metro** (quiet puzzle, music made by code like ours): notes are "trigged in real-time"; "Each subway line has a rhythm and a note tied to it", and changing a line "replaces the oldest note in the harmonic structure"; paused, "the music is at its most ambient." Source: [Designing Sound interview with Disasterpeace, 2016](https://designingsound.org/2016/02/18/the-programmed-music-of-mini-metro-interview-with-rich-vreeland-disasterpeace). This is the reference for **music that follows play** and is never the same twice.
- **Engine support:** Godot 4.3 added "AudioStreamInteractive, AudioStreamPlaylist, and AudioStreamSynchronized" to "create complex, layered music and transitions" ([Godot 4.3 release notes](https://godotengine.org/releases/4.3/)). We are on 4.7.1, so layers (Synchronized), shuffled variants (Playlist) and state changes (Interactive) need no plugin.

## 4. Three directions

### A. Own cue for the intro + deliberate silence in the shift (recommended first)

- **What:** (1) the intro gets its own short piece that fits "HANDOVER TAPE, NIGHT AUDIT": tape hiss, a low hum and a few notes that land on the six frames, ending when the tape ends. Title keeps a short, quiet theme of its own. (2) In the shift, `cargo_music` plays for one pass, then **2-4 min of ship room-tone only** (hum, distant chillers: the intro already talks about them), then comes back. Music also returns on a beat that matters (first clue, last COMMIT) instead of on a timer. Same pattern in chapters 2-3.
- **Why it fits Minh's verdict:** the first listen is kept for the intro he approved; the shift track is heard ~3-4 times per shift instead of ~10-12, and each return is noticed.
- **Cost:** USD 0. Our own generator + ~1-2 cloud sessions (code + tests) + Minh's listening. No new words for translators.
- **Licence risk:** none. Still "made by this game's own scripts"; provenance rows added the same way.
- **Web size:** intro cue ~70 s + title ~30 s + room-tone ~30 s loop ≈ **+1.0-1.4 MB** at today's ~112 kbps, or ~+0.7 MB at 80 kbps (quiet ambient survives a lower bitrate; Minh's ears decide). Room-tone could also be synthesized at run time (0 MB).
- **Risk:** silence can feel like a bug if it starts abruptly: needs fades and a test that music always comes back. Timbre stays sine-based.

### B. Layers and variants that follow the shift (recommended second)

- **What:** the generator renders each chapter bed as **2-3 stems** (base pad+drone; a "plink" melody layer; a low pulse layer) and **3-4 variants** per stem with different seeds and note orders. `AudioStreamSynchronized` keeps stems in time; `AudioStreamPlaylist` shuffles variants; layers fade in with progress (clues found, actions spent). In effect a 5-10 min piece made from ~3 min of audio, the Mini Metro idea in a quiet key.
- **Cost:** USD 0. Larger job: ~2-4 sessions (generator, a music state test like `tests/test_music_state.gd`, audio_metrics checks for every stem and seam) + listening rounds.
- **Licence risk:** none (same generator).
- **Web size:** about 3 min of audio per chapter at 80 kbps ≈ 1.8 MB/chapter; demo (chapter 1 + finale) ≈ **+1.5-2.5 MB** over today. Fixing the duplicated ICU data in music.pck (~5 MB, item above) would more than pay for it; that is a separate export task.
- **Risk:** stems that clash, a layer change that sounds like a glitch, more to test. Still the same sine timbre.

### C. Outside music: a composer, licensed AI, or a free library (only if A+B samples still sound "cheap")

| Route | Cost (checked 10/12) | Licence facts (quoted) | Risk |
|---|---|---|---|
| Human composer | GameSoundCon 2025 survey: for indie games "the most common rate was $400" per finished minute (average $618). 5 min of score ≈ **USD 2,000** ([survey](https://www.gamesoundcon.com/post/gamesoundcon-game-audio-industry-survey-2025)) | Contract sets ownership/licence; ask for a buy-out or a perpetual game licence + stems | Price vs the "≥4 strangers" gate; turnaround weeks |
| ElevenLabs Music | Paid self-serve plan (Starter: 30 download-minutes) | Self-serve allows commercial use "except film, TV, radio, and Studio Games"; a Studio Game "does not include an Indie Game" (< USD 500,000 revenue). 60 days to upgrade if the game outgrows it ([Music Terms, 9 Oct 2026](https://elevenlabs.io/eleven-music-model-specific-terms)) | AI output: copyright may not hold; store AI disclosure (I believe Steam asks for it); breaks the "made by this game's own scripts" line |
| Suno Pro/Premier | Paid plan only | Paid: "commercial use rights", Suno "assigns to you" its rights; but "no representation or warranty… that any copyright will vest" and "Output may not be unique across users"; free plan is non-commercial ([Suno help](https://help.suno.com/en/articles/13614785), [Terms](https://suno.com/terms)) | Someone else can hold the same-sounding track; free-plan output can never be used |
| Pixabay / CC0 libraries | Free | Pixabay: free, modify, no attribution, but "cannot sell or distribute Content… on a Standalone basis" ([licence summary](https://pixabay.com/service/license/)) | Not exclusive; claims on trailers reported by third parties (not verified here) |

- **Rule kept:** no copyrighted music, nothing from a free plan, keep the receipt/licence page with the date in `assets/provenance.csv`.
- **Web size:** same as A/B per minute; a composer can deliver short stems to keep it small.
- My view: C changes the project's own "procedural, no AI" asset rule and the credits line, so it is Minh's call, not a default.

## 5. Next step: listening samples (step 2, approved 10/12, done: see docs/music-samples/README.md)

Render 3 short listening samples in the cloud, without touching the game files: (1) intro cue over the 65 s intro timing, (2) 4 min of the shift as A would play it (music, room-tone gap, music back), (3) one B variant set. Minh listens on headphones and laptop speakers, picks, and only then files are replaced and the music tests updated.

## Not checked

- Real playtime of shift one (estimate 12-15 min from CONTEXT.md, not timed).
- Whether ElevenLabs/Suno terms change again; re-read on the day of any purchase.

## When samples become real files (note 10/12)

The pck-trim branch (`claude/web-demo-pck-trim` @ f1be01f) makes the Web Demo music list accept **only cargo**. Any new track (intro cue, room tone, stems) must be added to that demo list as well, or the music pack is dropped.
