extends RefCounted

## The case board takes the mouse. The board, the report and the final choice
## took keys only (QA, 21/10). Now, as on the first-launch picker: a click on
## a tab goes to it; a click on an entry in the tab's list picks it, and a
## click on the entry already picked is ENTER - pin or unpin, make the link,
## or (on FILE) open the report. Hover moves nothing, and every click is the
## board's while it is up.

const AUDIO_PLAYERS := ["TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]


## Every evidence card in hand, so each tab has something to offer.
class AllCollected:
	extends RefCounted
	var ids: Array[String] = []

	func collected_ids() -> Array[String]:
		return ids

	func unreviewed_ids() -> Array[String]:
		return []

	func slots_for(_clue_id: String) -> Array:
		return []

	func mark_reviewed(_clue_id: String) -> bool:
		return true


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test("user://saves_test_mouse_board_%d" % Time.get_ticks_usec())
	main.saves.clear_saves()
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	var ui = main.board_ui
	a.is_true(ui != null, "Main has its case board")
	if ui == null:
		_cleanup(main)
		return
	var hand := AllCollected.new()
	for node_id in ui.node_definitions:
		var evidence_id := String((ui.node_definitions[node_id] as Dictionary).get("evidence_id", ""))
		if not evidence_id.is_empty():
			hand.ids.append(evidence_id)
	ui.evidence = hand
	ui.show()
	var requested := []
	ui.report_requested.connect(func() -> void: requested.append(true))

	for method in ["tab_at", "option_at"]:
		a.is_true(ui.has_method(method), "The board answers %s(point)" % method)
	if not ui.has_method("tab_at") or not ui.has_method("option_at"):
		_cleanup(main)
		return
	var stopping := _mouse_stoppers(ui)
	a.is_true(stopping.is_empty(),
		"No Control on the board takes the mouse before it can (found: %s)" % ", ".join(stopping))

	# Tabs.
	var tabs := []
	for i in ui.focus_order.size():
		tabs.append(_point_where(func(p: Vector2) -> bool: return ui.tab_at(p) == i))
		a.is_true(tabs[i].x >= 0.0, "The %s tab lies under some point of the screen" % ui.focus_order[i])
	if tabs.any(func(p: Vector2) -> bool: return p.x < 0.0):
		_cleanup(main)
		return
	ui._unhandled_input(_motion(tabs[2]))
	a.equals(ui.focus_index, 0, "Hovering a tab moves nothing")
	_click(ui, tabs[2])
	a.equals(ui.focus_index, 2, "A click on a tab goes to it")
	_click(ui, tabs[0])
	a.equals(ui.focus_index, 0, "and back")

	# A slot's list: pick, then pin and unpin.
	var slot := String(ui.focus_order[0])
	var offered: Array = ui._offered_nodes(slot)
	a.is_true(offered.size() >= 2, "The %s tab offers cards to pick between (%d)" % [slot, offered.size()])
	if offered.size() < 2:
		_cleanup(main)
		return
	var target := offered.find("seal_marks")
	if target < 1:
		target = offered.size() - 1
	var node_id := String(offered[target])
	var row := _point_where(func(p: Vector2) -> bool: return ui.option_at(p) == target)
	a.is_true(row.x >= 0.0, "Entry %d of %s lies under some point of the screen" % [target, slot])
	if row.x < 0.0:
		_cleanup(main)
		return
	a.equals(ui.tab_at(row), -1, "An entry is no tab")
	a.equals(ui.option_at(tabs[1]), -1, "and a tab is no entry")
	ui._unhandled_input(_motion(row))
	a.equals(wrapi(ui.option_index, 0, offered.size()), 0, "Hovering an entry picks nothing")
	_click(ui, row)
	a.equals(wrapi(ui.option_index, 0, offered.size()), target, "A click picks that entry")
	a.is_true(not main.board.is_placed(slot, node_id), "and pins nothing")
	_click(ui, row)
	a.is_true(main.board.is_placed(slot, node_id) or not String(ui._refused_line).is_empty(),
		"A click on the picked entry is ENTER: it pins %s, or says why not" % node_id)
	if main.board.is_placed(slot, node_id):
		_click(ui, row)
		a.is_true(not main.board.is_placed(slot, node_id), "and a further click unpins it")

	# FILE: its entry opens the report.
	var file_tab: int = ui.focus_order.find("report")
	a.is_true(file_tab >= 0, "The board has its FILE tab")
	if file_tab >= 0:
		_click(ui, tabs[file_tab])
		a.equals(ui.focus_index, file_tab, "A click goes to FILE")
		var file_entry := _point_where(func(p: Vector2) -> bool: return ui.option_at(p) == 0)
		a.is_true(file_entry.x >= 0.0, "FILE has an entry to click")
		if file_entry.x >= 0.0:
			_click(ui, file_entry)
			a.equals(requested.size(), 1, "and a click on it asks for the report, as ENTER does")

	_click(ui, Vector2(1, 1))
	a.is_true(ui.visible, "A click on nothing closes nothing")
	ui.hide()
	_cleanup(main)


func _point_where(test: Callable) -> Vector2:
	for y in range(0, 360, 2):
		for x in range(0, 640, 3):
			var p := Vector2(x, y)
			if test.call(p):
				return p
	return Vector2(-1, -1)


func _motion(point: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	return motion


func _click(ui, point: Vector2) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = point
		click.global_position = point
		ui._unhandled_input(click)


## Every Control under `screen` whose mouse filter would stop a click before
## the unhandled input that answers it.
func _mouse_stoppers(screen: Node) -> Array:
	var found := []
	var stack: Array = [screen]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		var control := node as Control
		if control != null and control.mouse_filter == Control.MOUSE_FILTER_STOP:
			found.append(String(screen.get_path_to(control)))
	return found


func _cleanup(main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null:
		main.settings.clear()
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()
