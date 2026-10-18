extends Node2D

## The room lights itself from its own tiles.
##
## The reference the founder set is mostly darkness done right: a near-black
## ambient with every screen, lamp and grow tray pooling its own light. Placing
## those pools by hand for every room drifts out of date the moment a tile
## moves, so this node scans the room's tile layers at ready, finds every
## luminous tile, clusters neighbours, and gives each cluster a PointLight2D
## plus an additive halo sprite (the web renderer has no bloom to lean on).
## Named sprites - signs, screens, lamps - get accents the same way.
##
## Painted rooms light through a light map. The painted backdrop is a single
## canvas item the size of the room, and the engine applies at most fifteen
## lights to any one item - past that, pools silently vanish. So a painted
## room draws its night into a room-sized SubViewport instead: cleared to the
## ambient colour, every PointLight2D in the room (the scene's, the ones
## spawned here, the player's own) mirrored into it as an additive sprite each
## frame, and the result multiplied over the room (with a lens vignette)
## through light_map.gdshader - stored at 1/MAP_GAIN and scaled back up, so a
## lamp can lift the paint above its own brightness instead of only sparing
## it from the dark. The lights keep their nodes, animation and owners; only
## the drawing moves.
## Everything that should glow rather than be lit - signs, icons, halos, light
## cones, the target bracket - sits above the map and stays at full strength.
##
## Coordinates in LUMINOUS_TILES are atlas coords from tile_manifest.json;
## re-check them after regenerating the atlas with a changed tile order.

## Ambient darkness for this room: the colour the night is cleared to. The
## mock sits around a quarter brightness with a blue cast; rooms override for
## mood (growth greener, holding colder).
@export var ambient := Color(0.30, 0.33, 0.40)
## Scales every generated light's energy at once, for room-level balance.
@export var energy_scale := 1.0
## Hue of the ceiling fixtures spawned along the top wall runs - the aisle
## rhythm the reference leans on. Warm in the bay, colder down-ship.
@export var fixture_color := Color(0.95, 0.70, 0.35)
## True when the room draws a painted backdrop: the room lights through the
## light map described above.
@export var painted_backdrop := false
## Ceiling lamps the paint shows, in room coordinates. Each throws a pool onto
## the floor below it and a faint cone through the air between - the cover
## art's spotlight, wherever the backdrop says a lamp hangs. Painted rooms
## without lamps fall back to fixtures along the top wall.
@export var lamps := PackedVector2Array()
## What hangs in this room's air: warm dust in the bay, spores over the
## growth decks, a thin cold dust in the holding row. Colour (alpha is the
## motes' strength) and how many.
@export var mote_color := Color(1.0, 0.95, 0.85, 0.14)
@export var mote_amount := 20
## The steady camera setting, which also stands for reduced motion: set by
## Main. Flickering and breathing lights hold their base energy, and the
## alarm's beacons glow instead of sweeping.
var steady := false
## The hero pools' colour: a warm working light in every room, so the work
## stands out against the bay's sodium, the ring's green and the row's cold.
@export var hero_color := Color(0.98, 0.80, 0.52)
var _heroes := {}  # target_id -> PointLight2D
var _objectives := {}  # target_id -> "current" / "open" / "done"
var _energy_tweens := {}  # light instance id -> Tween

const FLICKER := "flicker"  # small fast wobble - failing fixtures, old screens
const BREATHE := "breathe"  # slow swell - living things, glass under current
const STEADY := "steady"

# Atlas coords -> how that surface lights the room.
const LUMINOUS_TILES := {
	Vector2i(0, 1): {"name": "screen", "color": Color(0.16, 0.84, 0.82), "energy": 0.50, "scale": 0.50, "mode": FLICKER},
	Vector2i(2, 1): {"name": "bio6", "color": Color(0.50, 0.84, 0.42), "energy": 0.38, "scale": 0.45, "mode": BREATHE},
	Vector2i(13, 1): {"name": "status", "color": Color(0.95, 0.66, 0.23), "energy": 0.42, "scale": 0.45, "mode": FLICKER},
	Vector2i(11, 1): {"name": "window", "color": Color(0.62, 0.72, 0.91), "energy": 0.26, "scale": 0.80, "mode": STEADY},
	Vector2i(12, 1): {"name": "stars", "color": Color(0.62, 0.72, 0.91), "energy": 0.26, "scale": 0.80, "mode": STEADY},
	Vector2i(8, 1): {"name": "planter", "color": Color(0.44, 0.78, 0.40), "energy": 0.20, "scale": 0.40, "mode": BREATHE},
	Vector2i(10, 1): {"name": "vines", "color": Color(0.40, 0.72, 0.38), "energy": 0.15, "scale": 0.45, "mode": STEADY},
	Vector2i(14, 0): {"name": "doorway", "color": Color(0.94, 0.69, 0.44), "energy": 0.40, "scale": 0.55, "mode": STEADY},
	# Grow lamps are white (studio review, R2-03): the leaves' own green
	# carries the colour, so a lit deck reads as steel, not as lime.
	Vector2i(1, 2): {"name": "tray", "color": Color(0.88, 0.96, 0.80), "energy": 0.34, "scale": 0.55, "mode": BREATHE},
	Vector2i(3, 2): {"name": "tray_sg2", "color": Color(0.88, 0.96, 0.80), "energy": 0.34, "scale": 0.55, "mode": BREATHE},
	Vector2i(4, 2): {"name": "tray_bowed", "color": Color(0.88, 0.96, 0.80), "energy": 0.30, "scale": 0.50, "mode": BREATHE},
	# Offset onto the cell floor behind the glass (R2-04), so its cyan does not
	# fall on the gate's stripe and turn it lime.
	Vector2i(12, 2): {"name": "glass", "color": Color(0.20, 0.83, 0.78), "energy": 0.2, "scale": 0.60, "mode": BREATHE, "offset": Vector2(8, 0)},
	Vector2i(14, 2): {"name": "monitors", "color": Color(0.16, 0.84, 0.82), "energy": 0.45, "scale": 0.55, "mode": FLICKER},
	Vector2i(5, 3): {"name": "frost", "color": Color(0.66, 0.83, 0.94), "energy": 0.28, "scale": 0.50, "mode": STEADY},
	# Muster plates are floor markers nobody interacts with: cold and faint,
	# the window's colour (R3-07). Warm light marks the work and amber marks
	# a cost; these plates are neither (test_pen_lights keeps the hue clear
	# of COST's).
	Vector2i(1, 3): {"name": "muster", "color": Color(0.62, 0.72, 0.91), "energy": 0.15, "scale": 0.50, "mode": STEADY},
	Vector2i(8, 3): {"name": "board", "color": Color(0.91, 0.75, 0.48), "energy": 0.28, "scale": 0.45, "mode": STEADY},
}

const WALL_N := Vector2i(5, 0)
# Floor vents (VENT_A, VENT_B): each breathes a little warm air.
const VENTS := [Vector2i(6, 1), Vector2i(7, 1)]
# One fixture every so many tiles of a top-wall run, at this energy - less in
# the growth ring, whose banks carry their own lamp bars now (studio review,
# R2-03): the wall lamps only light the aisle under them.
const FIXTURE_SPACING := 6
const FIXTURE_ENERGY := 0.46
const FIXTURE_ENERGY_ROOM := {"GrowthRing": 0.25}
# Broad-pool multipliers: the reference pools are wide, not pin spots.
const POOL_SCALE := 1.45
const POOL_ENERGY := 1.1

# Named sibling sprites -> accent light. Signs are the room's neon.
const LUMINOUS_SPRITES := {
	"SignSeal": {"color": Color(0.35, 0.87, 0.62), "energy": 0.45, "scale": 0.55, "mode": STEADY},
	"SignAudit": {"color": Color(0.95, 0.66, 0.23), "energy": 0.40, "scale": 0.5, "mode": STEADY},
	"SignExit": {"color": Color(0.93, 0.30, 0.26), "energy": 0.48, "scale": 0.55, "mode": FLICKER},
	"SurveillanceScreen": {"color": Color(0.16, 0.84, 0.82), "energy": 0.50, "scale": 0.70, "mode": FLICKER},
	"StatusLamp": {"color": Color(0.45, 0.95, 0.55), "energy": 0.36, "scale": 0.35, "mode": FLICKER},
	"CrowdBehindGlass": {"color": Color(0.90, 0.72, 0.46), "energy": 0.26, "scale": 0.65, "mode": STEADY},
}

# Light-map layering, in the room's z space. The map multiplies everything
# drawn below it; glow and emissive surfaces draw above it, unlit and unfaded.
# The target bracket (z 50) and the room fade (z 50) sit above all of it.
const MAP_Z := 40
const GLOW_Z := 41
const EMISSIVE_Z := 45
# Sprites that are light sources rather than lit surfaces: they keep their
# full colour in the dark. Backlit wall signs, screens and floating icons -
# not SignCargo, which is paint on the deck and is lit like the deck.
const EMISSIVE_PREFIXES := ["Icon"]
const EMISSIVE_NAMES := ["SignSeal", "SignAudit", "SignExit", "SurveillanceScreen", "StatusLamp"]
# Headroom in the map: light can raise the paint to this many times its own
# brightness. The map stores everything divided by it.
const MAP_GAIN := 2.0
# How dark the frame's corners fall, as a multiplier (light_map.gdshader).
# Softer since the studio review: the corners' dark comes from the rooms'
# own voids now, and a hard lens ate the edges of every close shot.
const VIGNETTE_CORNER := 0.70
# A painted lamp's pool: thrown down from the fixture onto the floor, flattened
# into the floor's perspective, with a cone of lit air between.
const LAMP_THROW := 42.0
const LAMP_ENERGY := 0.9
const LAMP_SCALE := 1.25
const LAMP_SQUASH := Vector2(1.55, 0.95)
const CONE_ALPHA := 0.10
# Every character carries a little of their own light in a painted room, so a
# suspect never disappears into the dark between two pools.
const KEY_LIGHT := {"color": Color(0.96, 0.90, 0.80), "energy": 0.45, "scale": 0.6}
# Light is drawn on the room's grid (studio review, 2026-09-24): the map's
# steps per unit of light above the night (light_map.gdshader), and the most
# a flickering or breathing light may swing - half a step either way, so a
# ring edge moves by one dither step at most and nothing strobes.
const LIGHT_BANDS := 4.0
const MAX_SWING := 0.5 / LIGHT_BANDS
# The biggest a halo grows, however large the cluster it crowns: past this a
# faint halo is a haze over half the room, and its fringe reads as static.
const HALO_MAX := 1.3
# Surfaces that light the room but are not themselves a lamp - windows onto
# space: their pool, no halo (a halo over glass read as a smudge).
const NO_HALO := ["window", "stars"]
# Grow trays, planters and vines light the room as banks, not one pool a
# tile (studio review, LIGHT-02): each row of them - its same-row run - is one
# long, low light hugging the row, breathing as one, with no halo; the
# aisles between the rows stay dark.
# Before, a hundred tray pools washed the growth ring into one even haze.
const BANK_NAMES := ["tray", "tray_sg2", "tray_bowed", "planter", "vines"]
const BANK_ENERGY := 1.6
const BANK_SQUASH_Y := 0.55
# The work is the brightest thing in the room: a warm pool on each duty's
# anchor, strongest on the first duty still open (Main says which), dimmer
# on the rest and dimmer still once done. Set a little north of the anchor,
# between where the player stands and the thing they work on.
const HERO_ENERGY := {"current": 1.3, "open": 0.8, "done": 0.5}
## A pool settles to its new energy over OBJECTIVE_EASE_S (studio review
## round 3, R3-08) - the light answers the step rather than snapping to it.
## At once where nothing can be eased: out of a live tree, on a steady
## camera.
const OBJECTIVE_EASE_S := 0.6
## The pool sits on the fitting itself (studio review, R2-04): the centre of
## its anchor's frame_rect, scaled by the anchor's hero_scale meta (else
## HERO_SCALE) so the brightest band covers the fitting. HERO_OFFSET is for
## an anchor without a frame. The current duty's pool per room, and the bay's
## warmer pool colour.
const HERO_OFFSET := Vector2(0, -8)
const HERO_SCALE := 0.9
const HERO_CURRENT := {"CargoRoom": 1.3, "GrowthRing": 3.4, "HoldingRow": 1.6}
# The holding row's cells (studio review, R2-07): each occupied cell under a
# cold light of its own over its floor, DV-4's warm and always on, the empty
# one dark. Which is which: this node's metadata (warm_pen, empty_pen, world
# points), which build_backdrops reads too.
const PEN_FLOOR := Vector2i(13, 2)
# Round 2 sign-off: at 0.35 an occupied cell read as dark as the empty one,
# and DV-4's pool, under the gate's cyan on a blue-painted floor, read cold.
const PEN_LIGHT := {"color": Color(0.78, 0.86, 1.0), "energy": 2.2}
const WARM_PEN_LIGHT := {"color": Color(1.0, 0.70, 0.42), "energy": 2.4}
const PEN_REACH := 1.15  # the pool's size over the cell's longer side
# The growth ring's floor is painted teal: its duty's pool is warmer than
# the bay's so it still reads warm on it (round 2 sign-off).
const HERO_COLOURS := {"CargoRoom": Color(1.0, 0.86, 0.67), "GrowthRing": Color(1.0, 0.74, 0.46)}
# The growth ring's dark paint gets light of its own (growth ring review,
# F4), in the grow lamps' white, never the night: a spill on the aisle deck
# south of each lit run, fading before the next row; a fill over the root
# mat between the banks (world px rect), fading before the trays and walls.
const BANK_SPILL := {"GrowthRing": {"energy": 0.3, "throw": 18.0, "squash_y": 0.32}}
const ROOM_FILLS := {"GrowthRing": [{"rect": Rect2(40, 150, 272, 52), "energy": 0.11}]}
const FILL_COLOUR := Color(0.88, 0.96, 0.80)
# A screen that would pull the eye from the work, per room: its light and
# halo at this share.
const SCREEN_SCALE_ROOM := {"GrowthRing": 0.5}

var _animated: Array = []  # {light, glows: [[sprite, base_alpha]], base_energy, mode, phase}
var _map: SubViewport
var _mirrors: Array = []  # {light: PointLight2D, sprite: Sprite2D, boost: float}
var _add_material: CanvasItemMaterial
## Halos, cones, beacons, steam and motes on the world grid (pixel_glow).
var _glow_material: ShaderMaterial
var _cone: Texture2D
var _night: ColorRect
var _map_material: ShaderMaterial
var _flash_frames := 0
var _beacons: Array = []  # {light, halo, phase, speed}
# The alarm's night: its base colour, the colour it throbs toward, and how
# fast. A level of 0 means no alarm and a still night.
var _alert_night := Color.BLACK
var _alert_color := Color.BLACK
var _alert_level := 0
## On a steady camera nothing wobbles: the lights are written once, when the
## setting lands or the room changes, and skipped after.
var _steady_seen := false
var _steady_written := false
## Set when a light, a mirror or the night really changes: on a steady camera
## the light map is drawn again only then (see _process).
var _map_dirty := false


func _ready() -> void:
	var room := get_parent()
	if room == null:
		return
	_add_material = CanvasItemMaterial.new()
	_add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_material = ShaderMaterial.new()
	_glow_material.shader = load("res://scripts/presentation/pixel_glow.gdshader")
	if painted_backdrop:
		# The map carries the night; the canvas itself stays untinted.
		_set_ambient(room, Color.WHITE)
		_build_light_map(room)
		_drift_motes()
	else:
		_set_ambient(room, ambient)
	for layer in room.get_children():
		if layer is TileMapLayer:
			_light_layer(layer)
	for node in room.get_children():
		if node is Node2D and LUMINOUS_SPRITES.has(String(node.name)):
			_spawn(node.position, LUMINOUS_SPRITES[String(node.name)], 1.0)
		if node is AnimatedSprite2D and String(node.name) != "CrowdBehindGlass":
			_ground(node)
	if painted_backdrop:
		for layer in room.get_children():
			if layer is TileMapLayer:
				_vent_steam(layer)
		for lamp in lamps:
			_spawn_lamp(lamp)
		_light_pens(room)
		_fill_room()
		_raise_emissive(room)
		_mirror_lights(room)
		_sync_mirrors()
		_apply_objectives()


## Characters stand ON the floor: a hard two-tone contact shadow under each
## one, drawn behind its parent so it never covers the sprite itself.
func _ground(character: Node2D) -> void:
	# The cast is drawn at the rooms' density and shown at half scale; the
	# shadow is the environment's, one texel per world pixel, so it undoes
	# its parent's scale exactly.
	var inverse := Vector2(1.0 / character.scale.x, 1.0 / character.scale.y)
	var shadow := Sprite2D.new()
	shadow.name = "ContactShadow"
	# A body wider than a person's casts its own (studio review round 2,
	# R2-05): shadow_size and shadow_offset metadata, world px.
	if character.has_meta("shadow_size"):
		shadow.texture = _oval_shadow(Vector2i(character.get_meta("shadow_size")))
	else:
		shadow.texture = load("res://assets/art/shadow_px.png")
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.position = Vector2(character.get_meta("shadow_offset", Vector2(0, 9))) * inverse
	shadow.scale = inverse
	shadow.show_behind_parent = true
	character.add_child(shadow)
	if painted_backdrop:
		var key := PointLight2D.new()
		key.name = "KeyLight"
		key.texture = load("res://assets/art/light_cookie.png")
		key.color = KEY_LIGHT["color"]
		# A character already standing in a lamp's pool can ask for less:
		# a pale face under both reads as a white mask.
		key.energy = float(character.get_meta("key_energy", KEY_LIGHT["energy"]))
		# And a key can be shaped to the figure (round 4, the night pairs):
		# key_scale tightens the pool so it lifts the body and not the deck
		# beside it; key_offset (world px) sets it lower, on the jacket and
		# legs, so pale hair under a lamp is not lifted with them.
		key.texture_scale = float(character.get_meta("key_scale", KEY_LIGHT["scale"]))
		key.position = Vector2(character.get_meta("key_offset", Vector2.ZERO)) * inverse
		character.add_child(key)


## A hard two-tone oval like shadow_px.png, any size: a core at alpha 0.5
## inside a ring at 0.25, one texel per world pixel.
static func _oval_shadow(size: Vector2i) -> ImageTexture:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size) / 2.0
	for y in size.y:
		for x in size.x:
			var d := Vector2((x + 0.5 - centre.x) / centre.x, (y + 0.5 - centre.y) / centre.y)
			var r := d.length_squared()
			if r <= 0.45:
				img.set_pixel(x, y, Color8(6, 7, 12, 128))
			elif r <= 1.0:
				img.set_pixel(x, y, Color8(6, 7, 12, 64))
	return ImageTexture.create_from_image(img)


func _process(_delta: float) -> void:
	if _flash_frames > 0:
		_flash_frames -= 1
		if _flash_frames == 0 and _map_material != null:
			_map_material.set_shader_parameter("gain", MAP_GAIN)
	var t := Time.get_ticks_msec() / 1000.0
	# The setting turned over: on the steady camera the lights are written once
	# (below) and the light map is left alone until something really changes.
	if steady != _steady_seen:
		_steady_seen = steady
		_steady_written = false
		_map_dirty = true
		if _map != null:
			_map.render_target_update_mode = SubViewport.UPDATE_ONCE if steady \
				else SubViewport.UPDATE_ALWAYS
	if steady:
		if not _steady_written:
			_steady_written = true
			_write_steady()
	else:
		_steady_written = false
		_animate(t)
	if _alert_level > 0 and _night != null:
		# The whole room throbs with the klaxon: the night leans toward the
		# alarm's colour on every sweep, so the alarm is felt anywhere, not
		# only under a beacon.
		# On a steady camera the throb holds at the beacons' constant half -
		# the room is red, and it does not pulse (found by a Codex review).
		var throb := 0.5 if steady else pow(absf(sin(t * (2.6 if _alert_level == 1 else 4.2))), 4.0)
		var lit := _alert_night + _alert_color * ((0.08 + 0.06 * (_alert_level - 1)) * throb)
		var night := Color(lit.r / MAP_GAIN, lit.g / MAP_GAIN, lit.b / MAP_GAIN)
		if night != _night.color:
			_night.color = night
			_map_dirty = true
		if _map_material != null:
			# The throb is the night's, not a light's: keep it out of the steps.
			_map_material.set_shader_parameter("ambient_level", maxf(lit.r, maxf(lit.g, lit.b)))
	_sync_mirrors()
	if steady and _map_dirty and _map != null:
		# UPDATE_ONCE draws one frame and then disables itself: setting it
		# again is how a SubViewport is asked for one more.
		_map.render_target_update_mode = SubViewport.UPDATE_ONCE
	_map_dirty = false


## A frame of the room's light, off the steady camera: every flicker, breath
## and beacon. A light whose new energy is within a hair of the last one is
## left alone, and its mirror with it: at 60 frames a second most of a flicker
## only moves the light a fraction of a step nobody can see.
func _animate(t: float) -> void:
	for entry in _animated:
		var wobble := 1.0
		match entry["mode"]:
			FLICKER:
				# Two incommensurate sines plus a rare dip: tired hardware.
				wobble = 0.96 + 0.06 * sin(t * 13.0 + entry["phase"]) \
					+ 0.04 * sin(t * 29.7 + entry["phase"] * 2.3)
				if sin(t * 3.1 + entry["phase"] * 5.0) > 0.997:
					wobble -= MAX_SWING
			BREATHE:
				wobble = 1.0 + MAX_SWING * sin(t * 1.4 + entry["phase"])
		wobble = clampf(wobble, 1.0 - MAX_SWING, 1.0 + MAX_SWING)
		var light: PointLight2D = entry["light"]
		var energy: float = entry["base_energy"] * wobble
		if absf(energy - light.energy) < 0.001:
			continue
		light.energy = energy
		for glow in entry["glows"]:
			(glow[0] as Sprite2D).modulate.a = float(glow[1]) * wobble
	for beacon in _beacons:
		# A rotating beacon seen from above: a hard sweep, then dark.
		var sweep := pow(absf(sin(t * float(beacon["speed"]) + float(beacon["phase"]))), 4.0)
		var peak := 1.6 + 0.7 * (_alert_level - 1)
		var energy: float = peak * sweep
		if absf(energy - (beacon["light"] as PointLight2D).energy) < 0.001:
			continue
		(beacon["light"] as PointLight2D).energy = energy
		(beacon["halo"] as Sprite2D).modulate.a = (0.45 + 0.15 * (_alert_level - 1)) * sweep


## On the steady camera nothing wobbles: every flicker and breath holds its
## base energy, and every beacon its constant glow.
func _write_steady() -> void:
	for entry in _animated:
		(entry["light"] as PointLight2D).energy = entry["base_energy"]
		for glow in entry["glows"]:
			(glow[0] as Sprite2D).modulate.a = float(glow[1])
	for beacon in _beacons:
		(beacon["light"] as PointLight2D).energy = (1.6 + 0.7 * (_alert_level - 1)) * 0.5
		(beacon["halo"] as Sprite2D).modulate.a = (0.45 + 0.15 * (_alert_level - 1)) * 0.5


## Dust in the lamplight. Twenty quiet particles drifting the room's air, one
## world pixel each on the room's grid, additive so they only ever brighten;
## under the light map they vanish over dark floor and show only where a
## pool of light catches them.
func _drift_motes() -> void:
	var motes := CPUParticles2D.new()
	motes.name = "Motes"
	motes.amount = mote_amount
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(316, 172)
	motes.position = Vector2(320, 180)
	motes.direction = Vector2(1, -0.15)
	motes.spread = 30.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 2.0
	motes.initial_velocity_max = 7.0
	motes.texture = load("res://assets/art/mote_px.png")
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 1.0
	motes.color = mote_color
	motes.material = _glow_material
	motes.z_index = 3
	add_child(motes)


## Warm air off the floor vents: a few wisps rising and spreading as they
## fade, stepped on the room's grid. Drawn under the light map, so a vent's
## breath shows where a pool of light catches it and is gone in the dark -
## grey smudges in the dark corners read as dirt on the lens.
func _vent_steam(layer: TileMapLayer) -> void:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([
		Color(0.70, 0.76, 0.84, 0.0), Color(0.70, 0.76, 0.84, 0.2), Color(0.70, 0.76, 0.84, 0.0),
	])
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.45))
	swell.add_point(Vector2(1.0, 1.0))
	for cell in layer.get_used_cells():
		if not VENTS.has(layer.get_cell_atlas_coords(cell)):
			continue
		var wisps := CPUParticles2D.new()
		wisps.name = "VentSteam"
		wisps.texture = load("res://assets/art/glow_soft.png")
		wisps.position = to_local(layer.to_global(layer.map_to_local(cell)))
		wisps.amount = 5
		wisps.lifetime = 2.6
		wisps.preprocess = 2.6
		# Deterministic per vent, so no two breathe in step.
		wisps.randomness = 0.6
		wisps.seed = (cell.x * 73856093) ^ (cell.y * 19349663)
		wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		wisps.emission_rect_extents = Vector2(5, 3)
		wisps.direction = Vector2(0.15, -1)
		wisps.spread = 14.0
		wisps.gravity = Vector2.ZERO
		wisps.initial_velocity_min = 4.0
		wisps.initial_velocity_max = 8.0
		wisps.scale_amount_min = 0.3
		wisps.scale_amount_max = 0.45
		wisps.scale_amount_curve = swell
		wisps.color_ramp = fade
		wisps.material = _glow_material
		wisps.z_index = MAP_Z - 1
		add_child(wisps)


func _set_ambient(room: Node, color: Color) -> void:
	for child in room.get_children():
		if child is CanvasModulate:
			(child as CanvasModulate).color = color
			return
	var modulate := CanvasModulate.new()
	modulate.name = "AmbientDark"
	modulate.color = color
	add_child(modulate)


## The night as a texture: a room-sized viewport cleared to the ambient colour,
## lights added into it, and the whole of it multiplied over the room from z
## MAP_Z by light_map.gdshader, which also darkens the frame's corners.
func _build_light_map(room: Node) -> void:
	var size := Vector2(640, 360)
	var backdrop := room.get_node_or_null("Backdrop") as Sprite2D
	if backdrop != null and backdrop.texture != null:
		size = backdrop.texture.get_size() * backdrop.scale
	_map = SubViewport.new()
	_map.name = "LightMapViewport"
	_map.size = Vector2i(size)
	_map.disable_3d = true
	_map.transparent_bg = false
	# A steady room draws its map once and only again on a real change (see
	# _process); a moving one draws every frame.
	_map.render_target_update_mode = SubViewport.UPDATE_ONCE if steady else SubViewport.UPDATE_ALWAYS
	_map.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(_map)

	_night = ColorRect.new()
	_night.name = "Night"
	_night.color = Color(ambient.r / MAP_GAIN, ambient.g / MAP_GAIN, ambient.b / MAP_GAIN)
	_night.size = size
	_map.add_child(_night)

	var overlay := Sprite2D.new()
	overlay.name = "LightMap"
	overlay.texture = _map.get_texture()
	overlay.centered = false
	overlay.z_index = MAP_Z
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var apply := ShaderMaterial.new()
	apply.shader = load("res://scripts/presentation/light_map.gdshader")
	apply.set_shader_parameter("gain", MAP_GAIN)
	apply.set_shader_parameter("vignette_corner", VIGNETTE_CORNER)
	apply.set_shader_parameter("map_texels", size)
	apply.set_shader_parameter("bands", LIGHT_BANDS)
	apply.set_shader_parameter("ambient_level", maxf(ambient.r, maxf(ambient.g, ambient.b)))
	overlay.material = apply
	add_child(overlay)
	_map_material = apply


## Every PointLight2D in the room moves its drawing into the map: its item
## cull mask goes to zero so the engine stops applying it to the canvas, and a
## sprite in the map follows it every frame - position, colour, energy,
## visibility - so animation and moving owners (the player) just work.
func _mirror_lights(node: Node) -> void:
	for child in node.get_children():
		if child == _map:
			continue
		if child is PointLight2D:
			# The room's own authored lights balance with the spawned ones
			# (which already carry energy_scale); a character's light is
			# tuned where the character is.
			var light := child as PointLight2D
			_mirror(light, energy_scale if light.get_parent() == get_parent() else 1.0)
		_mirror_lights(child)


func _mirror(light: PointLight2D, boost: float) -> void:
	light.range_item_cull_mask = 0
	var sprite := Sprite2D.new()
	sprite.texture = light.texture
	sprite.material = _add_material
	_map.add_child(sprite)
	_mirrors.append({"light": light, "sprite": sprite, "boost": boost})


## The shift's alarm, in the room. At level 1 (the first threshold) the night
## takes a cast of the alarm's colour and beacons turn over the fixtures; at 2
## (lockdown) the cast deepens and the beacons turn faster. 0 clears it.
func set_alert(color: Color, level: int) -> void:
	if not painted_backdrop or _map == null or _night == null:
		return
	if level == _alert_level and color.is_equal_approx(_alert_color):
		return
	for beacon in _beacons:
		var gone: Node = beacon["light"]
		for index in range(_mirrors.size() - 1, -1, -1):
			if _mirrors[index]["light"] == gone:
				(_mirrors[index]["sprite"] as Node).queue_free()
				_mirrors.remove_at(index)
		gone.queue_free()
		(beacon["halo"] as Node).queue_free()
	_beacons.clear()
	var cast := Color(color.r * 0.5, color.g * 0.32, color.b * 0.3)
	var night := ambient.lerp(cast, clampf(0.2 * level, 0.0, 0.4))
	_night.color = Color(night.r / MAP_GAIN, night.g / MAP_GAIN, night.b / MAP_GAIN)
	if _map_material != null:
		# The steps start above the night, whatever colour the night takes.
		_map_material.set_shader_parameter("ambient_level", maxf(night.r, maxf(night.g, night.b)))
	_alert_night = night
	_alert_color = color
	_alert_level = level
	# The night and any new beacons change what the map holds: on a steady
	# camera that must ask it to draw again, and the lights with it.
	_steady_written = false
	_map_dirty = true
	if level <= 0:
		return
	var spots := PackedVector2Array()
	if lamps.size() >= 2:
		for index in range(0, lamps.size(), 2):
			spots.append(lamps[index])
	else:
		var size := _night.size
		spots = PackedVector2Array([Vector2(size.x * 0.3, 40), Vector2(size.x * 0.7, 40)])
	for spot in spots:
		var light := PointLight2D.new()
		light.name = "AlarmBeacon"
		light.position = to_local(spot) + Vector2(0, 30)
		light.color = color
		light.energy = 0.0
		light.texture = load("res://assets/art/light_cookie.png")
		light.texture_scale = 1.7
		add_child(light)
		_mirror(light, 1.0)
		var halo := _glow(spot, color, 0.0, 0.8)
		_beacons.append({
			"light": light, "halo": halo,
			"phase": fposmod(spot.x * 0.05, TAU), "speed": 2.6 if level == 1 else 4.2,
		})


func _sync_mirrors() -> void:
	for entry in _mirrors:
		var sprite: Sprite2D = entry["sprite"]
		# Untyped first: a freed light cannot be assigned to a typed variable.
		var light_ref = entry["light"]
		if not is_instance_valid(light_ref):
			if sprite.visible:
				sprite.visible = false
				_map_dirty = true
			continue
		var light: PointLight2D = light_ref
		var visible_now: bool = light.enabled and light.is_visible_in_tree()
		var at: Vector2 = to_local(light.global_position) + light.offset
		var squash: Vector2 = light.get_meta("map_squash", Vector2.ONE)
		var scale: Vector2 = squash * light.texture_scale
		var lit := light.color * (light.energy * float(entry["boost"]) / MAP_GAIN)
		var modulate := Color(lit.r, lit.g, lit.b, 1.0)
		# Only a real move, fade or hide is written - and on a steady camera
		# only one of those asks the light map to draw itself again, so it
		# holds its last frame while nothing in the room does.
		if sprite.visible == visible_now and sprite.position == at and sprite.scale == scale \
				and sprite.modulate == modulate:
			continue
		sprite.visible = visible_now
		sprite.position = at
		sprite.scale = scale
		sprite.modulate = modulate
		_map_dirty = true


## A painted ceiling lamp: the pool on the floor below, a halo at the fixture,
## and a cone of lit air joining them. Every third lamp is a tired one.
func _spawn_lamp(at: Vector2) -> void:
	var mode: String = FLICKER if int(at.x / 16.0) % 3 == 1 else STEADY
	var light := PointLight2D.new()
	light.name = "LampPool"
	light.position = to_local(at) + Vector2(0, LAMP_THROW)
	light.color = fixture_color
	light.energy = LAMP_ENERGY * energy_scale
	light.texture = load("res://assets/art/light_cookie.png")
	light.texture_scale = LAMP_SCALE
	light.set_meta("map_squash", LAMP_SQUASH)
	add_child(light)

	var halo := _glow(at, fixture_color, 0.34, 0.45)
	if _cone == null:
		_cone = _cone_texture()
	var cone := Sprite2D.new()
	cone.name = "LampCone"
	cone.texture = _cone
	cone.centered = false
	cone.offset = Vector2(-_cone.get_width() / 2.0, 0)
	cone.position = to_local(at) + Vector2(0, 3)
	cone.scale = Vector2(1.9, (LAMP_THROW + 20.0) / _cone.get_height())
	cone.modulate = Color(fixture_color, CONE_ALPHA)
	cone.material = _glow_material
	cone.z_index = GLOW_Z
	add_child(cone)
	var floor_glow := _glow(at + Vector2(0, LAMP_THROW), fixture_color, 0.10, 1.6)
	floor_glow.scale = Vector2(1.6 * LAMP_SQUASH.x, 1.6 * LAMP_SQUASH.y)
	_animated.append({
		"light": light,
		"glows": [[halo, halo.modulate.a], [cone, cone.modulate.a], [floor_glow, floor_glow.modulate.a]],
		"base_energy": light.energy,
		"mode": mode,
		"phase": fposmod(at.x * 0.37 + at.y * 0.61, TAU),
	})


## A soft wedge of lit air: narrow at the fixture, wide at the floor, fading
## as it falls. Built once per room from pixels, shared by every lamp.
func _cone_texture() -> Texture2D:
	var w := 48
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var t := float(y) / float(h - 1)
		var half := lerpf(2.5, float(w) / 2.0, t)
		for x in w:
			var d := absf(float(x) + 0.5 - float(w) / 2.0) / half
			var edge := clampf(1.0 - d, 0.0, 1.0)
			var a := smoothstep(0.0, 0.5, edge) * pow(1.0 - t, 1.2) * smoothstep(0.0, 0.1, t)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## Signs, icons and screens are light sources: above the map they keep their
## full colour, so the dark reads as dark around them rather than on them.
func _raise_emissive(room: Node) -> void:
	for node in room.get_children():
		if not node is CanvasItem:
			continue
		var name_text := String(node.name)
		var emissive := EMISSIVE_NAMES.has(name_text)
		for prefix in EMISSIVE_PREFIXES:
			emissive = emissive or name_text.begins_with(prefix)
		if emissive:
			# Floating icons sit over the signs they annotate: the room sorts
			# its children by y, and an icon placed a little above its sign
			# would otherwise be drawn first, under it.
			var over := 1 if name_text.begins_with("Icon") else 0
			(node as CanvasItem).z_index = EMISSIVE_Z + over


func _light_layer(layer: TileMapLayer) -> void:
	# Collect luminous cells per class, then cluster 4-adjacent runs so a row
	# of trays becomes one wide pool instead of a picket line of lights.
	var by_class := {}
	var wall_runs: Array = []
	for cell in layer.get_used_cells():
		var atlas := layer.get_cell_atlas_coords(cell)
		if LUMINOUS_TILES.has(atlas):
			if not by_class.has(atlas):
				by_class[atlas] = []
			by_class[atlas].append(cell)
		elif atlas == WALL_N:
			wall_runs.append(cell)
	if not painted_backdrop or lamps.is_empty():
		_spawn_fixtures(layer, wall_runs)
	var bank_cells := {}
	for atlas in by_class.keys():
		if BANK_NAMES.has(String(LUMINOUS_TILES[atlas]["name"])):
			for cell in by_class[atlas]:
				bank_cells[cell] = LUMINOUS_TILES[atlas]
			by_class.erase(atlas)
	_spawn_banks(layer, bank_cells)
	for atlas in by_class:
		var params: Dictionary = LUMINOUS_TILES[atlas]
		for cluster in _clusters(by_class[atlas]):
			var center := Vector2.ZERO
			for cell in cluster:
				center += layer.map_to_local(cell)
			center /= cluster.size()
			center += params.get("offset", Vector2.ZERO)
			var spread: float = 1.0 + 0.35 * sqrt(float(cluster.size()) - 1.0)
			var use: Dictionary = params
			if String(params["name"]) == "screen" and SCREEN_SCALE_ROOM.has(String(get_parent().name)):
				var share := float(SCREEN_SCALE_ROOM[String(get_parent().name)])
				use = params.duplicate()
				use["energy"] = float(params["energy"]) * share
				use["halo"] = share
			_spawn(layer.to_global(center), use, spread)


## A bank per same-row run of grow cells: one long, low pool along the row,
## breathing on one phase.
func _spawn_banks(layer: TileMapLayer, cells: Dictionary) -> void:
	var ordered: Array = cells.keys()
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var run: Array = []
	for index in ordered.size() + 1:
		var cell: Vector2i = ordered[index] if index < ordered.size() else Vector2i(-99, -99)
		if not run.is_empty() and (cell.y != run[-1].y or cell.x != run[-1].x + 1):
			_spawn_bank(layer, run, cells[run[0]])
			run = []
		if index < ordered.size():
			run.append(cell)


func _spawn_bank(layer: TileMapLayer, run: Array, params: Dictionary) -> void:
	var center := Vector2.ZERO
	for cell in run:
		center += layer.map_to_local(cell)
	center = layer.to_global(center / run.size())
	var light := PointLight2D.new()
	light.name = "BankLight"
	light.position = to_local(center)
	light.color = params["color"]
	light.energy = params["energy"] * BANK_ENERGY * POOL_ENERGY * energy_scale
	light.texture = load("res://assets/art/light_cookie.png")
	light.texture_scale = params["scale"] * POOL_SCALE
	var cookie := float(light.texture.get_width()) * light.texture_scale
	light.set_meta("map_squash", Vector2(maxf(1.0, (16.0 * run.size() + 24.0) / cookie), BANK_SQUASH_Y))
	add_child(light)
	var spill: Dictionary = BANK_SPILL.get(String(get_parent().name), {})
	if not spill.is_empty():
		var aisle := PointLight2D.new()
		aisle.name = "BankSpill"
		aisle.position = light.position + Vector2(0, float(spill["throw"]))
		aisle.color = params["color"]
		aisle.energy = float(spill["energy"]) * energy_scale / 2.0
		aisle.texture = light.texture
		aisle.texture_scale = light.texture_scale
		aisle.set_meta("map_squash", Vector2(light.get_meta("map_squash").x, float(spill["squash_y"])))
		add_child(aisle)
	if params["mode"] != STEADY:
		_animated.append({
			"light": light, "glows": [], "base_energy": light.energy, "mode": params["mode"],
			"phase": fposmod(center.x * 0.37 + center.y * 0.61, TAU),
		})


## The commit's answer in the light: the map's gain up a tenth for two
## frames. Not on the steady camera. (The room's throb carries an alarm's
## colour; the screen-wide flash that used to go with it is gone, R3-08.)
func flash() -> void:
	if steady or _map_material == null:
		return
	_flash_frames = 2
	_map_material.set_shader_parameter("gain", MAP_GAIN * 1.1)


## Which duty anchors are the work right now, from Main: the first duty still
## open ("current"), the other open ones, and the done ones. Each gets its
## warm pool at the matching energy; anchors not named keep none.
func set_objectives(current: String, open: Array, done: Array) -> void:
	_objectives.clear()
	for target in done:
		_objectives[String(target)] = "done"
	for target in open:
		_objectives[String(target)] = "open"
	if current != "":
		_objectives[current] = "current"
	_apply_objectives()


func _apply_objectives() -> void:
	if _map == null or not painted_backdrop:
		return
	var anchors := get_parent().get_node_or_null("InteractionAnchors")
	for target in _objectives:
		var light: PointLight2D = _heroes.get(target)
		if light == null and anchors != null:
			for anchor in anchors.get_children():
				if anchor.has_meta("target_id") and String(anchor.get_meta("target_id")) == target:
					light = PointLight2D.new()
					light.name = "HeroPool"
					var at: Vector2 = (anchor as Node2D).global_position + HERO_OFFSET
					var frame: Variant = anchor.get_meta("frame_rect", null)
					if frame is Rect2 and (frame as Rect2).has_area():
						at = get_parent().to_global((frame as Rect2).get_center())
					light.position = to_local(at)
					light.color = HERO_COLOURS.get(String(get_parent().name), hero_color)
					light.texture = load("res://assets/art/light_cookie.png")
					light.texture_scale = float(anchor.get_meta("hero_scale", HERO_SCALE))
					# A new pool comes up from dark.
					light.energy = 0.0
					add_child(light)
					_mirror(light, 1.0)
					_heroes[target] = light
					break
		if light != null:
			var energy: float = HERO_ENERGY[_objectives[target]]
			if String(_objectives[target]) == "current":
				energy = float(HERO_CURRENT.get(String(get_parent().name), energy))
			_ease_energy(light, energy * energy_scale / 2.0)
	for target in _heroes:
		(_heroes[target] as PointLight2D).visible = _objectives.has(target)


## The pool's energy to `energy` over OBJECTIVE_EASE_S; at once where there
## is no live tree to ease in, or on a steady camera.
func _ease_energy(light: PointLight2D, energy: float) -> void:
	var key := light.get_instance_id()
	var running: Variant = _energy_tweens.get(key)
	if running is Tween and (running as Tween).is_valid():
		(running as Tween).kill()
	_energy_tweens.erase(key)
	if is_equal_approx(light.energy, energy):
		return
	if steady or not is_inside_tree() or DisplayServer.get_name() == "headless":
		light.energy = energy
		return
	var tween := create_tween()
	tween.tween_property(light, "energy", energy, OBJECTIVE_EASE_S) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_energy_tweens[key] = tween


## Fill lights over a room's dark stretches (ROOM_FILLS), shaped to them.
func _fill_room() -> void:
	var cookie: Texture2D = load("res://assets/art/light_cookie.png")
	for fill in ROOM_FILLS.get(String(get_parent().name), []):
		var rect: Rect2 = fill["rect"]
		var light := PointLight2D.new()
		light.name = "RoomFill"
		light.position = to_local(get_parent().to_global(rect.get_center()))
		light.color = FILL_COLOUR
		light.energy = float(fill["energy"]) * energy_scale / 2.0
		light.texture = cookie
		var longer := maxf(rect.size.x, rect.size.y)
		light.texture_scale = longer * 1.2 / float(cookie.get_width())
		light.set_meta("map_squash", rect.size / longer)
		add_child(light)


## A light over each occupied cell's floor, shaped to the cell.
func _light_pens(room: Node) -> void:
	var layer := room.get_node_or_null("FloorAndWalls") as TileMapLayer
	if layer == null:
		return
	var cells: Array = []
	for cell in layer.get_used_cells():
		if layer.get_cell_atlas_coords(cell) == PEN_FLOOR:
			cells.append(cell)
	if cells.is_empty():
		return
	var warm: Vector2 = get_meta("warm_pen", Vector2(-1, -1))
	var empty: Vector2 = get_meta("empty_pen", Vector2(-1, -1))
	var cookie: Texture2D = load("res://assets/art/light_cookie.png")
	var index := 0
	for pen in _clusters(cells):
		index += 1
		var low := Vector2i(pen[0])
		var high := Vector2i(pen[0])
		for cell in pen:
			low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
			high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
		var top_left := layer.map_to_local(low) - Vector2(8, 8)
		var box := Rect2(top_left, Vector2(high - low + Vector2i.ONE) * 16.0)
		if box.has_point(empty):
			continue
		var params: Dictionary = WARM_PEN_LIGHT if box.has_point(warm) else PEN_LIGHT
		var light := PointLight2D.new()
		light.name = "PenLight%d" % index
		light.position = to_local(layer.to_global(box.get_center()))
		light.color = params["color"]
		light.energy = float(params["energy"]) * energy_scale / 2.0
		light.texture = cookie
		var longer := maxf(box.size.x, box.size.y)
		light.texture_scale = longer * PEN_REACH / float(cookie.get_width())
		light.set_meta("map_squash", box.size / longer)
		add_child(light)


## Ceiling strips along the top wall: one warm pool every few tiles, throwing
## light DOWN into the aisle so the floor plating stays readable in the dark.
func _spawn_fixtures(layer: TileMapLayer, cells: Array) -> void:
	for cluster in _clusters(cells):
		var xs: Array = []
		for cell in cluster:
			xs.append(cell)
		xs.sort()
		var count := 0
		for cell in xs:
			count += 1
			if (count - 1) % FIXTURE_SPACING != FIXTURE_SPACING / 2:
				continue
			# On the wall's face in a painted room, where the backdrop draws the
			# fitting (build_backdrops.wall_fittings uses this same rule).
			var lamp: Vector2 = layer.to_global(layer.map_to_local(cell)) + Vector2(0, 4 if painted_backdrop else 12)
			# Not over a holding cell: the cells have their own lights (R2-07).
			var land := layer.local_to_map(layer.to_local(lamp + Vector2(0, 38)))
			if layer.get_cell_atlas_coords(land) == PEN_FLOOR:
				continue
			var mode: String = FLICKER if (cell.x + cell.y) % 5 == 0 else STEADY
			# The lamp sits on the wall; its pool lands on the aisle floor
			# below, the way the reference throws light onto the pavement.
			_spawn(lamp, {
				"name": "fixture", "color": fixture_color,
				"energy": float(FIXTURE_ENERGY_ROOM.get(String(get_parent().name), FIXTURE_ENERGY)),
				"scale": 0.95, "mode": mode, "throw": Vector2(0, 38),
			}, 1.0)


func _clusters(cells: Array) -> Array:
	var remaining := {}
	for cell in cells:
		remaining[cell] = true
	var out: Array = []
	while not remaining.is_empty():
		var seed_cell: Vector2i = remaining.keys()[0]
		var cluster: Array[Vector2i] = []
		var queue: Array[Vector2i] = [seed_cell]
		remaining.erase(seed_cell)
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_back()
			cluster.append(cell)
			for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var next: Vector2i = cell + step
				if remaining.has(next):
					remaining.erase(next)
					queue.append(next)
		out.append(cluster)
	return out


func _spawn(at: Vector2, params: Dictionary, spread: float) -> void:
	var light := PointLight2D.new()
	light.position = to_local(at) + params.get("throw", Vector2.ZERO)
	light.color = params["color"]
	light.energy = params["energy"] * energy_scale * POOL_ENERGY
	light.texture = load("res://assets/art/light_cookie.png")
	light.texture_scale = params["scale"] * spread * POOL_SCALE
	add_child(light)

	var glows: Array = []
	if not NO_HALO.has(String(params.get("name", ""))):
		var alpha: float = (0.30 if not painted_backdrop else 0.20) * float(params.get("halo", 1.0))
		var halo := _glow(at, params["color"], alpha, minf(0.6 * spread, HALO_MAX))
		glows.append([halo, halo.modulate.a])
	if params["mode"] != STEADY:
		_animated.append({
			"light": light,
			"glows": glows,
			"base_energy": light.energy,
			"mode": params["mode"],
			# Deterministic per-position phase: no RNG, no per-run variance.
			"phase": fposmod(at.x * 0.37 + at.y * 0.61, TAU),
		})


## An additive halo: the web renderer has no bloom, so light sources glow by
## drawing their own. Painted rooms draw it above the map, unfaded.
func _glow(at: Vector2, color: Color, alpha: float, size: float) -> Sprite2D:
	var halo := Sprite2D.new()
	halo.texture = load("res://assets/art/glow_soft.png")
	halo.position = to_local(at)
	halo.modulate = Color(color, alpha)
	halo.scale = Vector2.ONE * size
	halo.material = _glow_material
	halo.z_index = GLOW_Z if painted_backdrop else 1
	add_child(halo)
	return halo
