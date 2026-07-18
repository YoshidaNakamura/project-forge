extends Control

signal submit_requested(hypothesis_id: String)

var hypothesis_ids := ["command_coverup", "mara_sabotage"]
var selected_index := 0


func show_review_warning(unreviewed: Array) -> void:
	var warning := get_node_or_null("ReviewWarning") as Label
	var ids: Array[String] = []
	for item in unreviewed:
		ids.append(String(item))
	if warning != null:
		if ids.is_empty():
			warning.text = ""
		else:
			warning.text = (
				"UNREVIEWED EVIDENCE: %s. Submission remains available." % ", ".join(ids)
			)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_left"):
		selected_index = wrapi(selected_index - 1, 0, hypothesis_ids.size())
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		selected_index = wrapi(selected_index + 1, 0, hypothesis_ids.size())
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		submit_requested.emit(hypothesis_ids[selected_index])
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	var hypothesis_label := get_node_or_null("HypothesisLabel") as Label
	if hypothesis_label != null:
		hypothesis_label.text = hypothesis_ids[selected_index]
