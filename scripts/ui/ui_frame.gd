class_name UiFrame
extends RefCounted

## Every panel's frame (studio review, UI-01): one 9-slice - a two-pixel
## bevel lit from the top left, corners notched two pixels - with a header
## tab on its top edge in what the panel means. "cost": the report, the final
## choice, a commit's question - pressing on in it spends something. "free":
## the log, the board, a line being read, the pause - time holds. "" for a
## plain notice. tools/build_ui_icons.py draws them.

const TEXTURES := {
	"": preload("res://assets/ui/panel_9.png"),
	"cost": preload("res://assets/ui/panel_9_cost.png"),
	"free": preload("res://assets/ui/panel_9_free.png"),
}
## The patches (build_ui_icons.PANEL_MARGIN).
const MARGIN := 12


static func apply(frame: NinePatchRect, kind: String = "") -> void:
	if frame == null:
		return
	frame.texture = TEXTURES.get(kind, TEXTURES[""])
	frame.patch_margin_left = MARGIN
	frame.patch_margin_top = MARGIN
	frame.patch_margin_right = MARGIN
	frame.patch_margin_bottom = MARGIN
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
