class_name ContentLoader
extends RefCounted

const REQUIRED_KEYS := [
	"id",
	"title",
	"central_question",
	"aha",
	"briefing",
	"duties",
	"thresholds",
	"clues",
	"interactions",
	"board",
	"reports",
	"conclusion_copy",
]


static func load_chapter(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Chapter file not found: %s" % path}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "Could not open chapter file: %s" % path}

	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	if parse_error != OK:
		return {
			"ok": false,
			"error": "Invalid JSON at line %d: %s" % [
				json.get_error_line(),
				json.get_error_message(),
			],
		}

	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return {"ok": false, "error": "Chapter root must be a Dictionary"}

	for key in REQUIRED_KEYS:
		if not parsed.has(key):
			return {"ok": false, "error": "Missing required key: %s" % key}

	for field in ["id", "title", "central_question", "aha"]:
		var error := _require_type(parsed, field, TYPE_STRING, "chapter")
		if not error.is_empty():
			return _failure(error)

	var error := _require_type(parsed, "briefing", TYPE_DICTIONARY, "chapter")
	if not error.is_empty():
		return _failure(error)
	var briefing: Dictionary = parsed["briefing"]
	for field in ["speaker", "text", "time_rule"]:
		error = _require_type(briefing, field, TYPE_STRING, "briefing")
		if not error.is_empty():
			return _failure(error)

	# Optional: which room scene this chapter is played in. Chapters written
	# before rooms became swappable simply omit it.
	if parsed.has("room_scene"):
		error = _require_type(parsed, "room_scene", TYPE_STRING, "chapter")
		if not error.is_empty():
			return _failure(error)
		if not String(parsed["room_scene"]).begins_with("res://"):
			return _failure("room_scene must be a res:// path")

	error = _require_type(parsed, "duties", TYPE_ARRAY, "chapter")
	if not error.is_empty():
		return _failure(error)
	if parsed["duties"].size() < 1:
		return {"ok": false, "error": "Chapter must contain at least 1 duty"}
	var duties: Array = parsed["duties"]
	for index in duties.size():
		var context := "duties[%d]" % index
		if not duties[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["id", "label", "complete_flag"]:
			error = _require_type(duties[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
	error = _validate_unique_ids(duties, "duties")
	if not error.is_empty():
		return _failure(error)

	error = _require_type(parsed, "thresholds", TYPE_ARRAY, "chapter")
	if not error.is_empty():
		return _failure(error)
	var thresholds: Array = parsed["thresholds"]
	var threshold_actions: Array = []
	for index in thresholds.size():
		var context := "thresholds[%d]" % index
		if not thresholds[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["id", "hud_text", "caption", "npc_line"]:
			error = _require_type(thresholds[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
		error = _require_number(thresholds[index], "at_action", context)
		if not error.is_empty():
			return _failure(error)
		error = _validate_string_array(thresholds[index], "set_flags", context)
		if not error.is_empty():
			return _failure(error)
		threshold_actions.append(thresholds[index]["at_action"])
	error = _validate_unique_ids(thresholds, "thresholds")
	if not error.is_empty():
		return _failure(error)
	var previous_action := 0
	for action_value in threshold_actions:
		var action_int := int(action_value)
		if float(action_int) != float(action_value):
			return {"ok": false, "error": "Threshold at_action must be a whole number"}
		if action_int <= previous_action:
			return {
				"ok": false,
				"error": "Threshold at_action values must be positive and strictly increasing",
			}
		previous_action = action_int

	error = _require_type(parsed, "clues", TYPE_ARRAY, "chapter")
	if not error.is_empty():
		return _failure(error)
	if parsed["clues"].size() < 1:
		return {"ok": false, "error": "Chapter must contain at least 1 clue"}
	var clues: Array = parsed["clues"]
	for index in clues.size():
		var context := "clues[%d]" % index
		if not clues[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["id", "title", "body", "node_type"]:
			error = _require_type(clues[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
		error = _require_type(clues[index], "source", TYPE_DICTIONARY, context)
		if not error.is_empty():
			return _failure(error)
		var source: Dictionary = clues[index]["source"]
		for field in ["kind", "id", "label"]:
			error = _require_type(source, field, TYPE_STRING, "%s.source" % context)
			if not error.is_empty():
				return _failure(error)
		for field in ["supports", "slots"]:
			error = _validate_string_array(clues[index], field, context)
			if not error.is_empty():
				return _failure(error)
	error = _validate_unique_ids(clues, "clues")
	if not error.is_empty():
		return _failure(error)

	error = _require_type(parsed, "interactions", TYPE_ARRAY, "chapter")
	if not error.is_empty():
		return _failure(error)
	if parsed["interactions"].size() < 2:
		return {"ok": false, "error": "Chapter must contain at least 2 interactions"}
	var interactions: Array = parsed["interactions"]
	for index in interactions.size():
		var context := "interactions[%d]" % index
		if not interactions[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["id", "kind", "target", "prompt", "confirmation", "text"]:
			error = _require_type(interactions[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
		error = _require_type(interactions[index], "advances_time", TYPE_BOOL, context)
		if not error.is_empty():
			return _failure(error)
		for field in ["requires", "forbids", "set", "complete_duties", "grant_clues"]:
			error = _validate_string_array(interactions[index], field, context)
			if not error.is_empty():
				return _failure(error)
	error = _validate_unique_ids(interactions, "interactions")
	if not error.is_empty():
		return _failure(error)

	error = _require_type(parsed, "board", TYPE_DICTIONARY, "chapter")
	if not error.is_empty():
		return _failure(error)
	var board: Dictionary = parsed["board"]
	for field in ["nodes", "slots", "allowed_relations"]:
		error = _require_type(board, field, TYPE_ARRAY, "board")
		if not error.is_empty():
			return _failure(error)
	var nodes: Array = board["nodes"]
	if nodes.size() < 1:
		return {"ok": false, "error": "Board must contain at least 1 node"}
	for index in nodes.size():
		var context := "board.nodes[%d]" % index
		if not nodes[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["id", "type", "label"]:
			error = _require_type(nodes[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
		if nodes[index].has("evidence_id"):
			error = _require_type(nodes[index], "evidence_id", TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
	error = _validate_unique_ids(nodes, "board.nodes")
	if not error.is_empty():
		return _failure(error)

	var slots: Array = board["slots"]
	for index in slots.size():
		var context := "board.slots[%d]" % index
		if not slots[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["id", "prompt"]:
			error = _require_type(slots[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
		error = _validate_string_array(slots[index], "accepts", context)
		if not error.is_empty():
			return _failure(error)
		error = _require_number(slots[index], "minimum", context)
		if not error.is_empty():
			return _failure(error)
		if slots[index]["minimum"] <= 0:
			return _failure("%s.minimum must be positive" % context)
	error = _validate_unique_ids(slots, "board.slots")
	if not error.is_empty():
		return _failure(error)

	var relations: Array = board["allowed_relations"]
	for index in relations.size():
		var context := "board.allowed_relations[%d]" % index
		if not relations[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["from", "relation", "to"]:
			error = _require_type(relations[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)

	error = _require_type(parsed, "reports", TYPE_ARRAY, "chapter")
	if not error.is_empty():
		return _failure(error)
	var reports: Array = parsed["reports"]
	if reports.size() < 2:
		return _failure("Chapter must offer at least 2 reports to choose between")
	for index in reports.size():
		var context := "reports[%d]" % index
		if not reports[index] is Dictionary:
			return _failure("%s must be a Dictionary" % context)
		for field in ["id", "label"]:
			error = _require_type(reports[index], field, TYPE_STRING, context)
			if not error.is_empty():
				return _failure(error)
		for field in ["required_clues", "required_slots"]:
			error = _validate_string_array(reports[index], field, context)
			if not error.is_empty():
				return _failure(error)
		error = _require_type(reports[index], "is_canonical", TYPE_BOOL, context)
		if not error.is_empty():
			return _failure(error)
	error = _validate_unique_ids(reports, "reports")
	if not error.is_empty():
		return _failure(error)

	error = _require_type(parsed, "conclusion_copy", TYPE_DICTIONARY, "chapter")
	if not error.is_empty():
		return _failure(error)
	var conclusion: Dictionary = parsed["conclusion_copy"]
	for field in ["title", "body", "command_line"]:
		error = _require_type(conclusion, field, TYPE_STRING, "conclusion_copy")
		if not error.is_empty():
			return _failure(error)
	# The closing NPC line was originally named after Chapter 1's NPC. New chapters
	# use npc_line; mara_line is still accepted so old content keeps loading.
	var closing_key := "npc_line" if conclusion.has("npc_line") else "mara_line"
	error = _require_type(conclusion, closing_key, TYPE_STRING, "conclusion_copy")
	if not error.is_empty():
		return _failure(error)

	var duty_ids := _id_set(duties)
	var clue_ids := _id_set(clues)
	var node_ids := _id_set(nodes)
	var slot_ids := _id_set(slots)

	for interaction in interactions:
		for duty_id in interaction["complete_duties"]:
			if not duty_ids.has(duty_id):
				return _failure(
					"interaction %s complete_duties references unknown duty %s"
					% [interaction["id"], duty_id]
				)
		for clue_id in interaction["grant_clues"]:
			if not clue_ids.has(clue_id):
				return _failure(
					"interaction %s grant_clues references unknown clue %s"
					% [interaction["id"], clue_id]
				)

	# A flag something waits on must be one something sets: a typo in
	# `requires` or a duty's complete_flag left an action that never opens
	# and a duty that never ticks, and loaded clean (R4-38).
	var settable: Dictionary = {}
	for interaction in interactions:
		for flag in interaction["set"]:
			settable[flag] = true
	for threshold in thresholds:
		for flag in threshold["set_flags"]:
			settable[flag] = true
	for interaction in interactions:
		for flag in interaction["requires"]:
			if not settable.has(flag):
				return _failure(
					"interaction %s requires flag %s, which nothing sets"
					% [interaction["id"], flag]
				)
	for duty in duties:
		if not settable.has(duty["complete_flag"]):
			return _failure(
				"duty %s complete_flag %s is a flag nothing sets"
				% [duty["id"], duty["complete_flag"]]
			)

	for node in nodes:
		if node.has("evidence_id") and not clue_ids.has(node["evidence_id"]):
			return _failure(
				"board node %s evidence_id references unknown clue %s"
				% [node["id"], node["evidence_id"]]
			)

	var slots_by_id: Dictionary = {}
	for slot in slots:
		slots_by_id[slot["id"]] = slot
	for clue in clues:
		for slot_id in clue["slots"]:
			if not slot_ids.has(slot_id):
				return _failure(
					"clue %s slots references unknown board slot %s"
					% [clue["id"], slot_id]
				)
			# The evidence card points the player at a clue's slot, so a slot
			# that refuses the clue's own node is a promise the board breaks
			# (the 23:14 still, a Time node, was sent to ACTOR).
			if not (slots_by_id[slot_id]["accepts"] as Array).has(clue["node_type"]):
				return _failure(
					"clue %s slots names %s, which does not accept a %s node"
					% [clue["id"], slot_id, clue["node_type"]]
				)

	for relation in relations:
		for endpoint in ["from", "to"]:
			if not node_ids.has(relation[endpoint]):
				return _failure(
					"board relation %s %s references unknown node %s"
					% [relation["relation"], endpoint, relation[endpoint]]
				)

	for report in reports:
		for clue_id in report["required_clues"]:
			if not clue_ids.has(clue_id):
				return _failure(
					"report %s required_clues references unknown clue %s"
					% [report["id"], clue_id]
				)
		for slot_id in report["required_slots"]:
			if not slot_ids.has(slot_id):
				return _failure(
					"report %s required_slots references unknown board slot %s"
					% [report["id"], slot_id]
				)

	var nodes_by_id: Dictionary = {}
	for node in nodes:
		nodes_by_id[node["id"]] = node
	var clues_by_id: Dictionary = {}
	for clue in clues:
		clues_by_id[clue["id"]] = clue
	var declared_relations: Dictionary = {}
	for clue in clues:
		for relation_name in clue["supports"]:
			declared_relations[relation_name] = true
	for relation in relations:
		if not declared_relations.has(relation["relation"]):
			return _failure(
				"board relation %s is not declared by any clue"
				% relation["relation"]
			)
		var endpoint_clues: Array = []
		for endpoint in ["from", "to"]:
			var node: Dictionary = nodes_by_id[relation[endpoint]]
			if node.has("evidence_id"):
				endpoint_clues.append(clues_by_id[node["evidence_id"]])
		if endpoint_clues.is_empty():
			continue
		var relation_declared := false
		for clue in endpoint_clues:
			if relation["relation"] in clue["supports"]:
				relation_declared = true
				break
		if not relation_declared:
			return _failure(
				"board relation %s is not declared by endpoint evidence"
				% relation["relation"]
			)

	# The action budget is a property of the content, not a constant: it is the
	# number of interactions that advance time. Everything downstream (HUD, save
	# validation, completion) reads it from here rather than hardcoding 6.
	var advancing := 0
	for interaction in interactions:
		if interaction.get("advances_time", false):
			advancing += 1
	if advancing < 1:
		return _failure("Chapter needs at least one interaction that advances time")
	# A chapter may author a budget SMALLER than what it offers - that scarcity
	# is what makes spending an action a choice. It may not author one larger:
	# a budget nothing can reach is a typo, not a design.
	var action_budget := advancing
	var authored_budget: Variant = parsed.get("action_budget", null)
	if authored_budget != null:
		if typeof(authored_budget) != TYPE_FLOAT and typeof(authored_budget) != TYPE_INT:
			return _failure("action_budget must be a number")
		if int(authored_budget) < 1 or int(authored_budget) > advancing:
			return _failure(
				"action_budget %d must be between 1 and the %d advancing interactions"
				% [int(authored_budget), advancing]
			)
		action_budget = int(authored_budget)
	for action_value in threshold_actions:
		if int(action_value) > action_budget:
			return _failure(
				"threshold at_action %d exceeds the chapter action budget of %d"
				% [int(action_value), action_budget]
			)
	parsed["action_budget"] = action_budget

	return {"ok": true, "value": parsed}


static func _require_type(
	container: Dictionary,
	field: String,
	expected_type: int,
	context: String
) -> String:
	if not container.has(field):
		return "%s missing field %s" % [context, field]
	if typeof(container[field]) != expected_type:
		return "%s.%s has wrong type" % [context, field]
	return ""


static func _require_number(container: Dictionary, field: String, context: String) -> String:
	if not container.has(field):
		return "%s missing field %s" % [context, field]
	if typeof(container[field]) not in [TYPE_INT, TYPE_FLOAT]:
		return "%s.%s must be numeric" % [context, field]
	return ""


static func _validate_string_array(container: Dictionary, field: String, context: String) -> String:
	var error := _require_type(container, field, TYPE_ARRAY, context)
	if not error.is_empty():
		return error
	for index in container[field].size():
		if not container[field][index] is String:
			return "%s.%s[%d] must be a String" % [context, field, index]
	return ""


static func _validate_unique_ids(collection: Array, context: String) -> String:
	var ids: Dictionary = {}
	for item in collection:
		var item_id: String = item["id"]
		if ids.has(item_id):
			return "%s has duplicate id %s" % [context, item_id]
		ids[item_id] = true
	return ""


static func _id_set(collection: Array) -> Dictionary:
	var ids: Dictionary = {}
	for item in collection:
		ids[item["id"]] = true
	return ids


static func _failure(error: String) -> Dictionary:
	return {"ok": false, "error": error}
