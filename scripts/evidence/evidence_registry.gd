class_name EvidenceRegistry
extends RefCounted

var _definitions: Dictionary = {}
var _records: Dictionary = {}


func configure(clues: Array) -> void:
	var next_definitions: Dictionary = {}
	for clue in clues:
		var copied: Dictionary = clue.duplicate(true)
		next_definitions[copied["id"]] = copied
	_definitions = next_definitions
	_records = {}


func apply_committed_event(event: Dictionary) -> void:
	if not event.has("action_count") or not _valid_action(event["action_count"]):
		return
	var action_count := int(event["action_count"])
	for clue_id in event.get("grant_clues", []):
		if not _definitions.has(clue_id) or _records.has(clue_id):
			continue
		var definition: Dictionary = _definitions[clue_id]
		_records[clue_id] = {
			"id": clue_id,
			"source": definition["source"].duplicate(true),
			"collected_at_action": action_count,
			"reviewed": false,
			"valid_for_report": definition.get("valid_for_report", true),
		}


func mark_reviewed(clue_id: String) -> bool:
	if not _records.has(clue_id):
		return false
	_records[clue_id]["reviewed"] = true
	return true


func get_record(clue_id: String) -> Dictionary:
	if not _records.has(clue_id):
		return {}
	return _records[clue_id].duplicate(true)


## The board slots a clue's authored definition names ([] for an unknown
## clue or one that names none). Read from the definition, never stored on
## the record: the checkpoint's restore compares records field by field.
func slots_for(clue_id: String) -> Array:
	if not _definitions.has(clue_id):
		return []
	return ((_definitions[clue_id] as Dictionary).get("slots", []) as Array).duplicate()


func collected_ids() -> Array[String]:
	var ids: Array[String] = []
	for clue_id in _records:
		ids.append(clue_id)
	ids.sort()
	return ids


func unreviewed_ids() -> Array[String]:
	var ids: Array[String] = []
	for clue_id in _records:
		if not _records[clue_id]["reviewed"]:
			# A clue that cannot serve a report has no board node to review it
			# on; warning about it at submit would name a chore that cannot be
			# done. Spec section 11 calls these decorative.
			if not bool(_records[clue_id].get("valid_for_report", true)):
				continue
			ids.append(clue_id)
	ids.sort()
	return ids


func snapshot() -> Dictionary:
	return {"records": _records.duplicate(true)}


## Whether the saved records were taken: false, and nothing changed, for any
## record this build cannot use - a clue id it does not know above all (R4-21:
## the restore used to abort silently while the flags restored, and the clues
## could never be collected again).
func restore(data: Dictionary) -> bool:
	if not data.has("records") or typeof(data["records"]) != TYPE_DICTIONARY:
		return false

	var next_records: Dictionary = {}
	for clue_id in data["records"]:
		if not clue_id is String or not _definitions.has(clue_id):
			return false
		var value: Variant = data["records"][clue_id]
		if typeof(value) != TYPE_DICTIONARY:
			return false
		var record: Dictionary = value
		var definition: Dictionary = _definitions[clue_id]
		if not _valid_record(clue_id, record, definition):
			return false
		next_records[clue_id] = {
			"id": record["id"],
			"source": definition["source"].duplicate(true),
			"collected_at_action": int(record["collected_at_action"]),
			"reviewed": record["reviewed"],
			"valid_for_report": definition.get("valid_for_report", true),
		}

	_records = next_records
	return true


func _valid_record(
	clue_id: String,
	record: Dictionary,
	definition: Dictionary
) -> bool:
	if not record.has("id") or typeof(record["id"]) != TYPE_STRING:
		return false
	if record["id"] != clue_id:
		return false
	if not record.has("source") or typeof(record["source"]) != TYPE_DICTIONARY:
		return false
	# The source's kind and id are the record's provenance; its label is the
	# writer's, re-spelt between builds (cont. 93's dosing station), and a
	# whole-dictionary match dropped every mid-shift record on restore.
	var source: Dictionary = record["source"]
	var authored: Dictionary = definition["source"]
	if source.get("kind") != authored.get("kind") or source.get("id") != authored.get("id"):
		return false
	if not record.has("collected_at_action"):
		return false
	if not _valid_action(record["collected_at_action"]):
		return false
	if not record.has("reviewed") or typeof(record["reviewed"]) != TYPE_BOOL:
		return false
	if (
		not record.has("valid_for_report")
		or typeof(record["valid_for_report"]) != TYPE_BOOL
	):
		return false
	if record["valid_for_report"] != definition.get("valid_for_report", true):
		return false
	return true


func _valid_action(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return value >= 0
	if typeof(value) != TYPE_FLOAT:
		return false
	return is_finite(value) and value >= 0.0 and value == floor(value)
