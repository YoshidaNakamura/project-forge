class_name UiMotion
extends RefCounted

## The difference between a panel that appears and a panel that arrives.
##
## Every modal calls pop() when it opens: a 120ms fade-and-settle plus a soft
## air cue. Decorative only - state changes stay instant and nothing awaits
## the tween, so headless tests see identical semantics.

const OPEN_CUE := "res://assets/audio/ui_open.wav"
const CLOSE_CUE := "res://assets/audio/ui_close.wav"


## Fire-and-forget one-shot on any node. The transient player frees itself
## once it has played; a missing file is silently nothing (partial
## checkouts). Out of a tree - the headless harness runs before the tree
## does - the player is added and never played: the record the cue tests
## read (test_cue_wiring), under the node that asked, at the gain it asked.
static func cue(node: Node, path: String, volume_db: float = -8.0) -> AudioStreamPlayer:
	if node == null or not ResourceLoader.exists(path):
		return null
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.bus = "SFX"
	player.volume_db = volume_db
	node.add_child(player)
	if node.is_inside_tree():
		player.finished.connect(player.queue_free)
		player.play()
	return player


static func closed(node: Node) -> void:
	cue(node, CLOSE_CUE, -10.0)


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
	cue(node, OPEN_CUE, -8.0)
