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
## Coordinates in LUMINOUS_TILES are atlas coords from tile_manifest.json;
## re-check them after regenerating the atlas with a changed tile order.

## Ambient darkness for this room. The mock sits around a quarter brightness
## with a blue cast; rooms override for mood (growth greener, holding colder).
@export var ambient := Color(0.30, 0.33, 0.40)
## Scales every generated light's energy at once, for room-level balance.
@export var energy_scale := 1.0
## Hue of the ceiling fixtures spawned along the top wall runs - the aisle
## rhythm the reference leans on. Warm in the bay, colder down-ship.
@export var fixture_color := Color(0.95, 0.70, 0.35)
## True when the room draws a painted backdrop that already carries its own
## darkness and lamp pools. Ambient lifts to near-white (the art IS the
## night), baked steady pools and fixtures stop spawning, and only the
## animated accents - flicker and breathe - keep moving over the paint.
@export var painted_backdrop := false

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
	Vector2i(1, 2): {"name": "tray", "color": Color(0.47, 0.84, 0.38), "energy": 0.34, "scale": 0.55, "mode": BREATHE},
	Vector2i(3, 2): {"name": "tray_sg2", "color": Color(0.47, 0.84, 0.38), "energy": 0.34, "scale": 0.55, "mode": BREATHE},
	Vector2i(4, 2): {"name": "tray_bowed", "color": Color(0.47, 0.84, 0.38), "energy": 0.30, "scale": 0.50, "mode": BREATHE},
	Vector2i(12, 2): {"name": "glass", "color": Color(0.20, 0.83, 0.78), "energy": 0.32, "scale": 0.60, "mode": BREATHE},
	Vector2i(14, 2): {"name": "monitors", "color": Color(0.16, 0.84, 0.82), "energy": 0.45, "scale": 0.55, "mode": FLICKER},
	Vector2i(5, 3): {"name": "frost", "color": Color(0.66, 0.83, 0.94), "energy": 0.28, "scale": 0.50, "mode": STEADY},
	Vector2i(1, 3): {"name": "muster", "color": Color(0.95, 0.66, 0.23), "energy": 0.32, "scale": 0.50, "mode": STEADY},
	Vector2i(8, 3): {"name": "board", "color": Color(0.91, 0.75, 0.48), "energy": 0.28, "scale": 0.45, "mode": STEADY},
}

const WALL_N := Vector2i(5, 0)
# One fixture every so many tiles of a top-wall run.
const FIXTURE_SPACING := 6
# Broad-pool multipliers: the reference pools are wide, not pin spots.
const POOL_SCALE := 1.45
const POOL_ENERGY := 1.1

# Named sibling sprites -> accent light. Signs are the room's neon.
const LUMINOUS_SPRITES := {
	"SignSeal": {"color": Color(0.35, 0.87, 0.62), "energy": 0.45, "scale": 0.55, "mode": STEADY},
	"SignAudit": {"color": Color(0.16, 0.84, 0.82), "energy": 0.45, "scale": 0.55, "mode": STEADY},
	"SignCargo": {"color": Color(0.95, 0.66, 0.23), "energy": 0.42, "scale": 0.55, "mode": STEADY},
	"SignExit": {"color": Color(0.93, 0.30, 0.26), "energy": 0.48, "scale": 0.55, "mode": FLICKER},
	"SurveillanceScreen": {"color": Color(0.16, 0.84, 0.82), "energy": 0.50, "scale": 0.70, "mode": FLICKER},
	"StatusLamp": {"color": Color(0.95, 0.66, 0.23), "energy": 0.40, "scale": 0.40, "mode": FLICKER},
	"CrowdBehindGlass": {"color": Color(0.90, 0.72, 0.46), "energy": 0.26, "scale": 0.65, "mode": STEADY},
}

var _animated: Array = []  # {light, halo, base_energy, base_alpha, mode, phase}


func _ready() -> void:
	var room := get_parent()
	if room == null:
		return
	if painted_backdrop:
		ambient = Color(0.93, 0.94, 0.97)
		_drift_motes()
	_set_ambient(room)
	var halo_material := CanvasItemMaterial.new()
	halo_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for layer in room.get_children():
		if layer is TileMapLayer:
			_light_layer(layer, halo_material)
	for node in room.get_children():
		if node is Node2D and LUMINOUS_SPRITES.has(String(node.name)):
			_spawn(node.position, LUMINOUS_SPRITES[String(node.name)], 1.0, halo_material)
		if node is AnimatedSprite2D and String(node.name) != "CrowdBehindGlass":
			_ground(node)


## Characters stand ON the floor: a soft contact shadow under each one,
## drawn behind its parent so it never covers the sprite itself.
func _ground(character: Node2D) -> void:
	var shadow := Sprite2D.new()
	shadow.name = "ContactShadow"
	shadow.texture = load("res://assets/art/shadow_soft.png")
	shadow.position = Vector2(0, 9)
	shadow.modulate = Color(1, 1, 1, 0.75)
	shadow.scale = Vector2(0.8, 0.8)
	shadow.show_behind_parent = true
	character.add_child(shadow)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for entry in _animated:
		var wobble := 1.0
		match entry["mode"]:
			FLICKER:
				# Two incommensurate sines plus a rare deep dip: tired hardware.
				wobble = 0.92 + 0.06 * sin(t * 13.0 + entry["phase"]) \
					+ 0.04 * sin(t * 29.7 + entry["phase"] * 2.3)
				if sin(t * 3.1 + entry["phase"] * 5.0) > 0.997:
					wobble *= 0.55
			BREATHE:
				wobble = 0.88 + 0.12 * sin(t * 1.4 + entry["phase"])
		var light: PointLight2D = entry["light"]
		light.energy = entry["base_energy"] * wobble
		var halo: Sprite2D = entry["halo"]
		if halo != null:
			halo.modulate.a = entry["base_alpha"] * wobble


## Dust in the lamplight. Twenty quiet particles drifting the room's air,
## additive so they only ever brighten, invisible over dark floor and a
## breath of life across every pool of light.
func _drift_motes() -> void:
	var motes := CPUParticles2D.new()
	motes.name = "Motes"
	motes.amount = 20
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
	motes.scale_amount_min = 0.6
	motes.scale_amount_max = 1.2
	motes.color = Color(1.0, 0.95, 0.85, 0.10)
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	motes.material = material
	motes.z_index = 3
	add_child(motes)


func _set_ambient(room: Node) -> void:
	for child in room.get_children():
		if child is CanvasModulate:
			(child as CanvasModulate).color = ambient
			return
	var modulate := CanvasModulate.new()
	modulate.name = "AmbientDark"
	modulate.color = ambient
	add_child(modulate)


func _light_layer(layer: TileMapLayer, halo_material: CanvasItemMaterial) -> void:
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
	if not painted_backdrop:
		_spawn_fixtures(layer, wall_runs, halo_material)
	for atlas in by_class:
		var params: Dictionary = LUMINOUS_TILES[atlas]
		if painted_backdrop and String(params["mode"]) == STEADY:
			continue
		for cluster in _clusters(by_class[atlas]):
			var center := Vector2.ZERO
			for cell in cluster:
				center += layer.map_to_local(cell)
			center /= cluster.size()
			var spread: float = 1.0 + 0.35 * sqrt(float(cluster.size()) - 1.0)
			_spawn(layer.to_global(center), params, spread, halo_material)


## Ceiling strips along the top wall: one warm pool every few tiles, throwing
## light DOWN into the aisle so the floor plating stays readable in the dark.
func _spawn_fixtures(layer: TileMapLayer, cells: Array, halo_material: CanvasItemMaterial) -> void:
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
			var lamp: Vector2 = layer.to_global(layer.map_to_local(cell)) + Vector2(0, 12)
			var mode: String = FLICKER if (cell.x + cell.y) % 5 == 0 else STEADY
			# The lamp sits on the wall; its pool lands on the aisle floor
			# below, the way the reference throws light onto the pavement.
			_spawn(lamp, {
				"name": "fixture", "color": fixture_color,
				"energy": 0.46, "scale": 0.95, "mode": mode, "throw": Vector2(0, 38),
			}, 1.0, halo_material)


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


func _spawn(at: Vector2, params: Dictionary, spread: float, halo_material: CanvasItemMaterial) -> void:
	var light := PointLight2D.new()
	light.position = to_local(at) + params.get("throw", Vector2.ZERO)
	light.color = params["color"]
	var painted_damp := 0.5 if painted_backdrop else 1.0
	light.energy = params["energy"] * energy_scale * POOL_ENERGY * painted_damp
	light.texture = load("res://assets/art/light_cookie.png")
	light.texture_scale = params["scale"] * spread * POOL_SCALE
	add_child(light)

	var halo := Sprite2D.new()
	halo.texture = load("res://assets/art/glow_soft.png")
	halo.position = to_local(at)
	halo.modulate = Color(params["color"], 0.30 * (0.6 if painted_backdrop else 1.0))
	halo.scale = Vector2.ONE * (0.6 * spread)
	halo.material = halo_material
	halo.z_index = 1
	add_child(halo)

	if params["mode"] != STEADY:
		_animated.append({
			"light": light,
			"halo": halo,
			"base_energy": light.energy,
			"base_alpha": halo.modulate.a,
			"mode": params["mode"],
			# Deterministic per-position phase: no RNG, no per-run variance.
			"phase": fposmod(at.x * 0.37 + at.y * 0.61, TAU),
		})
