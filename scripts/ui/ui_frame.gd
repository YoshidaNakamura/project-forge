class_name UiFrame
extends RefCounted

## Every panel's frame (studio review, UI-01; round 2, R2-08): one 9-slice -
## an outline that holds against a dark room, corners notched two texels, a
## lit inner line on the top and left, an opaque fill. Whether pressing on
## spends the shift is said by the panel's keys (COST or FREE), not its
## frame. tools/build_ui_icons.py draws it.

const TEXTURE := preload("res://assets/ui/panel_9.png")
## The patches (build_ui_icons.PANEL_MARGIN).
const MARGIN := 12


static func apply(frame: NinePatchRect) -> void:
	if frame == null:
		return
	frame.texture = TEXTURE
	frame.patch_margin_left = MARGIN
	frame.patch_margin_top = MARGIN
	frame.patch_margin_right = MARGIN
	frame.patch_margin_bottom = MARGIN
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
