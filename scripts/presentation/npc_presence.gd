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
##
## And they talk. When the dialogue's line is theirs (Main gives each one the
## name they speak under and the panel), they nod through it in a broken
## speech rhythm - for as long as it types out, and at least TALK_MIN, so a
## short line still reads as said.
##
## Left alone they are not statues either: every so often, with the player
## out of reach, they glance off to one side for a moment and back.

const NOTICE := 56.0  # world pixels
const SETTLE := 0.18  # a new facing must hold this long before they turn
const SHEET_SIZE := Vector2(160, 192)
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
## The talking frames (row 3 of the sheet, CAST-03): the head dipped a
## texel, the mouth open. From behind there is no mouth: the breath stands in.
const TALKS := {"s": Vector2(0, 144), "e": Vector2(32, 144), "w": Vector2(64, 144)}
## [frame, seconds]: 0 and 1 are the breath, 2 the blink.
const LOOP := [[0, 1.2], [1, 1.2], [0, 1.0], [2, 0.12], [0, 0.3], [1, 1.2]]
## Speech: the rest frame and the talking one - only the head and the mouth
## move, the body holds (CAST-03) - quick and uneven, 0.12 to 0.2 s.
const TALK := [[0, 0.16], [3, 0.12], [0, 0.2], [3, 0.14], [0, 0.13], [3, 0.18]]
const TALK_MIN := 1.2
## Seconds between glances (a range, per glance) and how long one lasts.
const GLANCE_EVERY := Vector2(7.0, 14.0)
const GLANCE_HOLD := Vector2(1.4, 2.6)

## The name this person's lines are presented under ("MARA"), and the panel
## that presents them. Set by Main.
var voice := ""
var dialogue: Node

var _sprite: AnimatedSprite2D
var _player: Node2D
var _want := "s"
var _shown := "s"
## The animation name last played and what it was built from: the name is a
## format, so it is rebuilt only when the facing or the talk changes.
var _anim_name := ""
var _anim_facing := ""
var _anim_talking := false
var _held := 0.0
var _talk_left := 0.0
var _was_theirs := false
var _glance_in := 0.0
var _glance_left := 0.0
var _glance_to := "e"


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
		corners.append(TALKS.get(facing, FRAMES[facing][1]))
		for step in LOOP:
			frames.add_frame(anim, _region(sheet, corners[int(step[0])]), float(step[1]))
		var talk := "talk_%s" % facing
		if frames.has_animation(talk):
			frames.remove_animation(talk)
		frames.add_animation(talk)
		frames.set_animation_speed(talk, 1.0)
		frames.set_animation_loop(talk, true)
		for step in TALK:
			frames.add_frame(talk, _region(sheet, corners[int(step[0])]), float(step[1]))
	_sprite.sprite_frames = frames
	_sprite.play("idle_s")
	_sprite.frame = randi() % frames.get_frame_count("idle_s")
	_sprite.frame_progress = randf()
	_glance_in = randf_range(GLANCE_EVERY.x * 0.5, GLANCE_EVERY.y)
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
		_glance_left = 0.0
	else:
		facing = _idle_facing(delta)
	if facing != _want:
		_want = facing
		_held = 0.0
	else:
		_held += delta
	if _held >= SETTLE:
		_shown = _want
	# is_talking advances the talk clock, so it is asked every frame; only the
	# name is worth keeping, and only until the facing or the talk changes.
	var talking := is_talking(delta)
	if _shown != _anim_facing or talking != _anim_talking:
		_anim_facing = _shown
		_anim_talking = talking
		_anim_name = ("talk_%s" if talking else "idle_%s") % _shown
	if _sprite.animation != _anim_name:
		_sprite.play(_anim_name)


## With nobody near: mostly facing the room, now and then a glance aside.
func _idle_facing(delta: float) -> String:
	if _glance_left > 0.0:
		_glance_left -= delta
		return _glance_to
	_glance_in -= delta
	if _glance_in <= 0.0:
		_glance_to = "e" if randf() < 0.5 else "w"
		_glance_left = randf_range(GLANCE_HOLD.x, GLANCE_HOLD.y)
		_glance_in = randf_range(GLANCE_EVERY.x, GLANCE_EVERY.y)
		return _glance_to
	return "s"


## Whether this person is saying the line on screen; advances the talk clock
## by `delta`.
func is_talking(delta: float = 0.0) -> bool:
	var theirs := not voice.is_empty() and dialogue != null and is_instance_valid(dialogue) \
		and dialogue.has_method("line_speaker") and String(dialogue.line_speaker()) == voice
	if theirs:
		if not _was_theirs:
			_talk_left = TALK_MIN
		if dialogue.has_method("is_revealing") and dialogue.is_revealing():
			_talk_left = maxf(_talk_left, 0.25)
	else:
		_talk_left = 0.0
	_was_theirs = theirs
	_talk_left = maxf(0.0, _talk_left - delta)
	return _talk_left > 0.0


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
