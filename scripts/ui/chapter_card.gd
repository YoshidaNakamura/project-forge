extends CanvasLayer

## Each shift opens on a title card.
##
## Narrative games mark a new chapter before they start talking: the shift's
## number, its name, and the question it is about, held on black for a breath.
## The card is pure presentation - the briefing is already open underneath and
## nothing about the chapter waits on the card. Any confirm key or a click
## lifts it early and is consumed, so a player skipping the card never skips
## the briefing.

## Emitted as the card starts to lift - the briefing under it begins then.
signal lifted

const HOLD := 2.4
## The card cuts in, black at once: fading the whole card in let the room,
## the HUD and the briefing show through for its first frames - a flash of
## everything the card is there to hold back. Only its words fade in.
const WORDS_IN := 0.35
const FADE_OUT := 0.6
## The card lifts in ordered dither: its words go first, then the black breaks
## up cell by cell (2 interface pixels a cell) onto the room beneath.
const DitherFade := preload("res://scripts/presentation/dither_fade.gdshader")
const WORDS_OUT := 0.2
## The card's inks (studio review round 3, R3-08): the shift's number and
## its rule in the head steel, the title in the body ink, the question in
## the secondary ink. The cost's amber is for what spends the shift, and a
## title card spends nothing.
const LABEL := UiPalette.HEAD
const TITLE := UiPalette.INK
const RULE := UiPalette.HEAD
const DIM := UiPalette.DIM

var _root: Control
var _black: ColorRect
var _rule: ColorRect
var _leaving := false


func present(shift_label: String, title: String, question: String) -> void:
	layer = 30
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var black := ColorRect.new()
	black.color = Color(0.008, 0.01, 0.018, 1.0)
	black.size = Vector2(640, 360)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)
	_black = black

	_line(shift_label, 128, 12, LABEL, true)
	_line(title.to_upper(), 146, 24, TITLE, false)
	var rule := ColorRect.new()
	rule.color = Color(RULE, 0.7)
	rule.position = Vector2(290, 182)
	rule.size = Vector2(60, 1)
	_root.add_child(rule)
	_rule = rule
	var ask := _line(question, 194, 12, DIM, false)
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask.position.x = 130
	ask.size = Vector2(380, 40)

	_root.modulate.a = 1.0
	# Out of a tree (a test) there is nothing to tween: the words stand, and
	# the card waits to be lifted.
	if not is_inside_tree():
		return
	for child in _root.get_children():
		if child is Label or (child is ColorRect and child != black):
			(child as CanvasItem).modulate.a = 0.0
			var words := create_tween()
			words.tween_property(child, "modulate:a", 1.0, WORDS_IN)
	var tween := create_tween()
	tween.tween_interval(HOLD)
	tween.tween_callback(_leave)


func _line(text: String, y: float, size: int, color: Color, wide: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(20, y)
	label.size = Vector2(600, size + 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if wide and ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		label.add_theme_font_override("font", load("res://assets/fonts/forge_pixel_wide.tres"))
	_root.add_child(label)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or _root == null:
		return
	var click := event as InputEventMouseButton
	var clicked := click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		var viewport := get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		_leave(0.25)
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		# Nothing under the card answers a key while it stands: E used to
		# page the briefing beneath it away unseen (QA, 21/10).
		var under := get_viewport()
		if under != null:
			under.set_input_as_handled()


func _leave(duration: float = FADE_OUT) -> void:
	if _leaving:
		return
	_leaving = true
	lifted.emit()
	if not is_inside_tree():
		queue_free()
		return
	var tween := create_tween().set_parallel(true)
	for child in _root.get_children():
		if child != _black:
			tween.tween_property(child, "modulate:a", 0.0, minf(WORDS_OUT, duration))
	if _black != null:
		var material := ShaderMaterial.new()
		material.shader = DitherFade
		material.set_shader_parameter("rect_size", _black.size)
		material.set_shader_parameter("cell", 1.0)
		_black.material = material
		tween.tween_method(func(value: float) -> void:
			material.set_shader_parameter("progress", value), 0.0, 1.0, duration)
	else:
		tween.tween_property(_root, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(queue_free)
