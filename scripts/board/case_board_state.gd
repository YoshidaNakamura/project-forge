class_name CaseBoardState
extends RefCounted

const EvidenceRegistryScript := preload("res://scripts/evidence/evidence_registry.gd")

var _schema: Dictionary = {}
var _nodes: Dictionary = {}
var _slots: Dictionary = {}
var _placements: Dictionary = {}
var _relations: Array = []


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
	if not _is_allowed_relation(candidate):
		return false
	for existing in _relations:
		if existing == candidate:
			return true
	_relations.append(candidate.duplicate(true))
	return true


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
		if not _is_allowed_relation(normalized):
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
