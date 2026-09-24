extends Node

## DV-4 notices you.
##
## The animal behind the holding row's glass browsed on two frames whatever
## happened - a loop, not a creature. Its sheet (tools/build_cast_hd.py
## dv4_sheet: seven 32x48 frames) now holds a slow four-frame breath and a
## three-frame lift of the head toward the glass. Attached by Main to a room
## sprite with a "browse" animation; it rebuilds the animations from the
## sprite's own sheet, breathes while it is alone, and when the player comes
## within NOTICE lifts its head and holds it up until they go - then lowers
## it and goes back to browsing.

# World pixels. Wider than the cast's 56: the pen keeps people a stride from
# the animal, and it notices anyone who stops at the glass.
const NOTICE := 84.0
const FRAME_SIZE := Vector2(32, 48)
const BREATHS := 4
const LIFTS := 3
## Seconds per breath frame: in, hold, out, rest - slow, the gut's pace.
const BREATH := [0.9, 0.7, 0.9, 1.1]
const LIFT_FPS := 7.0

var _sprite: AnimatedSprite2D
var _player: Node2D
var _up := false


func _ready() -> void:
	_sprite = get_parent() as AnimatedSprite2D
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var sheet: Texture2D = _sheet()
	if sheet == null or sheet.get_width() < FRAME_SIZE.x * (BREATHS + LIFTS):
		return
	var frames := SpriteFrames.new()
	frames.add_animation("browse")
	frames.set_animation_loop("browse", true)
	frames.set_animation_speed("browse", 1.0)
	for i in BREATHS:
		frames.add_frame("browse", _region(sheet, i), BREATH[i])
	frames.add_animation("look")
	frames.set_animation_loop("look", false)
	frames.set_animation_speed("look", LIFT_FPS)
	for i in LIFTS:
		frames.add_frame("look", _region(sheet, BREATHS + i))
	_sprite.sprite_frames = frames
	_sprite.play("browse")
	var room := _sprite.get_parent()
	_player = room.get_node_or_null("Player") as Node2D if room != null else null


func _process(_delta: float) -> void:
	if _sprite == null or _player == null or not is_instance_valid(_player):
		return
	if not _sprite.sprite_frames.has_animation("look"):
		return
	var near := _player.global_position.distance_to(_sprite.global_position) <= NOTICE
	if near and not _up:
		_up = true
		_sprite.play("look")
	elif not near and _up:
		_up = false
		# Lower the head the way it came up, then browse again.
		_sprite.play_backwards("look")
		await _sprite.animation_finished
		if not _up:
			_sprite.play("browse")


func is_looking() -> bool:
	return _up


func _sheet() -> Texture2D:
	for anim in _sprite.sprite_frames.get_animation_names():
		if _sprite.sprite_frames.get_frame_count(anim) > 0:
			var tex := _sprite.sprite_frames.get_frame_texture(anim, 0)
			if tex is AtlasTexture:
				return (tex as AtlasTexture).atlas
			return tex
	return null


func _region(sheet: Texture2D, index: int) -> AtlasTexture:
	var region := AtlasTexture.new()
	region.atlas = sheet
	region.region = Rect2(Vector2(FRAME_SIZE.x * index, 0), FRAME_SIZE)
	region.filter_clip = true
	return region
