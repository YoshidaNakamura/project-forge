"""Numbers for the sound, so a cue is judged by measurement as well as by ear.

Nobody in this pipeline listens; the studio review of 2026-09-28 (R3-10)
measured instead, and set targets the ear could not have held steady either:

  level       the loudest 50-ms RMS of a cue AS PLAYED - the file's own level
              plus the gain at the line that plays it - within 3 dB of its
              family's target: footsteps -30, UI ticks -32, pins -26,
              clue -22, commit -18, board_ready -18, alarm -16 (dBFS).
  band        at most 55% of a cue's energy under 120 Hz, which laptop
              speakers do not play. The stamp had 88% there.
  one table   assets/audio/sfx_levels.json holds every file's authored
              level and the gain the code should use. The gains the code
              REALLY uses are read from the scripts and scenes here, so a
              call site that drifts from the table is reported.

The gains are read from: UiMotion.cue(node, path, db) calls in scripts/
(a missing db is UiMotion.cue's default), consts that name a cue, node
paths a script loads into a named AudioStreamPlayer (the StepPlayer), and
AudioStreamPlayer nodes in scenes/ whose stream is a cue (volume_db, or 0).
An unwired cue is measured at the table's book gain and marked so. A cue
the table calls deprecated is reported and not gated.

Run:  .venv/Scripts/python.exe tools/audio_metrics.py       (exit 1 on a miss)
"""
from __future__ import annotations

import json
import re
import sys
import wave
from dataclasses import dataclass
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
AUDIO_DIR = ROOT / "assets" / "audio"
LEVELS_PATH = AUDIO_DIR / "sfx_levels.json"
SCRIPT_DIRS = [ROOT / "scripts"]
SCENE_DIRS = [ROOT / "scenes"]

CUE_PATH = re.compile(r'"res://assets/audio/([A-Za-z0-9_]+)\.wav"')
# UiMotion.cue(self, "res://...wav", -12.0) / cue(node, CLOSE_CUE, -10.0) /
# UiMotion.cue(self, SOME_CONST). The path is a literal or a const name.
CUE_CALL = re.compile(
    r'\bcue\(\s*[^,()]+,\s*("res://assets/audio/[A-Za-z0-9_]+\.wav"|[A-Z_][A-Z0-9_]*)'
    r'\s*(?:,\s*(-?\d+(?:\.\d+)?))?\s*\)'
)
CONST_PATH = re.compile(r'\bconst\s+([A-Z_][A-Z0-9_]*)\s*:?=\s*"res://assets/audio/([A-Za-z0-9_]+)\.wav"')
CUE_DEFAULT = re.compile(r'static func cue\([^)]*volume_db\s*:\s*float\s*=\s*(-?\d+(?:\.\d+)?)')
NAMED_PLAYER = re.compile(r'get_node(?:_or_null)?\("([A-Za-z0-9_]+)"\)\s+as\s+AudioStreamPlayer')
# A literal gain set in code on some player. The RHS is captured so that
# UiMotion.cue's own pass-through (player.volume_db = volume_db) is not a
# finding.
CODE_GAIN = re.compile(r'\b([a-z_][a-z0-9_]*)\.volume_db\s*=\s*([^\n]+)')
EXT_RESOURCE = re.compile(r'\[ext_resource type="AudioStream" path="res://assets/audio/([A-Za-z0-9_]+)\.wav" id="([^"]+)"\]')
NODE_HEAD = re.compile(r'\[node name="([^"]+)" type="AudioStreamPlayer"')


@dataclass
class Site:
    where: str  # file:line
    label: str  # what plays it
    gain_db: float
    known: bool = True  # False when the gain had to be assumed


def read_wav(path: Path) -> tuple[int, np.ndarray]:
    """Mono float64 in [-1, 1]; a stereo file is averaged."""
    with wave.open(str(path), "rb") as wf:
        sr = wf.getframerate()
        channels = wf.getnchannels()
        width = wf.getsampwidth()
        raw = wf.readframes(wf.getnframes())
    if width != 2:
        raise ValueError("%s: %d-byte samples; the game's cues are 16-bit" % (path.name, width))
    data = np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0
    if channels > 1:
        data = data.reshape(-1, channels).mean(axis=1)
    return sr, data


def loudest_rms50_db(x: np.ndarray, sr: int, window_ms: float = 50.0) -> float:
    """The loudest 50-ms window's RMS in dBFS. A cue shorter than the window
    is padded with silence, so a 30-ms click is judged the way a meter with
    a 50-ms integration would show it."""
    win = max(1, int(sr * window_ms / 1000.0))
    if x.size < win:
        x = np.concatenate([x, np.zeros(win - x.size)])
    steps = np.concatenate([[0.0], np.cumsum(x * x)])
    means = (steps[win:] - steps[:-win]) / win
    return 20.0 * np.log10(max(float(np.sqrt(means.max())), 1e-9))


def band_shares(x: np.ndarray, sr: int) -> dict:
    """Share of energy per band, and the spectral centroid."""
    spectrum = np.abs(np.fft.rfft(x)) ** 2
    freqs = np.fft.rfftfreq(x.size, 1.0 / sr)
    total = float(spectrum.sum()) or 1.0
    return {
        "low": float(spectrum[(freqs >= 20.0) & (freqs < 120.0)].sum() / total),
        "mid": float(spectrum[(freqs >= 120.0) & (freqs < 1000.0)].sum() / total),
        "high": float(spectrum[(freqs >= 1000.0) & (freqs < 5000.0)].sum() / total),
        "air": float(spectrum[freqs >= 5000.0].sum() / total),
        "centroid": float((freqs * spectrum).sum() / total),
    }


def load_levels() -> dict:
    return json.loads(LEVELS_PATH.read_text(encoding="utf-8"))


def _line_of(text: str, index: int) -> int:
    return text.count("\n", 0, index) + 1


def _scene_nodes(text: str):
    """Yield (node name, volume_db, line, stream ext id) per AudioStreamPlayer."""
    heads = list(NODE_HEAD.finditer(text))
    for i, head in enumerate(heads):
        start = head.end()
        end = text.find("\n[", start)
        end = len(text) if end < 0 else end
        block = text[start:end]
        gain = re.search(r'^volume_db\s*=\s*(-?\d+(?:\.\d+)?)', block, re.M)
        stream = re.search(r'^stream\s*=\s*ExtResource\("([^"]+)"\)', block, re.M)
        yield head.group(1), float(gain.group(1)) if gain else 0.0, _line_of(text, head.start()), (stream.group(1) if stream else None)


def _files(dirs: list[Path], pattern: str) -> list[Path]:
    found: list[Path] = []
    for d in dirs:
        found.extend(sorted(d.rglob(pattern)))
    return found


def live_sites() -> tuple[dict[str, list[Site]], list[str]]:
    """Every place the game plays a cue, with the gain it uses. Returns
    {cue: [Site]} and a list of warnings about gains the parser could not
    settle."""
    sites: dict[str, list[Site]] = {}
    warnings: list[str] = []

    # Scenes first: node gains are needed by scripts that load into a node.
    node_gain: dict[str, tuple[float, str]] = {}  # node name -> (gain, where)
    for scene in _files(SCENE_DIRS, "*.tscn"):
        rel = scene.relative_to(ROOT).as_posix()
        text = scene.read_text(encoding="utf-8")
        ext = {ext_id: cue for cue, ext_id in EXT_RESOURCE.findall(text)}
        for name, gain, line, stream_id in _scene_nodes(text):
            where = "%s:%d" % (rel, line)
            node_gain[name] = (gain, where)
            if stream_id in ext:
                sites.setdefault(ext[stream_id], []).append(Site(where, "node %s" % name, gain))

    cue_default = -8.0
    ui_motion = ROOT / "scripts" / "ui" / "ui_motion.gd"
    if ui_motion.exists():
        found = CUE_DEFAULT.search(ui_motion.read_text(encoding="utf-8"))
        if found:
            cue_default = float(found.group(1))

    for script in _files(SCRIPT_DIRS, "*.gd"):
        rel = script.relative_to(ROOT).as_posix()
        text = script.read_text(encoding="utf-8")
        consts = {name: cue for name, cue in CONST_PATH.findall(text)}
        covered: set[int] = set()  # literal offsets already explained by a cue() call
        for call in CUE_CALL.finditer(text):
            token, gain = call.group(1), call.group(2)
            if token.startswith('"'):
                cue = CUE_PATH.match(token).group(1)
                covered.add(call.start(1))
            elif token in consts:
                cue = consts[token]
            else:
                continue
            where = "%s:%d" % (rel, _line_of(text, call.start()))
            sites.setdefault(cue, []).append(
                Site(where, "UiMotion.cue", float(gain) if gain is not None else cue_default))
        # A path a script loads into a named player: the node's gain applies.
        players = NAMED_PLAYER.findall(text)
        for literal in CUE_PATH.finditer(text):
            if literal.start() in covered or CONST_PATH.search(text[max(0, literal.start() - 40):literal.end()]):
                continue
            cue = literal.group(1)
            where = "%s:%d" % (rel, _line_of(text, literal.start()))
            if players and players[0] in node_gain:
                gain, node_where = node_gain[players[0]]
                sites.setdefault(cue, []).append(Site(where, "node %s (%s)" % (players[0], node_where), gain))
            else:
                warnings.append("%s: plays %s through no player this tool can see; gain assumed 0 dB" % (where, cue))
                sites.setdefault(cue, []).append(Site(where, "unknown player", 0.0, known=False))
        for assign in CODE_GAIN.finditer(text):
            var, value = assign.group(1), assign.group(2).strip()
            if any(word in var for word in ("music", "tension", "ambience", "bus")) or value == "volume_db":
                continue
            warnings.append("%s:%d: code sets %s.volume_db - not modelled; check it against sfx_levels.json"
                            % (rel, _line_of(text, assign.start()), var))
    return sites, warnings


def cue_report(name: str, spec: dict, levels: dict, sites: list[Site]) -> tuple[list[str], bool]:
    """Lines for one cue and whether it passes its gate."""
    tolerance = float(levels["tolerance_db"])
    low_max = float(levels["low_share_max"])
    path = AUDIO_DIR / (name + ".wav")
    family = levels["families"][spec["family"]]
    target = float(family["target_db"])
    deprecated = "deprecated" in spec
    lines: list[str] = []
    if not path.exists():
        return ["  %-14s MISSING %s" % (name, path.relative_to(ROOT).as_posix())], False
    sr, x = read_wav(path)
    file_db = loudest_rms50_db(x, sr, float(levels["window_ms"]))
    shares = band_shares(x, sr)
    ok = True
    head = "  %-14s %4.0f ms  file %6.1f dB  centroid %5.0f Hz  low %4.1f%%  mid %4.1f%%  hi %4.1f%%  air %4.1f%%" % (
        name, 1000.0 * x.size / sr, file_db, shares["centroid"],
        shares["low"] * 100.0, shares["mid"] * 100.0, shares["high"] * 100.0, shares["air"] * 100.0)
    lines.append(head)
    if deprecated:
        lines.append("      DEPRECATED (reported, not gated): %s" % spec["deprecated"])
    else:
        authored = float(spec["file_db"])
        if abs(file_db - authored) > 0.5:
            ok = False
            lines.append("      FAIL file is %.1f dB, the table says %.1f - regenerate (tools/generate_prototype_audio.py)"
                         % (file_db, authored))
        if shares["low"] > low_max:
            ok = False
            lines.append("      FAIL %.0f%% of energy under %d Hz (limit %.0f%%) - silent on laptops"
                         % (shares["low"] * 100.0, int(levels["low_band_hz"]), low_max * 100.0))
    book = float(spec["book_db"])
    if not sites:
        played = file_db + book
        miss = abs(played - target) > tolerance
        state = "unwired" if spec.get("wired") is False else "no call site found"
        lines.append("      %-9s book %+5.1f dB -> %6.1f dB  target %5.1f +-%.0f  %s"
                     % (state, book, played, target, tolerance, "FAIL" if miss else "ok"))
        if miss and not deprecated:
            ok = False
    for site in sites:
        played = file_db + site.gain_db
        miss = abs(played - target) > tolerance
        drift = abs(site.gain_db - book) > 0.05
        verdict = "FAIL" if miss else "ok"
        if not site.known:
            verdict += " (gain assumed)"
        lines.append("      %-32s %-26s %+5.1f dB -> %6.1f dB  target %5.1f +-%.0f  %s"
                     % (site.where, site.label, site.gain_db, played, target, tolerance, verdict))
        if drift and not deprecated:
            lines.append("          -> table says %+.1f dB here (%s%.1f dB as played); change the call site, not the file"
                         % (book, "+" if file_db + book >= 0 else "", file_db + book))
        if (miss or not site.known) and not deprecated:
            ok = False
    return lines, ok


def main() -> int:
    levels = load_levels()
    sites, warnings = live_sites()
    ok = True
    print("SFX as played: loudest %d-ms RMS + the call site's gain; targets from %s"
          % (int(levels["window_ms"]), LEVELS_PATH.relative_to(ROOT).as_posix()))
    order = list(levels["families"])
    cues = sorted(levels["cues"].items(), key=lambda item: (order.index(item[1]["family"]), item[0]))
    for name, spec in cues:
        lines, cue_ok = cue_report(name, spec, levels, sites.get(name, []))
        print("\n".join(lines))
        ok = ok and cue_ok
    # Files and call sites the table does not know are drift of another kind.
    known = set(levels["cues"])
    for path in sorted(AUDIO_DIR.glob("*.wav")):
        if path.stem not in known:
            ok = False
            print("  FAIL %s is not in sfx_levels.json" % path.name)
    for cue, cue_sites in sorted(sites.items()):
        if cue not in known:
            ok = False
            for site in cue_sites:
                print("  FAIL %s plays %s.wav, which sfx_levels.json does not list" % (site.where, cue))
    for warning in warnings:
        print("  WARN " + warning)
    print("AUDIO_METRICS_OK" if ok else "AUDIO_METRICS_FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
