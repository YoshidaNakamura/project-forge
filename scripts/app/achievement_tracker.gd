extends RefCounted

## Records store achievements on this machine and hands them to a backend a
## later store SDK can replace. Without the epic_achievements export feature
## the itch and CrazyGames builds must not notice it: no file, no write.

const FEATURE := "epic_achievements"
const DEFAULT_PATH := "user://achievements.json"
const LIST_PATH := "res://data/achievements.json"
const SCHEMA_VERSION := 1
## Test seam, like SettingsService.portal_forced: -1 asks OS.has_feature(FEATURE); 0 off; 1 on.
static var forced: int = -1

var _path: String = ""
var _list_path: String = ""
var _backend: Object = null
var _loaded: bool = false
var _entries: Array[Dictionary] = []
var _unlocked: Dictionary = {}
var _pending: Array[String] = []
var _id_re: RegEx = null


## Nothing is accepted until a real store backend is set. Reporting success
## here would drop the id from pending and the store would never hear of it.
class _DefaultBackend extends RefCounted:
	func unlock(_id: String) -> bool:
		return false


## The itch and portal exports do not carry the feature, so they record nothing.
static func enabled() -> bool:
	if forced == 0 or forced == 1:
		return forced == 1
	return OS.has_feature(FEATURE)


func _init(path: String = DEFAULT_PATH, list_path: String = LIST_PATH) -> void:
	_path = path
	_list_path = list_path
	_backend = _DefaultBackend.new()


func file_path() -> String:
	return _path


func set_backend(backend: Object) -> void:
	if backend == null:
		_backend = _DefaultBackend.new()
	else:
		_backend = backend


func boot(progress: Object) -> void:
	if not enabled():
		return
	_ensure_loaded()
	flush_pending()
	if progress == null:
		return
	if not progress.has_method("furthest_milestone") or not progress.has_method("endings_seen"):
		return
	var milestone: int = int(progress.furthest_milestone())
	var seen: Array[String] = []
	var raw_seen: Variant = progress.endings_seen()
	if typeof(raw_seen) == TYPE_ARRAY:
		seen = _non_empty_strings(raw_seen as Array)
	## An ending on record is a finished run, whatever the stored milestone says.
	if not seen.is_empty() and milestone < 7:
		milestone = 7
	var seen_for_note: Array = []
	for ending_name: String in seen:
		seen_for_note.append(ending_name)
	note_milestone(milestone)
	note_ending("", seen_for_note)


func note_milestone(value: int) -> void:
	if not enabled():
		return
	if value < 0 or value > 7:
		return
	_ensure_loaded()
	_unlock_ids(_ids_for_milestone(value))


func note_commit(event: Dictionary) -> void:
	if not enabled():
		return
	## The dictionary and its flag list belong to the caller.
	var copied: Dictionary = _copy_dictionary(event)
	var error_value: Variant = copied.get("error", "")
	if typeof(error_value) == TYPE_STRING and not String(error_value).is_empty():
		return
	var flags_value: Variant = copied.get("set_flags", null)
	if typeof(flags_value) != TYPE_ARRAY:
		return
	var flags: Array = _copy_array(flags_value as Array)
	if not flags.has("side_channel_spent"):
		return
	_ensure_loaded()
	_unlock_ids(_ids_of_kind("side_scene"))


func note_ending(ending_id: String, endings_seen: Array) -> void:
	if not enabled():
		return
	var seen: Array[String] = _non_empty_strings(endings_seen)
	if not ending_id.is_empty():
		seen.append(ending_id)
	if seen.is_empty():
		return
	_ensure_loaded()
	_unlock_ids(_ids_for_endings(seen))


func note_replay(chapter_index: int) -> void:
	if not enabled():
		return
	if chapter_index < 0:
		return
	_ensure_loaded()
	_unlock_ids(_ids_of_kind("replay"))


func flush_pending() -> void:
	if not enabled():
		return
	_ensure_loaded()
	var queued: Array[String] = []
	for id: String in _pending:
		queued.append(id)
	var changed: bool = false
	for id: String in queued:
		if not _offer(id):
			continue
		_pending.erase(id)
		changed = true
	if changed:
		_write_file()


func unlocked() -> Dictionary:
	if not enabled():
		return {}
	_ensure_loaded()
	return _unlocked.duplicate()


func pending() -> Array:
	if not enabled():
		return []
	_ensure_loaded()
	var copy: Array = []
	for id: String in _pending:
		copy.append(id)
	return copy


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_list()
	_load_save()


func _load_list() -> void:
	_entries = []
	var read: Dictionary = _read_text(_list_path)
	if read.get("ok", false) != true:
		return
	var json := JSON.new()
	var parse_err: Error = json.parse(String(read.get("text", "")))
	if parse_err != OK or typeof(json.data) != TYPE_DICTIONARY:
		return
	var raw_items: Variant = (json.data as Dictionary).get("achievements", null)
	if typeof(raw_items) != TYPE_ARRAY:
		return
	var seen_ids: Dictionary = {}
	var items: Array = raw_items
	for item: Variant in items:
		var kept: Dictionary = _entry_from(item, seen_ids)
		if kept.is_empty():
			continue
		_entries.append(kept)


func _entry_from(item: Variant, seen_ids: Dictionary) -> Dictionary:
	if typeof(item) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = item
	var id_value: Variant = data.get("id", null)
	if typeof(id_value) != TYPE_STRING:
		return {}
	var id: String = id_value
	if not _id_ok(id) or seen_ids.has(id):
		return {}
	## The first row owns the id even when its condition cannot be used.
	seen_ids[id] = true
	var fields: Dictionary = _condition_fields(data.get("condition", null))
	if fields.is_empty():
		return {}
	fields["id"] = id
	return fields


func _condition_fields(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var condition: Dictionary = value
	var kind_value: Variant = condition.get("kind", null)
	if typeof(kind_value) != TYPE_STRING:
		return {}
	var kind: String = kind_value
	if kind == "milestone":
		var milestone: int = _milestone_number(condition.get("milestone", null))
		if milestone < 0:
			return {}
		return {"kind": kind, "milestone": milestone}
	if kind == "side_scene" or kind == "replay":
		return {"kind": kind}
	if kind == "ending":
		var ending_value: Variant = condition.get("ending", null)
		if typeof(ending_value) != TYPE_STRING or String(ending_value).is_empty():
			return {}
		return {"kind": kind, "ending": String(ending_value)}
	if kind == "all_endings":
		var names: Array[String] = _ending_names(condition.get("endings", null))
		if names.is_empty():
			return {}
		return {"kind": kind, "endings": names}
	return {}


func _ending_names(value: Variant) -> Array[String]:
	var names: Array[String] = []
	if typeof(value) != TYPE_ARRAY:
		return names
	var raw: Array = value
	if raw.is_empty():
		return names
	for ending_name: Variant in raw:
		if typeof(ending_name) != TYPE_STRING or String(ending_name).is_empty():
			var none: Array[String] = []
			return none
		names.append(String(ending_name))
	return names


func _milestone_number(value: Variant) -> int:
	if not _whole_number(value):
		return -1
	var number: int = int(value)
	if number < 0 or number > 7:
		return -1
	return number


## JSON numbers arrive as floats. A fraction is not a count or a timestamp.
func _whole_number(value: Variant) -> bool:
	var kind: int = typeof(value)
	if kind == TYPE_INT:
		return true
	if kind != TYPE_FLOAT:
		return false
	return float(value) == float(int(value))


func _id_ok(id: String) -> bool:
	if _id_re == null:
		_id_re = RegEx.create_from_string("^[a-z0-9_]+$")
	if _id_re == null:
		return false
	var found: RegExMatch = _id_re.search(id)
	return found != null and found.get_string() == id


func _load_save() -> void:
	_unlocked = {}
	_pending = []
	var read: Dictionary = _read_text(_path)
	if read.get("ok", false) != true:
		return
	var json := JSON.new()
	var parse_err: Error = json.parse(String(read.get("text", "")))
	if parse_err != OK or typeof(json.data) != TYPE_DICTIONARY:
		return
	var data: Dictionary = json.data
	## A truncated or foreign file is no record, and it must not raise.
	var schema: Variant = data.get("schema_version", null)
	if not _whole_number(schema):
		return
	if int(schema) != SCHEMA_VERSION:
		return
	var unlocked_value: Variant = data.get("unlocked", null)
	if typeof(unlocked_value) != TYPE_DICTIONARY:
		return
	var unlocked_raw: Dictionary = unlocked_value
	var known: Dictionary = {}
	for entry: Dictionary in _entries:
		known[String(entry["id"])] = true
	for key: Variant in unlocked_raw.keys():
		if typeof(key) != TYPE_STRING:
			continue
		var id: String = key
		if not known.has(id):
			continue
		var stamp: int = _stamp(unlocked_raw[key])
		if stamp < 0:
			continue
		_unlocked[id] = stamp
	_take_pending(data.get("pending", null))


func _stamp(value: Variant) -> int:
	if not _whole_number(value):
		return -1
	var number: int = int(value)
	if number < 0:
		return -1
	return number


func _take_pending(value: Variant) -> void:
	if typeof(value) != TYPE_ARRAY:
		for key: Variant in _unlocked.keys():
			_pending.append(String(key))
		return
	var seen_pending: Dictionary = {}
	var raw: Array = value
	for item: Variant in raw:
		if typeof(item) != TYPE_STRING:
			continue
		var id: String = item
		if not _unlocked.has(id) or seen_pending.has(id):
			continue
		seen_pending[id] = true
		_pending.append(id)


func _read_text(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false}
	var text: String = file.get_as_text()
	var read_err: Error = file.get_error()
	file.close()
	if read_err != OK:
		return {"ok": false}
	return {"ok": true, "text": text}


## Milestone 4 is the first filed shift, so it proves every earlier milestone.
## Opening the case board does not prove a commit.
func _milestone_proven(milestone: int, value: int) -> bool:
	if value < 0 or value > 7 or milestone < 0 or milestone > 7:
		return false
	if milestone == value:
		return true
	return value >= 4 and milestone <= value


func _ids_for_milestone(value: int) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in _entries:
		if String(entry.get("kind", "")) != "milestone":
			continue
		if _milestone_proven(int(entry.get("milestone", -1)), value):
			ids.append(String(entry["id"]))
	return ids


func _ids_of_kind(kind: String) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in _entries:
		if String(entry.get("kind", "")) == kind:
			ids.append(String(entry["id"]))
	return ids


func _ids_for_endings(seen: Array[String]) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in _entries:
		var kind: String = String(entry.get("kind", ""))
		if kind == "ending":
			var ending_name: String = String(entry.get("ending", ""))
			if not ending_name.is_empty() and seen.has(ending_name):
				ids.append(String(entry["id"]))
		elif kind == "all_endings" and _seen_has_all(seen, entry.get("endings", [])):
			ids.append(String(entry["id"]))
	return ids


func _seen_has_all(seen: Array[String], required_value: Variant) -> bool:
	if typeof(required_value) != TYPE_ARRAY:
		return false
	var required: Array = required_value
	if required.is_empty():
		return false
	for ending_name: Variant in required:
		if typeof(ending_name) != TYPE_STRING:
			return false
		var text: String = ending_name
		if text.is_empty() or not seen.has(text):
			return false
	return true


## The id is stored, unlocked and still pending, before the store is told, so a
## crash cannot leave the store ahead of the file.
func _unlock_ids(ids: Array[String]) -> void:
	var fresh: Array[String] = []
	for id: String in ids:
		if _unlocked.has(id):
			continue
		_unlocked[id] = int(Time.get_unix_time_from_system())
		_pending.append(id)
		fresh.append(id)
	if fresh.is_empty():
		return
	if not _write_file():
		return
	var changed: bool = false
	for id: String in fresh:
		if not _offer(id):
			continue
		_pending.erase(id)
		changed = true
	if changed:
		_write_file()


func _offer(id: String) -> bool:
	if _backend == null or not _backend.has_method("unlock"):
		return false
	var answer: Variant = _backend.call("unlock", id)
	if typeof(answer) != TYPE_BOOL:
		return false
	return answer == true


## Replace the record in one rename so a crash mid-write cannot leave a truncated file.
func _write_file() -> bool:
	if _entries.is_empty():
		return false
	var unlocked_out: Dictionary = {}
	for key: Variant in _unlocked.keys():
		unlocked_out[String(key)] = int(_unlocked[key])
	var pending_out: Array = []
	for id: String in _pending:
		pending_out.append(id)
	var payload: Dictionary = {}
	payload["schema_version"] = SCHEMA_VERSION
	payload["unlocked"] = unlocked_out
	payload["pending"] = pending_out
	var tmp: String = _path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_warning("achievements: the record could not be saved (%s)" % tmp)
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	var write_err: Error = file.get_error()
	if write_err != OK:
		file.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		push_warning("achievements: the record could not be saved (%s)" % tmp)
		return false
	file.close()
	var rename_err: Error = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(_path)
	)
	if rename_err != OK:
		push_warning("achievements: the record could not be saved (%s)" % _path)
		return false
	return true


func _non_empty_strings(values: Array) -> Array[String]:
	var copied: Array = _copy_array(values)
	var seen: Array[String] = []
	for entry: Variant in copied:
		if typeof(entry) != TYPE_STRING:
			continue
		var text: String = entry
		if text.is_empty():
			continue
		seen.append(text)
	return seen


func _copy_array(values: Array) -> Array:
	var copied: Array = []
	for entry: Variant in values:
		copied.append(entry)
	return copied


func _copy_dictionary(values: Dictionary) -> Dictionary:
	var copied: Dictionary = {}
	for key: Variant in values:
		copied[key] = values[key]
	return copied
