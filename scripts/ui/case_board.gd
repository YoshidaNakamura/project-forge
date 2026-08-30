extends Control

signal report_requested

var board
var evidence
var node_definitions: Dictionary = {}
var clue_definitions: Dictionary = {}
var node_ids: Array[String] = []
var relation_options: Array[Dictionary] = []
# Slot ids come from the chapter's board schema; relations and report are the
# two fixed tail entries every chapter has.
var slot_order: Array[String] = ["actor", "sequence", "motive"]
var focus_order: Array[String] = ["actor", "sequence", "motive", "relations", "report"]
var focus_index := 0
var option_index := 0


func configure(model, schema: Dictionary, registry, clues: Array) -> void:
	board = model
	evidence = registry
	node_definitions.clear()
	clue_definitions.clear()
	node_ids.clear()
	relation_options.clear()
	slot_order.clear()
	for slot in schema.get("slots", []):
		if typeof(slot) != TYPE_DICTIONARY:
			continue
		var slot_id := String(slot.get("id", ""))
		if not slot_id.is_empty():
			slot_order.append(slot_id)
	if not slot_order.is_empty():
		focus_order = slot_order.duplicate()
		focus_order.append("relations")
		focus_order.append("report")
		focus_index = 0
		option_index = 0
	for node in schema.get("nodes", []):
		if typeof(node) != TYPE_DICTIONARY:
			continue
		var node_id := String(node.get("id", ""))
		if node_id.is_empty():
			continue
		node_ids.append(node_id)
		node_definitions[node_id] = node
	for clue in clues:
		if typeof(clue) != TYPE_DICTIONARY:
			continue
		var clue_id := String(clue.get("id", ""))
		if not clue_id.is_empty():
			clue_definitions[clue_id] = clue
	for relation in schema.get("allowed_relations", []):
		if typeof(relation) == TYPE_DICTIONARY:
			relation_options.append(relation.duplicate(true))
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_right"):
		focus_index = wrapi(focus_index + 1, 0, focus_order.size())
		option_index = 0
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left"):
		focus_index = wrapi(focus_index - 1, 0, focus_order.size())
		option_index = 0
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		option_index += 1
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		option_index -= 1
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_accept_current()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()


func _accept_current() -> void:
	if board == null:
		return
	var focus: String = focus_order[focus_index]
	if focus in slot_order:
		if node_ids.is_empty():
			return
		var node_id := node_ids[wrapi(option_index, 0, node_ids.size())]
		# Accept toggles: a card already on this slot comes back off, so a wrong
		# placement is never permanent.
		if board.has_method("is_placed") and board.is_placed(focus, node_id):
			board.remove_node(focus, node_id)
		else:
			board.place_node(focus, node_id)
			var evidence_id := String(node_definitions[node_id].get("evidence_id", ""))
			if not evidence_id.is_empty() and evidence != null:
				evidence.mark_reviewed(evidence_id)
	elif focus == "relations":
		if relation_options.is_empty():
			return
		var relation: Dictionary = relation_options[wrapi(option_index, 0, relation_options.size())]
		board.add_relation(
			String(relation.get("from", "")),
			String(relation.get("relation", "")),
			String(relation.get("to", ""))
		)
	else:
		report_requested.emit()
	_refresh()


func _refresh() -> void:
	var focus_label := get_node_or_null("FocusLabel") as Label
	var option_label := get_node_or_null("OptionLabel") as Label
	var evidence_text := get_node_or_null("EvidenceText") as Label
	var placed_label := get_node_or_null("PlacedLabel") as Label
	if focus_label == null or option_label == null or evidence_text == null or placed_label == null:
		return

	var focus: String = focus_order[focus_index]
	focus_label.text = "FOCUS: %s" % focus.to_upper()
	if focus in slot_order:
		if node_ids.is_empty():
			option_label.text = "NODE: (none)"
			evidence_text.text = ""
		else:
			var node_id := node_ids[wrapi(option_index, 0, node_ids.size())]
			var on_slot: bool = board != null and board.has_method("is_placed") and board.is_placed(focus, node_id)
			option_label.text = "NODE: %s   [%s]" % [
				String(node_definitions[node_id].get("label", node_id)),
				"ON BOARD - ENTER REMOVES" if on_slot else "ENTER PLACES",
			]
			var evidence_id := String(node_definitions[node_id].get("evidence_id", ""))
			if evidence_id.is_empty() or not clue_definitions.has(evidence_id):
				evidence_text.text = ""
			else:
				evidence_text.text = String(clue_definitions[evidence_id].get("body", ""))
	elif focus == "relations":
		if relation_options.is_empty():
			option_label.text = "(no relations)"
			evidence_text.text = ""
		else:
			var relation: Dictionary = relation_options[wrapi(option_index, 0, relation_options.size())]
			option_label.text = "%s %s %s" % [
				String(relation.get("from", "")),
				String(relation.get("relation", "")),
				String(relation.get("to", "")),
			]
			evidence_text.text = ""
	else:
		option_label.text = "OPEN REPORT"
		evidence_text.text = ""

	var placements: Dictionary = {}
	var relation_count := 0
	if board != null and board.has_method("snapshot"):
		var snap: Dictionary = board.snapshot()
		placements = snap.get("placements", {})
		relation_count = snap.get("relations", []).size()
	placed_label.text = "%s | RELATIONS: %d" % [_placement_summary(placements), relation_count]


func _placement_summary(placements: Dictionary) -> String:
	var parts: Array[String] = []
	for slot_id in slot_order:
		var names: Array[String] = []
		for node_id in placements.get(slot_id, []):
			var key := String(node_id)
			if node_definitions.has(key):
				names.append(String(node_definitions[key].get("label", key)))
			else:
				names.append(key)
		parts.append("%s: %s" % [slot_id.to_upper(), ", ".join(names) if not names.is_empty() else "-"])
	return "  ".join(parts)
