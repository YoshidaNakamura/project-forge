"""Check that an exported build actually contains the content it needs.

Scanning a .pck for path strings is not reliable - some entries are stored in a
form a naive byte search misses, which will tell you a file is absent when it is
there. The only trustworthy question is the one the engine answers: load the
pack into an empty project, where none of the real project files exist to mask
the result, and ask whether each path resolves.

Run:  .venv/Scripts/python.exe tools/verify_export.py build/web/index.pck
      .venv/Scripts/python.exe tools/verify_export.py            # both presets
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = Path(
    r"C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages"
    r"\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe"
    r"\Godot_v4.7.1-stable_win64_console.exe"
)

DEFAULT_PACKS = [
    ROOT / "build" / "web" / "index.pck",
    ROOT / "build" / "windows" / "ProjectForgePrototype.exe",
]

PROBE_PROJECT = 'config_version=5\n\n[application]\n\nconfig/name="Pack Probe"\n'

PROBE_SCRIPT = """extends SceneTree

## Export changes what a path means, so the question differs by file type.
## Raw data files ship verbatim and FileAccess can answer for them. Scenes and
## audio are converted on the way in - .tscn becomes .scn, .ogg becomes an
## imported stream - and Godot leaves a .remap beside the source path pointing
## at the converted file. That remap is a real packed file, so its presence is
## the honest test that the resource shipped.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var ok := ProjectSettings.load_resource_pack(args[0], true)
	print("PACK_LOADED=", ok)
	for i in range(1, args.size()):
		var path: String = args[i]
		var present := false
		if path.ends_with(".json"):
			present = FileAccess.file_exists(path)
		else:
			present = FileAccess.file_exists(path + ".remap") or ResourceLoader.exists(path)
		print("FILE %s %s" % [path, present])
	quit(0)
"""


def required_paths() -> list[str]:
    """Everything the shipped game reads at runtime, derived from the content
    itself so a new chapter is covered the moment it is registered."""
    paths = [
        "res://content/chapters.json",
        "res://content/copy/accessibility_captions.json",
        # Without this the run reaches its last keypress and has no ending to
        # give, which is the one failure the player cannot work around.
        "res://content/endings.json",
        "res://assets/audio/finale_music.ogg",
        "res://scenes/main.tscn",
    ]
    listed = json.loads((ROOT / "content" / "chapters.json").read_text(encoding="utf-8"))
    for chapter_path in listed["chapters"]:
        paths.append(chapter_path)
        source = ROOT / chapter_path.replace("res://", "")
        if not source.exists():
            # A chapter listed but not written is itself a finding.
            continue
        chapter = json.loads(source.read_text(encoding="utf-8"))
        for key in ("room_scene", "ambience_audio", "music_audio"):
            if chapter.get(key):
                paths.append(chapter[key])
    return list(dict.fromkeys(paths))


SOURCE_DIRS = ["content", "scripts", "scenes", "assets"]


def newest_source() -> tuple[float, Path | None]:
    """When the game last changed. A build older than this answers questions
    about a version of the game that no longer exists - which is worse than no
    answer, because it looks like a passing one."""
    newest, where = 0.0, None
    for name in SOURCE_DIRS:
        for path in (ROOT / name).rglob("*"):
            if not path.is_file() or path.suffix == ".import":
                continue
            stamp = path.stat().st_mtime
            if stamp > newest:
                newest, where = stamp, path
    return newest, where


def verify(pack: Path, paths: list[str], source_time: float, source_path) -> bool:
    if not pack.exists():
        print(f"  {pack.name}: NOT BUILT")
        return False
    if pack.stat().st_mtime < source_time:
        rel = source_path.relative_to(ROOT) if source_path else "the project"
        print(f"  {pack.name}: STALE - older than {rel}; export again before shipping")
        return False
    with tempfile.TemporaryDirectory() as tmp:
        probe = Path(tmp)
        (probe / "project.godot").write_text(PROBE_PROJECT, encoding="utf-8")
        (probe / "probe.gd").write_text(PROBE_SCRIPT, encoding="utf-8", newline="\n")
        result = subprocess.run(
            [str(GODOT), "--headless", "--path", str(probe), "--script", "probe.gd",
             "--", str(pack), *paths],
            capture_output=True,
            text=True,
        )
    out = result.stdout
    if "PACK_LOADED=true" not in out:
        print(f"  {pack.name}: pack failed to load")
        return False
    missing = [
        line.split()[1]
        for line in out.splitlines()
        if line.startswith("FILE ") and line.endswith("false")
    ]
    if missing:
        print(f"  {pack.name}: MISSING {len(missing)} of {len(paths)}")
        for path in missing:
            print(f"      {path}")
        return False
    print(f"  {pack.name}: all {len(paths)} required files present")
    return True


def main() -> int:
    packs = [Path(a) for a in sys.argv[1:]] or DEFAULT_PACKS
    paths = required_paths()
    source_time, source_path = newest_source()
    print(f"Verifying {len(paths)} required paths against {len(packs)} build(s):")
    ok = True
    for pack in packs:
        ok = verify(pack, paths, source_time, source_path) and ok
    print("EXPORT_VERIFIED" if ok else "EXPORT_INCOMPLETE")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
