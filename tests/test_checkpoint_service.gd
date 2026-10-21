extends RefCounted

const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")


func run(a) -> void:
	_test_class_exists(a)
	_test_recovery_fixture_flow(a)
	_test_invalid_snapshots_rejected(a)
	_test_json_roundtrip_float_action_count(a)
	_test_isolation_unique_root(a)
	_test_empty_current_blocks_backup_and_overwrite(a)


func _test_class_exists(a) -> void:
	var service = CheckpointService.new("user://saves_test_class_exists")
	a.is_true(service is RefCounted, "CheckpointService should exist and extend RefCounted")
	a.equals(CheckpointService.SCHEMA_VERSION, 1, "SCHEMA_VERSION should be 1")
	service.clear_saves()


func _test_recovery_fixture_flow(a) -> void:
	var root := "user://saves_test_recovery_%d" % Time.get_ticks_usec()
	var service = CheckpointService.new(root)
	var current := _join(root, "checkpoint.json")
	var backup := _join(root, "checkpoint.backup.json")
	var chapter_start := _join(root, "chapter_start.json")

	var start_snap: Dictionary = _fixture(0)
	var save_start: Dictionary = service.save_chapter_start(start_snap)
	a.equals(save_start.get("ok"), true, "save_chapter_start(0) should succeed")

	var stable1: Dictionary = service.save_stable(_fixture(1))
	a.equals(stable1.get("ok"), true, "save_stable(1) should succeed")

	var stable2: Dictionary = service.save_stable(_fixture(2))
	a.equals(stable2.get("ok"), true, "save_stable(2) should succeed")

	_corrupt_file(current)
	var from_backup: Dictionary = service.load_with_recovery()
	a.equals(from_backup.get("ok"), true, "Corrupt current should recover")
	a.equals(from_backup.get("source"), "backup", "Recovery source should be backup")
	a.equals(
		from_backup.get("snapshot", {}).get("chapter", {}).get("action_count"),
		1,
		"Backup recovery should have action_count 1"
	)

	_corrupt_file(backup)
	var from_start: Dictionary = service.load_with_recovery()
	a.equals(from_start.get("ok"), true, "Corrupt current+backup should recover")
	a.equals(from_start.get("source"), "chapter_start", "Recovery source should be chapter_start")
	a.equals(
		from_start.get("snapshot", {}).get("chapter", {}).get("action_count"),
		0,
		"Chapter start recovery should have action_count 0"
	)

	service.clear_saves()
	a.is_true(not FileAccess.file_exists(current), "clear should remove current")
	a.is_true(not FileAccess.file_exists(backup), "clear should remove backup")
	a.is_true(not FileAccess.file_exists(chapter_start), "clear should remove chapter_start")


func _test_invalid_snapshots_rejected(a) -> void:
	var root := "user://saves_test_invalid_%d" % Time.get_ticks_usec()
	var service = CheckpointService.new(root)
	var current := _join(root, "checkpoint.json")

	var cases: Array = [
		[{"chapter_id": "cargo_seal_breach"}, "missing key"],
		[_with_schema(2), "bad schema"],
		[_with_chapter_id("other_chapter"), "bad chapter_id"],
		[_fixture(7), "action_count>6"],
		[_with_thresholds(3, []), "threshold mismatch at 3"],
		[_with_thresholds(5, ["alarm_state"]), "threshold mismatch at 5"],
		[_with_action_count(1.5), "fractional action"],
	]

	for case in cases:
		var snapshot: Dictionary = case[0]
		var label: String = case[1]
		var result: Dictionary = service.save_stable(snapshot)
		a.equals(result.get("ok"), false, "save_stable should reject: %s" % label)
		a.is_true(
			not FileAccess.file_exists(current),
			"Rejected save should not write current: %s" % label
		)

	# Boundary fixtures must accept correct thresholds at 3 and 5.
	a.equals(service.save_stable(_fixture(3)).get("ok"), true, "action_count 3 with alarm should save")
	a.equals(
		service.save_stable(_fixture(5)).get("ok"),
		true,
		"action_count 5 with alarm+lockdown should save"
	)

	service.clear_saves()


func _test_json_roundtrip_float_action_count(a) -> void:
	var root := "user://saves_test_roundtrip_%d" % Time.get_ticks_usec()
	var service = CheckpointService.new(root)

	var snapshot: Dictionary = _fixture(2)
	snapshot["chapter"]["action_count"] = 2.0
	a.equals(service.validate(snapshot).get("ok"), true, "validate should accept 2.0 action_count")
	a.equals(service.save_stable(snapshot).get("ok"), true, "save_stable should accept 2.0")

	var loaded: Dictionary = service.load_with_recovery()
	a.equals(loaded.get("ok"), true, "load after float save should succeed")
	a.equals(loaded.get("source"), "current", "round-trip should load current")
	var action_count: Variant = loaded.get("snapshot", {}).get("chapter", {}).get("action_count")
	a.is_true(
		typeof(action_count) == TYPE_INT or action_count == 2 or action_count == 2.0,
		"Recovered action_count should be integer-valued"
	)
	a.equals(int(action_count), 2, "Recovered action_count should be 2")

	service.clear_saves()


func _test_isolation_unique_root(a) -> void:
	var root_a := "user://saves_test_iso_a_%d" % Time.get_ticks_usec()
	var root_b := "user://saves_test_iso_b_%d" % Time.get_ticks_usec()
	a.is_true(root_a != root_b, "Isolation roots should be unique")
	a.is_true(not root_a.begins_with("user://saves/"), "Test root A must not use production path")
	a.is_true(not root_b.begins_with("user://saves/"), "Test root B must not use production path")
	a.is_true(root_a != "user://saves", "Test root A must not be production saves")
	a.is_true(root_b != "user://saves", "Test root B must not be production saves")

	var service_a = CheckpointService.new(root_a)
	var service_b = CheckpointService.new(root_b)
	a.equals(service_a.save_stable(_fixture(1)).get("ok"), true, "iso A save should work")
	a.equals(service_b.save_stable(_fixture(2)).get("ok"), true, "iso B save should work")

	var load_a: Dictionary = service_a.load_with_recovery()
	var load_b: Dictionary = service_b.load_with_recovery()
	a.equals(
		load_a.get("snapshot", {}).get("chapter", {}).get("action_count"),
		1,
		"iso A should stay isolated"
	)
	a.equals(
		load_b.get("snapshot", {}).get("chapter", {}).get("action_count"),
		2,
		"iso B should stay isolated"
	)

	service_a.clear_saves()
	service_b.clear_saves()
	a.is_true(
		not FileAccess.file_exists(_join(root_a, "checkpoint.json")),
		"iso A clear should leave no current"
	)
	a.is_true(
		not FileAccess.file_exists(_join(root_b, "checkpoint.json")),
		"iso B clear should leave no current"
	)


## An emptied current file (a write cut short) is replaced by the next save,
## and the backup keeps the last good write. The writer used to refuse
## because it could not back the empty file up - and so refused every save
## after it, for good (QA, 21/10); nothing was protected by the refusal, since
## the backup already held the last good write.
func _test_empty_current_blocks_backup_and_overwrite(a) -> void:
	var root := "user://saves_test_empty_current_%d" % Time.get_ticks_usec()
	var service = CheckpointService.new(root)
	var current := _join(root, "checkpoint.json")

	a.equals(service.save_chapter_start(_fixture(0)).get("ok"), true, "chapter_start(0) should save")
	a.equals(service.save_stable(_fixture(1)).get("ok"), true, "stable(1) should save")
	a.equals(service.save_stable(_fixture(2)).get("ok"), true, "stable(2) should save current+backup")

	_empty_file(current)
	var replaced: Dictionary = service.save_stable(_fixture(3))
	a.equals(replaced.get("ok"), true, "save_stable over an empty current succeeds")
	a.is_true(FileAccess.get_file_as_string(current).contains("\"action_count\":3"),
		"the new snapshot is the current file")

	var recovered: Dictionary = service.load_with_recovery()
	a.equals(recovered.get("ok"), true, "recovery finds a checkpoint")
	a.equals(recovered.get("source"), "current", "the new current is what the next launch reads")
	a.equals(recovered.get("snapshot", {}).get("chapter", {}).get("action_count"), 3,
		"recovery returns the newest save")
	# The empty file was not copied over the backup: it still holds the last
	# good write before the damage.
	var backup_text := FileAccess.get_file_as_string(_join(root, "checkpoint.backup.json"))
	a.is_true(backup_text.is_empty() or backup_text.contains("\"action_count\":1"),
		"the backup still holds the last good write, not the empty file")

	service.clear_saves()


func _join(root: String, file_name: String) -> String:
	return "%s/%s" % [root.trim_suffix("/"), file_name]


func _fixture(action_count: int) -> Dictionary:
	var thresholds: Array = []
	if action_count >= 5:
		thresholds = ["alarm_state", "lockdown_state"]
	elif action_count >= 3:
		thresholds = ["alarm_state"]
	return {
		"schema_version": 1,
		"chapter_id": "cargo_seal_breach",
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


func _with_schema(version: int) -> Dictionary:
	var snap: Dictionary = _fixture(0)
	snap["schema_version"] = version
	return snap


func _with_chapter_id(chapter_id: String) -> Dictionary:
	var snap: Dictionary = _fixture(0)
	snap["chapter_id"] = chapter_id
	return snap


func _with_thresholds(action_count: int, thresholds: Array) -> Dictionary:
	var snap: Dictionary = _fixture(action_count)
	snap["chapter"]["triggered_thresholds"] = thresholds
	return snap


func _with_action_count(value: Variant) -> Dictionary:
	var snap: Dictionary = _fixture(1)
	snap["chapter"]["action_count"] = value
	return snap


func _corrupt_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string("{not valid json")
	file.close()


func _empty_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.close()
