extends RefCounted

## Every character in a painted room carries a key light of their own
## (room_lighting._ground). Round 4's night pairs shape Mara's: tighter than
## the default and set lower, on her jacket and legs, so it lifts her off the
## deck at the establishing zoom without lifting the deck beside her, or her
## pale hair past the CCTV monitor under the bay's lamps. A character with no
## key metadata keeps the default key, centred on them.

const Lighting := preload("res://scripts/presentation/room_lighting.gd")


func run(a) -> void:
	var mara := _key(a, "res://scenes/cargo_room.tscn", "MaraSprite")
	if not mara.is_empty():
		a.is_true(float(mara["scale"]) < float(Lighting.KEY_LIGHT["scale"]),
			"Mara's key is tighter than the default (%.2f < %.2f)" % [float(mara["scale"]), float(Lighting.KEY_LIGHT["scale"])])
		a.is_true(is_equal_approx(float(mara["scale"]), float(mara["meta_scale"])), "Mara's key takes its size from key_scale")
		a.is_true((mara["world_offset"] as Vector2).is_equal_approx(mara["meta_offset"]),
			"Mara's key sits key_offset world px from her (%s, meta %s)" % [mara["world_offset"], mara["meta_offset"]])
		a.is_true((mara["world_offset"] as Vector2).y > 0.0, "Mara's key sits below her centre, off her hair")
	var holm := _key(a, "res://scenes/holding_row.tscn", "HolmSprite")
	if not holm.is_empty():
		a.is_true(is_equal_approx(float(holm["scale"]), float(Lighting.KEY_LIGHT["scale"])),
			"Holm keeps the default key size (%.2f)" % float(holm["scale"]))
		a.is_true((holm["world_offset"] as Vector2).is_zero_approx(), "Holm's key is centred on her")


## The key light _ground gives `sprite` in the room at `scene_path`: its
## texture scale, its offset in world px, and the sprite's key metadata.
func _key(a, scene_path: String, sprite: String) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return {}
	var room := (load(scene_path) as PackedScene).instantiate()
	tree.root.add_child(room)
	var lighting = room.get_node_or_null("AutoLights")
	var character := room.get_node_or_null(sprite) as Node2D
	a.is_true(lighting != null and character != null, "%s has its lights and %s" % [scene_path, sprite])
	if lighting == null or character == null:
		room.free()
		return {}
	if not lighting.is_node_ready():
		lighting._ready()
	var key := character.get_node_or_null("KeyLight") as PointLight2D
	a.is_true(key != null, "%s carries a key light" % sprite)
	var out := {}
	if key != null:
		out = {
			"scale": key.texture_scale,
			"world_offset": key.position * character.scale,
			"meta_scale": float(character.get_meta("key_scale", Lighting.KEY_LIGHT["scale"])),
			"meta_offset": Vector2(character.get_meta("key_offset", Vector2.ZERO)),
		}
	room.free()
	return out
