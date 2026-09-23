extends Node

## A person in the room notices you.
##
## The cast stood facing the camera whatever the player did - cardboard cut-
## outs, which the close camera made obvious. Within a few steps they now
## turn to face the player, and turn back when the player walks off. The
## sheets always held all four directions (build_cast: N0 N1 E0 E1 S0 /
## S1 W0 W1 guarded-S0 guarded-S1); the rooms only ever used south.
##
## Attached by Main to every room sprite that plays an authored "idle_s" from
## a cast sheet (tools/build_cast_hd.py, 160x144 of 32x48 frames); anything
## else (DV-4, the crowd) is left alone.
##
## Each facing's idle is rebuilt as one loop - breathe in, out, in, a blink,
## out - with per-frame durations, and each person starts it at their own
## point in the loop, so a room of them never breathes or blinks in unison.

const NOTICE := 56.0  # world pixels
const SETTLE := 0.18  # a new facing must hold this long before they turn
const SHEET_SIZE := Vector2(160, 144)
const FRAME_SIZE := Vector2(32, 48)
## The breath's two frames per facing, and the shut-eye frame (row 2 of the
## sheet) where a face shows. From behind there is nothing to blink.
const FRAMES := {
	"n": [Vector2(0, 0), Vector2(32, 0)],
	"e": [Vector2(64, 0), Vector2(96, 0)],
	"s": [Vector2(128, 0), Vector2(0, 48)],
	"w": [Vector2(32, 48), Vector2(64, 48)],
}
const BLINKS := {"s": Vector2(0, 96), "e": Vector2(64, 96), "w": Vector2(128, 96)}
## [frame, seconds]: 0 and 1 are the breath, 2 the blink.
const LOOP := [[0, 1.2], [1, 1.2], [0, 1.0], [2, 0.12], [0, 0.3], [1, 1.2]]

var _sprite: AnimatedSprite2D
var _player: Node2D
var _want := "s"
var _held := 0.0


func _ready() -> void:
	_sprite = get_parent() as AnimatedSprite2D
	var sheet := _sheet()
	if sheet == null:
		set_process(false)
		return
	var frames := _sprite.sprite_frames.duplicate() as SpriteFrames
	for facing in FRAMES:
		var anim := "idle_%s" % facing
		if frames.has_animation(anim):
			frames.remove_animation(anim)
		frames.add_animation(anim)
		# Speed 1: each frame's duration is its length in seconds.
		frames.set_animation_speed(anim, 1.0)
		frames.set_animation_loop(anim, true)
		var corners: Array = FRAMES[facing].duplicate()
		corners.append(BLINKS.get(facing, FRAMES[facing][0]))
		for step in LOOP:
			frames.add_frame(anim, _region(sheet, corners[int(step[0])]), float(step[1]))
	_sprite.sprite_frames = frames
	_sprite.play("idle_s")
	_sprite.frame = randi() % frames.get_frame_count("idle_s")
	_sprite.frame_progress = randf()
	_player = _sprite.get_parent().get_node_or_null("Player") as Node2D


func _region(sheet: Texture2D, corner: Vector2) -> AtlasTexture:
	var region := AtlasTexture.new()
	region.atlas = sheet
	region.region = Rect2(corner, FRAME_SIZE)
	region.filter_clip = true
	return region


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var to := _player.global_position - _sprite.global_position
	var facing := "s"
	if to.length() <= NOTICE:
		if absf(to.x) > absf(to.y):
			facing = "e" if to.x > 0.0 else "w"
		else:
			facing = "s" if to.y > 0.0 else "n"
	if facing != _want:
		_want = facing
		_held = 0.0
		return
	_held += delta
	var anim := "idle_%s" % _want
	if _held >= SETTLE and _sprite.animation != anim:
		_sprite.play(anim)


func _sheet() -> Texture2D:
	if _sprite == null or _sprite.sprite_frames == null:
		return null
	var frames := _sprite.sprite_frames
	if not frames.has_animation("idle_s") or frames.get_frame_count("idle_s") == 0:
		return null
	var first := frames.get_frame_texture("idle_s", 0) as AtlasTexture
	if first == null or first.atlas == null or first.atlas.get_size() != SHEET_SIZE:
		return null
	return first.atlas
