class_name UiMotion
extends RefCounted

## The difference between a panel that appears and a panel that arrives.
##
## Every modal calls pop() when it opens: a 120ms fade-and-settle plus a soft
## air cue. Decorative only - state changes stay instant and nothing awaits
## the tween, so headless tests see identical semantics.

const OPEN_CUE := "res://assets/audio/ui_open.wav"


static func pop(node: Control) -> void:
	if node == null or not node.is_inside_tree():
		return
	node.pivot_offset = node.size / 2.0
	node.modulate.a = 0.0
	node.scale = Vector2(0.98, 0.98)
	var tween := node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "modulate:a", 1.0, 0.12)
	tween.tween_property(node, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cue(node)


static func _cue(node: Node) -> void:
	if not ResourceLoader.exists(OPEN_CUE):
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(OPEN_CUE)
	player.bus = "SFX"
	player.volume_db = -8.0
	node.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
