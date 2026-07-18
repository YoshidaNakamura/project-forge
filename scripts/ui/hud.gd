extends CanvasLayer

var action_label: Label
var state_label: Label
var caption_label: Label


func _ready() -> void:
	_resolve_nodes()


func show_committed(event: Dictionary) -> void:
	_resolve_nodes()
	if action_label == null:
		return
	action_label.text = "MEANINGFUL ACTIONS %d / 6" % int(event.get("action_count", 0))


func show_threshold(threshold_id: String) -> void:
	_resolve_nodes()
	if state_label == null:
		return
	if threshold_id == "alarm_state":
		state_label.text = "AMBER — SEAL REVIEW ESCALATED"
	else:
		state_label.text = "RED — BAY SEALED / REPORT REQUIRED"


func show_caption(text: String) -> void:
	_resolve_nodes()
	if caption_label == null:
		return
	caption_label.text = text


func set_text_scale(scale: float) -> void:
	_resolve_nodes()
	for label in [action_label, state_label, caption_label]:
		if label != null:
			label.add_theme_font_size_override("font_size", roundi(16.0 * scale))


func _resolve_nodes() -> void:
	if action_label == null:
		action_label = get_node_or_null("ActionLabel") as Label
	if state_label == null:
		state_label = get_node_or_null("StateLabel") as Label
	if caption_label == null:
		caption_label = get_node_or_null("CaptionLabel") as Label
