extends CanvasLayer

## F3: how long a frame takes, in the corner.
##
## The release gate (studio review, TECH-01) is a steady 60 frames a second in
## a browser on an integrated-GPU laptop. This is the readout for checking it
## on the machine in front of you: the last second's average frame time and
## rate, and the worst frame in it. Hidden until F3; drawn above everything in
## the game's own pixel type. It also prints each second's figures once
## turned on, for a capture run's log.

const WINDOW := 1.0

var _label: Label
var _elapsed := 0.0
var _frames := 0
var _worst := 0.0


func _init() -> void:
	# The readout is wanted most with the pause menu up, and Main pauses the
	# tree under it: F3 has to answer then too.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	layer = 120
	visible = false
	_label = Label.new()
	_label.position = Vector2(4, 342)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.55, 0.88, 0.9))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F3:
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	_frames += 1
	_worst = maxf(_worst, delta)
	if _elapsed >= WINDOW:
		var average := _elapsed / _frames * 1000.0
		_label.text = "%.1f ms  %d fps  worst %.1f ms" % [average, roundi(_frames / _elapsed), _worst * 1000.0]
		print("FRAME_METER %s" % _label.text)
		_elapsed = 0.0
		_frames = 0
		_worst = 0.0
