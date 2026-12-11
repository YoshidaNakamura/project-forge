extends RefCounted

## Maps a game achievement id to its eos_id and asks an SDK adapter to unlock
## it. Anything uncertain returns false and does not call unlock, so the
## tracker keeps the id pending. The adapter is three methods: is_logged_in,
## product_user_id (unused here), and unlock(eos_ids). See docs/EOS-BACKEND-DESIGN.md.


var _sdk: Object = null
var _eos_by_id: Dictionary = {}


func _init(sdk: Object = null, list_path: String = "res://data/achievements.json") -> void:
	_sdk = sdk
	_eos_by_id = _load_eos_ids(list_path)


func unlock(game_id: String) -> bool:
	if not _sdk_usable():
		return false
	var sdk: Variant = _sdk
	if not bool(sdk.is_logged_in()):
		return false
	var eos_id := String(_eos_by_id.get(game_id, ""))
	if eos_id.is_empty():
		return false
	return bool(sdk.unlock([eos_id]))


func _sdk_usable() -> bool:
	if _sdk == null:
		return false
	return (
		_sdk.has_method("is_logged_in")
		and _sdk.has_method("product_user_id")
		and _sdk.has_method("unlock")
	)


func _load_eos_ids(list_path: String) -> Dictionary:
	var mapped: Dictionary = {}
	var read := _read_text(list_path)
	if read.get("ok", false) != true:
		return mapped
	var parsed: Variant = JSON.parse_string(String(read.get("text", "")))
	if typeof(parsed) != TYPE_DICTIONARY:
		return mapped
	var items: Variant = (parsed as Dictionary).get("achievements", null)
	if typeof(items) != TYPE_ARRAY:
		return mapped
	var rows: Array = items
	for item: Variant in rows:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = item
		var id_value: Variant = row.get("id", null)
		var eos_value: Variant = row.get("eos_id", null)
		if typeof(id_value) != TYPE_STRING or typeof(eos_value) != TYPE_STRING:
			continue
		var id := String(id_value)
		var eos_id := String(eos_value)
		if id.is_empty() or eos_id.is_empty() or mapped.has(id):
			continue
		mapped[id] = eos_id
	return mapped


func _read_text(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false}
	var text := file.get_as_text()
	var read_err := file.get_error()
	file.close()
	if read_err != OK:
		return {"ok": false}
	return {"ok": true, "text": text}
