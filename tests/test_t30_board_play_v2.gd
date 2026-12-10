extends RefCounted

## T30: the board as play, behind one switch (SettingsService.board_play_v2,
## off in every preset). T28's proposals 2 and 1, docs/reviews/T28-board-as-play.md.
##
## With the switch on:
## (2) a slot shows only what is pinned ("N pinned"), never OK-green; a card
##     pinned where its clue does not count reads and sounds like any other;
##     the evidence card and the board's opening tab no longer name the slot
##     a clue counts in; a refused filing says how many slots fall short and
##     names none (R3-01: players must not stall with no number at all).
## (1) the player draws card - verb - card links of their own, wrong ones
##     included; with three true links on the board it stamps "THREE LINKS
##     HOLD" and names none. Links still do not gate filing.
## With it off the board is b102's (the rest of the suite pins that).

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	_state_rules(a)
	SettingsService.board_v2_forced = 1
	_on(a)
	SettingsService.board_v2_forced = 0
	_off(a)
	SettingsService.board_v2_forced = -1


## The board's own rules, on a bare CaseBoardState.
func _state_rules(a) -> void:
	var schema := _chapter_board("res://content/chapter_1.json")
	var state := CaseBoardState.new()
	state.configure(schema)
	SettingsService.board_v2_forced = 0
	a.equals(state.add_relation("mara", "authorized", "bay_c"), false, "Off: a link the key does not hold is refused")
	SettingsService.board_v2_forced = 1
	a.equals(state.add_relation("mara", "authorized", "bay_c"), true, "On: a wrong link is the player's to draw")
	a.equals(state.add_relation("mara", "teleported", "bay_c"), false, "but not with a verb the shift has not got")
	a.equals(state.add_relation("mara", "was_at", "nobody"), false, "nor to a card the shift has not got")
	a.equals(state.add_relation("mara", "was_at", "mara"), false, "nor from a card to itself")
	a.equals(state.true_link_count(), 0, "A wrong link is not a true one")
	a.equals(state.add_relation("mara", "was_at", "bay_c"), true, "A true link draws")
	a.equals(state.true_link_count(), 1, "and counts as true")
	a.equals(state.add_relation("mara", "was_at", "bay_c"), true, "Drawn twice")
	a.equals((state.snapshot()["relations"] as Array).size(), 2, "it stands once")
	var saved: Dictionary = state.snapshot()
	var again := CaseBoardState.new()
	again.configure(schema)
	a.equals(again.restore(saved), true, "On: a board with a wrong link restores")
	a.equals(again.snapshot(), saved, "as it was saved")
	a.equals(state.remove_relation("mara", "authorized", "bay_c"), true, "A drawn link comes back off")
	a.equals(state.remove_relation("mara", "authorized", "bay_c"), false, "once")
	a.equals(state.true_link_count(), 1, "the true one stays")
	SettingsService.board_v2_forced = 0
	var strict := CaseBoardState.new()
	strict.configure(schema)
	a.equals(strict.restore(saved), false, "Off: a save with a wrong link is not this board's")
	SettingsService.board_v2_forced = -1


func _on(a) -> void:
	var main = _boot(a, "user://saves_test_t30_on_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	var canvas = main.board_ui.get_node("BoardCanvas")
	if canvas.panel == null:
		canvas.panel = main.board_ui
	var board_ui = main.board_ui

	# Second zero: the tabs show pins, not a price against a minimum.
	for slot_id in board_ui.slot_order:
		a.equals(canvas._tab_price(slot_id), "0 pinned", "On: %s's tab reads 0 pinned at second zero" % slot_id)
		a.is_true(canvas._price_color(slot_id) != UiPalette.OK, "On: and is not OK-green")

	# The evidence card names no slot, so the board does not open on one.
	for clue in main.content.get("clues", []):
		a.equals(main.evidence_card_slot(clue), "", "On: %s's card names no slot" % (clue as Dictionary).get("id", ""))

	_work_the_shift(main)
	_drain(main)
	board_ui.show()

	# A card pinned where it does not count reads and sounds like one that does.
	var pins := _board_pin_players(board_ui)
	a.equals(board_ui._pin("sequence", "manifest_override"), true, "On: the countersign pins to SEQUENCE")
	a.equals(_board_pin_players(board_ui), pins + 1, "On: with the pin's own sound")
	a.equals(board_ui._refused_line, "", "On: and no line that it does not count")
	a.equals(canvas._tab_price("sequence"), "1 pinned", "On: SEQUENCE reads 1 pinned")
	a.equals(canvas._pinned_tag("manifest_override", "sequence"), "PINNED", "On: tagged PINNED like any pin")
	a.equals(board_ui._pin("actor", "command_access"), true, "On: the access log pins to ACTOR, where it counts")
	a.equals(canvas._tab_price("actor"), "1 pinned", "On: ACTOR reads 1 pinned")
	a.equals(canvas._price_color("actor"), canvas._price_color("sequence"),
		"On: a slot that holds is priced in the same ink as one that does not")
	var font: Font = canvas.get_theme_default_font()
	var f: Dictionary = canvas._frame(font)
	var wrong: Dictionary = canvas.evidence_entry(font, "manifest_override", false, true, f, "sequence")
	var right: Dictionary = canvas.evidence_entry(font, "command_access", false, true, f, "actor")
	a.equals(_colors(wrong), _colors(right), "On: the evidence list inks both pins alike")
	a.is_true(not _colors(right).has(UiPalette.OK), "On: and neither in OK-green")
	a.equals(canvas.file_slot_text("actor"), canvas.file_slot_text("sequence").replace("sequence", "actor"),
		"On: the FILE pane's lines are counts of pins")
	a.is_true(not canvas.file_slot_text("actor").contains("/") and not canvas.file_slot_text("actor").contains("holds"),
		"On: FILE says nothing of holds or short (got '%s')" % canvas.file_slot_text("actor"))
	a.is_true(canvas.file_slot_color("actor") != UiPalette.OK, "On: FILE's line is not OK-green")

	# The refusal: how many slots fall short, none named.
	var canonical := _canonical(main)
	var lines: Array = main.report_readiness(canonical).get("lines", [])
	var total: int = (main.content.get("board", {}).get("slots", []) as Array).size()
	a.is_true(lines.has(tr(main.SHORT_COUNT_LINE) % [total - 1, total]),
		"On: the refusal counts %d of %d slots short (got %s)" % [total - 1, total, lines])
	for line in lines:
		for slot_id in board_ui.slot_order:
			a.is_true(not String(line).contains(tr(String(slot_id).to_upper())),
				"On: the refusal names no slot (got '%s')" % line)
		a.is_true(not String(line).contains("Short:"), "On: and no Short: line")
	a.equals(main.board.remove_node("sequence", "manifest_override"), true, "the countersign comes off")

	# The case built: still no green, and the board does not jump to FILE.
	_fill_board(main)
	a.equals(bool(main.report_readiness(canonical).get("ok", false)), true, "On: the full case files")
	for slot_id in board_ui.slot_order:
		a.is_true(canvas._price_color(slot_id) != UiPalette.OK, "On: %s full, still not OK-green" % slot_id)
		a.is_true(canvas._tab_price(slot_id).ends_with("pinned"), "On: %s full reads pins" % slot_id)
	a.is_true(canvas.file_frame_color() != UiPalette.OK, "On: the FILE plate's frame is not OK-green")
	a.equals(main.board_open_focus(), "", "On: the board does not open on FILE because the case holds")

	# (1) Links: picked card, verb, card - wrong ones drawn as freely.
	board_ui.focus_tab("relations")
	a.equals(board_ui.link_step, 0, "On: CONNECTIONS starts at the first card")
	var verbs: Array = board_ui.link_verbs()
	for relation in main.content.get("board", {}).get("allowed_relations", []):
		a.is_true(verbs.has(String((relation as Dictionary).get("relation", ""))),
			"On: the verbs include %s" % (relation as Dictionary).get("relation", ""))
	a.equals(verbs.size(), _unique_verbs(main).size(), "On: each verb offered once")
	_draw(a, board_ui, "mara", "authorized", "bay_c")
	_draw(a, board_ui, "seal_marks", "contradicts", "mara")
	_draw(a, board_ui, "time_2314", "supports", "seal_marks")
	a.equals((main.board.snapshot()["relations"] as Array).size(), 3, "On: three wrong links stand")
	a.equals(canvas.link_stamp_text(), "", "On: three wrong links stamp nothing")
	_draw(a, board_ui, "mara", "was_at", "bay_c")
	_draw(a, board_ui, "command_access", "authorized", "bay_c")
	a.equals(canvas.link_stamp_text(), "", "On: two true links stamp nothing")
	# ESC mid-link steps back, not out of the board.
	_pick(board_ui, "node", "seal_marks")
	board_ui._accept_current()
	a.equals(board_ui.link_step, 1, "On: a first card picked, the verb is next")
	board_ui._unhandled_input(_press("ui_cancel"))
	a.equals(board_ui.link_step, 0, "On: ESC goes back to the first card")
	a.equals(board_ui.visible, true, "On: and leaves the board up")
	_draw(a, board_ui, "seal_marks", "moved_accessed", "bay_c")
	var stamp: String = canvas.link_stamp_text()
	a.equals(stamp, tr(canvas.LINK_STAMP), "On: the third true link stamps THREE LINKS HOLD")
	for node_id in board_ui.node_ids:
		a.is_true(not stamp.contains(board_ui._node_label(node_id)), "On: the stamp names no card")
	a.equals(main.board.true_link_count(), 3, "On: three of six links on the board are true")
	# Taking a link back off: from the first step's list.
	_pick(board_ui, "link", "mara|authorized|bay_c")
	board_ui._accept_current()
	a.equals((main.board.snapshot()["relations"] as Array).size(), 5, "On: a drawn link comes off from the list")
	a.equals(canvas.link_stamp_text(), tr(canvas.LINK_STAMP), "On: the true ones still hold")
	# A stamp earned stays: taking a true link off must not show which it was
	# (fresh review T30: remove-and-watch was a free oracle).
	_pick(board_ui, "link", "mara|was_at|bay_c")
	board_ui._accept_current()
	a.equals(main.board.true_link_count(), 2, "On: a true link taken off")
	a.equals(canvas.link_stamp_text(), tr(canvas.LINK_STAMP), "On: and the stamp stays, telling nothing")
	# A click on the hint row's ESC pair mid-link steps back, as ESC does.
	_pick(board_ui, "node", "mara")
	board_ui._accept_current()
	a.equals(board_ui.link_step, 1, "On: a first piece picked again")
	board_ui._take_click(board_ui._close_pair_rect().get_center())
	a.equals(board_ui.link_step, 0, "On: a click on ESC steps back")
	a.equals(board_ui.visible, true, "On: and does not close the board")
	a.equals(bool(main.report_readiness(canonical).get("ok", false)), true, "On: links do not gate filing")
	board_ui.hide()

	# Every shift: three true links drawn through the picker stamp.
	while true:
		var id := String(main.content.get("id", ""))
		_work_the_shift(main)
		_drain(main)
		board_ui.show()
		board_ui.focus_tab("relations")
		var drawn := 0
		for relation in main.content.get("board", {}).get("allowed_relations", []):
			if drawn >= 3:
				break
			var r: Dictionary = relation
			if not (board_ui._is_available(String(r["from"])) and board_ui._is_available(String(r["to"]))):
				continue
			_draw(a, board_ui, String(r["from"]), String(r["relation"]), String(r["to"]))
			drawn += 1
		a.equals(drawn, 3, "%s: three true links can be drawn" % id)
		a.equals(canvas.link_stamp_text(), tr(canvas.LINK_STAMP), "%s: and stamp" % id)
		board_ui.hide()
		if not main.advance_to_next_chapter():
			break
	_cleanup(main)


func _off(a) -> void:
	var main = _boot(a, "user://saves_test_t30_off_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	var canvas = main.board_ui.get_node("BoardCanvas")
	if canvas.panel == null:
		canvas.panel = main.board_ui
	a.equals(canvas._tab_price("actor"), "0/1", "Off: ACTOR prices 0/1 as in b102")
	var pointed := 0
	for clue in main.content.get("clues", []):
		if not main.evidence_card_slot(clue).is_empty():
			pointed += 1
	a.is_true(pointed > 0, "Off: evidence cards still name their slot")
	_work_the_shift(main)
	_drain(main)
	_fill_board(main)
	a.equals(canvas._price_color("actor"), UiPalette.OK, "Off: a full slot is OK-green")
	a.equals(main.board.add_relation("mara", "authorized", "bay_c"), false, "Off: a wrong link is refused")
	a.equals(canvas.link_stamp_text(), "", "Off: no stamp")
	_cleanup(main)


## Draw from - verb - to through the picker, as ENTER does.
func _draw(a, board_ui, from_id: String, verb: String, to_id: String) -> void:
	a.equals(board_ui.link_step, 0, "picker at the first card before %s %s %s" % [from_id, verb, to_id])
	a.is_true(_pick(board_ui, "node", from_id), "%s is on offer first" % from_id)
	board_ui._accept_current()
	a.is_true(_pick(board_ui, "verb", verb), "%s is on offer as a verb" % verb)
	board_ui._accept_current()
	a.is_true(_pick(board_ui, "node", to_id), "%s is on offer second" % to_id)
	board_ui._accept_current()
	var key := "%s|%s|%s" % [from_id, verb, to_id]
	var found := false
	for relation in board_ui.board.snapshot()["relations"]:
		var r: Dictionary = relation
		if "%s|%s|%s" % [r["from"], r["relation"], r["to"]] == key:
			found = true
	a.is_true(found, "%s is on the board" % key)


## Point option_index at the choice of `kind` whose id is `id`.
func _pick(board_ui, kind: String, id: String) -> bool:
	var choices: Array = board_ui.link_choices()
	for index in choices.size():
		var choice: Dictionary = choices[index]
		if String(choice["kind"]) == kind and String(choice["id"]) == id:
			board_ui.option_index = index
			return true
	return false


func _colors(entry: Dictionary) -> Array:
	var colors: Array = []
	for line in entry["lines"]:
		colors.append((line as Dictionary)["color"])
	return colors


func _unique_verbs(main) -> Array:
	var verbs: Array = []
	for relation in main.content.get("board", {}).get("allowed_relations", []):
		var verb := String((relation as Dictionary).get("relation", ""))
		if not verbs.has(verb):
			verbs.append(verb)
	return verbs


func _chapter_board(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	return (data as Dictionary).get("board", {}) if typeof(data) == TYPE_DICTIONARY else {}


func _board_pin_players(node: Node) -> int:
	var count := 0
	for child in node.get_children():
		var player := child as AudioStreamPlayer
		if player != null and player.stream != null and player.stream.resource_path.ends_with("board_pin.wav"):
			count += 1
	return count


func _canonical(main) -> String:
	for entry in main.content.get("reports", []):
		if bool((entry as Dictionary).get("is_canonical", false)):
			return String((entry as Dictionary).get("id", ""))
	return ""


func _fill_board(main) -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var minimum := int((slot as Dictionary).get("minimum", 0))
		var counted: int = main.board.valid_evidence_count(slot_id, main.evidence)
		for node_id in main.board_ui._offered_nodes(slot_id):
			if counted >= minimum:
				break
			var node: Dictionary = main.board_ui.node_definitions.get(String(node_id), {})
			var evidence_id := String(node.get("evidence_id", ""))
			if evidence_id.is_empty() or not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			if main.board.is_placed(slot_id, String(node_id)):
				continue
			if main.board_ui._pin(slot_id, String(node_id)):
				counted += 1


func _work_the_shift(main) -> void:
	for _pass in 24:
		var moved := false
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
			if String(action.get("id", "")) in main.chapter.applied_interactions:
				continue
			if String(action.get("id", "")) == "submit_report":
				continue
			if not main.interaction.conditions_met(action, main.chapter.flags):
				continue
			main.commit_interaction(InteractionResult.from_content(action))
			moved = true
			break
		if not moved:
			return


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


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
	main.queue_free()
