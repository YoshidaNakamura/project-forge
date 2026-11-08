extends RefCounted

## The first shift's key strip names only what the first minute needs
## (build 69; oss study 05 A Dark Room and 07 Shattered Pixel Dungeon: both
## open on a bare screen and show each part of the interface when it starts
## to matter, a pattern met in two games).
##
## The strip under a stranger's first walk named five keys - move, interact,
## case board, shift log, pause - before there was anything to put on a board
## or a line worth reading again. The brief: the strip names moving,
## interacting and pausing; the case board is named when the first find
## arrives (the evidence card's own words), and every key stays listed in
## the pause menu.

const HudScript := preload("res://scripts/ui/hud.gd")
const PauseCanvas := preload("res://scripts/ui/pause_canvas.gd")
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_the_first_strip_names_the_first_minute(a)
	_test_the_board_is_named_when_it_matters(a)


func _test_the_first_strip_names_the_first_minute(a) -> void:
	var save_root := "user://saves_test_first_strip_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	# Main is off the tree in the harness, so the strip is not offered here;
	# what it names is the canvas's to say.
	var canvas = main.hud.get_node("HudCanvas")
	a.is_true(canvas.has_method("controls_strip_pairs"), "The strip says which keys it names")
	if not canvas.has_method("controls_strip_pairs"):
		_cleanup(main)
		return
	var words: Array = []
	for pair in canvas.controls_strip_pairs():
		words.append(String(pair[1]))
	a.equals(words, [main.tr("move"), main.tr("interact"), main.tr("pause")],
		"The first strip names moving, interacting and pausing")
	a.is_true(not main.tr("case board") in words, "...not the case board, with nothing to pin yet")
	a.is_true(not main.tr("shift log") in words, "...nor the shift log")
	_cleanup(main)


## The board's key arrives with the first find, and the pause menu keeps
## every key.
func _test_the_board_is_named_when_it_matters(a) -> void:
	var hint := String(HudScript.evidence_hint("actor"))
	a.is_true(hint.begins_with(TranslationServer.translate("B case board")),
		"A find's card names the board's key ('%s')" % hint)
	var listed := str(PauseCanvas.KEY_ROWS)
	a.is_true(listed.contains("shift log") and listed.contains("case board"),
		"The pause menu still lists the case board and the shift log")


func _boot(a, save_root: String):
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
	return main


func _read_every_line(main) -> void:
	for _i in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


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
