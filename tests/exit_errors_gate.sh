#!/bin/bash
# Lô 34 hidden gate, fix 3 (written before any fix, 17/11/2026; red on 085c4ab, green
# with input_device_watch.gd _exit_tree). Not run by tests/run_tests.gd: it needs a window.
# Spec: a windowed run of the game that quits normally prints no "leaked at exit"
# line and no 'Parameter "RenderingServer::get_singleton()" is null' line.
#
# Runs the Godot 4.7.1 editor binary WINDOWED (no --headless) on the project's
# main scene with --quit-after (600 frames by default, about 10-12 s, past the
# language screen; lô 32 task 7 reproduced the leak with the same count). APPDATA
# points at a fresh stand-in folder, so the player's real user folder is not
# touched and the game boots to the language screen as a new player's does.
# stdout and stderr are kept apart and both searched (the leak line goes to
# stdout, the get_singleton line to stderr).
#
# FAILS on: either spec line; a script error (a script that does not load would
# hide the leak); no engine header in stdout (nothing captured); no
# saves/chapter_start.json in the stand-in user folder (Main never booted, so the
# arrow was never set); a non-zero exit. Counts, without failing:
# "resources still in use at exit" and "ObjectDB instances were leaked".
# Review round (verifier, 08:56): "leaked at exit" also matched the engine's
# WARNING "N ObjectDB instances were leaked at exit", which this header counts
# and does not fail on; the leak check now takes ERROR lines only - the spec's
# "ERROR: 1 RID allocations of type ... were leaked at exit." is one.
#
# Usage: bash tests/exit_errors_gate.sh <label> [project dir]   (default: this repo)
# Env: FRAMES (default 600), OUT (log folder), GODOT_GUI (the editor exe).
set -u
LABEL=${1:?usage: exit_errors_gate.sh <label> [project dir]}
P=${2:-$(cd "$(dirname "$0")/.." && pwd)}
FRAMES=${FRAMES:-600}
G=${GODOT_GUI:-/c/Users/minhn/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.1-stable_win64.exe}
OUT=${OUT:-$P/build/exit_gate}
mkdir -p "$OUT"
if tasklist | grep -i -E "godot|ProjectForge"; then echo "GODOT ALREADY RUNNING, stop"; exit 3; fi
AD="$OUT/appdata-$LABEL"
rm -rf "$AD"; mkdir -p "$AD/Roaming"
O="$OUT/$LABEL"
t0=$(date +%s)
APPDATA="$(cygpath -w "$AD/Roaming")" timeout 180 "$G" --path "$(cygpath -w "$P")" --quit-after "$FRAMES" \
  > "$O.stdout.txt" 2> "$O.stderr.txt"
rc=$?
secs=$(( $(date +%s) - t0 ))
both() { cat "$O.stdout.txt" "$O.stderr.txt"; }
n() { both | grep -c -E "$1"; }
header=$(grep -c "^Godot Engine v4.7.1" "$O.stdout.txt")
booted=0; [ -f "$AD/Roaming/Godot/app_userdata/Project Forge/saves/chapter_start.json" ] && booted=1
leaked=$(n "^ERROR: .*leaked at exit")
rs_null=$(n 'RenderingServer::get_singleton\(\)" is null')
script_err=$(n "SCRIPT ERROR|Parse Error|Failed to load script|Failed loading resource")
in_use=$(n "resources still in use at exit")
objectdb=$(n "ObjectDB instances were leaked")
echo "EXIT_GATE $LABEL rc=$rc secs=$secs frames=$FRAMES header=$header booted=$booted leaked=$leaked rs_null=$rs_null script_errors=$script_err resources_in_use=$in_use objectdb_leaked=$objectdb"
both | grep -E "ERROR|WARNING" | head -12
why=""
[ "$rc" -ne 0 ] && why="$why exit=$rc"
[ "$header" -lt 1 ] && why="$why no-engine-header"
[ "$booted" -ne 1 ] && why="$why main-did-not-boot"
[ "$leaked" -gt 0 ] && why="$why leaked-at-exit"
[ "$rs_null" -gt 0 ] && why="$why get_singleton-null"
[ "$script_err" -gt 0 ] && why="$why script-error"
if [ -z "$why" ]; then echo "EXIT_GATE PASS $LABEL"; exit 0; fi
echo "EXIT_GATE FAIL $LABEL:$why"; exit 1
