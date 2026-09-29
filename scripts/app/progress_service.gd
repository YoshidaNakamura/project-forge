extends RefCounted

## What survives a run: the endings found, and the right to go back.
##
## The design withholds correctness all the way to the ending, and the good
## ending opens only to a record with every conclusion right - so the second
## run IS the game. Before this, the only second run was R: wipe everything
## and replay forty minutes to change one conclusion. Spec section 15 calls
## for chapter replay after the first ending, and this is its memory.
##
## Deliberately not the checkpoint. The checkpoint is one run's state and
## dies with R; the endings a player has reached and the record they can
## replay from have to outlive every wipe, the way finishing a book is not
## undone by starting it again.

const DEFAULT_PATH := "user://progress.json"

var _path: String = DEFAULT_PATH
var _endings_seen: Array = []
var _last_run_pillars: Array = []
# A one-shot request written by the title or the closing card, consumed by the
# next boot: which shift to start from, carrying the conclusions filed before
# it. On disk because the scene reload between the keypress and the boot
# forgets everything in memory.
var _replay_request: Dictionary = {}


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path


func replay_unlocked() -> bool:
	return not _endings_seen.is_empty()


func endings_seen() -> Array:
	return _endings_seen.duplicate()


func last_run_pillars() -> Array:
	return _last_run_pillars.duplicate(true)


## Called when a run resolves. Records the ending once, keeps the run's full
## record so a replay can inherit the part of it that still stands.
func record_ending(ending_id: String, pillars: Array) -> void:
	if not ending_id.is_empty() and not _endings_seen.has(ending_id):
		_endings_seen.append(ending_id)
	_last_run_pillars = pillars.duplicate(true)
	save_progress()


## Ask the next boot to start at chapter_index, keeping only the conclusions
## filed BEFORE that shift - everything from it onward is being retried.
## `current` is the run in progress: when it holds a pillar for every earlier
## shift - matched by chapter_id, in chapter order, against the last finished
## run's - that is what is kept, so a conclusion corrected in an unfinished
## replay does not revert to the last finished run's (R3-02). Otherwise the
## last finished run's stand in.
func request_replay(chapter_index: int, current: Array = []) -> void:
	var inherited: Array = []
	if _covers(current, chapter_index):
		for entry in range(chapter_index):
			inherited.append((current[entry] as Dictionary).duplicate(true))
	else:
		for entry in range(mini(chapter_index, _last_run_pillars.size())):
			inherited.append(_last_run_pillars[entry])
	_replay_request = {"chapter_index": chapter_index, "pillars": inherited}
	save_progress()


## Whether `current` has a pillar for each of the first `count` shifts, in the
## order the last finished run filed them - the chapter order.
func _covers(current: Array, count: int) -> bool:
	if count <= 0 or current.size() < count or _last_run_pillars.size() < count:
		return false
	for entry in count:
		if typeof(current[entry]) != TYPE_DICTIONARY:
			return false
		var chapter_id := String((current[entry] as Dictionary).get("chapter_id", ""))
		var expected := String((_last_run_pillars[entry] as Dictionary).get("chapter_id", ""))
		if chapter_id.is_empty() or chapter_id != expected:
			return false
	return true


## The pending request, removed in the taking. Empty when there is none.
func consume_replay_request() -> Dictionary:
	if _replay_request.is_empty():
		return {}
	var request: Dictionary = _replay_request.duplicate(true)
	_replay_request = {}
	save_progress()
	return request


func load_progress() -> Dictionary:
	if not FileAccess.file_exists(_path):
		return {"ok": true, "existed": false}
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "could not open %s" % _path}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "progress file is not an object"}
	var data: Dictionary = parsed

	# Read defensively: this file lives in browser storage, where a killed tab
	# can truncate it. Anything malformed degrades to "no progress", never to
	# a crash or an invented unlock.
	_endings_seen = []
	if typeof(data.get("endings_seen")) == TYPE_ARRAY:
		for entry in data["endings_seen"]:
			if typeof(entry) == TYPE_STRING and not String(entry).is_empty():
				_endings_seen.append(String(entry))

	_last_run_pillars = []
	if typeof(data.get("last_run_pillars")) == TYPE_ARRAY:
		for entry in data["last_run_pillars"]:
			if typeof(entry) == TYPE_DICTIONARY:
				_last_run_pillars.append((entry as Dictionary).duplicate(true))

	_replay_request = {}
	if typeof(data.get("replay_request")) == TYPE_DICTIONARY:
		var request: Dictionary = data["replay_request"]
		var index: Variant = request.get("chapter_index")
		if typeof(index) == TYPE_FLOAT or typeof(index) == TYPE_INT:
			var pillars: Array = []
			if typeof(request.get("pillars")) == TYPE_ARRAY:
				for entry in request["pillars"]:
					if typeof(entry) == TYPE_DICTIONARY:
						pillars.append((entry as Dictionary).duplicate(true))
			_replay_request = {"chapter_index": int(index), "pillars": pillars}
	return {"ok": true, "existed": true}


func save_progress() -> Dictionary:
	var payload := {
		"endings_seen": _endings_seen,
		"last_run_pillars": _last_run_pillars,
	}
	if not _replay_request.is_empty():
		payload["replay_request"] = _replay_request
	var tmp := _path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "could not write %s" % tmp}
	file.store_string(JSON.stringify(payload))
	file.close()
	var error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(_path)
	)
	if error != OK:
		return {"ok": false, "error": "could not replace progress: %d" % error}
	return {"ok": true}


func clear() -> void:
	_endings_seen = []
	_last_run_pillars = []
	_replay_request = {}
	for path in [_path, _path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
