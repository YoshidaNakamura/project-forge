"""Collect everything the itch.io page needs into build/store/.

Renames the screenshots to their delivery names and zips both builds. The web
archive must have index.html at its root or itch.io will not serve it as a
browser playable, so the paths are written relative to build/web rather than to
the project.

Run after tools/capture_screenshots.gd and tools/build_cover_image.py:
    .venv/Scripts/python.exe tools/package_store_assets.py
"""

from __future__ import annotations

import shutil
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHOTS = ROOT / "build" / "screenshots"
STORE = ROOT / "build" / "store"

# The order they appear on the page: the room that sets the place, the writing,
# the mechanic, then a second room to show the game is not one corridor.
SCREENSHOTS = [
    ("03_cargo_bay", "project-forge-screenshot-1-cargo-bay-1280x720.png"),
    # The alarm lands and a face answers it: the cast, the HUD's alarm state
    # and the dialogue frame in one shot.
    ("10_mara_alarm", "project-forge-screenshot-2-mara-alarm-1280x720.png"),
    ("05_case_board", "project-forge-screenshot-3-case-board-1280x720.png"),
    ("06_growth_ring", "project-forge-screenshot-4-growth-ring-1280x720.png"),
    # The game's most distinctive screen, and the page's hook made visible:
    # a door you can see and cannot open.
    ("08_final_choice", "project-forge-screenshot-5-final-choice-1280x720.png"),
]


def zip_tree(source: Path, archive: Path, skip_suffixes=(".import",)) -> None:
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as bundle:
        for path in sorted(source.rglob("*")):
            if path.is_file() and path.suffix not in skip_suffixes:
                bundle.write(path, path.relative_to(source).as_posix())


def main() -> int:
    missing = [name for name, _ in SCREENSHOTS if not (SHOTS / (name + ".png")).exists()]
    if missing:
        print("missing screenshots: %s" % ", ".join(missing))
        print("run: godot --path . --script res://tools/capture_screenshots.gd")
        return 1

    STORE.mkdir(parents=True, exist_ok=True)
    for name, delivered in SCREENSHOTS:
        shutil.copy(SHOTS / (name + ".png"), STORE / delivered)

    web = ROOT / "build" / "web"
    if (web / "index.html").exists():
        zip_tree(web, STORE / "project-forge-web.zip")
    else:
        print("build/web/index.html missing - export the Web preset first")
        return 1

    exe = ROOT / "build" / "windows" / "ProjectForge.exe"
    if exe.exists():
        with zipfile.ZipFile(STORE / "project-forge-windows.zip", "w", zipfile.ZIP_DEFLATED) as z:
            z.write(exe, exe.name)
    else:
        print("build/windows/ProjectForge.exe missing - export it first")
        return 1

    for path in sorted(STORE.iterdir()):
        print("%9.1f KB  %s" % (path.stat().st_size / 1024, path.name))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
