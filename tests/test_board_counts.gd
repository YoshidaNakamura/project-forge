extends RefCounted

## The board prices what the gate counts (studio review round 3, R3-01).
##
## The tabs, their OK-green and the FILE pane's "holds" counted every pin,
## while the gate counts collected, report-valid evidence: pin Mara Vale in
## ACTOR and the tab read 1/1 in green over a filing that was refused for a
## slot holding 0 of 1. Every slot tab offered people and places that no slot
## of shifts two and three accepts, and a pin that place_node() refused still
## played board_pin and marked the clue reviewed. And the report opened on
## its first conclusion - the right answer, in every shift.
##
## Walked over every registered chapter, at second zero, after the shift's
## work, and with the case built.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_counts_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var checked := 0
	while true:
		_drain(main)
		var id := String(main.content.get("id", ""))
		var canvas = main.board_ui.get_node("BoardCanvas")
		a.is_true(canvas != null, "%s: the board has its canvas" % id)
		if canvas == null:
			break
		# The harness has no live tree, so the canvas's _ready never ran.
		if canvas.panel == null:
			canvas.panel = main.board_ui

		# Second zero: nothing collected, every slot 0 of its minimum, DIM.
		_check_prices(a, main, canvas, id, "at second zero")
		_check_offers(a, main, id, "at second zero")
		a.equals(bool(main.board_ui.filing_readiness().get("ok", true)), false,
			"%s: the FILE pane finds nothing to file at second zero" % id)
		a.is_true(not String(main.board_ui.filing_readiness().get("step", "")).is_empty(),
			"%s: and names the shift's next step" % id)

		# A person is context, not evidence: no slot takes one (R4-17). Mara
		# Vale pinned alone to ACTOR read 0/1 against every conclusion, which
		# looked like a bug and quietly cleared her.
		for slot in main.content.get("board", {}).get("slots", []):
			var takes: Array = (slot as Dictionary).get("accepts", [])
			a.is_true(not takes.has("Person") and not takes.has("Place"),
				"%s: %s takes no person or place" % [id, (slot as Dictionary).get("id", "")])
		if id == "cargo_seal_breach":
			a.equals(main.board.place_node("actor", "mara"), false, "ACTOR does not take Mara Vale")
			a.equals(main.board_ui._offered_nodes("actor").has("mara"), false, "nor offers her")
			a.equals(canvas._pinned_tag("mara"), "named — not evidence", "A person's tag still says what she is")
			a.equals(canvas._pinned_tag("command_access", "actor"), "PINNED", "where evidence that counts reads PINNED")

		_check_card_hints(a, main, id)

		# The report opens with nothing chosen - never on the right answer.
		main._open_report()
		a.equals(main.report_ui.visible, true, "%s: the report opens" % id)
		a.equals(main.report_ui.selected_index, -1, "%s: with nothing chosen" % id)
		a.equals(main.report_ui._selected_id(), "", "%s: naming no conclusion" % id)
		a.is_true(main.report_ui._selected_id() != _canonical(main),
			"%s: and not the canonical one" % id)
		main.report_ui.hide()

		# The shift worked: the evidence is in, the board still empty.
		_work_the_shift(main)
		_drain(main)
		_check_prices(a, main, canvas, id, "with the shift worked")
		_check_offers(a, main, id, "with the shift worked")
		_check_refusal(a, main, id)
		_check_open_focus(a, main, id, false)

		# A card its slot takes by type but its clue does not name stands
		# there uncounted, and the slot reads short (R4 P7).
		if id == "cargo_seal_breach":
			_check_uncounted_pin(a, main, canvas)

		# The case built: every slot at its minimum, priced so, in green.
		_fill_board(main)
		_check_prices(a, main, canvas, id, "with the case built")
		for slot in main.content.get("board", {}).get("slots", []):
			var slot_id := String((slot as Dictionary).get("id", ""))
			a.equals(canvas._price_color(slot_id), UiPalette.OK,
				"%s: %s holds and is priced OK-green" % [id, slot_id])
		a.equals(bool(main.board_ui.filing_readiness().get("ok", false)), true,
			"%s: the FILE pane finds a conclusion to file" % id)
		_check_open_focus(a, main, id, true)

		checked += 1
		if not main.advance_to_next_chapter():
			break
	a.equals(checked, main.chapter_paths.size(), "Every registered chapter's board was priced")
	_cleanup(main)


## A card pinned where its clue does not name the slot says so (R4-02): it
## used to play board_pin under a green PINNED while the slot read short.
func _check_uncounted_pin(a, main, canvas) -> void:
	main.board_ui.show()
	var pins_before := _board_pin_players(main.board_ui)
	a.equals(main.board_ui._pin("sequence", "manifest_override"), true,
		"The countersign pins to SEQUENCE, which takes Evidence")
	a.equals(canvas._tab_price("sequence"), "0/2",
		"but SEQUENCE does not count it: its clue names ACTOR and MOTIVE")
	a.is_true(canvas.file_count_text(canvas._valid_in("sequence"), 2).ends_with("short"),
		"so the FILE pane reads SEQUENCE short")
	a.equals(_board_pin_players(main.board_ui), pins_before, "It plays no board_pin")
	a.equals(_last_cue(main.board_ui).ends_with("board_tick.wav"), true,
		"but the tick (got %s)" % _last_cue(main.board_ui))
	a.equals(canvas._pinned_tag("manifest_override", "sequence"), canvas.UNCOUNTED,
		"Its tag in SEQUENCE says it does not answer the slot")
	a.equals(canvas._pinned_tag("manifest_override", "actor"), "PINNED", "where in ACTOR it reads PINNED")
	var font: Font = canvas.get_theme_default_font()
	var entry: Dictionary = canvas.evidence_entry(font, "manifest_override", false, true, canvas._frame(font), "sequence")
	var tag: Dictionary = (entry["lines"] as Array).back()
	a.equals(String(tag["text"]), canvas.UNCOUNTED, "The evidence list shows the tag")
	a.equals(tag["color"], UiPalette.DIM, "in DIM, not OK-green")
	a.equals((entry["lines"] as Array)[0]["color"], UiPalette.DIM, "and the title is not inked as counted")
	main.board_ui._refresh()
	var readout := main.board_ui.get_node("EvidenceText") as Label
	var question := String(main.board_ui.slot_prompts.get("sequence", ""))
	a.is_true(not question.is_empty() and readout.text.contains(question),
		"The readout names SEQUENCE's question (got '%s')" % readout.text)
	a.equals(readout.get_theme_color("font_color"), UiPalette.DIM, "in DIM")
	a.equals(main.board.remove_node("sequence", "manifest_override"), true, "and it comes back off")
	var before := _board_pin_players(main.board_ui)
	a.equals(main.board_ui._pin("actor", "manifest_override"), true, "Pinned where its clue says it belongs")
	a.equals(_board_pin_players(main.board_ui), before + 1, "it plays board_pin")
	a.equals(main.board.remove_node("actor", "manifest_override"), true, "and comes back off")
	main.board_ui.hide()


## The board opens where the shift is (R4-27): on the slot the last evidence
## card named, once; on FILE, once, when the case first holds.
func _check_open_focus(a, main, id: String, holds: bool) -> void:
	var board_ui = main.board_ui
	if holds:
		a.equals(main.board_open_focus(), "report", "%s: with the case holding the board opens on FILE" % id)
		a.equals(main.board_open_focus(), "", "%s: once - after that it keeps its own tab" % id)
		board_ui.hide()
		board_ui.focus_index = 0
		main._board_file_offered = false
		main._unhandled_input(_press("open_board"))
		a.equals(board_ui.visible, true, "%s: B opens the board" % id)
		a.equals(String(board_ui.focus_order[board_ui.focus_index]), "report", "%s: on FILE" % id)
		board_ui.hide()
		return
	var clue: Dictionary = {}
	for entry in main.content.get("clues", []):
		if not String(main.evidence_card_slot(entry)).is_empty():
			clue = entry
	var slot := String(main.evidence_card_slot(clue))
	main._show_evidence_card(String(clue.get("id", "")))
	board_ui.hide()
	board_ui.focus_index = 0
	main._unhandled_input(_press("open_board"))
	a.equals(String(board_ui.focus_order[board_ui.focus_index]), slot,
		"%s: after %s's card the board opens on %s" % [id, clue.get("id", ""), slot])
	board_ui.focus_tab("")
	a.equals(String(board_ui.focus_order[board_ui.focus_index]), slot, "%s: an empty tab keeps the focus" % id)
	board_ui.hide()
	a.equals(main.board_open_focus(), "", "%s: and the card's slot is offered once" % id)


## The path of the last cue the board played.
func _last_cue(node: Node) -> String:
	for index in range(node.get_child_count() - 1, -1, -1):
		var player := node.get_child(index) as AudioStreamPlayer
		if player != null and player.stream != null:
			return player.stream.resource_path
	return ""


## Every slot tab's price is the gate's count over the authored minimum, and
## OK-green only at or above it.
func _check_prices(a, main, canvas, id: String, when: String) -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var minimum := int((slot as Dictionary).get("minimum", 0))
		var counted: int = main.board.valid_evidence_count(slot_id, main.evidence)
		a.equals(canvas._tab_price(slot_id), "%d/%d" % [counted, minimum],
			"%s: %s's tab prices the gate's count %s" % [id, slot_id, when])
		var expected: Color = UiPalette.OK if counted >= minimum else UiPalette.DIM
		a.equals(canvas._price_color(slot_id), expected,
			"%s: %s's price is OK-green only at its minimum %s" % [id, slot_id, when])


## A slot tab offers only nodes of a type it takes - so no slot of a chapter
## whose slots take no people or places offers one.
func _check_offers(a, main, id: String, when: String) -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var accepts: Array = (slot as Dictionary).get("accepts", [])
		for node_id in main.board_ui._offered_nodes(slot_id):
			var node: Dictionary = main.board_ui.node_definitions.get(String(node_id), {})
			var type := String(node.get("type", ""))
			a.is_true(accepts.has(type),
				"%s: %s offers %s, a %s, which it does not take (%s)" % [id, slot_id, node_id, type, when])
	# What the tabs do not offer is still on offer where it belongs.
	var people := 0
	for relation in main.board_ui._available_relations():
		for end in ["from", "to"]:
			var node: Dictionary = main.board_ui.node_definitions.get(String((relation as Dictionary).get(end, "")), {})
			if String(node.get("type", "")) in ["Person", "Place"]:
				people += 1
	if when != "at second zero":
		a.is_true(people > 0, "%s: people and places stay in CONNECTIONS" % id)


## The evidence card points at a slot that takes the clue's own node: for
## every clue that names slots, and in so many words for the 23:14 still,
## which used to read ACTOR - a slot that refuses a Time node.
func _check_card_hints(a, main, id: String) -> void:
	for entry in main.content.get("clues", []):
		var clue: Dictionary = entry
		var slots: Array = clue.get("slots", [])
		var hint: String = main.evidence_card_slot(clue)
		if slots.is_empty():
			a.equals(hint, "", "%s: %s names no slot, so its card points at none" % [id, clue.get("id", "")])
			continue
		a.is_true(slots.has(hint), "%s: %s's card points at one of its own slots (%s)" % [id, clue.get("id", ""), hint])
		a.is_true(main.board.accepts(hint).has(String(clue.get("node_type", ""))),
			"%s: %s's card points at a slot that takes its %s node" % [id, clue.get("id", ""), clue.get("node_type", "")])
	if id == "cargo_seal_breach":
		var still: Dictionary = {}
		for entry in main.content.get("clues", []):
			if String((entry as Dictionary).get("id", "")) == "camera_2314":
				still = entry
		a.equals(main.evidence_card_slot(still), "sequence", "The 23:14 still's card points at SEQUENCE")
		a.equals(main.hud.evidence_hint(main.evidence_card_slot(still)), "B case board · SEQUENCE",
			"in the card's own words")
		# A side scene's find is never on the board: its card points at the
		# shift log (R4-10).
		a.equals(main.hud.evidence_hint("", false), "L shift log", "A find the report cannot use points at the log")
		# Named ACTOR first, as it was, the card would still skip to SEQUENCE.
		a.equals(main.evidence_card_slot({"node_type": "Time", "slots": ["actor", "sequence"]}), "sequence",
			"A slot that refuses the node is skipped for one that takes it")


## A refused placement leaves the board as it was, plays no board_pin, marks
## nothing reviewed, and says why in the readout.
func _check_refusal(a, main, id: String) -> void:
	var pair := _rejected_pair(main)
	a.is_true(not pair.is_empty(), "%s: some slot refuses some node" % id)
	if pair.is_empty():
		return
	var slot_id := String(pair[0])
	var node_id := String(pair[1])
	# A pin is refused with the board up, as it only ever is in play; opening
	# the board is what starts it clean (R3-05's reopen rule, below).
	main.board_ui.show()
	var before: Dictionary = main.board.snapshot()
	var pins_before := _board_pin_players(main.board_ui)
	var evidence_id := String(main.board_ui.node_definitions[node_id].get("evidence_id", ""))
	var reviewed_before := false
	if not evidence_id.is_empty():
		reviewed_before = bool(main.evidence.get_record(evidence_id).get("reviewed", false))
	a.equals(main.board_ui._pin(slot_id, node_id), false,
		"%s: %s refuses %s" % [id, slot_id, node_id])
	a.equals(main.board.snapshot(), before, "%s: and the board is as it was" % id)
	a.equals(_board_pin_players(main.board_ui), pins_before, "%s: with no board_pin played" % id)
	if not evidence_id.is_empty():
		a.equals(bool(main.evidence.get_record(evidence_id).get("reviewed", false)), reviewed_before,
			"%s: and nothing marked reviewed" % id)
	main.board_ui._refresh()
	var readout := main.board_ui.get_node("EvidenceText") as Label
	a.is_true(readout.text.contains(slot_id.to_upper()), "%s: the readout names the slot (got '%s')" % [id, readout.text])
	a.equals(readout.get_theme_color("font_color"), UiPalette.DIM, "%s: in DIM" % id)
	# A key coming back up or the mouse moving over the board is not a press:
	# the line stays until one (it used to go with the ENTER's own release).
	main.board_ui.show()
	main.board_ui._unhandled_input(InputEventMouseMotion.new())
	main.board_ui._unhandled_input(_release("ui_accept"))
	main.board_ui._refresh()
	a.is_true(readout.text.contains(" does not take "),
		"%s: a release or the mouse does not take it down (got '%s')" % [id, readout.text])
	# The next press, with the board up as it is for any press, clears it.
	main.board_ui._unhandled_input(_press("ui_right"))
	a.equals(readout.text.contains(" does not take "), false, "%s: and it goes with the next press" % id)
	# Closed on a refusal and opened again, the board starts clean: the last
	# visit's refused pin is not this visit's (sprint A's verifier; R3-05).
	a.equals(main.board_ui._pin(slot_id, node_id), false, "%s: refused again" % id)
	main.board_ui._refresh()
	a.is_true(readout.text.contains(" does not take "), "%s: the line is up when the board closes" % id)
	main.board_ui.hide()
	main.board_ui.show()
	a.equals(main.board_ui._refused_line, "", "%s: reopened, the refusal is gone" % id)
	a.equals(readout.text.contains(" does not take "), false, "%s: and the readout no longer carries it" % id)
	a.equals(readout.has_theme_color_override("font_color"), false, "%s: nor its DIM" % id)
	main.board_ui.hide()


## A (slot, node) the slot's types refuse, preferring a collected clue.
func _rejected_pair(main) -> Array:
	var fallback: Array = []
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var accepts: Array = (slot as Dictionary).get("accepts", [])
		for node in main.content.get("board", {}).get("nodes", []):
			var definition: Dictionary = node
			if accepts.has(String(definition.get("type", ""))):
				continue
			var pair := [slot_id, String(definition.get("id", ""))]
			if not String(definition.get("evidence_id", "")).is_empty():
				return pair
			if fallback.is_empty():
				fallback = pair
	return fallback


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


## Place nodes until every slot meets its minimum - only what the slot takes,
## the way the tab now offers it, and only a clue that names the slot (P7).
func _fill_board(main) -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var minimum := int((slot as Dictionary).get("minimum", 0))
		var counted := 0
		for node_id in main.board_ui._offered_nodes(slot_id):
			if counted >= minimum:
				break
			var node: Dictionary = main.board_ui.node_definitions.get(String(node_id), {})
			var evidence_id := String(node.get("evidence_id", ""))
			if evidence_id.is_empty() or not main.evidence.slots_for(evidence_id).has(slot_id):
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


## The same key coming back up.
func _release(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = false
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
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
