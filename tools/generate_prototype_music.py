#!/usr/bin/env python3
"""Original score for Project Forge, composed in code (music areas, 10/12/2026).

Six pieces, one per part of the game, each with its own mood and its own
instruments (Minh, 10/12: "mỗi phần chơi một nhạc: nơi yên bình, nơi bí ẩn,
càng về cuối càng có chút rùng rợn của không gian vũ trụ"):

  title_music    the ship at night, seen from outside      cosmic, calm
  intro_music    the handover tape (six 16 s sections)     tape, the motif
  cargo_music    Cargo Bay C, cold and badly lit           mystery
  growth_music   Growth Ring B, trays of plants and water  peaceful (a shadow late)
  holding_music  Holding Row, dark, Block G under hold     mystery -> cosmic dread
  finale_music   the decision at wake cycle                cosmic dread, held

The chapter pieces are no longer 72 s loops: each is a 4-minute loop of three
different music sections with stretches of the room's own sound between them
(a deliberate rest: hum, air, water, relays), so a 12-15 minute shift hears
each section three or four times, apart, and the music always comes back.

Same constraint as every other asset in this repository - procedural,
original, no samples, no AI generation. Every loop is rendered CIRCULARLY:
filters and reverb are circular FFT convolutions over exactly one loop, notes
that cross the end wrap to the front, steady tones are tuned to whole cycles
per loop, so the seam is seamless by construction.

The renderer cannot judge taste, so it asserts what it can measure: peak,
level, DC, spectrum (nothing shrill, enough in the band laptops play), mono
compatibility, the seam, the length, and the longest rest without music. The
founder's ears are the release gate.

Run:  .venv/Scripts/python.exe tools/generate_prototype_music.py [name ...]
"""

from __future__ import annotations

import math
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
AUDIO_DIR = ROOT / "assets" / "audio"
SR = 44100
OUT_SR = 32000          # nothing above ~8 kHz is written, so 32 kHz loses nothing and saves bytes
OGG_QUALITY = "1"       # libvorbis -q:a; quiet ambient beds survive it (founder's ears decide)
SEED = 20261210

# The game's motif (first heard in the intro tape): E C D A, A aeolian.
MOTIF = [64, 60, 62, 57]

# intro_cutscene.gd holds a frame for its own words: at most ~14.3 s in any
# of the nine languages (de, last frame). Each frame gets a 16 s section and
# main.gd jumps to section i when frame i shows.
INTRO_SECTION = 16.0
INTRO_FRAMES = 6

# A rest (room sound only) may last at most this long before music returns.
MAX_REST = 45.0


# ---------------------------------------------------------------------------
# Kit
# ---------------------------------------------------------------------------

def rng_for(name: str) -> np.random.Generator:
    return np.random.default_rng([SEED, sum(ord(c) * (i + 1) for i, c in enumerate(name))])


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def n_of(seconds: float) -> int:
    return int(round(seconds * SR))


def whole(freq: float, total: int) -> float:
    """The nearest frequency that completes whole cycles over the loop."""
    cycles = max(1, round(freq * total / SR))
    return cycles * SR / total


def place(out: np.ndarray, at: float, seg: np.ndarray, gain: float = 1.0, pan: float = 0.5,
          wrap: bool = True) -> None:
    """Mix seg into out at `at` seconds; mono segs are panned. Past the end it
    wraps to the front (loops) or is cut (one-shots)."""
    if seg.ndim == 1:
        seg = np.stack([seg * math.cos(pan * math.pi / 2), seg * math.sin(pan * math.pi / 2)], axis=1) * 1.414
    n = out.shape[0]
    start = n_of(at)
    if not wrap:
        if start >= n:
            return
        end = min(n, start + seg.shape[0])
        out[start:end] += seg[: end - start] * gain
        return
    start %= n
    done = 0
    while done < seg.shape[0]:
        take = min(seg.shape[0] - done, n - start)
        out[start:start + take] += seg[done:done + take] * gain
        done += take
        start = 0


def env(n: int, attack: float, release: float) -> np.ndarray:
    e = np.ones(n)
    a = min(n, max(1, n_of(attack)))
    r = min(n - a, max(1, n_of(release)))
    e[:a] = np.sin(np.linspace(0, math.pi / 2, a)) ** 2
    if r > 0:
        e[-r:] = np.cos(np.linspace(0, math.pi / 2, r)) ** 2
    return e


def shape(x: np.ndarray, gain_fn) -> np.ndarray:
    """Zero-phase filter in the frequency domain. Over a whole loop this is a
    circular filter, so it cannot make a seam."""
    if x.ndim == 2:
        return np.stack([shape(x[:, 0], gain_fn), shape(x[:, 1], gain_fn)], axis=1)
    f = np.fft.rfftfreq(x.shape[0], 1.0 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain_fn(f), n=x.shape[0])


def lowpass(fc: float, order: float = 2.0):
    return lambda f: 1.0 / np.sqrt(1.0 + (f / fc) ** (2 * order))


def bandpass(lo: float, hi: float):
    return lambda f: (1.0 / np.sqrt(1.0 + (lo / np.maximum(f, 1e-3)) ** 4)) / np.sqrt(1.0 + (f / hi) ** 4)


def noise(n: int, rng: np.random.Generator, colour=None) -> np.ndarray:
    x = rng.normal(0.0, 1.0, (n, 2))
    return shape(x, colour) if colour else x


def reverb(x: np.ndarray, rng: np.random.Generator, seconds: float, decay: float, wet: float,
           fc: float = 3500.0, circular: bool = True) -> np.ndarray:
    """A dark synthetic room. circular=True: the tail of the loop's end rings
    into its start, as it would when the loop plays again."""
    n_ir = n_of(seconds)
    t = np.arange(n_ir) / SR
    out = x * (1.0 - wet)
    size = x.shape[0] if circular else 1 << int(math.ceil(math.log2(x.shape[0] + n_ir)))
    for side in (0, 1):
        ir = rng.normal(0.0, 1.0, n_ir) * np.exp(-t / (decay / 3.0)) * (1.0 - np.exp(-t * 200.0))
        ir = np.fft.irfft(np.fft.rfft(ir) * lowpass(fc, 1.0)(np.fft.rfftfreq(n_ir, 1.0 / SR)), n=n_ir)
        ir /= np.sqrt(np.sum(ir ** 2))
        y = np.fft.irfft(np.fft.rfft(x[:, side], size) * np.fft.rfft(ir, size), size)
        out[:, side] += wet * y[: x.shape[0]]
    return out


def rms_db(x: np.ndarray) -> float:
    return 20.0 * math.log10(max(1e-12, float(np.sqrt(np.mean(x ** 2)))))


def to_level(x: np.ndarray, target_db: float) -> np.ndarray:
    return x * 10.0 ** ((target_db - rms_db(x)) / 20.0)


# --- voices (mono, one note each) -------------------------------------------

def ep(midi: float, length: float, bright: float = 1.3, decay: float = 2.2) -> np.ndarray:
    """Soft electric piano: FM with a falling index."""
    n = n_of(length)
    t = np.arange(n) / SR
    f = hz(midi)
    index = bright * np.exp(-t * 3.0)
    tone = np.sin(2 * math.pi * f * t + index * np.sin(2 * math.pi * f * t))
    tone += 0.18 * np.sin(4 * math.pi * f * t) * np.exp(-t * 4.0)
    return tone * np.exp(-t / decay) * (1 - np.exp(-t * 300)) * env(n, 0.003, 0.3)


def mallet(midi: float, length: float, decay: float = 0.9) -> np.ndarray:
    """Muted wooden mallet (marimba-like): fundamental + the 4th partial."""
    n = n_of(length)
    t = np.arange(n) / SR
    f = hz(midi)
    tone = np.sin(2 * math.pi * f * t) + 0.3 * np.sin(2 * math.pi * f * 3.93 * t) * np.exp(-t * 9.0)
    return tone * np.exp(-t / decay) * (1 - np.exp(-t * 600)) * env(n, 0.002, 0.2)


def glass(midi: float, length: float, swell: float = 0.0, top: float = 4500.0) -> np.ndarray:
    """Glass / bowed metal: inharmonic partials. swell > 0 bows it in slowly."""
    n = n_of(length)
    t = np.arange(n) / SR
    f = hz(midi)
    out = np.zeros(n)
    for ratio, w, d in ((1.0, 1.0, 3.0), (2.76, 0.32, 1.4), (5.40, 0.10, 0.7), (2.0, 0.18, 2.2)):
        if f * ratio > top:
            continue        # a partial up there is heard as a whistle, not glass (Minh 10/12)
        out += w * np.sin(2 * math.pi * f * ratio * t) * np.exp(-t / d)
    if swell > 0:
        out *= 1 - np.exp(-t / swell)
        out *= np.exp(t / (3.0 * 1.0))  # undo part of the decay: a bowed note sustains
        out /= max(1e-9, float(np.max(np.abs(out))))
    else:
        out *= 1 - np.exp(-t * 500)
    return out * env(n, 0.002 if swell <= 0 else swell * 0.5, 0.4)


def pluck(midi: float, length: float, rng: np.random.Generator, damp: float = 0.996) -> np.ndarray:
    """Plucked string / kalimba (Karplus-Strong, one period block at a time)."""
    n = n_of(length)
    period = max(2, int(round(SR / hz(midi))))
    y = np.zeros(n + period + 1)
    y[:period] = shape_mono(rng.uniform(-1, 1, period), lowpass(1400, 2.0))
    pos = period
    while pos < n + 1:
        take = min(period, n + 1 - pos)
        prev = y[pos - period: pos - period + take + 1]
        y[pos:pos + take] = damp * 0.5 * (prev[:take] + prev[1:take + 1])
        pos += take
    out = y[:n]
    return out * env(n, 0.001, 0.25)


def shape_mono(x: np.ndarray, gain_fn) -> np.ndarray:
    f = np.fft.rfftfreq(x.shape[0], 1.0 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain_fn(f), n=x.shape[0])


def flute(midi: float, length: float, rng: np.random.Generator) -> np.ndarray:
    """Breathy wooden flute: sine + a little 2nd/3rd, breath noise, late vibrato."""
    n = n_of(length)
    t = np.arange(n) / SR
    f = hz(midi)
    vib = 1 + 0.004 * np.sin(2 * math.pi * 5.0 * t) * np.clip((t - 0.6) / 0.8, 0, 1)
    phase = 2 * math.pi * np.cumsum(f * vib) / SR
    tone = np.sin(phase) + 0.12 * np.sin(2 * phase) + 0.05 * np.sin(3 * phase)
    breath = shape_mono(rng.normal(0, 1, n), bandpass(f * 0.8, f * 2.5)) * 0.25
    return (tone + breath) * env(n, 0.35, 0.8)


def reed(midi: float, length: float) -> np.ndarray:
    """Low hollow reed (clarinet-like): odd harmonics, slow breath in."""
    n = n_of(length)
    t = np.arange(n) / SR
    f = hz(midi)
    tone = sum(w * np.sin(2 * math.pi * f * k * t) for k, w in ((1, 1.0), (3, 0.45), (5, 0.2), (7, 0.08)))
    return tone * env(n, 0.5, 1.2) * (0.9 + 0.1 * np.sin(2 * math.pi * 0.3 * t))


def thump(freq: float = 55.0) -> np.ndarray:
    """A heartbeat with harmonics a laptop speaker can play."""
    n = n_of(0.5)
    t = np.arange(n) / SR
    phase = 2 * math.pi * np.cumsum(freq * (1 + 0.6 * np.exp(-t * 30))) / SR
    body = np.sin(phase) * np.exp(-t * 8) + 0.35 * np.sin(2 * phase) * np.exp(-t * 12) \
        + 0.15 * np.sin(3 * phase) * np.exp(-t * 16)
    return body * (1 - np.exp(-t * 400))


def tick(rng: np.random.Generator, centre: float = 2500.0, length: float = 0.04) -> np.ndarray:
    n = n_of(length)
    x = rng.normal(0, 1, n) * np.exp(-np.arange(n) / SR * 160)
    return shape_mono(x, bandpass(centre * 0.5, centre * 1.6))


def drip(rng: np.random.Generator) -> np.ndarray:
    """A water drop: a short rising blip."""
    n = n_of(0.25)
    t = np.arange(n) / SR
    f0 = rng.uniform(700, 1100)
    f = f0 * (1 + 0.9 * (1 - np.exp(-t * 60)))
    return np.sin(2 * math.pi * np.cumsum(f) / SR) * np.exp(-t * 28) * (1 - np.exp(-t * 250))


def pad(midis: list[float], length: float, rng: np.random.Generator, attack: float = 3.0,
        release: float = 4.0, detune: float = 7.0, fc: float = 1300.0, tilt: float = 1.6,
        top: float = 4000.0) -> np.ndarray:
    """Detuned soft-saw pad, darkened (stereo). tilt: higher = rounder."""
    n = n_of(length)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for m in midis:
        for side in (0, 1):
            for spread in (-1.0, 0.0, 1.0):
                f = hz(m) * 2 ** ((spread * detune + rng.uniform(-2, 2)) / 1200)
                ph = rng.uniform(0, 2 * math.pi)
                for k in range(1, 9):
                    if f * k > top:
                        break
                    out[:, side] += np.sin(2 * math.pi * f * k * t + ph * k) / (k ** tilt)
    out = shape(out, lowpass(fc, 1.5))
    return out * env(n, attack, release)[:, None] / (len(midis) * 5)


# --- loop-wide layers (whole cycles, so seamless) ---------------------------

def drone(total: int, midis: list[float], level: float, beat: float = 0.0) -> np.ndarray:
    """Steady low tones. beat > 0 adds a twin detuned by `beat` Hz: slow beating
    that reads as unease."""
    t = np.arange(total) / SR
    out = np.zeros(total)
    for i, m in enumerate(midis):
        f = whole(hz(m), total)
        out += np.sin(2 * math.pi * f * t + i) + 0.3 * np.sin(2 * math.pi * 2 * f * t + i)
        if beat > 0:
            out += 0.8 * np.sin(2 * math.pi * whole(hz(m) + beat, total) * t)
    out *= 0.85 + 0.15 * np.sin(2 * math.pi * 3 * t / (total / SR))
    return np.stack([out, out], axis=1) * level / max(1, len(midis))


def shepard_fall(total: int, level: float, cycles: int, base: float = 55.0) -> np.ndarray:
    """A Shepard-Risset glissando falling forever: tones slide down an octave
    per cycle while a bell curve over pitch fades them in at the top and out
    at the bottom. Whole cycles per loop, so it never stumbles at the seam."""
    t = np.arange(total) / SR
    secs = total / SR
    octaves = 5
    out = np.zeros(total)
    for k in range(octaves):
        pos = (k - cycles * t / secs) % octaves          # 0..octaves, falling
        f = base * 2.0 ** pos
        amp = np.exp(-0.5 * ((pos - octaves / 2) / 0.9) ** 2)
        out += amp * np.sin(2 * math.pi * np.cumsum(f) / SR)
    return np.stack([out, np.roll(out, n_of(0.011))], axis=1) * level


# --- room sounds (the rests) ------------------------------------------------

def room_bay(total: int, rng: np.random.Generator) -> np.ndarray:
    """Cargo Bay C: mains hum with an audible harmonic, cold air, chiller relays."""
    t = np.arange(total) / SR
    hum = sum(w * np.sin(2 * math.pi * whole(49.5 * k, total) * t + k)
              for k, w in ((1, 1.0), (2, 0.5), (3, 0.35), (5, 0.18), (7, 0.1)))
    hum *= 0.8 + 0.2 * np.sin(2 * math.pi * 11 * t / (total / SR))
    air = noise(total, rng, bandpass(120, 900))
    bed = to_level(np.stack([hum, hum], axis=1) * 0.5 + air * 0.9, -37.0)
    events = np.zeros((total, 2))
    at = rng.uniform(0.5, 2.0)
    while at < total / SR:
        place(events, at, tick(rng, rng.uniform(1800, 3200)), rng.uniform(0.02, 0.05), rng.uniform(0.2, 0.8))
        if rng.random() < 0.3:
            at += rng.uniform(0.12, 0.2)
            place(events, at, tick(rng, 2500), 0.025, rng.uniform(0.3, 0.7))
        at += rng.uniform(1.5, 6.0)
    return bed + reverb(events, rng, 2.5, 1.2, 0.6)


def room_growth(total: int, rng: np.random.Generator) -> np.ndarray:
    """Growth Ring B: soft warm air through the trays, nothing else. No hiss
    (Minh 10/12: the fan + trickle noise was "tiếng rè ... chói tai") and no
    drops (a second rhythm under the kalimba): noise darkened below ~500 Hz."""
    t = np.arange(total) / SR
    air = noise(total, rng, lambda f: bandpass(90, 500)(f) / np.sqrt(1.0 + (f / 700.0) ** 6))
    air *= (0.8 + 0.2 * np.sin(2 * math.pi * 6 * t / (total / SR)))[:, None]
    return to_level(air, -41.0)


def room_holding(total: int, rng: np.random.Generator) -> np.ndarray:
    """Holding Row: a deeper hum, slow rumble, the occasional far groan of metal."""
    t = np.arange(total) / SR
    hum = sum(w * np.sin(2 * math.pi * whole(41.2 * k, total) * t + k)
              for k, w in ((1, 1.0), (2, 0.6), (3, 0.3), (4, 0.2), (6, 0.08)))
    rumble = noise(total, rng, bandpass(60, 300)) * (0.7 + 0.3 * np.sin(2 * math.pi * 5 * t / (total / SR)))[:, None]
    bed = to_level(np.stack([hum, hum], axis=1) * 0.45 + rumble, -37.0)
    groans = np.zeros((total, 2))
    at = rng.uniform(6, 15)
    while at < total / SR:
        n = n_of(2.4)
        tt = np.arange(n) / SR
        f = rng.uniform(140, 260) * (1 - 0.15 * tt / 2.4)
        g = np.sin(2 * math.pi * np.cumsum(f) / SR) * env(n, 0.8, 1.2)
        g += 0.4 * shape_mono(rng.normal(0, 1, n), bandpass(200, 600)) * env(n, 0.8, 1.2)
        place(groans, at, g, 0.02, rng.uniform(0.2, 0.8))
        at += rng.uniform(18, 35)
    return bed + reverb(groans, rng, 3.5, 2.0, 0.6)


# ---------------------------------------------------------------------------
# Sections: each a buffer of music placed on the loop with its own fade
# ---------------------------------------------------------------------------

def motif_line(base: list[int], variant: int, rng: np.random.Generator) -> list[int]:
    m = list(base)
    if variant == 1:
        m = m[::-1]                                      # retrograde
    elif variant == 2:
        m = [m[0], m[2], m[1], m[3] + 12]                # turned, ends high
    elif variant == 3:
        m = [m[0] - 12, m[1], m[2] - 12, m[3]]           # octave displaced
    return m


def section(length: float, fade_in: float = 4.0, fade_out: float = 7.0) -> np.ndarray:
    return np.zeros((n_of(length), 2))


def faded(x: np.ndarray, fade_in: float, fade_out: float) -> np.ndarray:
    return x * env(x.shape[0], fade_in, fade_out)[:, None]


def build_loop(total_s: float, sections: list[tuple[float, np.ndarray]], room: np.ndarray | None,
               rng: np.random.Generator, verb: tuple[float, float, float], music_db: float,
               dry: np.ndarray | None = None) -> tuple[np.ndarray, np.ndarray]:
    """Lay the music sections on a circular loop, reverb it circularly, add the
    room under all of it. Returns (mix, music_only) - the second for checks."""
    total = n_of(total_s)
    placed = np.zeros((total, 2))
    for at, sec in sections:
        place(placed, at, sec)
    placed = reverb(placed, rng, *verb)
    music = placed + (reverb(dry, rng, *verb) if dry is not None else 0.0)
    gain = 10.0 ** ((music_db - rms_db(music)) / 20.0)
    mix = music * gain + (room if room is not None else 0.0)
    # The second value is the sections alone (no drone, no room): the checks
    # measure the rests on it.
    return mix, placed * gain


# ---------------------------------------------------------------------------
# The pieces
# ---------------------------------------------------------------------------

def title_music() -> tuple[np.ndarray, np.ndarray]:
    """The ship from outside: one long breath of a chord, high glass like far
    stars, the motif once, very slow. Calm, but the sky is large."""
    rng = rng_for("title")
    total_s = 96.0
    total = n_of(total_s)
    sec = section(total_s)
    chords = [[45, 52, 59, 64], [41, 48, 55, 64], [43, 50, 57, 62], [40, 47, 55, 59]]
    span = total_s / len(chords)
    for i, c in enumerate(chords):
        place(sec, i * span, pad(c, span + 6.0, rng, 5.0, 6.0, detune=9, fc=1600, tilt=1.8))
    for i in range(22):
        at = rng.uniform(0, total_s)
        place(sec, at, glass(rng.choice([76, 79, 81, 83, 88]), 6.0), 0.05, rng.uniform(0.1, 0.9))
    for i, m in enumerate(MOTIF):
        place(sec, 20.0 + i * 3.2, ep(m + 12, 5.0, 0.9, 3.0), 0.22, 0.4 + 0.07 * i)
    for i, m in enumerate(motif_line(MOTIF, 1, rng)):
        place(sec, 68.0 + i * 3.2, ep(m + 12, 5.0, 0.9, 3.0), 0.18, 0.6 - 0.07 * i)
    dry = drone(total, [33, 45], 0.05)
    return build_loop(total_s, [(0.0, sec)], None, rng, (5.0, 2.6, 0.5), -21.0, dry)


def intro_music() -> tuple[np.ndarray, np.ndarray]:
    """The handover tape (approved by Minh 10/12: rendered with the first
    voicing - pads to 6 kHz, full glass - so it stays exactly as approved): six self-contained 16 s sections, one per frame of
    the intro, under tape hiss and wobble. main.gd jumps to section i when
    frame i shows, so it fits every language's timing. Not a loop."""
    rng = rng_for("intro")
    total_s = INTRO_SECTION * INTRO_FRAMES
    music = np.zeros((n_of(total_s), 2))
    fx = np.zeros((n_of(total_s), 2))
    L = INTRO_SECTION

    def sect(i: int) -> float:
        return i * L

    def held(chord, i, **kw):
        place(music, sect(i), pad(chord, L - 0.4, rng, kw.pop("attack", 1.2), 1.0, top=6000.0, **kw), wrap=False)

    # 1 bunks shared, someone asleep in yours: warm, low, the motif slowly.
    held([45, 52, 57, 60], 0, attack=2.0, fc=1100)
    for i, m in enumerate(MOTIF):
        place(music, sect(0) + 1.8 + i * 1.6, ep(m, 3.5, 1.2), 0.36, 0.45 + 0.05 * i, wrap=False)
    place(fx, 0.0, tick(rng, 1200, 0.06), 0.25, wrap=False)
    # 2 Bay C at four degrees: colder voicing, glass high and sparse.
    held([41, 48, 55, 60, 64], 1, fc=1800)
    for i, (dt, m) in enumerate(((1.0, 76), (3.2, 72), (4.8, 74), (7.2, 69))):
        place(music, sect(1) + dt, glass(m, 4.0, top=1e9), 0.16, 0.3 + 0.13 * i, wrap=False)
    # 3 the camera clock and the log disagree: two quiet clocks, 1.00 vs 1.04 s.
    held([43, 50, 53, 58], 2, detune=12, fc=1200)
    for period, centre, pan, first in ((1.0, 3200, 0.3, 0.4), (1.04, 2300, 0.7, 0.9)):
        tt = sect(2) + first
        while tt < sect(3) - 0.6:
            place(fx, tt, tick(rng, centre), 0.06, pan, wrap=False)
            tt += period
    # 4 every COMMIT costs: the game's 52 bpm heartbeat, first heard here.
    held([45, 52, 55, 60], 3, attack=1.0, fc=1000)
    tt, k = sect(3) + 0.5, 0
    while tt < sect(4) - 0.6:
        place(music, tt, thump(55.0), 0.30 + 0.015 * k, wrap=False)
        tt += 60.0 / 52.0
        k += 1
    place(music, sect(3) + 5.0, ep(64, 3.0), 0.26, 0.6, wrap=False)
    place(music, sect(3) + 7.3, ep(62, 3.0), 0.24, 0.4, wrap=False)
    # 5 rotation to Ring B, then G: the harmony steps into chapter 2's colour,
    # then chapter 3's.
    place(music, sect(4), pad([50, 57, 62, 66], 7.5, rng, 1.0, 1.5, fc=1600, top=6000.0), wrap=False)
    place(music, sect(4) + 6.5, pad([47, 54, 59, 62], L - 6.9, rng, 1.5, 1.0, fc=1200, top=6000.0), wrap=False)
    place(music, sect(4) + 1.0, ep(69, 2.5), 0.2, 0.35, wrap=False)
    place(music, sect(4) + 2.6, ep(71, 2.5), 0.18, 0.65, wrap=False)
    place(music, sect(4) + 7.5, glass(71, 4.0, top=1e9), 0.12, 0.5, wrap=False)
    place(music, sect(4) + 10.0, glass(66, 4.0, top=1e9), 0.10, 0.4, wrap=False)
    # 6 the report, log only what you can prove: home chord, the motif whole.
    held([45, 52, 57, 59, 64], 5, attack=1.5, fc=1500)
    for i, m in enumerate(MOTIF + [57, 64]):
        place(music, sect(5) + 1.0 + i * 1.25, ep(m, 3.5, 1.4), 0.38, 0.42 + 0.04 * i, wrap=False)

    mix = reverb(music, rng, 3.5, 1.6, 0.42, circular=False) + reverb(fx, rng, 1.5, 0.6, 0.3, circular=False)
    # Each section stands alone: a short fade at both ends, so a jump between
    # sections (or the end of a frame) never clicks or carries a tail over.
    for i in range(INTRO_FRAMES):
        a, b = n_of(sect(i)), n_of(sect(i + 1))
        mix[a:b] *= env(b - a, 0.25, 0.8)[:, None]
    # Tape: slow wobble, soft saturation, top cut, hiss.
    n = mix.shape[0]
    t = np.arange(n) / SR
    drift = 0.0012 * np.sin(2 * math.pi * 0.55 * t) + 0.0005 * np.sin(2 * math.pi * 1.3 * t + 1.0)
    src = np.clip((t + drift) * SR, 0, n - 1)
    idx = np.arange(n)
    mix = np.stack([np.interp(src, idx, mix[:, 0]), np.interp(src, idx, mix[:, 1])], axis=1)
    mix = np.tanh(mix * 1.4) / 1.4
    mix = shape(mix, lowpass(7000, 1.0))
    mix = to_level(mix, -21.0)
    hiss = noise(n, rng, bandpass(1500, 9000))
    mix += hiss * 10 ** (-46 / 20) / (np.sqrt(np.mean(hiss ** 2)) + 1e-12)
    return mix, mix


class Score:
    """Music sections of one loop, with a record of every melodic note: which
    voice, when it starts, how long it is heard. Minh 10/12 ("lồng 2 lớp
    nhạc ... chập chập nhau"): two tunes or two rhythms on top of each other
    is the fault, so every piece here may have at most ONE melodic voice
    sounding at a time; pads, drones and the room are not tunes."""

    def __init__(self) -> None:
        self.sections: list[tuple[float, np.ndarray]] = []
        self.notes: list[tuple[float, float, str]] = []

    def section(self, at: float, length: float) -> "Section":
        return Section(self, at, length)


class Section:
    def __init__(self, score: Score, at: float, length: float) -> None:
        self.score = score
        self.at = at
        self.buf = np.zeros((n_of(length), 2))

    def bed(self, at: float, seg: np.ndarray, gain: float = 1.0) -> None:
        place(self.buf, at, seg, gain)

    def note(self, voice: str, at: float, seg: np.ndarray, heard: float, gain: float, pan: float = 0.5) -> None:
        place(self.buf, at, seg, gain, pan)
        self.score.notes.append((self.at + at, self.at + at + heard, voice))

    def done(self, fade_in: float, fade_out: float) -> None:
        self.score.sections.append((self.at, faded(self.buf, fade_in, fade_out)))


def voices_at_once(notes: list[tuple[float, float, str]], total_s: float) -> int:
    """Most distinct melodic voices heard at the same moment (circular)."""
    events = []
    for start, end, voice in notes:
        dur = end - start
        start %= total_s
        end = start + dur
        for s, e in ((start, end), (start - total_s, end - total_s)):
            events.append((s, e, voice))
    worst = 0
    for s, _e, _v in events:
        heard = {v for (s2, e2, v) in events if s2 <= s + 1e-6 < e2}
        worst = max(worst, len(heard))
    return worst


ONE_VOICE = {"cargo_music", "growth_music", "holding_music", "finale_music"}
LEAD_NOTES: dict[str, list[tuple[float, float, str]]] = {}


def tine(midi: float, length: float) -> np.ndarray:
    """Kalimba tine, soft: a round fundamental, a faint high partial that dies
    at once, a gentle 6 ms touch. No noise in it."""
    n = n_of(length)
    t = np.arange(n) / SR
    f = hz(midi)
    tone = np.sin(2 * math.pi * f * t) * np.exp(-t / 1.6)
    if f * 5.9 < 4000.0:
        tone += 0.12 * np.sin(2 * math.pi * f * 5.9 * t) * np.exp(-t * 14.0)
    tone += 0.10 * np.sin(4 * math.pi * f * t) * np.exp(-t * 3.0)
    return tone * (1 - np.exp(-t / 0.006)) * env(n, 0.001, 0.4)


def cargo_music() -> tuple[np.ndarray, np.ndarray]:
    """Cargo Bay C, MYSTERY, one voice at a time: A the low reed says the motif
    and its turns; B the cold glass answers, every note on the 52 bpm pulse
    (one rhythm, not two); C a muted mallet, sparse, a question left open.
    Minor with a raised fourth that never quite resolves."""
    rng = rng_for("cargo")
    total_s = 240.0
    total = n_of(total_s)
    sc = Score()
    a = sc.section(0.0, 70.0)
    for i, c in enumerate([[45, 52, 57, 60], [44, 51, 57, 62], [45, 52, 57, 60], [41, 48, 56, 60]]):
        a.bed(i * 17.5, pad(c, 21.0, rng, 4.0, 5.0, fc=1100))
    t = 7.0
    for phrase in (motif_line(MOTIF, 0, rng), motif_line(MOTIF, 3, rng), motif_line(MOTIF, 1, rng)):
        for j, m in enumerate(phrase):
            low = m - 12 if m >= 57 else m
            a.note("reed", t, reed(low, 2.8), 2.8, 0.30, 0.45)
            t += 2.6
        t += 8.0
    a.done(5.0, 8.0)
    b = sc.section(98.0, 70.0)
    for i, c in enumerate([[41, 48, 55, 60], [43, 50, 56, 62], [40, 47, 55, 59], [45, 51, 57, 60]]):
        b.bed(i * 17.5, pad(c, 21.0, rng, 4.0, 5.0, fc=1300, detune=9))
    beat = 60.0 / 52.0
    k = 0
    tt = 16.0
    while tt < 62.0:
        b.bed(tt, thump(55.0), 0.22)
        tt += beat
    line = motif_line(MOTIF, 2, rng) + [None, None] + motif_line(MOTIF, 0, rng) + [None, None] + motif_line(MOTIF, 1, rng)
    tt = 6.0
    for m in line:
        if m is not None:
            b.note("glass", tt, glass(m + 12, 4.5), 4.0, 0.16, 0.3 + 0.1 * (k % 5))
            k += 1
        tt += 3 * beat
    b.done(6.0, 8.0)
    c = sc.section(190.0, 58.0)
    for i, ch in enumerate([[50, 57, 60, 65], [44, 50, 57, 59], [45, 52, 57, 60]]):
        c.bed(i * 19.0, pad(ch, 22.0, rng, 5.0, 5.0, fc=1200))
    for j, (dt, m) in enumerate(((8.0, 76), (11.0, 72), (14.5, 74), (27.0, 69), (30.0, 72), (34.0, 71))):
        c.note("mallet", dt, mallet(m, 2.0, 1.2), 2.0, 0.2, 0.4 + 0.05 * j)
    c.done(6.0, 9.0)
    LEAD_NOTES["cargo_music"] = sc.notes
    dry = drone(total, [33, 45], 0.04)
    return build_loop(total_s, sc.sections, room_bay(total, rng), rng, (3.5, 1.8, 0.4), -21.0, dry)


def growth_music() -> tuple[np.ndarray, np.ndarray]:
    """Growth Ring B, PEACEFUL and simple (Minh 10/12, second pass): one
    kalimba over one warm pad, D major only (no clusters, no tritones, no
    flat sixth), slow, with room to breathe between phrases, every note at the
    same touch. No second tune, no beat, no layer coming in half-way; the
    room is soft air only."""
    rng = rng_for("growth")
    total_s = 240.0
    total = n_of(total_s)
    sc = Score()
    # Chords 16 s each, all triads of D major, gentle voicings.
    prog = {
        "D": [50, 57, 62, 66], "G": [43, 55, 59, 62], "A": [45, 57, 61, 64],
        "Bm": [47, 54, 59, 62], "Em": [40, 55, 59, 64],
    }
    # The motif brightened (F# D E A), then plain stepwise phrases in D major.
    phrases = [
        [66, 62, 64, 57], [62, 64, 66, 69, 66], [69, 67, 66, 64], [66, 64, 62],
        [62, 66, 69, 71, 69], [71, 69, 66, 64, 62], [64, 66, 62], [57, 62, 64, 66, 62],
        [66, 69, 74, 71], [69, 66, 64, 66, 62], [62, 64, 66], [66, 62, 64, 57],
    ]
    plan = [(0.0, 64.0, ["D", "G", "Bm", "A"], phrases[0:4]),
            (96.0, 64.0, ["G", "D", "Em", "A"], phrases[4:8]),
            (184.0, 64.0, ["D", "Bm", "G", "D"], phrases[8:12])]
    for start, length, chords, lines in plan:
        s = sc.section(start, length)
        for i, name in enumerate(chords):
            s.bed(i * 16.0, pad(prog[name], 19.0, rng, 4.5, 5.0, detune=5, fc=1200, tilt=2.0), 0.9)
        t = 4.0
        for line in lines:
            for j, m in enumerate(line):
                last = j == len(line) - 1
                s.note("kalimba", t, tine(m, 3.5), 1.9 if not last else 3.0, 0.26, 0.42 + 0.04 * (j % 4))
                t += 1.9 if not last else 3.0
            t += 4.5            # a breath between phrases
        s.done(6.0, 8.0)
    LEAD_NOTES["growth_music"] = sc.notes
    dry = drone(total, [38], 0.025)
    return build_loop(total_s, sc.sections, room_growth(total, rng), rng, (3.0, 1.6, 0.35), -21.0, dry)


def holding_music() -> tuple[np.ndarray, np.ndarray]:
    """Holding Row, MYSTERY turning to COSMIC DREAD, one voice at a time: A the
    reed, low, the motif bent down a fourth; B bowed glass on the slow 46 bpm
    pulse; C the glass alone over a Shepard tone falling forever. Clusters and
    a beating drone underneath carry the dread, not a second tune."""
    rng = rng_for("holding")
    total_s = 240.0
    total = n_of(total_s)
    sc = Score()
    low_motif = [m - 5 for m in MOTIF]
    a = sc.section(0.0, 70.0)
    for i, c in enumerate([[47, 54, 59, 62], [43, 50, 55, 61], [47, 54, 58, 62], [40, 47, 53, 59]]):
        a.bed(i * 17.5, pad(c, 21.0, rng, 5.0, 5.0, fc=1000, detune=11))
    t = 9.0
    for phrase in (motif_line(low_motif, 3, rng), motif_line(low_motif, 0, rng)):
        for m in phrase:
            a.note("reed", t, reed(m, 3.2), 3.2, 0.26, 0.5)
            t += 3.0
        t += 12.0
    a.done(6.0, 8.0)
    b = sc.section(100.0, 66.0)
    for i, c in enumerate([[46, 47, 53, 58], [43, 49, 55, 56], [47, 53, 58, 59]]):
        b.bed(i * 22.0, pad(c, 25.0, rng, 6.0, 6.0, fc=900, detune=14))
    beat = 60.0 / 46.0
    tt = 8.0
    while tt < 58.0:
        b.bed(tt, thump(49.0), 0.24)
        tt += beat
    tt = 8.0 + 2 * beat
    for j, m in enumerate([71, 70, 77, 71, 66, 70]):
        b.note("glass", tt, glass(m, 8.0, swell=2.0), 6.0, 0.11, 0.25 + 0.1 * j)
        tt += 6 * beat
    b.done(6.0, 8.0)
    c = sc.section(188.0, 60.0)
    for i, ch in enumerate([[35, 47, 54, 58], [36, 47, 53, 59]]):
        c.bed(i * 30.0, pad(ch, 33.0, rng, 7.0, 6.0, fc=800, detune=16))
    fall = shepard_fall(n_of(60.0), 1.0, 1, base=65.0)
    c.bed(0.0, fall * 0.035 * env(fall.shape[0], 10.0, 10.0)[:, None])
    for j, m in enumerate(motif_line(low_motif, 0, rng)):
        c.note("glass", 22.0 + j * 4.0, glass(m + 12, 6.0, swell=1.0), 4.0, 0.12, 0.3 + 0.13 * j)
    c.done(8.0, 10.0)
    LEAD_NOTES["holding_music"] = sc.notes
    dry = drone(total, [35, 47], 0.05, beat=0.7)
    return build_loop(total_s, sc.sections, room_holding(total, rng), rng, (4.5, 2.4, 0.45), -21.5, dry)


def finale_music() -> tuple[np.ndarray, np.ndarray]:
    """The decision, COSMIC DREAD held still: one voice (the motif in glass)
    over an endless falling Shepard tone, a slow 40 bpm heartbeat, two chords
    a tritone apart. No rests: the one moment that is all music."""
    rng = rng_for("finale")
    total_s = 150.0
    total = n_of(total_s)
    sc = Score()
    s = sc.section(0.0, total_s)
    chords = [[45, 52, 57, 60], [39, 46, 51, 55], [45, 52, 57, 59], [41, 48, 51, 56], [45, 52, 57, 60]]
    span = total_s / len(chords)
    for i, c in enumerate(chords):
        s.bed(i * span, pad(c, span + 7.0, rng, 6.0, 7.0, fc=1100, detune=12))
    tt = 0.0
    while tt < total_s - 0.01:
        s.bed(tt, thump(52.0), 0.22)
        tt += total_s / round(total_s * 40.0 / 60.0)   # 40 bpm, whole beats per loop
    for rep in range(3):
        for j, m in enumerate(motif_line(MOTIF, rep, rng)):
            # An octave lower than first written: at +24 its upper partial sat
            # near 3.6 kHz and read as a whistle (Minh 10/12, ">5 kHz" -54 dB).
            s.note("glass", 14.0 + rep * 46.0 + j * 3.0, glass(m + 12, 6.0, swell=0.6 if rep else 0.0), 3.0,
                   0.12, 0.3 + 0.13 * j)
    sc.sections.append((0.0, s.buf))     # the whole loop: no section fades
    LEAD_NOTES["finale_music"] = sc.notes
    dry = shepard_fall(total, 0.05, 3, base=55.0) + drone(total, [33, 40], 0.05, beat=0.5)
    return build_loop(total_s, sc.sections, None, rng, (5.0, 2.8, 0.5), -21.0, dry)


PIECES = {
    "title_music": (title_music, True),
    "intro_music": (intro_music, False),
    "cargo_music": (cargo_music, True),
    "growth_music": (growth_music, True),
    "holding_music": (holding_music, True),
    "finale_music": (finale_music, True),
}


# ---------------------------------------------------------------------------
# What a renderer without ears can still refuse to ship.
# ---------------------------------------------------------------------------

def longest_rest(music: np.ndarray, floor_db: float = -42.0) -> float:
    """Longest circular stretch (s) where the music alone sits below floor_db
    in 1 s windows - i.e. only the room is heard."""
    mono = music.mean(axis=1)
    win = SR
    count = mono.shape[0] // win
    levels = [20 * math.log10(max(1e-12, float(np.sqrt(np.mean(mono[i * win:(i + 1) * win] ** 2)))))
              for i in range(count)]
    quiet = [lv < floor_db for lv in levels]
    if all(quiet):
        return float(count)
    best = run = 0
    for q in quiet + quiet:        # twice round: circular
        run = run + 1 if q else 0
        best = max(best, run)
    return float(min(best, count))


# Level of everything above 5 kHz, measured the way System Asus measures it
# (ffmpeg highpass=f=5000 then volumedetect mean). Minh 10/12 heard growth at
# -50 dB as harsh hiss; cargo and title at -60 were fine. The intro's tape
# hiss is deliberate and approved.
AIR_LIMIT_DB = -60.0
AIR_EXEMPT = {"intro_music"}


def air_db(x: np.ndarray, sr: int = SR) -> float:
    if x.ndim == 1:
        x = x[:, None]
    f = np.fft.rfftfreq(x.shape[0], 1.0 / sr)
    gain = 1.0 / np.sqrt(1.0 + (5000.0 / np.maximum(f, 1e-3)) ** 4)
    hp = np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * gain, n=x.shape[0]) for c in range(x.shape[1])], axis=1)
    return rms_db(hp)


def encoded_air_db(path: Path) -> float:
    """The binding check, on the encoded file and with System Asus's exact
    command: ffmpeg highpass=f=5000 then volumedetect, mean volume in dB."""
    out = subprocess.run(["ffmpeg", "-nostats", "-i", str(path), "-af", "highpass=f=5000,volumedetect",
                          "-f", "null", "-"], capture_output=True, text=True).stderr
    for line in out.splitlines():
        if "mean_volume:" in line:
            return float(line.split("mean_volume:")[1].split()[0])
    raise RuntimeError("volumedetect gave no mean_volume for %s" % path)


def verify(name: str, mix: np.ndarray, music: np.ndarray, loops: bool) -> None:
    peak = float(np.max(np.abs(mix)))
    level = rms_db(mix)
    dc = float(np.max(np.abs(mix.mean(axis=0))))
    mono = mix.mean(axis=1)
    energy = np.abs(np.fft.rfft(mono)) ** 2
    freqs = np.fft.rfftfreq(mono.shape[0], 1.0 / SR)
    tot = max(energy.sum(), 1e-12)
    centroid = float((freqs * energy).sum() / tot)
    high = float(energy[freqs > 5000.0].sum() / tot)
    low = float(energy[(freqs >= 20.0) & (freqs < 120.0)].sum() / tot)
    mid = float(energy[(freqs >= 120.0) & (freqs < 1000.0)].sum() / tot)
    mono_ratio = float(np.sqrt(np.mean(mono ** 2)) / max(np.sqrt(np.mean(mix ** 2)), 1e-12))
    length = mix.shape[0] / SR
    step = np.max(np.abs(np.diff(mix, axis=0)))
    seam = float(np.max(np.abs(mix[0] - mix[-1])))
    rest = longest_rest(music) if loops else 0.0
    air = air_db(mix)
    print("  %-14s %5.1f s  peak %.2f  rms %5.1f dB  centroid %4.0f Hz  low %4.1f%%  mid %4.1f%%  >5k %.2f%%  mono %.2f  seam %.4f/%.4f  rest %2.0f s  >5k %.1f dB" % (
        name, length, peak, level, centroid, low * 100, mid * 100, high * 100, mono_ratio, seam, step, rest, air))
    if name not in AIR_EXEMPT:
        # Before encoding a little more passes than after (the 32 kHz encode
        # trims the top); the binding check is on the encoded file, in main().
        assert air <= AIR_LIMIT_DB + 3.0, "%s: %.1f dB above 5 kHz - heard as hiss" % (name, air)
    assert peak <= 0.7, "%s: peak %.2f too hot" % (name, peak)
    assert -30.0 <= level <= -16.0, "%s: rms %.1f dB outside the bed window" % (name, level)
    assert dc < 1e-3, "%s: dc %.5f" % (name, dc)
    assert centroid < 900.0, "%s: centroid %.0f Hz, too bright for a bed under reading" % (name, centroid)
    assert high < 0.02, "%s: %.1f%% above 5 kHz" % (name, high * 100)
    assert mono_ratio > 0.7, "%s: collapses in mono (%.2f)" % (name, mono_ratio)
    # Laptop speakers play almost nothing under ~150 Hz.
    assert low <= 0.55, "%s: %.0f%% below 120 Hz - silent on laptops" % (name, low * 100)
    assert mid >= 0.40, "%s: only %.0f%% in 120-1000 Hz" % (name, mid * 100)
    if name in ONE_VOICE:
        most = voices_at_once(LEAD_NOTES.get(name, []), length)
        print("    melodic voices at once: %d" % most)
        assert LEAD_NOTES.get(name), "%s: no melodic notes recorded" % name
        assert most <= 1, "%s: %d melodic voices sound at once - two tunes fighting" % (name, most)
    if loops:
        assert seam <= step * 1.5 + 1e-4, "%s: loop seam jumps %.4f (largest step %.4f)" % (name, seam, step)
        assert length >= 90.0, "%s: %.0f s loop is short enough to tire" % (name, length)
        assert rest <= MAX_REST, "%s: %.0f s with no music - longer than %.0f s" % (name, rest, MAX_REST)
    else:
        assert abs(length - INTRO_SECTION * INTRO_FRAMES) < 0.01, "%s: wrong length" % name


def write_ogg(path: Path, samples: np.ndarray) -> None:
    wav = path.with_suffix(".wav")
    pcm = (np.clip(samples, -1.0, 1.0) * 32767.0).astype(np.int16)
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    # OGG output is not byte-reproducible (libvorbis varies the container);
    # the decoded samples are what is deterministic.
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(wav), "-ar", str(OUT_SR), "-c:a", "libvorbis",
                    "-q:a", OGG_QUALITY, str(path)], check=True)
    wav.unlink()


def main(argv: list[str]) -> int:
    names = argv or list(PIECES)
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    print("rendering %d pieces:" % len(names))
    for name in names:
        fn, loops = PIECES[name]
        mix, music = fn()
        verify(name, mix, music, loops)
        out = AUDIO_DIR / (name + ".ogg")
        write_ogg(out, mix)
        air = encoded_air_db(out)
        print("  OK %s (%.0f KB, >5k %.1f dB encoded)" % (out.name, out.stat().st_size / 1024.0, air))
        if name not in AIR_EXEMPT:
            assert air <= AIR_LIMIT_DB, "%s: %.1f dB above 5 kHz after encoding (limit %.0f)" % (name, air, AIR_LIMIT_DB)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
