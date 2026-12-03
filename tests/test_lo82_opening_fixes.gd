extends RefCounted

## Batch 82 (written by Claude, Game Lab, from the spec before Cursor's run;
## System HP 01/12 17:0x, step 2 of road A in KE-HOACH-SAU-Game-Lab.md).
## The opening TRIAL of batch 77, still behind its switch and still on its
## branch. The question it answers is a real player's: "what do I have to do
## now?" (30/11). The mark is two of three people reaching SEAL C-17 alone.
##
## What the measured review of the trial's captures found (SOAT-MO-DAU-LO77,
## 30/11) and this batch asks for:
## - the text box covered the player's own figure under "You are the
##   night-shift auditor.": the box keeps clear of the figure, of the HUD's
##   plates and of the first step's fitting;
## - line 3 carried 9 of 18 words in 4 of 12 seconds: no line is read faster
##   than 1.5 words a second, the whole scene still ends inside 20 seconds;
## - a skip before line 3 left nothing looking at the seal: a skip still
##   glances at the first step;
## - "ENTER skip" stayed at 12 px at 150%: it follows the text size.
## And the cases the first test file left out (B92/B130): the key E, the
## mouse, coming back mid-scene, 150%, a later shift, a real CONTINUE, a
## damaged save. The mouse through the viewport, real frames and the arrow's
## name plate are in tests/lo82_opening_probe.gd.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const ObjectivePointer := preload("res://scripts/ui/objective_pointer.gd")
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]
const SCREEN := Rect2(0, 0, 640, 360)
const WORDS_PER_SECOND := 1.5
const MAX_SECONDS := 20.0
const SKIP_SIZE := 12.0


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_e_skips(a)
	_test_the_mouse(a)
	_test_no_line_is_rushed(a)
	_test_one_long_step_shows_every_line(a)
	_test_a_skip_still_looks_at_the_first_step(a)
	_test_the_box_keeps_clear(a)
	_test_the_box_gives_way_to_the_player(a)
	_test_the_device_line_and_back_at_150(a)
	_test_the_arrow_keeps_its_name(a)
	_test_a_later_shift_has_none(a)
	_test_coming_back_mid_scene(a)
	_test_a_real_continue_has_none(a)
	_test_a_damaged_save_strands_nobody(a)
	_pin(-1)


func _pin(value: int) -> void:
	SettingsService.opening_forced = value


func _up(main) -> bool:
	return main.has_method("opening_up") and main.opening_up()


## C1: the key E is one of the skip keys.
func _test_e_skips(a) -> void:
	_pin(1)
	var main = _fresh(a, "e")
	if main == null:
		return
	a.is_true(_up(main), "E: the scene is up")
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	if _up(main):
		main.opening._unhandled_input(press)
	a.is_true(not _up(main), "E (interact) ends the scene")
	a.equals(String(main.hud.target_hint.text), String(main.opening_lines()[3]), "E: the first-step line stands after it")
	_cleanup(main)


func _mouse(button: int) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = Vector2(320, 150)
	e.global_position = e.position
	return e


## C2, C3: a left click skips, a right click does not.
func _test_the_mouse(a) -> void:
	_pin(1)
	var main = _fresh(a, "mouse")
	if main == null:
		return
	if _up(main):
		main.opening._unhandled_input(_mouse(MOUSE_BUTTON_RIGHT))
		a.is_true(_up(main), "A right click leaves the scene up")
		main.opening._unhandled_input(_mouse(MOUSE_BUTTON_LEFT))
		a.is_true(not _up(main), "A left click ends the scene")
	else:
		a.is_true(false, "mouse: the scene is up")
	_cleanup(main)


func _words(line: String) -> int:
	var n := 0
	for part in line.split(" ", false):
		if not String(part).strip_edges().is_empty():
			n += 1
	return n


## One long step (a frame that hung, a tab that slept) still shows every line
## once, in order, and ends the scene once. The scene alone, off the tree.
func _test_one_long_step_shows_every_line(a) -> void:
	var lines: Array[String] = ["One two.", "Three.", "A B C D E F G H I"]
	for long in [13.9, 60.0]:
		var scene = load("res://scripts/ui/opening_scene.gd").new()
		var got: Array = []
		var ends: Array = []
		scene.line_shown.connect(func(i: int) -> void: got.append(i))
		scene.finished.connect(func() -> void: ends.append(1))
		scene.present(lines)
		a.equals(float(scene.total_seconds()), 14.0, "long step: 2, 1 and 9 words stand 4 + 4 + 6 = 14 s")
		scene.step(float(long))
		a.equals(str(got), str([0, 1, 2]), "one step of %s s: every line shown once, in order (got %s)" % [str(long), str(got)])
		a.equals(ends.size(), 1 if float(long) >= 14.0 else 0, "one step of %s s: the scene ends %s" % [str(long), "once" if float(long) >= 14.0 else "not yet"])
		scene.step(5.0)
		scene.step(5.0)
		a.equals(str(got), str([0, 1, 2]), "after more steps: no line is shown twice (got %s)" % str(got))
		a.equals(ends.size(), 1, "after more steps: the scene has ended exactly once (got %d)" % ends.size())
		scene.free()


## Line 3 held 9 words for 4 seconds. No line is the newest for less time than
## its words need at 1.5 a second; the scene is still over inside 20 seconds.
func _test_no_line_is_rushed(a) -> void:
	_pin(1)
	var main = _fresh(a, "pace")
	if main == null:
		return
	if not _up(main):
		a.is_true(false, "pace: the scene is up")
		_cleanup(main)
		return
	var lines: Array = main.opening_lines()
	var shown_at := {0: 0.0}
	var scene = main.opening
	scene.line_shown.connect(func(i: int) -> void: shown_at[i] = -1.0)
	var clock := 0.0
	var ended := -1.0
	for _i in 400:
		scene.step(0.1)
		clock += 0.1
		for key in shown_at.keys():
			if float(shown_at[key]) < 0.0:
				shown_at[key] = clock
		if not _up(main):
			ended = clock
			break
	a.is_true(ended > 0.0, "pace: the scene ends by itself")
	a.is_true(ended <= MAX_SECONDS + 0.05, "pace: inside %d seconds (took %.1f)" % [int(MAX_SECONDS), ended])
	a.equals(shown_at.size(), 4, "pace: four lines were shown")
	if shown_at.size() == 4 and ended > 0.0:
		var bounds := [float(shown_at[0]), float(shown_at[1]), float(shown_at[2]), float(shown_at[3]), ended]
		for i in 4:
			var held: float = bounds[i + 1] - bounds[i]
			var need := float(_words(String(lines[i]))) / WORDS_PER_SECOND
			a.is_true(held + 0.15 >= need,
				"pace: line %d (%d words) is the newest for %.1f s, needs %.1f" % [i + 1, _words(String(lines[i])), held, need])
	_cleanup(main)


func _camera(main):
	var camera = main._room_camera()
	if camera == null or not camera.has_method("is_glancing"):
		return null
	return camera


## A skip before line 3 used to leave the camera where it was: nothing had
## looked at the seal. The glance belongs to the end of the scene, not to line 3.
func _test_a_skip_still_looks_at_the_first_step(a) -> void:
	_pin(1)
	var main = _fresh(a, "glance")
	if main == null:
		return
	var camera = _camera(main)
	a.is_true(camera != null, "glance: the room has its camera")
	if camera == null or not _up(main):
		_cleanup(main)
		return
	main.opening.step(1.0)
	a.is_true(not camera.is_glancing(), "glance: nothing glances while line 1 is up")
	main.skip_opening()
	a.is_true(not _up(main), "glance: skipped")
	a.is_true(camera.is_glancing(), "glance: a skip during line 1 glances at the first step")
	_cleanup(main)
	# Run to its end: one glance, and it has happened by the time the scene is over.
	_pin(1)
	var whole = _fresh(a, "glance_whole")
	if whole == null:
		return
	var cam2 = _camera(whole)
	var seen := false
	for _i in 400:
		if not _up(whole):
			break
		whole.opening.step(0.1)
		if cam2 != null and cam2.is_glancing():
			seen = true
	a.is_true(seen or (cam2 != null and cam2.is_glancing()), "glance: a scene left to run glances at the first step too")
	_cleanup(whole)


func _player_on_screen(main) -> Rect2:
	var sprite := main.player.get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return Rect2()
	return sprite.get_global_transform_with_canvas() * sprite.get_rect()


func _target_on_screen(main) -> Vector2:
	var pointer = main._objective_pointer
	if pointer == null or not is_instance_valid(pointer):
		return Vector2.INF
	var world: Vector2 = pointer.target_world
	if not world.is_finite():
		return Vector2.INF
	# The harness boots Main off the tree: no viewport, so the room is seen
	# whole, as in the establishing shot (world and screen are the same).
	var viewport: Viewport = main.get_viewport() if main.is_inside_tree() else null
	if viewport == null:
		return world
	return viewport.get_canvas_transform() * world


## The box, its lines and the skip keys at every text size (C9, C10): on the
## screen, clear of the player's figure, of the HUD's two top plates and of the
## fitting the first step names; every line whole on one row; ENTER skip at
## the player's text size and off the lines.
func _test_the_box_keeps_clear(a) -> void:
	for scale in SettingsService.TEXT_SCALES:
		_pin(1)
		var main = _fresh(a, "box_%d" % roundi(float(scale) * 100.0))
		if main == null:
			return
		var at := "text %d%%" % roundi(float(scale) * 100.0)
		main.settings.set_text_scale(float(scale))
		main._apply_text_scale()
		if not _up(main):
			a.is_true(false, "%s: the scene is up" % at)
			_cleanup(main)
			continue
		var scene = main.opening
		var has: bool = scene.has_method("box_rect") and scene.has_method("line_rects") \
				and scene.has_method("skip_rect") and scene.has_method("skip_font_size")
		a.is_true(has, "%s: the scene answers box_rect(), line_rects(), skip_rect(), skip_font_size()" % at)
		if not has:
			_cleanup(main)
			continue
		var lines: Array = main.opening_lines()
		var font: Font = scene.get_theme_default_font()
		var size := roundi(12.0 * float(scale))
		var clock := 0.0
		for shown in [1, 2, 3, 4]:
			# Step until `shown` lines are up (the pace is the scene's own).
			for _i in 200:
				if (scene.line_rects() as Array).size() >= shown or not _up(main):
					break
				scene.step(0.1)
				clock += 0.1
			if not _up(main):
				a.is_true(false, "%s: the scene is still up with %d line(s)" % [at, shown])
				break
			scene.step(0.0)
			var where := "%s, %d line(s)" % [at, shown]
			var box: Rect2 = scene.box_rect()
			var rects: Array = scene.line_rects()
			a.equals(rects.size(), shown, "%s: line_rects() answers the lines shown" % where)
			a.is_true(box.has_area() and SCREEN.encloses(box), "%s: the box %s is on the screen" % [where, box])
			var figure := _player_on_screen(main)
			a.is_true(figure.has_area(), "%s: the player's figure has a place %s" % [where, figure])
			a.is_true(not box.intersects(figure), "%s: the box %s keeps off the player's figure %s" % [where, box, figure])
			var canvas = main.hud.get_node_or_null("HudCanvas")
			if canvas != null:
				for plate in [canvas.status_plate_rect(), canvas.duty_plate_rect()]:
					if (plate as Rect2).has_area():
						a.is_true(not box.intersects(plate), "%s: the box %s keeps off the HUD plate %s" % [where, box, plate])
			var target := _target_on_screen(main)
			if target.is_finite() and SCREEN.has_point(target):
				a.is_true(not box.grow(4.0).has_point(target), "%s: the box %s does not cover the first step at %s" % [where, box, target])
			for i in rects.size():
				var r: Rect2 = rects[i]
				a.is_true(box.encloses(r), "%s: line %d %s inside the box %s" % [where, i + 1, r, box])
				var w := font.get_string_size(String(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
				a.is_true(r.size.x >= w, "%s: line %d is whole on one row (%.0f px in %.0f)" % [where, i + 1, w, r.size.x])
				a.is_true(r.size.y >= float(size), "%s: line %d has the height of its text (%s)" % [where, i + 1, r])
				for j in range(i + 1, rects.size()):
					a.is_true(not r.intersects(rects[j]), "%s: lines %d and %d do not overlap" % [where, i + 1, j + 1])
			var skip: Rect2 = scene.skip_rect()
			a.equals(int(scene.skip_font_size()), roundi(SKIP_SIZE * float(scale)), "%s: ENTER skip is at the text size" % where)
			a.is_true(skip.has_area() and box.encloses(skip), "%s: ENTER skip %s inside the box %s" % [where, skip, box])
			a.is_true(skip.size.y >= SKIP_SIZE * float(scale), "%s: ENTER skip has the height of its text (%s)" % [where, skip])
			for i in rects.size():
				a.is_true(not skip.intersects(rects[i]), "%s: ENTER skip %s is off line %d %s" % [where, skip, i + 1, rects[i]])
		_cleanup(main)


## The box keeps off the figure wherever the figure is, not only where shift
## one happens to start: the player is stood under the box and at three other
## spots, and each time the box is somewhere else, still on the screen and off
## the HUD's top plates.
func _test_the_box_gives_way_to_the_player(a) -> void:
	for scale in [1.0, 1.5]:
		_pin(1)
		var main = _fresh(a, "gives_way_%d" % roundi(float(scale) * 100.0))
		if main == null:
			return
		var at := "text %d%%" % roundi(float(scale) * 100.0)
		main.settings.set_text_scale(float(scale))
		main._apply_text_scale()
		if not _up(main) or not main.opening.has_method("box_rect"):
			a.is_true(false, "%s: the scene is up and answers box_rect()" % at)
			_cleanup(main)
			continue
		var scene = main.opening
		# Batch 85: four lines; the fourth arrives 13.3 s in and the scene ends at 19.3.
		scene.step(14.0)
		scene.step(0.0)
		a.equals((scene.line_rects() as Array).size(), 4, "%s: all four lines are up" % at)
		var first: Rect2 = scene.box_rect()
		var spots: Array = [first.get_center() + Vector2(0, 12), Vector2(320, 330), Vector2(560, 320), Vector2(120, 330), Vector2(320, 200)]
		for spot in spots:
			main.player.global_position = spot
			scene.step(0.0)
			var box: Rect2 = scene.box_rect()
			var figure := _player_on_screen(main)
			var where := "%s, player at %s" % [at, spot]
			a.is_true(box.has_area() and SCREEN.encloses(box), "%s: the box %s is on the screen" % [where, box])
			a.is_true(figure.has_area() and not box.intersects(figure), "%s: the box %s keeps off the figure %s" % [where, box, figure])
			var canvas = main.hud.get_node_or_null("HudCanvas")
			if canvas != null:
				for plate in [canvas.status_plate_rect(), canvas.duty_plate_rect()]:
					if (plate as Rect2).has_area():
						a.is_true(not box.intersects(plate), "%s: the box %s keeps off the HUD plate %s" % [where, box, plate])
			for r in scene.line_rects():
				a.is_true(box.encloses(r), "%s: line %s inside the box %s" % [where, r, box])
		_cleanup(main)


## C11, at 150%: near a device its own line takes the goal line's place, and
## the goal line is back when the player walks away. Both stand above the key
## strip, on the screen.
func _test_the_device_line_and_back_at_150(a) -> void:
	_pin(1)
	var main = _fresh(a, "device150")
	if main == null:
		return
	main.settings.set_text_scale(1.5)
	main._apply_text_scale()
	main.skip_opening()
	main.hud.show_controls(25.0)
	main._refresh_target_prompt()
	var goal := String(main.opening_lines()[3])
	a.equals(String(main.hud.target_hint.text), goal, "150%: the goal line stands")
	var canvas = main.hud.get_node_or_null("HudCanvas")
	main._on_player_focus_changed("seal_c17")
	var near := String(main.hud.target_hint.text)
	a.is_true(not near.is_empty() and near != goal, "150%%: at the seal its own line shows ('%s')" % near)
	if canvas != null:
		var chip: Rect2 = canvas.prompt_chip_rect()
		var strip: Rect2 = canvas.controls_strip_rect()
		a.is_true(chip.has_area() and SCREEN.encloses(chip), "150%%: the device line %s is on the screen" % chip)
		a.is_true(not chip.intersects(strip), "150%%: the device line %s is off the key strip %s" % [chip, strip])
	main._on_player_focus_changed("")
	a.equals(String(main.hud.target_hint.text), goal, "150%: walking away brings the goal line back")
	if canvas != null:
		var chip2: Rect2 = canvas.prompt_chip_rect()
		var strip2: Rect2 = canvas.controls_strip_rect()
		a.is_true(chip2.has_area() and SCREEN.encloses(chip2), "150%%: the goal line %s is on the screen" % chip2)
		a.is_true(not chip2.intersects(strip2), "150%%: the goal line %s is off the key strip %s" % [chip2, strip2])
	_cleanup(main)


## C12: shift two of a first run (not a finished one) has no scene and no line.
func _test_a_later_shift_has_none(a) -> void:
	_pin(1)
	var main = _fresh(a, "later")
	if main == null:
		return
	main.skip_opening()
	var moved: bool = main.advance_to_next_chapter()
	a.is_true(moved, "later: shift two loads")
	if moved:
		a.is_true(not _up(main), "later: no opening scene in shift two")
		_read_every_line(main)
		a.is_true(not _up(main), "later: ...nor after its briefing")
		main._refresh_target_prompt()
		a.equals(String(main.hud.target_hint.text), "", "later: no standing goal line in shift two")
	_cleanup(main)


## On the captures of 30/11 the arrow at 150% stood with no name beside it.
## Wherever the camera is on its way from the whole room to the player (the
## establishing shot easing in), an arrow that is drawn carries the fitting's
## name, at every text size, clear of what the HUD covers.
func _test_the_arrow_keeps_its_name(a) -> void:
	for scale in SettingsService.TEXT_SCALES:
		_pin(1)
		var main = _fresh(a, "arrow_%d" % roundi(float(scale) * 100.0))
		if main == null:
			return
		var at := "text %d%%" % roundi(float(scale) * 100.0)
		main.settings.set_text_scale(float(scale))
		main._apply_text_scale()
		main.skip_opening()
		main.hud.show_controls(25.0)
		main._refresh_target_prompt()
		var pointer = main._objective_pointer
		var camera = main._room_camera()
		if pointer == null or camera == null or not (pointer.target_world as Vector2).is_finite():
			a.is_true(false, "%s: the arrow has a target and the room a camera" % at)
			_cleanup(main)
			continue
		a.equals(String(pointer.label), String(main._anchor_name("seal_c17")), "%s: the arrow is given the seal's name" % at)
		var occupied: Array = main.hud.occupied_rects()
		var size: Vector2 = pointer.label_size()
		var room_centre := Vector2(320, 180)
		var stand: Vector2 = main.player.global_position
		var seal: Vector2 = pointer.target_world
		var drawn := 0
		var bare: Array = []
		for step in 41:
			var e := float(step) / 40.0
			var zoom := lerpf(1.0, float(camera.follow_zoom), e)
			var centre := room_centre.lerp(stand, e)
			var on_screen := (seal - centre) * zoom + room_centre
			var arrow: Dictionary = ObjectivePointer.place(SCREEN, on_screen, occupied)
			if not bool(arrow.get("visible", false)):
				continue
			drawn += 1
			var plate: Rect2 = ObjectivePointer.label_box(arrow, size, SCREEN, occupied)
			if not plate.has_area():
				bare.append("e=%.3f arrow at %s" % [e, arrow.get("pos")])
				continue
			var where := "%s, e=%.3f, arrow at %s" % [at, e, arrow.get("pos")]
			a.is_true(SCREEN.grow(-ObjectivePointer.MARGIN).encloses(plate), "%s: the name plate %s is inside the safe area" % [where, plate])
			var arrow_rect: Rect2 = ObjectivePointer.arrow_box(arrow.get("pos"), float(arrow.get("angle", 0.0)))
			a.is_true(not plate.intersects(arrow_rect), "%s: the name plate %s is off the arrow %s" % [where, plate, arrow_rect])
			for taken in occupied:
				a.is_true(not plate.intersects(taken as Rect2), "%s: the name plate %s is off the HUD's %s" % [where, plate, taken])
			var gap: float = maxf(maxf(arrow_rect.position.x - plate.end.x, plate.position.x - arrow_rect.end.x), maxf(arrow_rect.position.y - plate.end.y, plate.position.y - arrow_rect.end.y))
			a.is_true(gap <= 24.0, "%s: the name plate %s is within 24 px of the arrow %s (gap %.1f)" % [where, plate, arrow_rect, gap])
		a.is_true(drawn > 0, "%s: the arrow is drawn somewhere on the camera's way in" % at)
		a.is_true(bare.is_empty(), "%s: every drawn arrow has its name plate (%d of %d bare: %s)" % [at, bare.size(), drawn, str(bare.slice(0, 3))])
		_cleanup(main)


func _labels(main) -> Array:
	var labels: Array = []
	for entry in main.title_screen.entries:
		labels.append(String((entry as Dictionary).get("label", "")))
	return labels


## C5-C8: the game is closed while line 1, 2 or 3 is up and opened again. No
## COMMIT was made, so there is nothing to continue: the title offers BEGIN
## SHIFT ONE and the scene plays again from its first line.
func _test_coming_back_mid_scene(a) -> void:
	for seconds in [1.0, 5.0, 9.0]:
		_pin(1)
		var root := "user://saves_test_lo82_back_%d_%d" % [int(seconds), Time.get_ticks_usec()]
		var first = _boot_at(a, root, true)
		if first == null:
			return
		first._dismiss_title()
		var at := "back at %d s" % int(seconds)
		a.is_true(_up(first), "%s: the scene is up the first time" % at)
		if _up(first):
			first.opening.step(seconds)
		a.is_true(_up(first), "%s: still up when the game is closed" % at)
		_drop(first)
		_pin(1)
		var second = _boot_at(a, root, false)
		if second == null:
			return
		var labels := _labels(second)
		a.is_true(labels.has("BEGIN SHIFT ONE") and not labels.has("CONTINUE") and not labels.has("NEW GAME"),
			"%s: the title offers BEGIN SHIFT ONE, nothing to continue or erase (%s)" % [at, labels])
		second._dismiss_title()
		a.is_true(_up(second), "%s: the scene plays again" % at)
		if _up(second) and second.opening.has_method("line_rects"):
			second.opening.step(0.0)
			a.equals((second.opening.line_rects() as Array).size(), 1, "%s: from its first line" % at)
		a.is_true(not second.dialogue.visible, "%s: no briefing under it" % at)
		_cleanup(second)


## C13: after the first COMMIT the game is closed and continued: no scene, no
## goal line.
func _test_a_real_continue_has_none(a) -> void:
	_pin(1)
	var root := "user://saves_test_lo82_continue_%d" % Time.get_ticks_usec()
	var first = _boot_at(a, root, true)
	if first == null:
		return
	first._dismiss_title()
	first.skip_opening()
	_commit_first_action(first)
	_read_every_line(first)
	a.is_true(first.chapter.action_count > 0, "continue: one COMMIT was made")
	_drop(first)
	_pin(1)
	var second = _boot_at(a, root, false)
	if second == null:
		return
	a.is_true(second._had_save_at_boot, "continue: the title has a record to continue")
	second._dismiss_title()
	a.is_true(not _up(second), "continue: no opening scene")
	_read_every_line(second)
	second._refresh_target_prompt()
	a.is_true(String(second.hud.target_hint.text) != String(second.opening_lines()[3]) or String(second.opening_lines()[3]).is_empty(),
		"continue: no standing goal line ('%s')" % String(second.hud.target_hint.text))
	_cleanup(second)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


## Whatever is up, a player who presses the skip keys and reads the lines gets
## to walk: no modal stays up, and the scene and the briefing are never both up.
func _ends_free(a, main, what: String) -> void:
	a.is_true(not (_up(main) and main.dialogue.visible), "%s: the scene and the briefing are not both up" % what)
	for _i in 12:
		if _up(main):
			main.skip_opening()
		_read_every_line(main)
		if not main._is_modal_ui_open():
			break
	main._sync_player_controls()
	a.is_true(not main._is_modal_ui_open(), "%s: nothing modal is left up" % what)
	if main.player != null and "controls_enabled" in main.player:
		a.is_true(main.player.controls_enabled, "%s: the player can walk" % what)


## C14: a damaged save in shift one with the switch on. Three damages: the
## progress file cut off, the checkpoint unreadable with nothing behind it, and
## both. The title offers a way in, and nobody is left under a modal.
func _test_a_damaged_save_strands_nobody(a) -> void:
	for damage in ["progress", "checkpoint", "both"]:
		_pin(1)
		var root := "user://saves_test_lo82_damage_%s_%d" % [damage, Time.get_ticks_usec()]
		var first = _boot_at(a, root, true)
		if first == null:
			return
		first._dismiss_title()
		a.is_true(not String(first.saves.peek_chapter_id().get("chapter_id", "")).is_empty(),
			"damage %s: the first visit wrote a checkpoint" % damage)
		_drop(first)
		if damage in ["progress", "both"]:
			_write(root + "_progress.json", "{\"shift_one_co")
		if damage in ["checkpoint", "both"]:
			_write(root + "/checkpoint.json", "{not valid json")
		_pin(1)
		var second = _boot_at(a, root, false)
		if second == null:
			return
		var labels := _labels(second)
		a.is_true(labels.has("BEGIN SHIFT ONE") or labels.has("CONTINUE") or labels.has("NEW GAME"),
			"damage %s: the title offers a way in (%s)" % [damage, labels])
		second._dismiss_title()
		var notice: bool = second.recovery_notice != null and second.recovery_notice.visible
		if notice:
			a.is_true(not _up(second), "damage %s: under a damaged-record notice the scene does not play" % damage)
			a.is_true(second.dialogue.visible, "damage %s: ...the briefing does, as today" % damage)
		else:
			a.is_true(_up(second), "damage %s: with no notice up the scene plays for a player with no COMMIT" % damage)
		_ends_free(a, second, "damage %s" % damage)
		_cleanup(second)


## A fresh run with the title dismissed: where the opening or the briefing is up.
func _fresh(a, tag: String):
	var main = _boot_at(a, "user://saves_test_lo82_%s_%d" % [tag, Time.get_ticks_usec()], true)
	if main == null:
		return null
	main._dismiss_title()
	return main


func _boot_at(a, save_root: String, clear: bool):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	if clear and main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _read_every_line(main) -> void:
	for _i in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _commit_first_action(main) -> void:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if not bool(action.get("advances_time", false)):
			continue
		if not main.interaction.conditions_met(action, main.chapter.flags):
			continue
		main.commit_interaction(InteractionResult.from_content(action))
		return


## Close the game without erasing anything: what a closed tab leaves behind.
func _drop(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


func _cleanup(main) -> void:
	_pin(-1)
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	_drop(main)
