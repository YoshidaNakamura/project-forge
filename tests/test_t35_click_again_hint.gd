extends RefCounted

## T35 (Game Lab, 14/12/2026; docs/reviews/GAME-LAB-T34-T36.md): a player on
## the mouse is told that a second click pins. GoatCounter 11-14/12: board
## opened 3, first pin 1; 19 of 23 events from Windows. With the mouse, a click
## on an entry that is not the pick only picks it (a tick) - the one way to
## read a card's body without pinning it (tests/test_mouse_board.gd keeps that)
## - and the second click pins. Nothing on screen said so: the row under the
## board reads "CLICK pin or unpin" (test_board_click_hint.gd keeps it word for
## word), and "ENTER PLACES" lives on OptionLabel, which the scene hides.
##
## Wanted: after a click has picked an entry of a slot's list, while the mouse
## is in use and that entry is not pinned there, the picked row carries the tag
## CLICK AGAIN TO PIN at its right, where PINNED stands on a pinned row. Not on
## other rows, not on a pick the keys made, not with the keys or a pad in use,
## gone once it pins. It never adds a row, so the second click lands on the
## row the first one picked, at every TEXT SIZE; it is translated in every
## language and leaves the title at least a third of the row beside it.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const AGAIN := "CLICK AGAIN TO PIN"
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
	var was_mouse: bool = InputGlyphs.mouse
	var was_pad: bool = InputGlyphs.pad
	_test_every_language(a)
	var main = _boot(tree)
	var ui = main.board_ui
	a.is_true(ui != null, "Main has its case board")
	if ui != null:
		_test_the_tag(a, main, ui)
		_test_no_new_row(a, main, ui)
	ui.hide()
	_cleanup(main)
	InputGlyphs.mouse = was_mouse
	InputGlyphs.pad = was_pad
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
	FontFallbacks.apply(SettingsService.SOURCE_LANGUAGE)


func _test_the_tag(a, main, ui) -> void:
	InputGlyphs.pad = false
	InputGlyphs.mouse = true
	ui.refresh_glyphs()
	var slot := String(ui.focus_order[0])
	var offered: Array = ui._offered_nodes(slot)
	a.is_true(offered.size() >= 3, "The %s tab offers cards to pick between (%d)" % [slot, offered.size()])
	if offered.size() < 3:
		return
	a.equals(_tagged(ui), [], "Before any click on the list no row says click again")
	var target := offered.size() - 1
	var row := _row(ui, target)
	a.is_true(row.x >= 0.0, "Entry %d lies under some point of the screen" % target)
	if row.x < 0.0:
		return
	var node_id := String(offered[target])
	_click(ui, row)
	a.equals(wrapi(ui.option_index, 0, offered.size()), target, "A click picks entry %d" % target)
	a.is_true(not main.board.is_placed(slot, node_id), "and pins nothing")
	a.equals(_tagged(ui), [target], "The picked row, and only it, says %s" % AGAIN)
	a.equals(ui.get_node("HintLabel").text,
		"LEFT/RIGHT tab · UP/DOWN evidence · CLICK pin or unpin · ESC close · ~time holds here",
		"The hint row under the board is as it was")

	# Keys or a pad in use: the tag goes, and comes back with the mouse.
	InputGlyphs.mouse = false
	ui.refresh_glyphs()
	a.equals(_tagged(ui), [], "Keys in use: no row says click again")
	InputGlyphs.pad = true
	ui.refresh_glyphs()
	a.equals(_tagged(ui), [], "A pad in use: no row says click again")
	InputGlyphs.pad = false
	InputGlyphs.mouse = true
	ui.refresh_glyphs()
	a.equals(_tagged(ui), [target], "The mouse again: the picked row says it again")

	# The second click pins: the tag gives way to the pin's own.
	_click(ui, row)
	# The list offers only what the slot takes by type (_offered_nodes), and
	# place_node refuses only by type: the second click always pins.
	a.is_true(main.board.is_placed(slot, node_id), "The second click is ENTER: it pins %s" % node_id)
	if main.board.is_placed(slot, node_id):
		a.equals(_tagged(ui), [], "Pinned: no row says click again")
		var tags := _row_tags(ui, target)
		a.is_true(tags.has(tr_of("PINNED")) or tags.has(tr_of(BoardCanvas.UNCOUNTED)),
			"The pinned row wears the pin's tag (%s)" % [tags])
		_click(ui, row)
		a.is_true(not main.board.is_placed(slot, node_id), "A third click unpins")
		a.equals(_tagged(ui), [], "Unpinned by a click: the row does not ask for one more")

	# A pick the keys made says nothing; a click pick undone by the keys neither.
	_click(ui, _row(ui, 1))
	a.equals(_tagged(ui), [1], "A click on entry 1 picks it and its row says click again")
	_press(ui, "ui_down")
	a.equals(_tagged(ui), [], "DOWN moves the pick: no row says click again")
	_press(ui, "ui_up")
	a.equals(_tagged(ui), [], "UP back to entry 1: still nothing (the keys picked it)")
	_click(ui, _row(ui, 0))
	a.equals(_tagged(ui), [0], "A click on entry 0 picks it, tagged")
	_click(ui, _tab(ui, 1))
	a.equals(_tagged(ui), [], "Another tab: no row says click again")
	_click(ui, _tab(ui, 0))
	a.equals(_tagged(ui), [], "Back on the first tab: nothing either")
	_click(ui, _row(ui, 1))
	a.equals(_tagged(ui), [1], "Picked by a click again")
	ui.hide()
	ui.show()
	a.equals(_tagged(ui), [], "The board closed and reopened: nothing")

	# CONNECTIONS: a click picks a link, as in a slot, but no tag (it makes no pin).
	var relations: int = ui.focus_order.find("relations")
	if relations >= 0 and ui._available_relations().size() >= 2:
		_click(ui, _tab(ui, relations))
		_click(ui, _row(ui, 1))
		a.equals(wrapi(ui.option_index, 0, ui._available_relations().size()), 1, "CONNECTIONS: a click picks link 1")
		a.is_true(not ui.click_again_shown(), "CONNECTIONS: the board does not ask for a click to pin")
		a.equals(_tagged(ui), [], "CONNECTIONS: no row says click again")
	else:
		a.is_true(false, "CONNECTIONS offers links to pick between with every card in hand")


## At every TEXT SIZE the tag stays on the picked row's own line, so the second
## click at the same point lands on the same row.
func _test_no_new_row(a, main, ui) -> void:
	InputGlyphs.pad = false
	InputGlyphs.mouse = true
	for step in SettingsService.TEXT_SCALES:
		var scale := float(step)
		ui.set_text_scale(scale)
		ui.focus_tab(String(ui.focus_order[0]))
		var offered: Array = ui._offered_nodes(String(ui.focus_order[0]))
		for target in range(1, offered.size()):
			ui.option_index = 0
			ui.refresh_glyphs()
			var row := _row(ui, target)
			if row.x < 0.0:
				continue
			var rows_before := _entry_rows(ui, target)
			_click(ui, row)
			var at := "%d%%, entry %d" % [roundi(scale * 100.0), target]
			a.equals(_tagged(ui), [target], "%s: the picked row says click again" % at)
			a.equals(_entry_rows(ui, target), rows_before, "%s: the tag adds no row" % at)
			a.equals(ui.option_at(row), target, "%s: the point clicked is still the picked row" % at)
	ui.set_text_scale(1.0)


## The tag in every language: translated, and narrow enough that the title
## keeps at least a third of the row beside it at every TEXT SIZE.
func _test_every_language(a) -> void:
	var probe = (load("res://scenes/ui/case_board.tscn") as PackedScene).instantiate()
	var font: Font = (probe.get_node("HintKeys") as Control).get_theme_default_font()
	probe.free()
	var codes: Array = SettingsService.new("user://t35_probe_%d.json" % Time.get_ticks_usec()).available_codes()
	a.is_true(codes.size() >= 9, "Nine languages are offered (%d)" % codes.size())
	var room := BoardCanvas.RIGHT_PANE.size.x - BoardCanvas.OFFER_X - BoardCanvas.ICON_STEP - 8.0
	for code in codes:
		TranslationServer.set_locale(String(code))
		FontFallbacks.apply(String(code))
		var words := TranslationServer.translate(AGAIN)
		if code != "en":
			a.is_true(words != AGAIN and not words.is_empty(), "[%s] %s is translated" % [code, AGAIN])
		for step in SettingsService.TEXT_SCALES:
			var size := BoardCanvas.font_size_for(float(step))
			var width := ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
			a.is_true(width + 6.0 <= room * 2.0 / 3.0,
				"[%s] %d px: '%s' needs %d px, leaving the title less than a third of %d" % [code, size, words, width, room])
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
	FontFallbacks.apply(SettingsService.SOURCE_LANGUAGE)


func tr_of(key: String) -> String:
	return TranslationServer.translate(key)


## The indexes of the rows whose lines carry the tag, in the focused list.
func _tagged(ui) -> Array:
	var found := []
	var list := _list(ui)
	if list.is_empty():
		return found
	var entries: Array = list["entries"]
	for index in entries.size():
		if _row_tags(ui, index).has(tr_of(AGAIN)):
			found.append(index)
	return found


func _row_tags(ui, index: int) -> Array:
	var texts := []
	var list := _list(ui)
	if list.is_empty() or index >= (list["entries"] as Array).size():
		return texts
	for line in (list["entries"][index] as Dictionary)["lines"]:
		if bool((line as Dictionary).get("right", false)):
			texts.append(String(line["text"]))
	return texts


func _entry_rows(ui, index: int) -> int:
	var list := _list(ui)
	return int((list["entries"][index] as Dictionary)["rows"]) if not list.is_empty() else -1


func _list(ui) -> Dictionary:
	var canvas = ui.get_node("BoardCanvas")
	var font: Font = canvas._font()
	var focus := String(ui.focus_order[wrapi(ui.focus_index, 0, ui.focus_order.size())])
	return canvas.offer_list(font, focus, canvas._frame(font))


func _row(ui, index: int) -> Vector2:
	return _point_where(func(p: Vector2) -> bool: return ui.option_at(p) == index)


func _tab(ui, index: int) -> Vector2:
	return _point_where(func(p: Vector2) -> bool: return ui.tab_at(p) == index)


func _point_where(test: Callable) -> Vector2:
	for y in range(0, 360, 2):
		for x in range(0, 640, 3):
			var p := Vector2(x, y)
			if test.call(p):
				return p
	return Vector2(-1, -1)


func _click(ui, point: Vector2) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = point
		click.global_position = point
		ui._unhandled_input(click)


func _press(ui, action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	ui._unhandled_input(press)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	ui._unhandled_input(release)


func _boot(tree: SceneTree):
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test("user://saves_test_t35_%d" % Time.get_ticks_usec())
	main.saves.clear_saves()
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	var ui = main.board_ui
	if ui != null:
		var hand := AllCollected.new()
		for node_id in ui.node_definitions:
			var evidence_id := String((ui.node_definitions[node_id] as Dictionary).get("evidence_id", ""))
			if not evidence_id.is_empty():
				hand.ids.append(evidence_id)
		ui.evidence = hand
		ui.show()
	return main


func _cleanup(main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null:
		main.settings.clear()
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()
