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

var _path: String = DEFAULT_PATH
var _volumes: Dictionary = {}


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	for entry in BUSES:
		_volumes[String(entry["bus"])] = DEFAULT_VOLUME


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
	return {"ok": true, "existed": true}


func save_settings() -> Dictionary:
	var payload := {"volumes": _volumes}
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
