extends RefCounted

## Saves that survive what players and builds do to them (round 4, group 6).
##
## R4-21: a save naming a clue this build does not have validated, the flags
##   restored, and the evidence restore aborted without a word - the clues
##   could then never be collected again and the shift soft-locked. restore()
##   now says whether it took the record, and a refusal falls back to the
##   shift's start with the notice a save that could not be read gets.
## R4-20: the board's pins reached disk only with a commit or a quit to the
##   title; a player who closed the tab mid-board came back to an empty one.
##   The board saves when it closes.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const ContentLoader := preload("res://scripts/content/content_loader.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_restore_says_whether_it_took(a)
	_test_unknown_clue_falls_back(a)
	_test_board_saves_on_close(a)


func _test_restore_says_whether_it_took(a) -> void:
	var chapter: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")["value"]
	var evidence := EvidenceRegistry.new()
	evidence.configure(chapter["clues"])
	evidence.apply_committed_event({"action_count": 1, "grant_clues": ["seal_marks"]})
	var good: Dictionary = evidence.snapshot()
	var fresh := EvidenceRegistry.new()
	fresh.configure(chapter["clues"])
	a.equals(fresh.restore(good), true, "A good evidence record restores and says so")
	var bad: Dictionary = good.duplicate(true)
	(bad["records"] as Dictionary)["no_such_clue"] = (good["records"] as Dictionary)["seal_marks"].duplicate(true)
	(bad["records"]["no_such_clue"] as Dictionary)["id"] = "no_such_clue"
	var other := EvidenceRegistry.new()
	other.configure(chapter["clues"])
	a.equals(other.restore(bad), false, "A record naming an unknown clue is refused, and says so")
	a.equals(other.collected_ids().size(), 0, "and changes nothing")

	var board := CaseBoardState.new()
	board.configure(chapter["board"])
	a.equals(board.restore({"placements": {"actor": ["command_access"]}, "relations": []}), true,
		"A good board restores and says so")
	a.equals(board.restore({"placements": {"actor": ["no_such_node"]}, "relations": []}), false,
		"A board naming an unknown node is refused, and says so")
	a.equals(board.is_placed("actor", "command_access"), true, "and keeps what it had")


func _test_unknown_clue_falls_back(a) -> void:
	var save_root := "user://saves_test_robust_%d" % Time.get_ticks_usec()
	var first = _boot(a, save_root)
	if first == null:
		return
	first._dismiss_title()
	_drain(first)
	for id in ["log_seal", "reconcile_manifest"]:
		first.commit_interaction(InteractionResult.from_content(first._find_interaction(id)))
		_drain(first)
	a.equals(first.chapter.action_count, 2, "Two actions are on the record")
	var path: String = first.saves._path_current()
	_shutdown(first)

	# A later build renamed a clue: the save names one this build does not have.
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var records: Dictionary = saved["evidence"]["records"]
	var renamed: Dictionary = (records["seal_marks"] as Dictionary).duplicate(true)
	renamed["id"] = "seal_marks_old"
	records.erase("seal_marks")
	records["seal_marks_old"] = renamed
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()

	var second = _boot(a, save_root)
	if second == null:
		return
	a.equals(second.chapter.action_count, 0, "The shift starts over from its start")
	a.equals(second.chapter.flags.is_empty(), true, "with no flag left set from the refused save")
	a.equals(second.evidence.collected_ids().size(), 0, "and nothing collected")
	a.is_true(second.recovery_notice != null and second.recovery_notice.visible,
		"The player is told")
	var label := second.recovery_notice.get_node_or_null("Label") as Label if second.recovery_notice != null else null
	a.is_true(label != null and label.text.contains("could not be read"),
		"in the words a save that could not be read gets (got '%s')" % (label.text if label != null else ""))
	# The seal can be logged again: the shift is not soft-locked.
	a.equals(second.interaction.conditions_met(second._find_interaction("log_seal"), second.chapter.flags), true,
		"and the shift's first step is open again")
	_shutdown(second)

	# The bad save was replaced: the next launch restores without a word.
	var third = _boot(a, save_root)
	if third == null:
		return
	a.is_true(third.recovery_notice == null or not third.recovery_notice.visible,
		"The launch after the fallback restores cleanly")
	_cleanup(third)


func _test_board_saves_on_close(a) -> void:
	var save_root := "user://saves_test_board_save_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	main.commit_interaction(InteractionResult.from_content(main._find_interaction("log_seal")))
	_drain(main)
	main.board_ui.show()
	a.equals(main.board_ui._pin("sequence", "seal_marks"), true, "The seal pins to SEQUENCE")
	var before: Dictionary = main.saves.load_with_recovery().get("snapshot", {})
	a.equals((before.get("board", {}).get("placements", {}) as Dictionary).has("sequence"), false,
		"Pinned, it is not on disk yet")
	main.board_ui.hide()
	var after: Dictionary = main.saves.load_with_recovery().get("snapshot", {})
	a.equals(after.get("board", {}).get("placements", {}).get("sequence", []), ["seal_marks"],
		"Closed, the board is saved with the pin on it")
	_shutdown(main)
	var again = _boot(a, save_root)
	if again == null:
		return
	a.equals(again.board.is_placed("sequence", "seal_marks"), true, "and the next launch has it pinned")
	_cleanup(again)


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


## Drop the Main but keep every file - this is the tab closing.
func _shutdown(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	_shutdown(main)
