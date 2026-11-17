extends RefCounted

## The achievement tracker on its own (batch 33; written by Claude from
## SPEC-ACHIEVEMENTS.md before Cursor ran, never shown to Cursor).
##
## Off unless the game runs with the epic_achievements feature tag: then it
## opens no file, writes none and asks no backend. On (a test sets forced to
## 1): every condition unlocks exactly its ids, each once, with its unix time;
## user://achievements.json (schema_version, unlocked, pending) survives a new
## tracker, a missing or damaged file reads as nothing and the next write is
## whole; a backend that says no keeps the id pending and hears it again at
## the next boot; at boot the tracker counts what progress.json already
## proves, and it never writes progress.json itself.

const TRACKER_PATH := "res://scripts/app/achievement_tracker.gd"
const ProgressService := preload("res://scripts/app/progress_service.gd")
const ChapterStateScript := preload("res://scripts/core/chapter_state.gd")
const InteractionResultScript := preload("res://scripts/core/interaction_result.gd")
const CH1 := "res://content/chapter_1.json"
const CH2 := "res://content/chapter_2.json"
const CHAPTERS_PATH := "res://content/chapters.json"
const ROOT := "user://test_achievement_tracker"
const ENDINGS := ["obedience", "scapegoat", "ruin", "redirect"]
const METHODS := ["boot", "set_backend", "note_milestone", "note_commit", "note_ending", "note_replay",
	"flush_pending", "unlocked", "pending", "file_path"]
const AT_SEVEN := ["first_commit", "board_opened", "shift_one_filed", "shift_two_filed", "shift_three_filed", "run_finished"]
## A list of the test's own, to show the ids and their conditions come from
## the list file and from nowhere else.
const PROBE_LIST := """{"achievements": [
	{"id": "probe_commit", "condition": {"kind": "milestone", "milestone": 2}},
	{"id": "probe_teleport", "condition": {"kind": "teleport"}},
	{"id": "Probe Bad Id", "condition": {"kind": "milestone", "milestone": 2}},
	{"id": "probe_commit", "condition": {"kind": "replay"}},
	{"id": "probe_nothing"},
	{"id": "probe_two", "condition": {"kind": "all_endings", "endings": ["alpha", "beta"]}},
	{"id": "probe_alpha", "condition": {"kind": "ending", "ending": "alpha"}}
]}"""


## Answers every offer with `answer`, and remembers what it was offered.
class Backend:
	extends RefCounted
	var answer: Variant = false
	var asked: Array = []

	func _init(value: Variant = false) -> void:
		answer = value

	func unlock(id: String) -> Variant:
		asked.append(id)
		return answer


## Takes only the ids it was given.
class Picky:
	extends RefCounted
	var takes: Array = []
	var asked: Array = []

	func _init(ids: Array) -> void:
		takes = ids

	func unlock(id: String) -> bool:
		asked.append(id)
		return takes.has(id)


## Reads the tracker's file at the moment it is asked, and takes everything.
class FileSpy:
	extends RefCounted
	var path := ""
	var on_disk: Array = []

	func _init(file: String) -> void:
		path = file

	func unlock(id: String) -> bool:
		var ok := false
		if FileAccess.file_exists(path):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(data) == TYPE_DICTIONARY and typeof(data.get("unlocked")) == TYPE_DICTIONARY \
					and typeof(data.get("pending")) == TYPE_ARRAY:
				ok = (data["unlocked"] as Dictionary).has(id) and (data["pending"] as Array).has(id)
		on_disk.append(ok)
		return true


var Tracker = null
var _stamp := 0
var _made: Array = []


func run(a) -> void:
	a.is_true(ResourceLoader.exists(TRACKER_PATH), "scripts/app/achievement_tracker.gd exists")
	if not ResourceLoader.exists(TRACKER_PATH):
		return
	Tracker = load(TRACKER_PATH)
	_stamp = Time.get_ticks_usec()
	if _shape(a):
		_inert(a)
		Tracker.set("forced", 1)
		_each_condition(a)
		_once(a)
		_persistence(a)
		_missing_and_corrupt(a)
		_list_is_the_source(a)
		_backend(a)
		_derive(a)
	Tracker.set("forced", -1)
	_source(a)
	_wipe()


## The names the spec fixes, before anything is called on them.
func _shape(a) -> bool:
	var constants: Dictionary = (Tracker as Script).get_script_constant_map()
	for pair in [["FEATURE", "epic_achievements"], ["DEFAULT_PATH", "user://achievements.json"],
			["LIST_PATH", "res://data/achievements.json"], ["SCHEMA_VERSION", 1]]:
		a.equals(constants.get(pair[0]), pair[1], "the tracker's %s is the spec's" % pair[0])
	var forced: Variant = Tracker.get("forced")
	a.is_true(typeof(forced) == TYPE_INT, "static var forced: int exists")
	a.equals(forced, -1, "forced starts at -1 (ask OS.has_feature)")
	var names: Array = []
	var init_args := -1
	for method in (Tracker as Script).get_script_method_list():
		names.append(String(method.get("name", "")))
		if String(method.get("name", "")) == "_init":
			init_args = (method.get("args", []) as Array).size()
	a.is_true(names.has("enabled"), "static func enabled() exists")
	a.is_true(init_args < 0 or init_args >= 2, "_init(path, list_path) takes both (%d)" % init_args)
	var probe = Tracker.new(_path("shape"))
	var ok: bool = typeof(forced) == TYPE_INT and names.has("enabled") and (init_args < 0 or init_args >= 2)
	for method in METHODS:
		a.is_true(probe.has_method(method), "the tracker answers %s()" % method)
		ok = ok and probe.has_method(method)
	return ok


## Off: no tag (the test runner carries none), or forced to 0. A file on disk
## is not read, no file is made, no backend is asked, nothing unlocks.
func _inert(a) -> void:
	a.equals(OS.has_feature("epic_achievements"), false, "the test runner carries no epic_achievements tag")
	Tracker.set("forced", -1)
	a.equals(Tracker.enabled(), false, "no tag: the tracker is off")
	Tracker.set("forced", 0)
	a.equals(Tracker.enabled(), false, "forced 0: off")
	Tracker.set("forced", 1)
	a.equals(Tracker.enabled(), true, "forced 1: on")
	var everything = _progress("inert", '{"endings_seen": ["obedience", "scapegoat", "ruin", "redirect"], "furthest": 7, "last_run_pillars": []}')
	for value in [-1, 0]:
		Tracker.set("forced", value)
		var at: String = "forced %d" % value
		var path := _path("inert_file_%d" % (value + 1))
		var text := '{"schema_version": 1, "unlocked": {"first_commit": 1700000000}, "pending": ["first_commit"]}'
		_write(path, text)
		var quiet := _path("inert_none_%d" % (value + 1))
		var spy = Backend.new(true)
		var t = Tracker.new(path)
		t.set_backend(spy)
		var u = Tracker.new(quiet)
		u.set_backend(spy)
		for tracker in [t, u]:
			tracker.boot(everything)
			tracker.note_milestone(7)
			tracker.note_commit(_event(CH1, "pull_berth_receipt"))
			tracker.note_ending("redirect", ENDINGS)
			tracker.note_replay(1)
			tracker.flush_pending()
		a.equals(t.unlocked(), {}, "%s: a file on disk is not read" % at)
		a.equals(_arr(t.pending()), [], "%s: nothing pending" % at)
		a.equals(FileAccess.get_file_as_string(path), text, "%s: the file on disk is not written" % at)
		a.is_true(not FileAccess.file_exists(quiet), "%s: no file appears" % at)
		a.is_true(not FileAccess.file_exists(path + ".tmp") and not FileAccess.file_exists(quiet + ".tmp"), "%s: no .tmp either" % at)
		a.equals(spy.asked, [], "%s: the backend is never asked" % at)
		a.equals(u.unlocked(), {}, "%s: nothing unlocked" % at)
	# The default file, no arguments at all.
	Tracker.set("forced", -1)
	var default_path := "user://achievements.json"
	var existed := FileAccess.file_exists(default_path)
	var before := FileAccess.get_file_as_string(default_path) if existed else ""
	var plain = Tracker.new()
	a.equals(String(plain.file_path()), default_path, "with no path the file is user://achievements.json")
	plain.boot(everything)
	plain.note_milestone(2)
	a.equals(FileAccess.file_exists(default_path), existed, "no tag: user://achievements.json is neither made nor removed")
	if existed:
		a.equals(FileAccess.get_file_as_string(default_path), before, "no tag: ...nor changed")


## On: each call unlocks exactly its ids; one call's ids come in the list's
## order, calls in the order they are made.
func _each_condition(a) -> void:
	var milestones := [
		[0, []], [1, []], [2, ["first_commit"]], [3, ["board_opened"]],
		[4, ["first_commit", "board_opened", "shift_one_filed"]],
		[5, ["first_commit", "board_opened", "shift_one_filed", "shift_two_filed"]],
		[6, ["first_commit", "board_opened", "shift_one_filed", "shift_two_filed", "shift_three_filed"]],
		[7, AT_SEVEN],
		[8, []], [-1, []], [99, []],
	]
	for row in milestones:
		var value := int(row[0])
		var each = _fresh("milestone_%d" % (value + 100))
		each.note_milestone(value)
		a.equals(_ids(each), _sorted(row[1]), "note_milestone(%d) unlocks exactly %s" % [value, str(row[1])])
		a.equals(_arr(each.pending()), _arr(row[1]), "note_milestone(%d): in the list's order" % value)

	var t = _fresh("commit_side")
	t.note_commit(_event(CH1, "pull_berth_receipt"))
	a.equals(_ids(t), ["side_scene"], "a side scene's commit unlocks side_scene")
	t = _fresh("commit_duty")
	t.note_commit(_event(CH1, "log_seal"))
	t.note_commit(_event(CH1, "read_seal_lamp"))
	t.note_commit(_event(CH1, "submit_report"))
	a.equals(_ids(t), [], "a duty's commit, a free read and the report unlock nothing")
	t = _fresh("commit_refused")
	t.note_commit(_event(CH1, "pull_berth_receipt", 2))
	a.equals(_ids(t), [], "a refused commit (its error set) unlocks nothing, side flag or not")
	t = _fresh("commit_junk")
	t.note_commit({})
	t.note_commit({"error": "", "set_flags": "side_channel_spent"})
	t.note_commit({"error": "", "set_flags": [7, null]})
	a.equals(_ids(t), [], "an event with no or broken set_flags unlocks nothing")
	var sides := 0
	for path in _chapter_paths():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		for action in (data as Dictionary).get("interactions", []):
			if not ((action as Dictionary).get("set", []) as Array).has("side_channel_spent"):
				continue
			sides += 1
			var one = _fresh("side_%d" % sides)
			one.note_commit(_event(path, String(action.get("id", ""))))
			a.equals(_ids(one), ["side_scene"], "%s %s: its commit unlocks side_scene" % [path.get_file(), String(action.get("id", ""))])
	a.equals(sides, 6, "two side scenes in each of the three shifts were tried")

	for index in [0, 1, 2]:
		t = _fresh("replay_%d" % index)
		t.note_replay(index)
		a.equals(_ids(t), ["replay_shift"], "note_replay(%d) unlocks replay_shift" % index)
	t = _fresh("replay_none")
	t.note_replay(-1)
	a.equals(_ids(t), [], "note_replay(-1) unlocks nothing")

	var all_five := ["all_endings", "ending_obedience", "ending_redirect", "ending_ruin", "ending_scapegoat"]
	var endings := [
		["scapegoat", ["scapegoat"], ["ending_scapegoat"]],
		["ruin", ["obedience", "ruin"], ["ending_obedience", "ending_ruin"]],
		["ruin", ["ruin", "ruin"], ["ending_ruin"]],
		["redirect", ENDINGS, all_five],
		["ruin", ["obedience", "scapegoat", "redirect"], all_five],
		["redirect", [], ["ending_redirect"]],
		["record", ["record"], []],
		["", [], []],
		["", ["scapegoat"], ["ending_scapegoat"]],
	]
	for i in endings.size():
		var e: Array = endings[i]
		t = _fresh("ending_%d" % i)
		t.note_ending(String(e[0]), e[1])
		a.equals(_ids(t), e[2], "note_ending('%s', %s) unlocks exactly %s" % [e[0], str(e[1]), str(e[2])])

	t = _fresh("mixed")
	t.note_milestone(2)
	t.note_commit(_event(CH2, "press_rask"))
	t.note_replay(0)
	t.note_ending("ruin", ["ruin"])
	a.equals(_arr(t.pending()), ["first_commit", "side_scene", "replay_shift", "ending_ruin"], "calls unlock in the order they are made")


## Once: the time is the unlock's, nothing repeats - no second offer, no
## second time, no write (Main notes FIRST_COMMIT at every commit).
func _once(a) -> void:
	var spy = Backend.new(false)
	var path := _path("once")
	var t = Tracker.new(path)
	t.set_backend(spy)
	var t0 := _now()
	t.note_milestone(2)
	var t1 := _now()
	var when: Variant = t.unlocked().get("first_commit")
	a.is_true(typeof(when) == TYPE_INT, "the time is an int (%s)" % type_string(typeof(when)))
	a.is_true(typeof(when) == TYPE_INT and int(when) >= t0 and int(when) <= t1,
		"the time is the unix time of the unlock (%s in %d..%d)" % [str(when), t0, t1])
	a.equals(spy.asked, ["first_commit"], "the backend is offered it once, at the unlock")
	var data: Variant = _read(path)
	a.is_true(typeof(data) == TYPE_DICTIONARY, "the file is written")
	if typeof(data) != TYPE_DICTIONARY:
		return
	a.equals(_sorted((data as Dictionary).keys()), ["pending", "schema_version", "unlocked"], "the file holds schema_version, unlocked and pending")
	a.is_true(_whole(data.get("schema_version")) and int(data["schema_version"]) == 1, "schema_version 1")
	a.is_true(typeof(data.get("unlocked")) == TYPE_DICTIONARY and _whole((data["unlocked"] as Dictionary).get("first_commit"))
		and int(data["unlocked"]["first_commit"]) == int(when), "unlocked holds the id and its time")
	a.equals(_arr(data.get("pending")), ["first_commit"], "pending holds it: the default backend took nothing")
	a.is_true(not FileAccess.file_exists(path + ".tmp"), "no .tmp is left behind")
	# The same data in someone else's layout: a write by the tracker would put its own text back.
	var marked := JSON.stringify(data, "\t")
	_write(path, marked)
	for _i in 3:
		t.note_milestone(2)
	t.note_milestone(1)
	t.note_milestone(0)
	t.note_commit(_event(CH1, "log_seal"))
	t.note_ending("record", ["record"])
	t.note_replay(-1)
	a.equals(FileAccess.get_file_as_string(path), marked, "an unlock already on record writes nothing")
	a.equals(spy.asked, ["first_commit"], "...asks the backend nothing")
	a.equals(t.unlocked().get("first_commit"), when, "...and keeps the first time")
	t.note_milestone(3)
	a.equals(spy.asked, ["first_commit", "board_opened"], "a new unlock offers itself, not what is still pending")
	a.is_true(FileAccess.get_file_as_string(path) != marked, "a new unlock writes the file")
	a.equals(_arr(t.pending()), ["first_commit", "board_opened"], "pending in unlock order")


## A new tracker on the same file: the same unlocks, times and pending list,
## with or without boot().
func _persistence(a) -> void:
	var path := _path("persist")
	var t = Tracker.new(path)
	t.note_milestone(5)
	t.note_replay(1)
	t.note_commit(_event(CH2, "trace_return_line"))
	var kept: Dictionary = t.unlocked()
	var waiting: Array = _arr(t.pending())
	a.equals(kept.size(), 6, "four milestone ids, the replay and the side scene")
	var again = Tracker.new(path)
	a.equals(again.unlocked(), kept, "a new tracker reads the same unlocks and times, before any boot()")
	a.equals(_arr(again.pending()), waiting, "...and the same pending list, in order")
	for id in again.unlocked():
		a.equals(typeof(again.unlocked()[id]), TYPE_INT, "%s: its time reads back as an int" % id)
	var third = Tracker.new(path)
	third.boot(null)
	a.equals(third.unlocked(), kept, "boot(null) keeps them")
	a.equals(_arr(third.pending()), waiting, "...and the default backend leaves them pending")


## Missing or damaged: nothing unlocked, no crash, and the next write is a
## whole file. A whole file with bad entries keeps only the good ones.
func _missing_and_corrupt(a) -> void:
	var path := _path("missing")
	var t = Tracker.new(path)
	a.equals(t.unlocked(), {}, "no file: nothing unlocked")
	a.equals(_arr(t.pending()), [], "no file: nothing pending")
	t.boot(null)
	a.is_true(not FileAccess.file_exists(path), "no file and nothing to unlock: nothing is written")
	t.note_milestone(2)
	_whole_after(a, path, "no file")
	var broken := [
		"", "{", "not json", "[]", "null", "42", "\"text\"",
		'{"schema_version": 2, "unlocked": {"first_commit": 1700000000}, "pending": []}',
		'{"unlocked": {"first_commit": 1700000000}, "pending": []}',
		'{"schema_version": "1", "unlocked": {"first_commit": 1700000000}, "pending": []}',
		'{"schema_version": 1, "unlocked": [], "pending": []}',
		'{"schema_version": 1, "unlocked": "first_commit"}',
	]
	for i in broken.size():
		var damaged := _path("corrupt_%d" % i)
		_write(damaged, String(broken[i]))
		var c = Tracker.new(damaged)
		var label := "damaged file %d (%s)" % [i, String(broken[i]).left(40)]
		a.equals(c.unlocked(), {}, "%s: nothing unlocked" % label)
		a.equals(_arr(c.pending()), [], "%s: nothing pending" % label)
		c.boot(null)
		c.note_milestone(2)
		_whole_after(a, damaged, label)

	var mixed := _path("mixed_entries")
	_write(mixed, '{"schema_version": 1, "unlocked": {"first_commit": 1700000000, "not_an_id": 1700000000, "board_opened": "yesterday", "side_scene": -5, "run_finished": 1700000000.5, "replay_shift": null}, "pending": ["first_commit", "first_commit", "not_an_id", "board_opened", 7]}')
	var m = Tracker.new(mixed)
	a.equals(m.unlocked(), {"first_commit": 1700000000}, "only a listed id with a whole, non-negative time is kept")
	a.equals(_arr(m.pending()), ["first_commit"], "pending keeps unlocked ids once each, in file order")
	var floats := _path("float_numbers")
	_write(floats, '{"schema_version": 1.0, "unlocked": {"first_commit": 1700000000.0}, "pending": []}')
	var f = Tracker.new(floats)
	a.equals(f.unlocked(), {"first_commit": 1700000000}, "1.0 is version 1, and a whole float time is that int")
	a.equals(_arr(f.pending()), [], "an empty pending list: the backend took them")
	var no_list := _path("no_pending")
	_write(no_list, '{"schema_version": 1, "unlocked": {"first_commit": 1700000000, "board_opened": 1700000001}}')
	a.equals(_arr(Tracker.new(no_list).pending()), ["first_commit", "board_opened"],
		"no pending list: every unlocked id is offered again (twice does no harm, never does)")
	var bad_list := _path("bad_pending")
	_write(bad_list, '{"schema_version": 1, "unlocked": {"first_commit": 1700000000}, "pending": "first_commit"}')
	a.equals(_arr(Tracker.new(bad_list).pending()), ["first_commit"], "a pending that is not a list: the same")
	m.note_milestone(3)
	var after: Variant = _read(mixed)
	a.is_true(typeof(after) == TYPE_DICTIONARY and typeof(after.get("unlocked")) == TYPE_DICTIONARY
		and _whole((after["unlocked"] as Dictionary).get("first_commit")) and int(after["unlocked"]["first_commit"]) == 1700000000
		and _sorted((after["unlocked"] as Dictionary).keys()) == ["board_opened", "first_commit"],
		"the next write keeps the good entry's time and drops the bad ones")


## The ids and their conditions come from the list file: no list, nothing
## unlocks and nothing is written; a list of the test's own is followed,
## its bad entries skipped.
func _list_is_the_source(a) -> void:
	var nothing_path := _path("no_list")
	var none = Tracker.new(nothing_path, "res://data/no_such_list.json")
	none.boot(_progress("no_list", '{"endings_seen": ["redirect"], "furthest": 7}'))
	none.note_milestone(7)
	none.note_ending("redirect", ENDINGS)
	none.note_replay(0)
	none.note_commit(_event(CH1, "pull_berth_receipt"))
	a.equals(none.unlocked(), {}, "no list: nothing can unlock")
	a.is_true(not FileAccess.file_exists(nothing_path), "no list: no file is written")
	var list_path := _path("probe_list")
	_write(list_path, PROBE_LIST)
	var p = Tracker.new(_path("probe"), list_path)
	p.note_milestone(2)
	a.equals(_ids(p), ["probe_commit"], "the list's own milestone entry unlocks; a bad id is skipped")
	p.note_replay(0)
	a.equals(_ids(p), ["probe_commit"], "a later entry with an id already listed is skipped")
	p.note_ending("alpha", ["alpha"])
	a.equals(_ids(p), ["probe_alpha", "probe_commit"], "the list's ending entry unlocks")
	p.note_ending("beta", ["alpha", "beta"])
	a.equals(_ids(p), ["probe_alpha", "probe_commit", "probe_two"], "the set entry asks for exactly its own endings")
	p.note_commit(_event(CH1, "pull_berth_receipt"))
	p.note_milestone(7)
	a.equals(_ids(p), ["probe_alpha", "probe_commit", "probe_two"], "a kind the list does not hold unlocks nothing")


## The backend: only a bool true takes an id; a refused id stays pending and
## is offered again at the next boot, once; boot offers what was pending
## before it counts anything new.
func _backend(a) -> void:
	var yes = Backend.new(true)
	var t = _fresh("accept", yes)
	t.note_milestone(2)
	a.equals(yes.asked, ["first_commit"], "the backend is asked at the unlock")
	a.equals(_arr(t.pending()), [], "taken: not pending")
	a.equals(_pending_on_disk(t.file_path()), [], "taken: not pending on disk")
	a.is_true(t.unlocked().has("first_commit"), "taken: still unlocked")
	var no = Backend.new(false)
	t = _fresh("refuse", no)
	t.note_milestone(2)
	a.equals(_arr(t.pending()), ["first_commit"], "refused: pending")
	a.equals(_pending_on_disk(t.file_path()), ["first_commit"], "refused: pending on disk")
	var odd_answers: Array = [null, 1, "yes", {}]
	for i in odd_answers.size():
		var odd = Backend.new(odd_answers[i])
		t = _fresh("odd_%d" % i, odd)
		t.note_milestone(2)
		a.equals(_arr(t.pending()), ["first_commit"], "an answer of %s is not a yes" % str(odd_answers[i]))
	t = _fresh("no_method")
	t.set_backend(RefCounted.new())
	t.note_milestone(2)
	a.equals(_arr(t.pending()), ["first_commit"], "a backend with no unlock() takes nothing")
	t = _fresh("null_backend")
	t.set_backend(Backend.new(true))
	t.set_backend(null)
	t.note_milestone(2)
	a.equals(_arr(t.pending()), ["first_commit"], "set_backend(null) puts back the default, which takes nothing")

	var spy_path := _path("spy")
	var spy = FileSpy.new(spy_path)
	t = Tracker.new(spy_path)
	t.set_backend(spy)
	t.note_milestone(4)
	a.equals(spy.on_disk, [true, true, true], "each id is on disk, unlocked and pending, before the backend is asked")
	a.equals(_arr(t.pending()), [], "...and leaves pending once taken")

	var picky = Picky.new(["board_opened"])
	t = _fresh("picky", picky)
	t.note_milestone(4)
	a.equals(picky.asked, ["first_commit", "board_opened", "shift_one_filed"], "one call offers its ids in the list's order")
	a.equals(_arr(t.pending()), ["first_commit", "shift_one_filed"], "only the refused stay pending")

	var three := ["first_commit", "board_opened", "shift_one_filed"]
	var retry := _path("retry")
	var first = Tracker.new(retry)
	first.set_backend(Backend.new(false))
	first.note_milestone(4)
	var second = Tracker.new(retry)
	var b2 = Backend.new(false)
	second.set_backend(b2)
	second.boot(null)
	a.equals(b2.asked, three, "the next boot offers every pending id once, in order")
	a.equals(_arr(second.pending()), three, "refused again: still pending")
	var third = Tracker.new(retry)
	var b3 = Backend.new(true)
	third.set_backend(b3)
	third.boot(null)
	a.equals(b3.asked, three, "a later boot offers them again")
	a.equals(_arr(third.pending()), [], "taken at last: nothing pending")
	a.equals(_pending_on_disk(retry), [], "...on disk too")
	var fourth = Tracker.new(retry)
	var b4 = Backend.new(true)
	fourth.set_backend(b4)
	fourth.boot(null)
	a.equals(b4.asked, [], "nothing pending: nothing offered")
	a.equals(_ids(fourth), _sorted(three), "the unlocks stay")

	t = _fresh("flush")
	t.note_milestone(2)
	var late = Backend.new(true)
	t.set_backend(late)
	a.equals(late.asked, [], "set_backend offers nothing by itself")
	t.flush_pending()
	a.equals(late.asked, ["first_commit"], "flush_pending offers what is pending")
	a.equals(_arr(t.pending()), [], "...and drops what is taken")
	t.flush_pending()
	a.equals(late.asked, ["first_commit"], "a second flush has nothing to offer")

	var order := _path("boot_order")
	var before = Tracker.new(order)
	before.note_milestone(2)
	var at_boot = Tracker.new(order)
	var b5 = Backend.new(false)
	at_boot.set_backend(b5)
	at_boot.boot(_progress("furthest_3", '{"endings_seen": [], "furthest": 3}'))
	a.equals(b5.asked, ["first_commit", "board_opened"], "boot offers what was pending, then each new unlock, each once")


## Boot counts what progress.json already proves - as every released build
## wrote it - and nothing else; it never writes progress.json, and a second
## boot changes nothing.
func _derive(a) -> void:
	var milestones_and_end := ["board_opened", "first_commit", "run_finished", "shift_one_filed", "shift_three_filed", "shift_two_filed"]
	var cases := [
		['{"endings_seen": [], "furthest": 0, "last_run_pillars": []}', []],
		['{"endings_seen": [], "furthest": 1}', []],
		['{"endings_seen": [], "furthest": 2}', ["first_commit"]],
		['{"endings_seen": [], "furthest": 3}', ["board_opened"]],
		['{"endings_seen": [], "furthest": 5, "last_run_pillars": []}', ["board_opened", "first_commit", "shift_one_filed", "shift_two_filed"]],
		['{"endings_seen": ["redirect"], "furthest": 7, "last_run_pillars": [{"chapter_id": "a", "is_canonical": true}], "code_salt": 321}',
			_sorted(milestones_and_end + ["ending_redirect"])],
		['{"endings_seen": ["obedience", "ruin"], "last_run_pillars": []}', _sorted(milestones_and_end + ["ending_obedience", "ending_ruin"])],
		['{"endings_seen": ["obedience", "scapegoat", "ruin", "redirect"], "furthest": 7}',
			_sorted(milestones_and_end + ["all_endings", "ending_obedience", "ending_redirect", "ending_ruin", "ending_scapegoat"])],
		['{"endings_seen": ["record"], "furthest": 4}', milestones_and_end],
		['{"endings_seen": "redirect", "furthest": "x"}', []],
		['{', []],
	]
	for i in cases.size():
		var text := String(cases[i][0])
		var progress_path := _path("progress_derive_%d" % i)
		_write(progress_path, text)
		var progress = ProgressService.new(progress_path)
		progress.load_progress()
		var t = _fresh("derive_%d" % i)
		var t0 := _now()
		t.boot(progress)
		var t1 := _now()
		var label := "progress.json %s" % text.left(70)
		a.equals(_ids(t), cases[i][1], "%s: boot counts exactly %s" % [label, str(cases[i][1])])
		for id in t.unlocked():
			var when: Variant = t.unlocked()[id]
			a.is_true(typeof(when) == TYPE_INT and int(when) >= t0 and int(when) <= t1, "%s: %s has the boot's time" % [label, id])
		a.equals(FileAccess.get_file_as_string(progress_path), text, "%s: progress.json is not written (no code_salt(), no save)" % label)
		var kept: Dictionary = t.unlocked()
		var again = Tracker.new(t.file_path())
		again.boot(progress)
		a.equals(again.unlocked(), kept, "%s: a second boot changes nothing" % label)
	var none = _fresh("derive_null")
	none.boot(null)
	a.equals(none.unlocked(), {}, "boot(null) counts nothing")
	var side = _fresh("derive_no_side")
	side.boot(_progress("everything", '{"endings_seen": ["obedience", "scapegoat", "ruin", "redirect"], "furthest": 7}'))
	a.is_true(not side.unlocked().has("side_scene") and not side.unlocked().has("replay_shift"),
		"progress.json does not prove a side scene or a replay: those come from play only")


## The source: no interface text, no UI, no network, no timer, no write to
## the game's own files, the tag read through OS.has_feature.
func _source(a) -> void:
	var raw := FileAccess.get_file_as_string(TRACKER_PATH)
	var code := _code_only(raw)
	a.is_true(code.contains("extends RefCounted"), "the tracker is a RefCounted: no node, no tree, nothing drawn")
	a.is_true(RegEx.create_from_string("#\\s*i18n").search(raw) == null, "no '# i18n' mark")
	a.is_true(RegEx.create_from_string("(?<![A-Za-z0-9_.])tr(_n)?\\(").search(code) == null, "no tr(): its words are no interface string")
	a.is_true(not raw.contains("create_timer("), "no create_timer( anywhere (tests/test_timed_beats.gd)")
	for word in ["TranslationServer", "push_error(", "add_child(", "get_tree(", "HTTPRequest", "HTTPClient", "StreamPeer",
			"PacketPeer", "WebSocket", "JavaScriptBridge", "shell_open", "OS.execute", "Engine.get_singleton", "class_name"]:
		a.is_true(not code.contains(word), "the tracker does not use %s" % word)
	for word in ["save_progress(", "record_milestone(", "record_ending(", "record_completion_code(", "request_replay(",
			"consume_replay_request(", "code_salt(", "save_stable(", "clear_saves(", "save_settings(",
			"checkpoint", "settings.json", "progress.json"]:
		a.is_true(not code.contains(word), "the tracker never touches the game's own files (%s)" % word)
	a.is_true(code.contains("\"epic_achievements\""), "the tag it reads is epic_achievements")
	a.is_true(code.contains("OS.has_feature("), "...through OS.has_feature")


func _whole_after(a, path: String, label: String) -> void:
	var data: Variant = _read(path)
	a.is_true(typeof(data) == TYPE_DICTIONARY, "%s: the next write is a whole JSON object" % label)
	if typeof(data) != TYPE_DICTIONARY:
		return
	a.equals(_sorted((data as Dictionary).keys()), ["pending", "schema_version", "unlocked"], "%s: ...with its three keys" % label)
	a.is_true(_whole(data.get("schema_version")) and int(data["schema_version"]) == 1, "%s: ...schema_version 1" % label)
	a.is_true(typeof(data.get("unlocked")) == TYPE_DICTIONARY and _sorted((data["unlocked"] as Dictionary).keys()) == ["first_commit"],
		"%s: ...unlocked holds first_commit alone" % label)
	a.equals(_arr(data.get("pending")), ["first_commit"], "%s: ...and pending holds it" % label)


## A commit's event as the game makes it (ChapterState.apply_interaction):
## `times` applies the same action again, which the shift refuses.
func _event(chapter_path: String, interaction_id: String, times: int = 1) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(chapter_path))
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	for action in (data as Dictionary).get("interactions", []):
		if String((action as Dictionary).get("id", "")) != interaction_id:
			continue
		var state = ChapterStateScript.new()
		state.configure((data as Dictionary).get("thresholds", []), int((data as Dictionary).get("action_budget", 7)))
		var event: Dictionary = {}
		for _i in times:
			event = state.apply_interaction(InteractionResultScript.from_content(action))
		return event
	return {}


func _chapter_paths() -> Array:
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTERS_PATH))
	var out: Array = []
	if typeof(listed) == TYPE_DICTIONARY:
		for path in (listed as Dictionary).get("chapters", []):
			out.append(String(path))
	return out


func _progress(name: String, text: String):
	var path := _path("progress_" + name)
	_write(path, text)
	var progress = ProgressService.new(path)
	progress.load_progress()
	return progress


func _fresh(name: String, backend: Object = null):
	var t = Tracker.new(_path(name))
	if backend != null:
		t.set_backend(backend)
	return t


func _path(name: String) -> String:
	var path := "%s_%d_%s.json" % [ROOT, _stamp, name]
	if not _made.has(path):
		_made.append(path)
	return path


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	if not _made.has(path):
		_made.append(path)


func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _pending_on_disk(path: String) -> Array:
	var data: Variant = _read(path)
	if typeof(data) != TYPE_DICTIONARY:
		return ["<no file>"]
	return _arr(data.get("pending"))


func _wipe() -> void:
	for path in _made:
		for each in [String(path), String(path) + ".tmp"]:
			if FileAccess.file_exists(each):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(each))
	_made = []


func _ids(tracker) -> Array:
	var keys: Array = []
	for id in tracker.unlocked():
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


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _whole(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) != TYPE_FLOAT:
		return false
	return float(value) == floor(float(value))


## The source without its comments (a # outside a string ends the code on
## its line), so a comment that names a word is not taken for a use of it.
func _code_only(source: String) -> String:
	var out := PackedStringArray()
	for raw_line in source.split("\n"):
		var line: String = raw_line
		var kept := ""
		var quote := ""
		var i := 0
		while i < line.length():
			var c: String = line[i]
			if quote.is_empty():
				if c == "#":
					break
				if c == "\"" or c == "'":
					quote = c
			elif c == "\\":
				kept += c
				i += 1
				if i < line.length():
					kept += line[i]
				i += 1
				continue
			elif c == quote:
				quote = ""
			kept += c
			i += 1
		out.append(kept)
	return "\n".join(out)
