extends Sprite2D

## Something overhead the player walks under: the bay's gantry crane
## (teardown 85, fault 5; build 68). It draws above the player (z 30), so a
## player who walked under its end truck lost everything but the head. While
## the player's sprite overlaps it, it fades to FADED_ALPHA so the player
## stays in sight, and it comes back when they step out.

const FADED_ALPHA := 0.35
## Alpha per second: about a fifth of a second either way.
const FADE_RATE := 4.0

@export var player_path := NodePath("../Player")


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	var target := FADED_ALPHA if covers_player() else 1.0
	modulate.a = move_toward(modulate.a, target, FADE_RATE * delta)


func covers_player() -> bool:
	var player := get_node_or_null(player_path) as Node2D
	if player == null:
		return false
	var body := player.get_node_or_null("Sprite2D") as Sprite2D
	var theirs := Rect2(player.global_position - Vector2(6, 22), Vector2(12, 22))
	if body != null and body.texture != null:
		# Through the player's own transform: the sprite's cached global one
		# can trail a move made this frame.
		theirs = player.get_global_transform() * body.get_transform() * body.get_rect()
	return (get_global_transform() * get_rect()).intersects(theirs)
