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

const CompletionCode := preload("res://scripts/app/completion_code.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const DEFAULT_PATH := "user://progress.json"
## Full-run codes only. A progress or shift code shares the shape of a
## dashed body and must not take this key: the form counts a run by this
## exact string.
const FULL_RUN_CODE := "^FRG-[0-9A-Z]{4}-[0-9A-Z]{4}$"
## Shift-one codes only. A progress or full-run code shares the dashed shape
## and must not take this key: the demo shows one string for one filing.
const SHIFT_ONE_RUN_CODE := "^FS1-[0-9A-Z]{4}-[0-9A-Z]{4}$"

## Furthest point reached on this machine, in order. A later one never
## replaces an earlier one; the progress code reads the highest.
const NONE := 0
const BEGAN := 1
const FIRST_COMMIT := 2
const BOARD_OPENED := 3
const SHIFT1_FILED := 4
const SHIFT2_FILED := 5
const SHIFT3_FILED := 6
const ENDING := 7

const MIRROR_SLOT := "progress"

var _path: String = DEFAULT_PATH
var _mirror: RefCounted = null
var _endings_seen: Array = []
var _last_run_pillars: Array = []
## Highest milestone recorded. 0 until the first one.
var _furthest: int = NONE
## 14-bit salt for the progress code. -1 until the first ask, so a stored 0
## is a real salt and not "make one".
var _code_salt: int = -1
# A one-shot request written by the title or the closing card, consumed by the
# next boot: which shift to start from, carrying the conclusions filed before
# it. On disk because the scene reload between the keypress and the boot
# forgets everything in memory.
var _replay_request: Dictionary = {}
## The last finished run's FRG code, "" until a run has ended.
var _completion_code: String = ""
## The demo's FS1 code, "" until a demo filing has been kept. A reload has
## to show the same string; the full game never writes this.
var _shift_one_code: String = ""
## The last valid FS1 code record_shift_one_code() accepted, kept across a new
## game so the pause menu and title SETTINGS still answer after forget.
var _last_shift_one_code: String = ""
## The last save_progress() was refused: memory is ahead of the file.
var _unsaved := false
## Monotonic save generation; 0 until the first save or load supplies one.
var _saves_count: int = 0
## Shift one's play so far in this run, in ms (T25, 10/12): the demo's clock
## adds to it, it is written at each whole minute, and the FS1 code freezes it.
var _shift_one_play_ms: int = 0
## T30b (board_play_v2 only): each link drawn, taken off or locked, to measure
## blind fishing with real players later. Kept in progress.json on this
## machine and sent nowhere: no code, form or link carries it.
var _board_log: Array = []
const BOARD_LOG_MAX := 400
const BOARD_LOG_OPS := ["draw", "remove", "lock"]
## Whole minutes of play behind _last_shift_one_code, rounded up; -1 unknown.
## It rides the feedback form's link in a box of its own, never in the code.
var _shift_one_minutes: int = -1
## A running count larger than this is garbage on disk (about 11.5 days).
const PLAY_MS_MAX := 1000000000


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path


func set_mirror(mirror: RefCounted) -> void:
	_mirror = mirror


func replay_unlocked() -> bool:
	return not _endings_seen.is_empty()


func endings_seen() -> Array:
	return _endings_seen.duplicate()


## The highest milestone ever recorded on this machine, 0 if none.
func furthest_milestone() -> int:
	return _furthest


## Keeps the maximum. A lower value never lowers it; anything outside 0..7
## is clamped. A change is written at once.
func record_milestone(value: int) -> void:
	var clamped: int = clampi(value, NONE, ENDING)
	if clamped <= _furthest:
		return
	_furthest = clamped
	save_progress()


## A random 14-bit number, made once and stored, so the same progress gives
## the same code on the next visit. A missing or garbage salt is made here.
func code_salt() -> int:
	if _code_salt < 0 or _code_salt > 0x3FFF:
		_code_salt = randi() & 0x3FFF
		save_progress()
	return _code_salt


func last_run_pillars() -> Array:
	return _last_run_pillars.duplicate(true)


## Called when a run resolves. Records the ending once, keeps the run's full
## record so a replay can inherit the part of it that still stands.
func record_ending(ending_id: String, pillars: Array) -> void:
	if not ending_id.is_empty() and not _endings_seen.has(ending_id):
		_endings_seen.append(ending_id)
	_last_run_pillars = pillars.duplicate(true)
	save_progress()


## The last finished run's code, "" until one has been kept.
func completion_code() -> String:
	return _completion_code


## Written at once so a reload during the ending cards still has the string
## the form's duplicate check expects. Anything that is not that full-run
## code is left unread: an empty value, a progress code, a shift code or a
## bad check must not replace it, and must not touch the file.
func record_completion_code(code: String) -> void:
	if not _codes_kept() or not _full_run_code(code):
		return
	_completion_code = code
	save_progress()


func _full_run_code(code: String) -> bool:
	if code.is_empty():
		return false
	var found := RegEx.create_from_string(FULL_RUN_CODE).search(code)
	if found == null or found.get_string() != code:
		return false
	return bool(CompletionCode.decode(code)["ok"])


## The demo's kept FS1 code, "" until one has been recorded.
func shift_one_code() -> String:
	return _shift_one_code


## Written at once so a reload during the demo's end card still has the
## string. Anything that is not that shift-one code is left unread: it must
## not replace a kept code, and must not touch the file.
## Answers the write: a refused write leaves the code in memory only, and
## unsaved() true until a later write works (T13, 10/12).
func record_shift_one_code(code: String) -> Dictionary:
	if not _codes_kept():
		return {"ok": false, "error": "a store build keeps no codes"}
	if not _shift_one_code_ok(code):
		return {"ok": false, "error": "not a shift-one code"}
	# The end card's retry records the same code again: it keeps its minutes.
	if code != _last_shift_one_code or _shift_one_minutes < 0:
		_shift_one_minutes = _minutes_of(_shift_one_play_ms)
		_shift_one_play_ms = 0
	_shift_one_code = code
	_last_shift_one_code = code
	return save_progress()


## Shift one's play in this run so far, in ms; 0 after its code froze it.
func shift_one_play_ms() -> int:
	return _shift_one_play_ms


## Whole minutes (rounded up) of play behind last_shift_one_code(); -1 when
## none was counted. Not part of any code.
func board_log() -> Array:
	return _board_log.duplicate(true)


## One board-log entry {t unix seconds, ch chapter id, op, link from|verb|to,
## true}, written at once; the oldest goes past BOARD_LOG_MAX. Nothing when
## the switch is off.
func log_board_link(chapter_id: String, op: String, link: String, is_true: bool) -> void:
	if not SettingsService.board_play_v2() or not BOARD_LOG_OPS.has(op):
		return
	_board_log.append({"t": int(Time.get_unix_time_from_system()), "ch": chapter_id, "op": op,
		"link": link, "true": is_true})
	while _board_log.size() > BOARD_LOG_MAX:
		_board_log.pop_front()
	# Written as it happens, without counting a save (saves is the player's).
	var text: String = JSON.stringify(_progress_payload())
	if bool(_write_progress_file(text).get("ok", false)):
		_mirror_write(MIRROR_SLOT, text)


func shift_one_minutes() -> int:
	return _shift_one_minutes


## Main's play clock adds time really played on shift one. Written only when
## a whole minute is crossed, so a reload loses less than a minute and the
## browser's storage is not written every frame.
func add_shift_one_play(ms: int) -> void:
	if ms <= 0 or not _codes_kept():
		return
	var before := _shift_one_play_ms
	_shift_one_play_ms = mini(before + ms, PLAY_MS_MAX)
	if floori(_shift_one_play_ms / 60000.0) != floori(before / 60000.0):
		save_progress()


## A new game: shift one's count starts again. The last code keeps its minutes.
func reset_shift_one_play() -> void:
	if _shift_one_play_ms == 0:
		return
	_shift_one_play_ms = 0
	save_progress()


static func _minutes_of(ms: int) -> int:
	if ms <= 0:
		return -1
	return int(ceil(float(ms) / 60000.0))


## True while a kept code (or anything else) is newer than progress.json:
## the last write was refused.
func unsaved() -> bool:
	return _unsaved


## The last valid FS1 code kept on this machine, "" until one has been recorded.
func last_shift_one_code() -> String:
	return _last_shift_one_code


## A new game in the demo mints a new code. Nothing to write when none was kept.
func forget_shift_one_code() -> void:
	if _shift_one_code.is_empty():
		return
	_shift_one_code = ""
	save_progress()


func _shift_one_code_ok(code: String) -> bool:
	if code.is_empty():
		return false
	var found := RegEx.create_from_string(SHIFT_ONE_RUN_CODE).search(code)
	if found == null or found.get_string() != code:
		return false
	return bool(CompletionCode.decode_shift_one(code)["ok"])


## Ask the next boot to start at chapter_index, keeping only the conclusions
## filed BEFORE that shift - everything from it onward is being retried.
## `current` is the run in progress. Each earlier shift keeps its newest
## filing: the run in progress's, where it has one for that shift (matched by
## chapter_id against the last finished run's, in chapter order), and the
## last finished run's otherwise. A conclusion corrected in an unfinished
## replay does not revert (R3-02) - not even when the replay is left before
## every earlier shift is refiled (QA, 21/10: shift one fixed, then shift
## three replayed from the title, came back with shift one wrong).
func request_replay(chapter_index: int, current: Array = []) -> void:
	var inherited: Array = []
	for entry in range(chapter_index):
		var chosen: Variant = null
		if entry < current.size() and _matches(current[entry], entry):
			chosen = current[entry]
		elif entry < _last_run_pillars.size():
			chosen = _last_run_pillars[entry]
		if typeof(chosen) != TYPE_DICTIONARY:
			break
		inherited.append((chosen as Dictionary).duplicate(true))
	_replay_request = {"chapter_index": chapter_index, "pillars": inherited}
	save_progress()


## Whether `pillar` is a filing for the shift the last finished run filed at
## `entry` (or, with no finished run that far, any named shift).
func _matches(pillar: Variant, entry: int) -> bool:
	if typeof(pillar) != TYPE_DICTIONARY:
		return false
	var chapter_id := String((pillar as Dictionary).get("chapter_id", ""))
	if chapter_id.is_empty():
		return false
	if entry >= _last_run_pillars.size() or typeof(_last_run_pillars[entry]) != TYPE_DICTIONARY:
		return true
	return chapter_id == String((_last_run_pillars[entry] as Dictionary).get("chapter_id", ""))


## The pending request, removed in the taking. Empty when there is none.
func consume_replay_request() -> Dictionary:
	if _replay_request.is_empty():
		return {}
	var request: Dictionary = _replay_request.duplicate(true)
	_replay_request = {}
	save_progress()
	return request


func load_progress() -> Dictionary:
	var file_data: Dictionary = {}
	var file_readable := false
	var file_exists := FileAccess.file_exists(_path)
	if file_exists:
		var file := FileAccess.open(_path, FileAccess.READ)
		if file == null:
			var recovered: Dictionary = _recover_from_mirror()
			if not recovered.is_empty():
				return recovered
			return {"ok": false, "error": "could not open %s" % _path}
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if typeof(parsed) == TYPE_DICTIONARY:
			file_data = parsed
			file_readable = true
		else:
			var from_mirror: Dictionary = _recover_from_mirror()
			if not from_mirror.is_empty():
				return from_mirror
			return {"ok": false, "error": "progress file is not an object"}

	var mirror_data: Dictionary = {}
	var mirror_readable := false
	if _mirror != null:
		var mirror_text: String = String(_mirror.call("read", MIRROR_SLOT))
		if not mirror_text.is_empty():
			var mirror_parsed: Variant = JSON.parse_string(mirror_text)
			if typeof(mirror_parsed) == TYPE_DICTIONARY:
				mirror_data = mirror_parsed
				mirror_readable = true

	if file_readable and mirror_readable:
		var file_saves: int = _stored_saves(file_data.get("saves", null))
		var mirror_saves: int = _stored_saves(mirror_data.get("saves", null))
		if mirror_saves > file_saves:
			return _finish_mirror_recovery(mirror_data)
		_load_fields_from_data(file_data)
		return {"ok": true, "existed": true}

	if file_readable:
		_load_fields_from_data(file_data)
		return {"ok": true, "existed": true}

	var from_mirror: Dictionary = _recover_from_mirror()
	if not from_mirror.is_empty():
		return from_mirror
	return {"ok": true, "existed": false}


func _recover_from_mirror() -> Dictionary:
	if _mirror == null:
		return {}
	var mirror_text: String = String(_mirror.call("read", MIRROR_SLOT))
	if mirror_text.is_empty():
		return {}
	var mirror_parsed: Variant = JSON.parse_string(mirror_text)
	if typeof(mirror_parsed) != TYPE_DICTIONARY:
		return {}
	return _finish_mirror_recovery(mirror_parsed)


func _finish_mirror_recovery(data: Dictionary) -> Dictionary:
	_load_fields_from_data(data)
	_write_progress_file_only()
	return {"ok": true, "existed": true, "recovered": true}


func _load_fields_from_data(data: Dictionary) -> void:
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

	# Absent on every file written before the progress code. Garbage (a
	# truncated write, a hand edit) is "nothing yet" or a salt made on first
	# use — never a crash, never a made-up milestone.
	_furthest = _stored_milestone(data.get("furthest", null))
	_code_salt = _stored_salt(data.get("code_salt", null))
	# Absent on every file from builds 66-74. A non-string, a short or
	# malformed string, a bad check, or an FP1/FS1 code is no finished run —
	# the load still succeeds.
	_completion_code = ""
	var stored_code: Variant = data.get("completion_code", "")
	if typeof(stored_code) == TYPE_STRING and _full_run_code(String(stored_code)):
		_completion_code = String(stored_code)
	# Absent unless a demo kept one. A non-string, or a string that fails the
	# same check as record, is no kept code — the load still succeeds.
	_shift_one_code = ""
	var stored_shift: Variant = data.get("shift_one_code", "")
	if typeof(stored_shift) == TYPE_STRING and _shift_one_code_ok(String(stored_shift)):
		_shift_one_code = String(stored_shift)
	_last_shift_one_code = ""
	var stored_last_shift: Variant = data.get("last_shift_one_code", "")
	if typeof(stored_last_shift) == TYPE_STRING and _shift_one_code_ok(String(stored_last_shift)):
		_last_shift_one_code = String(stored_last_shift)
	elif not _shift_one_code.is_empty():
		_last_shift_one_code = _shift_one_code

	# A store build (portal, Epic, Windows Full) has no form: a code the beta
	# build left in a shared profile is dropped here, so it is neither shown
	# nor written back (T26b). The beta build keeps its codes.
	if not _codes_kept():
		_completion_code = ""
		_shift_one_code = ""
		_last_shift_one_code = ""

	_saves_count = _stored_saves(data.get("saves", null))
	# Absent on every file before T25. Garbage is "nothing counted".
	_shift_one_play_ms = 0
	var stored_ms: Variant = data.get("shift_one_play_ms", null)
	if _whole_number(stored_ms) and int(stored_ms) > 0 and int(stored_ms) <= PLAY_MS_MAX:
		_shift_one_play_ms = int(stored_ms)
	_shift_one_minutes = -1
	var stored_minutes: Variant = data.get("shift_one_minutes", null)
	if _whole_number(stored_minutes) and int(stored_minutes) >= 1 and int(stored_minutes) <= floori(PLAY_MS_MAX / 60000.0):
		_shift_one_minutes = int(stored_minutes)
	# The minutes ride beside the FS1 code (T25): a store build drops them
	# with the codes (T27).
	if not _codes_kept():
		_shift_one_play_ms = 0
		_shift_one_minutes = -1
	# T30b: the board log, read only with the switch on; a bad entry is dropped.
	_board_log = []
	if SettingsService.board_play_v2() and typeof(data.get("board_log")) == TYPE_ARRAY:
		for entry in data["board_log"]:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var e: Dictionary = entry
			if _whole_number(e.get("t")) and typeof(e.get("ch")) == TYPE_STRING and BOARD_LOG_OPS.has(e.get("op")) \
					and typeof(e.get("link")) == TYPE_STRING and typeof(e.get("true")) == TYPE_BOOL:
				_board_log.append({"t": int(e["t"]), "ch": e["ch"], "op": e["op"], "link": e["link"], "true": e["true"]})
		while _board_log.size() > BOARD_LOG_MAX:
			_board_log.pop_front()


## A whole number 0 or more. Missing or malformed counts as 0.
func _stored_saves(value: Variant) -> int:
	if not _whole_number(value):
		return 0
	var number := int(value)
	if number < 0:
		return 0
	return number


## An integer 0..7. JSON numbers arrive as floats; a fraction or anything
## else is garbage and loads as none.
func _stored_milestone(value: Variant) -> int:
	if not _whole_number(value):
		return NONE
	var number := int(value)
	if number < NONE or number > ENDING:
		return NONE
	return number


## An integer 0..16383, or -1 when the file has none or garbage so the next
## code_salt() makes one.
func _stored_salt(value: Variant) -> int:
	if not _whole_number(value):
		return -1
	var number := int(value)
	if number < 0 or number > 0x3FFF:
		return -1
	return number


## False on a store build (portal, Epic, Windows Full): it has no form, so it
## loads, records and writes no FRG or FS1 code (T26b), nor the shift-one
## play minutes that go beside the FS1 code (T27). Every code-shaped
## field of progress.json goes through this one check.
func _codes_kept() -> bool:
	return not SettingsService.store_build()


func _whole_number(value: Variant) -> bool:
	var kind := typeof(value)
	if kind == TYPE_INT:
		return true
	if kind != TYPE_FLOAT:
		return false
	return float(value) == float(int(value))


func save_progress() -> Dictionary:
	_saves_count += 1
	var text: String = JSON.stringify(_progress_payload())
	var written: Dictionary = _write_progress_file(text)
	if not written.get("ok", false):
		_unsaved = true
		return written
	_unsaved = false
	_mirror_write(MIRROR_SLOT, text)
	return {"ok": true}


func _progress_payload() -> Dictionary:
	var payload := {
		"endings_seen": _endings_seen,
		"last_run_pillars": _last_run_pillars,
		"furthest": _furthest,
		"saves": _saves_count,
	}
	if _code_salt >= 0:
		payload["code_salt"] = _code_salt
	# Omitted until a run has ended, so an older file's shape stays put.
	# A store build writes no code field at all (T26b).
	if _codes_kept() and not _completion_code.is_empty():
		payload["completion_code"] = _completion_code
	# Omitted until a demo has kept one, so a file without it keeps its old shape.
	if _codes_kept() and not _shift_one_code.is_empty():
		payload["shift_one_code"] = _shift_one_code
	if _codes_kept() and not _last_shift_one_code.is_empty():
		payload["last_shift_one_code"] = _last_shift_one_code
	if not _replay_request.is_empty():
		payload["replay_request"] = _replay_request
	# Omitted until shift one has been played (T25), so older shapes stay put.
	if _codes_kept() and _shift_one_play_ms > 0:
		payload["shift_one_play_ms"] = _shift_one_play_ms
	if _codes_kept() and _shift_one_minutes >= 1:
		payload["shift_one_minutes"] = _shift_one_minutes
	if SettingsService.board_play_v2() and not _board_log.is_empty():
		payload["board_log"] = _board_log
	return payload


func _write_progress_file_only() -> Dictionary:
	return _write_progress_file(JSON.stringify(_progress_payload()))


func _write_progress_file(text: String) -> Dictionary:
	var tmp := _path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "could not write %s" % tmp}
	file.store_string(text)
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
	_furthest = NONE
	_code_salt = -1
	_completion_code = ""
	_shift_one_code = ""
	_last_shift_one_code = ""
	_shift_one_play_ms = 0
	_shift_one_minutes = -1
	_saves_count = 0
	_board_log = []
	if _mirror != null:
		_mirror.call("clear", MIRROR_SLOT)
	for path in [_path, _path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _mirror_write(slot: String, text: String) -> void:
	if _mirror == null:
		return
	if not bool(_mirror.call("write", slot, text)):
		_mirror.call("clear", slot)
