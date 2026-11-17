extends RefCounted

## The achievement tracker inside the game (batch 33; written by Claude from
## SPEC-ACHIEVEMENTS.md before Cursor ran, never shown to Cursor).
##
## Without the epic_achievements tag a whole run - a decision, an ending,
## the last card, a replay, a reload - leaves no achievement file anywhere
## under user:// and unlocks nothing. With the tag (forced here): the game's
## own moments unlock their ids as they happen - the first COMMIT, the case
## board, a side scene, a filed shift, the decision, the ending, a replay -
## four different endings over four runs unlock the whole set, a player
## from an older build is counted from progress.json at the first boot, and
## every released build's save still opens whole.

const TRACKER_PATH := "res://scripts/app/achievement_tracker.gd"
const EndingFlow := preload("res://tests/test_run_ending_flow.gd")
const RoundTrip := preload("res://tests/test_save_round_trip.gd")
const ProgressCode := preload("res://tests/test_progress_code.gd")
const OldSaves := preload("res://tests/test_old_saves_open.gd")
const OLD_SAVES_ROOT := "user://test_old_saves_open"
const ENDINGS_PATH := "res://content/endings.json"
const ALL_ENDINGS := ["obedience", "scapegoat", "ruin", "redirect"]
## What the decision proves at once (ENDING proves every milestone below it),
## in the list's order.
const AT_THE_DECISION := ["board_opened", "shift_one_filed", "shift_two_filed", "shift_three_filed", "run_finished"]


## Puts a prefix on every message, so the old-save checks read as run with
## the tracker on.
class Prefixed:
	extends RefCounted
	var inner
	var prefix := ""

	func _init(target, words: String) -> void:
		inner = target
		prefix = words

	func is_true(value: bool, message: String) -> void:
		inner.is_true(value, prefix + message)

	func equals(actual: Variant, expected: Variant, message: String) -> void:
		inner.equals(actual, expected, prefix + message)

	func has_key(value: Dictionary, key: String, message: String) -> void:
		inner.has_key(value, key, prefix + message)


var Tracker = null


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	a.is_true(ResourceLoader.exists(TRACKER_PATH), "scripts/app/achievement_tracker.gd exists")
	if not ResourceLoader.exists(TRACKER_PATH):
		return
	Tracker = load(TRACKER_PATH)
	Tracker.set("forced", -1)
	_inert_whole_run(a)
	Tracker.set("forced", 1)
	_events_in_play(a)
	_four_endings(a)
	_derive_at_boot(a)
	_old_saves_with_the_tracker_on(a)
	Tracker.set("forced", -1)


## No tag: a whole run and a reload, and not one achievement file anywhere.
func _inert_whole_run(a) -> void:
	var before := _achievement_names("user://")
	var flow = EndingFlow.new()
	var root := "user://saves_test_ach_inert_%d" % Time.get_ticks_usec()
	var main = flow._boot(a, root)
	if main == null:
		return
	if not _has_tracker(a, main):
		flow._cleanup(main)
		return
	flow._reach_the_end(main, false)
	flow._dismiss_until_choice(main)
	if main.final_choice == null or not main.final_choice.visible:
		a.is_true(false, "no tag: the run reaches its decision")
		flow._cleanup(main)
		return
	main.final_choice.index = flow._index_of_open(main.final_choice.choices)
	main.final_choice._unhandled_input(flow._accept())
	a.is_true(not main._ending.is_empty(), "no tag: the run resolves")
	a.is_true(flow._dismiss_until_restart(main), "no tag: the run reaches its last card")
	main._request_replay(1)
	a.equals(main.achievements.unlocked(), {}, "no tag: a whole run unlocks nothing")
	flow._shutdown(main)
	var next = flow._boot(a, root)
	if next == null:
		return
	a.equals(next.achievements.unlocked(), {}, "no tag: nothing after a reload either")
	a.equals(_arr(next.achievements.pending()), [], "no tag: nothing pending")
	flow._cleanup(next)
	a.is_true(not FileAccess.file_exists(root + "_achievements.json"), "no tag: no <root>_achievements.json")
	a.equals(_achievement_names(root), [], "no tag: no achievement file inside the save folder")
	a.equals(_achievement_names("user://"), before, "no tag: no achievement file appears anywhere in user://")


## Tag on: shift one played the way test_progress_code plays it, each
## moment checked as it lands.
func _events_in_play(a) -> void:
	var rt = RoundTrip.new()
	var root := "user://saves_test_ach_play_%d" % Time.get_ticks_usec()
	var file := root + "_achievements.json"
	var main = rt._boot(a, root)
	if main == null:
		return
	if not _has_tracker(a, main):
		rt._cleanup(main)
		return
	a.equals(String(main.achievements.file_path()), file, "configure_for_test puts the tracker's file beside the test's saves")
	a.equals(_ids(main), [], "a fresh player has nothing")
	a.is_true(not FileAccess.file_exists(file), "nothing unlocked, nothing written")
	main._dismiss_title()
	rt._read_every_line(main)
	a.equals(int(main.progress.furthest_milestone()), 1, "the shift has begun (BEGAN)")
	a.equals(_ids(main), [], "BEGAN unlocks nothing")
	a.is_true(rt._commit_next_action(main), "the first action commits")
	rt._read_every_line(main)
	a.equals(_ids(main), ["first_commit"], "the first COMMIT unlocks first_commit")
	a.is_true(FileAccess.file_exists(file), "...and the tracker's file is written")
	main.board_ui.show()
	a.equals(_ids(main), ["board_opened", "first_commit"], "opening the case board unlocks board_opened")
	main.board_ui.hide()
	ProgressCode.new()._work_and_file(a, main, rt)
	a.equals(int(main.progress.furthest_milestone()), 4, "shift one is filed (SHIFT1_FILED)")
	a.equals(_ids(main), ["board_opened", "first_commit", "shift_one_filed", "side_scene"],
		"the shift's side scene and its filing add side_scene and shift_one_filed, nothing else")
	a.equals(_arr(main.achievements.pending()), ["first_commit", "board_opened", "side_scene", "shift_one_filed"],
		"all pending, in the order they came (the default backend takes nothing)")
	var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	var disk_ids: Array = []
	if typeof(on_disk) == TYPE_DICTIONARY and typeof(on_disk.get("unlocked")) == TYPE_DICTIONARY:
		disk_ids = _sorted((on_disk["unlocked"] as Dictionary).keys())
	a.equals(disk_ids, _ids(main), "the file holds the same unlocks")
	var kept: Dictionary = main.achievements.unlocked()
	rt._shutdown(main)
	var next = rt._boot(a, root)
	if next == null:
		_remove(file)
		return
	a.equals(next.achievements.unlocked(), kept, "after a reload: the same unlocks, the same times")
	rt._cleanup(next)
	_remove(file)


## Tag on: four runs on one machine, four different endings. Each run adds
## its own ending; the replay asked from the first run's last card adds
## replay_shift; the fourth ending adds the whole set, and no id is counted
## twice or given a new time.
func _four_endings(a) -> void:
	var flow = EndingFlow.new()
	var root := "user://saves_test_ach_endings_%d" % Time.get_ticks_usec()
	var file := root + "_achievements.json"
	var choice_for := _choice_for_ending()
	a.equals(_sorted(choice_for.keys()), _sorted(ALL_ENDINGS), "content/endings.json maps a choice to each of the four endings")
	var plan := [["scapegoat", false], ["obedience", false], ["ruin", false], ["redirect", true]]
	var expected: Array = []
	var times: Dictionary = {}
	for step in plan.size():
		var ending := String(plan[step][0])
		var run_name := "run %d (%s)" % [step + 1, ending]
		var main = flow._boot(a, root)
		if main == null:
			_remove(file)
			return
		if not _has_tracker(a, main):
			flow._cleanup(main)
			_remove(file)
			return
		a.equals(main.achievements.unlocked(), times, "%s: the boot changes none of the earlier unlocks" % run_name)
		flow._reach_the_end(main, bool(plan[step][1]))
		flow._dismiss_until_choice(main)
		if main.final_choice == null or not main.final_choice.visible:
			a.is_true(false, "%s: the run reaches its decision" % run_name)
			flow._cleanup(main)
			_remove(file)
			return
		var index := -1
		for i in main.final_choice.choices.size():
			if String((main.final_choice.choices[i] as Dictionary).get("id", "")) == String(choice_for.get(ending, "?")):
				index = i
		a.is_true(index >= 0, "%s: the decision offers its choice" % run_name)
		main.final_choice.index = maxi(index, 0)
		main.final_choice._unhandled_input(flow._accept())
		a.equals(String(main._ending.get("id", "")), ending, "%s: the run ends there" % run_name)
		if step == 0:
			expected = ["first_commit", "side_scene"] + AT_THE_DECISION + ["ending_scapegoat"]
		else:
			expected.append("ending_" + ending)
		if step == 3:
			expected.append("all_endings")
			a.equals(_sorted(main.progress.endings_seen()), _sorted(ALL_ENDINGS), "%s: progress has seen all four endings" % run_name)
		a.equals(_ids(main), _sorted(expected), "%s: exactly these unlocked" % run_name)
		a.equals(_arr(main.achievements.pending()), expected, "%s: pending in unlock order, each id once" % run_name)
		a.is_true(flow._dismiss_until_restart(main), "%s: the run reaches its last card" % run_name)
		if step == 0:
			main._request_replay(2)
			expected.append("replay_shift")
			a.equals(_ids(main), _sorted(expected), "a replay asked from the last card unlocks replay_shift")
			# The replay itself is the hook under test; the next run starts from the title.
			main.progress.consume_replay_request()
		var now: Dictionary = main.achievements.unlocked()
		for id in times:
			a.equals(now.get(id), times[id], "%s: %s keeps the time it was first unlocked" % [run_name, id])
		times = now
		if step == plan.size() - 1:
			flow._cleanup(main)
		else:
			flow._shutdown(main)
	_remove(file)


## Tag on: a progress.json from an older build, no achievement file yet. The
## first boot counts what it proves; the next boot counts nothing twice.
func _derive_at_boot(a) -> void:
	var rt = RoundTrip.new()
	var root := "user://saves_test_ach_derive_%d" % Time.get_ticks_usec()
	var file := root + "_achievements.json"
	var progress_file := FileAccess.open(root + "_progress.json", FileAccess.WRITE)
	progress_file.store_string('{"endings_seen":["obedience"],"furthest":7,"last_run_pillars":[]}')
	progress_file.close()
	var main = rt._boot(a, root)
	if main == null:
		return
	if not _has_tracker(a, main):
		rt._cleanup(main)
		return
	a.equals(_ids(main), ["board_opened", "ending_obedience", "first_commit", "run_finished", "shift_one_filed", "shift_three_filed", "shift_two_filed"],
		"a player from an older build is counted from progress.json at the first boot")
	a.is_true(FileAccess.file_exists(file), "...and it is written")
	var kept: Dictionary = main.achievements.unlocked()
	rt._shutdown(main)
	var next = rt._boot(a, root)
	if next == null:
		_remove(file)
		return
	a.equals(next.achievements.unlocked(), kept, "the next boot counts nothing twice")
	rt._cleanup(next)
	_remove(file)


## Tag on: every released build's save opens whole, exactly as
## test_old_saves_open checks it with the tracker off.
func _old_saves_with_the_tracker_on(a) -> void:
	var file := OLD_SAVES_ROOT + "_achievements.json"
	_remove(file)
	OldSaves.new().run(Prefixed.new(a, "tracker on: "))
	_remove(file)


func _has_tracker(a, main) -> bool:
	var ok: bool = "achievements" in main and main.achievements != null
	a.is_true(ok, "Main carries an achievements tracker")
	if not ok:
		return false
	for method in ["unlocked", "pending", "file_path", "boot", "note_milestone", "note_commit", "note_ending", "note_replay"]:
		a.is_true(main.achievements.has_method(method), "Main's tracker answers %s()" % method)
		ok = ok and main.achievements.has_method(method)
	return ok


func _choice_for_ending() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ENDINGS_PATH))
	var out: Dictionary = {}
	if typeof(data) == TYPE_DICTIONARY and typeof(data.get("mapping")) == TYPE_DICTIONARY:
		for choice in data["mapping"]:
			out[String(data["mapping"][choice])] = String(choice)
	return out


## The names under `dir` (files and folders, one level) with "achiev" in them.
func _achievement_names(dir: String) -> Array:
	var out: Array = []
	if dir != "user://" and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		return out
	for name in DirAccess.get_files_at(dir):
		if String(name).to_lower().contains("achiev"):
			out.append(String(name))
	for name in DirAccess.get_directories_at(dir):
		if String(name).to_lower().contains("achiev"):
			out.append(String(name) + "/")
	out.sort()
	return out


func _ids(main) -> Array:
	var keys: Array = []
	for id in main.achievements.unlocked():
		keys.append(String(id))
	keys.sort()
	return keys


func _sorted(list: Variant) -> Array:
	var out := _arr(list)
	out.sort()
	return out


func _arr(value: Variant) -> Array:
	var out: Array = []
	if typeof(value) == TYPE_ARRAY:
		for item in value:
			out.append(item)
	return out


func _remove(path: String) -> void:
	for each in [path, path + ".tmp"]:
		if FileAccess.file_exists(each):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(each))
