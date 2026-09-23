extends Node

## Hears every input - paused or not - and when the player switches between
## keyboard and gamepad, has every key hint redraw in the new device's words.
##
## It also keeps the pointer in its place: the game's own pixel arrow, shown
## when the mouse moves and stepped aside when the player presses a key or a
## pad button - an arrow parked over the room is clutter.

const CURSOR := "res://assets/ui/cursor.png"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(CURSOR):
		Input.set_custom_mouse_cursor(load(CURSOR), Input.CURSOR_ARROW, Vector2.ZERO)


func _input(event: InputEvent) -> void:
	if InputGlyphs.note(event) and is_inside_tree():
		get_tree().call_group(InputGlyphs.GROUP, "refresh_glyphs")
	_sync_pointer(event)


func _sync_pointer(event: InputEvent) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif (event is InputEventKey and (event as InputEventKey).pressed) or event is InputEventJoypadButton:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
