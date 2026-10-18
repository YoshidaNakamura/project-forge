extends Node2D

## Pixel life in a painted room (studio review, ENV-05).
##
## The captions promise machinery - "cargo belts", "the drip of a cold return
## line", "cell fans" - and the painted rooms held perfectly still. This
## moves the cheap, honest part of it, on the rooms' own grid: the bay's
## belt slats creep by a world pixel every eighth of a second (lane 1 east,
## lane 2 west, never under the held containers) and each BIO-6 container's
## status lamp blinks on its own beat; the growth ring's dosed line drips -
## a cyan pixel falls a few px and splashes in three frames - and the wall's
## grow lamps pulse in two steps; the holding row's floor fans turn in three
## frames and the watch bank's six screens run a chase. Over each run of lit
## trays in the growth ring hang grow lamps (studio review, R2-03, F6): a
## tube per three trays under a dark housing, hung at the joints, a step
## brighter on the wall lamps' second step.
##
## Where everything sits comes from tools/build_life.py (life.json, belt.png),
## which reads the scenes' tiles and the palette. Lit things (the belt,
## drips, fans) draw under the room's light map; lamps and screens above it,
## like every light source. With the steady camera (reduced motion) every
## strip holds its first frame: the belt still, the lamps on, no drips, the
## fans stopped, no chase. Main attaches one to each room.

const DATA := "res://assets/art/life/life.json"
const ROOMS := {"CargoRoom": "cargo", "GrowthRing": "growth", "HoldingRow": "holding"}
## Under the gantry's shadow (-5), over the backdrop (-10); the light map's
## emissive layer (room_lighting.EMISSIVE_Z) for the lamps and screens.
const BELT_Z := -6
const LIT_Z := -4
const GLOW_Z := 45
## A drip falls a px every DRIP_PX_S; its splash has three frames of SPLASH_S.
const DRIP_PX_S := 0.06
const SPLASH_S := 0.08
const DRIP_EVERY := Vector2(1.5, 4.0)
const LAMP_EVERY := Vector2(0.7, 1.3)
const GROW_STEP_S := 0.8
## The lamp bars' alpha on the grow lamps' two steps.
const BAR_ALPHA := Vector2(0.82, 1.0)
const CHASE_STEP_S := 0.18
const FAN_FPS := 10.0
## "That tone means the bay stops" (studio review round 3, R3-08): at the
## first threshold the belt eases from its fps to none over BELT_STOP_S, in
## whole frames, and stays stopped; on a steady camera it stops at once.
const BELT_STOP_S := 1.2
## A four-bladed fan at three angles (0, 30, 60 degrees), 5x5 about its hub.
const FAN := [
	[Vector2i(2, 0), Vector2i(2, 1), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 4), Vector2i(2, 3), Vector2i(0, 2), Vector2i(1, 2)],
	[Vector2i(3, 0), Vector2i(2, 1), Vector2i(4, 3), Vector2i(3, 2), Vector2i(1, 4), Vector2i(2, 3), Vector2i(0, 1), Vector2i(1, 2)],
	[Vector2i(4, 1), Vector2i(3, 1), Vector2i(3, 4), Vector2i(3, 3), Vector2i(0, 3), Vector2i(1, 3), Vector2i(1, 0), Vector2i(1, 1)],
]

var steady := false
var room_key := ""
var _cfg: Dictionary = {}
var _t := 0.0
var _belt: Sprite2D
## The belt's frames turned so far (fractional), and the shift's alarm
## level with the seconds since it sounded.
var _belt_phase := 0.0
var _alert := 0
var _stopping := 0.0
var _lit: Node2D
var _glow: Node2D
## What _lit and _glow last drew: the fan frame and each drip's segment, the
## lamps' step and the chase's screen. They are redrawn only when one of those
## changes, and the steady camera redraws them once, on its first frame.
var _lit_step := -1
var _glow_step := -1
var _drawn_steady := false
## Per lamp and per drip: [period, phase], seeded so every room is the same
## room each visit and no two blink in step.
var _lamp_beats: Array = []
var _drip_beats: Array = []


## Read the room's life from life.json and build its layers. Returns false
## for a room with none.
func setup(room_name: String) -> bool:
	room_key = String(ROOMS.get(room_name, ""))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA)) if FileAccess.file_exists(DATA) else null
	if room_key.is_empty() or not parsed is Dictionary or not (parsed as Dictionary).has(room_key):
		return false
	_cfg = (parsed as Dictionary)[room_key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room_key)
	for _lamp in _cfg.get("lamps", []):
		_lamp_beats.append([rng.randf_range(LAMP_EVERY.x, LAMP_EVERY.y), rng.randf_range(0.0, 2.0)])
	for _drip in _cfg.get("drips", []):
		_drip_beats.append([rng.randf_range(DRIP_EVERY.x, DRIP_EVERY.y), rng.randf_range(0.0, 4.0)])
	var belt: Dictionary = _cfg.get("belt", {})
	if not belt.is_empty() and ResourceLoader.exists(String(belt.get("texture", ""))):
		_belt = Sprite2D.new()
		_belt.name = "Belt"
		_belt.texture = load(String(belt["texture"]))
		_belt.centered = false
		_belt.vframes = int(belt.get("frames", 1))
		_belt.position = Vector2(float(belt["x"]), float(belt["y"]))
		_belt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_belt.z_index = BELT_Z
		add_child(_belt)
	_lit = _layer("Lit", LIT_Z, _draw_lit)
	_glow = _layer("Glow", GLOW_Z, _draw_glow)
	return true


func _layer(layer_name: String, z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.name = layer_name
	node.z_index = z
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


## The shift's alarm level, from Main (0 = routine). In the bay the belt
## stops for it, as Mara says it does.
func set_alert(level: int) -> void:
	if level >= 1 and _alert < 1:
		# Mid-shift the belt runs down from where it was; a room entered
		# after the alarm (a resumed shift) stands with its belt already
		# stopped.
		_stopping = 0.0 if _t > 0.0 else BELT_STOP_S
	_alert = level


func _process(delta: float) -> void:
	if room_key.is_empty():
		return
	if not steady:
		_t += delta
	if _belt != null:
		var belt: Dictionary = _cfg.get("belt", {})
		var fps := float(belt.get("fps", 8))
		if _alert >= 1:
			_stopping += delta
			fps *= clampf(1.0 - _stopping / BELT_STOP_S, 0.0, 1.0)
		if not steady:
			_belt_phase += delta * fps
		_belt.frame = 0 if steady else int(_belt_phase) % maxi(1, _belt.vframes)
	if _lit != null:
		# Redrawn only when the frame it would paint changes - or when the
		# steady camera lands on it (once).
		var lit_step := _lit_steps()
		if lit_step != _lit_step or steady != _drawn_steady:
			_lit_step = lit_step
			_lit.queue_redraw()
	if _glow != null:
		var glow_step := _glow_steps()
		if glow_step != _glow_step or steady != _drawn_steady:
			_glow_step = glow_step
			_glow.queue_redraw()
	_drawn_steady = steady


## What the lit layer would paint right now, as one number: the fans' frame
## and each drip's falling pixel or splash step.
func _lit_steps() -> int:
	if steady:
		return 0
	var fans: Array = _cfg.get("fans", [])
	var step := int(_t * FAN_FPS) % FAN.size() if not fans.is_empty() else 0
	for i in _cfg.get("drips", []).size():
		step = step * 128 + _drip_step(i)
	return step


## Which step of its fall or splash a drip is on, or 0 between them: the
## falling pixel's index, else the splash frame.
func _drip_step(index: int) -> int:
	var drip: Dictionary = _cfg["drips"][index]
	var period: float = _drip_beats[index][0]
	var local := fmod(_t + float(_drip_beats[index][1]), period)
	var fall_s := float(drip.get("fall", 4)) * DRIP_PX_S
	if local < fall_s:
		return 1 + int(local / DRIP_PX_S)
	if local < fall_s + SPLASH_S * 3.0:
		return 16 + int((local - fall_s) / SPLASH_S)
	return 0


## What the glow layer would paint right now, as one number: which lamps are
## lit, or the grow lamps' step, and the chase's screen.
func _glow_steps() -> int:
	var step := 0
	var lamps: Array = _cfg.get("lamps", [])
	if _cfg.has("lamp_on"):
		for i in lamps.size():
			if steady or fmod(_t + float(_lamp_beats[i][1]), float(_lamp_beats[i][0])) < float(_lamp_beats[i][0]) * 0.5:
				step |= 1 << i
	elif _cfg.has("lamp_bright"):
		if not steady and int(_t / GROW_STEP_S) % 2 == 1:
			step |= 1
	var chase: Dictionary = _cfg.get("chase", {})
	if not chase.is_empty() and not steady:
		step = step * 128 + int(_t / CHASE_STEP_S) % int(chase.get("count", 1))
	return step


# --- under the light map ------------------------------------------------------

func _draw_lit(canvas: Node2D) -> void:
	if steady:
		# Held on the first frame: the fans at rest, no drips.
		for hub in _cfg.get("fans", []):
			_fan(canvas, hub, 0)
		return
	var drip_colour := _colour(_cfg.get("drip", [140, 224, 230]))
	var splash_colour := _colour(_cfg.get("splash", [200, 240, 244]))
	var drips: Array = _cfg.get("drips", [])
	for i in drips.size():
		var drip: Dictionary = drips[i]
		var period: float = _drip_beats[i][0]
		var local := fmod(_t + float(_drip_beats[i][1]), period)
		var fall := int(drip.get("fall", 4))
		var x := float(drip["x"])
		var y := float(drip["y"])
		var fall_s := fall * DRIP_PX_S
		if local < fall_s:
			canvas.draw_rect(Rect2(x, y + floorf(local / DRIP_PX_S), 1, 1), drip_colour)
		elif local < fall_s + SPLASH_S * 3.0:
			var land := y + fall
			match int((local - fall_s) / SPLASH_S):
				0:
					canvas.draw_rect(Rect2(x - 1, land, 3, 1), splash_colour)
				1:
					canvas.draw_rect(Rect2(x - 2, land - 1, 1, 1), splash_colour)
					canvas.draw_rect(Rect2(x + 2, land - 1, 1, 1), splash_colour)
				_:
					canvas.draw_rect(Rect2(x - 3, land, 1, 1), Color(splash_colour, 0.6))
					canvas.draw_rect(Rect2(x + 3, land, 1, 1), Color(splash_colour, 0.6))
	var turn := int(_t * FAN_FPS) % FAN.size()
	for hub in _cfg.get("fans", []):
		_fan(canvas, hub, turn)


func _fan(canvas: Node2D, hub: Array, turn: int) -> void:
	var blade := _colour(_cfg.get("blade", [80, 95, 113]))
	var origin := Vector2(float(hub[0]) - 2.0, float(hub[1]) - 2.0)
	canvas.draw_rect(Rect2(origin + Vector2(2, 2), Vector2.ONE), blade)
	for p: Vector2i in FAN[turn]:
		canvas.draw_rect(Rect2(origin + Vector2(p), Vector2.ONE), blade)


# --- above it: things that are lights ------------------------------------------

func _draw_glow(canvas: Node2D) -> void:
	var lamps: Array = _cfg.get("lamps", [])
	if _cfg.has("lamp_on"):
		# The containers' status lamps, each on its own beat.
		var on := _colour(_cfg["lamp_on"])
		var off := _colour(_cfg.get("lamp_off", [15, 19, 30]))
		for i in lamps.size():
			var lit := steady or fmod(_t + float(_lamp_beats[i][1]), float(_lamp_beats[i][0])) < float(_lamp_beats[i][0]) * 0.5
			canvas.draw_rect(Rect2(float(lamps[i][0]), float(lamps[i][1]), 1, 1), on if lit else off)
	elif _cfg.has("lamp_bright"):
		var second := not steady and int(_t / GROW_STEP_S) % 2 == 1
		if second:
			# The grow lamps' second step.
			var bright := Color(_colour(_cfg["lamp_bright"]), 0.8)
			for lamp in lamps:
				canvas.draw_rect(Rect2(float(lamp[0]), float(lamp[1]), float(lamp[2]), 1), bright)
		_lamp_bars(canvas, BAR_ALPHA.y if second else BAR_ALPHA.x)
	# Texels that glow where they are, [x, y, r, g, b]: cell 7's number
	# (R2-07), the dosing station's sight glasses, gauges and lamp (round 3).
	for texel in _cfg.get("glow", []):
		canvas.draw_rect(Rect2(float(texel[0]), float(texel[1]), 1, 1), _colour(texel.slice(2, 5)))
	var chase: Dictionary = _cfg.get("chase", {})
	if not chase.is_empty() and not steady:
		var index := int(_t / CHASE_STEP_S) % int(chase.get("count", 1))
		var lit_colour := Color(_colour(_cfg.get("chase_lit", [200, 240, 244])), 0.55)
		canvas.draw_rect(Rect2(float(chase["x"]) + index * float(chase["step"]), float(chase["y"]),
			float(chase["w"]), float(chase["h"])), lit_colour)


## Each tube: its dark housing a row above, dark caps at both ends, the
## pale emitter with a lit texel at each end; a short dark stub hangs each
## joint between two tubes.
func _lamp_bars(canvas: Node2D, alpha: float) -> void:
	var mid := Color(_colour(_cfg.get("bar_mid", [214, 236, 200])), alpha)
	var end := Color(_colour(_cfg.get("bar_end", [112, 164, 104])), alpha)
	var housing := _colour(_cfg.get("bar_housing", [10, 11, 18]))
	var cap := _colour(_cfg.get("bar_cap", [11, 20, 28]))
	var hanger := _colour(_cfg.get("bar_hanger", [22, 36, 46]))
	for tube in _cfg.get("tubes", []):
		var x0 := float(tube[0])
		var x1 := float(tube[1])
		var y := float(tube[2])
		canvas.draw_rect(Rect2(x0 - 1.0, y - 1.0, x1 - x0 + 3.0, 1), housing)
		canvas.draw_rect(Rect2(x0 - 1.0, y, 1, 1), cap)
		canvas.draw_rect(Rect2(x1 + 1.0, y, 1, 1), cap)
		canvas.draw_rect(Rect2(x0 + 1.0, y, x1 - x0 - 1.0, 1), mid)
		canvas.draw_rect(Rect2(x0, y, 1, 1), end)
		canvas.draw_rect(Rect2(x1, y, 1, 1), end)
	for stub in _cfg.get("hangers", []):
		canvas.draw_rect(Rect2(float(stub[0]) - 1.0, float(stub[1]) - 3.0, 2, 2), hanger)


func _colour(rgb: Variant) -> Color:
	var c: Array = rgb
	return Color8(int(c[0]), int(c[1]), int(c[2]))
