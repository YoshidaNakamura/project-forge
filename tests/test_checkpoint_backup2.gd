extends RefCounted

## Oss backlog item 16 (fault 7: losing a long player's progress). Writes
## already go through a temp file and a rename; what was left: the checkpoint
## kept one earlier stable write, so a damaged current plus a damaged backup
## sent the player back to the shift's start. Now a second backup keeps the
## write before that, saving the same state again does not push the history
## out, and a current file that is not a save (cut short, garbled) is never
## copied over a good backup.

const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")


func run(a) -> void:
	_test_three_saves_keep_two_earlier_ones(a)
	_test_the_second_backup_is_read_when_the_first_two_fail(a)
	_test_saving_the_same_state_again_keeps_the_history(a)
	_test_a_garbled_current_is_not_copied_over_the_backup(a)
	_test_the_chapter_is_peeked_from_the_second_backup(a)
	_test_clear_removes_the_second_backup(a)


func _test_three_saves_keep_two_earlier_ones(a) -> void:
	var root := _root("keep")
	var service = CheckpointService.new(root)
	for n in [1, 2, 3]:
		a.equals(service.save_stable(_fixture(n)).get("ok"), true, "save_stable(%d) succeeds" % n)
	a.equals(_action_in(root, "checkpoint.json"), 3, "The current file holds the newest save")
	a.equals(_action_in(root, "checkpoint.backup.json"), 2, "The backup holds the save before it")
	a.equals(_action_in(root, "checkpoint.backup2.json"), 1, "The second backup holds the save before that")
	a.equals(service.save_stable(_fixture(4)).get("ok"), true, "save_stable(4) succeeds")
	a.equals(_action_in(root, "checkpoint.json"), 4, "A fourth save: current 4")
	a.equals(_action_in(root, "checkpoint.backup.json"), 3, "...backup 3")
	a.equals(_action_in(root, "checkpoint.backup2.json"), 2, "...second backup 2")
	service.clear_saves()


func _test_the_second_backup_is_read_when_the_first_two_fail(a) -> void:
	var root := _root("recover")
	var service = CheckpointService.new(root)
	a.equals(service.save_chapter_start(_fixture(0)).get("ok"), true, "save_chapter_start(0) succeeds")
	for n in [1, 2, 3]:
		service.save_stable(_fixture(n))
	_write(root, "checkpoint.json", "{not valid json")
	_write(root, "checkpoint.backup.json", "{not valid json")
	var recovered: Dictionary = service.load_with_recovery()
	a.equals(recovered.get("ok"), true, "A damaged current and backup still recover")
	a.equals(recovered.get("source"), "backup2", "...from the second backup")
	a.equals(recovered.get("snapshot", {}).get("chapter", {}).get("action_count"), 1,
		"...which holds the save two before the newest")
	a.equals(_damaged(recovered), "current, backup", "...and the two damaged files are named, in order")

	_write(root, "checkpoint.backup2.json", "{not valid json")
	var from_start: Dictionary = service.load_with_recovery()
	a.equals(from_start.get("source"), "chapter_start", "All three damaged: the shift's start is read")
	a.equals(_damaged(from_start), "current, backup, backup2", "...and all three are named as damaged")
	service.clear_saves()


func _test_saving_the_same_state_again_keeps_the_history(a) -> void:
	var root := _root("same")
	var service = CheckpointService.new(root)
	service.save_stable(_fixture(1))
	service.save_stable(_fixture(2))
	a.equals(service.save_stable(_fixture(2)).get("ok"), true, "Saving the same state again succeeds")
	a.equals(_action_in(root, "checkpoint.json"), 2, "The current file still holds that state")
	a.equals(_action_in(root, "checkpoint.backup.json"), 1,
		"An unchanged save does not copy the current over the backup")
	a.is_true(_action_in(root, "checkpoint.backup2.json") != 2,
		"...nor push the same state into the second backup")
	service.save_stable(_fixture(3))
	a.equals(_action_in(root, "checkpoint.backup.json"), 2, "The next real change: backup 2")
	a.equals(_action_in(root, "checkpoint.backup2.json"), 1, "...second backup 1, the history intact")
	service.clear_saves()


func _test_a_garbled_current_is_not_copied_over_the_backup(a) -> void:
	var root := _root("garbled")
	var service = CheckpointService.new(root)
	service.save_stable(_fixture(1))
	service.save_stable(_fixture(2))
	# Not empty, so it reads - but it is not a save.
	_write(root, "checkpoint.json", "{\"schema_version\": 1, \"chapter_id\": \"cargo_seal_bre")
	a.equals(service.save_stable(_fixture(3)).get("ok"), true, "A save over a garbled current succeeds")
	a.equals(_action_in(root, "checkpoint.json"), 3, "...and is the current file")
	a.equals(_action_in(root, "checkpoint.backup.json"), 1,
		"The garbled file was not copied over the backup: it still holds the last good save")
	a.is_true(_parses(root, "checkpoint.backup2.json"),
		"...and nothing garbled reached the second backup")

	_write(root, "checkpoint.json", "[1, 2, 3]")
	service.save_stable(_fixture(4))
	a.equals(_action_in(root, "checkpoint.backup.json"), 1,
		"JSON that is not a save (an array) is not copied over the backup either")
	a.is_true(_parses(root, "checkpoint.backup2.json"), "...nor into the second backup")
	service.clear_saves()


func _test_the_chapter_is_peeked_from_the_second_backup(a) -> void:
	var root := _root("peek")
	var service = CheckpointService.new(root)
	for n in [1, 2, 3]:
		service.save_stable(_fixture(n))
	_write(root, "checkpoint.json", "{not valid json")
	_write(root, "checkpoint.backup.json", "{not valid json")
	a.equals(String(service.peek_chapter_id().get("chapter_id", "")), "cargo_seal_breach",
		"With only the second backup readable, the chapter is still peeked from it")
	service.clear_saves()


func _test_clear_removes_the_second_backup(a) -> void:
	var root := _root("clear")
	var service = CheckpointService.new(root)
	for n in [1, 2, 3]:
		service.save_stable(_fixture(n))
	a.is_true(FileAccess.file_exists("%s/checkpoint.backup2.json" % root), "Three saves write a second backup")
	_write(root, "checkpoint.backup2.json.tmp", "{}")
	service.clear_saves()
	a.is_true(not FileAccess.file_exists("%s/checkpoint.backup2.json" % root), "Clearing removes the second backup")
	a.is_true(not FileAccess.file_exists("%s/checkpoint.backup2.json.tmp" % root), "...and its temp file")


func _root(tag: String) -> String:
	return "user://saves_test_backup2_%s_%d" % [tag, Time.get_ticks_usec()]


## The action count saved in a file, or -1 when it is absent or not a save.
func _action_in(root: String, file_name: String) -> int:
	var path := "%s/%s" % [root, file_name]
	if not FileAccess.file_exists(path):
		return -1
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return -1
	return int((parsed as Dictionary).get("chapter", {}).get("action_count", -1))


## A file that is absent, or that parses as a save-shaped Dictionary.
func _parses(root: String, file_name: String) -> bool:
	var path := "%s/%s" % [root, file_name]
	if not FileAccess.file_exists(path):
		return true
	return typeof(JSON.parse_string(FileAccess.get_file_as_string(path))) == TYPE_DICTIONARY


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
