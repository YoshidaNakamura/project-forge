extends CanvasLayer

var action_label: Label
var state_label: Label
var caption_label: Label
# Chapter shape, supplied by Main from loaded content. Defaults keep the HUD
# usable if it is shown before configure() runs.
var action_budget := 6
var threshold_text: Dictionary = {}


func _ready() -> void:
	_resolve_nodes()


func configure(budget: int, thresholds: Array) -> void:
	if budget > 0:
		action_budget = budget
	threshold_text.clear()
	for threshold in thresholds:
		if typeof(threshold) != TYPE_DICTIONARY:
			continue
		var id := String(threshold.get("id", ""))
		var text := String(threshold.get("hud_text", ""))
		if not id.is_empty() and not text.is_empty():
			threshold_text[id] = text
	_resolve_nodes()
	if action_label != null:
		action_label.text = "MEANINGFUL ACTIONS 0 / %d" % action_budget


func show_committed(event: Dictionary) -> void:
	_resolve_nodes()
	if action_label == null:
		return
	action_label.text = (
		"MEANINGFUL ACTIONS %d / %d" % [int(event.get("action_count", 0)), action_budget]
	)


func show_threshold(threshold_id: String) -> void:
	_resolve_nodes()
	if state_label == null:
		return
	if threshold_text.has(threshold_id):
		state_label.text = String(threshold_text[threshold_id])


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
