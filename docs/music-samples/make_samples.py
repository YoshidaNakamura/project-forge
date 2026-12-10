#!/usr/bin/env python3
"""Listening samples for docs/music-options.md (T4 step 2). NOT game files.

Renders three pieces into docs/music-samples/ (ogg) and, if given, a second
folder (mp3 for phones). Nothing under assets/, scripts/ or content/ is
written; assets/audio/cargo_music.ogg is only READ (decoded) for sample 2.

  1. intro_cue_en_65s     own cue for the intro cutscene, cut to the English
                          frame timings of scripts/ui/intro_cutscene.gd
  2. shift_A_4min         direction A: today's cargo_music, then ship room
                          tone only, then the music comes back on an event
  3. shift_B_layers_3min  direction B: a new chapter-1 bed in stems + variants,
                          layers entering as the shift moves on

Same rule as the game's own score: procedural, original, numpy + ffmpeg,
no samples, no AI generation. Fixed seed, so it renders the same every time.

Run:  python3 docs/music-samples/make_samples.py [--mp3-dir DIR]
"""

from __future__ import annotations

import argparse
import math
import subprocess
import wave
from pathlib import Path

import numpy as np

SR = 44100
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
RNG = np.random.default_rng(20261210)

# English frame starts and lengths, from intro_cutscene.gd's own rule:
# max(5, 0.36 + chars/15 + 1.0 + 0.3) per frame. Total 64.9 s.
INTRO_FRAMES = [9.73, 9.86, 11.39, 11.06, 11.13, 11.73]

# The cue's motif, A aeolian: E C D A. Reused by sample 3 so the intro and
# the shift share one identity.
MOTIF = [64, 60, 62, 57]


# ---------------------------------------------------------------------------
# Small synth kit (numpy only)
# ---------------------------------------------------------------------------

def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def secs(n: float) -> int:
    return int(round(n * SR))


def buf(seconds: float) -> np.ndarray:
    return np.zeros((secs(seconds), 2), dtype=np.float64)


def place(out: np.ndarray, at: float, seg: np.ndarray, gain: float = 1.0, pan: float = 0.5) -> None:
    start = secs(at)
    if start >= out.shape[0]:
        return
    if seg.ndim == 1:
        seg = np.stack([seg * math.cos(pan * math.pi / 2) * 1.414,
                        seg * math.sin(pan * math.pi / 2) * 1.414], axis=1) * 0.707
    end = min(out.shape[0], start + seg.shape[0])
    out[start:end] += seg[: end - start] * gain


def env_ar(n: int, attack: float, release: float) -> np.ndarray:
    e = np.ones(n)
    a = min(n, max(1, secs(attack)))
    r = min(n - a, max(1, secs(release)))
    e[:a] = np.sin(np.linspace(0, math.pi / 2, a)) ** 2
    if r > 0:
        e[-r:] = np.cos(np.linspace(0, math.pi / 2, r)) ** 2
    return e


def shape(x: np.ndarray, gain_fn) -> np.ndarray:
    """Filter a mono or stereo signal in the frequency domain."""
    if x.ndim == 2:
        return np.stack([shape(x[:, 0], gain_fn), shape(x[:, 1], gain_fn)], axis=1)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(x.shape[0], 1.0 / SR)
    return np.fft.irfft(spec * gain_fn(f), n=x.shape[0])


def lowpass(fc: float, order: float = 2.0):
    return lambda f: 1.0 / np.sqrt(1.0 + (f / fc) ** (2 * order))


def bandpass(lo: float, hi: float):
    return lambda f: (1.0 / np.sqrt(1.0 + (lo / np.maximum(f, 1e-3)) ** 4)) / np.sqrt(1.0 + (f / hi) ** 4)


def ep_note(midi: float, length: float, bright: float = 1.6, decay: float = 2.2) -> np.ndarray:
    """Soft electric-piano tone: FM with a decaying index. Warmer than a sine,
    never harsh (index falls fast)."""
    n = secs(length)
    t = np.arange(n) / SR
    f = hz(midi)
    index = bright * np.exp(-t * 3.0)
    tone = np.sin(2 * math.pi * f * t + index * np.sin(2 * math.pi * f * t))
    tone += 0.18 * np.sin(2 * math.pi * f * 2.0 * t) * np.exp(-t * 4.0)
    amp = np.exp(-t / decay) * (1 - np.exp(-t * 300))
    return tone * amp * env_ar(n, 0.003, 0.25)


def bell_note(midi: float, length: float) -> np.ndarray:
    """Glassy, cold: inharmonic partials, long ring."""
    n = secs(length)
    t = np.arange(n) / SR
    f = hz(midi)
    out = np.zeros(n)
    for ratio, w, d in ((1.0, 1.0, 2.8), (2.76, 0.35, 1.2), (5.4, 0.12, 0.6), (2.0, 0.2, 2.0)):
        out += w * np.sin(2 * math.pi * f * ratio * t) * np.exp(-t / d)
    return out * (1 - np.exp(-t * 500)) * env_ar(n, 0.001, 0.3)


def pad_chord(midis: list[float], length: float, attack: float = 2.5, release: float = 3.0,
              detune: float = 7.0, partials: int = 7, fc: float = 1400.0) -> np.ndarray:
    """Detuned soft-saw pad, darkened. Stereo: each side its own detune."""
    n = secs(length)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for m in midis:
        for side in (0, 1):
            for spread in (-1.0, 0.0, 1.0):
                cents = spread * detune + RNG.uniform(-2, 2)
                f = hz(m) * 2 ** (cents / 1200)
                ph = RNG.uniform(0, 2 * math.pi)
                for k in range(1, partials + 1):
                    if f * k > 6000:
                        break
                    out[:, side] += np.sin(2 * math.pi * f * k * t + ph * k) / (k ** 1.6)
    out = shape(out, lowpass(fc, 1.5))
    out *= env_ar(n, attack, release)[:, None]
    return out / (len(midis) * 5)


def thump(freq: float = 55.0) -> np.ndarray:
    n = secs(0.5)
    t = np.arange(n) / SR
    pitch = freq * (1 + 0.6 * np.exp(-t * 30))
    phase = 2 * math.pi * np.cumsum(pitch) / SR
    body = np.sin(phase) * np.exp(-t * 8) * (1 - np.exp(-t * 400))
    # A little 2nd/3rd harmonic so laptop speakers hear it.
    body += 0.35 * np.sin(2 * phase) * np.exp(-t * 12) + 0.15 * np.sin(3 * phase) * np.exp(-t * 16)
    return body


def tick(bright: float = 3000.0, length: float = 0.04) -> np.ndarray:
    n = secs(length)
    x = RNG.normal(0, 1, n) * np.exp(-np.arange(n) / SR * 160)
    return shape(x, bandpass(bright * 0.5, bright * 1.6))


def noise(seconds: float, colour=None) -> np.ndarray:
    x = RNG.normal(0, 1, (secs(seconds), 2))
    return shape(x, colour) if colour else x


def reverb(x: np.ndarray, seconds: float = 3.2, decay: float = 0.85, wet: float = 0.35,
           fc: float = 3500.0) -> np.ndarray:
    """Convolution with a synthetic dark room: one decorrelated IR per side."""
    n_ir = secs(seconds)
    t = np.arange(n_ir) / SR
    out = x * (1 - wet)
    size = 1 << int(math.ceil(math.log2(x.shape[0] + n_ir)))
    for side in (0, 1):
        ir = RNG.normal(0, 1, n_ir) * np.exp(-t / (decay / 3.0)) * (1 - np.exp(-t * 200))
        ir = shape(ir, lowpass(fc, 1.0))
        ir /= np.sqrt(np.sum(ir ** 2))
        y = np.fft.irfft(np.fft.rfft(x[:, side], size) * np.fft.rfft(ir, size), size)
        out[:, side] += wet * y[: x.shape[0]]
    return out


def tape(x: np.ndarray, wow: float = 0.0012, hiss_db: float = -44.0) -> np.ndarray:
    """Cassette colour: slow pitch wobble, soft saturation, gentle top cut, hiss."""
    n = x.shape[0]
    t = np.arange(n) / SR
    drift = wow * np.sin(2 * math.pi * 0.55 * t) + wow * 0.4 * np.sin(2 * math.pi * 1.3 * t + 1.0)
    src = np.clip((t + drift) * SR, 0, n - 1)
    idx = np.arange(n)
    y = np.stack([np.interp(src, idx, x[:, 0]), np.interp(src, idx, x[:, 1])], axis=1)
    y = np.tanh(y * 1.4) / 1.4
    y = shape(y, lowpass(7000, 1.0))
    hiss = noise(n / SR, bandpass(1500, 9000))
    hiss *= 10 ** (hiss_db / 20) / (np.sqrt(np.mean(hiss ** 2)) + 1e-12)
    return y + hiss


def rms_db(x: np.ndarray) -> float:
    return 20 * math.log10(max(1e-12, float(np.sqrt(np.mean(x ** 2)))))


def to_level(x: np.ndarray, target_db: float, peak_max: float = 0.7) -> np.ndarray:
    y = x * 10 ** ((target_db - rms_db(x)) / 20)
    peak = float(np.max(np.abs(y)))
    if peak > peak_max:
        y *= peak_max / peak
    return y


def fade(x: np.ndarray, at: float, length: float, out_: bool = True) -> None:
    """In-place fade: out from `at` over `length` (then silence) or in up to `at`."""
    s, n = secs(at), secs(length)
    ramp = np.cos(np.linspace(0, math.pi / 2, n)) ** 2
    if out_:
        e = min(x.shape[0], s + n)
        x[s:e] *= ramp[: e - s, None]
        x[e:] = 0
    else:
        b = max(0, s - n)
        x[b:s] *= ramp[::-1][-(s - b):, None]
        x[:b] = 0


# ---------------------------------------------------------------------------
# Ship room tone (direction A's "silence"; also under sample 3)
# ---------------------------------------------------------------------------

def room_tone(seconds: float) -> np.ndarray:
    """Hum with a mid harmonic a laptop can play, slow air, and the chillers
    the intro mentions: irregular soft ticks, far away."""
    n = secs(seconds)
    t = np.arange(n) / SR
    hum = np.zeros(n)
    for k, w in ((1, 1.0), (2, 0.5), (3, 0.35), (5, 0.18), (7, 0.1)):
        hum += w * np.sin(2 * math.pi * 49.5 * k * t + k)
    hum *= 0.8 + 0.2 * np.sin(2 * math.pi * t / 23.0)
    air = noise(seconds, bandpass(120, 900))[:, 0] * (0.7 + 0.3 * np.sin(2 * math.pi * t / 17.0 + 2))
    bed = np.stack([hum * 0.5 + air * 0.9, hum * 0.5 + np.roll(air, secs(0.37)) * 0.9], axis=1)
    bed = to_level(bed, -37.0)
    ticks = np.zeros((n, 2))
    at = RNG.uniform(0.5, 2.0)
    while at < seconds - 0.1:
        place(ticks, at, tick(RNG.uniform(1800, 3200)), RNG.uniform(0.02, 0.05), RNG.uniform(0.2, 0.8))
        if RNG.random() < 0.3:          # a pair, like a relay clicking back
            at += RNG.uniform(0.12, 0.2)
            place(ticks, at, tick(2500), 0.025, RNG.uniform(0.3, 0.7))
        at += RNG.uniform(1.5, 6.0)
    creaks = np.zeros((n, 2))
    at = RNG.uniform(8, 20)
    while at < seconds - 2:
        c = noise(1.6, bandpass(180, 420))[:, 0] * env_ar(secs(1.6), 0.5, 1.0)
        place(creaks, at, c, 0.012, RNG.uniform(0.2, 0.8))
        at += RNG.uniform(20, 45)
    return bed + reverb(ticks + creaks, 2.5, 1.2, 0.6)


# ---------------------------------------------------------------------------
# Sample 1: the intro cue, on the English frame timings
# ---------------------------------------------------------------------------

def intro_cue() -> np.ndarray:
    starts = np.concatenate([[0.0], np.cumsum(INTRO_FRAMES)[:-1]])
    total = float(sum(INTRO_FRAMES)) + 1.5
    music = buf(total)
    fx = buf(total)

    # Tape start: click, motor settles.
    place(fx, 0.0, tick(1200, 0.06), 0.25)

    # F1 "ark", shared bunks: warm and low, the motif once, slowly.
    f = starts[0]
    place(music, f + 0.3, pad_chord([45, 52, 57, 60], INTRO_FRAMES[0] + 2.5, 3.0, 2.5, fc=1100))
    for i, m in enumerate(MOTIF):
        place(music, f + 2.4 + i * 1.6, ep_note(m, 3.5, 1.2), 0.36, 0.45 + 0.05 * i)

    # F2 "bay", four degrees: colder voicing, glass bells high and sparse.
    f = starts[1]
    place(music, f, pad_chord([41, 48, 55, 60, 64], INTRO_FRAMES[1] + 2.5, 1.5, 2.5, fc=1800))
    for i, (dt, m) in enumerate(((1.2, 76), (3.4, 72), (5.0, 74), (7.4, 69))):
        place(music, f + dt, bell_note(m, 4.0), 0.16, 0.3 + 0.13 * i)

    # F3 "camera", clock vs log a minute apart: two quiet clocks that never
    # agree (1.00 s and 1.04 s), over an unresolved chord.
    f = starts[2]
    place(music, f, pad_chord([43, 50, 53, 58], INTRO_FRAMES[2] + 2.5, 1.2, 2.5, detune=12, fc=1200))
    tt = f + 0.4
    while tt < f + INTRO_FRAMES[2] - 0.5:
        place(fx, tt, tick(3200), 0.06, 0.3)
        tt += 1.0
    tt = f + 0.9
    while tt < f + INTRO_FRAMES[2] - 0.5:
        place(fx, tt, tick(2300), 0.05, 0.7)
        tt += 1.04

    # F4 "time", every COMMIT costs: the game's own 52 bpm heartbeat, first
    # heard here, under a held chord.
    f = starts[3]
    place(music, f, pad_chord([45, 52, 55, 60], INTRO_FRAMES[3] + 2.5, 1.0, 2.5, fc=1000))
    beat = 60.0 / 52.0
    tt = f + 0.5
    k = 0
    while tt < f + INTRO_FRAMES[3] - 0.3:
        place(music, tt, thump(55.0), 0.30 + 0.02 * k)
        tt += beat
        k += 1
    place(music, f + 5.5, ep_note(64, 3.0), 0.26, 0.6)
    place(music, f + 7.8, ep_note(62, 3.0), 0.24, 0.4)

    # F5 "decks", rotation to Ring B then G: the harmony moves to the colours
    # of chapters 2 (D dorian) and 3 (B aeolian), a step each half.
    f = starts[4]
    half = INTRO_FRAMES[4] / 2
    place(music, f, pad_chord([50, 57, 62, 66], half + 2.0, 1.0, 2.0, fc=1600))
    place(music, f + half, pad_chord([47, 54, 59, 62], half + 2.5, 1.5, 2.5, fc=1200))
    place(music, f + 1.0, ep_note(69, 2.5), 0.15, 0.35)
    place(music, f + 2.6, ep_note(71, 2.5), 0.13, 0.65)
    place(music, f + half + 1.0, bell_note(71, 4.0), 0.08, 0.5)
    place(music, f + half + 3.5, bell_note(66, 4.0), 0.07, 0.4)

    # F6 "report", log only what you can prove: home chord, the motif whole
    # and a step faster, then the tape stops.
    f = starts[5]
    place(music, f, pad_chord([45, 52, 57, 59, 64], INTRO_FRAMES[5] + 1.5, 1.5, 3.0, fc=1500))
    for i, m in enumerate(MOTIF + [57, 64]):
        place(music, f + 1.0 + i * 1.25, ep_note(m, 3.5, 1.4), 0.38, 0.42 + 0.04 * i)

    mix = reverb(music, 3.5, 1.6, 0.42) + reverb(fx, 1.5, 0.6, 0.3)
    mix = tape(mix, 0.0012, -46.0)
    mix = to_level(mix, -21.0)

    # Tape stop on the last frame's cut: pitch falls to zero over 0.7 s.
    end = float(sum(INTRO_FRAMES))
    s = secs(end - 0.7)
    seg = mix[s:].copy()
    n = seg.shape[0]
    speed = np.clip(1 - np.arange(n) / secs(0.7), 0, 1) ** 1.5
    pos = np.cumsum(speed)
    idx = np.arange(n)
    for side in (0, 1):
        mix[s:, side] = np.interp(np.clip(pos, 0, n - 1), idx, seg[:, side]) * (speed > 0.02)
    place(mix, end + 0.05, tick(900, 0.08), 0.12)
    return mix


# ---------------------------------------------------------------------------
# Sample 2: direction A, four minutes of shift one
# ---------------------------------------------------------------------------

def decode(path: Path) -> np.ndarray:
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def shift_a() -> np.ndarray:
    total = 240.0
    cargo = decode(ROOT / "assets" / "audio" / "cargo_music.ogg")   # read only
    out = room_tone(total)
    # 0:00-1:12 one pass of today's track, fading under the room by 1:16.
    first = cargo.copy()
    fade(first, 68.0, 4.0)
    place(out, 0.0, first)
    # 3:00 an event (first clue found): a short motif sting, then the music
    # comes back from a different point of the loop so it is not the same
    # opening again, and leaves at 4:00.
    sting = buf(5.0)
    for i, m in enumerate(MOTIF[:3]):
        place(sting, 0.1 + i * 0.45, ep_note(m + 12, 2.5, 1.0), 0.2, 0.4 + 0.1 * i)
    place(out, 180.0, reverb(sting, 2.5, 1.2, 0.4))
    again = np.concatenate([cargo[secs(36.0):], cargo[: secs(36.0)]])[: secs(59.0)].copy()
    fade(again, 4.0, 4.0, out_=False)
    fade(again, 55.0, 4.0)
    place(out, 181.0, again)
    return out


# ---------------------------------------------------------------------------
# Sample 3: direction B, stems + variants
# ---------------------------------------------------------------------------

PROG = [[45, 52, 57, 60], [41, 48, 53, 57], [43, 50, 55, 59], [40, 47, 52, 55],
        [45, 52, 57, 60], [38, 45, 50, 57], [41, 48, 53, 60], [40, 47, 52, 56]]
CHORD = 9.0


def phrase(variant: int, chord_index: int) -> list[tuple[float, int]]:
    """A melody phrase over one 9 s chord, built from the motif. Each variant
    has its own seed and its own transformations; half the bars rest."""
    r = np.random.default_rng(1000 * variant + chord_index)
    if (chord_index + variant) % 3 == 0:      # every third bar rests
        return []
    base = list(MOTIF)
    pick = r.integers(0, 4)
    if pick == 1:
        base = base[::-1]
    elif pick == 2:
        base = [base[0], base[2], base[1]]
    elif pick == 3:
        base = [m + (2 if i % 2 else 0) for i, m in enumerate(base)]
    shift = [0, 12, 0, -12][variant % 4] if variant else 0
    gaps = r.choice([0.9, 1.2, 1.6, 2.2], size=len(base))
    t = float(r.uniform(0.5, 2.0))
    out = []
    for m, g in zip(base, gaps):
        out.append((t, m + shift if 52 <= m + shift <= 79 else m))
        t += float(g)
    return out


def shift_b() -> np.ndarray:
    total = 180.0
    base = buf(total)
    melody = buf(total)
    arp = buf(total)
    pulse = buf(total)

    # Stem 1, base: pad + drone, chord voicings drift between cycles.
    k = 0
    t = 0.0
    while t < total:
        chord = list(PROG[k % len(PROG)])
        if (k // len(PROG)) % 2 == 1:
            chord = chord[1:] + [chord[0] + 12]          # second cycle: inversion
        place(base, t, pad_chord(chord, CHORD + 3.0, 2.5, 3.0, fc=1300), 1.0)
        t += CHORD
        k += 1
    tt = np.arange(secs(total)) / SR
    drone = np.sin(2 * math.pi * hz(33) * tt) + 0.5 * np.sin(2 * math.pi * hz(45) * tt) \
        + 0.25 * np.sin(2 * math.pi * hz(57) * tt)
    base += np.stack([drone, drone], axis=1) * 0.05

    # Stem 2, melody: variant 1 for 0:20-1:00, 2 for 1:00-2:00, 3 for 2:00-.
    for k in range(int(total // CHORD)):
        start = k * CHORD
        if start < 18.0:
            continue
        variant = 1 if start < 60 else (2 if start < 120 else 3)
        for dt, m in phrase(variant, k):
            place(melody, start + dt, ep_note(m, 3.5, 1.3), 0.3, float(RNG.uniform(0.3, 0.7)))

    # Stem 3, from 1:00 ("first clue found"): slow bell arpeggio on the chord.
    for k in range(int(60 // CHORD), int(total // CHORD)):
        chord = PROG[k % len(PROG)]
        for j, step in enumerate((0, 2, 1, 3, 2, 1)):
            place(arp, k * CHORD + 0.75 + j * 1.5, bell_note(chord[step] + 24, 3.0), 0.09,
                  0.25 + 0.1 * j)
    fade(arp, 63.0, 6.0, out_=False)

    # Stem 4, from 2:00 ("four of seven actions spent"): the heartbeat, 52
    # bpm rising to 60 by the end.
    t = 120.0
    while t < total:
        bpm = 52 + 8 * (t - 120) / 60
        place(pulse, t, thump(55.0), 0.5)
        t += 60.0 / bpm
    fade(pulse, 126.0, 6.0, out_=False)

    mix = base * 0.8 + melody + arp + pulse * 0.8
    mix = reverb(mix, 3.5, 1.5, 0.38)
    mix = to_level(mix, -22.0)
    mix += room_tone(total) * 0.6
    fade(mix, 174.0, 6.0)
    return mix


# ---------------------------------------------------------------------------

def write(name: str, x: np.ndarray, mp3_dir: Path | None) -> None:
    x = np.clip(x, -0.98, 0.98)
    wav = HERE / (name + ".wav")
    pcm = (x * 32767).astype(np.int16)
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4",
                    str(HERE / (name + ".ogg"))], check=True)
    if mp3_dir is not None:
        mp3_dir.mkdir(parents=True, exist_ok=True)
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(wav), "-c:a", "libmp3lame", "-b:a", "160k",
                        str(mp3_dir / (name + ".mp3"))], check=True)
    wav.unlink()
    peak = float(np.max(np.abs(x)))
    print("%-22s %6.1f s  peak %.2f  rms %6.1f dB" % (name, x.shape[0] / SR, peak, rms_db(x)))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--mp3-dir", type=Path, default=None)
    args = ap.parse_args()
    write("1_intro_cue_en_65s", intro_cue(), args.mp3_dir)
    write("2_shift_A_4min", shift_a(), args.mp3_dir)
    write("3_shift_B_layers_3min", shift_b(), args.mp3_dir)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
