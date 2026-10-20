extends RefCounted

## The escalation is heard as its klaxon alone, in every chapter and after
## every restore (founder, 21/10: the looping tension pulse - tension_low/high
## .ogg - was the background "xinh xich" he asked to be rid of). What this
## file first guarded still holds: nothing of an escalation follows the
## player through the door into the next shift.
##
## The bed used to be started by a firing threshold and stopped by nothing, so
## Chapter 1's lockdown followed the player through the door into Chapter 2's
## first quiet minutes - the one moment each chapter spends establishing that
## the shift is routine again. And a save restored into the middle of a lockdown
## came back silent, which is the same fault mirrored.
##
## The decision is tested rather than the playback: the headless harness has no
## audio worth asserting on, but which track the chapter calls for is a pure
## function of its threshold state, and that is the part that was wrong.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

# TensionBed is deliberately KEPT: the leak this file guards lives in the node
# - a stream left playing across a chapter boundary - and a test that strips
# the node can only see the pure function, which chapter.configure resets
# whether or not anyone told the bed. Stream assignment works headless; only
# play() needs a tree, and the leak-fix path stops rather than plays.
const AUDIO_PLAYERS := [
	"TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_tension_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)

	a.is_true(main.tension_bed == null or main.tension_bed.stream == null, "A routine shift opens with no tension bed")

	# Work chapter 1 up through its two escalations.
	# Spend the way the game allows spending: the first action whose
	# conditions are met, until none are. Blind iteration applied BOTH
	# mutually exclusive optionals and overspent a budget no player can.
	for _pass in 12:
		var next_action: Dictionary = {}
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
			if String(action.get("id", "")) == "submit_report":
				continue
			if not bool(action.get("advances_time", false)):
				continue
			if main.interaction.conditions_met(action, main.chapter.flags):
				next_action = action
				break
		if next_action.is_empty():
			break
		main.commit_interaction(InteractionResult.from_content(next_action))
		_drain(main)
		if main.chapter.triggered_thresholds.size() >= 1 and main.tension_bed != null:
			a.is_true(main.tension_bed.stream == null,
				"An escalation sounds its klaxon and starts no looping bed (founder, 21/10)")
			a.equals(main.music_bed.volume_db, 0.0, "and the score keeps its full voice")

	a.is_true(
		main.chapter.triggered_thresholds.size() >= 2,
		"Chapter 1 should have escalated twice by the end of its actions"
	)

	# The leak: walking into the next chapter must put the shift back on routine.
	# The bed node is loaded the way a real run leaves it - mid-escalation - and
	# the assertion is on the NODE, because the pure function resets with the
	# chapter whether or not anyone told the bed to stop.
	var report_action: Dictionary = main._find_interaction("submit_report")
	if not report_action.is_empty():
		main.commit_interaction(InteractionResult.from_content(report_action))
	a.is_true(main.tension_bed != null, "This test needs the bed node present")
	if main.tension_bed != null:
		main.tension_bed.stream = load("res://assets/audio/tension_high.ogg")
	a.equals(main.advance_to_next_chapter(), true, "There should be a chapter to advance into")
	if main.tension_bed != null:
		a.equals(
			main.tension_bed.stream == null,
			true,
			"The last chapter's escalation must not follow the player through the door"
		)

	# The mirror: a snapshot taken mid-lockdown must call for its bed on restore.
	main.chapter.restore({
		"action_count": 5,
		"flags": {"amber_alarm": true, "red_lockdown": true},
		"completed_duties": [],
		"applied_interactions": [],
		"triggered_thresholds": ["alarm_state", "lockdown_state"],
	})
	main._sync_tension_bed()
	if main.tension_bed != null:
		a.is_true(main.tension_bed.stream == null,
			"Restoring into a lockdown brings back its lights, not a looping bed")
	a.equals(main.music_bed.volume_db, 0.0, "and the score is not left ducked")

	_cleanup(main)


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


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
