extends RefCounted

## Batch 76 (29/11). On the web a save reaches the browser's IndexedDB some
## hundreds of milliseconds after the game wrote it (measured 28-29/11: 635 ms
## after a COMMIT); a player who reloads inside that window comes back to the
## checkpoint before, with nothing said. The spec: the text of the two save
## files is also kept in a second store that is written in the same call (the
## "mirror"), and a reader prefers a mirror copy that parses and validates.
## These tests use a stand-in mirror; the real one needs a browser.

const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")
const MIRROR_PATH := "res://scripts/save/save_mirror.gd"


class FakeMirror:
	extends RefCounted
	var store: Dictionary = {}
	var fail_writes := false
	var writes := 0
	var clears := 0

	func write(slot: String, text: String) -> bool:
		writes += 1
		if fail_writes:
			return false
		store[slot] = text
		return true

	func read(slot: String) -> String:
		return String(store.get(slot, ""))

	func clear(slot: String) -> void:
		clears += 1
		store.erase(slot)


func run(a) -> void:
	_test_a_stable_save_is_mirrored_with_the_same_text(a)
	_test_a_reload_before_the_file_landed_keeps_the_commit(a)
	_test_a_mirror_equal_to_the_file_reads_as_current(a)
	_test_a_mirror_alone_restores_the_save(a)
	_test_a_garbled_file_with_a_good_mirror_is_no_damage(a)
	_test_a_mirror_that_is_not_a_save_is_ignored(a)
	_test_a_mirror_of_another_chapter_is_ignored_by_load(a)
	_test_a_failed_mirror_write_leaves_no_older_copy(a)
	_test_a_refused_save_does_not_touch_the_mirror(a)
	_test_clear_saves_empties_the_mirror(a)
	_test_peek_reads_the_mirror_first(a)
	_test_a_shift_change_inside_the_window(a)
	_test_the_chapter_start_is_mirrored_too(a)
	_test_no_mirror_is_today(a)
	_test_the_real_mirror_is_shut_off_the_web(a)


func _test_a_stable_save_is_mirrored_with_the_same_text(a) -> void:
	var root := _root("same")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	a.is_true(service.has_method("set_mirror"), "CheckpointService has set_mirror()")
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	a.equals(service.save_stable(_fixture(1)).get("ok"), true, "save_stable succeeds with a mirror")
	a.equals(mirror.read("checkpoint"), _text(root, "checkpoint.json"),
		"The mirror's checkpoint slot holds exactly the text of checkpoint.json")
	a.equals(service.save_stable(_fixture(2)).get("ok"), true, "A second save_stable succeeds")
	a.equals(mirror.read("checkpoint"), _text(root, "checkpoint.json"),
		"After the second save the mirror holds the newest text")
	a.equals(_action_of(mirror.read("checkpoint")), 2, "The mirror's copy is the second save")
	a.equals(mirror.read("chapter_start"), "", "A stable save does not write the chapter_start slot")


## The measured fault: the files the next page load finds are the ones from
## before the commit; the mirror was written in the same call as the commit.
func _test_a_reload_before_the_file_landed_keeps_the_commit(a) -> void:
	var mirror := FakeMirror.new()
	var before := _root("before")
	var old_page = CheckpointService.new(before)
	if not old_page.has_method("set_mirror"):
		a.is_true(false, "set_mirror() missing: the reload case cannot run")
		return
	old_page.set_mirror(mirror)
	old_page.save_stable(_fixture(1))
	# The commit: written by the page that is about to be reloaded, to files
	# that never reach the browser's store (another root stands for them).
	var lost := _root("lost")
	var committing = CheckpointService.new(lost)
	committing.set_mirror(mirror)
	committing.save_stable(_fixture(2))
	# The page after the reload: the old files, the same mirror.
	var new_page = CheckpointService.new(before)
	new_page.set_mirror(mirror)
	var loaded: Dictionary = new_page.load_with_recovery()
	a.equals(loaded.get("ok"), true, "After the reload a checkpoint loads")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2,
		"After the reload the checkpoint is the commit's, not the one before it")
	a.equals(loaded.get("source"), "mirror", "A save taken from the mirror says so in source")
	a.equals(_damaged(loaded), "", "A file that is only older is not damage")
	a.equals(_action_in(before, "checkpoint.json"), 1, "Loading changes no file")


func _test_a_mirror_equal_to_the_file_reads_as_current(a) -> void:
	var root := _root("equal")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	service.save_stable(_fixture(3))
	var loaded: Dictionary = service.load_with_recovery()
	a.equals(loaded.get("ok"), true, "A save whose mirror matches the file loads")
	a.equals(loaded.get("source"), "current", "A mirror equal to the current file reads as current")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 3, "The matching save is the one loaded")


func _test_a_mirror_alone_restores_the_save(a) -> void:
	var mirror := FakeMirror.new()
	var writer = CheckpointService.new(_root("alone_w"))
	if not writer.has_method("set_mirror"):
		return
	writer.set_mirror(mirror)
	writer.save_stable(_fixture(4))
	var empty_root := _root("alone_r")
	var reader = CheckpointService.new(empty_root)
	reader.set_mirror(mirror)
	var loaded: Dictionary = reader.load_with_recovery()
	a.equals(loaded.get("ok"), true, "With no file at all the mirror's save loads")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 4, "The mirror's save is the one loaded")
	a.equals(loaded.get("source"), "mirror", "Its source is the mirror")
	a.equals(_damaged(loaded), "", "Files that were never written are not damage")


func _test_a_garbled_file_with_a_good_mirror_is_no_damage(a) -> void:
	var root := _root("garbled")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	service.save_stable(_fixture(1))
	service.save_stable(_fixture(2))
	_write(root, "checkpoint.json", "{\"schema_version\": 1, \"chap")
	var loaded: Dictionary = service.load_with_recovery()
	a.equals(loaded.get("ok"), true, "A cut-short current file with a good mirror still loads")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2, "The newest save comes back from the mirror")
	a.equals(_damaged(loaded), "", "Nothing was lost, so nothing is reported damaged")


func _test_a_mirror_that_is_not_a_save_is_ignored(a) -> void:
	for bad in ["{not json", "[]", "\"text\"", "{}", "{\"schema_version\": 99}", " "]:
		var root := _root("bad")
		var mirror := FakeMirror.new()
		var service = CheckpointService.new(root)
		if not service.has_method("set_mirror"):
			return
		service.save_stable(_fixture(2))
		mirror.store["checkpoint"] = bad
		mirror.store["chapter_start"] = bad
		service.set_mirror(mirror)
		var loaded: Dictionary = service.load_with_recovery()
		a.equals(loaded.get("ok"), true, "With the mirror holding %s the file still loads" % bad)
		a.equals(loaded.get("source"), "current", "With the mirror holding %s the source is current" % bad)
		a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2, "With the mirror holding %s the file's save is loaded" % bad)
		a.equals(_damaged(loaded), "", "A bad mirror (%s) is not reported as a damaged checkpoint" % bad)
		a.equals(String(service.peek_chapter_id().get("chapter_id", "")), "cargo_seal_breach",
			"With the mirror holding %s the chapter is peeked from the file" % bad)
		a.equals(service.load_chapter_start().get("ok", false), false,
			"A bad mirror (%s) is no chapter start" % bad)
	# The same with no file: nothing to load, and no crash.
	var mirror_only := FakeMirror.new()
	mirror_only.store["checkpoint"] = "{not json"
	var lonely = CheckpointService.new(_root("bad_alone"))
	lonely.set_mirror(mirror_only)
	var nothing: Dictionary = lonely.load_with_recovery()
	a.equals(nothing.get("ok"), false, "A bad mirror and no file load nothing")
	a.equals(_damaged(nothing), "", "A bad mirror and no file report no damaged checkpoint")
	a.equals(lonely.peek_chapter_id().is_empty(), true, "A bad mirror and no file peek no chapter")


func _test_a_mirror_of_another_chapter_is_ignored_by_load(a) -> void:
	var root := _root("other")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.save_stable(_fixture(2))
	mirror.store["checkpoint"] = JSON.stringify(_fixture_for("hydro_ring", 1))
	service.set_mirror(mirror)
	var loaded: Dictionary = service.load_with_recovery()
	a.equals(loaded.get("ok"), true, "A mirror that does not validate for this chapter does not stop the load")
	a.equals(loaded.get("source"), "current", "The file of the configured chapter is the one loaded")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2, "The file's save comes back")


## A copy the mirror could not take must not stay behind as an older save
## that the next load would prefer over the newer file.
func _test_a_failed_mirror_write_leaves_no_older_copy(a) -> void:
	var root := _root("failed")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	service.save_stable(_fixture(1))
	service.save_chapter_start(_fixture(0))
	mirror.fail_writes = true
	var saved: Dictionary = service.save_stable(_fixture(2))
	a.equals(saved.get("ok"), true, "A save whose mirror copy failed is still a good save")
	a.equals(mirror.read("checkpoint"), "", "The older mirror copy is cleared when the new one cannot be written")
	var loaded: Dictionary = service.load_with_recovery()
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2, "The newer file is the save loaded")
	a.equals(loaded.get("source"), "current", "It is read from the current file")
	var start_saved: Dictionary = service.save_chapter_start(_fixture(1))
	a.equals(start_saved.get("ok"), true, "A chapter start whose mirror copy failed is still written")
	a.equals(mirror.read("chapter_start"), "", "The older chapter_start copy is cleared too")
	var start: Dictionary = service.load_chapter_start()
	a.equals(_action_in_snapshot(start.get("snapshot", {})), 1, "The newer chapter_start file is the one loaded")


func _test_a_refused_save_does_not_touch_the_mirror(a) -> void:
	var root := _root("refused")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	service.save_stable(_fixture(1))
	var kept := mirror.read("checkpoint")
	var writes_before := mirror.writes
	var clears_before := mirror.clears
	var bad := _fixture(1)
	bad["schema_version"] = 99
	a.equals(service.save_stable(bad).get("ok"), false, "A snapshot that does not validate is refused")
	a.equals(service.save_chapter_start(bad).get("ok"), false, "And refused as a chapter start")
	a.equals(mirror.read("checkpoint"), kept, "A refused save leaves the mirror's copy as it was")
	a.equals(mirror.writes, writes_before, "A refused save writes nothing to the mirror")
	a.equals(mirror.clears, clears_before, "A refused save clears nothing in the mirror")


## NEW GAME: a mirror left behind would bring the erased save back.
func _test_clear_saves_empties_the_mirror(a) -> void:
	var root := _root("clear")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	service.save_chapter_start(_fixture(0))
	service.save_stable(_fixture(2))
	service.clear_saves()
	a.equals(mirror.read("checkpoint"), "", "clear_saves empties the checkpoint slot")
	a.equals(mirror.read("chapter_start"), "", "clear_saves empties the chapter_start slot")
	a.equals(service.load_with_recovery().get("ok"), false, "After clear_saves nothing loads")
	a.equals(service.peek_chapter_id().is_empty(), true, "After clear_saves no chapter is peeked")
	a.equals(service.load_chapter_start().get("ok", false), false, "After clear_saves there is no chapter start")


func _test_peek_reads_the_mirror_first(a) -> void:
	var root := _root("peek")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.save_stable(_fixture(2))
	mirror.store["checkpoint"] = JSON.stringify(_fixture_for("hydro_ring", 1))
	service.set_mirror(mirror)
	a.equals(String(service.peek_chapter_id().get("chapter_id", "")), "hydro_ring",
		"The chapter is peeked from the mirror's checkpoint before the files")
	var bare = CheckpointService.new(_root("peek_bare"))
	bare.set_mirror(mirror)
	a.equals(String(bare.peek_chapter_id().get("chapter_id", "")), "hydro_ring",
		"With no file the chapter is peeked from the mirror")


## The shift changed and the page was reloaded before the new files landed:
## the files still belong to the shift before.
func _test_a_shift_change_inside_the_window(a) -> void:
	var mirror := FakeMirror.new()
	var before := _root("shift_before")
	var first = CheckpointService.new(before)
	if not first.has_method("set_mirror"):
		return
	first.set_mirror(mirror)
	first.save_chapter_start(_fixture(0))
	first.save_stable(_fixture(6))
	var lost := _root("shift_lost")
	var second = CheckpointService.new(lost)
	second.configure_chapter("hydro_ring", 6, _thresholds())
	second.set_mirror(mirror)
	second.save_chapter_start(_fixture_for("hydro_ring", 0))
	second.save_stable(_fixture_for("hydro_ring", 1))
	# The page after the reload, booting the way Main does: peek, configure, load.
	var page = CheckpointService.new(before)
	page.set_mirror(mirror)
	var peeked := String(page.peek_chapter_id().get("chapter_id", ""))
	a.equals(peeked, "hydro_ring", "After the reload the peeked chapter is the new shift")
	page.configure_chapter(peeked, 6, _thresholds())
	var loaded: Dictionary = page.load_with_recovery()
	a.equals(loaded.get("ok"), true, "The new shift's checkpoint loads over the old shift's files")
	a.equals(String(loaded.get("snapshot", {}).get("chapter_id", "")), "hydro_ring", "It is the new shift's save")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 1, "At the action it was saved at")
	a.equals(_damaged(loaded), "", "The old shift's files are not reported damaged")
	var start: Dictionary = page.load_chapter_start()
	a.equals(start.get("ok", false), true, "The new shift's chapter start loads from the mirror")
	a.equals(String(start.get("snapshot", {}).get("chapter_id", "")), "hydro_ring", "It is the new shift's start")


func _test_the_chapter_start_is_mirrored_too(a) -> void:
	var root := _root("start")
	var mirror := FakeMirror.new()
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	a.equals(service.save_chapter_start(_fixture(0)).get("ok"), true, "save_chapter_start succeeds with a mirror")
	a.equals(mirror.read("chapter_start"), _text(root, "chapter_start.json"),
		"The chapter_start slot holds exactly the text of chapter_start.json")
	a.equals(mirror.read("checkpoint"), "", "A chapter start does not write the checkpoint slot")
	# A newer start in the mirror than in the file wins; a bad one does not.
	mirror.store["chapter_start"] = JSON.stringify(_fixture(1))
	var start: Dictionary = service.load_chapter_start()
	a.equals(start.get("ok", false), true, "A chapter start loads with a mirror that differs from the file")
	a.equals(_action_in_snapshot(start.get("snapshot", {})), 1, "The mirror's chapter start is preferred")
	mirror.store["chapter_start"] = "{not json"
	start = service.load_chapter_start()
	a.equals(start.get("ok", false), true, "A garbled mirror start falls back to the file")
	a.equals(_action_in_snapshot(start.get("snapshot", {})), 0, "The file's chapter start is the one loaded")
	# The stable checkpoint outranks the chapter start as before; with only a
	# mirrored start and no checkpoint anywhere, load_with_recovery still ends on it.
	var bare = CheckpointService.new(_root("start_bare"))
	var only_start := FakeMirror.new()
	only_start.store["chapter_start"] = JSON.stringify(_fixture(0))
	bare.set_mirror(only_start)
	a.equals(bare.load_chapter_start().get("ok", false), true, "With no file the mirror's chapter start loads")


func _test_no_mirror_is_today(a) -> void:
	var root := _root("none")
	var service = CheckpointService.new(root)
	service.save_stable(_fixture(1))
	service.save_stable(_fixture(2))
	var loaded: Dictionary = service.load_with_recovery()
	a.equals(loaded.get("source"), "current", "With no mirror the current file is the source")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2, "With no mirror the newest file loads")
	if not service.has_method("set_mirror"):
		return
	var mirror := FakeMirror.new()
	mirror.store["checkpoint"] = JSON.stringify(_fixture(4))
	service.set_mirror(mirror)
	service.set_mirror(null)
	loaded = service.load_with_recovery()
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2, "set_mirror(null) takes the mirror away again")
	a.equals(service.save_stable(_fixture(3)).get("ok"), true, "Saving after set_mirror(null) succeeds")
	a.equals(mirror.writes, 0, "A mirror taken away is not written")


## The real mirror talks to the browser. Off the web it must be shut, quietly.
func _test_the_real_mirror_is_shut_off_the_web(a) -> void:
	a.is_true(ResourceLoader.exists(MIRROR_PATH), "scripts/save/save_mirror.gd exists")
	if not ResourceLoader.exists(MIRROR_PATH):
		return
	var script: Variant = load(MIRROR_PATH)
	a.is_true(script != null, "save_mirror.gd loads")
	if script == null:
		return
	var mirror: Variant = script.new()
	a.is_true(mirror is RefCounted, "The real mirror is a RefCounted")
	for method in ["write", "read", "clear"]:
		a.is_true(mirror.has_method(method), "The real mirror has %s()" % method)
	if not (mirror.has_method("write") and mirror.has_method("read") and mirror.has_method("clear")):
		return
	a.equals(mirror.write("checkpoint", "{}"), false, "Off the web the real mirror refuses a write")
	a.equals(mirror.read("checkpoint"), "", "Off the web the real mirror reads nothing")
	mirror.clear("checkpoint")
	# And a service wearing it behaves as with none.
	var root := _root("real")
	var service = CheckpointService.new(root)
	if not service.has_method("set_mirror"):
		return
	service.set_mirror(mirror)
	a.equals(service.save_stable(_fixture(2)).get("ok"), true, "Off the web a save with the real mirror succeeds")
	var loaded: Dictionary = service.load_with_recovery()
	a.equals(loaded.get("source"), "current", "Off the web the real mirror changes no load")
	a.equals(_action_in_snapshot(loaded.get("snapshot", {})), 2, "Off the web the file's save is loaded")


func _root(tag: String) -> String:
	return "user://saves_test_lo76_%s_%d" % [tag, Time.get_ticks_usec()]


func _text(root: String, file_name: String) -> String:
	var path := "%s/%s" % [root, file_name]
	if not FileAccess.file_exists(path):
		return "<no file>"
	return FileAccess.get_file_as_string(path)


func _action_of(text: String) -> int:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return -1
	return _action_in_snapshot(parsed)


func _action_in_snapshot(snapshot: Variant) -> int:
	if typeof(snapshot) != TYPE_DICTIONARY:
		return -1
	var chapter: Variant = (snapshot as Dictionary).get("chapter", {})
	if typeof(chapter) != TYPE_DICTIONARY:
		return -1
	return int((chapter as Dictionary).get("action_count", -1))


func _action_in(root: String, file_name: String) -> int:
	return _action_of(_text(root, file_name))


func _damaged(result: Dictionary) -> String:
	var names := PackedStringArray()
	for item in result.get("damaged", []):
		names.append(String(item))
	return ", ".join(names)


func _write(root: String, file_name: String, text: String) -> void:
	var file := FileAccess.open("%s/%s" % [root, file_name], FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()


func _thresholds() -> Array:
	return [{"id": "alarm_state", "at_action": 3}, {"id": "lockdown_state", "at_action": 5}]


func _fixture(action_count: int) -> Dictionary:
	return _fixture_for("cargo_seal_breach", action_count)


func _fixture_for(chapter_id: String, action_count: int) -> Dictionary:
	var thresholds: Array = []
	if action_count >= 5:
		thresholds = ["alarm_state", "lockdown_state"]
	elif action_count >= 3:
		thresholds = ["alarm_state"]
	return {
		"schema_version": 1,
		"chapter_id": chapter_id,
		"chapter": {
			"action_count": action_count,
			"flags": {},
			"completed_duties": [],
			"applied_interactions": [],
			"triggered_thresholds": thresholds,
		},
		"evidence": {"records": {}},
		"board": {"placements": {}, "relations": []},
		"report": {"submitted_hypothesis": ""},
	}
