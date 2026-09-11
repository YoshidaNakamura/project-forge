extends CanvasLayer

var action_label: Label
var state_label: Label
var caption_label: Label
var target_hint: Label
var duty_label: Label
# Chapter shape, supplied by Main from loaded content. Defaults keep the HUD
# usable if it is shown before configure() runs.
var action_budget := 6
var threshold_text: Dictionary = {}

## What the state line says when nothing has escalated. Without the reset
## in configure(), chapter 2 opened still wearing chapter 1's "Bay C
## sealed" - the one line on screen that is supposed to describe NOW.
const ROUTINE_TEXT := "GREEN — ROUTINE"

## Escalation is a traffic light: routine green, first threshold amber, the
## lockdown red. Severity comes from authored threshold ORDER, not keywords.
const STATE_GREEN := Color(0.55, 0.85, 0.62)
const STATE_AMBER := Color(0.95, 0.66, 0.23)
const STATE_RED := Color(0.93, 0.32, 0.28)
var _threshold_order: Array[String] = []


func _ready() -> void:
	_resolve_nodes()


func configure(budget: int, thresholds: Array) -> void:
	if budget > 0:
		action_budget = budget
	threshold_text.clear()
	_threshold_order.clear()
	for threshold in thresholds:
		if typeof(threshold) != TYPE_DICTIONARY:
			continue
		var id := String(threshold.get("id", ""))
		var text := String(threshold.get("hud_text", ""))
		if not id.is_empty() and not text.is_empty():
			threshold_text[id] = text
			_threshold_order.append(id)
	_resolve_nodes()
	if action_label != null:
		action_label.text = "MEANINGFUL ACTIONS 0 / %d" % action_budget
	if state_label != null:
		state_label.text = ROUTINE_TEXT
		state_label.add_theme_color_override("font_color", STATE_GREEN)


func show_committed(event: Dictionary) -> void:
	_resolve_nodes()
	if action_label == null:
		return
	action_label.text = (
		"MEANINGFUL ACTIONS %d / %d" % [int(event.get("action_count", 0)), action_budget]
	)
	# The number that matters lands with a pulse, not a silent swap.
	if action_label.is_inside_tree():
		action_label.pivot_offset = Vector2(0, action_label.size.y / 2.0)
		action_label.scale = Vector2(1.18, 1.18)
		var tween := action_label.create_tween()
		tween.tween_property(action_label, "scale", Vector2.ONE, 0.22)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_threshold(threshold_id: String) -> void:
	_resolve_nodes()
	if state_label == null:
		return
	if threshold_text.has(threshold_id):
		state_label.text = String(threshold_text[threshold_id])
		state_label.add_theme_color_override("font_color", severity_color(threshold_id))


func severity_color(threshold_id: String) -> Color:
	var index := _threshold_order.find(threshold_id)
	if index <= -1:
		return STATE_GREEN
	return STATE_AMBER if index == 0 else STATE_RED


## A quiet receipt in the corner: the game just saved, and says so once.
func show_toast(text: String) -> void:
	_resolve_nodes()
	if caption_label == null or not is_inside_tree():
		return
	var toast := Label.new()
	toast.text = text
	toast.add_theme_font_size_override("font_size", 11)
	toast.add_theme_color_override("font_color", Color(0.62, 0.72, 0.78))
	toast.position = Vector2(8, 322)
	add_child(toast)
	toast.modulate.a = 0.0
	var tween := toast.create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.25)
	tween.tween_interval(1.4)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	tween.tween_callback(toast.queue_free)


## What pressing E would do, worded before the keypress instead of answered
## with silence after it. Empty clears the line.
func show_target_hint(text: String) -> void:
	_resolve_nodes()
	if target_hint != null:
		target_hint.text = text


## The shift's duties, ticked off as their flags land. This is the panel that
## answers "what does the shift want from me" without opening anything.
func show_duties(duties: Array, flags: Dictionary) -> void:
	_resolve_nodes()
	if duty_label == null:
		return
	var lines: Array[String] = []
	for entry in duties:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var duty: Dictionary = entry
		var done: bool = flags.has(String(duty.get("complete_flag", "")))
		lines.append("[%s] %s" % ["x" if done else " ", String(duty.get("label", ""))])
	duty_label.text = "\n".join(lines)


func show_caption(text: String) -> void:
	_resolve_nodes()
	if caption_label == null:
		return
	caption_label.text = text


func set_text_scale(scale: float) -> void:
	_resolve_nodes()
	# Each label scales from its own authored size - the hint and the duty list
	# are deliberately smaller than the counters, and accessibility scaling
	# should keep that relationship, not flatten it.
	for pair in [
		[action_label, 16.0], [state_label, 16.0], [caption_label, 16.0],
		[target_hint, 13.0], [duty_label, 12.0],
	]:
		var label: Label = pair[0]
		if label != null:
			label.add_theme_font_size_override("font_size", roundi(float(pair[1]) * scale))


func _resolve_nodes() -> void:
	if action_label == null:
		action_label = get_node_or_null("ActionLabel") as Label
	if state_label == null:
		state_label = get_node_or_null("StateLabel") as Label
	if caption_label == null:
		caption_label = get_node_or_null("CaptionLabel") as Label
	if target_hint == null:
		target_hint = get_node_or_null("TargetHint") as Label
	if duty_label == null:
		duty_label = get_node_or_null("DutyLabel") as Label
