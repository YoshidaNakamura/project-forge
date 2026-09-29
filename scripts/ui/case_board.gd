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
var slot_prompts: Dictionary = {}
var slot_minimums: Dictionary = {}
var central_question := ""
var focus_order: Array[String] = ["actor", "sequence", "motive", "relations", "report"]
var focus_index := 0
var option_index := 0

## Authored relation verbs are ids. This is the one place they become words:
## the board's panes, the readout and the tests all ask here.
const VERB_WORDS := {
	"occurred_before_after": "before / after",
	"moved_accessed": "moved / accessed",
	"was_at": "was at",
}



## The house frame (studio review, UI-01), its tab cyan - the board: time holds here.
func _ready() -> void:
	UiFrame.apply(get_node_or_null("Backdrop") as NinePatchRect)

func verb_words(id: String) -> String:
	return String(VERB_WORDS.get(id, id.replace("_", " ")))


func configure(model, schema: Dictionary, registry, clues: Array) -> void:
	board = model
	evidence = registry
	node_definitions.clear()
	clue_definitions.clear()
	node_ids.clear()
	relation_options.clear()
	slot_order.clear()
	slot_prompts.clear()
	slot_minimums.clear()
	for slot in schema.get("slots", []):
		if typeof(slot) != TYPE_DICTIONARY:
			continue
		var slot_id := String(slot.get("id", ""))
		if not slot_id.is_empty():
			slot_order.append(slot_id)
			slot_prompts[slot_id] = String(slot.get("prompt", ""))
			slot_minimums[slot_id] = int(slot.get("minimum", 0))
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


## The board is a place to arrange what you have found, not a place to read the
## chapter. A node backed by evidence appears only once that evidence is
## collected; nodes with no evidence (people, places) are things the player can
## already see in the room, so they are always available.
## The chapter's question becomes the board's standing header. The old title
## line's teaching ("arranging evidence does not advance time") moves to the
## hint row at the bottom, where the other controls already live.
func set_question(question: String) -> void:
	central_question = question
	var title := get_node_or_null("Title") as Label
	if title == null:
		return
	if question.is_empty():
		title.text = "CASE BOARD"
	else:
		title.text = question


func _is_available(node_id: String) -> bool:
	if not node_definitions.has(node_id):
		return false
	var evidence_id := String((node_definitions[node_id] as Dictionary).get("evidence_id", ""))
	if evidence_id.is_empty():
		return true
	if evidence == null or not evidence.has_method("collected_ids"):
		return false
	return evidence_id in evidence.collected_ids()


func _available_nodes() -> Array[String]:
	var available: Array[String] = []
	for node_id in node_ids:
		if _is_available(node_id):
			available.append(node_id)
	return available


## A relation is only offered once both of its endpoints are available, so the
## relation list cannot spell out a conclusion the player has not earned.
func _available_relations() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for relation in relation_options:
		var from_id := String(relation.get("from", ""))
		var to_id := String(relation.get("to", ""))
		if _is_available(from_id) and _is_available(to_id):
			available.append(relation)
	return available


func _node_label(node_id: String) -> String:
	if node_definitions.has(node_id):
		return String((node_definitions[node_id] as Dictionary).get("label", node_id))
	return node_id


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
	if event.is_action_pressed("ui_right"):
		focus_index = wrapi(focus_index + 1, 0, focus_order.size())
		option_index = 0
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_left"):
		focus_index = wrapi(focus_index - 1, 0, focus_order.size())
		option_index = 0
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_down"):
		option_index += 1
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_up"):
		option_index -= 1
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_accept", false, true):
		# Exact: ALT+ENTER is the full-screen key, not a pin (R3-02).
		_accept_current()
		_mark_input_handled()
	elif event.is_action_pressed("ui_cancel"):
		hide()
		_mark_input_handled()


func _accept_current() -> void:
	if board == null:
		return
	var focus: String = focus_order[focus_index]
	if focus in slot_order:
		var available := _available_nodes()
		if available.is_empty():
			return
		var node_id := available[wrapi(option_index, 0, available.size())]
		# Accept toggles: a card already on this slot comes back off, so a wrong
		# placement is never permanent.
		if board.has_method("is_placed") and board.is_placed(focus, node_id):
			board.remove_node(focus, node_id)
			UiMotion.cue(self, "res://assets/audio/board_tick.wav", -8.0)
		else:
			board.place_node(focus, node_id)
			UiMotion.cue(self, "res://assets/audio/board_pin.wav", -6.0)
			var evidence_id := String(node_definitions[node_id].get("evidence_id", ""))
			if not evidence_id.is_empty() and evidence != null:
				evidence.mark_reviewed(evidence_id)
	elif focus == "relations":
		var offered := _available_relations()
		if offered.is_empty():
			return
		var relation: Dictionary = offered[wrapi(option_index, 0, offered.size())]
		UiMotion.cue(self, "res://assets/audio/board_pin.wav", -6.0)
		board.add_relation(
			String(relation.get("from", "")),
			String(relation.get("relation", "")),
			String(relation.get("to", ""))
		)
	else:
		report_requested.emit()
	_refresh()


func _refresh() -> void:
	var canvas := get_node_or_null("BoardCanvas")
	if canvas != null:
		canvas.queue_redraw()
	var focus_label := get_node_or_null("FocusLabel") as Label
	var option_label := get_node_or_null("OptionLabel") as Label
	var evidence_text := get_node_or_null("EvidenceText") as Label
	var placed_label := get_node_or_null("PlacedLabel") as Label
	if focus_label == null or option_label == null or evidence_text == null or placed_label == null:
		return

	var focus: String = focus_order[focus_index]
	var prompt := String(slot_prompts.get(focus, ""))
	if prompt.is_empty():
		focus_label.text = "FOCUS: %s" % focus.to_upper()
	else:
		focus_label.text = "%s  %s" % [focus.to_upper(), prompt]
	if focus in slot_order:
		var available := _available_nodes()
		if available.is_empty():
			option_label.text = "NOTHING GATHERED YET"
			evidence_text.text = ""
		else:
			var node_id := available[wrapi(option_index, 0, available.size())]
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
		var offered := _available_relations()
		if offered.is_empty():
			option_label.text = "NO CONNECTIONS AVAILABLE YET"
		else:
			var relation: Dictionary = offered[wrapi(option_index, 0, offered.size())]
			option_label.text = "%s  %s  %s" % [
				_node_label(String(relation.get("from", ""))),
				verb_words(String(relation.get("relation", ""))),
				_node_label(String(relation.get("to", ""))),
			]
		# The case as built, reviewable. Until this, a placed connection
		# existed only as a count - reviewing your own reasoning meant
		# remembering it.
		evidence_text.text = _placed_relations_text()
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


func _placed_relations_text() -> String:
	if board == null or not board.has_method("snapshot"):
		return ""
	var placed: Array = (board.snapshot() as Dictionary).get("relations", [])
	if placed.is_empty():
		return "NO CONNECTIONS MADE YET"
	var lines: Array[String] = ["ON THE BOARD:"]
	for relation in placed:
		lines.append("%s — %s — %s" % [
			_node_label(String((relation as Dictionary).get("from", ""))),
			verb_words(String((relation as Dictionary).get("relation", ""))),
			_node_label(String((relation as Dictionary).get("to", ""))),
		])
	return "\n".join(lines)


## Each slot carries its count against the chapter's authored minimum, so the
## only way to learn whether the case is complete is no longer to fire the
## irreversible submit and see what happens.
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
		var minimum: int = int(slot_minimums.get(slot_id, 0))
		parts.append("%s %d/%d: %s" % [
			slot_id.to_upper(),
			names.size(),
			minimum,
			", ".join(names) if not names.is_empty() else "-",
		])
	return "  ".join(parts)


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
