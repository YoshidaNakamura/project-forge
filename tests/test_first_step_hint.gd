extends RefCounted

## A first-time player who walks shift one without spending an action is told
## the first step, once (build 69; oss study 08, Mindustry: a hint shows on a
## condition measured in play and is done when the player does the thing; 07,
## Shattered Pixel Dungeon: help comes when it is needed, not before).
##
## The stranger-eye review of build 64 walked shift one for minutes before
## its first COMMIT (teardown 85, fault 4). The duty list names the step, and
## the arrow points at it, but nothing says "walk there and press E". The
## brief: after a while on foot with nothing spent, the line where E's words
## go names the first open step's fitting and says to walk to it and press
## E; once only; never after the first COMMIT, never under a panel or at a
## fitting, never for a player who has finished a run.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_a_first_walk_is_told_the_first_step_once(a)
	_test_no_hint_after_the_first_commit(a)
	_test_no_hint_under_a_panel_or_at_a_fitting(a)
	_test_no_hint_after_a_finished_run(a)
	_test_a_pad_player_is_told_the_pad_key(a)


func _test_a_first_walk_is_told_the_first_step_once(a) -> void:
	var main = _shift_one(a, "once")
	if main == null:
		return
	a.is_true(main.has_method("_maybe_first_step_hint"), "Main can tell a first walk its first step")
	if not main.has_method("_maybe_first_step_hint"):
		_cleanup(main)
		return
	main._maybe_first_step_hint()
	var line := String(main.hud.target_hint.text)
	var seal := String(main._anchor_name("seal_c17"))
	a.is_true(not seal.is_empty() and line.contains(seal),
		"The line names the first step's fitting ('%s' in '%s')" % [seal, line])
	a.is_true(line.contains("E"), "...and the key to press")
	main._first_step_hint_until = Time.get_ticks_msec() - 1
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), "", "After its moment the line goes")
	main._maybe_first_step_hint()
	a.equals(String(main.hud.target_hint.text), "", "It is told once")
	_cleanup(main)


func _test_no_hint_after_the_first_commit(a) -> void:
	var main = _shift_one(a, "commit")
	if main == null or not main.has_method("_maybe_first_step_hint"):
		if main != null:
			_cleanup(main)
		return
	_commit_first_action(main)
	_read_every_line(main)
	main._maybe_first_step_hint()
	a.equals(String(main.hud.target_hint.text), "", "After the first COMMIT there is no first-step line")
	_cleanup(main)


func _test_no_hint_under_a_panel_or_at_a_fitting(a) -> void:
	var main = _shift_one(a, "panel")
	if main == null or not main.has_method("_maybe_first_step_hint"):
		if main != null:
			_cleanup(main)
		return
	main.dialogue.present("MARA", "Not now.")
	main._maybe_first_step_hint()
	main.dialogue.dismiss()
	main._sync_player_controls()
	a.equals(String(main.hud.target_hint.text), "", "Under a panel the line waits")
	main._on_player_focus_changed("seal_c17")
	main._maybe_first_step_hint()
	a.is_true(String(main.hud.target_hint.text).begins_with("E · "),
		"At a fitting, the fitting's own line stands ('%s')" % main.hud.target_hint.text)
	main._on_player_focus_changed("")
	# Deferred, not lost: told once the player is free and away from fittings.
	main._maybe_first_step_hint()
	a.is_true(String(main.hud.target_hint.text).contains(String(main._anchor_name("seal_c17"))),
		"Once free again, the first step is told")
	_cleanup(main)


func _test_no_hint_after_a_finished_run(a) -> void:
	var main = _shift_one(a, "finished")
	if main == null or not main.has_method("_maybe_first_step_hint"):
		if main != null:
			_cleanup(main)
		return
	main.progress.record_ending("accept_command", [])
	main._maybe_first_step_hint()
	a.equals(String(main.hud.target_hint.text), "", "A player who has finished a run is not told")
	_cleanup(main)


## A pad player is told the pad's button, and the fitting's name keeps its
## letters (C-17 is not a key).
func _test_a_pad_player_is_told_the_pad_key(a) -> void:
	var main = _shift_one(a, "pad")
	if main == null or not main.has_method("_maybe_first_step_hint"):
		if main != null:
			_cleanup(main)
		return
	var was: bool = InputGlyphs.pad
	InputGlyphs.pad = true
	main._maybe_first_step_hint()
	var line := String(main.hud.target_hint.text)
	InputGlyphs.pad = was
	a.is_true(line.ends_with(InputGlyphs.PAD_NAMES["E"]), "On a pad the line names the pad's button ('%s')" % line)
	a.is_true(line.contains(String(main._anchor_name("seal_c17"))), "...and the fitting's name whole")
	_cleanup(main)


func _shift_one(a, tag: String):
	var save_root := "user://saves_test_first_step_hint_%s_%d" % [tag, Time.get_ticks_usec()]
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
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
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
