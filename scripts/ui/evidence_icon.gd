class_name EvidenceIcon
extends RefCounted

## The case file's icon language, shared by the case board and the evidence
## card: what kind of thing an entry is - a person, a place, a moment - and
## for evidence, where it came from. tools/build_ui_icons.py draws the sheet,
## white, so each surface tints the icons with its own ink.

const SHEET := preload("res://assets/ui/evidence_icons.png")
const ORDER := ["person", "place", "time", "object", "terminal", "dialogue", "image"]
const SIZE := 10.0


## A board node's type, or for evidence the kind of its source.
static func kind_for(node_type: String, source_kind: String) -> String:
	match node_type:
		"Person":
			return "person"
		"Place":
			return "place"
		"Time":
			return "time"
	match source_kind:
		"terminal":
			return "terminal"
		"image":
			return "image"
		"dialogue", "person":
			return "dialogue"
	return "object"


static func region(kind: String) -> Rect2:
	return Rect2(float(maxi(0, ORDER.find(kind))) * SIZE, 0.0, SIZE, SIZE)


static func texture(kind: String) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = SHEET
	atlas.region = region(kind)
	return atlas
