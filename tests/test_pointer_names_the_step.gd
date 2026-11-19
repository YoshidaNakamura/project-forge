extends RefCounted

## On a first walk the edge arrow carries the name of the first step's fitting
## (first-minute look at build 84, 18/11: the arrow was the only thing that
## said where to go, and it said it without words for 26 seconds).
##
## The brief: Objective_box(arrow, size, view, occupied) places
## a plate of the given size beside a placed arrow: wholly on the screen
## inside the pointer's margin, clear of the arrow's box by LABEL_GAP, clear
## of every HUD rect by the pointer's CLEARANCE, no further than 24 px from
## the arrow, on whole pixels - or no plate at all. Main gives the pointer the
## fitting's own name only on a first walk that has spent nothing (first
## shift, no COMMIT, no finished run), and the HUD's text size.

const Pointer := preload("res://scripts/ui/objective_pointer.gd")
const Hint := preload("res://tests/test_first_step_hint.gd")
const VIEW := Rect2(0, 0, 640, 360)
const MARGIN := 4.0
const GAP := 3.0
const CLEARANCE := 4.0
const NEAR := 24.0
const TARGETS := [
	Vector2(320, -200), Vector2(900, 180), Vector2(-300, 180), Vector2(320, 700),
	Vector2(-300, -400), Vector2(900, 600), Vector2(900, -100), Vector2(-200, 500),
	Vector2(120, -60), Vector2(560, -60),
]
const SIZES := [Vector2(70, 18), Vector2(120, 18), Vector2(180, 27)]
## Roughly the HUD's plates: status top left, duties top right, the bottom band.
const HUD := [Rect2(8, 8, 150, 40), Rect2(440, 8, 192, 60), Rect2(170, 300, 300, 28)]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var names: Array = []
	for method in (Pointer as Script).get_script_method_list():
		names.append(String(method.get("name", "")))
	var has := names.has("label_box") and names.has("label_size") and names.has("label_rect")
	a.is_true(has, "The pointer has label_box, label_size and label_rect")
	if not has:
		return
	_test_the_plate_keeps_the_rules(a)
	_test_no_arrow_no_plate(a)
	_test_the_plate_is_as_big_as_its_words(a)
	_test_main_names_the_first_step_on_a_first_walk(a)
	_test_no_name_after_a_finished_run_or_in_shift_two(a)


func _test_the_plate_keeps_the_rules(a) -> void:
	var bare_small := 0
	var placed := 0
	for occupied in [[], HUD]:
		for target in TARGETS:
			var arrow: Dictionary = Pointer.place(VIEW, target, occupied)
			if not arrow.visible:
				continue
			var arrow_box: Rect2 = Pointer.arrow_box(arrow.pos, arrow.angle)
			for size in SIZES:
				var box: Rect2 = _box(arrow, size, VIEW, occupied)
				var tag := "target %s size %s hud %d" % [target, size, (occupied as Array).size()]
				if not box.has_area():
					continue
				placed += 1
				if (occupied as Array).is_empty() and size == SIZES[0]:
					bare_small += 1
				a.is_true(box.size.is_equal_approx(size), "The plate has the size asked (%s): %s" % [tag, box])
				a.is_true(box.position.is_equal_approx(box.position.round()), "...on whole pixels (%s): %s" % [tag, box.position])
				a.is_true(VIEW.grow(-MARGIN).encloses(box), "...wholly on the screen inside the margin (%s): %s" % [tag, box])
				a.is_true(not box.intersects(arrow_box.grow(GAP)), "...clear of the arrow by the gap (%s): %s vs %s" % [tag, box, arrow_box])
				for rect in occupied:
					a.is_true(not box.intersects((rect as Rect2).grow(CLEARANCE)), "...clear of the HUD (%s): %s vs %s" % [tag, box, rect])
				a.is_true(_distance(box, arrow_box) <= NEAR + 0.01, "...and beside the arrow, %.1f px away (%s)" % [_distance(box, arrow_box), tag])
	# On a bare screen a short name always finds room, wherever the arrow is.
	var bare_arrows := 0
	for target in TARGETS:
		if Pointer.place(VIEW, target, []).visible:
			bare_arrows += 1
	a.is_true(bare_arrows >= 8, "The sweep has arrows on every side (%d)" % bare_arrows)
	a.equals(bare_small, bare_arrows, "On a bare screen a 70 px name is placed for every arrow")
	a.is_true(placed >= bare_arrows * 2, "Plates are placed with the HUD up too (%d)" % placed)


func _test_no_arrow_no_plate(a) -> void:
	var hidden := {"visible": false, "pos": Vector2(320, 180), "angle": 0.0}
	a.is_true(not _box(hidden, SIZES[0], VIEW, []).has_area(), "No arrow, no plate")
	var arrow: Dictionary = Pointer.place(VIEW, Vector2(320, -200), [])
	a.is_true(not _box(arrow, Vector2.ZERO, VIEW, []).has_area(), "No words, no plate")
	a.is_true(not _box(arrow, Vector2(640, 360), VIEW, []).has_area(), "A plate that cannot fit is not drawn")
	# A screen covered by the HUD around the arrow: no room, no plate - never an overlap.
	var walls := [Rect2(0, 0, 640, 360)]
	var boxed: Rect2 = _box(arrow, SIZES[0], VIEW, walls)
	a.is_true(not boxed.has_area(), "With the HUD over everything there is no plate")


func _test_the_plate_is_as_big_as_its_words(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var pointer = Pointer.new()
	tree.root.add_child(pointer)
	a.equals(pointer.label_size(), Vector2.ZERO, "No label, no size")
	a.is_true(not pointer.label_rect().has_area(), "...and no plate")
	pointer.label = "SEAL C-17"
	var small: Vector2 = pointer.label_size()
	a.is_true(small.x >= 40.0 and small.x <= 140.0 and small.y >= 14.0 and small.y <= 26.0,
		"SEAL C-17 at 100%% makes a plate of a line's size (%s)" % small)
	a.is_true(small.is_equal_approx(small.ceil()), "...in whole pixels")
	pointer.label = "SEAL C-17 AND ITS DECK"
	a.is_true(pointer.label_size().x > small.x, "Longer words, a wider plate")
	pointer.label = "SEAL C-17"
	pointer.text_scale = 1.5
	var large: Vector2 = pointer.label_size()
	a.is_true(large.x > small.x and large.y > small.y, "At 150%% text the plate is larger (%s vs %s)" % [large, small])
	tree.root.remove_child(pointer)
	pointer.free()


func _test_main_names_the_first_step_on_a_first_walk(a) -> void:
	var h = Hint.new()
	var main = h._shift_one(a, "names")
	if main == null:
		return
	main._refresh_duty_panel()
	var pointer = main.hud.get_node_or_null("ObjectivePointer")
	a.is_true(pointer != null, "The HUD carries the arrow")
	if pointer == null:
		h._cleanup(main)
		return
	var seal := String(main._anchor_name("seal_c17"))
	a.is_true(not seal.is_empty(), "The seal has a name")
	a.equals(String(pointer.label), seal, "First walk: the arrow carries the first step's name")
	a.is_true(absf(float(pointer.text_scale) - float(main.settings.text_scale())) < 0.001, "...at the HUD's text size")
	main.settings.set_text_scale(1.5)
	main._apply_text_scale()
	a.is_true(absf(float(pointer.text_scale) - 1.5) < 0.001, "The text size row reaches the arrow's name")
	main.settings.set_text_scale(1.0)
	main._apply_text_scale()
	# The first COMMIT ends it, whatever the arrow points at next.
	h._commit_first_action(main)
	h._read_every_line(main)
	main._refresh_duty_panel()
	a.equals(String(pointer.label), "", "After the first COMMIT the arrow carries no name")
	h._cleanup(main)


func _test_no_name_after_a_finished_run_or_in_shift_two(a) -> void:
	var h = Hint.new()
	var main = h._shift_one(a, "finished")
	if main == null:
		return
	main.progress.record_ending("accept_command", [])
	main._refresh_duty_panel()
	var pointer = main.hud.get_node_or_null("ObjectivePointer")
	a.equals(String(pointer.label) if pointer != null else "?", "", "A player who has finished a run gets the arrow without a name")
	h._cleanup(main)

	main = h._shift_one(a, "two")
	if main == null:
		return
	main._refresh_duty_panel()
	pointer = main.hud.get_node_or_null("ObjectivePointer")
	a.is_true(pointer != null and not String(pointer.label).is_empty(), "Shift one, fresh: the name is there")
	# Only the first shift of the list: a chapter the list does not hold (a
	# tool that boots shift three on its own, gates of 19/11) gets no name.
	var own_path := String(main.chapter_path)
	main.chapter_path = "res://content/not_in_the_list.json"
	main._refresh_duty_panel()
	a.equals(String(pointer.label) if pointer != null else "?", "", "A chapter that is not in the list gets the arrow without a name")
	main.chapter_path = own_path
	main._refresh_duty_panel()
	a.is_true(pointer != null and not String(pointer.label).is_empty(), "...and shift one has it back")
	a.is_true(main.advance_to_next_chapter(), "Shift two opens")
	h._read_every_line(main)
	main._refresh_duty_panel()
	a.equals(String(pointer.label) if pointer != null else "?", "", "In shift two the arrow carries no name")
	a.is_true(pointer != null and (pointer.target_world as Vector2).is_finite(), "...and still points at shift two's first step")
	h._cleanup(main)


## The gap between two rects' nearest edges; 0 when they touch or overlap.
func _distance(one: Rect2, other: Rect2) -> float:
	var dx := maxf(0.0, maxf(one.position.x - other.end.x, other.position.x - one.end.x))
	var dy := maxf(0.0, maxf(one.position.y - other.end.y, other.position.y - one.end.y))
	return Vector2(dx, dy).length()


## label_box through an instance: a static call on the class would not parse
## before the function exists, and the runner would hang on the parse error.
func _box(arrow: Dictionary, size: Vector2, view: Rect2, occupied: Array) -> Rect2:
	var pointer = Pointer.new()
	var box: Rect2 = pointer.call("label_box", arrow, size, view, occupied)
	pointer.free()
	return box
