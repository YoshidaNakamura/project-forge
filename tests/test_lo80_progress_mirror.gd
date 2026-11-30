extends RefCounted

## Batch 80 (written by Claude, Game Lab, from the spec before Cursor's run;
## System HP 01/12 02:3x, finding B125).
## progress.json holds the demo's FS1 code and nothing else does. In a browser
## that file can come back cut off or not at all; load_progress() then leaves
## every field empty and the next save writes a file with no code. The
## checkpoint already has a second copy in localStorage (SaveMirror); progress
## has none. The question this answers: can a player who finished shift one
## still send the code after the browser dropped or cut that file?
##
## Spec:
## - ProgressService.set_mirror(mirror): an object with write(slot, text) -> bool,
##   read(slot) -> String, clear(slot) (scripts/save/save_mirror.gd's shape).
## - every save_progress() that replaces the file writes the same text to the
##   mirror slot "progress".
## - load_progress(): a file that parses is read as today and the mirror is
##   not consulted. A file that is missing or does not parse as an object,
##   with a mirror text that does parse as an object: the fields are read
##   from the mirror, the answer is ok with "recovered": true, and the file
##   is written again from them.
## - a mirror that is empty or not an object changes nothing: a broken file
##   is ok false as today, a missing file is existed false.
## - clear() empties the slot. With no mirror set everything is as today.
## - Main gives progress a SaveMirror where it gives the checkpoint one.

const Demo := preload("res://tests/test_demo_shift1.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const CODE_A := "FS1-KGSG-743A"
const SLOT := "progress"


class FakeMirror:
	extends RefCounted
	var slots := {}
	var writes := 0
	var reads := 0
	var refuse := false

	func write(slot: String, text: String) -> bool:
		if refuse:
			return false
		writes += 1
		slots[slot] = text
		return true

	func read(slot: String) -> String:
		reads += 1
		return String(slots.get(slot, ""))

	func clear(slot: String) -> void:
		slots.erase(slot)


var _d = null


func run(a) -> void:
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._read_chapter_ids(a)
	InputGlyphs.pad = false
	_a_save_is_mirrored(a)
	_a_cut_file_is_read_from_the_mirror(a)
	_a_missing_file_is_read_from_the_mirror(a)
	_a_good_file_wins(a)
	_a_bad_mirror_changes_nothing(a)
	_no_mirror_is_as_today(a)
	_clear_empties_the_slot(a)
	_d._pin(1)
	_the_demo_shows_the_code_again(a)
	_d._pin(-1)
	_main_wires_a_mirror(a)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")


func _path(tag: String) -> String:
	return "user://test_lo80_%s_%d.json" % [tag, Time.get_ticks_usec()]


func _with_mirror(path: String, mirror) -> Object:
	var p = ProgressService.new(path)
	if p.has_method("set_mirror"):
		p.call("set_mirror", mirror)
	return p


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _last(p) -> String:
	if p == null or not p.has_method("last_shift_one_code"):
		return "<no last_shift_one_code()>"
	return String(p.call("last_shift_one_code"))


## A progress file with a code, a milestone and a salt, and its text.
func _seed(path: String, mirror) -> String:
	var p = _with_mirror(path, mirror)
	p.record_milestone(ProgressService.BEGAN)
	p.code_salt()
	p.call("record_shift_one_code", CODE_A)
	return FileAccess.get_file_as_string(path)


func _a_save_is_mirrored(a) -> void:
	var path := _path("mirrored")
	var mirror := FakeMirror.new()
	var p = ProgressService.new(path)
	a.is_true(p.has_method("set_mirror"), "ProgressService answers set_mirror()")
	var text := _seed(path, mirror)
	a.is_true(text.contains(CODE_A), "seed: the file holds the code")
	a.equals(String(mirror.slots.get(SLOT, "")), text, "a save writes the same text to the mirror slot progress")
	var again = _with_mirror(path, mirror)
	again.load_progress()
	again.call("forget_shift_one_code")
	a.equals(String(mirror.slots.get(SLOT, "")), FileAccess.get_file_as_string(path), "every later save keeps the mirror equal to the file")
	again.clear()


func _a_cut_file_is_read_from_the_mirror(a) -> void:
	for cut in ["", "{", "{\"endings_seen\":[],\"furth", "[1,2]", "null"]:
		var path := _path("cut")
		var mirror := FakeMirror.new()
		var text := _seed(path, mirror)
		_write(path, cut)
		var p = _with_mirror(path, mirror)
		var got: Dictionary = p.load_progress()
		a.equals(got.get("ok"), true, "cut '%s': the load is ok with a good mirror" % cut)
		a.equals(got.get("recovered", false), true, "cut '%s': ...and says it recovered" % cut)
		a.equals(_last(p), CODE_A, "cut '%s': the last FS1 code is back" % cut)
		a.equals(String(p.call("shift_one_code")), CODE_A, "cut '%s': ...and the run's code" % cut)
		a.equals(int(p.furthest_milestone()), ProgressService.BEGAN, "cut '%s': ...and the milestone" % cut)
		a.equals(FileAccess.get_file_as_string(path), text, "cut '%s': the file is written again as it was" % cut)
		var plain = ProgressService.new(path)
		a.equals(plain.load_progress().get("ok"), true, "cut '%s': ...so a later start needs no mirror" % cut)
		a.equals(_last(plain), CODE_A, "cut '%s': ...and still has the code" % cut)
		p.clear()


func _a_missing_file_is_read_from_the_mirror(a) -> void:
	var path := _path("missing")
	var mirror := FakeMirror.new()
	var text := _seed(path, mirror)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var p = _with_mirror(path, mirror)
	var got: Dictionary = p.load_progress()
	a.equals(got.get("ok"), true, "missing file: the load is ok")
	a.equals(got.get("recovered", false), true, "missing file: ...and says it recovered")
	a.equals(_last(p), CODE_A, "missing file: the last FS1 code is back from the mirror")
	a.equals(FileAccess.get_file_as_string(path), text, "missing file: the file is written again")
	p.clear()


func _a_good_file_wins(a) -> void:
	var path := _path("good")
	var mirror := FakeMirror.new()
	_seed(path, mirror)
	mirror.slots[SLOT] = "{\"endings_seen\":[],\"furthest\":7,\"last_shift_one_code\":\"FS1-K01X-RZZV\"}"
	mirror.reads = 0
	var p = _with_mirror(path, mirror)
	var got: Dictionary = p.load_progress()
	a.equals(got.get("ok"), true, "good file: loads")
	a.equals(got.get("recovered", false), false, "good file: nothing recovered")
	a.equals(_last(p), CODE_A, "good file: the file's code, not the mirror's")
	a.equals(int(p.furthest_milestone()), ProgressService.BEGAN, "good file: the file's milestone, not the mirror's")
	p.clear()


func _a_bad_mirror_changes_nothing(a) -> void:
	for junk in ["", "{", "[]", "7", "not json"]:
		var path := _path("badmirror")
		var mirror := FakeMirror.new()
		_seed(path, mirror)
		_write(path, "{\"endings_seen\":[],\"furth")
		mirror.slots[SLOT] = junk
		var p = _with_mirror(path, mirror)
		var got: Dictionary = p.load_progress()
		a.equals(got.get("ok"), false, "mirror '%s': a cut file with no good mirror is still not ok" % junk)
		a.equals(_last(p), "", "mirror '%s': ...and no code is invented" % junk)
		a.equals(FileAccess.get_file_as_string(path), "{\"endings_seen\":[],\"furth", "mirror '%s': ...and the file is left as found" % junk)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		var q = _with_mirror(path, mirror)
		var none: Dictionary = q.load_progress()
		a.equals([none.get("ok"), none.get("existed")], [true, false], "mirror '%s': a missing file is existed false as today" % junk)
		a.is_true(not FileAccess.file_exists(path), "mirror '%s': ...and no file is written" % junk)
	# A mirror object whose fields are garbage degrades like a file would.
	var path2 := _path("garbagefields")
	var mirror2 := FakeMirror.new()
	mirror2.slots[SLOT] = "{\"endings_seen\":7,\"furthest\":\"x\",\"last_shift_one_code\":\"FS1-KGSG-743B\"}"
	var g = _with_mirror(path2, mirror2)
	a.equals(g.load_progress().get("ok"), true, "garbage fields in the mirror still load")
	a.equals(_last(g), "", "...as no code")
	g.clear()


func _no_mirror_is_as_today(a) -> void:
	var path := _path("nomirror")
	_seed(path, null)
	_write(path, "{\"endings_seen\":[],\"furth")
	var p = ProgressService.new(path)
	a.equals(p.load_progress().get("ok"), false, "no mirror: a cut file is not ok, as today")
	a.equals(_last(p), "", "no mirror: ...and no code")
	p.clear()


func _clear_empties_the_slot(a) -> void:
	var path := _path("clear")
	var mirror := FakeMirror.new()
	_seed(path, mirror)
	var p = _with_mirror(path, mirror)
	p.load_progress()
	p.clear()
	a.is_true(not mirror.slots.has(SLOT) or String(mirror.slots[SLOT]) == "", "clear() empties the mirror slot")
	var q = _with_mirror(path, mirror)
	a.equals(q.load_progress().get("existed"), false, "...so a cleared record does not come back")
	a.equals(_last(q), "", "...and neither does its code")
	# A refused mirror write does not fail the save.
	var refusing := FakeMirror.new()
	refusing.refuse = true
	var r = _with_mirror(_path("refuse"), refusing)
	a.equals(r.save_progress().get("ok"), true, "a mirror that refuses the write does not fail the save")
	r.clear()


# ------------------------------------------------------------- the demo

## Demo._boot with a mirror put on progress before the boot reads the file.
func _boot_with_mirror(a, root: String, mirror):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in Demo.AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(root)
	if main.progress.has_method("set_mirror"):
		main.progress.call("set_mirror", mirror)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _the_demo_shows_the_code_again(a) -> void:
	var root := "user://saves_test_lo80_demo_%d" % Time.get_ticks_usec()
	var mirror := FakeMirror.new()
	var first = _boot_with_mirror(a, root, mirror)
	if first == null:
		return
	first._dismiss_title()
	_d._file_shift_one(first, String(((first.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
	var card: Dictionary = _d._pump_to_card(first)
	var found := RegEx.create_from_string(Demo.FS1).search(String(card.get("body", "")))
	a.is_true(found != null, "demo: the end card shows an FS1 code")
	var code := found.get_string() if found != null else ""
	a.is_true(String(mirror.slots.get(SLOT, "")).contains(code) and code != "", "demo: the mirror holds the code once the card is up")
	_d._shutdown(first)
	# The browser hands the file back cut off.
	_write(root + "_progress.json", "{\"endings_seen\":[],\"furth")
	var second = _boot_with_mirror(a, root, mirror)
	if second == null:
		return
	a.equals(String(second.stored_completion_code()), code, "demo: after a cut progress file the pause menu still has the code")
	a.equals(_last(second.progress), code, "demo: ...kept as the last code")
	_d._cleanup(second)


func _main_wires_a_mirror(a) -> void:
	# The harness never runs in a browser, so the wiring is read from the source
	# (comments cut): where the checkpoint gets a SaveMirror, progress gets one.
	var lines := PackedStringArray()
	for line in FileAccess.get_file_as_string("res://scripts/app/main.gd").split("\n"):
		var code := line.split("#")[0].strip_edges()
		if not code.is_empty():
			lines.append(code)
	a.is_true(lines.has("saves.set_mirror(SaveMirror.new())"), "main still gives the checkpoint a SaveMirror")
	a.is_true(lines.has("progress.set_mirror(SaveMirror.new())"), "main gives progress a SaveMirror")
