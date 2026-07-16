# Project Forge Chapter 1 Prototype Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a 10–15 minute, local-only Chapter 1 Cargo/Seal Breach prototype that tests whether fresh players can see, hear, feel, and deduce the intended mystery while understanding meaningful-action time, then judge continuation only by the measured prototype gates.

**Architecture:** A small Godot 4.x true-2D project separates authored JSON content from deterministic GDScript state owners. Every gameplay change is represented by one typed `InteractionResult`, applied atomically by `ChapterState`, then observed by evidence, board, presentation, and checkpoint boundaries; presentation never mutates story state. A self-contained headless test runner validates schemas and pure logic without an external test plugin.

**Tech Stack:** Godot 4.x, GDScript 2.0, JSON content files, Godot scenes/resources, Windows PowerShell, Git, CSV/Markdown playtest artifacts

---

## Prototype success contract

Running is necessary but is not success. Continue beyond this experiment only if one fresh-participant playtest round, or a targeted revision round, meets every behavioral gate below:

- At least `5/8` participants understand that meaningful actions advance time while movement, reading, and board arrangement do not.
- At least `5/8` participants submit a conclusion backed by specific evidence.
- At most `2/8` participants attempt to brute-force the board.
- After the authoring tools in this plan exist, a separately timed 10-minute content variant takes no more than `12` work hours.
- Sight: at least `6/8` identify the terminal, NPC, seal, and surveillance station without facilitator direction; at least `5/8` notice both authored escalation changes.
- Sound: at least `6/8` correctly distinguish the time-advance cue from the clue-acquired cue; every gameplay-bearing sound has an on-screen caption.
- Feel: at least `5/8` rate commitment pressure `4` or `5` on a five-point scale, while no more than `2/8` report that ordinary movement felt timed or punished.
- Mystery: at least `5/8` state that Command moved the container before the recorded breach, using the timestamp plus Command authorization as support.
- Stop after at most two targeted revision loops. If every gate is still not met after loop two, record a kill/pivot decision for the core interaction; do not add rooms, chapters, NPCs, or content to hide the failure.

## Complete file and directory responsibility map

The repository begins with design documentation only. The implementation worker creates exactly this prototype-oriented structure:

```text
project.godot                              Godot project settings, virtual resolution, input map, boot scene
export_presets.cfg                         Windows Desktop prototype export preset
default_bus_layout.tres                    Master, Ambience, Music, and SFX audio buses
assets/
  provenance.csv                          License/origin ledger for every visual and audio artifact
  art/
    cargo_tiles.png                        Original 16 px modular industrial tiles
    worker.png                             Player sprite sheet
    mara.png                               Single NPC sprite sheet
    crowd_strip.png                        Non-interactive crowd silhouettes
    surveillance.png                       One static surveillance image
    signs.png                              CARGO, SEAL, AUDIT, EXIT, warning icons
  audio/
    cargo_ambience.ogg                     Machinery, ventilation, distant crowd loop
    tension_low.ogg                        Restrained loop before action 3
    tension_high.ogg                       Restrained loop after action 5
    time_advance.wav                       Distinct commitment cue
    clue_acquired.wav                      Distinct evidence cue
    board_ready.wav                        Submit-eligible cue
    warning.wav                            Warning/lockdown cue
content/
  chapter_1.json                           Entire authored prototype chapter
  copy/
    accessibility_captions.json            Gameplay-audio caption strings
docs/prototype/
  artifact-checklist.md                    Measurable art/audio acceptance record
  content-authoring-trial.md               Timed 10-minute content authoring record
  requirement-checklist.md                 Prototype requirement traceability
  playtest-observation.csv                 Eight-participant observation sheet
  playtest-protocol.md                     No-explanation test script and stop rules
  playtest-survey.md                       Exact post-session questions
  revision-log.md                          Baseline plus maximum two revision loops
scenes/
  main.tscn                                Boot scene and system composition root
  cargo_room.tscn                          Fixed-camera room, collisions, interactables, lighting anchors
  player.tscn                              CharacterBody2D and interaction probe
  ui/
    hud.tscn                               Duties, action count, captions, interaction confirmation
    dialogue_panel.tscn                    NPC/terminal text presentation
    case_board.tscn                        Six-node keyboard-operable constrained board
    report_panel.tscn                      Hypothesis choice, evidence warning, one-shot submit
    recovery_notice.tscn                   Corrupt-save fallback notice
scripts/
  app/main.gd                              Wires owners and presentation; owns no chapter facts
  content/content_loader.gd                Reads JSON and rejects invalid prototype data
  core/interaction_result.gd               Typed atomic gameplay-change value
  core/chapter_state.gd                    Action count, duties, flags, thresholds, interactions
  evidence/evidence_registry.gd            Collected/reviewed state and clue provenance
  board/case_board_state.gd                Six-node placements/relations and schema validation
  report/report_service.gd                 Locks one prototype conclusion without correctness feedback
  save/checkpoint_service.gd               Versioned current/backup/chapter-start save and recovery
  presentation/presentation_events.gd      Signals from committed state to UI/audio/art
  player/player_controller.gd              Keyboard movement and interaction intent only
  interaction/interaction_controller.gd    Confirmation UI and authored result lookup
  ui/hud.gd                                Displays duties, count, captions, warning labels
  ui/dialogue_panel.gd                     Presents exact dialogue/log copy
  ui/case_board.gd                         Keyboard focus, slot placement, relation selection
  ui/report_panel.gd                       Review warning and submit intent
tests/
  run_tests.gd                             Discovers and runs self-contained headless test scripts
  test_assertions.gd                       Equality, truth, and error assertions
  test_content_loader.gd                   Exact schema and authored-count tests
  test_chapter_state.gd                    Time, idempotency, and threshold tests
  test_evidence_registry.gd                Collect/review/provenance tests
  test_case_board_state.gd                 Constraint and eligibility tests
  test_report_service.gd                   Correct/plausible-wrong one-shot report tests
  test_checkpoint_service.gd               Round-trip, corruption, backup, start fallback tests
  test_accessibility_contract.gd            Input, caption, icon/label, and text-scale data checks
  test_prototype_playthrough.gd             Six-action integrated state-flow test
```

### Explicit interfaces and ownership

- `ContentLoader.load_chapter(path: String) -> Dictionary` is the only JSON entry point.
- `InteractionResult` contains authored effects but applies none of them.
- `ChapterState.apply_interaction(result: InteractionResult) -> Dictionary` is the only gameplay mutation entry point. It returns a committed event dictionary.
- `EvidenceRegistry.apply_committed_event(event: Dictionary) -> void` accepts only committed clue IDs.
- `CaseBoardState` stores node-slot placements and allowed relations; it references evidence IDs and never copies clue records.
- `ReportService.submit(hypothesis_id: String, board: CaseBoardState, evidence: EvidenceRegistry) -> Dictionary` locks one outcome and never tells the player whether it is correct.
- `CheckpointService.save_stable(snapshot: Dictionary) -> Error` runs only after chapter, evidence, board, and report state agree.
- `PresentationEvents` emits committed state to the HUD, room visuals, captions, and audio. Presentation scripts cannot call state mutation methods.
- Prototype scope has no ending resolver, replay system, backend, telemetry, multiplayer, combat, full VO, Steam API, localization framework, or generalized production content pipeline.

## Commands and execution conventions

Run every command from the repository root in Windows PowerShell. The worker may set `$env:GODOT` to an absolute Godot 4 executable path; otherwise the command name is `godot`.

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --version
if ($LASTEXITCODE -ne 0) { throw "Godot 4.x is required. Set `$env:GODOT to the executable path; this plan does not install it." }
if ((& $Godot --version) -notmatch '^4\.') { throw "Godot 4.x is required." }
```

Expected: a version beginning with `4.` and exit code `0`. If unavailable, stop; do not install software as part of this plan.

Use this exact headless test command after the harness exists:

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --headless --path . --script res://tests/run_tests.gd
```

Expected passing output ends with `TESTS PASSED` and exit code `0`.

### Task 1: Bootstrap the Godot project and self-contained test harness

**Files:**
- Create: `project.godot`
- Create: `tests/test_assertions.gd`
- Create: `tests/run_tests.gd`

- [ ] **Step 1: Run the Godot 4 preflight**

Run the preflight command in “Commands and execution conventions.”

Expected: Godot `4.x` is printed. A missing or non-4.x executable fails clearly before any project files are created.

- [ ] **Step 2: Create the project configuration**

Create `project.godot`:

```ini
; Engine configuration file.
; Edit with the Godot editor after bootstrap so serialized values remain canonical.

config_version=5

[application]

config/name="Project Forge Prototype"
run/main_scene="res://scenes/main.tscn"

[display]

window/size/viewport_width=640
window/size/viewport_height=360
window/size/window_width_override=1280
window/size/window_height_override=720
window/stretch/mode="canvas_items"

[rendering]

renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/canvas_textures/default_texture_filter=0

[input]

move_up={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":87,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194320,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
move_down={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":83,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194322,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
move_left={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":65,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194319,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
move_right={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":68,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194321,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
interact={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":69,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
open_board={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":66,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
ui_accept={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194309,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":32,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
ui_cancel={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194305,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
```

This uses Godot 4’s editor-generated `InputEventKey` serialization shape, cross-checked against the official Godot demo project format at `https://github.com/godotengine/godot-demo-projects/blob/417732e6/2d/platformer/project.godot`. Letter controls use physical key codes (`W=87`, `S=83`, `A=65`, `D=68`, `E=69`, `B=66`) so the control positions remain stable across keyboard layouts; arrows, Enter, Space, and Escape use logical `keycode` values (`4194320`, `4194322`, `4194319`, `4194321`, `4194309`, `32`, `4194305`). The headless `--script` command does not instantiate `run/main_scene`, so Task 1 may run before `scenes/main.tscn` is created in Task 7.

- [ ] **Step 3: Create assertion helpers**

Create `tests/test_assertions.gd`:

```gdscript
class_name TestAssertions
extends RefCounted

var failures: Array[String] = []

func is_true(value: bool, message: String) -> void:
	if not value:
		failures.append(message)

func equals(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s | expected=%s actual=%s" % [message, expected, actual])

func has_key(value: Dictionary, key: String, message: String) -> void:
	if not value.has(key):
		failures.append("%s | missing=%s" % [message, key])
```

- [ ] **Step 4: Create the headless test discovery runner**

Create `tests/run_tests.gd`:

```gdscript
extends SceneTree

const SKIP := ["run_tests.gd", "test_assertions.gd"]
const AssertionsScript := preload("res://tests/test_assertions.gd")

func _initialize() -> void:
	var assertions = AssertionsScript.new()
	var files := DirAccess.get_files_at("res://tests")
	files.sort()
	for file_name in files:
		if not file_name.begins_with("test_") or not file_name.ends_with(".gd") or file_name in SKIP:
			continue
		var script := load("res://tests/%s" % file_name)
		if script == null:
			assertions.failures.append("test script failed to load: %s" % file_name)
			continue
		var suite: Variant = script.new()
		if not suite.has_method("run"):
			assertions.failures.append("test suite has no run method: %s" % file_name)
			continue
		suite.run(assertions)
	if assertions.failures.is_empty():
		print("TESTS PASSED")
		quit(0)
		return
	for failure in assertions.failures:
		push_error(failure)
	print("TESTS FAILED: %d" % assertions.failures.size())
	quit(1)
```

- [ ] **Step 5: Run the empty harness**

Run:

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --headless --path . --script res://tests/run_tests.gd
```

Expected: `TESTS PASSED`, proving the harness runs without an external plugin.

- [ ] **Step 6: Commit the bootstrap**

```powershell
git add project.godot tests/test_assertions.gd tests/run_tests.gd
git commit -m "chore: bootstrap Godot prototype test harness"
```

### Task 2: Define and validate the complete Chapter 1 content schema

**Files:**
- Create: `tests/test_content_loader.gd`
- Create: `scripts/content/content_loader.gd`
- Create: `content/chapter_1.json`

The JSON schema is intentionally finite. Required top-level keys are `id`, `title`, `central_question`, `aha`, `briefing`, `duties`, `thresholds`, `clues`, `interactions`, `board`, `reports`, and `conclusion_copy`.

- [ ] **Step 1: Write the failing schema/count test**

Create `tests/test_content_loader.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	var loaded := ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.ok, "chapter content loads")
	if not loaded.ok:
		return
	var chapter: Dictionary = loaded.value
	a.equals(chapter.id, "cargo_seal_breach", "chapter id")
	a.equals(chapter.duties.size(), 3, "exactly three duties")
	a.equals(chapter.clues.size(), 4, "exactly four clues")
	a.equals(chapter.interactions.size(), 6, "exactly six meaningful actions")
	a.equals(chapter.thresholds.map(func(item): return item.at_action), [3, 5], "thresholds at actions 3 and 5")
	a.equals(chapter.board.nodes.size(), 6, "exactly six board nodes")
	a.equals(chapter.reports.size(), 2, "correct and plausible-wrong reports")
	a.equals(chapter.interactions[5].kind, "report", "sixth action is report")
```

- [ ] **Step 2: Run the test to verify it fails**

Run the standard headless test command.

Expected: FAIL with a parse/load error because `ContentLoader` does not exist.

- [ ] **Step 3: Add the minimal strict content loader**

Create `scripts/content/content_loader.gd`:

```gdscript
class_name ContentLoader
extends RefCounted

const REQUIRED_KEYS := [
	"id", "title", "central_question", "aha", "briefing", "duties",
	"thresholds", "clues", "interactions", "board", "reports", "conclusion_copy"
]

static func load_chapter(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "missing content file: %s" % path}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {"ok": false, "error": "chapter root must be an object"}
	for key in REQUIRED_KEYS:
		if not parsed.has(key):
			return {"ok": false, "error": "missing chapter key: %s" % key}
	if parsed.duties.size() != 3:
		return {"ok": false, "error": "prototype requires exactly 3 duties"}
	if parsed.clues.size() != 4:
		return {"ok": false, "error": "prototype requires exactly 4 clues"}
	if parsed.interactions.size() != 6:
		return {"ok": false, "error": "prototype requires exactly 6 meaningful actions"}
	if parsed.thresholds.map(func(item): return item.at_action) != [3, 5]:
		return {"ok": false, "error": "prototype thresholds must be [3, 5]"}
	if parsed.board.nodes.size() != 6:
		return {"ok": false, "error": "prototype board requires exactly 6 nodes"}
	var ids: Dictionary = {}
	for interaction in parsed.interactions:
		if ids.has(interaction.id):
			return {"ok": false, "error": "duplicate interaction id: %s" % interaction.id}
		ids[interaction.id] = true
	return {"ok": true, "value": parsed}
```

- [ ] **Step 4: Author the exact prototype content**

Create `content/chapter_1.json`:

```json
{
  "id": "cargo_seal_breach",
  "title": "Cargo / Seal Breach",
  "central_question": "Who caused the seal breach, and why do the records point to Mara Vale?",
  "aha": "The 23:14 image predates the 23:19 breach record, and only a Command-chain key could authorize that move.",
  "briefing": {
    "speaker": "Supervisor Ilyan, recorded",
    "text": "Night shift. Bay C is behind schedule. Verify seal C-17, reconcile the manifest, and confirm the transfer lane. Log only what you can prove. Command wants the bay cleared before wake cycle.",
    "time_rule": "Movement, reading, and arranging evidence are free. A pulsing bracket and the label COMMIT — TIME ADVANCES mark actions that move the shift forward."
  },
  "duties": [
    {"id": "seal_check", "label": "Verify seal C-17", "complete_flag": "seal_logged"},
    {"id": "manifest_check", "label": "Reconcile container BIO-6", "complete_flag": "manifest_checked"},
    {"id": "flow_check", "label": "Confirm transfer lane", "complete_flag": "camera_checked"}
  ],
  "thresholds": [
    {
      "id": "alarm_state",
      "at_action": 3,
      "set_flags": ["amber_alarm", "mara_guarded"],
      "hud_text": "ACTION 3 — Seal review escalated",
      "caption": "[Amber klaxon: seal review escalated]",
      "npc_line": "There. They heard you ask. Now I become the answer they wanted."
    },
    {
      "id": "lockdown_state",
      "at_action": 5,
      "set_flags": ["red_lockdown", "report_only"],
      "hud_text": "ACTION 5 — Bay sealed; submit your report",
      "caption": "[Bulkhead lock: Bay C sealed]",
      "npc_line": "No more checks. Put the chain in your report before they rewrite it again."
    }
  ],
  "clues": [
    {
      "id": "seal_marks",
      "title": "Reordered seal marks",
      "body": "C-17's outer stripe was applied after the inner hazard mark. Standard procedure applies the outer stripe first.",
      "source": {"kind": "object", "id": "seal_c17", "label": "Seal C-17"},
      "node_type": "Evidence",
      "supports": ["moved_accessed", "contradicts"],
      "hypothesis_slots": ["sequence"],
      "valid_for_report": true
    },
    {
      "id": "manifest_override",
      "title": "Manifest override K-Black",
      "body": "BIO-6 changed from HOLD to TRANSFER under K-Black. Cargo staff cannot issue this override class.",
      "source": {"kind": "terminal", "id": "cargo_terminal", "label": "Cargo terminal"},
      "node_type": "Evidence",
      "supports": ["authorized", "supports"],
      "hypothesis_slots": ["actor", "motive"],
      "valid_for_report": true
    },
    {
      "id": "camera_2314",
      "title": "Surveillance still 23:14",
      "body": "BIO-6 is already on Lane 2 at 23:14. Mara is visible outside the sealed lane.",
      "source": {"kind": "image", "id": "surveillance_station", "label": "Surveillance station"},
      "node_type": "Time",
      "supports": ["was_at", "occurred_before_after", "contradicts"],
      "hypothesis_slots": ["actor", "sequence"],
      "valid_for_report": true
    },
    {
      "id": "command_access",
      "title": "Command-chain access record",
      "body": "At 23:12, key C0-ASH authorized Lane 2. The breach incident was opened seven minutes later, at 23:19.",
      "source": {"kind": "terminal", "id": "cargo_terminal", "label": "Cargo terminal audit cache"},
      "node_type": "Evidence",
      "supports": ["authorized", "occurred_before_after", "supports"],
      "hypothesis_slots": ["actor", "sequence", "motive"],
      "valid_for_report": true
    }
  ],
  "interactions": [
    {
      "id": "log_seal",
      "kind": "object",
      "target": "seal_c17",
      "prompt": "Log the reversed seal order?",
      "confirmation": "COMMIT — TIME ADVANCES",
      "requires_flags": [],
      "forbids_flags": ["seal_logged"],
      "advances_time": true,
      "set_flags": ["seal_logged"],
      "complete_duties": ["seal_check"],
      "grant_clues": ["seal_marks"],
      "text": "You record the reversed stripe order. The seal was rebuilt after the marked container moved."
    },
    {
      "id": "reconcile_manifest",
      "kind": "terminal",
      "target": "cargo_terminal",
      "prompt": "Accept the cached manifest override into your shift log?",
      "confirmation": "COMMIT — TIME ADVANCES",
      "requires_flags": ["seal_logged"],
      "forbids_flags": ["manifest_checked"],
      "advances_time": true,
      "set_flags": ["manifest_checked"],
      "complete_duties": ["manifest_check"],
      "grant_clues": ["manifest_override"],
      "text": "MANIFEST BIO-6 | 23:10 HOLD | 23:12 TRANSFER | AUTH K-BLACK | OPERATOR MASKED"
    },
    {
      "id": "question_mara",
      "kind": "dialogue",
      "target": "mara",
      "prompt": "Ask Mara why her badge appears in the incident record?",
      "confirmation": "COMMIT — TIME ADVANCES",
      "requires_flags": ["manifest_checked"],
      "forbids_flags": ["mara_questioned"],
      "advances_time": true,
      "set_flags": ["mara_questioned"],
      "complete_duties": [],
      "grant_clues": [],
      "text": "MARA: My badge opened the outer cage at 23:18. I went in because BIO-6 was already gone. Modified badges cannot open Lane 2. They can still be printed beside an incident."
    },
    {
      "id": "inspect_camera",
      "kind": "image",
      "target": "surveillance_station",
      "prompt": "Archive the 23:14 surveillance still?",
      "confirmation": "COMMIT — TIME ADVANCES",
      "requires_flags": ["mara_questioned"],
      "forbids_flags": ["camera_checked"],
      "advances_time": true,
      "set_flags": ["camera_checked"],
      "complete_duties": ["flow_check"],
      "grant_clues": ["camera_2314"],
      "text": "STILL 23:14:02 | Lane 2 | BIO-6 present | Mara Vale outside boundary | frame integrity verified"
    },
    {
      "id": "recover_audit",
      "kind": "terminal",
      "target": "cargo_terminal",
      "prompt": "Recover the protected authorization cache?",
      "confirmation": "COMMIT — TIME ADVANCES",
      "requires_flags": ["camera_checked"],
      "forbids_flags": ["audit_recovered"],
      "advances_time": true,
      "set_flags": ["audit_recovered"],
      "complete_duties": [],
      "grant_clues": ["command_access"],
      "text": "AUDIT CACHE | 23:12 C0-ASH authorizes Lane 2 | 23:14 BIO-6 transfer verified | 23:19 incident SB-17 opened against badge MV-04"
    },
    {
      "id": "submit_report",
      "kind": "report",
      "target": "report_panel",
      "prompt": "Lock this report and end the prototype?",
      "confirmation": "SUBMIT — TIME ADVANCES — CANNOT REVISE",
      "requires_flags": ["audit_recovered"],
      "forbids_flags": ["report_submitted"],
      "advances_time": true,
      "set_flags": ["report_submitted"],
      "complete_duties": [],
      "grant_clues": [],
      "text": "Report accepted. Command acknowledges receipt without confirming your interpretation."
    }
  ],
  "board": {
    "nodes": [
      {"id": "mara", "type": "Person", "label": "Mara Vale"},
      {"id": "bay_c", "type": "Place", "label": "Cargo Bay C"},
      {"id": "time_2314", "type": "Time", "label": "23:14 transfer", "evidence_id": "camera_2314"},
      {"id": "seal_marks", "type": "Evidence", "label": "Reordered seal marks", "evidence_id": "seal_marks"},
      {"id": "manifest_override", "type": "Evidence", "label": "K-Black override", "evidence_id": "manifest_override"},
      {"id": "command_access", "type": "Evidence", "label": "C0-ASH access", "evidence_id": "command_access"}
    ],
    "slots": [
      {"id": "actor", "label": "Who caused the recorded breach?", "allowed_types": ["Person", "Evidence"], "minimum_valid_evidence": 1},
      {"id": "sequence", "label": "What happened first?", "allowed_types": ["Time", "Evidence"], "minimum_valid_evidence": 2},
      {"id": "motive", "label": "Why point at Mara?", "allowed_types": ["Evidence"], "minimum_valid_evidence": 1}
    ],
    "allowed_relations": [
      {"from": "mara", "relation": "was_at", "to": "bay_c"},
      {"from": "time_2314", "relation": "occurred_before_after", "to": "command_access"},
      {"from": "command_access", "relation": "authorized", "to": "bay_c"},
      {"from": "manifest_override", "relation": "supports", "to": "command_access"},
      {"from": "seal_marks", "relation": "moved_accessed", "to": "bay_c"},
      {"from": "command_access", "relation": "contradicts", "to": "mara"}
    ]
  },
  "reports": [
    {
      "id": "command_coverup",
      "label": "Command moved BIO-6 before the breach record, then used Mara's later entry to conceal the transfer.",
      "required_clues": ["camera_2314", "command_access"],
      "required_slots": ["actor", "sequence", "motive"],
      "is_canonical": true
    },
    {
      "id": "mara_sabotage",
      "label": "Mara breached C-17 to move BIO-6, and Command classified the response to contain her sabotage.",
      "required_clues": ["seal_marks", "manifest_override"],
      "required_slots": ["actor", "sequence", "motive"],
      "is_canonical": false
    }
  ],
  "conclusion_copy": {
    "title": "Prototype conclusion",
    "body": "Your report enters the Command chain. Bay C remains sealed. Mara watches the status light change from red to white.",
    "command_line": "COMMAND: Survival requires controlled information. Your evidence will be weighed against mission continuity.",
    "mara_line": "MARA: A clean record can still carry a dirty order."
  }
}
```

- [ ] **Step 5: Run the schema test**

Run the standard headless test command.

Expected: `TESTS PASSED`.

- [ ] **Step 6: Commit the validated content contract**

```powershell
git add content/chapter_1.json scripts/content/content_loader.gd tests/test_content_loader.gd
git commit -m "feat: define Cargo prototype content schema"
```

### Task 3: Implement atomic meaningful-action time and escalation

**Files:**
- Create: `tests/test_chapter_state.gd`
- Create: `scripts/core/interaction_result.gd`
- Create: `scripts/core/chapter_state.gd`

- [ ] **Step 1: Write the failing action-time test**

Create `tests/test_chapter_state.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	var state := ChapterState.new()
	state.configure([{"id": "alarm_state", "at_action": 3, "set_flags": ["amber_alarm"]}, {"id": "lockdown_state", "at_action": 5, "set_flags": ["red_lockdown"]}])
	var free_read := InteractionResult.new("read_sign", false, [], [], [], "Read CARGO")
	var first := InteractionResult.new("log_seal", true, ["seal_logged"], ["seal_check"], ["seal_marks"], "Logged")
	a.equals(state.apply_interaction(free_read).action_count, 0, "reading does not advance time")
	a.equals(state.apply_interaction(first).action_count, 1, "meaningful action advances once")
	a.equals(state.apply_interaction(first).error, "interaction already applied", "duplicate is rejected")
	a.equals(state.action_count, 1, "duplicate does not advance")
	state.apply_interaction(InteractionResult.new("a2", true, [], [], [], ""))
	var third := state.apply_interaction(InteractionResult.new("a3", true, [], [], [], ""))
	a.equals(third.threshold_id, "alarm_state", "action 3 triggers amber threshold")
	state.apply_interaction(InteractionResult.new("a4", true, [], [], [], ""))
	var fifth := state.apply_interaction(InteractionResult.new("a5", true, [], [], [], ""))
	a.equals(fifth.threshold_id, "lockdown_state", "action 5 triggers lockdown")
	a.equals(state.triggered_thresholds, ["alarm_state", "lockdown_state"], "thresholds trigger once in order")
```

- [ ] **Step 2: Run the test to verify it fails**

Run the standard headless test command.

Expected: FAIL because `ChapterState` and `InteractionResult` are undefined.

- [ ] **Step 3: Create the atomic interaction value**

Create `scripts/core/interaction_result.gd`:

```gdscript
class_name InteractionResult
extends RefCounted

var interaction_id: String
var advances_time: bool
var set_flags: Array[String]
var complete_duties: Array[String]
var grant_clues: Array[String]
var text: String

func _init(
	id: String,
	advances: bool,
	flags: Array[String],
	duties: Array[String],
	clues: Array[String],
	result_text: String
) -> void:
	interaction_id = id
	advances_time = advances
	set_flags = flags
	complete_duties = duties
	grant_clues = clues
	text = result_text

static func from_content(data: Dictionary) -> InteractionResult:
	return InteractionResult.new(
		data.id,
		data.advances_time,
		Array(data.set_flags, TYPE_STRING, "", null),
		Array(data.complete_duties, TYPE_STRING, "", null),
		Array(data.grant_clues, TYPE_STRING, "", null),
		data.text
	)
```

- [ ] **Step 4: Implement the minimal chapter state owner**

Create `scripts/core/chapter_state.gd`:

```gdscript
class_name ChapterState
extends RefCounted

var action_count := 0
var flags: Dictionary = {}
var completed_duties: Array[String] = []
var applied_interactions: Array[String] = []
var triggered_thresholds: Array[String] = []
var thresholds: Array[Dictionary] = []

func configure(authored_thresholds: Array) -> void:
	thresholds.assign(authored_thresholds)

func apply_interaction(result: InteractionResult) -> Dictionary:
	if result.interaction_id in applied_interactions:
		return {"error": "interaction already applied", "action_count": action_count}
	for flag in result.set_flags:
		flags[flag] = true
	for duty in result.complete_duties:
		if duty not in completed_duties:
			completed_duties.append(duty)
	applied_interactions.append(result.interaction_id)
	if result.advances_time:
		action_count += 1
	var threshold_id := ""
	for threshold in thresholds:
		if threshold.at_action == action_count and threshold.id not in triggered_thresholds:
			triggered_thresholds.append(threshold.id)
			threshold_id = threshold.id
			for flag in threshold.set_flags:
				flags[flag] = true
			break
	return {
		"error": "",
		"interaction_id": result.interaction_id,
		"action_count": action_count,
		"set_flags": result.set_flags.duplicate(),
		"complete_duties": result.complete_duties.duplicate(),
		"grant_clues": result.grant_clues.duplicate(),
		"text": result.text,
		"threshold_id": threshold_id
	}

func snapshot() -> Dictionary:
	return {
		"action_count": action_count,
		"flags": flags.duplicate(true),
		"completed_duties": completed_duties.duplicate(),
		"applied_interactions": applied_interactions.duplicate(),
		"triggered_thresholds": triggered_thresholds.duplicate()
	}

func restore(data: Dictionary) -> void:
	action_count = data.action_count
	flags = data.flags.duplicate(true)
	completed_duties.assign(data.completed_duties)
	applied_interactions.assign(data.applied_interactions)
	triggered_thresholds.assign(data.triggered_thresholds)
```

- [ ] **Step 5: Run the action-time tests**

Run the standard headless test command.

Expected: `TESTS PASSED`.

- [ ] **Step 6: Commit atomic action state**

```powershell
git add scripts/core/interaction_result.gd scripts/core/chapter_state.gd tests/test_chapter_state.gd
git commit -m "feat: add atomic meaningful action state"
```

### Task 4: Add the evidence registry as the only clue-state owner

**Files:**
- Create: `tests/test_evidence_registry.gd`
- Create: `scripts/evidence/evidence_registry.gd`

- [ ] **Step 1: Write the failing collection/review test**

Create `tests/test_evidence_registry.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	var registry := EvidenceRegistry.new()
	registry.configure([
		{"id": "seal_marks", "source": {"kind": "object", "id": "seal_c17"}, "valid_for_report": true},
		{"id": "camera_2314", "source": {"kind": "image", "id": "surveillance_station"}, "valid_for_report": true}
	])
	registry.apply_committed_event({"grant_clues": ["seal_marks"], "action_count": 1})
	registry.apply_committed_event({"grant_clues": ["seal_marks"], "action_count": 2})
	a.equals(registry.collected_ids(), ["seal_marks"], "clue collected once")
	a.equals(registry.get_record("seal_marks").collected_at_action, 1, "first collection action retained")
	a.equals(registry.get_record("seal_marks").source.id, "seal_c17", "provenance retained")
	a.is_true(registry.mark_reviewed("seal_marks"), "collected clue can be reviewed")
	a.is_true(not registry.mark_reviewed("camera_2314"), "uncollected clue cannot be reviewed")
```

- [ ] **Step 2: Run the test to verify it fails**

Run the standard headless test command.

Expected: FAIL because `EvidenceRegistry` is undefined.

- [ ] **Step 3: Implement the evidence registry**

Create `scripts/evidence/evidence_registry.gd`:

```gdscript
class_name EvidenceRegistry
extends RefCounted

var definitions: Dictionary = {}
var records: Dictionary = {}

func configure(clues: Array) -> void:
	for clue in clues:
		definitions[clue.id] = clue.duplicate(true)

func apply_committed_event(event: Dictionary) -> void:
	for clue_id in event.get("grant_clues", []):
		if not definitions.has(clue_id) or records.has(clue_id):
			continue
		records[clue_id] = {
			"id": clue_id,
			"source": definitions[clue_id].source.duplicate(true),
			"collected_at_action": event.action_count,
			"reviewed": false,
			"valid_for_report": definitions[clue_id].valid_for_report
		}

func mark_reviewed(clue_id: String) -> bool:
	if not records.has(clue_id):
		return false
	records[clue_id].reviewed = true
	return true

func get_record(clue_id: String) -> Dictionary:
	return records.get(clue_id, {})

func collected_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(records.keys())
	ids.sort()
	return ids

func unreviewed_ids() -> Array[String]:
	var ids: Array[String] = []
	for clue_id in records:
		if not records[clue_id].reviewed:
			ids.append(clue_id)
	ids.sort()
	return ids

func snapshot() -> Dictionary:
	return {"records": records.duplicate(true)}

func restore(data: Dictionary) -> void:
	records = data.records.duplicate(true)
```

- [ ] **Step 4: Run the evidence tests**

Run the standard headless test command.

Expected: `TESTS PASSED`.

- [ ] **Step 5: Commit evidence ownership**

```powershell
git add scripts/evidence/evidence_registry.gd tests/test_evidence_registry.gd
git commit -m "feat: add evidence registry"
```

### Task 5: Implement the constrained six-node board and one-shot report

**Files:**
- Create: `tests/test_case_board_state.gd`
- Create: `scripts/board/case_board_state.gd`
- Create: `tests/test_report_service.gd`
- Create: `scripts/report/report_service.gd`

- [ ] **Step 1: Write the failing board constraint test**

Create `tests/test_case_board_state.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	var chapter := ContentLoader.load_chapter("res://content/chapter_1.json").value
	var board := CaseBoardState.new()
	board.configure(chapter.board)
	a.is_true(board.place_node("actor", "mara"), "allowed node type can be placed")
	a.is_true(not board.place_node("actor", "bay_c"), "disallowed Place cannot fill actor")
	a.is_true(board.add_relation("mara", "was_at", "bay_c"), "authored relation accepted")
	a.is_true(not board.add_relation("mara", "authorized", "bay_c"), "unauthored relation rejected")
	a.equals(board.node_count(), 6, "board has fixed six nodes")
```

- [ ] **Step 2: Run the board test to verify it fails**

Run the standard headless test command.

Expected: FAIL because `CaseBoardState` is undefined.

- [ ] **Step 3: Implement constrained board state**

Create `scripts/board/case_board_state.gd`:

```gdscript
class_name CaseBoardState
extends RefCounted

var schema: Dictionary = {}
var nodes: Dictionary = {}
var slots: Dictionary = {}
var placements: Dictionary = {}
var relations: Array[Dictionary] = []

func configure(authored_schema: Dictionary) -> void:
	schema = authored_schema.duplicate(true)
	for node in schema.nodes:
		nodes[node.id] = node
	for slot in schema.slots:
		slots[slot.id] = slot

func node_count() -> int:
	return nodes.size()

func place_node(slot_id: String, node_id: String) -> bool:
	if not slots.has(slot_id) or not nodes.has(node_id):
		return false
	if nodes[node_id].type not in slots[slot_id].allowed_types:
		return false
	if not placements.has(slot_id):
		placements[slot_id] = []
	if node_id not in placements[slot_id]:
		placements[slot_id].append(node_id)
	return true

func add_relation(from_id: String, relation: String, to_id: String) -> bool:
	var candidate := {"from": from_id, "relation": relation, "to": to_id}
	if candidate not in schema.allowed_relations:
		return false
	if candidate not in relations:
		relations.append(candidate)
	return true

func required_slots_filled(required: Array, evidence: EvidenceRegistry) -> bool:
	for slot_id in required:
		if not placements.has(slot_id):
			return false
		var valid_count := 0
		for node_id in placements[slot_id]:
			var evidence_id := String(nodes[node_id].get("evidence_id", ""))
			if not evidence_id.is_empty() and evidence.get_record(evidence_id).get("valid_for_report", false):
				valid_count += 1
		if valid_count < int(slots[slot_id].minimum_valid_evidence):
			return false
	return true

func snapshot() -> Dictionary:
	return {"placements": placements.duplicate(true), "relations": relations.duplicate(true)}

func restore(data: Dictionary) -> void:
	placements = data.placements.duplicate(true)
	relations.assign(data.relations)
```

- [ ] **Step 4: Write the failing report eligibility test**

Create `tests/test_report_service.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	var chapter := ContentLoader.load_chapter("res://content/chapter_1.json").value
	var board := CaseBoardState.new()
	board.configure(chapter.board)
	board.place_node("actor", "command_access")
	board.place_node("sequence", "time_2314")
	board.place_node("sequence", "command_access")
	board.place_node("motive", "command_access")
	var evidence := EvidenceRegistry.new()
	evidence.configure(chapter.clues)
	evidence.apply_committed_event({"grant_clues": ["camera_2314", "command_access"], "action_count": 5})
	var reports := ReportService.new()
	reports.configure(chapter.reports)
	var accepted := reports.submit("command_coverup", board, evidence)
	a.is_true(accepted.ok, "evidence-backed canonical report accepted")
	a.equals(accepted.player_feedback, "Report submitted.", "correctness is not revealed")
	a.is_true(not reports.submit("mara_sabotage", board, evidence).ok, "second submission rejected")
	var wrong_board := CaseBoardState.new()
	wrong_board.configure(chapter.board)
	wrong_board.place_node("actor", "mara")
	wrong_board.place_node("actor", "manifest_override")
	wrong_board.place_node("sequence", "seal_marks")
	wrong_board.place_node("sequence", "manifest_override")
	wrong_board.place_node("motive", "manifest_override")
	var wrong_evidence := EvidenceRegistry.new()
	wrong_evidence.configure(chapter.clues)
	wrong_evidence.apply_committed_event({"grant_clues": ["seal_marks", "manifest_override"], "action_count": 5})
	var wrong_reports := ReportService.new()
	wrong_reports.configure(chapter.reports)
	var wrong := wrong_reports.submit("mara_sabotage", wrong_board, wrong_evidence)
	a.is_true(wrong.ok, "plausible-wrong evidence-backed report accepted")
	a.equals(wrong.player_feedback, "Report submitted.", "wrong report also hides correctness")
```

- [ ] **Step 5: Run the report test to verify it fails**

Run the standard headless test command.

Expected: FAIL because `ReportService` is undefined.

- [ ] **Step 6: Implement report locking without correctness feedback**

Create `scripts/report/report_service.gd`:

```gdscript
class_name ReportService
extends RefCounted

var definitions: Dictionary = {}
var submitted_hypothesis := ""

func configure(reports: Array) -> void:
	for report in reports:
		definitions[report.id] = report.duplicate(true)

func can_submit(hypothesis_id: String, board: CaseBoardState, evidence: EvidenceRegistry) -> Dictionary:
	if not definitions.has(hypothesis_id):
		return {"ok": false, "error": "unknown hypothesis"}
	var definition: Dictionary = definitions[hypothesis_id]
	if not board.required_slots_filled(definition.required_slots, evidence):
		return {"ok": false, "error": "required board slots are incomplete"}
	for clue_id in definition.required_clues:
		var record := evidence.get_record(clue_id)
		if record.is_empty() or not record.valid_for_report:
			return {"ok": false, "error": "required evidence missing"}
	return {"ok": true}

func submit(hypothesis_id: String, board: CaseBoardState, evidence: EvidenceRegistry) -> Dictionary:
	if not submitted_hypothesis.is_empty():
		return {"ok": false, "error": "report already submitted"}
	var eligibility := can_submit(hypothesis_id, board, evidence)
	if not eligibility.ok:
		return eligibility
	submitted_hypothesis = hypothesis_id
	return {
		"ok": true,
		"hypothesis_id": hypothesis_id,
		"player_feedback": "Report submitted."
	}

func snapshot() -> Dictionary:
	return {"submitted_hypothesis": submitted_hypothesis}

func restore(data: Dictionary) -> void:
	submitted_hypothesis = data.submitted_hypothesis
```

- [ ] **Step 7: Run board and report tests**

Run the standard headless test command.

Expected: `TESTS PASSED`.

- [ ] **Step 8: Commit board/report logic**

```powershell
git add scripts/board/case_board_state.gd scripts/report/report_service.gd tests/test_case_board_state.gd tests/test_report_service.gd
git commit -m "feat: add constrained board and report"
```

### Task 6: Add versioned checkpoint save and corruption recovery

**Files:**
- Create: `tests/test_checkpoint_service.gd`
- Create: `scripts/save/checkpoint_service.gd`

The exact save document is:

```json
{
  "schema_version": 1,
  "chapter_id": "cargo_seal_breach",
  "chapter": {"action_count": 0, "flags": {}, "completed_duties": [], "applied_interactions": [], "triggered_thresholds": []},
  "evidence": {"records": {}},
  "board": {"placements": {}, "relations": []},
  "report": {"submitted_hypothesis": ""}
}
```

- [ ] **Step 1: Write the failing round-trip and fallback tests**

Create `tests/test_checkpoint_service.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	var root := "user://checkpoint_test"
	var service := CheckpointService.new(root)
	service.clear_test_files()
	var start := fixture(0)
	var one := fixture(1)
	var two := fixture(2)
	a.equals(service.save_chapter_start(start), OK, "chapter start saves")
	a.equals(service.save_stable(one), OK, "first checkpoint saves")
	a.equals(service.save_stable(two), OK, "second checkpoint saves and backs up first")
	FileAccess.open(service.current_path, FileAccess.WRITE).store_string("{broken")
	var recovered := service.load_with_recovery()
	a.equals(recovered.source, "backup", "corrupt current uses backup")
	a.equals(recovered.snapshot.chapter.action_count, 1, "backup is previous stable checkpoint")
	FileAccess.open(service.backup_path, FileAccess.WRITE).store_string("bad")
	var fallback := service.load_with_recovery()
	a.equals(fallback.source, "chapter_start", "two corrupt checkpoints use chapter start")
	service.clear_test_files()

func fixture(count: int) -> Dictionary:
	return {
		"schema_version": 1,
		"chapter_id": "cargo_seal_breach",
		"chapter": {"action_count": count, "flags": {}, "completed_duties": [], "applied_interactions": [], "triggered_thresholds": []},
		"evidence": {"records": {}},
		"board": {"placements": {}, "relations": []},
		"report": {"submitted_hypothesis": ""}
	}
```

- [ ] **Step 2: Run the test to verify it fails**

Run the standard headless test command.

Expected: FAIL because `CheckpointService` is undefined.

- [ ] **Step 3: Implement checkpoint, backup, validation, and fallback**

Create `scripts/save/checkpoint_service.gd`:

```gdscript
class_name CheckpointService
extends RefCounted

const SCHEMA_VERSION := 1
var current_path: String
var backup_path: String
var chapter_start_path: String

func _init(root: String = "user://saves") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))
	current_path = root.path_join("checkpoint.json")
	backup_path = root.path_join("checkpoint.backup.json")
	chapter_start_path = root.path_join("chapter_start.json")

func save_chapter_start(snapshot: Dictionary) -> Error:
	return _write_atomic(chapter_start_path, snapshot)

func save_stable(snapshot: Dictionary) -> Error:
	var validation := validate(snapshot)
	if not validation.ok:
		return ERR_INVALID_DATA
	if FileAccess.file_exists(current_path):
		var current_text := FileAccess.get_file_as_string(current_path)
		var backup := FileAccess.open(backup_path, FileAccess.WRITE)
		if backup == null:
			return FileAccess.get_open_error()
		backup.store_string(current_text)
	return _write_atomic(current_path, snapshot)

func load_with_recovery() -> Dictionary:
	for candidate in [
		{"path": current_path, "source": "current"},
		{"path": backup_path, "source": "backup"},
		{"path": chapter_start_path, "source": "chapter_start"}
	]:
		var loaded := _read_valid(candidate.path)
		if loaded.ok:
			return {"ok": true, "source": candidate.source, "snapshot": loaded.snapshot}
	return {"ok": false, "source": "none", "error": "no valid prototype save"}

func validate(snapshot: Dictionary) -> Dictionary:
	for key in ["schema_version", "chapter_id", "chapter", "evidence", "board", "report"]:
		if not snapshot.has(key):
			return {"ok": false, "error": "missing save key: %s" % key}
	if snapshot.schema_version != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported schema version"}
	if snapshot.chapter_id != "cargo_seal_breach":
		return {"ok": false, "error": "unexpected chapter id"}
	if snapshot.chapter.action_count < 0 or snapshot.chapter.action_count > 6:
		return {"ok": false, "error": "invalid action count"}
	var expected_thresholds: Array[String] = []
	if snapshot.chapter.action_count >= 3:
		expected_thresholds.append("alarm_state")
	if snapshot.chapter.action_count >= 5:
		expected_thresholds.append("lockdown_state")
	if Array(snapshot.chapter.triggered_thresholds) != expected_thresholds:
		return {"ok": false, "error": "action/threshold mismatch"}
	return {"ok": true}

func _read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not validate(parsed).ok:
		return {"ok": false}
	return {"ok": true, "snapshot": parsed}

func _write_atomic(path: String, snapshot: Dictionary) -> Error:
	var temp_path := "%s.tmp" % path
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(snapshot, "  "))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(path))

func clear_test_files() -> void:
	for path in [current_path, backup_path, chapter_start_path, "%s.tmp" % current_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
```

- [ ] **Step 4: Run save/recovery tests**

Run the standard headless test command.

Expected: `TESTS PASSED`.

- [ ] **Step 5: Commit save/recovery**

```powershell
git add scripts/save/checkpoint_service.gd tests/test_checkpoint_service.gd
git commit -m "feat: add prototype checkpoint recovery"
```

### Task 7: Build presentation boundaries, player movement, and interaction confirmation

**Files:**
- Create: `scripts/presentation/presentation_events.gd`
- Create: `scripts/player/player_controller.gd`
- Create: `scripts/interaction/interaction_controller.gd`
- Create: `scripts/app/main.gd`
- Create: `scenes/player.tscn`
- Create: `scenes/main.tscn`

- [ ] **Step 1: Create the presentation-only event boundary**

Create `scripts/presentation/presentation_events.gd`:

```gdscript
class_name PresentationEvents
extends Node

signal committed(event: Dictionary)
signal clue_acquired(clue_id: String)
signal threshold_changed(threshold_id: String)
signal caption_requested(text: String)
signal report_ready
signal recovery_notice(source: String)

func publish(event: Dictionary) -> void:
	committed.emit(event)
	for clue_id in event.get("grant_clues", []):
		clue_acquired.emit(clue_id)
	if not event.get("threshold_id", "").is_empty():
		threshold_changed.emit(event.threshold_id)
```

- [ ] **Step 2: Create keyboard movement and intent-only player control**

Create `scripts/player/player_controller.gd`:

```gdscript
class_name PlayerController
extends CharacterBody2D

signal interaction_requested(target_id: String)
@export var speed := 96.0
var nearby_targets: Array[String] = []

func _ready() -> void:
	$InteractionProbe.area_entered.connect(_on_area_entered)
	$InteractionProbe.area_exited.connect(_on_area_exited)

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not nearby_targets.is_empty():
		interaction_requested.emit(nearby_targets[0])

func _on_area_entered(area: Area2D) -> void:
	var target_id := String(area.get_meta("target_id", ""))
	if not target_id.is_empty() and target_id not in nearby_targets:
		nearby_targets.append(target_id)

func _on_area_exited(area: Area2D) -> void:
	nearby_targets.erase(String(area.get_meta("target_id", "")))
```

- [ ] **Step 3: Create the confirmation controller**

Create `scripts/interaction/interaction_controller.gd`:

```gdscript
class_name InteractionController
extends Node

signal confirmation_requested(interaction: Dictionary)
signal free_text_requested(text: String)
var interactions: Dictionary = {}
var pending_id := ""

func configure(authored_interactions: Array) -> void:
	for interaction in authored_interactions:
		interactions[interaction.id] = interaction

func request_target(target_id: String, world_flags: Dictionary) -> bool:
	for interaction in interactions.values():
		if interaction.target != target_id or not _conditions_met(interaction, world_flags):
			continue
		_request(interaction)
		return true
	return false

func _request(interaction: Dictionary) -> void:
	if interaction.advances_time:
		pending_id = interaction.id
		confirmation_requested.emit(interaction)
	else:
		free_text_requested.emit(interaction.text)

func confirm() -> InteractionResult:
	if pending_id.is_empty():
		return null
	var result := InteractionResult.from_content(interactions[pending_id])
	pending_id = ""
	return result

func cancel() -> void:
	pending_id = ""

func _conditions_met(interaction: Dictionary, world_flags: Dictionary) -> bool:
	for flag in interaction.requires_flags:
		if not world_flags.has(flag):
			return false
	for flag in interaction.forbids_flags:
		if world_flags.has(flag):
			return false
	return true
```

- [ ] **Step 4: Wire the deterministic owners in the composition root**

Create `scripts/app/main.gd`:

```gdscript
extends Node

@onready var presentation: PresentationEvents = $PresentationEvents
@onready var interaction: InteractionController = $InteractionController
var chapter := ChapterState.new()
var evidence := EvidenceRegistry.new()
var board := CaseBoardState.new()
var report := ReportService.new()
var saves := CheckpointService.new()
var content: Dictionary

func _ready() -> void:
	var loaded := ContentLoader.load_chapter("res://content/chapter_1.json")
	if not loaded.ok:
		push_error(loaded.error)
		return
	content = loaded.value
	chapter.configure(content.thresholds)
	evidence.configure(content.clues)
	board.configure(content.board)
	report.configure(content.reports)
	interaction.configure(content.interactions)
	var start := make_snapshot()
	saves.save_chapter_start(start)

func commit_interaction(result: InteractionResult) -> Dictionary:
	var event := chapter.apply_interaction(result)
	if not event.error.is_empty():
		return event
	evidence.apply_committed_event(event)
	presentation.publish(event)
	var save_error := saves.save_stable(make_snapshot())
	if save_error != OK:
		push_error("checkpoint failed: %s" % error_string(save_error))
	return event

func make_snapshot() -> Dictionary:
	return {
		"schema_version": CheckpointService.SCHEMA_VERSION,
		"chapter_id": content.get("id", "cargo_seal_breach"),
		"chapter": chapter.snapshot(),
		"evidence": evidence.snapshot(),
		"board": board.snapshot(),
		"report": report.snapshot()
	}
```

- [ ] **Step 5: Create the player scene**

Create `scenes/player.tscn`:

```ini
[gd_scene load_steps=3 format=3]

[ext_resource path="res://scripts/player/player_controller.gd" type="Script" id="1"]

[sub_resource type="CapsuleShape2D" id="Capsule"]
radius = 5.0
height = 12.0

[node name="Player" type="CharacterBody2D"]
script = ExtResource("1")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("Capsule")

[node name="InteractionProbe" type="Area2D" parent="."]
collision_layer = 0
collision_mask = 2

[node name="CollisionShape2D" type="CollisionShape2D" parent="InteractionProbe"]
shape = SubResource("Capsule")
scale = Vector2(2.5, 2.5)
```

- [ ] **Step 6: Create the boot scene**

Create `scenes/main.tscn`:

```ini
[gd_scene load_steps=4 format=3]

[ext_resource path="res://scripts/app/main.gd" type="Script" id="1"]
[ext_resource path="res://scripts/presentation/presentation_events.gd" type="Script" id="2"]
[ext_resource path="res://scripts/interaction/interaction_controller.gd" type="Script" id="3"]

[node name="Main" type="Node"]
script = ExtResource("1")

[node name="PresentationEvents" type="Node" parent="."]
script = ExtResource("2")

[node name="InteractionController" type="Node" parent="."]
script = ExtResource("3")
```

- [ ] **Step 7: Run all headless tests and parse the boot scene**

Run:

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --headless --path . --editor --quit
& $Godot --headless --path . --script res://tests/run_tests.gd
```

Expected: clean import with no parser errors, then `TESTS PASSED`.

- [ ] **Step 8: Commit interaction boundaries**

```powershell
git add scripts/presentation/presentation_events.gd scripts/player/player_controller.gd scripts/interaction/interaction_controller.gd scripts/app/main.gd scenes/player.tscn scenes/main.tscn
git commit -m "feat: wire prototype interaction boundaries"
```

### Task 8: Build the cargo room and exact 10–15 minute playable script

**Files:**
- Create: `scenes/cargo_room.tscn`
- Create: `scenes/ui/hud.tscn`
- Create: `scenes/ui/dialogue_panel.tscn`
- Create: `scenes/ui/case_board.tscn`
- Create: `scenes/ui/report_panel.tscn`
- Create: `scenes/ui/recovery_notice.tscn`
- Create: `scripts/ui/hud.gd`
- Create: `scripts/ui/dialogue_panel.gd`
- Create: `scripts/ui/case_board.gd`
- Create: `scripts/ui/report_panel.gd`

The playable cadence is fixed for the first test build:

1. `0:00–1:00` briefing and free route reading.
2. `1:00–2:30` Action 1: log reversed seal marks.
3. `2:30–4:00` Action 2: reconcile K-Black manifest override.
4. `4:00–5:30` Action 3: question Mara; amber alarm, crowd loop thins, Mara becomes guarded.
5. `5:30–7:30` Action 4: archive the 23:14 static image.
6. `7:30–9:30` Action 5: recover C0-ASH audit; red lockdown, terminal switches to report-only.
7. `9:30–12:30` freely review four clues and arrange the six-node board.
8. `12:30–15:00` choose one of two report hypotheses and Action 6: submit; show one neutral prototype conclusion.

- [ ] **Step 1: Create the HUD controller**

Create `scripts/ui/hud.gd`:

```gdscript
extends CanvasLayer

@onready var action_label: Label = %ActionLabel
@onready var state_label: Label = %StateLabel
@onready var caption_label: Label = %CaptionLabel

func show_committed(event: Dictionary) -> void:
	action_label.text = "MEANINGFUL ACTIONS %d / 6" % event.action_count

func show_threshold(threshold_id: String) -> void:
	state_label.text = "AMBER — SEAL REVIEW ESCALATED" if threshold_id == "alarm_state" else "RED — BAY SEALED / REPORT REQUIRED"

func show_caption(text: String) -> void:
	caption_label.text = text

func set_text_scale(scale: float) -> void:
	for label in [action_label, state_label, caption_label]:
		label.add_theme_font_size_override("font_size", roundi(16.0 * scale))
```

- [ ] **Step 2: Create exact text presentation**

Create `scripts/ui/dialogue_panel.gd`:

```gdscript
extends Control

signal confirmed
signal cancelled
@onready var speaker_label: Label = %SpeakerLabel
@onready var body_label: RichTextLabel = %BodyLabel
var awaiting_confirmation := false

func present(speaker: String, body: String) -> void:
	speaker_label.text = speaker
	body_label.text = body
	awaiting_confirmation = false
	show()

func present_confirmation(interaction: Dictionary) -> void:
	speaker_label.text = interaction.prompt
	body_label.text = interaction.confirmation
	awaiting_confirmation = true
	show()

func dismiss() -> void:
	awaiting_confirmation = false
	hide()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not awaiting_confirmation:
		return
	if event.is_action_pressed("ui_accept"):
		confirmed.emit()
		dismiss()
	elif event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		dismiss()
```

- [ ] **Step 3: Create keyboard-only board presentation**

Create `scripts/ui/case_board.gd`:

```gdscript
extends Control

signal report_requested
var board: CaseBoardState
var evidence: EvidenceRegistry
var node_definitions: Dictionary = {}
var clue_definitions: Dictionary = {}
var node_ids: Array[String] = []
var relation_options: Array[Dictionary] = []
var focus_order := ["actor", "sequence", "motive", "relations", "report"]
var focus_index := 0
var option_index := 0

func configure(model: CaseBoardState, schema: Dictionary, registry: EvidenceRegistry, clues: Array) -> void:
	board = model
	evidence = registry
	for node in schema.nodes:
		node_ids.append(node.id)
		node_definitions[node.id] = node
	for clue in clues:
		clue_definitions[clue.id] = clue
	relation_options.assign(schema.allowed_relations)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_right"):
		focus_index = wrapi(focus_index + 1, 0, focus_order.size())
		option_index = 0
		_refresh()
	elif event.is_action_pressed("ui_left"):
		focus_index = wrapi(focus_index - 1, 0, focus_order.size())
		option_index = 0
		_refresh()
	elif event.is_action_pressed("ui_down"):
		option_index += 1
		_refresh()
	elif event.is_action_pressed("ui_up"):
		option_index -= 1
		_refresh()
	elif event.is_action_pressed("ui_accept"):
		_accept_current()
	elif event.is_action_pressed("ui_cancel"):
		hide()

func _accept_current() -> void:
	var focus := focus_order[focus_index]
	if focus in ["actor", "sequence", "motive"]:
		var node_id := node_ids[wrapi(option_index, 0, node_ids.size())]
		board.place_node(focus, node_id)
		var evidence_id := String(node_definitions[node_id].get("evidence_id", ""))
		if not evidence_id.is_empty():
			evidence.mark_reviewed(evidence_id)
	elif focus == "relations":
		var relation := relation_options[wrapi(option_index, 0, relation_options.size())]
		board.add_relation(relation.from, relation.relation, relation.to)
	else:
		report_requested.emit()
	_refresh()

func _refresh() -> void:
	var focus := focus_order[focus_index]
	%FocusLabel.text = "FOCUS: %s" % focus.to_upper()
	if focus in ["actor", "sequence", "motive"]:
		var node_id := node_ids[wrapi(option_index, 0, node_ids.size())]
		%OptionLabel.text = "NODE: %s" % node_definitions[node_id].label
		var evidence_id := String(node_definitions[node_id].get("evidence_id", ""))
		%EvidenceText.text = "" if evidence_id.is_empty() else clue_definitions[evidence_id].body
	elif focus == "relations":
		var relation := relation_options[wrapi(option_index, 0, relation_options.size())]
		%OptionLabel.text = "%s %s %s" % [relation.from, relation.relation, relation.to]
		%EvidenceText.text = ""
	else:
		%OptionLabel.text = "OPEN REPORT"
		%EvidenceText.text = ""
	%PlacedLabel.text = "PLACED: %s | RELATIONS: %d" % [JSON.stringify(board.placements), board.relations.size()]
```

- [ ] **Step 4: Create report warning and one-shot intent**

Create `scripts/ui/report_panel.gd`:

```gdscript
extends Control

signal submit_requested(hypothesis_id: String)
var hypothesis_ids := ["command_coverup", "mara_sabotage"]
var selected_index := 0

func show_review_warning(unreviewed_ids: Array[String]) -> void:
	%ReviewWarning.text = "" if unreviewed_ids.is_empty() else "UNREVIEWED EVIDENCE: %s. Submission remains available." % ", ".join(unreviewed_ids)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_left"):
		selected_index = wrapi(selected_index - 1, 0, hypothesis_ids.size())
		_refresh()
	elif event.is_action_pressed("ui_right"):
		selected_index = wrapi(selected_index + 1, 0, hypothesis_ids.size())
		_refresh()
	elif event.is_action_pressed("ui_accept"):
		submit_requested.emit(hypothesis_ids[selected_index])
	elif event.is_action_pressed("ui_cancel"):
		hide()

func _refresh() -> void:
	%HypothesisLabel.text = hypothesis_ids[selected_index]
```

- [ ] **Step 5: Create the five UI scenes with explicit node contracts**

Create `scenes/ui/hud.tscn`:

```ini
[gd_scene load_steps=2 format=3]
[ext_resource path="res://scripts/ui/hud.gd" type="Script" id="1"]
[node name="HUD" type="CanvasLayer"]
script = ExtResource("1")
[node name="ActionLabel" type="Label" parent="."]
unique_name_in_owner = true
text = "MEANINGFUL ACTIONS 0 / 6"
[node name="StateLabel" type="Label" parent="."]
unique_name_in_owner = true
position = Vector2(0, 24)
text = "GREEN — ROUTINE"
[node name="CaptionLabel" type="Label" parent="."]
unique_name_in_owner = true
position = Vector2(0, 328)
text = "[Machinery hum; distant shift traffic]"
```

Create `scenes/ui/dialogue_panel.tscn`:

```ini
[gd_scene load_steps=2 format=3]
[ext_resource path="res://scripts/ui/dialogue_panel.gd" type="Script" id="1"]
[node name="DialoguePanel" type="Control"]
script = ExtResource("1")
[node name="SpeakerLabel" type="Label" parent="."]
unique_name_in_owner = true
[node name="BodyLabel" type="RichTextLabel" parent="."]
unique_name_in_owner = true
position = Vector2(0, 24)
size = Vector2(600, 112)
fit_content = true
```

Create `scenes/ui/case_board.tscn`:

```ini
[gd_scene load_steps=2 format=3]
[ext_resource path="res://scripts/ui/case_board.gd" type="Script" id="1"]
[node name="CaseBoard" type="Control"]
script = ExtResource("1")
[node name="Title" type="Label" parent="."]
text = "CASE BOARD — movement and arrangement do not advance time"
[node name="FocusLabel" type="Label" parent="."]
unique_name_in_owner = true
position = Vector2(0, 24)
text = "FOCUS: ACTOR"
[node name="OptionLabel" type="Label" parent="."]
unique_name_in_owner = true
position = Vector2(0, 48)
text = "NODE: mara"
[node name="PlacedLabel" type="Label" parent="."]
unique_name_in_owner = true
position = Vector2(0, 72)
text = "PLACED: {} | RELATIONS: 0"
[node name="EvidenceText" type="Label" parent="."]
unique_name_in_owner = true
position = Vector2(0, 104)
size = Vector2(600, 80)
autowrap_mode = 2
```

Create `scenes/ui/report_panel.tscn`:

```ini
[gd_scene load_steps=2 format=3]
[ext_resource path="res://scripts/ui/report_panel.gd" type="Script" id="1"]
[node name="ReportPanel" type="Control"]
script = ExtResource("1")
[node name="HypothesisLabel" type="Label" parent="."]
unique_name_in_owner = true
text = "command_coverup"
[node name="ReviewWarning" type="Label" parent="."]
unique_name_in_owner = true
position = Vector2(0, 24)
[node name="Submit" type="Button" parent="."]
position = Vector2(0, 56)
text = "SUBMIT — TIME ADVANCES — CANNOT REVISE"
```

Create `scenes/ui/recovery_notice.tscn`:

```ini
[gd_scene format=3]
[node name="RecoveryNotice" type="PanelContainer"]
[node name="Label" type="Label" parent="."]
text = "The latest checkpoint was damaged. A previous stable checkpoint was restored."
```

- [ ] **Step 6: Create the fixed-camera room scene contract**

Create `scenes/cargo_room.tscn`:

```ini
[gd_scene load_steps=3 format=3]
[ext_resource path="res://scenes/player.tscn" type="PackedScene" id="1"]
[sub_resource type="RectangleShape2D" id="InteractionShape"]
size = Vector2(24, 24)
[node name="CargoRoom" type="Node2D"]
[node name="FloorAndWalls" type="TileMapLayer" parent="."]
[node name="MachineryAndGreenery" type="TileMapLayer" parent="."]
[node name="Signage" type="TileMapLayer" parent="."]
[node name="InteractionAnchors" type="Node2D" parent="."]
[node name="SealC17" type="Area2D" parent="InteractionAnchors"]
position = Vector2(96, 112)
collision_layer = 2
collision_mask = 0
metadata/target_id = "seal_c17"
[node name="CollisionShape2D" type="CollisionShape2D" parent="InteractionAnchors/SealC17"]
shape = SubResource("InteractionShape")
[node name="CargoTerminal" type="Area2D" parent="InteractionAnchors"]
position = Vector2(496, 96)
collision_layer = 2
collision_mask = 0
metadata/target_id = "cargo_terminal"
[node name="CollisionShape2D" type="CollisionShape2D" parent="InteractionAnchors/CargoTerminal"]
shape = SubResource("InteractionShape")
[node name="Mara" type="Area2D" parent="InteractionAnchors"]
position = Vector2(320, 216)
collision_layer = 2
collision_mask = 0
metadata/target_id = "mara"
[node name="CollisionShape2D" type="CollisionShape2D" parent="InteractionAnchors/Mara"]
shape = SubResource("InteractionShape")
[node name="SurveillanceStation" type="Area2D" parent="InteractionAnchors"]
position = Vector2(512, 264)
collision_layer = 2
collision_mask = 0
metadata/target_id = "surveillance_station"
[node name="CollisionShape2D" type="CollisionShape2D" parent="InteractionAnchors/SurveillanceStation"]
shape = SubResource("InteractionShape")
[node name="Player" parent="." instance=ExtResource("1")]
position = Vector2(64, 288)
[node name="Camera2D" type="Camera2D" parent="."]
position = Vector2(320, 180)
position_smoothing_enabled = false
```

- [ ] **Step 7: Replace the composition root with complete UI and interaction wiring**

Replace `scripts/app/main.gd` with:

```gdscript
extends Node

@onready var presentation: PresentationEvents = $PresentationEvents
@onready var interaction: InteractionController = $InteractionController
@onready var player: PlayerController = $CargoRoom/Player
@onready var hud: CanvasLayer = $HUD
@onready var dialogue: Control = $DialoguePanel
@onready var board_ui: Control = $CaseBoard
@onready var report_ui: Control = $ReportPanel
@onready var recovery_notice: Control = $RecoveryNotice
var chapter := ChapterState.new()
var evidence := EvidenceRegistry.new()
var board := CaseBoardState.new()
var report := ReportService.new()
var saves := CheckpointService.new()
var content: Dictionary

func _ready() -> void:
	var loaded := ContentLoader.load_chapter("res://content/chapter_1.json")
	if not loaded.ok:
		push_error(loaded.error)
		return
	content = loaded.value
	chapter.configure(content.thresholds)
	evidence.configure(content.clues)
	board.configure(content.board)
	report.configure(content.reports)
	interaction.configure(content.interactions)
	board_ui.configure(board, content.board, evidence, content.clues)
	player.interaction_requested.connect(_on_interaction_requested)
	interaction.confirmation_requested.connect(dialogue.present_confirmation)
	dialogue.confirmed.connect(_on_interaction_confirmed)
	dialogue.cancelled.connect(interaction.cancel)
	board_ui.report_requested.connect(_open_report)
	report_ui.submit_requested.connect(_on_report_requested)
	presentation.committed.connect(hud.show_committed)
	presentation.threshold_changed.connect(_on_threshold_changed)
	presentation.caption_requested.connect(hud.show_caption)
	board_ui.hide()
	report_ui.hide()
	recovery_notice.hide()
	var recovered := saves.load_with_recovery()
	if recovered.ok:
		_restore_snapshot(recovered.snapshot)
		if recovered.source != "current":
			recovery_notice.show()
	else:
		saves.save_chapter_start(make_snapshot())
	dialogue.present(content.briefing.speaker, "%s\n\n%s" % [content.briefing.text, content.briefing.time_rule])

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_board"):
		board_ui.visible = not board_ui.visible

func _on_interaction_requested(target_id: String) -> void:
	interaction.request_target(target_id, chapter.flags)

func _on_interaction_confirmed() -> void:
	var result := interaction.confirm()
	if result == null:
		return
	var event := commit_interaction(result)
	if event.error.is_empty():
		dialogue.present("SHIFT LOG", event.text)

func _on_threshold_changed(threshold_id: String) -> void:
	hud.show_threshold(threshold_id)
	for threshold in content.thresholds:
		if threshold.id == threshold_id:
			presentation.caption_requested.emit(threshold.caption)
			dialogue.present("MARA", threshold.npc_line)
			return

func _open_report() -> void:
	report_ui.show_review_warning(evidence.unreviewed_ids())
	if report.can_submit("command_coverup", board, evidence).ok or report.can_submit("mara_sabotage", board, evidence).ok:
		presentation.report_ready.emit()
	report_ui.show()
	board_ui.hide()

func _on_report_requested(hypothesis_id: String) -> void:
	var result := submit_report(hypothesis_id)
	if not result.ok:
		dialogue.present("REPORT BLOCKED", result.get("error", "Board evidence is incomplete."))
		return
	report_ui.hide()
	dialogue.present(result.conclusion_copy.title, "%s\n\n%s\n\n%s" % [
		result.conclusion_copy.body,
		result.conclusion_copy.command_line,
		result.conclusion_copy.mara_line
	])

func commit_interaction(result: InteractionResult) -> Dictionary:
	var event := chapter.apply_interaction(result)
	if not event.error.is_empty():
		return event
	evidence.apply_committed_event(event)
	presentation.publish(event)
	var save_error := saves.save_stable(make_snapshot())
	if save_error != OK:
		push_error("checkpoint failed: %s" % error_string(save_error))
	return event

func submit_report(hypothesis_id: String) -> Dictionary:
	var warning_ids := evidence.unreviewed_ids()
	var result := report.submit(hypothesis_id, board, evidence)
	if not result.ok:
		return result
	var report_action := InteractionResult.from_content(content.interactions[5])
	var event := commit_interaction(report_action)
	return {
		"ok": event.error.is_empty(),
		"player_feedback": result.player_feedback,
		"unreviewed_warning": warning_ids,
		"conclusion_copy": content.conclusion_copy
	}

func make_snapshot() -> Dictionary:
	return {
		"schema_version": CheckpointService.SCHEMA_VERSION,
		"chapter_id": content.get("id", "cargo_seal_breach"),
		"chapter": chapter.snapshot(),
		"evidence": evidence.snapshot(),
		"board": board.snapshot(),
		"report": report.snapshot()
	}

func _restore_snapshot(snapshot: Dictionary) -> void:
	chapter.restore(snapshot.chapter)
	evidence.restore(snapshot.evidence)
	board.restore(snapshot.board)
	report.restore(snapshot.report)
```

- [ ] **Step 8: Update the boot scene to instantiate room and UI**

Replace `scenes/main.tscn` with:

```ini
[gd_scene load_steps=10 format=3]
[ext_resource path="res://scripts/app/main.gd" type="Script" id="1"]
[ext_resource path="res://scripts/presentation/presentation_events.gd" type="Script" id="2"]
[ext_resource path="res://scripts/interaction/interaction_controller.gd" type="Script" id="3"]
[ext_resource path="res://scenes/cargo_room.tscn" type="PackedScene" id="4"]
[ext_resource path="res://scenes/ui/hud.tscn" type="PackedScene" id="5"]
[ext_resource path="res://scenes/ui/dialogue_panel.tscn" type="PackedScene" id="6"]
[ext_resource path="res://scenes/ui/case_board.tscn" type="PackedScene" id="7"]
[ext_resource path="res://scenes/ui/report_panel.tscn" type="PackedScene" id="8"]
[ext_resource path="res://scenes/ui/recovery_notice.tscn" type="PackedScene" id="9"]
[node name="Main" type="Node"]
script = ExtResource("1")
[node name="PresentationEvents" type="Node" parent="."]
script = ExtResource("2")
[node name="InteractionController" type="Node" parent="."]
script = ExtResource("3")
[node name="CargoRoom" parent="." instance=ExtResource("4")]
[node name="HUD" parent="." instance=ExtResource("5")]
[node name="DialoguePanel" parent="." instance=ExtResource("6")]
[node name="CaseBoard" parent="." instance=ExtResource("7")]
[node name="ReportPanel" parent="." instance=ExtResource("8")]
[node name="RecoveryNotice" parent="." instance=ExtResource("9")]
```

- [ ] **Step 9: Verify clean scene import**

Run:

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --headless --path . --editor --quit
```

Expected: exit code `0` with no parse, missing-node, or missing-resource errors.

- [ ] **Step 10: Commit the playable scene contract**

```powershell
git add scenes/cargo_room.tscn scenes/main.tscn scenes/ui scripts/ui
git commit -m "feat: add Cargo room and prototype UI"
```

### Task 9: Produce measurable original placeholder art and room mood

**Files:**
- Create: `assets/art/cargo_tiles.png`
- Create: `assets/art/worker.png`
- Create: `assets/art/mara.png`
- Create: `assets/art/crowd_strip.png`
- Create: `assets/art/surveillance.png`
- Create: `assets/art/signs.png`
- Create: `docs/prototype/artifact-checklist.md`
- Create: `assets/provenance.csv`
- Modify: `scenes/cargo_room.tscn`

Binary assets are created by a human or a clearly licensed tool, not generated from or traced over the founder’s GPT-Image reference. The reference may be viewed only for broad mood, density, and material contrast.

- [ ] **Step 1: Create the art acceptance checklist**

Create `docs/prototype/artifact-checklist.md`:

```markdown
# Prototype Artifact Checklist

## Visual contract
- Virtual resolution: 640×360; integer 2× test window at 1280×720.
- Pixel grid: 16×16 tiles; nearest-neighbor filtering; no smoothing.
- Palette: 20 opaque colors maximum. Anchors: void `#090B12`, steel `#202936`, edge `#465466`, cyan `#28D7D0`, amber `#F2A93B`, alarm red `#E34B4B`, plant dark `#234A39`, plant light `#63A85B`, paper `#D7D2BA`.
- Room footprint: 40×22.5 tiles visible in one fixed camera; playable floor is 32×15 tiles.
- Readability: terminal, Mara, seal C-17, and surveillance station each use a distinct silhouette plus a text/icon marker.
- Lights: maximum three PointLight2D nodes and one CanvasModulate. No normal maps, shadows, bloom dependency, or flashing faster than 3 Hz.
- Escalation: action 3 changes status lamps green→amber and removes one crowd loop; action 5 changes lamps amber→red, closes one bulkhead, and labels REPORT REQUIRED.

## Minimum modular tile list
1. steel floor plain
2. steel floor seam horizontal
3. steel floor seam vertical
4. hazard stripe horizontal
5. hazard stripe vertical
6. wall north
7. wall south
8. wall west
9. wall east
10. inner corner
11. outer corner
12. cargo rail horizontal
13. cargo rail vertical
14. sealed bulkhead closed
15. sealed bulkhead open
16. terminal base
17. terminal cyan screen
18. crate small
19. BIO-6 container
20. pipe horizontal
21. pipe vertical
22. pipe elbow
23. vent fan frame A
24. vent fan frame B
25. planter base
26. vine overlay sparse
27. vine overlay dense
28. window frame
29. starfield window
30. status lamp green/amber/red strip

## Sprites and frames
- Player sheet: 16×24 per frame; idle 2 frames and walk 4 frames for each of four directions; 24 frames total.
- Mara sheet: 16×24 per frame; idle 2 frames for four directions plus guarded idle 2 frames facing south; 10 frames total.
- Crowd strip: three 12×20 silhouettes, two-frame walk each; non-interactive and behind glass/rail.
- Surveillance image: one original 320×180 still, monochrome blue-gray, with visible BIO-6 on Lane 2, Mara outside the boundary, and text `23:14:02`.
- Signs sheet: `CARGO C`, `SEAL C-17`, `AUDIT`, `EXIT`, terminal icon, camera icon, warning triangle, leaf/air icon. Critical text remains duplicated in UI.

## Layout review
- Spawn at bottom-left beside SHIFT IN.
- Seal C-17 at upper-left.
- BIO-6 lane crosses center.
- Mara stands center-right with clear 24 px empty silhouette margin.
- Terminal at upper-right.
- Surveillance station at lower-right.
- Greenery grows from two machinery planters and one pipe seam; it never obscures collision or interaction markers.
- Background crowd crosses behind the north observation glass, producing density without interactable ambiguity.
```

- [ ] **Step 2: Create every listed PNG to the exact dimensions**

Use a pixel editor and save:

```text
assets/art/cargo_tiles.png      256×256 RGBA, 16×16 grid
assets/art/worker.png           96×96 RGBA, frames arranged on 16×24 grid
assets/art/mara.png             80×72 RGBA, frames arranged on 16×24 grid
assets/art/crowd_strip.png      72×20 RGBA
assets/art/surveillance.png     320×180 RGBA
assets/art/signs.png            256×32 RGBA
```

Expected review: all pixels align to the stated grid; `surveillance.png` visibly encodes the clue without relying on its blue tint.

- [ ] **Step 3: Start the provenance ledger with exact fields**

Create `assets/provenance.csv`:

```csv
path,creator,creation_date,tool_or_source,license_or_rights,ai_use,input_source,modifications,reviewer,status
assets/art/cargo_tiles.png,Prototype team,YYYY-MM-DD,Human-authored pixel editor,Original work owned by project,None,Project Forge design spec,Original modular cargo tiles,Founder,review-required
assets/art/worker.png,Prototype team,YYYY-MM-DD,Human-authored pixel editor,Original work owned by project,None,Project Forge design spec,Original player sprite,Founder,review-required
assets/art/mara.png,Prototype team,YYYY-MM-DD,Human-authored pixel editor,Original work owned by project,None,Project Forge design spec,Original Mara sprite,Founder,review-required
assets/art/crowd_strip.png,Prototype team,YYYY-MM-DD,Human-authored pixel editor,Original work owned by project,None,Project Forge design spec,Original background silhouettes,Founder,review-required
assets/art/surveillance.png,Prototype team,YYYY-MM-DD,Human-authored pixel editor,Original work owned by project,None,Authored chapter facts,Original clue composition; no reference tracing,Founder,review-required
assets/art/signs.png,Prototype team,YYYY-MM-DD,Human-authored pixel editor,Original work owned by project,None,Project Forge terminology,Original signs and icons,Founder,review-required
```

Replace each `YYYY-MM-DD` with the actual creation date before committing. `status` becomes `approved` only after the founder verifies origin and rights.

- [ ] **Step 4: Populate TileSet resources and visual nodes in the editor**

In `scenes/cargo_room.tscn`, assign `cargo_tiles.png` as a 16×16 atlas, paint the exact layout from the checklist, assign sprites, and add:

```text
CanvasModulate: color #B8C2D0
PointLight2D SealLight: energy 0.55, texture_scale 0.65, cyan
PointLight2D TerminalLight: energy 0.45, texture_scale 0.55, cyan
PointLight2D StatusLight: energy 0.60, texture_scale 0.50, green/amber/red by threshold
```

Expected: the whole route reads at 640×360 with no camera pan, and disabling all three lights does not hide any critical target.

- [ ] **Step 5: Run an in-editor visual review at 1× and 2×**

Run:

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --path . --editor
```

Review at 640×360 and 1280×720. Record pass/fail beside every visual checklist line.

- [ ] **Step 6: Commit original prototype art**

```powershell
git add assets/art assets/provenance.csv docs/prototype/artifact-checklist.md scenes/cargo_room.tscn
git commit -m "feat: add original Cargo prototype art"
```

### Task 10: Add ambience, cues, captions, and accessibility contract

**Files:**
- Create: `assets/audio/cargo_ambience.ogg`
- Create: `assets/audio/tension_low.ogg`
- Create: `assets/audio/tension_high.ogg`
- Create: `assets/audio/time_advance.wav`
- Create: `assets/audio/clue_acquired.wav`
- Create: `assets/audio/board_ready.wav`
- Create: `assets/audio/warning.wav`
- Create: `content/copy/accessibility_captions.json`
- Create: `default_bus_layout.tres`
- Create: `tests/test_accessibility_contract.gd`
- Modify: `assets/provenance.csv`
- Modify: `scenes/main.tscn`
- Modify: `scripts/app/main.gd`

Audio acceptance specifications:

```text
cargo_ambience.ogg  45–75 s seamless stereo loop; ventilation, belt motor, distant crowd; -20 LUFS integrated target
tension_low.ogg     30–60 s seamless stereo loop; restrained pulse after action 3; -24 LUFS
tension_high.ogg    30–60 s seamless stereo loop; denser low pulse after action 5; -24 LUFS
time_advance.wav    350–550 ms descending two-hit metal clock; perceptually distinct from all other cues
clue_acquired.wav   250–450 ms rising paper/data chirp
board_ready.wav     300–500 ms stable three-note chord
warning.wav         500–900 ms low bulkhead thump plus short alarm
```

- [ ] **Step 1: Write the failing accessibility data test**

Create `tests/test_accessibility_contract.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	for action in ["move_up", "move_down", "move_left", "move_right", "interact", "open_board"]:
		a.is_true(InputMap.has_action(action), "input action exists: %s" % action)
	var captions: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/copy/accessibility_captions.json"))
	a.equals(captions.keys().size(), 7, "every gameplay audio class has a caption")
	for key in ["cargo_ambience", "time_advance", "clue_acquired", "board_ready", "warning", "alarm_state", "lockdown_state"]:
		a.is_true(captions.has(key), "caption exists: %s" % key)
	var chapter := ContentLoader.load_chapter("res://content/chapter_1.json").value
	for clue in chapter.clues:
		a.is_true(clue.body.length() > 20, "clue has text, not color-only: %s" % clue.id)
```

- [ ] **Step 2: Run the test to verify it fails**

Run the standard headless test command.

Expected: FAIL because the captions file is missing.

- [ ] **Step 3: Add exact captions**

Create `content/copy/accessibility_captions.json`:

```json
{
  "cargo_ambience": "[Ventilation, cargo belts, and distant shift traffic]",
  "time_advance": "[Shift marker: meaningful action recorded]",
  "clue_acquired": "[Evidence added]",
  "board_ready": "[Case board ready to submit]",
  "warning": "[Warning tone]",
  "alarm_state": "[Amber klaxon: seal review escalated]",
  "lockdown_state": "[Bulkhead lock: Bay C sealed]"
}
```

- [ ] **Step 4: Create or license audio to the measurable spec**

Produce the seven files listed above. Add one provenance row per file using the same ledger fields, with actual creator, date, tool/source, commercial rights, AI use, input source, modifications, reviewer, and status. Do not use unlicensed samples, full voice-over, or runtime-generated audio.

- [ ] **Step 5: Add audio players with exact stream assignments**

Change the scene header to `load_steps=15`, add these resources beside the existing resources, and add the players under `Main` in `scenes/main.tscn`:

```ini
[ext_resource path="res://assets/audio/cargo_ambience.ogg" type="AudioStream" id="10"]
[ext_resource path="res://assets/audio/time_advance.wav" type="AudioStream" id="11"]
[ext_resource path="res://assets/audio/clue_acquired.wav" type="AudioStream" id="12"]
[ext_resource path="res://assets/audio/board_ready.wav" type="AudioStream" id="13"]
[ext_resource path="res://assets/audio/warning.wav" type="AudioStream" id="14"]
[node name="CargoAmbience" type="AudioStreamPlayer" parent="."]
bus = &"Ambience"
stream = ExtResource("10")
autoplay = true
[node name="TensionBed" type="AudioStreamPlayer" parent="."]
bus = &"Music"
[node name="TimeAdvanceCue" type="AudioStreamPlayer" parent="."]
bus = &"SFX"
stream = ExtResource("11")
[node name="ClueCue" type="AudioStreamPlayer" parent="."]
bus = &"SFX"
stream = ExtResource("12")
[node name="BoardReadyCue" type="AudioStreamPlayer" parent="."]
bus = &"SFX"
stream = ExtResource("13")
[node name="WarningCue" type="AudioStreamPlayer" parent="."]
bus = &"SFX"
stream = ExtResource("14")
```

Create `default_bus_layout.tres`:

```ini
[gd_resource format=3]

[resource]
bus/0/name = &"Master"
bus/0/solo = false
bus/0/mute = false
bus/0/bypass_fx = false
bus/0/volume_db = 0.0
bus/0/send = &""
bus/1/name = &"Ambience"
bus/1/solo = false
bus/1/mute = false
bus/1/bypass_fx = false
bus/1/volume_db = 0.0
bus/1/send = &"Master"
bus/2/name = &"Music"
bus/2/solo = false
bus/2/mute = false
bus/2/bypass_fx = false
bus/2/volume_db = 0.0
bus/2/send = &"Master"
bus/3/name = &"SFX"
bus/3/solo = false
bus/3/mute = false
bus/3/bypass_fx = false
bus/3/volume_db = 0.0
bus/3/send = &"Master"
```

Crossfade `tension_low` at action 3 and `tension_high` at action 5 over `0.75` seconds; do not add a third escalation layer.

- [ ] **Step 6: Wire cue playback and captions to committed events**

Add these connections inside `_ready()` in `scripts/app/main.gd` after the existing presentation connections:

```gdscript
	presentation.committed.connect(_on_audio_committed)
	presentation.clue_acquired.connect(_on_audio_clue_acquired)
	presentation.report_ready.connect(_on_audio_report_ready)
```

Add these methods to `scripts/app/main.gd`:

```gdscript
func _on_audio_committed(_event: Dictionary) -> void:
	$TimeAdvanceCue.play()
	hud.show_caption("[Shift marker: meaningful action recorded]")

func _on_audio_clue_acquired(_clue_id: String) -> void:
	$ClueCue.play()
	hud.show_caption("[Evidence added]")

func _on_audio_report_ready() -> void:
	$BoardReadyCue.play()
	hud.show_caption("[Case board ready to submit]")

func play_threshold_audio(threshold_id: String) -> void:
	$WarningCue.play()
	var next_stream: AudioStream = load(
		"res://assets/audio/tension_low.ogg"
		if threshold_id == "alarm_state"
		else "res://assets/audio/tension_high.ogg"
	)
	var tween := create_tween()
	tween.tween_property($TensionBed, "volume_db", -40.0, 0.375)
	tween.tween_callback(func():
		$TensionBed.stream = next_stream
		$TensionBed.play()
	)
	tween.tween_property($TensionBed, "volume_db", 0.0, 0.375)
```

Add this final line inside the existing `_on_threshold_changed(threshold_id)` method before its loop:

```gdscript
	play_threshold_audio(threshold_id)
```

- [ ] **Step 7: Run tests and accessibility smoke checks**

Run the standard headless test command.

Expected: `TESTS PASSED`.

Manually test:

```text
Keyboard-only: WASD/arrows move; E interacts; B opens board; arrows/Tab navigate; Enter confirms; Esc closes.
Text scale: 100%, 125%, 150%; no clipping in briefing, dialogue, evidence, board, report, or recovery notice.
Reduced effects: lights can be reduced to 50%; no critical information disappears.
No color-only clue: each status has icon/label and each clue has readable text.
Captions: every listed cue produces its exact caption.
```

- [ ] **Step 8: Commit audio and accessibility**

```powershell
git add assets/audio assets/provenance.csv content/copy/accessibility_captions.json default_bus_layout.tres scenes/main.tscn scripts/app/main.gd tests/test_accessibility_contract.gd
git commit -m "feat: add prototype audio and accessibility cues"
```

### Task 11: Prove the six-action integrated state flow

**Files:**
- Create: `tests/test_prototype_playthrough.gd`
- Modify: `scripts/core/chapter_state.gd`

- [ ] **Step 1: Write the failing integrated playthrough test**

Create `tests/test_prototype_playthrough.gd`:

```gdscript
extends RefCounted

func run(a) -> void:
	var chapter_data := ContentLoader.load_chapter("res://content/chapter_1.json").value
	var state := ChapterState.new()
	state.configure(chapter_data.thresholds)
	var evidence := EvidenceRegistry.new()
	evidence.configure(chapter_data.clues)
	for index in range(5):
		var event := state.apply_interaction(InteractionResult.from_content(chapter_data.interactions[index]))
		evidence.apply_committed_event(event)
	a.equals(state.action_count, 5, "five pre-report actions committed")
	a.equals(state.completed_duties, ["seal_check", "manifest_check", "flow_check"], "three duties complete")
	a.equals(evidence.collected_ids(), ["camera_2314", "command_access", "manifest_override", "seal_marks"], "exactly four clues collected")
	a.equals(state.triggered_thresholds, ["alarm_state", "lockdown_state"], "exactly two escalations")
	var board := CaseBoardState.new()
	board.configure(chapter_data.board)
	board.place_node("actor", "command_access")
	board.place_node("sequence", "time_2314")
	board.place_node("sequence", "command_access")
	board.place_node("motive", "manifest_override")
	var reports := ReportService.new()
	reports.configure(chapter_data.reports)
	a.is_true(reports.submit("command_coverup", board, evidence).ok, "canonical report is evidence-backed")
	var final_event := state.apply_interaction(InteractionResult.from_content(chapter_data.interactions[5]))
	a.equals(final_event.action_count, 6, "report is the sixth meaningful action")
	a.is_true(state.flags.has("report_submitted"), "prototype reaches one conclusion state")
	a.is_true(state.is_prototype_complete(), "completion requires report at action six")
```

- [ ] **Step 2: Run the integrated test to verify current behavior**

Run the standard headless test command.

Expected: FAIL because `ChapterState.is_prototype_complete` is undefined. Any additional content ID, type, result field, ordering, or report-path failure is also a plan-contract defect and must not be weakened.

- [ ] **Step 3: Add the minimal prototype completion query**

Add this method to `scripts/core/chapter_state.gd`:

```gdscript
func is_prototype_complete() -> bool:
	return action_count == 6 and flags.has("report_submitted")
```

- [ ] **Step 4: Run the integrated test**

Run the standard headless test command.

Expected: `TESTS PASSED`.

- [ ] **Step 5: Commit integrated flow**

```powershell
git add scripts/core/chapter_state.gd tests/test_prototype_playthrough.gd
git commit -m "test: prove six-action prototype flow"
```

### Task 12: Add the Windows export smoke preset

**Files:**
- Create: `export_presets.cfg`

- [ ] **Step 1: Create the local Windows prototype preset**

Create `export_presets.cfg`:

```ini
[preset.0]
name="Windows Prototype"
platform="Windows Desktop"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="docs/*,tests/*"
export_path="build/windows/ProjectForgePrototype.exe"
script_export_mode=2

[preset.0.options]
binary_format/embed_pck=true
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
application/modify_resources=true
application/icon=""
application/console_wrapper_icon=""
```

- [ ] **Step 2: Run the export smoke test**

Run:

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
New-Item -ItemType Directory -Force build/windows | Out-Null
& $Godot --headless --path . --export-debug "Windows Prototype" build/windows/ProjectForgePrototype.exe
if (-not (Test-Path build/windows/ProjectForgePrototype.exe)) { throw "Windows prototype export was not created." }
```

Expected: export exit code `0` and `build/windows/ProjectForgePrototype.exe` exists. If export templates are unavailable, record the exact blocker; do not install them or claim an export pass.

- [ ] **Step 3: Keep build output untracked and commit only the preset**

Run:

```powershell
git status --short
git add export_presets.cfg
git commit -m "build: add Windows prototype export preset"
```

Expected: no file under `build/windows` is staged.

### Task 13: Run the timed authoring-cost experiment

**Files:**
- Create: `docs/prototype/content-authoring-trial.md`

- [ ] **Step 1: Create the authoring trial form**

Create `docs/prototype/content-authoring-trial.md`:

```markdown
# Ten-Minute Content Authoring Trial

## Constraint
Create a separate 10-minute Cargo incident variant using existing systems only: three duties, four clues, six meaningful actions, thresholds at actions 3 and 5, six board nodes, two report hypotheses, and one neutral conclusion. Do not add engine behavior, a room, an NPC, or an asset pipeline.

## Timing
- Author:
- Start timestamp:
- End timestamp:
- Active work hours:
- Interruptions excluded:
- Files changed:
- Validation command:
- Validation result:
- Playthrough duration:

## Defects discovered
| Defect | Minutes to fix | Required engine change? |
|---|---:|---|

## Gate
- PASS only when active work is `<=12` hours, schema validation passes, and the variant can be completed in 8–12 minutes.
- FAIL when active work exceeds 12 hours or requires new engine behavior.
```

- [ ] **Step 2: Perform the timed trial after authoring tools exist**

Use a temporary untracked `content/authoring_trial.json`, duplicate the finite schema, and author a distinct 10-minute incident. Track active work honestly in the form. Delete the temporary JSON after validation; the measured form is the artifact.

- [ ] **Step 3: Record the gate result without reinterpretation**

Write `PASS — N.N active hours` only if `N.N <= 12.0`; otherwise write `FAIL — N.N active hours`. Record engine changes as failure even when the total time is below 12 hours.

- [ ] **Step 4: Commit the authoring measurement**

```powershell
git add docs/prototype/content-authoring-trial.md
git commit -m "docs: record prototype authoring cost"
```

### Task 14: Prepare and run the fresh-participant playtest

**Files:**
- Create: `docs/prototype/playtest-protocol.md`
- Create: `docs/prototype/playtest-observation.csv`
- Create: `docs/prototype/playtest-survey.md`
- Create: `docs/prototype/revision-log.md`

- [ ] **Step 1: Create the no-explanation protocol**

Create `docs/prototype/playtest-protocol.md`:

```markdown
# Cargo Prototype Playtest Protocol

## Participants
Recruit exactly eight fresh participants per decision round. They must not have read the design, watched development, tested an earlier build, or received the solution.

## Setup
Provide the same Windows build, keyboard, headphones, 1280×720 window, blank observation row, and printed survey. Reset local save files before each session. Do not enable telemetry or a backend.

## Facilitator script
Say only: “Please play this short prototype as you normally would. Think aloud if comfortable. I cannot explain the controls, rules, or mystery. If the software stops working, tell me what you see.”

## Intervention rule
Do not explain meaningful-action time, controls, objective, clue meaning, board relations, or report choices. Record a facilitator intervention only for a reproducible software blocker. A participant who stops voluntarily remains valid data.

## Observe
Record first target noticed, all six confirmation decisions, whether free actions are mistaken for timed actions, action-3/action-5 reactions, clue reviews, board invalid attempts, repeated combination attempts, report evidence spoken or written, final interpretation, cue recognition, completion time, and interventions.

## Brute-force definition
Mark brute force when the participant makes six or more rapid board placement/relation attempts without reading the changed clue/slot text between attempts, or explicitly says they are trying combinations until Submit activates.

## Revision policy
Aggregate all eight sessions before changing the build. Make one targeted revision package tied to failed gates, then recruit eight new fresh participants. Run at most two revision loops. If all gates are not met after loop two, kill or pivot the core interaction.
```

- [ ] **Step 2: Create the local observation sheet**

Create `docs/prototype/playtest-observation.csv`:

```csv
round,participant_id,fresh_confirmed,completed,minutes,first_target,understood_action_time,noticed_precommit_signal,noticed_action3,noticed_action5,identified_terminal,identified_npc,identified_seal,identified_camera,distinguished_time_vs_clue_audio,free_movement_felt_timed,brute_force,evidence_1_cited,evidence_2_cited,evidence_backed_conclusion,stated_command_before_breach,pressure_rating_1_to_5,facilitator_intervention,software_blocker,notes
baseline,P01,,,,,,,,,,,,,,,,,,,,,,,,
baseline,P02,,,,,,,,,,,,,,,,,,,,,,,,
baseline,P03,,,,,,,,,,,,,,,,,,,,,,,,
baseline,P04,,,,,,,,,,,,,,,,,,,,,,,,
baseline,P05,,,,,,,,,,,,,,,,,,,,,,,,
baseline,P06,,,,,,,,,,,,,,,,,,,,,,,,
baseline,P07,,,,,,,,,,,,,,,,,,,,,,,,
baseline,P08,,,,,,,,,,,,,,,,,,,,,,,,
```

- [ ] **Step 3: Create the exact post-session survey**

Create `docs/prototype/playtest-survey.md`:

```markdown
# Cargo Prototype Survey

1. Which actions moved the shift forward? List examples.
2. Did walking, reading collected evidence, or arranging the board move the shift forward? Answer each separately.
3. Before confirming a time-advancing action, what told you it would advance time?
4. What happened to BIO-6, who caused it, and in what order?
5. Name the two strongest pieces of evidence for your report.
6. Why did the records point toward Mara?
7. What did Command appear to believe or protect? Did that make its choice understandable, acceptable, both, or neither?
8. Did Mara read as a human worker, a designed tool, a monster, or something else? Explain.
9. Which sound meant “time advanced”? Which sound meant “evidence acquired”?
10. Rate commitment pressure from 1 (none) to 5 (strong).
11. Did ordinary movement feel timed or punished? Yes/No; explain.
12. Which object was hardest to identify: terminal, Mara, seal C-17, or surveillance station?
13. Did any required information depend only on color or sound?
14. What would you change first?
```

- [ ] **Step 4: Create the bounded revision log**

Create `docs/prototype/revision-log.md`:

```markdown
# Prototype Revision Log

## Baseline
- Build commit:
- Eight-participant date range:
- Action-time gate:
- Evidence-backed conclusion gate:
- Brute-force gate:
- Authoring-cost gate:
- Sight gate:
- Sound gate:
- Feel gate:
- Mystery gate:
- Decision:

## Revision loop 1
- Failed gates addressed:
- Single causal hypothesis:
- Changes:
- Build commit:
- New eight-participant result:
- Decision:

## Revision loop 2
- Failed gates addressed:
- Single causal hypothesis:
- Changes:
- Build commit:
- New eight-participant result:
- Mandatory decision: continue only if every gate passes; otherwise kill/pivot core interaction.
```

- [ ] **Step 5: Run eight fresh sessions and calculate gates locally**

Fill the CSV after each session. Use PowerShell only to count completed rows and spot missing fields:

```powershell
$Rows = Import-Csv docs/prototype/playtest-observation.csv
if ($Rows.Count -ne 8) { throw "A decision round requires exactly eight participants." }
$Required = "fresh_confirmed","understood_action_time","brute_force","evidence_backed_conclusion","stated_command_before_breach","pressure_rating_1_to_5"
foreach ($Row in $Rows) {
  foreach ($Field in $Required) {
    if ([string]::IsNullOrWhiteSpace($Row.$Field)) { throw "Missing $Field for $($Row.participant_id)." }
  }
}
```

Compute and record all gates in `revision-log.md`; do not collect hidden analytics.

- [ ] **Step 6: Commit the playtest package and completed local records**

```powershell
git add docs/prototype/playtest-protocol.md docs/prototype/playtest-observation.csv docs/prototype/playtest-survey.md docs/prototype/revision-log.md
git commit -m "test: record Cargo prototype playtest"
```

### Task 15: Final verification and honest gate decision

**Files:**
- Create: `docs/prototype/requirement-checklist.md`
- Modify: files found defective by the checks below

- [ ] **Step 1: Create the requirement traceability checklist**

Create `docs/prototype/requirement-checklist.md`:

```markdown
# Prototype Requirement Checklist

- [ ] Godot 4.x, GDScript, true 2D top-down, local-only.
- [ ] One cargo room, one controllable worker, one NPC, one terminal, one static surveillance image.
- [ ] Exactly four clues, six meaningful actions, thresholds at actions 3 and 5, six board nodes.
- [ ] Three duties, two report hypotheses, one neutral prototype conclusion.
- [ ] Correct interpretation and plausible-wrong interpretation are both authored; report does not reveal correctness.
- [ ] Movement, reading, board arrangement, hints, pause, and settings do not advance time.
- [ ] Interaction result applies atomically; duplicate interaction cannot duplicate action count or clue.
- [ ] Stable checkpoint follows each meaningful action; backup and chapter-start fallback work.
- [ ] Original placeholder art tests dark industrial ark, neon signage, integrated greenery, crowd density, and mystery.
- [ ] Founder GPT-Image reference is neither shipped nor traced.
- [ ] Provenance exists for every art/audio artifact.
- [ ] Distinct ambience, action, clue, board-ready, and warning sounds exist with captions.
- [ ] Keyboard movement/interact/board path passes; 150% text has no critical clipping.
- [ ] No clue or state is communicated only by color or audio.
- [ ] Eight fresh participants receive no facilitator explanation.
- [ ] Action-time gate is at least 5/8.
- [ ] Evidence-backed conclusion gate is at least 5/8.
- [ ] Brute-force count is at most 2/8.
- [ ] Ten-minute content authoring is at most 12 work hours after tools exist.
- [ ] Sight, sound, feel, and mystery gates in this plan are recorded.
- [ ] At most two revision loops; a remaining failed gate produces kill/pivot.
- [ ] No combat, multiplayer, backend, full VO, ending production, five-chapter production, six-NPC cast, Steam integration, localization, analytics, or production content pipeline.
```

- [ ] **Step 2: Verify clean import from a clean Godot metadata state**

Run:

```powershell
if (Test-Path .godot) { Remove-Item -Recurse -Force .godot }
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --headless --path . --editor --quit
if ($LASTEXITCODE -ne 0) { throw "Clean Godot import failed." }
```

Expected: exit code `0`, no parser errors, no missing resources.

- [ ] **Step 3: Run all automated headless tests**

Run the standard headless test command.

Expected: output ends with `TESTS PASSED`, exit code `0`.

- [ ] **Step 4: Perform the keyboard-only critical-path playthrough**

Start:

```powershell
$Godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
& $Godot --path .
```

Using no mouse: finish briefing; move; inspect signage without advancing time; commit actions 1–5; open/review evidence; arrange all board slots and relations; see the unreviewed warning when applicable; submit one report as action 6; reach the neutral conclusion. Record pass/fail in the requirement checklist.

- [ ] **Step 5: Perform controlled corruption recovery**

After action 2, close the game, corrupt the current checkpoint, and relaunch:

```powershell
$Save = Join-Path $env:APPDATA "Godot\app_userdata\Project Forge Prototype\saves\checkpoint.json"
Set-Content -Path $Save -Value "{corrupt" -NoNewline
```

Expected: backup loads, a short recovery notice appears, and state matches the previous stable checkpoint. Then corrupt both current and backup and verify chapter-start recovery without a crash.

- [ ] **Step 6: Run the Windows build/export smoke test**

Run the Task 12 export command, launch `build/windows/ProjectForgePrototype.exe`, and verify the title screen/room appears offline.

Expected: export and launch succeed. If templates are absent, mark export `BLOCKED` with the exact reason; do not write `PASS`.

- [ ] **Step 7: Scan artifacts and provenance**

Run:

```powershell
$AssetFiles = Get-ChildItem assets/art,assets/audio -File | ForEach-Object { $_.FullName.Substring((Get-Location).Path.Length + 1).Replace('\','/') }
$Ledger = Import-Csv assets/provenance.csv
$Missing = $AssetFiles | Where-Object { $_ -notin $Ledger.path }
if ($Missing) { throw "Missing provenance rows: $($Missing -join ', ')" }
$Unapproved = $Ledger | Where-Object { $_.status -ne "approved" }
if ($Unapproved) { throw "Unapproved provenance rows: $(($Unapproved.path) -join ', ')" }
```

Expected: no missing or unapproved artifact rows.

- [ ] **Step 8: Scan scope and forbidden placeholders**

Run:

```powershell
$ForbiddenPaths = Get-ChildItem -Recurse -File | Where-Object { $_.FullName -match 'chapter_[2-5]|steam|telemetry|multiplayer|backend|localization|ending_resolver' }
if ($ForbiddenPaths) { throw "Out-of-scope files found: $($ForbiddenPaths.FullName -join ', ')" }
rg -n -i "TO[D]O|TB[D]|implement[ ]later|similar[ ]to[ ]above|placeholder[ ]copy|lorem[ ]ipsum" content scripts scenes docs/prototype
```

Expected: no out-of-scope paths and no unresolved placeholder markers. The word “prototype” is allowed; unreviewed art/audio ledger states are not.

- [ ] **Step 9: Check type, signature, ID, path, and command consistency**

Run:

```powershell
rg -n "apply_interaction|apply_committed_event|submit_report|save_stable|load_with_recovery" scripts tests
rg -n "seal_marks|manifest_override|camera_2314|command_access|alarm_state|lockdown_state" content scripts tests
rg -n "res://[A-Za-z0-9_./-]+" project.godot scenes scripts tests
```

Expected: every later call matches the interfaces declared in the responsibility map; every content ID matches `content/chapter_1.json`; every `res://` path exists. Fix mismatches in the owning task’s file and rerun all tests.

- [ ] **Step 10: Complete requirement coverage and gate arithmetic**

Check every line in `docs/prototype/requirement-checklist.md` against a build artifact, automated test, manual test record, or eight-participant data. Recalculate:

```text
action-time pass count >= 5
evidence-backed conclusion count >= 5
brute-force count <= 2
authoring active hours <= 12
target identification count >= 6 for all four targets
both escalations noticed count >= 5
audio distinction count >= 6
pressure rating 4–5 count >= 5
movement felt timed count <= 2
Command-before-breach interpretation count >= 5
```

Expected: mark the prototype successful only when every line and every gate passes. A clean run with one failed behavioral gate is a failed experiment.

- [ ] **Step 11: Fix verification defects inline and rerun the full verification set**

For each defect, change only the responsible file identified in the map, add or strengthen the smallest relevant automated test, rerun clean import, all headless tests, keyboard playthrough, recovery, export, provenance scan, consistency scans, and gate arithmetic.

Expected: no false success claim. Software checks may pass while the experiment decision remains `kill/pivot`.

- [ ] **Step 12: Commit final verification records**

```powershell
git add docs/prototype/requirement-checklist.md
git commit -m "test: verify Cargo prototype gates"
```

## Plan self-review record

- **Spec coverage:** Tasks 1–15 cover the exact one-room Chapter 1 cap, one worker/NPC/terminal/static image, four clues, six actions, thresholds 3/5, six-node board, report, neutral conclusion, checkpoint recovery, original mood artifacts, accessibility, authoring cost, fresh playtest, and hard stop rule. Full-game endings, replay, Chapters 2–5, six-NPC production, and release systems remain excluded.
- **Prototype narrative:** The timestamp (`23:14`) and Command key (`23:12 C0-ASH`) establish transfer before the `23:19` breach record. Mara’s `23:18` outer-cage entry supports a plausible wrong accusation while the authorization class and image support the canonical cover-up. Command’s survival argument is present without making its act acceptable.
- **Placeholder scan:** The implementation snippets contain concrete copy, IDs, values, dimensions, commands, expected failures, and expected passes. Binary art/audio steps use measurable artifact specifications because binary payloads cannot be represented in Markdown.
- **Type/signature consistency:** `InteractionResult`, `ChapterState.apply_interaction`, `EvidenceRegistry.apply_committed_event`, `CaseBoardState`, `ReportService.submit`, and `CheckpointService` use the same names and dictionary fields across tests and integration.
- **Godot bootstrap consistency:** `project.godot` uses `config_version=5`, official full `InputEventKey` object serialization, logical codes for navigation keys, physical codes for letter controls, and canonical `[display]` key paths. The test runner preloads its assertion script, and test suites use an untyped assertion parameter so the empty Task 1 run does not depend on editor-generated global-class cache state.
- **Path/command consistency:** All paths are repository-relative, all Godot resource paths begin `res://`, and all PowerShell commands run from the repository root with the same configurable Godot 4 preflight.
- **Success honesty:** The plan separates software verification from experimental success and requires every fixed quantitative gate plus sight/sound/feel/mystery gates. It permits at most two targeted revision loops before kill/pivot.
