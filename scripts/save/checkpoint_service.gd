class_name CheckpointService
extends RefCounted

const SCHEMA_VERSION := 1
const CHAPTER_ID := "cargo_seal_breach"
const DEFAULT_ROOT := "user://saves"

var _root: String = DEFAULT_ROOT


func _init(root: String = DEFAULT_ROOT) -> void:
	_root = root.trim_suffix("/")
	var absolute := ProjectSettings.globalize_path(_root)
	DirAccess.make_dir_recursive_absolute(absolute)


func save_chapter_start(snapshot: Dictionary) -> Dictionary:
	var validation: Dictionary = validate(snapshot)
	if not validation.get("ok", false):
		return validation
	return _write_atomic(_path_chapter_start(), snapshot)


func save_stable(snapshot: Dictionary) -> Dictionary:
	var validation: Dictionary = validate(snapshot)
	if not validation.get("ok", false):
		return validation

	var current := _path_current()
	if FileAccess.file_exists(current):
		var existing := FileAccess.get_file_as_string(current)
		var backup_write: Dictionary = _write_text_atomic(_path_backup(), existing)
		if not backup_write.get("ok", false):
			return backup_write

	return _write_atomic(current, snapshot)


func load_with_recovery() -> Dictionary:
	var candidates: Array = [
		["current", _path_current()],
		["backup", _path_backup()],
		["chapter_start", _path_chapter_start()],
	]
	for candidate in candidates:
		var source: String = candidate[0]
		var path: String = candidate[1]
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var snapshot: Dictionary = parsed
		var validation: Dictionary = validate(snapshot)
		if validation.get("ok", false):
			return {"ok": true, "source": source, "snapshot": snapshot}
	return {"ok": false, "source": "none", "error": "no recoverable checkpoint"}


func validate(snapshot: Dictionary) -> Dictionary:
	for key in ["schema_version", "chapter_id", "chapter", "evidence", "board", "report"]:
		if not snapshot.has(key):
			return {"ok": false, "error": "missing key: %s" % key}

	if snapshot["schema_version"] != SCHEMA_VERSION:
		return {"ok": false, "error": "bad schema_version"}
	if snapshot["chapter_id"] != CHAPTER_ID:
		return {"ok": false, "error": "bad chapter_id"}

	if typeof(snapshot["chapter"]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "chapter must be Dictionary"}
	if typeof(snapshot["evidence"]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "evidence must be Dictionary"}
	if typeof(snapshot["board"]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "board must be Dictionary"}
	if typeof(snapshot["report"]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "report must be Dictionary"}

	var chapter: Dictionary = snapshot["chapter"]
	for key in [
		"action_count",
		"flags",
		"completed_duties",
		"applied_interactions",
		"triggered_thresholds",
	]:
		if not chapter.has(key):
			return {"ok": false, "error": "chapter missing key: %s" % key}

	var action_count: int
	match typeof(chapter["action_count"]):
		TYPE_INT:
			action_count = chapter["action_count"]
		TYPE_FLOAT:
			var float_action: float = chapter["action_count"]
			if not is_finite(float_action) or float_action != floor(float_action):
				return {"ok": false, "error": "action_count must be integer-valued"}
			action_count = int(float_action)
		_:
			return {"ok": false, "error": "action_count type invalid"}

	if action_count < 0 or action_count > 6:
		return {"ok": false, "error": "action_count out of range"}

	if typeof(chapter["flags"]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "flags must be Dictionary"}
	if typeof(chapter["completed_duties"]) != TYPE_ARRAY:
		return {"ok": false, "error": "completed_duties must be Array"}
	if typeof(chapter["applied_interactions"]) != TYPE_ARRAY:
		return {"ok": false, "error": "applied_interactions must be Array"}
	if typeof(chapter["triggered_thresholds"]) != TYPE_ARRAY:
		return {"ok": false, "error": "triggered_thresholds must be Array"}

	var expected: Array = _expected_thresholds(action_count)
	if chapter["triggered_thresholds"] != expected:
		return {"ok": false, "error": "triggered_thresholds mismatch"}

	var evidence: Dictionary = snapshot["evidence"]
	if not evidence.has("records") or typeof(evidence["records"]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "evidence.records must be Dictionary"}

	var board: Dictionary = snapshot["board"]
	if not board.has("placements") or typeof(board["placements"]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "board.placements must be Dictionary"}
	if not board.has("relations") or typeof(board["relations"]) != TYPE_ARRAY:
		return {"ok": false, "error": "board.relations must be Array"}

	var report: Dictionary = snapshot["report"]
	if (
		not report.has("submitted_hypothesis")
		or typeof(report["submitted_hypothesis"]) != TYPE_STRING
	):
		return {"ok": false, "error": "report.submitted_hypothesis must be String"}

	return {"ok": true}


func clear_test_files() -> void:
	for path in [
		_path_current(),
		_path_backup(),
		_path_chapter_start(),
		_path_tmp(_path_current()),
		_path_tmp(_path_backup()),
		_path_tmp(_path_chapter_start()),
	]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _expected_thresholds(action_count: int) -> Array:
	if action_count >= 5:
		return ["alarm_state", "lockdown_state"]
	if action_count >= 3:
		return ["alarm_state"]
	return []


func _path_current() -> String:
	return "%s/checkpoint.json" % _root


func _path_backup() -> String:
	return "%s/checkpoint.backup.json" % _root


func _path_chapter_start() -> String:
	return "%s/chapter_start.json" % _root


func _path_tmp(path: String) -> String:
	return "%s.tmp" % path


func _write_atomic(path: String, snapshot: Dictionary) -> Dictionary:
	return _write_text_atomic(path, JSON.stringify(snapshot))


func _write_text_atomic(path: String, text: String) -> Dictionary:
	var tmp := _path_tmp(path)
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "failed to open tmp: %s" % tmp}
	file.store_string(text)
	file.close()

	var absolute_dest := ProjectSettings.globalize_path(path)
	var absolute_tmp := ProjectSettings.globalize_path(tmp)
	if FileAccess.file_exists(path):
		var remove_err := DirAccess.remove_absolute(absolute_dest)
		if remove_err != OK:
			return {"ok": false, "error": "failed to remove destination"}
	var rename_err := DirAccess.rename_absolute(absolute_tmp, absolute_dest)
	if rename_err != OK:
		return {"ok": false, "error": "failed to rename tmp"}
	return {"ok": true}
