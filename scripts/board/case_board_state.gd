class_name CaseBoardState
extends RefCounted

const EvidenceRegistryScript := preload("res://scripts/evidence/evidence_registry.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

var _schema: Dictionary = {}
var _nodes: Dictionary = {}
var _slots: Dictionary = {}
var _placements: Dictionary = {}
var _relations: Array = []
## T30: the most sets of three true links this board has held since it was
## configured or restored. A stamp once earned stays, so taking a link back
## off never shows whether it was true (fresh review: remove-and-watch).
var _stamps_earned := 0


func configure(authored_schema: Dictionary) -> void:
	_schema = authored_schema.duplicate(true)
	_nodes = {}
	_slots = {}
	for node in _schema.get("nodes", []):
		if typeof(node) != TYPE_DICTIONARY:
			continue
		var node_id: Variant = node.get("id")
		if typeof(node_id) == TYPE_STRING:
			_nodes[node_id] = node
	for slot in _schema.get("slots", []):
		if typeof(slot) != TYPE_DICTIONARY:
			continue
		var slot_id: Variant = slot.get("id")
		if typeof(slot_id) == TYPE_STRING:
			_slots[slot_id] = slot
	_placements = {}
	_relations = []
	_stamps_earned = 0


func node_count() -> int:
	return _nodes.size()


## The node types a slot takes ([] for a slot the schema does not have): the
## board's tabs offer only what would place, and the evidence card points at
## a slot that takes the clue.
func accepts(slot_id: String) -> Array:
	if not _slots.has(slot_id):
		return []
	return ((_slots[slot_id] as Dictionary).get("accepts", []) as Array).duplicate()


func place_node(slot_id: String, node_id: String) -> bool:
	if not _slots.has(slot_id) or not _nodes.has(node_id):
		return false
	var slot: Dictionary = _slots[slot_id]
	var node: Dictionary = _nodes[node_id]
	var accepts: Array = slot.get("accepts", [])
	if node.get("type") not in accepts:
		return false
	if not _placements.has(slot_id):
		_placements[slot_id] = []
	var placed: Array = _placements[slot_id]
	if node_id in placed:
		return true
	placed.append(node_id)
	return true


func is_placed(slot_id: String, node_id: String) -> bool:
	if not _placements.has(slot_id):
		return false
	return node_id in (_placements[slot_id] as Array)


func remove_node(slot_id: String, node_id: String) -> bool:
	# Deduction requires taking a card back; a board that only accepts additions
	# punishes the exploratory thinking the free-arrangement rule exists to allow.
	if not _slots.has(slot_id) or not _placements.has(slot_id):
		return false
	var placed: Array = _placements[slot_id]
	var index := placed.find(node_id)
	if index < 0:
		return false
	placed.remove_at(index)
	if placed.is_empty():
		_placements.erase(slot_id)
	return true


func add_relation(from_id: String, relation: String, to_id: String) -> bool:
	var candidate := {"from": from_id, "relation": relation, "to": to_id}
	if not _is_drawable(candidate):
		return false
	for existing in _relations:
		if existing == candidate:
			return true
	_relations.append(candidate.duplicate(true))
	_stamps_earned = maxi(_stamps_earned, floori(float(true_link_count()) / 3.0))
	return true


## Take a drawn link back off (T30: wrong links stay until the player does).
func remove_relation(from_id: String, relation: String, to_id: String) -> bool:
	var index := _relations.find({"from": from_id, "relation": relation, "to": to_id})
	if index < 0:
		return false
	_relations.remove_at(index)
	return true


## The links on the board the chapter's answer key holds (its authored
## allowed_relations). Off the switch every link is one of them.
func true_link_count() -> int:
	var count := 0
	for relation in _relations:
		if _is_allowed_relation(relation):
			count += 1
	return count


## The stamps earned (sets of three true links, at their most): what the
## board shows, never the live count.
func stamps_earned() -> int:
	return _stamps_earned


## The verbs the chapter's links use, each once, in authored order: what the
## T30 picker offers between two cards.
func verbs() -> Array[String]:
	var found: Array[String] = []
	for allowed in _schema.get("allowed_relations", []):
		if typeof(allowed) == TYPE_DICTIONARY:
			var verb := String(allowed.get("relation", ""))
			if not verb.is_empty() and not found.has(verb):
				found.append(verb)
	return found


## A link this board will hold: one the key holds; with board_play_v2 on,
## any two different cards of the chapter joined by one of its verbs - the
## player's claim, right or wrong (T28 proposal 1).
func _is_drawable(candidate: Dictionary) -> bool:
	if not SettingsService.board_play_v2():
		return _is_allowed_relation(candidate)
	var from_id: Variant = candidate.get("from")
	var to_id: Variant = candidate.get("to")
	return _nodes.has(from_id) and _nodes.has(to_id) and from_id != to_id \
		and verbs().has(String(candidate.get("relation", "")))


## How many distinct pieces of report-valid, collected evidence stand in a
## slot whose clue names it (its authored `slots`; R4 P7: a card that only
## fits by type stands there, uncounted, and the slot reads short). The ONE
## place the counting rule lives: the pass/fail check below and the refusal
## message that names what is missing both call this, so they can never
## disagree about what counts.
func valid_evidence_count(slot_id: String, evidence: RefCounted) -> int:
	if evidence == null or not evidence is EvidenceRegistryScript:
		return 0
	if not _placements.has(slot_id):
		return 0
	var counted: Dictionary = {}
	for node_id in _placements[slot_id]:
		if not _nodes.has(node_id):
			continue
		var node: Dictionary = _nodes[node_id]
		if not node.has("evidence_id"):
			continue
		var evidence_id: Variant = node["evidence_id"]
		if typeof(evidence_id) != TYPE_STRING:
			continue
		if counted.has(evidence_id):
			continue
		var record: Dictionary = evidence.get_record(evidence_id)
		if record.is_empty():
			continue
		if not record.get("valid_for_report", false):
			continue
		if not (evidence.slots_for(evidence_id) as Array).has(slot_id):
			continue
		counted[evidence_id] = true
	return counted.size()


func required_slots_filled(required: Array, evidence: RefCounted) -> bool:
	if evidence == null or not evidence is EvidenceRegistryScript:
		return false
	for required_slot in required:
		if typeof(required_slot) != TYPE_STRING:
			return false
		var slot_id: String = required_slot
		if not _slots.has(slot_id):
			return false
		var minimum: int = int((_slots[slot_id] as Dictionary).get("minimum", 0))
		if valid_evidence_count(slot_id, evidence) < maxi(1, minimum):
			return false
	return true


func snapshot() -> Dictionary:
	return {
		"placements": _placements.duplicate(true),
		"relations": _relations.duplicate(true),
	}


## Whether the saved board was taken: false, and nothing changed, for a pin
## or a link this build's board cannot hold (R4-21).
func restore(data: Dictionary) -> bool:
	if not data.has("placements") or typeof(data["placements"]) != TYPE_DICTIONARY:
		return false
	if not data.has("relations") or typeof(data["relations"]) != TYPE_ARRAY:
		return false

	var next_placements: Dictionary = {}
	var placements_data: Dictionary = data["placements"]
	for slot_key in placements_data:
		if typeof(slot_key) != TYPE_STRING or not _slots.has(slot_key):
			return false
		var value: Variant = placements_data[slot_key]
		if typeof(value) != TYPE_ARRAY:
			return false
		var slot: Dictionary = _slots[slot_key]
		var accepts: Array = slot.get("accepts", [])
		var seen: Dictionary = {}
		var next_nodes: Array = []
		for node_id in value:
			if typeof(node_id) != TYPE_STRING:
				return false
			if not _nodes.has(node_id) or seen.has(node_id):
				return false
			var node: Dictionary = _nodes[node_id]
			if node.get("type") not in accepts:
				return false
			seen[node_id] = true
			next_nodes.append(node_id)
		next_placements[slot_key] = next_nodes

	var next_relations: Array = []
	var seen_relations: Dictionary = {}
	for relation_value in data["relations"]:
		if typeof(relation_value) != TYPE_DICTIONARY:
			return false
		var relation: Dictionary = relation_value
		if not _valid_relation_shape(relation):
			return false
		var normalized := {
			"from": relation["from"],
			"relation": relation["relation"],
			"to": relation["to"],
		}
		if not _is_drawable(normalized):
			return false
		var key := "%s|%s|%s" % [
			normalized["from"],
			normalized["relation"],
			normalized["to"],
		]
		if seen_relations.has(key):
			return false
		seen_relations[key] = true
		next_relations.append(normalized)

	_placements = next_placements
	_relations = next_relations
	_stamps_earned = floori(float(true_link_count()) / 3.0)
	return true


func _is_allowed_relation(candidate: Dictionary) -> bool:
	for allowed in _schema.get("allowed_relations", []):
		if typeof(allowed) != TYPE_DICTIONARY:
			continue
		if (
			allowed.get("from") == candidate["from"]
			and allowed.get("relation") == candidate["relation"]
			and allowed.get("to") == candidate["to"]
		):
			return true
	return false


func _valid_relation_shape(relation: Dictionary) -> bool:
	for field in ["from", "relation", "to"]:
		if not relation.has(field) or typeof(relation[field]) != TYPE_STRING:
			return false
	return true
