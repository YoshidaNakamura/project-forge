"""Check that an exported build actually contains the content it needs.

Scanning a .pck for path strings is not reliable - some entries are stored in a
form a naive byte search misses, which will tell you a file is absent when it is
there. The only trustworthy question is the one the engine answers: load the
pack into an empty project, where none of the real project files exist to mask
the result, and ask whether each path resolves.

It also lints the art builders: the game's pixels are pixel art, so no tool
that makes in-game art may blur or Lanczos-resample (the studio review of
2026-09-24 traced the soft rooms to exactly that). Store and marketing images
are photographs of the game and may.

Run:  .venv/Scripts/python.exe tools/verify_export.py build/web/index.pck
      .venv/Scripts/python.exe tools/verify_export.py            # both presets
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = Path(os.environ.get("FORGE_GODOT") or (
    r"C:\Users\minhn\AppData\Local\Microsoft\WinGet\Packages"
    r"\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe"
    r"\Godot_v4.7.1-stable_win64_console.exe"
))

DEFAULT_PACKS = [
    ROOT / "build" / "web" / "index.pck",
    ROOT / "build" / "windows" / "ProjectForge.exe",
]

PROBE_PROJECT = 'config_version=5\n\n[application]\n\nconfig/name="Pack Probe"\n'

PROBE_SCRIPT = """extends SceneTree

## Export changes what a path means, so the question differs by file type.
## Raw data files (.json, .txt) ship verbatim and FileAccess can answer for them. Scenes and
## audio are converted on the way in - .tscn becomes .scn, .ogg becomes an
## imported stream - and Godot leaves a .remap beside the source path pointing
## at the converted file. That remap is a real packed file, so its presence is
## the honest test that the resource shipped.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var ok := ProjectSettings.load_resource_pack(args[0], true)
	print("PACK_LOADED=", ok)
	# The web build fetches its music in a second pack beside the first (music.pck).
	var extra := args[0].get_base_dir().path_join("music.pck")
	if FileAccess.file_exists(extra):
		print("EXTRA_PACK_LOADED=", ProjectSettings.load_resource_pack(extra, true))
	for i in range(1, args.size()):
		var path: String = args[i]
		var present := false
		if path.ends_with(".json") or path.ends_with(".txt"):
			present = FileAccess.file_exists(path)
		else:
			present = FileAccess.file_exists(path + ".remap") or ResourceLoader.exists(path)
		print("FILE %s %s" % [path, present])
	quit(0)
"""


def required_paths(demo: bool = False) -> list[str]:
    """Everything the shipped game reads at runtime, derived from the content
    itself so a new chapter is covered the moment it is registered. The demo
    (build/web_demo) stops on shift one's card: it plays the title's, the intro's and shift one's music
    only, and never the finale (T5, 10/12)."""
    paths = [
        "res://content/chapters.json",
        "res://content/copy/accessibility_captions.json",
        # Without this the run reaches its last keypress and has no ending to
        # give, which is the one failure the player cannot work around.
        "res://content/endings.json",
        "res://scenes/main.tscn",
        # Chinese and Japanese, and the licence that has to travel with them.
        "res://assets/fonts/fusion_pixel_zh_hans.otf",
        "res://assets/fonts/fusion_pixel_ja.otf",
        "res://assets/fonts/licenses/fusion-pixel/OFL.txt",
    ]
    # Music areas (10/12): the title's piece and the intro tape play in the
    # demo too; the finale only in the full game.
    paths[3:3] = ["res://assets/audio/title_music.ogg", "res://assets/audio/intro_music.ogg"]
    if not demo:
        paths.insert(3, "res://assets/audio/finale_music.ogg")
    listed = json.loads((ROOT / "content" / "chapters.json").read_text(encoding="utf-8"))
    for index, chapter_path in enumerate(listed["chapters"]):
        paths.append(chapter_path)
        source = ROOT / chapter_path.replace("res://", "")
        if not source.exists():
            # A chapter listed but not written is itself a finding.
            continue
        chapter = json.loads(source.read_text(encoding="utf-8"))
        for key in ("room_scene", "music_audio"):
            if key == "music_audio" and demo and index > 0:
                continue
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


DEMO_MUSIC = ["title_music.ogg", "intro_music.ogg", "cargo_music.ogg"]
ICU_DATA = "icudt_godot.dat"


def is_demo(pack: Path) -> bool:
    return pack.parent.name == "web_demo"


def check_demo_music_pack(index_pck: Path) -> bool:
    """The demo's second download (T5, 10/12): music.pck beside index.pck
    carries shift one's music and nothing heavy besides - no ICU data (the
    first pack has its own, read at boot) and none of the later shifts' or
    the finale's music. index.pck must still carry the ICU data."""
    from pck_list import list_pck

    music = index_pck.parent / "music.pck"
    if not music.exists():
        print(f"  {music.name}: NOT BUILT")
        return False
    files = list_pck(music)
    ok = True
    imported = sorted(n for n in files if n.startswith(".godot/imported/") and ".ogg-" in n)
    have = sorted({n.split("/")[-1].split(".ogg-")[0] + ".ogg" for n in imported})
    if have != sorted(DEMO_MUSIC) or len(imported) != len(DEMO_MUSIC):
        print(f"  {music.name}: carries {imported}, wanted exactly {DEMO_MUSIC}")
        ok = False
    if ICU_DATA in files:
        print(f"  {music.name}: carries a copy of {ICU_DATA} ({files[ICU_DATA] / 1e6:.2f} MB)")
        ok = False
    if ICU_DATA not in list_pck(index_pck):
        print(f"  {index_pck.name}: has NO {ICU_DATA} - Japanese and Chinese line breaking needs it")
        ok = False
    total = sum(files.values())
    if ok:
        print(f"  {music.name}: {len(files)} files, {total / 1e6:.2f} MB, {', '.join(DEMO_MUSIC)} only, no ICU copy")
        print("DEMO_MUSIC_PACK_OK")
    else:
        print("DEMO_MUSIC_PACK_FAILED")
    return ok


# Resampling that smears pixel art. Any in-game art builder using one fails.
BANNED_FILTERS = ("GaussianBlur", "LANCZOS")
# Builders exempt from the lint, and why.
LINT_ALLOW = {
    # Store and marketing images: downscaled photographs of the game.
    # In-game, and on the list to be made pixel-clean (studio plan CAST-02,
    # UI-01, TECH-01); remove each entry when its pass lands.
}


def lint_art_builders() -> bool:
    ok = True
    for tool in sorted((ROOT / "tools").glob("build_*.py")) + [ROOT / "tools" / "generate_icon.py"]:
        if tool.name in LINT_ALLOW:
            continue
        text = tool.read_text(encoding="utf-8")
        for banned in BANNED_FILTERS:
            if banned in text:
                print(f"LINT {tool.name}: uses {banned} - in-game art must stay on its pixel grid")
                ok = False
    print("ART_LINT_OK" if ok else "ART_LINT_FAILED")
    return ok


def main() -> int:
    packs = [Path(a).resolve() for a in sys.argv[1:]] or DEFAULT_PACKS
    lint_ok = lint_art_builders()
    source_time, source_path = newest_source()
    print(f"Verifying required paths against {len(packs)} build(s):")
    ok = True
    for pack in packs:
        demo = is_demo(pack)
        ok = verify(pack, required_paths(demo), source_time, source_path) and ok
        if demo and pack.suffix == ".pck":
            ok = check_demo_music_pack(pack) and ok
    print("EXPORT_VERIFIED" if ok else "EXPORT_INCOMPLETE")
    return 0 if ok and lint_ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
