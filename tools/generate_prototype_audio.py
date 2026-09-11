#!/usr/bin/env python3
"""Offline original placeholder audio for Project Forge chapter-1 prototype.

Synthesizes WAV intermediates with numpy, then encodes Ogg Vorbis via ffmpeg.
No samples, scraped music, or runtime generation. LUFS targets are aspirational;
output levels are approximate peak-normalized placeholders.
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
RNG = np.random.default_rng(20260719)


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


def soft_noise(n: int, color: float = 0.0) -> np.ndarray:
    x = RNG.normal(0.0, 1.0, n)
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


def time_advance() -> np.ndarray:
    duration = 0.45
    n = int(SR * duration)
    t = np.arange(n) / SR
    hit1_t = 0.02
    hit2_t = 0.18
    out = np.zeros(n, dtype=np.float64)
    for start, freq, amp in ((hit1_t, 880.0, 0.7), (hit2_t, 620.0, 0.85)):
        i0 = int(start * SR)
        length = int(0.12 * SR)
        i1 = min(n, i0 + length)
        seg_t = np.arange(i1 - i0) / SR
        tone = np.sin(2.0 * math.pi * freq * seg_t) * np.exp(-18.0 * seg_t)
        clang = soft_noise(i1 - i0, 0.2) * np.exp(-28.0 * seg_t) * 0.25
        out[i0:i1] += (tone + clang) * amp
    out *= envelope(n, 0.002, 0.08)
    return normalize_peak(fade_edges(out, 8.0), 0.7)


def clue_acquired() -> np.ndarray:
    duration = 0.35
    n = int(SR * duration)
    t = np.arange(n) / SR
    f0, f1 = 520.0, 1240.0
    freq = f0 + (f1 - f0) * (t / duration)
    phase = 2.0 * math.pi * np.cumsum(freq) / SR
    chirp = np.sin(phase)
    sparkle = 0.25 * np.sin(2.0 * math.pi * (freq * 1.5) * t)
    out = (chirp + sparkle) * np.exp(-6.0 * t) * envelope(n, 0.005, 0.05)
    return normalize_peak(fade_edges(out, 6.0), 0.65)


def board_ready() -> np.ndarray:
    duration = 0.4
    n = int(SR * duration)
    t = np.arange(n) / SR
    freqs = (392.0, 493.88, 587.33)  # G3 B3 D4
    out = np.zeros(n, dtype=np.float64)
    for i, f in enumerate(freqs):
        start = int(0.04 * i * SR)
        seg = np.zeros(n, dtype=np.float64)
        tone = np.sin(2.0 * math.pi * f * t) * np.exp(-4.5 * np.maximum(0.0, t - start / SR))
        tone *= (t >= start / SR).astype(np.float64)
        seg += tone * 0.45
        out += seg
    out *= envelope(n, 0.01, 0.08)
    return normalize_peak(fade_edges(out, 8.0), 0.6)


def warning() -> np.ndarray:
    duration = 0.7
    n = int(SR * duration)
    t = np.arange(n) / SR
    thump = soft_noise(n, 0.9) * np.exp(-12.0 * t)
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
    return normalize_peak(fade_edges(out, 10.0), 0.72)


def footstep(variant: float) -> np.ndarray:
    """A boot on deck plate: a soft broadband tap with a fast pitch drop.
    Quiet by design - footsteps are felt, not listened to."""
    n = int(SR * 0.085)
    t = np.arange(n) / SR
    body = np.sin(2.0 * math.pi * (95.0 - 40.0 * t / t[-1]) * t * (1.0 + 0.08 * variant))
    tap = soft_noise(n, 0.35) * 0.9
    env = np.exp(-t * 55.0)
    out = (body * 0.55 + tap * 0.45) * env
    return normalize_peak(out, 0.16)


def ui_air(rising: bool) -> np.ndarray:
    """A short breath of air for panels arriving. Noise through a moving
    band, 120ms, barely there."""
    n = int(SR * 0.12)
    t = np.arange(n) / SR
    noise = soft_noise(n, 0.25)
    sweep = np.linspace(0.2, 1.0, n) if rising else np.linspace(1.0, 0.25, n)
    shaped = np.diff(np.concatenate([[0.0], noise])) * 6.0  # brighten
    out = (noise * 0.4 + shaped * 0.6) * sweep * np.sin(np.pi * t / t[-1])
    return normalize_peak(out, 0.14)


def stamp() -> np.ndarray:
    """A commit is ink hitting paper: low thump, sharp tap, dead stop."""
    n = int(SR * 0.16)
    t = np.arange(n) / SR
    thump = np.sin(2.0 * math.pi * (70.0 - 25.0 * t / t[-1]) * t) * np.exp(-t * 30.0)
    tap = soft_noise(n, 0.2) * np.exp(-t * 160.0)
    return normalize_peak(thump * 0.7 + tap * 0.5, 0.30)


def board_tick() -> np.ndarray:
    """Dry click for moving the board focus. Barely a sound."""
    n = int(SR * 0.03)
    t = np.arange(n) / SR
    click = soft_noise(n, 0.15) * np.exp(-t * 300.0)
    return normalize_peak(click, 0.10)


def board_pin() -> np.ndarray:
    """Evidence onto cork: a bright tap with a wooden shadow."""
    n = int(SR * 0.09)
    t = np.arange(n) / SR
    bright = np.sin(2.0 * math.pi * 1900.0 * t) * np.exp(-t * 120.0)
    wood = np.sin(2.0 * math.pi * 240.0 * t) * np.exp(-t * 70.0)
    return normalize_peak(bright * 0.4 + wood * 0.6, 0.18)


def duration_of(path: Path) -> float:
    if path.suffix.lower() == ".wav":
        with wave.open(str(path), "rb") as wf:
            return wf.getnframes() / float(wf.getframerate())
    # Probe with ffprobe
    cmd = [
        "ffprobe",
        "-v",
        "error",
        "-show_entries",
        "format=duration",
        "-of",
        "default=noprint_wrappers=1:nokey=1",
        str(path),
    ]
    out = subprocess.check_output(cmd, text=True).strip()
    return float(out)


def main() -> int:
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    tmp = AUDIO_DIR / "_tmp"
    tmp.mkdir(exist_ok=True)

    jobs = [
        ("cargo_ambience.ogg", cargo_ambience(60.0), True),
        ("tension_low.ogg", tension_bed(45.0, dense=False), True),
        ("tension_high.ogg", tension_bed(45.0, dense=True), True),
        ("time_advance.wav", time_advance(), False),
        ("clue_acquired.wav", clue_acquired(), False),
        ("board_ready.wav", board_ready(), False),
        ("warning.wav", warning(), False),
        # Appended last so the shared RNG stream for every sound above is unchanged.
        ("growth_ambience.ogg", growth_ambience(60.0), True),
        ("holding_ambience.ogg", holding_ambience(60.0), True),
        # Feel layer - appended last so every stream above renders unchanged.
        ("footstep_a.wav", footstep(0.0), False),
        ("footstep_b.wav", footstep(1.0), False),
        ("ui_open.wav", ui_air(True), False),
        ("ui_close.wav", ui_air(False), False),
        ("stamp.wav", stamp(), False),
        ("board_tick.wav", board_tick(), False),
        ("board_pin.wav", board_pin(), False),
    ]

    print("Generating prototype audio (original offline synthesis)...")
    print("Note: LUFS targets (-20/-24) are aspirational; levels are peak-normalized placeholders.")
    for name, samples, as_ogg in jobs:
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
        out_path = AUDIO_DIR / name
        if as_ogg:
            wav_path = tmp / (Path(name).stem + ".wav")
            write_wav(wav_path, samples)
            encode_ogg(wav_path, out_path)
            wav_path.unlink(missing_ok=True)
        else:
            write_wav(out_path, samples)
        print(f"  {name}: {duration_of(out_path):.3f}s")

    # Clean temp
    for p in tmp.glob("*"):
        p.unlink()
    tmp.rmdir()
    print("Done.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
