extends RefCounted

## A save the browser would not keep is said aloud (build 69; oss study 13,
## Twine 2: its writes to browser storage have no handling for a full or
## blocked store, so the user is never told a save failed - the gap not to
## copy).
##
## On itch the game runs in a frame from another domain, where a browser may
## block or clear storage. Before build 69 a failed checkpoint went to the
## error log only, and the player learned of it by losing the shift. The
## brief: when a checkpoint is not kept, the player is told once, in the
## banner a damaged save already uses, that playing on is fine but closing
## the page will lose the shift; a save that works says nothing.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


## Storage that refuses every write, as a blocked browser store does.
class RefusingSaves extends CheckpointService:
	func save_stable(_snapshot: Dictionary) -> Dictionary:
		return {"ok": false, "error": "storage refused on purpose by test_save_failure_told"}


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_a_kept_save_says_nothing(a)
	_test_a_save_not_kept_is_told_once(a)


func _test_a_kept_save_says_nothing(a) -> void:
	var main = _shift_one(a, "kept")
	if main == null:
		return
	_commit_first_action(main)
	a.equals(main.recovery_notice.visible, false, "A save that is kept says nothing")
	_cleanup(main)


func _test_a_save_not_kept_is_told_once(a) -> void:
	var main = _shift_one(a, "refused")
	if main == null:
		return
	a.is_true("SAVE_FAILED_LINE" in main, "Main has words for a save that was not kept")
	if not "SAVE_FAILED_LINE" in main:
		_cleanup(main)
		return
	var real_saves = main.saves
	main.saves = RefusingSaves.new("user://saves_test_save_failure_refused")
	_commit_first_action(main)
	var label := main.recovery_notice.get_node_or_null("Label") as Label
	a.equals(main.recovery_notice.visible, true, "A checkpoint the browser did not keep is told")
	a.equals(label.text if label != null else "", main.tr(main.SAVE_FAILED_LINE),
		"...in words that say playing on is fine and closing the page loses the shift")
	main.recovery_notice.hide()
	_commit_first_action(main)
	a.equals(main.recovery_notice.visible, false, "It is told once, not at every checkpoint")
	main.saves = real_saves
	_cleanup(main)


func _shift_one(a, tag: String):
	var save_root := "user://saves_test_save_failure_%s_%d" % [tag, Time.get_ticks_usec()]
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	_read_every_line(main)
	return main


func _read_every_line(main) -> void:
	for _i in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _commit_first_action(main) -> void:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if String(action.get("id", "")) in main.chapter.applied_interactions:
			continue
		if not bool(action.get("advances_time", false)):
			continue
		if not main.interaction.conditions_met(action, main.chapter.flags):
			continue
		main.commit_interaction(InteractionResult.from_content(action))
		return


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
