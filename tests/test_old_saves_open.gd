extends RefCounted

## Every released build's save opens whole in this build (oss backlog 6;
## replaces the by-hand old-save check before each itch push, cont. 147).
##
## tests/fixtures/checkpoints/buildNN.json is the checkpoint.json that build
## NN's own source wrote (git archive of its commit in docs/store/builds.md;
## build 68 was never released): shift one, two COMMITs, the finds pinned,
## one pin refused, the player moved to (236, 300). A new released build adds
## its fixture here the same way.
##
## Each fixture is put down as a save, the game boots on it, and every field
## the old build wrote must come back as it wrote it: no recovery banner, no
## field lost, and only fields named in ADDED_SINCE may be new. The shift then
## goes on from the old save.

const RoundTrip := preload("res://tests/test_save_round_trip.gd")
const FIXTURES := "res://tests/fixtures/checkpoints"
const ROOT := "user://test_old_saves_open"
## Fields a later build began writing; a save from before them lacks them.
const ADDED_SINCE := {"player_at": 68}
## The released builds that must have a fixture (docs/store/builds.md).
const RELEASED := [66, 67, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 98, 99, 102, 103, 104, 105, 106, 107, 108, 109]


func run(a) -> void:
	var names: Array[String] = []
	for file_name in DirAccess.get_files_at(FIXTURES):
		if file_name.begins_with("build") and file_name.ends_with(".json"):
			names.append(file_name)
	names.sort()
	for build in RELEASED:
		a.is_true(names.has("build%d.json" % build), "a fixture of released build %d is kept" % build)
	for file_name in names:
		_opens_whole(a, file_name)


func _opens_whole(a, file_name: String) -> void:
	var build := int(file_name.trim_prefix("build").trim_suffix(".json"))
	var text := FileAccess.get_file_as_string("%s/%s" % [FIXTURES, file_name])
	var old: Variant = JSON.parse_string(text)
	a.is_true(typeof(old) == TYPE_DICTIONARY, "%s parses" % file_name)
	if typeof(old) != TYPE_DICTIONARY:
		return
	_wipe()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	var file := FileAccess.open(ROOT + "/checkpoint.json", FileAccess.WRITE)
	file.store_string(text)
	file.close()

	var rt = RoundTrip.new()
	var main = rt._boot(a, ROOT)
	if main == null:
		return
	a.is_true(main.recovery_notice == null or not main.recovery_notice.visible,
		"build %d's save: no recovery banner" % build)
	main._dismiss_title()
	rt._read_every_line(main)
	var now: Dictionary = main.make_snapshot()
	for key in (old as Dictionary).keys():
		a.equals(_canonical(now.get(key)), _canonical(old[key]),
			"build %d's save: field '%s' comes back as it was written" % [build, key])
	for key in now.keys():
		if (old as Dictionary).has(key):
			continue
		var since := int(ADDED_SINCE.get(String(key), 0))
		a.is_true(since > build, "build %d's save: field '%s' is new only if a later build added it" % [build, key])

	# The shift goes on from the old save, and the next save is whole.
	a.is_true(rt._commit_next_action(main), "build %d's save: the next action commits" % build)
	rt._read_every_line(main)
	a.equals(main.saves.save_stable(main.make_snapshot()).get("ok"), true, "build %d's save: the game saves again" % build)
	var resaved: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "/checkpoint.json"))
	a.is_true(typeof(resaved) == TYPE_DICTIONARY and int((resaved as Dictionary)["chapter"]["action_count"]) \
			== int(old["chapter"]["action_count"]) + 1,
		"build %d's save: the new save holds one action more" % build)
	rt._cleanup(main)  # clears the saves and frees Main
	_wipe()


## A value as JSON text with sorted keys, after one JSON round trip, so a live
## int and the float a parsed file holds read the same.
static func _canonical(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)), "", true)


func _wipe() -> void:
	var abs_root := ProjectSettings.globalize_path(ROOT)
	if DirAccess.dir_exists_absolute(abs_root):
		for f in DirAccess.get_files_at(ROOT):
			DirAccess.remove_absolute(abs_root + "/" + f)
	for extra in [ROOT + "_settings.json", ROOT + "_progress.json"]:
		if FileAccess.file_exists(extra):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(extra))
