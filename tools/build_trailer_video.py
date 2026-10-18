"""The trailer: real footage from tools/capture_trailer_video.gd, cut to time.

Every moving frame is the game as it plays - Godot's Movie Maker recorded it
at a fixed 30 fps - and the only things added are four caption cards set in
the game's own pixel font (tools/build_boot_splash.py draws its glyphs) and
the game's own finale score underneath. Each shot is a range the capture tool
printed into shots.json; the cut takes a window inside it, so no staging
frame (a teardown, a boot) ever reaches the edit.

Run:  godot --path . --audio-driver Dummy --write-movie build/trailer_video/raw.avi
          --fixed-fps 30 --script res://tools/capture_trailer_video.gd
      .venv/Scripts/python.exe tools/build_trailer_video.py
Out:  build/store/project-forge-trailer-1280x720.mp4
"""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from build_boot_splash import AMBER, HEAD, INK, NAVY, line_image  # noqa: E402

RAW_DIR = ROOT / "build" / "trailer_video"
RAW = RAW_DIR / "raw.avi"
SHOTS = RAW_DIR / "shots.json"
OUT = ROOT / "build" / "store" / "project-forge-trailer-1280x720.mp4"
MUSIC = ROOT / "assets" / "audio" / "finale_music.ogg"
TITLE = ROOT / "build" / "screenshots" / "01_title.png"
FPS = 30
SIZE = (1280, 720)

## The edit, in order: a card (lines, seconds), or a shot (name, first and
## last second inside its range, options). Shots open a little after their
## range starts so the cut lands on movement, not on a held first frame.
## Options: "caption" lays lines over the footage for its first seconds (the
## feed scroller sees the game in frame one); "zoom" punches in on a point
## (x, y in 1280x720) so small UI text reads on a phone. Retimed after a
## Gemini review of the first cut (2026-10-18): no black opening, one text
## box at the seal, a shorter middle card, no empty corridor, a push in on
## the locked door.
EDIT: list[tuple] = [
    ("shot", "bay_walk", 0.6, 4.6, {"caption": ["THE ARK'S RECORDS SAY", "NOTHING HAPPENED TONIGHT."], "caption_s": 2.4}),
    ("card", ["THE DECK SAYS OTHERWISE."], 1.5),
    ("shot", "board", 0.3, 3.6, {"zoom": (1.3, 460, 250)}),
    ("card", ["THREE SHIFTS. THREE CONCLUSIONS.", "ONE QUESTION AT DAWN."], 1.6),
    ("shot", "mara_alarm", 0.4, 4.2, {}),
    ("shot", "growth_ring", 0.4, 3.6, {}),
    ("shot", "holding_row", 1.0, 2.8, {}),
    ("shot", "final_choice", 0.4, 3.2, {}),
    ("shot", "final_choice", 3.2, 4.9, {"zoom": (1.6, 1100, 400)}),
    ("end", ["FREE - PLAY IN YOUR BROWSER"], 3.2),
]


def ffmpeg() -> str:
    found = shutil.which("ffmpeg")
    if found:
        return found
    winget = Path.home() / "AppData/Local/Microsoft/WinGet/Packages"
    for candidate in winget.glob("Gyan.FFmpeg*/ffmpeg-*/bin/ffmpeg.exe"):
        return str(candidate)
    raise SystemExit("ffmpeg not found")


def card(lines: list[str], path: Path, background: Image.Image | None = None, colour=INK) -> None:
    """Caption lines centred in the game's pixel font at 4x, on night navy -
    or, for the end card, along the bottom of the title frame."""
    image = background.copy().convert("RGBA") if background else Image.new("RGBA", SIZE, NAVY)
    rendered = [line_image(text, 4, colour, tracking=1) for text in lines]
    gap = 18
    total = sum(r.height for r in rendered) + gap * (len(rendered) - 1)
    y = (SIZE[1] - total) // 2 if background is None else SIZE[1] - total - 96
    for r in rendered:
        if background is not None:
            plate = Image.new("RGBA", (r.width + 48, r.height + 28), NAVY[:3] + (230,))
            image.alpha_composite(plate, ((SIZE[0] - plate.width) // 2, y - 14))
        image.alpha_composite(r, ((SIZE[0] - r.width) // 2, y))
        y += r.height + gap
    image.convert("RGB").save(path)


def caption_overlay(lines: list[str], path: Path) -> None:
    """Caption lines on a transparent frame, each on its own night plate,
    in the upper third - laid over moving footage."""
    image = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    rendered = [line_image(text, 4, INK, tracking=1) for text in lines]
    y = 120
    for r in rendered:
        plate = Image.new("RGBA", (r.width + 48, r.height + 28), NAVY[:3] + (220,))
        image.alpha_composite(plate, ((SIZE[0] - plate.width) // 2, y - 14))
        image.alpha_composite(r, ((SIZE[0] - r.width) // 2, y))
        y += r.height + 30
    image.save(path)


def main() -> int:
    shots = {s["name"]: s for s in json.loads(SHOTS.read_text(encoding="utf-8"))["shots"]}
    work = RAW_DIR / "edit"
    work.mkdir(parents=True, exist_ok=True)
    ff = ffmpeg()
    parts: list[Path] = []
    for index, item in enumerate(EDIT):
        part = work / ("part_%02d.mp4" % index)
        if item[0] == "shot":
            _, name, first, last, options = item
            shot = shots[name]
            start = (int(shot["start_frame"]) + first * FPS) / FPS
            duration = last - first
            limit = (int(shot["end_frame"]) - int(shot["start_frame"])) / FPS
            if last > limit:
                raise SystemExit("%s: %.1f s asked, the range holds %.1f s" % (name, last, limit))
            chain = "scale=%d:%d:flags=neighbor" % SIZE
            if "zoom" in options:
                factor, cx, cy = options["zoom"]
                w, h = int(SIZE[0] / factor) // 2 * 2, int(SIZE[1] / factor) // 2 * 2
                x = min(max(0, int(cx - w / 2)), SIZE[0] - w)
                y = min(max(0, int(cy - h / 2)), SIZE[1] - h)
                chain += ",crop=%d:%d:%d:%d,scale=%d:%d:flags=lanczos" % (w, h, x, y, SIZE[0], SIZE[1])
            inputs = [ff, "-v", "error", "-y", "-ss", "%.3f" % start, "-i", str(RAW)]
            if "caption" in options:
                overlay = work / ("caption_%02d.png" % index)
                caption_overlay(options["caption"], overlay)
                inputs += ["-i", str(overlay)]
                until = float(options.get("caption_s", 2.0))
                graph = "[0:v]%s[base];[1:v]format=rgba,fade=t=out:st=%.2f:d=0.3:alpha=1[cap];"                     "[base][cap]overlay=0:0:shortest=0,fps=%d,format=yuv420p" % (chain, until - 0.3, FPS)
                cmd = inputs + ["-t", "%.3f" % duration, "-filter_complex", graph]
            else:
                cmd = inputs + ["-t", "%.3f" % duration, "-vf", "%s,fps=%d,format=yuv420p" % (chain, FPS)]
            cmd += ["-an", "-c:v", "libx264", "-preset", "slow", "-crf", "16", str(part)]
        else:
            kind, lines, duration = item
            still = work / ("card_%02d.png" % index)
            if kind == "end":
                card(lines, still, Image.open(TITLE), AMBER)
            else:
                card(lines, still, None, INK if index == 0 else HEAD)
            fade = "fade=t=in:st=0:d=0.35,fade=t=out:st=%.2f:d=0.35" % (duration - 0.35)
            cmd = [ff, "-v", "error", "-y", "-loop", "1", "-i", str(still), "-t", "%.3f" % duration,
                   "-vf", "fps=%d,format=yuv420p,%s" % (FPS, fade), "-an", "-c:v", "libx264",
                   "-preset", "slow", "-crf", "16", str(part)]
        subprocess.run(cmd, check=True)
        parts.append(part)
    listing = work / "parts.txt"
    listing.write_text("".join("file '%s'\n" % p.as_posix() for p in parts), encoding="utf-8")
    joined = work / "joined.mp4"
    subprocess.run([ff, "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(listing),
                    "-c", "copy", str(joined)], check=True)
    probe = str(Path(ff).with_name(Path(ff).name.replace("ffmpeg", "ffprobe")))
    length = float(subprocess.run([probe, "-v", "error", "-show_entries",
                                   "format=duration", "-of", "csv=p=0", str(joined)],
                                  check=True, capture_output=True, text=True).stdout.strip())
    OUT.parent.mkdir(parents=True, exist_ok=True)
    # The game's finale score, faded in and out to the cut's length.
    audio = "afade=t=in:st=0:d=1.0,afade=t=out:st=%.2f:d=2.0" % (length - 2.0)
    subprocess.run([ff, "-v", "error", "-y", "-i", str(joined), "-i", str(MUSIC), "-t", "%.3f" % length,
                    "-af", audio, "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart",
                    "-shortest", str(OUT)], check=True)
    print("TRAILER %s %.1f s" % (OUT, length))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
