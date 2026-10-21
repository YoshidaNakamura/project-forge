extends RefCounted

## What the player has seen and done is on disk the moment it happens (a save
## hunt, 21/10):
## - an empty or cut-short checkpoint.json stopped every later save: the
##   writer would not overwrite a current file it could not back up;
## - the shift log's line for the action just committed reached disk only
##   with the next save, so a reload lost it (Mara's interview, the line that
##   clears her, among them) - and a free read was never saved at all;
## - pins placed with the case board open were saved only when it closed, so
##   closing the tab with the board up lost them.

const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")
const AUDIO_PLAYERS := [
	"MusicBed", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	_test_empty_checkpoint_is_overwritten(a)
	_test_commit_log_line_is_on_disk(a)
	_test_pins_are_on_disk_with_the_board_open(a)


func _test_empty_checkpoint_is_overwritten(a) -> void:
	var main = _boot(a, "user://saves_test_seen_empty_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var first: Dictionary = main.saves.save_stable(main.make_snapshot())
	a.is_true(first.get("ok", false), "A first checkpoint is written")
	var current := ProjectSettings.globalize_path(main.saves._path_current())
	var truncate := FileAccess.open(current, FileAccess.WRITE)
	if truncate != null:
		truncate.close()   # a write cut short: an empty file
	var again: Dictionary = main.saves.save_stable(main.make_snapshot())
	a.is_true(again.get("ok", false),
		"A save over an empty checkpoint succeeds (error: %s)" % str(again.get("error", "")))
	var loaded: Dictionary = main.saves.load_with_recovery()
	a.equals(String(loaded.get("source", "")), "current", "and the next launch reads it")
	_cleanup(main)


func _test_commit_log_line_is_on_disk(a) -> void:
	var main = _boot(a, "user://saves_test_seen_log_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	var target := ""
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if bool(action.get("advances_time", false)) and String(action.get("id", "")) != "submit_report" \
				and main.interaction.conditions_met(action, main.chapter.flags):
			target = String(action.get("target", action.get("id", "")))
			break
	a.is_true(not target.is_empty(), "Shift one offers a commit")
	if target.is_empty() or not main.interaction.request_target(target, main.chapter.flags):
		_cleanup(main)
		return
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	var live: Array = main._transcript.duplicate(true)
	var saved: Dictionary = main.saves.load_with_recovery()
	var on_disk: Array = (saved.get("snapshot", {}) as Dictionary).get("transcript", [])
	a.equals(on_disk.size(), live.size(),
		"The shift log on disk holds every line the commit wrote (%d of %d)" % [on_disk.size(), live.size()])

	main.dialogue.dismiss()
	main._on_dialogue_dismissed()
	_drain(main)
	main._on_free_text_requested("A free read probe.")
	saved = main.saves.load_with_recovery()
	on_disk = (saved.get("snapshot", {}) as Dictionary).get("transcript", [])
	var found := false
	for entry in on_disk:
		found = found or str(entry).contains("A free read probe.")
	a.is_true(found, "A free read's line is on disk at once")
	_cleanup(main)


func _test_pins_are_on_disk_with_the_board_open(a) -> void:
	var main = _boot(a, "user://saves_test_seen_board_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	a.is_true(main.board_ui != null and main.board_ui.has_signal("board_changed"),
		"The case board says when its pins change")
	if main.board_ui == null or not main.board_ui.has_signal("board_changed"):
		_cleanup(main)
		return
	main.board_ui.show()
	a.is_true(main.board.place_node("actor", "seal_marks"), "The actor slot takes a piece of evidence")
	main.board_ui.board_changed.emit()
	var saved: Dictionary = main.saves.load_with_recovery()
	var board_state: Variant = (saved.get("snapshot", {}) as Dictionary).get("board", {})
	a.is_true(str(board_state).contains("seal_marks"),
		"A pin placed with the board still open is on disk (%s)" % str(board_state))
	main.board_ui.hide()
	_cleanup(main)


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return null
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null and player_name != "MusicBed" and player_name != "TensionBed":
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null:
		main.settings.clear()
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()
