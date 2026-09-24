extends Control

signal submit_requested(hypothesis_id: String)

# Authored hypotheses as {id, label}. Populated from chapter content via
# configure(); the defaults only keep the panel usable if it is shown unconfigured.
var hypotheses: Array[Dictionary] = [
	{"id": "command_coverup", "label": "command_coverup"},
	{"id": "mara_sabotage", "label": "mara_sabotage"},
]
var selected_index := 0
var clue_titles: Dictionary = {}



## The house frame (studio review, UI-01), its tab amber - the report: filing spends the shift.
func _ready() -> void:
	UiFrame.apply(get_node_or_null("Backdrop") as NinePatchRect, "cost")

func configure(reports: Array, clues: Array = []) -> void:
	for clue in clues:
		if typeof(clue) != TYPE_DICTIONARY:
			continue
		var clue_id := String(clue.get("id", ""))
		if clue_id.is_empty():
			continue
		clue_titles[clue_id] = String(clue.get("title", clue_id))
	var next: Array[Dictionary] = []
	for report in reports:
		if typeof(report) != TYPE_DICTIONARY:
			continue
		var id := String(report.get("id", ""))
		if id.is_empty():
			continue
		var label := String(report.get("label", ""))
		next.append({"id": id, "label": label if not label.is_empty() else id})
	if next.is_empty():
		return
	hypotheses = next
	selected_index = 0
	_refresh()


func hypothesis_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry in hypotheses:
		ids.append(String(entry.get("id", "")))
	return ids


func show_review_warning(unreviewed: Array) -> void:
	var warning := get_node_or_null("ReviewWarning") as Label
	var names: Array[String] = []
	for item in unreviewed:
		var clue_id := String(item)
		names.append(String(clue_titles.get(clue_id, clue_id)))
	if warning != null:
		if names.is_empty():
			warning.text = ""
		else:
			warning.text = (
				"NOT YET READ: %s. You can still submit." % ", ".join(names)
			)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# The conclusions stand in a column, so UP/DOWN move through them too -
	# a player who sees a stack presses the vertical keys first.
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		selected_index = wrapi(selected_index - 1, 0, hypotheses.size())
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		selected_index = wrapi(selected_index + 1, 0, hypotheses.size())
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_accept"):
		submit_requested.emit(_selected_id())
		_mark_input_handled()
	elif event.is_action_pressed("ui_cancel"):
		hide()
		_mark_input_handled()



func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()

func _selected_id() -> String:
	if hypotheses.is_empty():
		return ""
	var index := wrapi(selected_index, 0, hypotheses.size())
	return String(hypotheses[index].get("id", ""))


var central_question := ""


func set_question(question: String) -> void:
	central_question = question
	_refresh()


func _refresh() -> void:
	var canvas := get_node_or_null("ReportCanvas")
	if canvas != null:
		canvas.queue_redraw()
	var hypothesis_label := get_node_or_null("HypothesisLabel") as Label
	if hypothesis_label == null or hypotheses.is_empty():
		return
	var index := wrapi(selected_index, 0, hypotheses.size())
	var question_line := "" if central_question.is_empty() else central_question + "\n\n"
	hypothesis_label.text = question_line + "CONCLUSION %d OF %d  (LEFT / RIGHT to change)

%s" % [
		index + 1,
		hypotheses.size(),
		String(hypotheses[index].get("label", "")),
	]
