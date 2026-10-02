extends RefCounted

## Every decisive screen answers its keys with a sound (studio review round
## 3, R3-10), and the table that gates the levels (assets/audio/sfx_levels.json)
## knows where each cue is played. UiMotion.cue adds a one-shot player under
## the node that asked - out of a tree (this harness) it is added and never
## played - so each wiring is asserted as the player it leaves behind, with
## the stream the table names.

const MainScript := preload("res://scripts/app/main.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const LEVELS_PATH := "res://assets/audio/sfx_levels.json"
## The cues the code plays through UiMotion.cue, each wired and told where.
const WIRED := ["ui_move", "ui_arm", "ui_refuse", "commit", "commit_heavy"]
## Retired by R3-08: TimeAdvanceCue plays commit.wav, the stamp one-shot is gone.
const RETIRED := ["time_advance", "stamp"]


func run(a) -> void:
	_test_table_names_the_live_sites(a)
	_test_refusals(a)
	_test_final_choice(a)
	_test_report(a)
	_test_pause_menu(a)
	_test_board(a)


## The table's rows for the cues the code plays: wired, and told where; the
## retired cues gone, rows and files.
func _test_table_names_the_live_sites(a) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_PATH))
	a.is_true(parsed is Dictionary, "sfx_levels.json parses")
	if not parsed is Dictionary:
		return
	var cues: Dictionary = (parsed as Dictionary).get("cues", {})
	for name in WIRED:
		var row: Dictionary = cues.get(name, {})
		a.is_true(not row.is_empty(), "%s has a row" % name)
		a.is_true(bool(row.get("wired", true)), "%s is wired" % name)
		a.is_true(not String(row.get("played_by", "")).is_empty(), "%s says who plays it" % name)
		a.is_true(ResourceLoader.exists("res://assets/audio/%s.wav" % name), "%s.wav exists" % name)
	a.is_true(String(cues.get("ui_refuse", {}).get("played_by", "")).contains("_on_interaction_requested"),
		"ui_refuse names Main's refused press (R3-05)")
	for name in RETIRED:
		a.is_true(not cues.has(name), "%s has no row any more" % name)
		a.is_true(not FileAccess.file_exists("res://assets/audio/%s.wav" % name), "%s.wav is gone" % name)
	# main.tscn's TimeAdvanceCue plays the commit voice (the node keeps its name).
	var scene := FileAccess.get_file_as_string("res://scenes/main.tscn")
	a.is_true(scene.contains("res://assets/audio/commit.wav"), "main.tscn loads commit.wav")
	a.is_true(not scene.contains("time_advance.wav"), "...and time_advance.wav no longer")
	a.is_true(scene.contains('[node name="TimeAdvanceCue"'), "TimeAdvanceCue keeps its name")


## A refused press at a fitting (R3-05) sounds the refusal, at the table's
## gain, under Main; so does the report's backstop refusal (R3-10).
func _test_refusals(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var main = _boot(tree, "user://saves_test_cue_refuse_%d" % Time.get_ticks_usec())
	if main == null:
		return
	# The terminal waits on the seal (reconcile_manifest requires seal_logged):
	# E there is refused.
	a.equals(main.interaction.request_target("cargo_terminal", main.chapter.flags), false,
		"The cargo terminal is shut at second zero")
	main._on_interaction_requested("cargo_terminal")
	a.equals(_players_under(main, "ui_refuse").size(), 1, "The refused press plays ui_refuse under Main")
	a.equals(_gain(main, "ui_refuse"), -8.0, "...at the table's -8 dB")
	# REPORT BLOCKED: the gate refuses a filing at second zero.
	main._on_report_requested("command_coverup")
	a.equals(_players_under(main, "ui_refuse").size(), 2, "The refused filing plays ui_refuse too")
	a.is_true(main.report_ui != null and not String(main.report_ui._refusal).is_empty(), "...and the report says why")
	_free(tree, main)


## The decision (R3-10): a move either way, the locked door's refusal, and
## the commit's heavy stamp - each a player under the panel.
func _test_final_choice(a) -> void:
	var panel = (load("res://scenes/ui/final_choice.tscn") as PackedScene).instantiate()
	panel.configure({"title": "THE DECISION", "body": "What now?", "locked_note": "Not with that record."}, [
		{"id": "open_door", "label": "Open", "detail": "", "locked": false},
		{"id": "shut_door", "label": "Shut", "detail": "", "locked": true},
	])
	panel.visible = true
	var committed: Array = []
	panel.choice_committed.connect(func(id: String) -> void: committed.append(id))
	panel.take(_action("ui_right"))
	a.equals(_players_under(panel, "ui_move").size(), 1, "RIGHT at the decision plays ui_move")
	panel.take(_action("ui_left"))
	a.equals(_players_under(panel, "ui_move").size(), 2, "LEFT plays it too")
	a.equals(_gain(panel, "ui_move"), -8.0, "...at -8 dB")
	panel.index = 1
	panel.take(_action("ui_accept"))
	a.equals(_players_under(panel, "ui_refuse").size(), 1, "ENTER at a locked door plays ui_refuse")
	a.equals(committed, [], "...and commits nothing")
	panel.index = 0
	panel.take(_action("ui_accept"))
	a.equals(_players_under(panel, "commit_heavy").size(), 1, "ENTER at an open door plays commit_heavy")
	a.equals(_gain(panel, "commit_heavy"), 0.0, "...at 0 dB")
	a.equals(committed, ["open_door"], "...and commits the decision")
	panel.free()


## The report (R3-10): UP/DOWN/LEFT/RIGHT move with ui_move, the first ENTER
## arms with ui_arm, the second files with commit_heavy, ESC closes with the
## closing cue; an inert ENTER (nothing chosen) is refused aloud.
func _test_report(a) -> void:
	var panel = (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
	panel.configure([{"id": "one", "label": "One"}, {"id": "two", "label": "Two"}], [])
	panel.visible = true
	var filed: Array = []
	panel.submit_requested.connect(func(id: String) -> void: filed.append(id))
	panel._unhandled_input(_action("ui_accept"))
	a.equals(_players_under(panel, "ui_refuse").size(), 1, "ENTER with nothing chosen is refused aloud")
	a.equals(filed, [], "...and files nothing")
	for action in ["ui_down", "ui_up", "ui_right", "ui_left"]:
		panel._unhandled_input(_action(action))
	a.equals(_players_under(panel, "ui_move").size(), 4, "Every move on the report plays ui_move")
	a.equals(_gain(panel, "ui_move"), -8.0, "...at -8 dB")
	a.is_true(panel.chosen(), "...and a card is in focus")
	panel._unhandled_input(_action("ui_accept"))
	a.is_true(panel.armed(), "The first ENTER arms the filing")
	a.equals(_players_under(panel, "ui_arm").size(), 1, "...with ui_arm")
	a.equals(_gain(panel, "ui_arm"), -8.0, "...at -8 dB")
	panel._unhandled_input(_action("ui_accept"))
	a.equals(filed.size(), 1, "The second ENTER files")
	a.equals(_players_under(panel, "commit_heavy").size(), 1, "...with commit_heavy")
	a.equals(_gain(panel, "commit_heavy"), 0.0, "...at 0 dB")
	panel.visible = true
	panel._unhandled_input(_action("ui_cancel"))
	a.equals(_players_under(panel, "ui_close").size(), 1, "ESC on the report plays the closing cue")
	a.equals(panel.visible, false, "...and closes it")
	panel.free()


## The pause menu (R3-10): a row move and each value nudge play ui_move,
## R (arming a new game) plays ui_arm - and the players inherit the layer's
## PROCESS_MODE_ALWAYS, so they sound while the world is stopped.
func _test_pause_menu(a) -> void:
	var settings = SettingsService.new("user://settings_test_cues_%d.json" % Time.get_ticks_usec())
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	menu.configure(settings)
	menu.open()
	menu._unhandled_input(_action("ui_down"))
	a.equals(_players_under(menu, "ui_move").size(), 1, "A row move plays ui_move")
	var sfx_row := -1
	for index in menu._rows.size():
		if String(menu._rows[index].get("bus", "")) == "SFX":
			sfx_row = index
	a.is_true(sfx_row >= 0, "The menu has an SFX row")
	menu.selected = maxi(sfx_row, 0)
	menu._unhandled_input(_action("ui_left"))
	a.equals(_players_under(menu, "ui_move").size(), 2, "A nudge on the SFX row plays ui_move after it")
	a.equals(_gain(menu, "ui_move"), -8.0, "...at -8 dB")
	menu._unhandled_input(_restart_key())
	a.is_true(menu.erase_armed(), "R arms a new game")
	a.equals(_players_under(menu, "ui_arm").size(), 1, "...with ui_arm")
	a.equals(menu.process_mode, Node.PROCESS_MODE_ALWAYS, "The pause menu processes while paused")
	for cue in ["ui_move", "ui_arm"]:
		for player in _players_under(menu, cue):
			a.equals((player as Node).process_mode, Node.PROCESS_MODE_INHERIT,
				"...and its %s player inherits that" % cue)
			a.is_true(menu.is_ancestor_of(player), "...under the menu")
	settings.clear()
	menu.free()


## The board (R3-10): ESC closes it with the closing cue, as B does.
func _test_board(a) -> void:
	var board = (load("res://scenes/ui/case_board.tscn") as PackedScene).instantiate()
	board.visible = true
	board._unhandled_input(_action("ui_cancel"))
	a.equals(_players_under(board, "ui_close").size(), 1, "ESC on the board plays the closing cue")
	a.equals(board.visible, false, "...and closes it")
	board.free()


static func _action(name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	return event


static func _restart_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	return key


func _boot(tree: SceneTree, save_root: String):
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return main


func _free(tree: SceneTree, main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


## The one-shot players under `node` (any depth) whose stream is `cue`.wav.
static func _players_under(node: Node, cue: String) -> Array:
	var found: Array = []
	for child in node.get_children():
		var player := child as AudioStreamPlayer
		if player != null and player.stream != null \
				and String(player.stream.resource_path).ends_with("/%s.wav" % cue):
			found.append(player)
		found.append_array(_players_under(child, cue))
	return found


## The gain of the last such player, or NAN.
static func _gain(node: Node, cue: String) -> float:
	var players := _players_under(node, cue)
	if players.is_empty():
		return NAN
	return float((players[players.size() - 1] as AudioStreamPlayer).volume_db)
