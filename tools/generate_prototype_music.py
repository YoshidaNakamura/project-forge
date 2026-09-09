#!/usr/bin/env python3
"""Original score for Project Forge, composed in code.

Four pieces: one bed per chapter and one for the final decision. The same
constraint as every other asset in this repository - procedural, original,
no samples, no AI generation - and one more that is specific to music made
by something that cannot hear it: every choice leans on theory that fails
gracefully. Sine-family voices only, so nothing can turn harsh; one mode per
piece with events drawn from its pentatonic subset, so nothing can clash
hard; rests outnumber notes, because this score sits under forty minutes of
reading and its job is to be missable.

Each piece is rendered CIRCULARLY - every tail that crosses the loop end
wraps to the front - so the loop point is seamless by construction, then the
same equal-power end-crossfade the ambience beds use is applied as a belt.

The renderer cannot judge taste, so it asserts what it can measure: peak,
RMS window, DC offset, spectral centre, high-frequency share, mono
compatibility and the seam. The founder's ears are the release gate; these
checks only guarantee the pieces cannot be broken, loud or shrill.

Run:  .venv/Scripts/python.exe tools/generate_prototype_music.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_prototype_audio import SR, encode_ogg, make_seamless, write_wav  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
AUDIO_DIR = ROOT / "assets" / "audio"
RNG = np.random.default_rng(20260910)


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def add_wrapped(target: np.ndarray, start_sample: int, voice: np.ndarray) -> None:
    """Mix a voice in at start_sample, wrapping past the loop end - this is
    what makes the loop seamless by construction rather than by trimming."""
    n = target.shape[0]
    start = start_sample % n
    first = min(voice.shape[0], n - start)
    target[start:start + first] += voice[:first]
    remaining = voice.shape[0] - first
    offset = first
    while remaining > 0:
        step = min(remaining, n)
        target[:step] += voice[offset:offset + step]
        offset += step
        remaining -= step


def sine_partials(freq: float, length: int, weights: list[float], phase: float) -> np.ndarray:
    t = np.arange(length, dtype=np.float64) / SR
    out = np.zeros(length, dtype=np.float64)
    for index, weight in enumerate(weights):
        k = index + 1
        out += weight * np.sin(2.0 * math.pi * freq * k * t + phase * k)
    return out


def adsr(length: int, attack: float, release: float) -> np.ndarray:
    env = np.ones(length, dtype=np.float64)
    a = min(length, max(1, int(attack * SR)))
    r = min(length - a, max(1, int(release * SR)))
    env[:a] = np.linspace(0.0, 1.0, a) ** 2
    if r > 0:
        env[-r:] = np.linspace(1.0, 0.0, r) ** 2
    return env


def pad_layer(total: int, chords: list[list[int]], chord_seconds: float,
              level: float, weights: list[float], detune_cents: float) -> np.ndarray:
    """Slow chords, each voice a small detuned choir of sine partials. Adjacent
    chords overlap through their attack and release, so the harmony breathes
    instead of stepping."""
    out = np.zeros((total, 2), dtype=np.float64)
    chord_len = int(chord_seconds * SR)
    overlap = int(3.0 * SR)
    for index, chord in enumerate(chords):
        start = index * chord_len
        length = chord_len + overlap
        env = adsr(length, 2.5, 3.5)
        voiced = list(chord) + [max(chord) + 12]
        for voice_index, midi in enumerate(voiced):
            weight_scale = 0.5 if voice_index == len(voiced) - 1 else 1.0
            for side in (0, 1):
                voice = np.zeros(length, dtype=np.float64)
                for spread in (-1.0, 0.0, 1.0):
                    cents = spread * detune_cents + RNG.uniform(-1.0, 1.0)
                    freq = hz(midi) * 2.0 ** (cents / 1200.0)
                    voice += sine_partials(freq, length, weights, RNG.uniform(0.0, math.tau))
                lane = np.zeros((length, 2), dtype=np.float64)
                lane[:, side] = voice * env * weight_scale
                add_wrapped(out, start, lane * (level / (len(voiced) * 3.0)))
    return out


def drone_layer(total: int, freqs: list[float], level: float) -> np.ndarray:
    t = np.arange(total, dtype=np.float64) / SR
    seconds = total / SR
    out = np.zeros(total, dtype=np.float64)
    for index, freq in enumerate(freqs):
        # The slow breath on each partial completes whole cycles over the loop,
        # so the drone crosses the seam mid-breath without a step.
        cycles = 3 + index * 2
        breath = 0.85 + 0.15 * np.sin(2.0 * math.pi * cycles * t / seconds + index)
        out += np.sin(2.0 * math.pi * freq * t + index) * breath
    stereo = np.stack([out, out], axis=1)
    return stereo * (level / max(1, len(freqs)))


def sparse_notes(total: int, scale: list[int], every_seconds: float, decay: float,
                 level: float, jitter: float) -> np.ndarray:
    """Single struck tones with long tails, far apart. The melody is the rests."""
    out = np.zeros((total, 2), dtype=np.float64)
    seconds = total / SR
    count = max(1, int(seconds / every_seconds))
    for index in range(count):
        when = (index + 0.5) * every_seconds + RNG.uniform(-jitter, jitter)
        midi = int(RNG.choice(scale))
        length = int(decay * SR)
        t = np.arange(length, dtype=np.float64) / SR
        tone = (
            np.sin(2.0 * math.pi * hz(midi) * t)
            + 0.35 * np.sin(2.0 * math.pi * hz(midi) * 2.0 * t)
            + 0.12 * np.sin(2.0 * math.pi * hz(midi) * 3.0 * t)
        )
        envelope = np.exp(-t * (5.0 / decay)) * (1.0 - np.exp(-t * 120.0))
        pan = 0.5 + RNG.uniform(-0.22, 0.22)
        lane = np.zeros((length, 2), dtype=np.float64)
        lane[:, 0] = tone * envelope * (1.0 - pan)
        lane[:, 1] = tone * envelope * pan
        add_wrapped(out, int(when * SR), lane * level)
    return out


def pulse_layer(total: int, freq: float, bpm: float, level: float) -> np.ndarray:
    """A sub heartbeat, more felt than heard. Beats divide the loop exactly so
    the pulse never stumbles at the seam."""
    seconds = total / SR
    beats = max(1, round(seconds * bpm / 60.0))
    beat_len = total // beats
    length = int(0.5 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    thump = np.sin(2.0 * math.pi * freq * t) * np.exp(-t * 9.0) * (1.0 - np.exp(-t * 200.0))
    out = np.zeros((total, 2), dtype=np.float64)
    lane = np.stack([thump, thump], axis=1)
    for beat in range(beats):
        add_wrapped(out, beat * beat_len, lane * level)
    return out


def air_layer(total: int, level: float) -> np.ndarray:
    """Darkened noise, barely present - the room the music sits in."""
    out = np.zeros((total, 2), dtype=np.float64)
    for side in (0, 1):
        x = RNG.normal(0.0, 1.0, total)
        a = 0.985
        kernel = (1.0 - a) * (a ** np.arange(512, dtype=np.float64))
        dark = np.convolve(x, kernel, mode="same")
        seconds = total / SR
        t = np.arange(total, dtype=np.float64) / SR
        swell = 0.7 + 0.3 * np.sin(2.0 * math.pi * 2.0 * t / seconds + side * 1.7)
        out[:, side] = dark * swell
    return out * level


def master(layers: list[np.ndarray], total: int) -> np.ndarray:
    mix = np.zeros((total, 2), dtype=np.float64)
    for layer in layers:
        mix += layer
    mix -= mix.mean(axis=0, keepdims=True)
    peak = float(np.max(np.abs(mix)))
    if peak > 1e-9:
        mix *= 0.5 / peak
    return make_seamless(mix, cross_ms=120.0)


# ---------------------------------------------------------------------------
# The pieces. One mode each; the same quiet language in four colours.
# ---------------------------------------------------------------------------

def cargo_music(seconds: float = 72.0) -> np.ndarray:
    """A aeolian, low and dutiful: the shift as it wants to be seen."""
    total = int(seconds * SR)
    chords = [[45, 52, 57, 60], [41, 48, 53, 57], [43, 50, 55, 59], [40, 47, 52, 55]]
    return master([
        drone_layer(total, [hz(33), hz(45)], 0.20),
        pad_layer(total, chords, seconds / len(chords), 0.85, [1.0, 0.34, 0.14, 0.06], 6.0),
        sparse_notes(total, [57, 60, 62, 64, 67, 69], 7.5, 4.5, 0.26, 1.5),
        pulse_layer(total, hz(33), 52.0, 0.16),
        air_layer(total, 0.05),
    ], total)


def growth_music(seconds: float = 72.0) -> np.ndarray:
    """D dorian, the one warm mode on the ship: things are growing, after all."""
    total = int(seconds * SR)
    chords = [[50, 57, 62, 65], [43, 50, 55, 59], [50, 57, 62, 66], [45, 52, 57, 60]]
    return master([
        drone_layer(total, [hz(38), hz(50)], 0.16),
        pad_layer(total, chords, seconds / len(chords), 0.85, [1.0, 0.38, 0.16, 0.08], 9.0),
        sparse_notes(total, [62, 64, 65, 69, 71, 74], 5.0, 1.8, 0.24, 1.2),
        air_layer(total, 0.06),
    ], total)


def holding_music(seconds: float = 72.0) -> np.ndarray:
    """B aeolian, austere: rows of doors, and the quiet of what is behind them."""
    total = int(seconds * SR)
    chords = [[47, 54, 59, 62], [43, 50, 55, 59], [50, 57, 62], [40, 47, 54, 59]]
    return master([
        drone_layer(total, [hz(35), hz(47)], 0.20),
        pad_layer(total, chords, seconds / len(chords), 0.80, [1.0, 0.30, 0.12], 5.0),
        sparse_notes(total, [59, 62, 64, 66, 69, 71], 9.0, 5.5, 0.24, 2.0),
        air_layer(total, 0.08),
    ], total)


def finale_music(seconds: float = 48.0) -> np.ndarray:
    """Two chords and a heartbeat: the decision, holding still."""
    total = int(seconds * SR)
    chords = [[45, 52, 57, 59], [41, 48, 53, 57]]
    return master([
        drone_layer(total, [hz(33), hz(40)], 0.13),
        pad_layer(total, chords, seconds / len(chords), 1.00, [1.0, 0.32, 0.13], 7.0),
        sparse_notes(total, [69, 72, 74, 76], 11.0, 6.0, 0.16, 1.0),
        pulse_layer(total, hz(33), 40.0, 0.13),
        air_layer(total, 0.07),
    ], total)


# ---------------------------------------------------------------------------
# What a renderer without ears can still refuse to ship.
# ---------------------------------------------------------------------------

def verify(name: str, samples: np.ndarray) -> None:
    peak = float(np.max(np.abs(samples)))
    rms = float(np.sqrt(np.mean(samples ** 2)))
    rms_db = 20.0 * math.log10(max(rms, 1e-12))
    dc = float(np.max(np.abs(samples.mean(axis=0))))

    mono = samples.mean(axis=1)
    spectrum = np.abs(np.fft.rfft(mono))
    freqs = np.fft.rfftfreq(mono.shape[0], 1.0 / SR)
    energy = spectrum ** 2
    centroid = float((freqs * energy).sum() / max(energy.sum(), 1e-12))
    high_share = float(energy[freqs > 5000.0].sum() / max(energy.sum(), 1e-12))

    stereo_rms = float(np.sqrt(np.mean(samples ** 2)))
    mono_rms = float(np.sqrt(np.mean(mono ** 2)))
    mono_ratio = mono_rms / max(stereo_rms, 1e-12)

    seam = float(np.max(np.abs(samples[: int(0.12 * SR)] - samples[-int(0.12 * SR):])))

    low_share = float(energy[(freqs >= 20.0) & (freqs < 120.0)].sum() / max(energy.sum(), 1e-12))
    mid_share = float(energy[(freqs >= 120.0) & (freqs < 1000.0)].sum() / max(energy.sum(), 1e-12))

    print("  %-18s peak %.3f  rms %6.1f dB  centroid %5.0f Hz  low %4.1f%%  mid %4.1f%%  mono %.2f  seam %.5f" % (
        name, peak, rms_db, centroid, low_share * 100.0, mid_share * 100.0, mono_ratio, seam,
    ))
    assert peak <= 0.55, "%s: peak %.3f too hot" % (name, peak)
    assert -34.0 <= rms_db <= -14.0, "%s: rms %.1f dB outside the quiet-bed window" % (name, rms_db)
    assert dc < 1e-3, "%s: dc offset %.5f" % (name, dc)
    assert centroid < 900.0, "%s: centroid %.0f Hz - too bright for an under-reading bed" % (name, centroid)
    assert high_share < 0.02, "%s: %.1f%% energy above 5 kHz" % (name, high_share * 100.0)
    assert mono_ratio > 0.7, "%s: collapses in mono (%.2f)" % (name, mono_ratio)
    assert seam < 1e-6, "%s: loop seam is audible (%.6f)" % (name, seam)
    # Laptop speakers reproduce almost nothing below ~150 Hz. A piece that
    # keeps most of its energy down there is inaudible on the machines most
    # players actually own - the first render of this score made exactly that
    # mistake, at 87%% below 120 Hz.
    assert low_share <= 0.55, "%s: %.0f%%%% of energy below 120 Hz - silent on laptops" % (name, low_share * 100.0)
    assert mid_share >= 0.40, "%s: only %.0f%%%% in 120-1000 Hz - the audible band is empty" % (name, mid_share * 100.0)


def main() -> int:
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    pieces = [
        ("cargo_music.ogg", cargo_music()),
        ("growth_music.ogg", growth_music()),
        ("holding_music.ogg", holding_music()),
        ("finale_music.ogg", finale_music()),
    ]
    print("rendering %d pieces:" % len(pieces))
    for name, samples in pieces:
        verify(name, samples)
        wav_path = AUDIO_DIR / (Path(name).stem + ".wav")
        ogg_path = AUDIO_DIR / name
        write_wav(wav_path, samples)
        encode_ogg(wav_path, ogg_path)
        wav_path.unlink()
        print("  OK %s (%.0f KB)" % (name, ogg_path.stat().st_size / 1024.0))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
