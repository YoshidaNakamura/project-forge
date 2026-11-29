class_name CheckpointService
extends RefCounted

const SCHEMA_VERSION := 1
const CHAPTER_ID := "cargo_seal_breach"
const DEFAULT_ROOT := "user://saves"
const DEFAULT_ACTION_BUDGET := 6
const DEFAULT_THRESHOLDS := [
	{"id": "alarm_state", "at_action": 3},
	{"id": "lockdown_state", "at_action": 5},
]

var _root: String = DEFAULT_ROOT
var _mirror: RefCounted = null
# Chapter shape. Defaults reproduce Chapter 1 so an unconfigured service keeps
# working; Main calls configure_chapter() with whatever chapter it just loaded.
var _chapter_id: String = CHAPTER_ID
var _action_budget: int = DEFAULT_ACTION_BUDGET
var _thresholds: Array = DEFAULT_THRESHOLDS.duplicate(true)


func _init(root: String = DEFAULT_ROOT) -> void:
	_root = root.trim_suffix("/")
	var absolute := ProjectSettings.globalize_path(_root)
	DirAccess.make_dir_recursive_absolute(absolute)


func set_mirror(mirror: RefCounted) -> void:
	_mirror = mirror


func configure_chapter(chapter_id: String, action_budget: int, thresholds: Array) -> void:
	if chapter_id.is_empty() or action_budget < 1:
		return
	_chapter_id = chapter_id
	_action_budget = action_budget
	var next: Array = []
	for threshold in thresholds:
		if typeof(threshold) != TYPE_DICTIONARY:
			continue
		var id := String(threshold.get("id", ""))
		if id.is_empty():
			continue
		next.append({"id": id, "at_action": int(threshold.get("at_action", 0))})
	next.sort_custom(func(a, b): return a["at_action"] < b["at_action"])
	_thresholds = next


func save_chapter_start(snapshot: Dictionary) -> Dictionary:
	var validation: Dictionary = validate(snapshot)
	if not validation.get("ok", false):
		return validation
	var text: String = JSON.stringify(snapshot)
	var written: Dictionary = _write_text_atomic(_path_chapter_start(), text)
	if written.get("ok", false):
		_mirror_write("chapter_start", text)
	return written


func save_stable(snapshot: Dictionary) -> Dictionary:
	var validation: Dictionary = validate(snapshot)
	if not validation.get("ok", false):
		return validation

	var new_text: String = JSON.stringify(snapshot)
	var current := _path_current()
	var current_is_save := false
	var current_text: String = ""
	# Only a current file that reads and parses as a Dictionary is a save worth
	# backing up: an emptied, cut-short or garbled one is simply replaced, and
	# never copied over a good backup (QA 21/10; oss backlog 16). Not validate():
	# at a shift change the current still holds the previous chapter's save.
	# Two earlier stable writes are kept (backup, backup2); saving the same
	# text again rotates nothing, so the history is not pushed out.
	if FileAccess.file_exists(current):
		var existing: Dictionary = _read_text(current)
		if existing.get("ok", false):
			var parsed: Variant = JSON.parse_string(existing["text"])
			if typeof(parsed) == TYPE_DICTIONARY:
				current_is_save = true
				current_text = existing["text"]

	if current_is_save and current_text != new_text:
		var backup := _path_backup()
		if FileAccess.file_exists(backup):
			var backup_read: Dictionary = _read_text(backup)
			if backup_read.get("ok", false):
				var backup_parsed: Variant = JSON.parse_string(backup_read["text"])
				if typeof(backup_parsed) == TYPE_DICTIONARY:
					if String(backup_read["text"]) != current_text:
						var backup2_write: Dictionary = _write_text_atomic(
							_path_backup2(), backup_read["text"]
						)
						if not backup2_write.get("ok", false):
							return backup2_write
		var backup_write: Dictionary = _write_text_atomic(_path_backup(), current_text)
		if not backup_write.get("ok", false):
			return backup_write

	var written: Dictionary = _write_text_atomic(current, new_text)
	if written.get("ok", false):
		_mirror_write("checkpoint", new_text)
	return written


func peek_chapter_id() -> Dictionary:
	# Reads only the chapter id from whichever save file is readable, without
	# validating the rest - used before a chapter is configured, to decide which
	# chapter to configure for.
	if _mirror != null:
		var mirror_text: String = String(_mirror.call("read", "checkpoint"))
		if not mirror_text.is_empty():
			var mirror_parsed: Variant = JSON.parse_string(mirror_text)
			if typeof(mirror_parsed) == TYPE_DICTIONARY:
				var mirror_id := String((mirror_parsed as Dictionary).get("chapter_id", ""))
				if not mirror_id.is_empty():
					return {"chapter_id": mirror_id}
	for path in [_path_current(), _path_backup(), _path_backup2(), _path_chapter_start()]:
		if not FileAccess.file_exists(path):
			continue
		var read_result: Dictionary = _read_text(path)
		if not read_result.get("ok", false):
			continue
		var parsed: Variant = JSON.parse_string(read_result["text"])
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var id := String((parsed as Dictionary).get("chapter_id", ""))
		if not id.is_empty():
			return {"chapter_id": id}
	return {}


func load_with_recovery() -> Dictionary:
	if _mirror != null:
		var mirror_text: String = String(_mirror.call("read", "checkpoint"))
		if not mirror_text.is_empty():
			var mirror_parsed: Variant = JSON.parse_string(mirror_text)
			if typeof(mirror_parsed) == TYPE_DICTIONARY:
				var mirror_snapshot: Dictionary = mirror_parsed
				if validate(mirror_snapshot).get("ok", false):
					var use_files := false
					var current := _path_current()
					if FileAccess.file_exists(current):
						var current_read: Dictionary = _read_text(current)
						if current_read.get("ok", false) and current_read["text"] == mirror_text:
							use_files = true
					if not use_files:
						return {
							"ok": true,
							"source": "mirror",
							"snapshot": mirror_snapshot,
							"damaged": [],
						}

	var candidates: Array = [
		["current", _path_current()],
		["backup", _path_backup()],
		["backup2", _path_backup2()],
		["chapter_start", _path_chapter_start()],
	]
	# Candidates that existed on disk but could not be used. A candidate that was
	# never written is absent, not damaged - the caller must be able to tell the
	# difference so a first-ever launch does not report a corrupt save.
	var damaged: Array[String] = []
	for candidate in candidates:
		var source: String = candidate[0]
		var path: String = candidate[1]
		if not FileAccess.file_exists(path):
			continue
		var read_result: Dictionary = _read_text(path)
		if not read_result.get("ok", false):
			damaged.append(source)
			continue
		var parsed: Variant = JSON.parse_string(read_result["text"])
		if typeof(parsed) != TYPE_DICTIONARY:
			damaged.append(source)
			continue
		var snapshot: Dictionary = parsed
		var validation: Dictionary = validate(snapshot)
		if validation.get("ok", false):
			return {"ok": true, "source": source, "snapshot": snapshot, "damaged": damaged}
		damaged.append(source)
	return {"ok": false, "source": "none", "damaged": damaged, "error": "no recoverable checkpoint"}


## The chapter-start checkpoint alone: where a save that validates but will
## not restore falls back to (Main, R4-21).
func load_chapter_start() -> Dictionary:
	if _mirror != null:
		var mirror_text: String = String(_mirror.call("read", "chapter_start"))
		if not mirror_text.is_empty():
			var mirror_parsed: Variant = JSON.parse_string(mirror_text)
			if typeof(mirror_parsed) == TYPE_DICTIONARY:
				var mirror_snapshot: Dictionary = mirror_parsed
				if validate(mirror_snapshot).get("ok", false):
					return {"ok": true, "snapshot": mirror_snapshot}

	var path := _path_chapter_start()
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "no chapter_start checkpoint"}
	var read_result: Dictionary = _read_text(path)
	if not read_result.get("ok", false):
		return read_result
	var parsed: Variant = JSON.parse_string(read_result["text"])
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "chapter_start is not a Dictionary"}
	var validation: Dictionary = validate(parsed)
	if not validation.get("ok", false):
		return validation
	return {"ok": true, "snapshot": parsed}


func validate(snapshot: Dictionary) -> Dictionary:
	for key in ["schema_version", "chapter_id", "chapter", "evidence", "board", "report"]:
		if not snapshot.has(key):
			return {"ok": false, "error": "missing key: %s" % key}

	if snapshot["schema_version"] != SCHEMA_VERSION:
		return {"ok": false, "error": "bad schema_version"}
	if snapshot["chapter_id"] != _chapter_id:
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

	if action_count < 0 or action_count > _action_budget:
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

	# Pillar conclusions accumulate across chapters. Optional so saves written
	# before the field existed still load.
	if snapshot.has("pillars"):
		if typeof(snapshot["pillars"]) != TYPE_ARRAY:
			return {"ok": false, "error": "pillars must be Array"}
		for pillar in snapshot["pillars"]:
			if typeof(pillar) != TYPE_DICTIONARY:
				return {"ok": false, "error": "pillars entries must be Dictionary"}
			for field in ["chapter_id", "hypothesis"]:
				if typeof(pillar.get(field)) != TYPE_STRING:
					return {"ok": false, "error": "pillars.%s must be String" % field}

	return {"ok": true}


func clear_saves() -> void:
	if _mirror != null:
		_mirror.call("clear", "checkpoint")
		_mirror.call("clear", "chapter_start")
	for path in [
		_path_current(),
		_path_backup(),
		_path_backup2(),
		_path_chapter_start(),
		_path_tmp(_path_current()),
		_path_tmp(_path_backup()),
		_path_tmp(_path_backup2()),
		_path_tmp(_path_chapter_start()),
	]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _mirror_write(slot: String, text: String) -> void:
	if _mirror == null:
		return
	if not bool(_mirror.call("write", slot, text)):
		_mirror.call("clear", slot)


func _expected_thresholds(action_count: int) -> Array:
	var reached: Array = []
	for threshold in _thresholds:
		if action_count >= int(threshold["at_action"]):
			reached.append(String(threshold["id"]))
	return reached


func _path_current() -> String:
	return "%s/checkpoint.json" % _root


func _path_backup() -> String:
	return "%s/checkpoint.backup.json" % _root


func _path_backup2() -> String:
	return "%s/checkpoint.backup2.json" % _root


func _path_chapter_start() -> String:
	return "%s/chapter_start.json" % _root


func _path_tmp(path: String) -> String:
	return "%s.tmp" % path


func _read_text(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": ERR_FILE_CANT_READ}
	var text := file.get_as_text()
	var read_err := file.get_error()
	file.close()
	if read_err != OK:
		return {"ok": false, "error": ERR_FILE_CANT_READ}
	if text.is_empty():
		return {"ok": false, "error": ERR_FILE_CORRUPT}
	return {"ok": true, "text": text}


func _write_atomic(path: String, snapshot: Dictionary) -> Dictionary:
	return _write_text_atomic(path, JSON.stringify(snapshot))


func _write_text_atomic(path: String, text: String) -> Dictionary:
	var tmp := _path_tmp(path)
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": ERR_FILE_CANT_WRITE}
	file.store_string(text)
	file.flush()
	var write_err := file.get_error()
	if write_err != OK:
		# Flush/write errors are hard to mock without FS hooks; keep this path explicit.
		file.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return {"ok": false, "error": write_err}
	file.close()

	# Windows Godot rename_absolute replaces an existing destination; do not pre-delete.
	var rename_err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(path)
	)
	if rename_err != OK:
		# Leave tmp in place for inspection/retry; do not remove destination.
		return {"ok": false, "error": rename_err}
	return {"ok": true}
