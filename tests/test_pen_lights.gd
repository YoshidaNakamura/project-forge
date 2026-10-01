extends RefCounted

## The holding row's cells are lit one by one (studio review, R2-07): every
## occupied cell has a light of its own over its floor, DV-4's cell a warm
## one, and the cell that stands empty none. The muster plates beside them
## are not the work and cost nothing, so their light is neither warm nor
## COST's amber (R3-07).

const EXPECTED_LIT := 13  # fourteen cells, one empty
const MUSTER_TILE := Vector2i(1, 3)
const MUSTER_MAX_ENERGY := 0.15
const HUE_CLEARANCE_DEG := 30.0
const Lighting := preload("res://scripts/presentation/room_lighting.gd")


func run(a) -> void:
	_test_muster_light(a)
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var room := (load("res://scenes/holding_row.tscn") as PackedScene).instantiate()
	tree.root.add_child(room)
	var lighting = room.get_node_or_null("AutoLights")
	a.is_true(lighting != null and lighting.has_meta("warm_pen") and lighting.has_meta("empty_pen"),
		"The holding row names DV-4's cell and the empty one")
	if lighting == null:
		room.free()
		return
	if not lighting.is_node_ready():
		lighting._ready()
	var warm: Vector2 = lighting.get_meta("warm_pen")
	var empty: Vector2 = lighting.get_meta("empty_pen")
	var lit := 0
	var warm_lights := 0
	for child in lighting.get_children():
		var light := child as PointLight2D
		if light == null or not String(light.name).begins_with("PenLight"):
			continue
		lit += 1
		var at: Vector2 = lighting.position + light.position
		a.is_true(at.distance_to(empty) > 24.0, "no light over the empty cell (one at %s)" % at)
		if light.color.is_equal_approx(Lighting.WARM_PEN_LIGHT["color"]):
			warm_lights += 1
			a.is_true(at.distance_to(warm) < 64.0, "the warm light is DV-4's (at %s)" % at)
	a.equals(lit, EXPECTED_LIT, "every occupied cell has its light")
	a.equals(warm_lights, 1, "one cell - DV-4's - is lit warm")
	room.free()


## The muster plates' light: faint, and its hue at least HUE_CLEARANCE_DEG
## from COST's, so nothing that is not a cost glows like one.
func _test_muster_light(a) -> void:
	a.is_true(Lighting.LUMINOUS_TILES.has(MUSTER_TILE), "the muster plate tile is a luminous tile")
	if not Lighting.LUMINOUS_TILES.has(MUSTER_TILE):
		return
	var muster: Dictionary = Lighting.LUMINOUS_TILES[MUSTER_TILE]
	a.is_true(float(muster["energy"]) <= MUSTER_MAX_ENERGY,
		"the muster light is faint (energy %.2f <= %.2f)" % [float(muster["energy"]), MUSTER_MAX_ENERGY])
	var colour: Color = muster["color"]
	var apart: float = absf(colour.h - UiPalette.COST.h) * 360.0
	apart = minf(apart, 360.0 - apart)
	a.is_true(apart >= HUE_CLEARANCE_DEG,
		"the muster light's hue is %.0f degrees from COST's (at least %.0f)" % [apart, HUE_CLEARANCE_DEG])
	a.is_true(colour.b > colour.r, "the muster light is cold, not warm")
