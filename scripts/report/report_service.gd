class_name ReportService
extends RefCounted

var _definitions: Dictionary = {}
var _submitted_hypothesis: String = ""


func configure(reports: Array) -> void:
	var next_definitions: Dictionary = {}
	for report in reports:
		if typeof(report) != TYPE_DICTIONARY:
			continue
		var copied: Dictionary = report.duplicate(true)
		if typeof(copied.get("id")) != TYPE_STRING:
			continue
		next_definitions[copied["id"]] = copied
	_definitions = next_definitions
	_submitted_hypothesis = ""


func can_submit(hypothesis_id: String, board: RefCounted, evidence: RefCounted) -> Dictionary:
	if not _definitions.has(hypothesis_id):
		return {"ok": false, "error": "unknown hypothesis"}
	var definition: Dictionary = _definitions[hypothesis_id]
	if not board.required_slots_filled(definition.get("required_slots", []), evidence):
		return {"ok": false, "error": "required slots not filled"}
	for clue_id in definition.get("required_clues", []):
		if typeof(clue_id) != TYPE_STRING:
			return {"ok": false, "error": "required clues missing"}
		var record: Dictionary = evidence.get_record(clue_id)
		if record.is_empty() or not record.get("valid_for_report", false):
			return {"ok": false, "error": "required clues missing"}
	return {"ok": true}


func submit(hypothesis_id: String, board: RefCounted, evidence: RefCounted) -> Dictionary:
	if not _submitted_hypothesis.is_empty():
		return {"ok": false, "error": "report already submitted"}
	var eligibility: Dictionary = can_submit(hypothesis_id, board, evidence)
	if not eligibility.get("ok", false):
		return eligibility
	_submitted_hypothesis = hypothesis_id
	return {
		"ok": true,
		"hypothesis_id": hypothesis_id,
		"player_feedback": "Report submitted.",
	}


## Undoes submit() when the shift refuses the filing it was part of.
func withdraw() -> void:
	_submitted_hypothesis = ""


func snapshot() -> Dictionary:
	return {"submitted_hypothesis": _submitted_hypothesis}


## Whether the record restored. A record with nothing filed restores as
## nothing filed; one naming a conclusion this build does not define is
## refused and changes nothing, so the caller can fall back (R4-21).
func restore(data: Dictionary) -> bool:
	if not data.has("submitted_hypothesis"):
		return true
	if typeof(data["submitted_hypothesis"]) != TYPE_STRING:
		return false
	var value: String = data["submitted_hypothesis"]
	if not value.is_empty() and not _definitions.has(value):
		return false
	_submitted_hypothesis = value
	return true
