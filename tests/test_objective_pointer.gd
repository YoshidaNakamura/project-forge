extends RefCounted

## When the next step's fitting is off the screen, an arrow at the screen's
## edge points the way (buyer-eye review, 08/11/2026: shift one's seal C-17
## sat off-screen after the briefing with nothing pointing at it, and a
## stranger walked the bay for minutes looking for it). On screen the room's
## own warm light already marks it, so the arrow stays away; behind a panel or
## a line of dialogue it stays away too.

const Pointer := preload("res://scripts/ui/objective_pointer.gd")


func run(a) -> void:
	_test_place(a)
	_test_main_points_at_the_seal(a)


func _test_place(a) -> void:
	var view := Rect2(0, 0, 640, 360)
	a.is_true(not Pointer.place(view, Vector2(320, 180)).visible, "a target in the middle of the screen gets no arrow")
	a.is_true(not Pointer.place(view, Vector2(634, 180)).visible, "a target just inside the edge gets no arrow")
	a.is_true(not Pointer.place(view, Vector2.INF).visible, "no target, no arrow")

	var right: Dictionary = Pointer.place(view, Vector2(900, 180))
	a.is_true(right.visible, "a target off the right edge gets an arrow")
	a.is_true(absf(right.pos.x - (640.0 - Pointer.MARGIN_SIDE)) < 0.01,
		"the arrow stands MARGIN_SIDE in from the right edge (x %.2f)" % right.pos.x)
	a.is_true(absf(right.pos.y - 180.0) < 0.01, "level with a target straight to the right (y %.2f)" % right.pos.y)
	a.is_true(absf(right.angle) < 0.01, "and points right (angle %.3f)" % right.angle)

	var below: Dictionary = Pointer.place(view, Vector2(320, 700))
	a.is_true(below.visible and absf(below.pos.y - (360.0 - Pointer.MARGIN_BOTTOM)) < 0.01,
		"a target below gets an arrow above the key-hint band (y %.2f)" % below.pos.y)
	var above: Dictionary = Pointer.place(view, Vector2(600, -200))
	a.is_true(above.visible and above.pos.y >= Pointer.MARGIN_TOP - 0.01,
		"an arrow toward the top stays below the HUD's plates (y %.2f)" % above.pos.y)
	a.is_true(above.pos.x <= 640.0 - Pointer.MARGIN_SIDE + 0.01, "and on the screen (x %.2f)" % above.pos.x)
	a.is_true(absf(below.angle - PI / 2.0) < 0.01, "pointing down (angle %.3f)" % below.angle)

	var corner: Dictionary = Pointer.place(view, Vector2(-300, -400))
	a.is_true(corner.visible, "a target off the top-left corner gets an arrow")
	var inset := Rect2(Pointer.MARGIN_SIDE - 0.01, Pointer.MARGIN_TOP - 0.01,
		640.0 - Pointer.MARGIN_SIDE * 2.0 + 0.02, 360.0 - Pointer.MARGIN_TOP - Pointer.MARGIN_BOTTOM + 0.02)
	a.is_true(inset.has_point(corner.pos), "the corner arrow stays inside the margins (%s)" % corner.pos)
	var toward := (Vector2(-300, -400) - view.get_center()).angle()
	a.is_true(absf(angle_difference(corner.angle, toward)) < 0.01,
		"and points from the screen's centre at the target (%.3f vs %.3f)" % [corner.angle, toward])


## Main, booted into shift one past the title and the briefing: the arrow
## lives on the HUD and aims at the first duty's fitting, the seal.
func _test_main_points_at_the_seal(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.configure_for_test("user://test_objective_pointer")
	main.saves.clear_saves()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		main.dialogue.dismiss()
	main._refresh_duty_panel()
	var pointer = main.hud.get_node_or_null("ObjectivePointer") if main.hud != null else null
	a.is_true(pointer != null, "the HUD carries the objective arrow")
	if pointer != null:
		var seal: Vector2 = main._anchor_position("seal_c17")
		a.is_true(seal != Vector2.INF, "shift one's room has the seal's anchor")
		a.is_true(pointer.target_world.is_equal_approx(seal),
			"the arrow aims at seal C-17, the first duty's fitting (%s vs %s)" % [pointer.target_world, seal])
		main.dialogue.visible = true
		main._sync_hud_visibility()
		a.is_true(pointer.hold, "a line of dialogue holds the arrow back")
		main.dialogue.visible = false
		main._sync_hud_visibility()
		a.is_true(not pointer.hold, "and it comes back when the line is gone")
	main.saves.clear_saves()
	main.queue_free()
