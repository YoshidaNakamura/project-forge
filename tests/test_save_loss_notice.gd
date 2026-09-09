extends RefCounted

## Losing a save is bad. Losing it silently is worse.
##
## When every candidate on disk fails validation, the game starts the shift
## over - the only honest option left. But it used to do so without a word,
## while the title card, which had already peeked a chapter id off the broken
## file, still promised CONTINUE. The player pressed continue, landed in a
## fresh shift, and drew the only available conclusion: the game ate my save.
##
## So a total loss now says so on the banner, and the front door is demoted to
## BEGIN, because with the record gone there is nothing to continue into. And
## the mirror matters too: a genuinely fresh first launch has no loss to
## announce, and crying wolf there would teach players to ignore the banner.

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_total_loss_is_announced(a)
	_test_a_fresh_launch_does_not_cry_wolf(a)


func _test_total_loss_is_announced(a) -> void:
	var save_root := "user://saves_test_loss_%d" % Time.get_ticks_usec()
	# Peekable but invalid: a chapter id the resume path can read, in a snapshot
	# the validator must reject. Exactly what a truncating tab leaves behind.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save_root))
	for name in ["checkpoint.json", "checkpoint.backup.json", "chapter_start.json"]:
		var file := FileAccess.open("%s/%s" % [save_root, name], FileAccess.WRITE)
		if file != null:
			file.store_string('{"chapter_id": "hydroponics_second_growth"}')
			file.close()

	var main = _boot(a, save_root)
	if main == null:
		return
	a.equals(
		String(main.content.get("id", "")),
		"hydroponics_second_growth",
		"The peeked chapter still decides where the restart happens"
	)
	a.is_true(main.recovery_notice != null, "Main should carry the recovery banner")
	if main.recovery_notice != null:
		a.equals(
			main.recovery_notice.visible,
			true,
			"A total save loss must be announced, not absorbed"
		)
		var label := main.recovery_notice.get_node_or_null("Label") as Label
		if label != null:
			a.is_true(
				label.text.contains("could not be read"),
				"The banner should say what actually happened"
			)
	a.equals(
		main._had_save_at_boot,
		false,
		"With the record gone, the front door must not promise CONTINUE"
	)
	a.equals(main._resume_label(), "", "There is nothing to offer to resume")
	_cleanup(main)


func _test_a_fresh_launch_does_not_cry_wolf(a) -> void:
	var main = _boot(a, "user://saves_test_fresh_%d" % Time.get_ticks_usec())
	if main == null:
		return
	if main.recovery_notice != null:
		a.equals(
			main.recovery_notice.visible,
			false,
			"A first launch has lost nothing and must not say it has"
		)
	_cleanup(main)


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
