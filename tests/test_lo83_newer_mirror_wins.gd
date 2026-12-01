extends RefCounted
## Batch 83, from the review of batch 80 (B129hp): a progress file that still
## parses but is OLDER than the mirror must not win.
##
## On the web the engine writes user:// to the browser's store a moment after
## the game saved; the mirror (localStorage) is written at once. A tab closed
## right after the end card can leave a whole, valid, older file beside a newer
## mirror. Before this batch a file that parsed always won, the FS1 code the
## player had just been shown was gone at the next start, and the first save
## after that wrote the old state over the mirror too.
##
## The rule under test: every save carries a count, "saves"; at a load, when
## file and mirror are both objects, the higher count wins; equal counts, or no
## count on either side, and the file wins as before. A load never changes the
## count.

const ProgressService := preload("res://scripts/app/progress_service.gd")
const CODE_A := "FS1-KGSG-743A"
const CODE_B := "FS1-K01X-RZZV"
const SLOT := "progress"


class FakeMirror:
	extends RefCounted
	var slots := {}
	var writes := 0
	var refuse := false

	func write(slot: String, text: String) -> bool:
		if refuse:
			return false
		writes += 1
		slots[slot] = text
		return true

	func read(slot: String) -> String:
		return String(slots.get(slot, ""))

	func clear(slot: String) -> void:
		slots.erase(slot)


func run(a) -> void:
	_every_save_counts_one_up(a)
	_a_newer_mirror_wins(a)
	_a_newer_file_wins(a)
	_equal_counts_the_file_wins(a)
	_the_code_comes_back_after_a_tab_closed_too_soon(a)
	_a_file_with_the_code_keeps_it(a)
	_files_from_before_the_count(a)
	_a_count_that_is_no_count(a)
	_an_empty_object_is_older_than_a_counted_mirror(a)
	_a_load_never_counts(a)
	_a_new_game_is_not_undone(a)
	_no_mirror_is_as_before(a)


func _path(tag: String) -> String:
	return "user://test_lo83_%s_%d.json" % [tag, Time.get_ticks_usec()]


func _with_mirror(path: String, mirror) -> Object:
	var p = ProgressService.new(path)
	p.set_mirror(mirror)
	return p


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _file(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _json(fields: Dictionary) -> String:
	return JSON.stringify(fields)


## The count a progress text carries: -1 when the text is no object or has no
## whole number under "saves".
func _count(text: String) -> int:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return -1
	var value: Variant = (parsed as Dictionary).get("saves", null)
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return -1
	if float(value) != float(int(value)):
		return -1
	return int(value)


func _old(saves: Variant, extra: Dictionary = {}) -> Dictionary:
	var d := {"endings_seen": [], "last_run_pillars": [], "furthest": ProgressService.BEGAN, "code_salt": 11}
	if saves != null:
		d["saves"] = saves
	for k in extra:
		d[k] = extra[k]
	return d


func _every_save_counts_one_up(a) -> void:
	var path := _path("count")
	var mirror := FakeMirror.new()
	var p = _with_mirror(path, mirror)
	p.record_milestone(ProgressService.BEGAN)
	var first := _count(_file(path))
	a.is_true(first >= 1, "count: the first save carries a whole number \"saves\" of 1 or more (got %d from %s)" % [first, _file(path)])
	a.equals(first, 1, "count: a new service's first save is 1")
	a.equals(String(mirror.slots.get(SLOT, "")), _file(path), "count: the mirror has the same text, count and all")
	p.call("record_shift_one_code", CODE_A)
	a.equals(_count(_file(path)), first + 1, "count: the next save is one higher")
	p.call("forget_shift_one_code")
	a.equals(_count(_file(path)), first + 2, "count: ...and the next")
	a.equals(String(mirror.slots.get(SLOT, "")), _file(path), "count: the mirror follows every save")
	var again = _with_mirror(path, mirror)
	again.load_progress()
	a.equals(_count(_file(path)), first + 2, "count: a load of a good file writes nothing")
	again.record_milestone(ProgressService.BEGAN + 1)
	a.equals(_count(_file(path)), first + 3, "count: a later session counts on from the file (got %s)" % _file(path))
	again.clear()
	a.is_true(not FileAccess.file_exists(path) and not mirror.slots.has(SLOT), "count: clear() leaves no file and no slot")
	again.record_milestone(ProgressService.BEGAN)
	a.equals(_count(_file(path)), 1, "count: after clear() the count starts again at 1 (file %s)" % _file(path))
	again.clear()


func _a_newer_mirror_wins(a) -> void:
	var path := _path("mirror_newer")
	var mirror := FakeMirror.new()
	var file_text := _json(_old(3, {"shift_one_code": CODE_A, "last_shift_one_code": CODE_A}))
	var mirror_text := _json(_old(5, {"furthest": ProgressService.BEGAN + 2, "code_salt": 23, "shift_one_code": CODE_B, "last_shift_one_code": CODE_B, "endings_seen": ["x"]}))
	_write(path, file_text)
	mirror.slots[SLOT] = mirror_text
	var p = _with_mirror(path, mirror)
	var got: Dictionary = p.load_progress()
	a.equals(got.get("ok"), true, "mirror newer: the load is ok")
	a.equals(got.get("recovered", false), true, "mirror newer: ...and says it recovered")
	a.equals(got.get("existed", false), true, "mirror newer: ...and that progress existed")
	a.equals(String(p.last_shift_one_code()), CODE_B, "mirror newer: the mirror's last code")
	a.equals(String(p.shift_one_code()), CODE_B, "mirror newer: ...and the run's code")
	a.equals(int(p.furthest_milestone()), ProgressService.BEGAN + 2, "mirror newer: ...and its milestone")
	a.equals(int(p.code_salt()), 23, "mirror newer: ...and its salt (every field is the mirror's, none mixed in from the file)")
	a.equals(_count(_file(path)), 5, "mirror newer: the file is written again with the mirror's count, not a higher one (file %s)" % _file(path))
	a.is_true(_file(path).contains(CODE_B) and not _file(path).contains(CODE_A), "mirror newer: the file now holds the mirror's state")
	a.equals(_count(String(mirror.slots.get(SLOT, ""))), 5, "mirror newer: the mirror keeps its count")
	# What used to wipe the newer mirror: the first save after the load.
	p.record_milestone(ProgressService.BEGAN + 3)
	a.is_true(String(mirror.slots.get(SLOT, "")).contains(CODE_B), "mirror newer: the first save after the load still carries the mirror's code")
	a.equals(_count(_file(path)), 6, "mirror newer: ...and counts on from the mirror")
	var plain = ProgressService.new(path)
	plain.load_progress()
	a.equals(String(plain.last_shift_one_code()), CODE_B, "mirror newer: a later start without a mirror has the code from the file")
	p.clear()


func _a_newer_file_wins(a) -> void:
	var path := _path("file_newer")
	var mirror := FakeMirror.new()
	var file_text := _json(_old(5, {"shift_one_code": CODE_A, "last_shift_one_code": CODE_A}))
	var mirror_text := _json(_old(3, {"furthest": ProgressService.BEGAN + 2, "last_shift_one_code": CODE_B}))
	_write(path, file_text)
	mirror.slots[SLOT] = mirror_text
	mirror.writes = 0
	var p = _with_mirror(path, mirror)
	var got: Dictionary = p.load_progress()
	a.equals(got.get("ok"), true, "file newer: loads")
	a.equals(got.get("recovered", false), false, "file newer: nothing recovered")
	a.equals(String(p.last_shift_one_code()), CODE_A, "file newer: the file's code")
	a.equals(int(p.furthest_milestone()), ProgressService.BEGAN, "file newer: the file's milestone")
	a.equals(_file(path), file_text, "file newer: the load leaves the file as it was")
	p.record_milestone(ProgressService.BEGAN + 1)
	a.equals(_count(_file(path)), 6, "file newer: the next save counts on from the file's 5 (file %s)" % _file(path))
	a.equals(String(mirror.slots.get(SLOT, "")), _file(path), "file newer: ...and the mirror follows")
	p.clear()


func _equal_counts_the_file_wins(a) -> void:
	var path := _path("equal")
	var mirror := FakeMirror.new()
	var file_text := _json(_old(4, {"last_shift_one_code": CODE_A}))
	_write(path, file_text)
	mirror.slots[SLOT] = _json(_old(4, {"furthest": ProgressService.BEGAN + 2, "last_shift_one_code": CODE_B}))
	var p = _with_mirror(path, mirror)
	var got: Dictionary = p.load_progress()
	a.equals(got.get("recovered", false), false, "equal counts: nothing recovered")
	a.equals(String(p.last_shift_one_code()), CODE_A, "equal counts: the file's code")
	a.equals(_file(path), file_text, "equal counts: the file is left as it was")
	p.clear()


## The case the review was about, with texts the service itself wrote: the
## file is the save BEFORE the end card, the mirror the save after it.
func _the_code_comes_back_after_a_tab_closed_too_soon(a) -> void:
	var path := _path("too_soon")
	var mirror := FakeMirror.new()
	var p = _with_mirror(path, mirror)
	p.record_milestone(ProgressService.BEGAN)
	p.code_salt()
	p.save_progress()
	var before_the_card := _file(path)
	p.call("record_shift_one_code", CODE_A)
	var after_the_card := String(mirror.slots.get(SLOT, ""))
	a.is_true(after_the_card.contains(CODE_A) and not before_the_card.contains(CODE_A), "too soon: the fixture is an older file without the code and a newer mirror with it")
	_write(path, before_the_card)
	var next = _with_mirror(path, mirror)
	var got: Dictionary = next.load_progress()
	a.equals(got.get("ok"), true, "too soon: the next start loads")
	a.equals(String(next.shift_one_code()), CODE_A, "too soon: the run's FS1 code is back, so the end card will not mint another")
	a.equals(String(next.last_shift_one_code()), CODE_A, "too soon: ...and the last code, for the title screen")
	a.equals(_file(path), after_the_card, "too soon: the file is now the newer text")
	next.clear()


func _a_file_with_the_code_keeps_it(a) -> void:
	var path := _path("file_has_code")
	var mirror := FakeMirror.new()
	_write(path, _json(_old(4, {"shift_one_code": CODE_A, "last_shift_one_code": CODE_A})))
	mirror.slots[SLOT] = _json(_old(3))
	var p = _with_mirror(path, mirror)
	p.load_progress()
	a.equals(String(p.shift_one_code()), CODE_A, "file has the code and is newer: the code stays")
	p.clear()


func _files_from_before_the_count(a) -> void:
	# Neither side counts (both written by build 95): the file wins, as in batch 80.
	var path := _path("legacy_both")
	var mirror := FakeMirror.new()
	_write(path, _json(_old(null, {"last_shift_one_code": CODE_A})))
	mirror.slots[SLOT] = _json(_old(null, {"last_shift_one_code": CODE_B}))
	var p = _with_mirror(path, mirror)
	var got: Dictionary = p.load_progress()
	a.equals(got.get("recovered", false), false, "no count on either side: nothing recovered")
	a.equals(String(p.last_shift_one_code()), CODE_A, "no count on either side: the file wins")
	p.record_milestone(ProgressService.BEGAN + 1)
	a.is_true(_count(_file(path)) >= 1, "no count on either side: the next save starts the count (file %s)" % _file(path))
	p.clear()
	# A file from before the count beside a counted mirror: the mirror is newer.
	var path2 := _path("legacy_file")
	var mirror2 := FakeMirror.new()
	_write(path2, _json(_old(null, {"last_shift_one_code": CODE_A})))
	mirror2.slots[SLOT] = _json(_old(1, {"last_shift_one_code": CODE_B}))
	var p2 = _with_mirror(path2, mirror2)
	p2.load_progress()
	a.equals(String(p2.last_shift_one_code()), CODE_B, "uncounted file, counted mirror: the mirror wins")
	p2.clear()
	# A counted file beside a mirror from before the count: the file is newer.
	var path3 := _path("legacy_mirror")
	var mirror3 := FakeMirror.new()
	_write(path3, _json(_old(1, {"last_shift_one_code": CODE_A})))
	mirror3.slots[SLOT] = _json(_old(null, {"last_shift_one_code": CODE_B}))
	var p3 = _with_mirror(path3, mirror3)
	p3.load_progress()
	a.equals(String(p3.last_shift_one_code()), CODE_A, "counted file, uncounted mirror: the file wins")
	p3.clear()


## A "saves" that is not a whole number of 0 or more counts as none: a mirror
## cannot win with it.
func _a_count_that_is_no_count(a) -> void:
	for bad in ["9", -4, 2.5, [7], {"n": 7}, true]:
		var path := _path("bad_count")
		var mirror := FakeMirror.new()
		var file_text := _json(_old(1, {"last_shift_one_code": CODE_A}))
		_write(path, file_text)
		mirror.slots[SLOT] = _json(_old(bad, {"last_shift_one_code": CODE_B}))
		var p = _with_mirror(path, mirror)
		var got: Dictionary = p.load_progress()
		a.equals(got.get("ok"), true, "mirror count %s: the load is ok" % str(bad))
		a.equals(String(p.last_shift_one_code()), CODE_A, "mirror count %s: it is no count, the file wins" % str(bad))
		a.equals(_file(path), file_text, "mirror count %s: the file is left as it was" % str(bad))
		p.clear()
	# And on the file's side: a bad count is no count, so a counted mirror wins.
	var path2 := _path("bad_file_count")
	var mirror2 := FakeMirror.new()
	_write(path2, _json(_old("12", {"last_shift_one_code": CODE_A})))
	mirror2.slots[SLOT] = _json(_old(2, {"last_shift_one_code": CODE_B}))
	var p2 = _with_mirror(path2, mirror2)
	p2.load_progress()
	a.equals(String(p2.last_shift_one_code()), CODE_B, "file count \"12\" (a string): it is no count, the counted mirror wins")
	p2.clear()
	# A negative count is 0, not less than 0: beside an uncounted mirror the file still wins.
	var path3 := _path("negative_file_count")
	var mirror3 := FakeMirror.new()
	var file_text3 := _json(_old(-4, {"last_shift_one_code": CODE_A}))
	_write(path3, file_text3)
	mirror3.slots[SLOT] = _json(_old(null, {"last_shift_one_code": CODE_B}))
	var p3 = _with_mirror(path3, mirror3)
	p3.load_progress()
	a.equals(String(p3.last_shift_one_code()), CODE_A, "file count -4, uncounted mirror: both are 0, the file wins")
	a.equals(_file(path3), file_text3, "file count -4: the load leaves the file as it was")
	p3.record_milestone(ProgressService.BEGAN + 1)
	a.equals(_count(_file(path3)), 1, "file count -4: the next save is 1, counted on from 0 (file %s)" % _file(path3))
	p3.clear()


func _an_empty_object_is_older_than_a_counted_mirror(a) -> void:
	var path := _path("empty_object")
	var mirror := FakeMirror.new()
	_write(path, "{}")
	var mirror_text := _json(_old(2, {"shift_one_code": CODE_B, "last_shift_one_code": CODE_B}))
	mirror.slots[SLOT] = mirror_text
	var p = _with_mirror(path, mirror)
	var got: Dictionary = p.load_progress()
	a.equals(got.get("ok"), true, "file {}: the load is ok")
	a.equals(String(p.last_shift_one_code()), CODE_B, "file {}: the counted mirror wins")
	a.equals(_count(_file(path)), 2, "file {}: the file is written again with the mirror's count")
	p.clear()


## Recovery (a cut file, a missing file, a newer mirror) writes the file again
## but is not a save of the game's: the count stays the mirror's.
func _a_load_never_counts(a) -> void:
	for cut in ["", "{", "[1,2]"]:
		var path := _path("cut")
		var mirror := FakeMirror.new()
		var mirror_text := _json(_old(7, {"last_shift_one_code": CODE_B}))
		_write(path, cut)
		mirror.slots[SLOT] = mirror_text
		var p = _with_mirror(path, mirror)
		p.load_progress()
		a.equals(_count(_file(path)), 7, "cut file '%s': written again with the mirror's count 7 (file %s)" % [cut, _file(path)])
		a.equals(_count(String(mirror.slots.get(SLOT, ""))), 7, "cut file '%s': the mirror keeps 7" % cut)
		var twice = _with_mirror(path, mirror)
		twice.load_progress()
		a.equals(_count(_file(path)), 7, "cut file '%s': a second load changes nothing" % cut)
		p.clear()


## NEW GAME forgets the run's code on purpose. That is a save, so it is the
## newest state on both sides and no older text with the code can win.
func _a_new_game_is_not_undone(a) -> void:
	var path := _path("new_game")
	var mirror := FakeMirror.new()
	var p = _with_mirror(path, mirror)
	p.record_milestone(ProgressService.BEGAN)
	p.call("record_shift_one_code", CODE_A)
	var with_code := _file(path)
	p.call("forget_shift_one_code")
	a.is_true(_count(_file(path)) > _count(with_code), "new game: forgetting the code is a later save than the one that kept it")
	# The engine's store kept the older file (with the code); the mirror has the new game.
	_write(path, with_code)
	var next = _with_mirror(path, mirror)
	next.load_progress()
	a.equals(String(next.shift_one_code()), "", "new game: the run's code stays forgotten (the newer mirror wins over the older file)")
	a.equals(String(next.last_shift_one_code()), CODE_A, "new game: the last code is still kept for the title screen")
	next.clear()


func _no_mirror_is_as_before(a) -> void:
	var path := _path("plain")
	var p = ProgressService.new(path)
	p.record_milestone(ProgressService.BEGAN)
	p.call("record_shift_one_code", CODE_A)
	var text := _file(path)
	a.is_true(_count(text) >= 2, "no mirror: saves are counted all the same (file %s)" % text)
	var again = ProgressService.new(path)
	var got: Dictionary = again.load_progress()
	a.equals(got.get("ok"), true, "no mirror: loads")
	a.equals(got.get("recovered", false), false, "no mirror: nothing recovered")
	a.equals(String(again.last_shift_one_code()), CODE_A, "no mirror: the code")
	a.equals(_file(path), text, "no mirror: a load writes nothing")
	again.clear()
