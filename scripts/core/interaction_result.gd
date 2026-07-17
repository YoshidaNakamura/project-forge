class_name InteractionResult
extends RefCounted

var interaction_id: String
var advances_time: bool
var set_flags: Array[String]
var complete_duties: Array[String]
var grant_clues: Array[String]
var text: String


func _init(
	interaction_id_value: String,
	advances_time_value: bool,
	set_flags_value: Array[String],
	complete_duties_value: Array[String],
	grant_clues_value: Array[String],
	text_value: String
) -> void:
	interaction_id = interaction_id_value
	advances_time = advances_time_value
	set_flags.assign(set_flags_value)
	complete_duties.assign(complete_duties_value)
	grant_clues.assign(grant_clues_value)
	text = text_value


static func from_content(data: Dictionary) -> InteractionResult:
	var content_set_flags: Array[String] = []
	var content_complete_duties: Array[String] = []
	var content_grant_clues: Array[String] = []
	content_set_flags.assign(data["set"])
	content_complete_duties.assign(data["complete_duties"])
	content_grant_clues.assign(data["grant_clues"])
	return load("res://scripts/core/interaction_result.gd").new(
		data["id"],
		data["advances_time"],
		content_set_flags,
		content_complete_duties,
		content_grant_clues,
		data["text"]
	)
