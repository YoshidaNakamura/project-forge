class_name HeroLod
extends RefCounted

## The hero layer - the cast, DV-4, the gallery's watchers, the signs - is
## drawn at two texels a world pixel (scale 0.5). At the follow zoom that is
## two screen pixels a texel, on the grid with the room. At the establishing
## zoom it was one screen pixel a texel: faces twice as fine as the room
## round them, off its 2x2 grid (round 2 sign-off, QA). The cast shares one
## material (hero_lod.gdshader); the room camera turns it coarse while the
## zoom is under COARSE_BELOW, and the people draw at the room's own density.
## (Signs keep their texels - see dress().)

const SHADER := preload("res://scripts/presentation/hero_lod.gdshader")
const HERO_SCALE := 0.5
const COARSE_BELOW := 1.5

static var _material: ShaderMaterial
## The coarse value the shader was last given: the camera asks every frame,
## but the layer only changes when the zoom crosses COARSE_BELOW.
static var _coarse := false


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


static func set_zoom(zoom: float) -> void:
	var coarse := zoom < COARSE_BELOW
	if coarse == _coarse:
		return
	_coarse = coarse
	material().set_shader_parameter("coarse", coarse)


## Give the cast under `root` - every AnimatedSprite2D at HERO_SCALE (the
## people, DV-4, the gallery's watchers) and the player's sprite - the
## shared material. Signs, icons and screens keep their fine texels: their
## lettering at the room's density is a smear, and a sign is there to be
## read.
static func dress(root: Node) -> void:
	if root == null:
		return
	for child in root.get_children():
		var item := child as Node2D
		var cast := item is AnimatedSprite2D or (item is Sprite2D and String(item.get_parent().name) == "Player")
		if cast and item.material == null and is_equal_approx(absf(item.scale.x), HERO_SCALE):
			item.material = material()
		dress(child)
