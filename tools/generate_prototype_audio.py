#!/usr/bin/env python3
"""Offline original audio for Project Forge: the one-shots, and the record of
the beds. Synthesised with numpy; no samples, nothing scraped.

Two halves live here and only one of them still writes into the game:

  SFX   (the default; --sfx-only says it out loud)
        assets/audio/*.wav - every cue the game plays, re-voiced for laptop
        speakers in studio review round 3 (R3-10, and R3-08's commit). Each
        job draws from its own seeded RNG, so re-rendering one cue changes
        no other; each is pinned by its loudest 50-ms RMS to the level in
        assets/audio/sfx_levels.json (the table tools/audio_metrics.py
        gates); and each passes the band rule the score generator uses:
        at most 55% of its energy under 120 Hz and at least 40% in
        120-1000 Hz (verify_sfx; an exception is argued at its job).
  BEDS  (--beds)
        the ambiences and tension beds. The music is LOCKED - every
        assets/audio/*.ogg stays byte-identical - so --beds renders into
        build/audio_beds/ and this tool can no longer write an .ogg into the
        game. The bed code stays as the record of how the locked files were
        made; it burns the RNG draws the retired sine cues took before it,
        so the noise is the realisation the locked files were rendered
        from (the Ogg bytes never match anyway, see encode_ogg). Either way
        the run ends by checking that no .ogg under assets/audio changed.
"""

from __future__ import annotations

import argparse
import hashlib
import math
import subprocess
import sys
import wave
import zlib
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
AUDIO_DIR = ROOT / "assets" / "audio"
BEDS_DIR = ROOT / "build" / "audio_beds"
SR = 44100
# The beds' stream. The SFX no longer touch it (see job_rng).
RNG = np.random.default_rng(20260719)

sys.path.insert(0, str(ROOT / "tools"))
from audio_metrics import band_shares, load_levels, loudest_rms50_db  # noqa: E402


def write_wav(path: Path, samples: np.ndarray, sample_rate: int = SR) -> None:
    data = np.clip(samples, -1.0, 1.0)
    if data.ndim == 1:
        data = np.stack([data, data], axis=1)
    pcm = (data * 32767.0).astype(np.int16)
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(pcm.shape[1])
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm.tobytes())


def encode_ogg(wav_path: Path, ogg_path: Path) -> None:
    # NOTE: OGG output is not byte-reproducible - libvorbis varies the container
    # between runs even for identical input, so regenerating audio always shows a
    # diff. The decoded samples are bit-identical; compare those, not the files.
    cmd = [
        "ffmpeg",
        "-y",
        "-i",
        str(wav_path),
        "-c:a",
        "libvorbis",
        "-q:a",
        "4",
        str(ogg_path),
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def fade_edges(samples: np.ndarray, fade_ms: float = 40.0) -> np.ndarray:
    n = samples.shape[0]
    fade = max(1, int(SR * fade_ms / 1000.0))
    env = np.ones(n, dtype=np.float64)
    ramp = np.linspace(0.0, 1.0, fade, endpoint=True)
    env[:fade] = ramp
    env[-fade:] = ramp[::-1]
    if samples.ndim == 2:
        return samples * env[:, None]
    return samples * env


def make_seamless(samples: np.ndarray, cross_ms: float = 80.0) -> np.ndarray:
    """Equal-power crossfade ends for loopable beds."""
    n = samples.shape[0]
    cross = max(2, int(SR * cross_ms / 1000.0))
    if cross * 2 >= n:
        return samples
    out = samples.copy()
    t = np.linspace(0.0, math.pi / 2.0, cross, endpoint=True)
    fade_in = np.sin(t) ** 2
    fade_out = np.cos(t) ** 2
    if out.ndim == 2:
        head = out[:cross]
        tail = out[-cross:]
        blended = head * fade_in[:, None] + tail * fade_out[:, None]
        out[:cross] = blended
        out[-cross:] = blended
    else:
        blended = out[:cross] * fade_in + out[-cross:] * fade_out
        out[:cross] = blended
        out[-cross:] = blended
    return out


def soft_noise(n: int, color: float = 0.0, rng: np.random.Generator | None = None) -> np.ndarray:
    x = (RNG if rng is None else rng).normal(0.0, 1.0, n)
    if color <= 0.0:
        return x
    # IIR-ish darkening via cumulative exponential weights (vectorized).
    a = float(np.clip(color, 0.0, 0.99))
    kernel_len = min(n, max(8, int(-math.log(0.01) / max(1e-6, (1.0 - a)))))
    k = (1.0 - a) * (a ** np.arange(kernel_len, dtype=np.float64))
    y = np.convolve(x, k, mode="same")
    return y


def settle_rms(samples: np.ndarray, target_db: float, peak_ceiling: float = 0.45) -> np.ndarray:
    """Scale to a target loudness with a peak safety. Ambience is a floor for
    the score to stand on, so it is pinned by RMS - peak normalising a bed
    makes its loudness a lottery drawn by whichever transient is tallest."""
    rms = float(np.sqrt(np.mean(samples ** 2)))
    if rms < 1e-9:
        return samples
    scaled = samples * (10.0 ** (target_db / 20.0) / rms)
    peak = float(np.max(np.abs(scaled)))
    if peak > peak_ceiling:
        scaled *= peak_ceiling / peak
    return scaled


def carve_band(samples: np.ndarray, lo: float = 140.0, hi: float = 700.0,
               depth_db: float = -18.0) -> np.ndarray:
    """Band-stop the music's register out of a bed. The score's pitches live
    between roughly 165 and 295 Hz; an ambience drone or noise plateau parked
    there beats against them a few hertz apart, which headphones read as a
    buzz riding the music. Circular FFT filtering keeps loop seams seamless.
    Applied BEFORE settle_rms so the target loudness is unchanged."""
    gain = 10.0 ** (depth_db / 20.0)
    n = samples.shape[0]
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    shape = np.ones(freqs.size)
    lo_edge, hi_edge = lo * 0.75, hi * 1.3
    for i, f in enumerate(freqs):
        if lo <= f <= hi:
            shape[i] = gain
        elif lo_edge < f < lo:
            x = (f - lo_edge) / (lo - lo_edge)
            shape[i] = 1.0 + (gain - 1.0) * 0.5 * (1.0 - math.cos(math.pi * x))
        elif hi < f < hi_edge:
            x = (f - hi) / (hi_edge - hi)
            shape[i] = gain + (1.0 - gain) * 0.5 * (1.0 - math.cos(math.pi * x))
    if samples.ndim == 1:
        return np.fft.irfft(np.fft.rfft(samples) * shape, n)
    carved = np.empty_like(samples)
    for channel in range(samples.shape[1]):
        carved[:, channel] = np.fft.irfft(np.fft.rfft(samples[:, channel]) * shape, n)
    return carved


def normalize_peak(samples: np.ndarray, peak: float = 0.55) -> np.ndarray:
    m = float(np.max(np.abs(samples)))
    if m < 1e-9:
        return samples
    return samples * (peak / m)


def cargo_ambience(duration: float = 60.0) -> np.ndarray:
    n = int(SR * duration)
    t = np.arange(n) / SR
    vent = soft_noise(n, 0.92) * 0.22
    belt = soft_noise(n, 0.85) * 0.02
    belt *= 0.85 + 0.15 * np.sin(2.0 * math.pi * 0.9 * t)
    hum_l = 0.05 * np.sin(2.0 * math.pi * 58.0 * t)
    hum_r = 0.05 * np.sin(2.0 * math.pi * 61.5 * t + 0.4)
    crowd = soft_noise(n, 0.97) * 0.04
    crowd *= 0.5 + 0.5 * np.sin(2.0 * math.pi * 0.11 * t + 1.2)
    left = vent * 0.9 + belt * 1.05 + hum_l + crowd * 0.8
    right = vent * 1.05 + belt * 0.9 + hum_r + crowd * 1.1
    stereo = np.stack([left, right], axis=1)
    stereo = make_seamless(stereo, 120.0)
    stereo = carve_band(stereo)
    return settle_rms(stereo, -27.0)


def growth_ambience(duration: float = 60.0) -> np.ndarray:
    """Growth Ring B. Ballast hum off the grow lights, water moving somewhere
    under it, irrigation ticking on its cycle, and the cold return line dripping
    where it should not be. Deliberately steadier and higher than the cargo bay -
    this room is being kept alive on purpose."""
    n = int(SR * duration)
    t = np.arange(n) / SR

    # Two light banks slightly out of tune with each other, so the hum beats.
    hum_l = 0.055 * np.sin(2.0 * math.pi * 100.0 * t) + 0.026 * np.sin(2.0 * math.pi * 200.0 * t + 0.3)
    hum_r = 0.055 * np.sin(2.0 * math.pi * 100.6 * t + 0.5) + 0.026 * np.sin(2.0 * math.pi * 201.2 * t)

    # Solution moving through the manifolds.
    flow = soft_noise(n, 0.90) * 0.115
    flow *= 0.80 + 0.20 * np.sin(2.0 * math.pi * 0.07 * t)

    # Emitters pulsing on their cycle.
    ticks = np.zeros(n)
    tick_len = int(SR * 0.014)
    tick_env = np.exp(-np.linspace(0.0, 9.0, tick_len))
    for start in range(int(SR * 0.6), n - tick_len, int(SR * 4.0)):
        ticks[start:start + tick_len] += tick_env * 0.42

    # The cold return line. Irregular on purpose: a regular drip reads as music.
    drips = np.zeros(n)
    drip_len = int(SR * 0.055)
    drip_env = np.exp(-np.linspace(0.0, 13.0, drip_len))
    drip_tone = np.sin(2.0 * math.pi * 780.0 * np.arange(drip_len) / SR)
    pos = int(SR * 2.1)
    while pos < n - drip_len:
        drips[pos:pos + drip_len] += drip_env * drip_tone * 0.30
        pos += int(SR * (2.2 + 2.4 * float(RNG.random())))

    left = hum_l + flow * 1.02 + ticks * 0.85 + drips * 1.05
    right = hum_r + flow * 0.95 + ticks * 1.05 + drips * 0.80
    stereo = np.stack([left, right], axis=1)
    stereo = make_seamless(stereo, 120.0)
    stereo = carve_band(stereo)
    return settle_rms(stereo, -28.5)


def holding_ambience(duration: float = 60.0) -> np.ndarray:
    """Block G. Cell fans on a slow beat, a shutter cycling somewhere down the
    row, and the tick of a cold archive drive. Colder and emptier than either
    earlier room - nothing in here is being grown, only kept."""
    n = int(SR * duration)
    t = np.arange(n) / SR

    fans = soft_noise(n, 0.94) * 0.15
    fans *= 0.82 + 0.18 * np.sin(2.0 * math.pi * 0.19 * t)
    room = 0.035 * np.sin(2.0 * math.pi * 84.0 * t) + 0.02 * np.sin(2.0 * math.pi * 126.0 * t + 0.6)

    # A shutter cycling down the row: a short slide, then a stop.
    shutter = np.zeros(n)
    slide_len = int(SR * 0.55)
    slide = soft_noise(slide_len, 0.55) * np.linspace(1.0, 0.15, slide_len) * 0.35
    stop_len = int(SR * 0.05)
    stop = np.exp(-np.linspace(0.0, 11.0, stop_len)) * 0.5
    for start in range(int(SR * 6.0), n - slide_len - stop_len, int(SR * 17.0)):
        shutter[start:start + slide_len] += slide
        shutter[start + slide_len:start + slide_len + stop_len] += stop

    # The archive drive. Regular, because a machine is the only honest thing here.
    drive = np.zeros(n)
    tick_len = int(SR * 0.006)
    tick_env = np.exp(-np.linspace(0.0, 7.0, tick_len))
    for start in range(0, n - tick_len, int(SR * 1.1)):
        drive[start:start + tick_len] += tick_env * 0.22

    left = fans * 1.05 + room + shutter * 0.9 + drive * 0.7
    right = fans * 0.92 + room + shutter * 1.05 + drive * 1.0
    stereo = np.stack([left, right], axis=1)
    stereo = make_seamless(stereo, 120.0)
    stereo = carve_band(stereo)
    return settle_rms(stereo, -33.0)


def tension_bed(duration: float, dense: bool) -> np.ndarray:
    n = int(SR * duration)
    t = np.arange(n) / SR
    pulse_hz = 1.35 if not dense else 1.9
    pulse = 0.5 + 0.5 * np.sin(2.0 * math.pi * pulse_hz * t)
    pulse = pulse**2.2
    base_hz = 55.0 if not dense else 48.0
    tone = np.sin(2.0 * math.pi * base_hz * t)
    if dense:
        tone += 0.55 * np.sin(2.0 * math.pi * (base_hz * 1.5) * t + 0.3)
        tone += 0.25 * np.sin(2.0 * math.pi * (base_hz * 2.0) * t + 0.7)
        rumble = soft_noise(n, 0.94) * 0.18
    else:
        tone += 0.3 * np.sin(2.0 * math.pi * (base_hz * 2.0) * t + 0.2)
        rumble = soft_noise(n, 0.96) * 0.08
    mono = (tone * 0.12 + rumble) * (0.35 + 0.65 * pulse)
    # Slight stereo spread
    delay = int(0.012 * SR)
    left = mono
    right = np.roll(mono, delay)
    stereo = np.stack([left, right], axis=1)
    stereo = make_seamless(stereo, 100.0)
    peak = 0.28 if not dense else 0.34
    return normalize_peak(stereo, peak)


def envelope(n: int, attack: float, release: float) -> np.ndarray:
    env = np.ones(n, dtype=np.float64)
    a = max(1, int(SR * attack))
    r = max(1, int(SR * release))
    env[:a] = np.linspace(0.0, 1.0, a, endpoint=True)
    env[-r:] = np.linspace(1.0, 0.0, r, endpoint=True)
    return env


# --------------------------------------------------------------- SFX toolkit
# Round-3 voices (R3-10, R3-08). What every cue below is built from: a
# BURST (noise in a band with a fast decay - a click, a slap, a scuff), a
# CHUNK (noise through a resonance - the body of a desk, a cork board, a
# door), MODES (damped sines - the ring of a struck plate, or a mallet note
# when the partials are harmonic). Components are unit-peak, so a job mixes
# them by the amplitude it writes, and the finished cue is pinned to the
# table's level by settle_rms50. The rules: nothing pitched off the score's
# A and E; the weight above 120 Hz, where a laptop speaker is.

SFX_SEED = 20260928


def job_rng(name: str) -> np.random.Generator:
    """One stream per cue. Re-rendering a cue then changes no other, and the
    beds' stream (RNG) is never touched by an SFX run."""
    return np.random.default_rng(SFX_SEED + zlib.crc32(name.encode("ascii")))


def samples_for(ms: float) -> int:
    return max(1, int(round(SR * ms / 1000.0)))


def decay(n: int, tau_ms: float, attack_ms: float = 0.0) -> np.ndarray:
    """exp(-t/tau), with an optional half-cosine attack so a body does not
    start with a sample-zero click of its own."""
    t = np.arange(n) / SR
    env = np.exp(-t / (tau_ms / 1000.0))
    a = int(SR * attack_ms / 1000.0)
    if a > 1:
        env[:a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    return env


def shape_spectrum(x: np.ndarray, gain) -> np.ndarray:
    """Filter by a magnitude curve gain(freqs) over a zero-padded FFT, so a
    short burst does not wrap around on itself."""
    n = x.size
    m = 1 << max(8, int(math.ceil(math.log2(2 * n))))
    freqs = np.fft.rfftfreq(m, 1.0 / SR)
    return np.fft.irfft(np.fft.rfft(x, m) * gain(freqs), m)[:n]


def band_gain(lo: float, hi: float, skirt_octaves: float = 0.4):
    """A pass band with raised-cosine skirts - nothing brick-wall, which rings."""
    def gain(f: np.ndarray) -> np.ndarray:
        g = np.zeros_like(f)
        lo_edge, hi_edge = lo * 2.0 ** -skirt_octaves, hi * 2.0 ** skirt_octaves
        g[(f >= lo) & (f <= hi)] = 1.0
        rise = (f > lo_edge) & (f < lo)
        g[rise] = 0.5 - 0.5 * np.cos(np.pi * (f[rise] - lo_edge) / (lo - lo_edge))
        fall = (f > hi) & (f < hi_edge)
        g[fall] = 0.5 + 0.5 * np.cos(np.pi * (f[fall] - hi) / (hi_edge - hi))
        return g
    return gain


def resonance_gain(f0: float, q: float):
    """A two-pole resonance's magnitude: 1 at f0, -3 dB at f0 +- f0 / (2 q)."""
    def gain(f: np.ndarray) -> np.ndarray:
        safe = np.maximum(f, 1e-6)
        return 1.0 / np.sqrt(1.0 + (q * (safe / f0 - f0 / safe)) ** 2)
    return gain


def burst(ms: float, tau_ms: float, lo: float, hi: float, rng: np.random.Generator,
          attack_ms: float = 0.0) -> np.ndarray:
    n = samples_for(ms)
    x = shape_spectrum(rng.normal(0.0, 1.0, n), band_gain(lo, hi)) * decay(n, tau_ms, attack_ms)
    return normalize_peak(x, 1.0)


def chunk(ms: float, tau_ms: float, f0: float, q: float, rng: np.random.Generator,
          attack_ms: float = 1.0) -> np.ndarray:
    n = samples_for(ms)
    x = shape_spectrum(rng.normal(0.0, 1.0, n), resonance_gain(f0, q)) * decay(n, tau_ms, attack_ms)
    return normalize_peak(x, 1.0)


def modes(ms: float, parts, attack_ms: float = 0.3) -> np.ndarray:
    """Damped sines, (hz, amplitude, tau_ms) each."""
    n = samples_for(ms)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for hz, amp, tau in parts:
        out += amp * np.sin(2.0 * math.pi * hz * t) * decay(n, tau, attack_ms)
    return normalize_peak(out, 1.0)


def swept_chunk(ms: float, f_start: float, f_end: float, q: float, rng: np.random.Generator) -> np.ndarray:
    """Noise through a resonance whose centre glides: air through a gap that
    opens or closes. A Chamberlin state-variable filter run sample by
    sample - a few thousand samples, so the loop is nothing. Two sections
    in series: one pole pair falls only 6 dB an octave and lets a fifth of
    the energy through as hiss above 1 kHz; two keep the air in its body."""
    n = samples_for(ms)
    y = rng.normal(0.0, 1.0, n)
    damp = 1.0 / q
    for _section in range(2):
        x, y = y, np.zeros(n)
        low = band = 0.0
        for i in range(n):
            hz = f_start + (f_end - f_start) * i / max(1, n - 1)
            f = 2.0 * math.sin(math.pi * hz / SR)
            low += f * band
            high = x[i] - low - damp * band
            band += f * high
            y[i] = band
    return normalize_peak(y, 1.0)


def place(out: np.ndarray, at_ms: float, seg: np.ndarray, amp: float = 1.0) -> None:
    i0 = int(round(SR * at_ms / 1000.0))
    i1 = min(out.size, i0 + seg.size)
    if i1 > i0:
        out[i0:i1] += amp * seg[: i1 - i0]


def mallet(hz: float, ms: float, tau_ms: float, rng: np.random.Generator, bright: float = 0.28) -> np.ndarray:
    """A soft mallet note: the fundamental, a quieter octave, a hint of the
    twelfth, and the felt's thup. The callers pick A and E only."""
    out = modes(ms, [(hz, 1.0, tau_ms), (2.0 * hz, bright, tau_ms * 0.45), (3.01 * hz, bright * 0.4, tau_ms * 0.25)],
                attack_ms=2.5)
    place(out, 0.0, burst(6.0, 1.5, 600.0, 2400.0, rng), 0.12)
    return normalize_peak(out, 1.0)


def tail_fade(samples: np.ndarray, ms: float = 4.0) -> np.ndarray:
    """A short fade at the very end. Every voice decays on its own; this only
    guarantees the last sample is zero, so the loop point of a QOA block
    never carries a step."""
    n = min(samples.size, samples_for(ms))
    out = samples.copy()
    out[-n:] *= np.linspace(1.0, 0.0, n)
    return out


def settle_rms50(samples: np.ndarray, target_db: float) -> np.ndarray:
    """Pin the loudest 50-ms RMS - the measure tools/audio_metrics.py gates -
    to the table's level. Refuses to clip rather than limit: a limited cue
    would pass the meter at a loudness the table does not say."""
    have = loudest_rms50_db(samples, SR)
    scaled = samples * 10.0 ** ((target_db - have) / 20.0)
    peak = float(np.max(np.abs(scaled)))
    assert peak <= 0.95, "peak %.3f at %.1f dB - too spiky for its level; soften the click" % (peak, target_db)
    return scaled


# ---------------------------------------------------------------- SFX voices

def footstep(variant: float, rng: np.random.Generator) -> np.ndarray:
    """A boot on deck plate: a 5-ms heel click (1-3 kHz) over a short plate
    ring (250-500 Hz), and the sole's scuff under both. The old step was a
    95-Hz body a laptop cannot play; this one has the same weight where the
    speaker is. variant 0/1 detunes the plate a little, so left and right
    differ the way two panels of the same deck do."""
    out = np.zeros(samples_for(95.0))
    shift = 1.0 + 0.045 * variant
    # The heel lands 2 ms before the plate answers, so the click is heard as
    # an edge and not folded into the ring's first cycle.
    place(out, 0.0, burst(5.0, 1.1, 1000.0, 3000.0, rng), 0.85)
    place(out, 0.0, burst(28.0, 7.0, 300.0, 2200.0, rng, attack_ms=0.5), 0.16)
    place(out, 2.0, modes(85.0, [(318.0 * shift, 1.0, 26.0), (402.0 * shift, 0.6, 21.0),
                                 (476.0 * shift, 0.42, 17.0), (262.0 / shift, 0.3, 30.0)]), 0.9)
    return out


def board_tick(rng: np.random.Generator) -> np.ndarray:
    """Moving the board's focus (and the title's rows): a dry tick with a
    400-900 Hz body. The old click kept its energy at 3-20 kHz; the body
    now carries the level and the tick is only its edge."""
    out = np.zeros(samples_for(30.0))
    place(out, 0.0, burst(3.0, 0.7, 2000.0, 6000.0, rng), 0.5)
    place(out, 0.3, modes(28.0, [(640.0, 1.0, 5.5), (860.0, 0.5, 3.5), (430.0, 0.35, 6.0)]), 0.9)
    return out


def ui_move(rng: np.random.Generator) -> np.ndarray:
    """The lightest tick in the set - a row move on the report, the final
    choice and the pause menu. board_tick's small cousin, shorter and
    duller, so a held key does not chatter."""
    out = np.zeros(samples_for(18.0))
    place(out, 0.0, burst(2.0, 0.5, 2500.0, 6500.0, rng), 0.4)
    place(out, 0.2, modes(17.0, [(560.0, 1.0, 3.8), (740.0, 0.45, 2.6)]), 0.9)
    return out


def ui_arm(rng: np.random.Generator) -> np.ndarray:
    """Arming: a tick, then a higher one 26 ms later - a switch gone over
    its centre. The report's first ENTER and the pause menu's R."""
    out = np.zeros(samples_for(60.0))
    place(out, 0.0, burst(3.0, 0.7, 2000.0, 6000.0, rng), 0.45)
    place(out, 0.3, modes(30.0, [(520.0, 1.0, 6.0), (700.0, 0.4, 4.0)]), 0.8)
    place(out, 26.0, burst(2.5, 0.6, 2500.0, 7000.0, rng), 0.4)
    place(out, 26.3, modes(32.0, [(780.0, 1.0, 5.0), (1040.0, 0.35, 3.0)]), 0.9)
    return out


def ui_refuse(rng: np.random.Generator) -> np.ndarray:
    """A locked door, a refused press: two dull knocks through a 300-Hz body
    and no bright edge at all - the one UI sound that is not a click, so it
    cannot be mistaken for the key having worked."""
    out = np.zeros(samples_for(110.0))
    place(out, 0.0, chunk(30.0, 8.0, 300.0, 4.0, rng), 1.0)
    place(out, 0.0, modes(40.0, [(150.0, 1.0, 12.0)]), 0.25)
    place(out, 52.0, chunk(30.0, 7.0, 268.0, 4.0, rng), 0.8)
    place(out, 52.0, modes(40.0, [(150.0, 1.0, 11.0)]), 0.2)
    return out


def board_pin(rng: np.random.Generator) -> np.ndarray:
    """Evidence onto cork: the pin's push-in click, a cork body at 400-900 Hz
    and a short wooden tock under it. The board's one satisfying act, so it
    has more body than any tick."""
    out = np.zeros(samples_for(85.0))
    place(out, 0.0, burst(3.0, 0.9, 2500.0, 6000.0, rng), 0.5)
    place(out, 0.0, burst(14.0, 4.0, 300.0, 1400.0, rng, attack_ms=0.4), 0.3)
    place(out, 0.6, modes(80.0, [(540.0, 1.0, 11.0), (760.0, 0.55, 8.0), (1180.0, 0.22, 5.0)]), 0.85)
    place(out, 2.0, modes(70.0, [(268.0, 1.0, 14.0)]), 0.35)
    return out


def ui_open(rng: np.random.Generator) -> np.ndarray:
    """A panel arriving: a breath of air through a gap that opens - noise
    through a resonance gliding 420 -> 820 Hz - with the faintest latch
    tick at the start. The old one lived at 14-20 kHz, which is nowhere."""
    n = samples_for(100.0)
    t = np.arange(n) / SR
    air = swept_chunk(100.0, 420.0, 820.0, 3.0, rng) * np.sin(np.pi * t / t[-1]) ** 1.3
    out = normalize_peak(air, 1.0)
    place(out, 0.0, burst(2.0, 0.5, 2000.0, 5000.0, rng), 0.25)
    return out


def ui_close(rng: np.random.Generator) -> np.ndarray:
    """The panel leaving: the same air gliding down, 820 -> 420 Hz, quick to
    rise and slower to go, and the latch tick at the end where it seats."""
    n = samples_for(100.0)
    t = np.arange(n) / SR
    env = np.minimum(1.0, t / 0.012) * np.exp(-t / 0.032)
    out = normalize_peak(swept_chunk(100.0, 820.0, 420.0, 3.0, rng) * env, 1.0)
    place(out, 78.0, burst(2.0, 0.5, 2000.0, 5000.0, rng), 0.45)
    place(out, 78.2, modes(20.0, [(600.0, 1.0, 3.5)]), 0.5)
    return out


def commit(rng: np.random.Generator) -> np.ndarray:
    """The stamp (R3-08 step 1): a 4-ms click (the mechanism), a 15-ms paper
    slap at 1.5-4 kHz, a 30-ms chunk of noise through a 220-320 Hz
    resonance (the desk under the paper), and a small return tick 40 ms
    later - dead stop. Its weight sits above 120 Hz on purpose: the old
    stamp put 88% of itself below that line and no laptop ever played it."""
    out = np.zeros(samples_for(95.0))
    place(out, 0.0, burst(4.0, 1.0, 1500.0, 6000.0, rng), 0.9)
    place(out, 1.0, burst(15.0, 4.0, 1500.0, 4000.0, rng, attack_ms=0.8), 0.55)
    place(out, 2.5, chunk(30.0, 9.0, 268.0, 2.7, rng, attack_ms=1.5), 1.0)
    place(out, 2.5, modes(60.0, [(165.0, 1.0, 22.0)]), 0.18)
    place(out, 40.0, burst(2.0, 0.5, 3000.0, 8000.0, rng), 0.35)
    return out


def commit_heavy(rng: np.random.Generator) -> np.ndarray:
    """Filing the report and the final decision: the same stamp on a heavier
    desk. A longer, lower chunk (180-250 Hz), the slap a shade longer, and
    a metal latch ringing at 620 Hz when the drawer seats. Still short,
    still quiet - the same family one size up."""
    out = np.zeros(samples_for(210.0))
    place(out, 0.0, burst(4.0, 1.1, 1500.0, 6000.0, rng), 0.95)
    place(out, 1.0, burst(20.0, 5.0, 1500.0, 4000.0, rng, attack_ms=0.8), 0.6)
    place(out, 2.5, chunk(50.0, 14.0, 212.0, 2.5, rng, attack_ms=1.5), 1.0)
    place(out, 2.5, modes(90.0, [(140.0, 1.0, 34.0)]), 0.22)
    place(out, 92.0, burst(2.5, 0.6, 2500.0, 7000.0, rng), 0.45)
    place(out, 92.3, modes(110.0, [(620.0, 1.0, 24.0), (1240.0, 0.3, 10.0)]), 0.4)
    return out


def clue_acquired(rng: np.random.Generator) -> np.ndarray:
    """Evidence added: two soft mallet notes, A4 then E5, 55 ms apart, in the
    score's key (the old glide swept 520-1240 Hz through every note there
    is). A notification - heard, not announced."""
    out = np.zeros(samples_for(330.0))
    place(out, 0.0, mallet(440.0, 300.0, 105.0, rng), 0.8)
    place(out, 55.0, mallet(659.26, 270.0, 95.0, rng), 1.0)
    return out


def board_ready(rng: np.random.Generator) -> np.ndarray:
    """The report can be filed: a three-note rise, A3 E4 A4, on the same
    mallet, then a page settling. The old chord was G B D - a key the
    score never visits."""
    out = np.zeros(samples_for(520.0))
    place(out, 0.0, mallet(220.0, 420.0, 150.0, rng, bright=0.32), 0.85)
    place(out, 70.0, mallet(329.63, 400.0, 140.0, rng), 0.9)
    place(out, 140.0, mallet(440.0, 380.0, 135.0, rng), 1.0)
    place(out, 150.0, burst(70.0, 22.0, 800.0, 3000.0, rng, attack_ms=6.0), 0.07)
    return out


def warning(rng: np.random.Generator) -> np.ndarray:
    """The klaxon. The prototype's voice, kept: a thump and three 980-Hz
    beeps - off the score's key on purpose, an alarm should not sit inside
    the music. Round 3 only sets its level (sfx_levels.json)."""
    duration = 0.7
    n = int(SR * duration)
    t = np.arange(n) / SR
    thump = soft_noise(n, 0.9, rng) * np.exp(-12.0 * t)
    thump += 0.55 * np.sin(2.0 * math.pi * 70.0 * t) * np.exp(-10.0 * t)
    alarm = np.zeros(n, dtype=np.float64)
    for k in range(3):
        start = 0.18 + 0.12 * k
        i0 = int(start * SR)
        length = int(0.08 * SR)
        i1 = min(n, i0 + length)
        seg_t = np.arange(i1 - i0) / SR
        beep = np.sin(2.0 * math.pi * 980.0 * seg_t) * np.exp(-20.0 * seg_t)
        alarm[i0:i1] += beep * 0.55
    out = thump * 0.9 + alarm
    out *= envelope(n, 0.002, 0.1)
    return fade_edges(out, 10.0)


# Every one-shot the game plays, by the file name the code loads. stamp.wav
# is not here on purpose: R3-08 retires main.gd's stamp one-shot, and the
# shipped file stays frozen until that call goes (sfx_levels.json marks it
# deprecated).
SFX_JOBS = [
    ("footstep_a", lambda rng: footstep(0.0, rng)),
    ("footstep_b", lambda rng: footstep(1.0, rng)),
    ("board_tick", board_tick),
    ("board_pin", board_pin),
    ("ui_open", ui_open),
    ("ui_close", ui_close),
    ("ui_move", ui_move),
    ("ui_arm", ui_arm),
    ("ui_refuse", ui_refuse),
    ("commit", commit),
    ("commit_heavy", commit_heavy),
    ("clue_acquired", clue_acquired),
    ("board_ready", board_ready),
    ("warning", warning),
]
# time_advance.wav is commit.wav under the name main.tscn's TimeAdvanceCue
# still loads, so the commit voice plays today; delete the alias when R3-08
# points the node at commit.wav.
SFX_ALIASES = {"time_advance": "commit"}
# The band rule, per cue: (most of the energy allowed under 120 Hz, least
# required in 120-1000 Hz). The score generator's numbers, and no cue above
# has needed an exception.
BAND_LIMITS = {"default": (0.55, 0.40)}


def verify_sfx(name: str, samples: np.ndarray, target_db: float) -> None:
    low_max, mid_min = BAND_LIMITS.get(name, BAND_LIMITS["default"])
    peak = float(np.max(np.abs(samples)))
    rms50 = loudest_rms50_db(samples, SR)
    shares = band_shares(samples, SR)
    print("  %-14s %4.0f ms  peak %.3f  rms50 %6.1f dB  centroid %5.0f Hz  low %4.1f%%  mid %4.1f%%  hi %4.1f%%  air %4.1f%%" % (
        name, 1000.0 * samples.size / SR, peak, rms50, shares["centroid"],
        shares["low"] * 100.0, shares["mid"] * 100.0, shares["high"] * 100.0, shares["air"] * 100.0))
    assert samples.size <= SR, "%s: %.2f s - a cue, not a bed" % (name, samples.size / SR)
    assert peak <= 0.95, "%s: peak %.3f" % (name, peak)
    # No DC test here: a cue a few cycles long has a mean of its own. What a
    # DC test guards against in a bed - a step - can only be at the end.
    assert abs(float(samples[-1])) < 1e-4, "%s: ends on a step (%.4f)" % (name, samples[-1])
    assert abs(rms50 - target_db) < 0.05, "%s: rms50 %.2f dB, table says %.2f" % (name, rms50, target_db)
    # Laptop speakers reproduce almost nothing below ~150 Hz (see the score
    # generator); a cue that keeps its weight down there is silent on the
    # machines most players own.
    assert shares["low"] <= low_max, "%s: %.0f%% of energy below 120 Hz - silent on laptops" % (name, shares["low"] * 100.0)
    assert shares["mid"] >= mid_min, "%s: only %.0f%% in 120-1000 Hz - the audible band is empty" % (name, shares["mid"] * 100.0)


def render_sfx() -> None:
    levels = load_levels()["cues"]
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    print("SFX -> %s (levels from sfx_levels.json; band rule <= %.0f%% under 120 Hz, >= %.0f%% in 120-1000 Hz)" % (
        AUDIO_DIR.relative_to(ROOT).as_posix(), BAND_LIMITS["default"][0] * 100.0, BAND_LIMITS["default"][1] * 100.0))
    rendered: dict[str, np.ndarray] = {}
    for name, voice in SFX_JOBS:
        rendered[name] = tail_fade(voice(job_rng(name)))
    for name, source in SFX_ALIASES.items():
        rendered[name] = rendered[source]
    for name, samples in rendered.items():
        samples = settle_rms50(samples, float(levels[name]["file_db"]))
        verify_sfx(name, samples, float(levels[name]["file_db"]))
        write_wav(AUDIO_DIR / (name + ".wav"), samples)


def _burn_legacy_draws() -> None:
    """The 2026-08 run rendered time_advance (two noise clangs of 0.12 s) and
    warning (0.7 s of thump) between the tension beds and the growth ring,
    all from the shared stream. Those cues are re-voiced on their own
    streams now; taking the same draws here keeps growth_ambience and
    holding_ambience the realisation the locked files were rendered from."""
    for n in (int(0.12 * SR), int(0.12 * SR), int(0.7 * SR)):
        RNG.normal(0.0, 1.0, n)


def render_beds() -> None:
    """The record of the locked beds. Written under build/, never over the
    shipped .ogg files."""
    BEDS_DIR.mkdir(parents=True, exist_ok=True)
    print("BEDS -> %s (the shipped .ogg files are locked and are not touched)" % BEDS_DIR.relative_to(ROOT).as_posix())
    jobs = [
        ("cargo_ambience.ogg", cargo_ambience(60.0)),
        ("tension_low.ogg", tension_bed(45.0, dense=False)),
        ("tension_high.ogg", tension_bed(45.0, dense=True)),
    ]
    _burn_legacy_draws()
    jobs += [
        ("growth_ambience.ogg", growth_ambience(60.0)),
        ("holding_ambience.ogg", holding_ambience(60.0)),
    ]
    for name, samples in jobs:
        if name.endswith("_ambience.ogg"):
            rms_db = 20.0 * math.log10(max(float(np.sqrt(np.mean(samples ** 2))), 1e-9))
            # The score's own generator holds music at or under -14 dB RMS and
            # in practice near -19; a bed within a few dB of that is not a
            # floor, it is a rival. The founder heard exactly that.
            assert rms_db <= -25.0, "%s: %.1f dB RMS - loud enough to fight the score" % (name, rms_db)
            mono = samples.mean(axis=1) if samples.ndim > 1 else samples
            spectrum = np.abs(np.fft.rfft(mono)) ** 2
            freqs = np.fft.rfftfreq(mono.size, 1.0 / SR)
            share = float(spectrum[(freqs >= 140.0) & (freqs < 700.0)].sum() / (spectrum.sum() or 1.0))
            # The score's pitches live in this register; a bed may only pass
            # through it, never sit in it. See carve_band.
            assert share <= 0.10, "%s: %.0f%% of energy in 140-700 Hz - buzzing under the score" % (name, share * 100)
        wav_path = BEDS_DIR / (Path(name).stem + ".wav")
        write_wav(wav_path, samples)
        encode_ogg(wav_path, BEDS_DIR / name)
        wav_path.unlink(missing_ok=True)
        print("  %s: %.1f s" % (name, samples.shape[0] / SR))


def ogg_fingerprints() -> dict[str, str]:
    return {p.name: hashlib.md5(p.read_bytes()).hexdigest() for p in sorted(AUDIO_DIR.glob("*.ogg"))}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Render the game's one-shots; optionally the record of the locked beds.")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--sfx-only", action="store_true",
                       help="render the .wav cues into assets/audio (the default; the flag says it out loud)")
    group.add_argument("--beds", action="store_true",
                       help="also render the ambiences and tension beds - into build/audio_beds/, never over assets/audio/*.ogg")
    args = parser.parse_args(argv)
    before = ogg_fingerprints()
    render_sfx()
    if args.beds:
        render_beds()
    after = ogg_fingerprints()
    # The music lock, enforced where the writes happen.
    assert before == after, "an assets/audio/*.ogg changed - the music is locked; restore it with git checkout"
    print("Done. %d .ogg files untouched." % len(after))
    return 0


if __name__ == "__main__":
    sys.exit(main())
