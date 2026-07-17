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
		return {"ok": false, "error": "Invalid JSON: %s" % json.get_error_message()}

	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return {"ok": false, "error": "Chapter root must be a Dictionary"}

	for key in REQUIRED_KEYS:
		if not parsed.has(key):
			return {"ok": false, "error": "Missing required key: %s" % key}

	if not parsed["duties"] is Array or parsed["duties"].size() != 3:
		return {"ok": false, "error": "Chapter must contain exactly 3 duties"}
	if not parsed["clues"] is Array or parsed["clues"].size() != 4:
		return {"ok": false, "error": "Chapter must contain exactly 4 clues"}
	if not parsed["interactions"] is Array or parsed["interactions"].size() != 6:
		return {"ok": false, "error": "Chapter must contain exactly 6 interactions"}

	if not parsed["thresholds"] is Array:
		return {"ok": false, "error": "Chapter thresholds must be an Array"}
	var threshold_actions: Array = []
	for threshold in parsed["thresholds"]:
		if not threshold is Dictionary or not threshold.has("at_action"):
			return {"ok": false, "error": "Every threshold must define at_action"}
		threshold_actions.append(threshold["at_action"])
	if (
		threshold_actions.size() != 2
		or threshold_actions[0] != 3
		or threshold_actions[1] != 5
	):
		return {"ok": false, "error": "Threshold actions must be [3, 5]"}

	if (
		not parsed["board"] is Dictionary
		or not parsed["board"].has("nodes")
		or not parsed["board"]["nodes"] is Array
		or parsed["board"]["nodes"].size() != 6
	):
		return {"ok": false, "error": "Board must contain exactly 6 nodes"}

	var interaction_ids: Dictionary = {}
	for interaction in parsed["interactions"]:
		if not interaction is Dictionary or not interaction.has("id"):
			return {"ok": false, "error": "Every interaction must define an id"}
		var interaction_id: Variant = interaction["id"]
		if interaction_ids.has(interaction_id):
			return {"ok": false, "error": "Duplicate interaction id: %s" % interaction_id}
		interaction_ids[interaction_id] = true

	return {"ok": true, "value": parsed}
