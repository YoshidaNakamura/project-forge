extends RefCounted

## Player settings that outlive a run.
##
## Only volumes so far. They live in their own file rather than in the
## checkpoint on purpose: a player who wipes their record to start a new game
## should not also lose the fact that they turned the music down, and a corrupt
## checkpoint must never be able to take the audio settings with it.
##
## Every read is defensive. This file is on the player's disk - or, in the
## browser build, in IndexedDB, where it can come back truncated after a tab is
## killed mid-write - so a bad value must degrade to the default rather than
## reach AudioServer and deafen someone.

const DEFAULT_PATH := "user://settings.json"

## Bus name -> label shown in the pause menu, in display order. Master first
## because that is the one a player reaches for.
const BUSES := [
	{"bus": "Master", "label": "MASTER"},
	{"bus": "Ambience", "label": "AMBIENCE"},
	{"bus": "Music", "label": "MUSIC"},
	{"bus": "SFX", "label": "EFFECTS"},
]

const DEFAULT_VOLUME := 0.8
const STEP := 0.1
# Below this a bus is muted outright: linear_to_db(0) is -inf, which Godot
# accepts but which makes a "0%" bus indistinguishable from a broken one.
const SILENCE := 0.001

## Text sizes a player can pick (spec 17.3). Steps, not a slider:each size was
## checked against the panels, and an arbitrary 137% was not.
const TEXT_SCALES := [1.0, 1.25, 1.5]

var _path: String = DEFAULT_PATH
var _volumes: Dictionary = {}
var _text_scale := 1.0
## How the game meets the screen: a window, full screen filling it, or full
## screen in whole pixels (CRISP) - every art pixel the same number of screen
## pixels, bordered where the screen is not a multiple of 640x360. Filling a
## 1536x864 laptop screen scales by 2.4, and pixel art scaled by a fraction
## has columns of uneven width that crawl as the camera moves.
const DISPLAY_MODES := ["window", "fill", "crisp"]
var _display := "window"
## The full-screen style F11 returns to.
var _last_full := "fill"
var _steady_camera := false
## Sound captions - the alarms and the rooms written out on screen. On by
## default: a player who cannot hear the klaxon still needs to know it went.
var _captions := true


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	for entry in BUSES:
		_volumes[String(entry["bus"])] = DEFAULT_VOLUME


func text_scale() -> float:
	return _text_scale


func set_text_scale(value: float) -> void:
	# Snap to the nearest allowed step so a stored 1.3 cannot leak in.
	var best: float = TEXT_SCALES[0]
	for step in TEXT_SCALES:
		if absf(float(step) - value) < absf(best - value):
			best = float(step)
	_text_scale = best


func nudge_text_scale(direction: int) -> void:
	var index: int = TEXT_SCALES.find(_text_scale)
	if index < 0:
		index = 0
	index = clampi(index + direction, 0, TEXT_SCALES.size() - 1)
	_text_scale = float(TEXT_SCALES[index])


func fullscreen() -> bool:
	return _display != "window"


func display_mode() -> String:
	return _display


func set_display_mode(mode: String) -> void:
	if not DISPLAY_MODES.has(mode):
		return
	_display = mode
	if mode != "window":
		_last_full = mode
	apply_display()


## A steady camera, for players whom motion makes unwell: no establishing
## zoom, no push on a commit, no jolt at an alarm, no lead ahead of a walk.
func steady_camera() -> bool:
	return _steady_camera


func set_steady_camera(value: bool) -> void:
	_steady_camera = value


func captions() -> bool:
	return _captions


func set_captions(value: bool) -> void:
	_captions = value


## Full screen or a window. The desktop build applies it at boot; a browser
## only lets a page take the screen from inside a keypress or a click, so there
## it is applied when the player asks for it, never at load.
func set_fullscreen(value: bool) -> void:
	set_display_mode(_last_full if value else "window")


func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var whole := _display == "crisp" or (_display == "window" and near_whole_scale(tree.root.size))
		tree.root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if whole \
			else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


## In a window - on the web, the browser's canvas - whole-pixel scaling is
## the default whenever the canvas is within NEAR_WHOLE of a whole multiple
## of 640x360 (studio review, TECH-01): a 1350-wide canvas draws at 2x with a
## thin border rather than at 2.1x with uneven pixel columns. FILL is the
## player's explicit choice to fill a screen and keeps fractional scaling.
const NEAR_WHOLE := 0.15


static func near_whole_scale(size: Vector2i) -> bool:
	var scale := minf(size.x / 640.0, size.y / 360.0)
	var whole := roundf(scale)
	return whole >= 1.0 and absf(scale - whole) <= NEAR_WHOLE * whole


func volume(bus: String) -> float:
	return float(_volumes.get(bus, DEFAULT_VOLUME))


func set_volume(bus: String, value: float) -> void:
	_volumes[bus] = clampf(value, 0.0, 1.0)
	apply_bus(bus)


func nudge(bus: String, direction: int) -> void:
	set_volume(bus, snappedf(volume(bus) + STEP * signf(direction), STEP))


## Push every stored volume at the mixer. Safe to call before the buses exist -
## a headless test harness has no audio server worth the name.
func apply_all() -> void:
	for entry in BUSES:
		apply_bus(String(entry["bus"]))


func apply_bus(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var value := volume(bus)
	AudioServer.set_bus_mute(index, value <= SILENCE)
	if value > SILENCE:
		AudioServer.set_bus_volume_db(index, linear_to_db(value))


func load_settings() -> Dictionary:
	if not FileAccess.file_exists(_path):
		return {"ok": true, "existed": false}
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "could not open %s" % _path}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "settings file is not an object"}
	var stored: Variant = (parsed as Dictionary).get("volumes", {})
	if typeof(stored) != TYPE_DICTIONARY:
		return {"ok": false, "error": "volumes must be an object"}
	for entry in BUSES:
		var bus := String(entry["bus"])
		if not (stored as Dictionary).has(bus):
			continue
		var value: Variant = (stored as Dictionary)[bus]
		# A string, a null or a NaN here would otherwise become a bus volume.
		if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
			continue
		if not is_finite(float(value)):
			continue
		_volumes[bus] = clampf(float(value), 0.0, 1.0)
	var scale: Variant = (parsed as Dictionary).get("text_scale", 1.0)
	if (typeof(scale) == TYPE_FLOAT or typeof(scale) == TYPE_INT) and is_finite(float(scale)):
		set_text_scale(float(scale))
	var display: Variant = (parsed as Dictionary).get("display", null)
	if typeof(display) == TYPE_STRING and DISPLAY_MODES.has(display):
		_display = display
	else:
		# Settings written before the display modes: a bool for full screen.
		var full: Variant = (parsed as Dictionary).get("fullscreen", false)
		if typeof(full) == TYPE_BOOL:
			_display = "fill" if full else "window"
	if _display != "window":
		_last_full = _display
	var steady: Variant = (parsed as Dictionary).get("steady_camera", false)
	if typeof(steady) == TYPE_BOOL:
		_steady_camera = steady
	var captioned: Variant = (parsed as Dictionary).get("captions", true)
	if typeof(captioned) == TYPE_BOOL:
		_captions = captioned
	return {"ok": true, "existed": true}


func save_settings() -> Dictionary:
	var payload := {
		"volumes": _volumes, "text_scale": _text_scale,
		"display": _display, "fullscreen": fullscreen(), "steady_camera": _steady_camera,
		"captions": _captions,
	}
	var tmp := _path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "could not write %s" % tmp}
	file.store_string(JSON.stringify(payload))
	file.close()
	# Same discipline as the checkpoint: write beside, then move over, so a kill
	# between the two leaves the old settings intact rather than a half file.
	var error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(_path)
	)
	if error != OK:
		return {"ok": false, "error": "could not replace settings: %d" % error}
	return {"ok": true}


func clear() -> void:
	for path in [_path, _path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
