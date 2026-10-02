class_name UiMotion
extends RefCounted

## The difference between a panel that appears and a panel that arrives.
##
## Every modal calls pop() when it opens: a POP_S fade and a short rise plus
## a soft air cue. Decorative only - state changes stay instant and nothing
## awaits the tween, so headless tests see identical semantics.

const OPEN_CUE := "res://assets/audio/ui_open.wav"
const CLOSE_CUE := "res://assets/audio/ui_close.wav"
## The arrival (studio review round 3, R3-08): an alpha fade and a rise of
## POP_RISE canvas px in whole steps over POP_S. No scale - a panel scaled
## about its centre drew its pixel text off the 2-px grid for its first
## eight frames.
const POP_S := 0.12
const POP_RISE := 3.0
## The steady camera stands for reduced motion (Main._apply_motion_setting):
## a panel then arrives by its fade alone.
static var steady := false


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


## A timed beat the pause holds. SceneTree.create_timer's default is
## process_always, which runs through a pause: a pause opened inside the
## window let the klaxon sound and the FILED report go while the world was
## stopped (R3-08). Every beat passes false for it, and for the physics
## tick; test_timed_beats pins the arguments at the source, since a
## SceneTreeTimer shows nothing but its time_left. Live tree only - the
## callers land the beat at once where there is no tree to wait in.
static func beat(node: Node, seconds: float) -> SceneTreeTimer:
	return node.get_tree().create_timer(seconds, false, false)


## Out of a tree (the headless harness) nothing moves and nothing sounds.
## A pop over a pop still running starts again from the panel's rest.
## Returns the tween, or null.
static func pop(node: Control) -> Tween:
	if node == null or not node.is_inside_tree():
		return null
	var rest: Vector2 = node.get_meta("pop_rest", node.position)
	settle(node)
	node.modulate.a = 0.0
	node.set_meta("pop_rest", rest)
	var tween := node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "modulate:a", 1.0, POP_S)
	if not steady:
		pop_step(node, rest, 0.0)
		tween.tween_method(func(t: float) -> void: pop_step(node, rest, t), 0.0, 1.0, POP_S)
	tween.chain().tween_callback(func() -> void:
		node.position = rest
		node.remove_meta("pop_rest")
		node.remove_meta("pop_tween"))
	node.set_meta("pop_tween", tween)
	_cue(node)
	return tween


## A panel put at rest at once: a pop still running on it is cut, its
## position and scale restored. For a panel that must stand still now - a
## held line (the pop of a plate dismissed the instant it opened would
## otherwise fade the panel in under the hold) or a ceremony's cover.
static func settle(node: Control) -> void:
	if node == null:
		return
	# has_meta first: get_meta with a null default is an error, not a null.
	if node.has_meta("pop_tween"):
		var running: Variant = node.get_meta("pop_tween")
		if running is Tween and (running as Tween).is_valid():
			(running as Tween).kill()
		node.remove_meta("pop_tween")
	if node.has_meta("pop_rest"):
		node.position = node.get_meta("pop_rest")
		node.remove_meta("pop_rest")
	node.scale = Vector2.ONE


## The rise still to go at progress `t` (0..1): whole canvas px, POP_RISE
## down to 0.
static func pop_offset(t: float) -> float:
	return ceilf(POP_RISE * (1.0 - clampf(t, 0.0, 1.0)))


## One frame of the arrival: the panel `pop_offset(t)` px below its rest, on
## whole pixels, its scale untouched.
static func pop_step(node: Control, rest: Vector2, t: float) -> void:
	node.position = rest + Vector2(0.0, pop_offset(t))


static func _cue(node: Node) -> void:
	cue(node, OPEN_CUE, -8.0)
