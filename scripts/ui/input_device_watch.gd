extends Node

## Hears every input - paused or not - and when the player switches between
## keyboard and gamepad, has every key hint redraw in the new device's words.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if InputGlyphs.note(event) and is_inside_tree():
		get_tree().call_group(InputGlyphs.GROUP, "refresh_glyphs")
