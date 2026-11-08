extends RefCounted

## When the next step's fitting is off the screen, or under the HUD, an arrow
## points the way (buyer-eye review, 08/11/2026: shift one's seal C-17 sat
## off-screen after the briefing with nothing pointing at it). On screen and
## in the clear the room's own warm light already marks it, so the arrow stays
## away; behind a panel or a line of dialogue it stays away too.
##
## Build 65 review (71-SOAT-BUILD65, 08/11): the first cut hid the arrow at
## shift two's start (the DOSING STATION 8 px above the screen, behind the
## ACTIONS plate) and laid it over the key band and the duty plate - because
## its margins were fixed numbers, and this test checked those same numbers.
## The checks below are the reviewer's own repro cases, against the HUD's real
## plates (HudCanvas's rects) at the text sizes players can choose.

const Pointer := preload("res://scripts/ui/objective_pointer.gd")
const VIEW := Rect2(0, 0, 640, 360)
## The gap a player can see between the arrow and a plate, px: the spec's own
## number, not the code's (round-2 review: CLEARANCE 0 still passed).
const MIN_GAP := 3.0


func run(a) -> void:
	_test_place_basics(a)
	var main = _boot_main(a)
	if main == null:
		return
	_test_reviewer_repros(a, main)
	_test_sweep_clear_of_the_hud(a, main)
	_test_evidence_card_counts(a, main)
	_test_faded_caption_is_not_hud(a, main)
	_test_main_points_at_the_seal(a, main)
	main.saves.clear_saves()
	main.queue_free()


func _test_place_basics(a) -> void:
	a.is_true(not Pointer.place(VIEW, Vector2(320, 180)).visible, "a target in the clear middle of the screen gets no arrow")
	a.is_true(not Pointer.place(VIEW, Vector2(620, 180)).visible, "a target on screen near the edge gets no arrow")
	a.is_true(not Pointer.place(VIEW, Vector2.INF).visible, "no target, no arrow")
	var right: Dictionary = Pointer.place(VIEW, Vector2(900, 180))
	a.is_true(right.visible and absf(right.angle) < 0.01, "a target off the right edge gets an arrow pointing right")
	a.is_true(VIEW.encloses(Pointer.arrow_box(right.pos, right.angle)), "the arrow is drawn wholly on the screen")
	# Reviewer: SLACK let a target just past the edge count as seen.
	a.is_true(Pointer.place(VIEW, Vector2(649, 180)).visible, "a target just past the right edge gets an arrow")
	a.is_true(Pointer.place(VIEW, Vector2(320, 369)).visible, "a target just past the bottom edge gets an arrow")
	var corner: Dictionary = Pointer.place(VIEW, Vector2(-300, -400))
	var toward := (Vector2(-300, -400) - VIEW.get_center()).angle()
	a.is_true(corner.visible and absf(angle_difference(corner.angle, toward)) < 0.01,
		"the arrow points from the screen's centre at the target (%.3f vs %.3f)" % [corner.angle, toward])


## The HUD as a player can have it: shift one booted, four duty rows (the
## recover-audit step shown), the controls strip up, the largest text size.
func _hud_at(main, scale: float) -> Array:
	main.settings.set_text_scale(scale)
	main._apply_text_scale()
	var duties: Array = main.content.get("duties", []).duplicate()
	while duties.size() < 4:
		duties.append({"id": "extra_%d" % duties.size(), "label": "Recover the shift audit", "complete_flag": "never"})
	main.hud.show_duties(duties, {}, false)
	main.hud.show_controls(20.0)
	# A prompt up at the bottom too (round-2 review: the chip was never on).
	main.hud.set_lower_band_hidden(false)
	main.hud.target_hint.text = "E · SEAL C-17 · COMMIT — TIME ADVANCES"
	return main.hud.occupied_rects()


func _clear(box: Rect2, occupied: Array) -> bool:
	for rect in occupied:
		if (rect as Rect2).grow(MIN_GAP).intersects(box):
			return false
	return true


func _test_reviewer_repros(a, main) -> void:
	for scale in [1.0, 1.25, 1.5]:
		var occupied := _hud_at(main, scale)
		a.is_true(occupied.size() >= 4, "the HUD reports its plates, the duty list, the strip and the chip at %.2f (%d rects)" % [scale, occupied.size()])
		var chip: Rect2 = main.hud.get_node("HudCanvas").prompt_chip_rect()
		a.is_true(chip.has_area() and occupied.has(chip), "the prompt chip is among them (%s)" % chip)
		# Shift two's start: the DOSING STATION's anchor lands at (144, -8).
		var dosing: Dictionary = Pointer.place(VIEW, Vector2(144, -8), occupied)
		a.is_true(dosing.visible, "shift two's first fitting, 8 px above the screen, gets an arrow (text %.2f)" % scale)
		a.is_true(dosing.visible and _clear(Pointer.arrow_box(dosing.pos, dosing.angle), occupied),
			"and the arrow keeps off the HUD (text %.2f)" % scale)
		# Just above the screen behind the ACTIONS plate, and under the duty plate.
		for target in [Vector2(100, -7), Vector2(600, 20)]:
			var hidden_under: Dictionary = Pointer.place(VIEW, target, occupied)
			a.is_true(hidden_under.visible, "a fitting behind the HUD at %s gets an arrow (text %.2f)" % [target, scale])
			a.is_true(hidden_under.visible and _clear(Pointer.arrow_box(hidden_under.pos, hidden_under.angle), occupied),
				"that arrow keeps off the HUD (text %.2f)" % scale)
		# Reviewer: straight down put the tip at y 330, on the key band.
		var below: Dictionary = Pointer.place(VIEW, Vector2(320, 900), occupied)
		a.is_true(below.visible and _clear(Pointer.arrow_box(below.pos, below.angle), occupied),
			"an arrow toward the bottom keeps off the controls strip and the prompt chip (text %.2f, box %s)" % [
				scale, Pointer.arrow_box(below.pos, below.angle) if below.visible else Rect2()])
		# Reviewer: up and right touched the duty plate (4 rows; text 1.5 over its words).
		var upright: Dictionary = Pointer.place(VIEW, Vector2(624, -24), occupied)
		a.is_true(upright.visible and _clear(Pointer.arrow_box(upright.pos, upright.angle), occupied),
			"an arrow toward the top right keeps off the duty plate (text %.2f)" % scale)
	main.settings.set_text_scale(1.0)
	main._apply_text_scale()


## Every direction, every 10 degrees, at the largest text: on the screen,
## pointing at the target, clear of every plate.
func _test_sweep_clear_of_the_hud(a, main) -> void:
	var occupied := _hud_at(main, 1.5)
	var bad: Array[String] = []
	for degrees in range(0, 360, 10):
		var target := VIEW.get_center() + Vector2.from_angle(deg_to_rad(degrees)) * 900.0
		var place: Dictionary = Pointer.place(VIEW, target, occupied)
		if not place.visible:
			bad.append("%d: no arrow" % degrees)
			continue
		var box := Pointer.arrow_box(place.pos, place.angle)
		if not VIEW.encloses(box):
			bad.append("%d: off the screen %s" % [degrees, box])
		elif not _clear(box, occupied):
			bad.append("%d: over the HUD %s" % [degrees, box])
		elif absf(angle_difference(place.angle, deg_to_rad(degrees))) > 0.01:
			bad.append("%d: points elsewhere" % degrees)
	a.is_true(bad.is_empty(), "every direction gets an arrow on the screen, clear of the HUD at text 1.5: %s" % ", ".join(bad))
	main.settings.set_text_scale(1.0)
	main._apply_text_scale()


## Reviewer: the NEW EVIDENCE card slid over the arrow for 3.6 s. Headless,
## the HUD is not inside the tree yet, so show_evidence() builds no card;
## a stand-in the card's size takes its place at its resting spot (under the
## duty plate, 8 px off the right edge: hud.gd show_evidence).
func _test_evidence_card_counts(a, main) -> void:
	var card := Control.new()
	# The real card's size at text 1.0 (round-2 review measured 220 x 70).
	card.size = Vector2(220, 70)
	card.position = Vector2(640.0 - card.size.x - 8.0, float(main.hud.evidence_card_top()))
	card.visible = true
	main.hud.add_child(card)
	main.hud.set("_evidence_card", card)
	main.hud.restore_transients()
	var occupied: Array = main.hud.occupied_rects()
	a.is_true(occupied.has(Rect2(card.position, card.size)), "the evidence card counts as HUD the arrow keeps off")
	for target in [Vector2(624, -24), Vector2(900, 120), Vector2(700, 60)]:
		var place: Dictionary = Pointer.place(VIEW, target, occupied)
		a.is_true(place.visible and _clear(Pointer.arrow_box(place.pos, place.angle), occupied),
			"an arrow toward %s keeps off the evidence card (card %s)" % [target, Rect2(card.position, card.size)])
	main.hud.set("_evidence_card", null)
	card.queue_free()


## Round-2 review: the caption's full-width label counted as HUD even after
## the caption had faded, so the band along the bottom was always "covered"
## and the arrow pointed at Mara standing in plain view. Only the caption's
## plate counts, and only while the caption shows.
func _test_faded_caption_is_not_hud(a, main) -> void:
	var label: Label = main.hud.caption_label
	if label == null:
		a.is_true(false, "the HUD has a caption label")
		return
	label.text = "Evidence added"
	main.hud._plate_caption(false)
	main.hud._place_caption()
	label.visible = true
	label.modulate.a = 1.0
	var plate := label.get_node_or_null("CaptionPlate") as Control
	a.is_true(plate != null and plate.visible, "a shown caption has its plate")
	var shown: Array = main.hud.occupied_rects()
	var plate_rect := Rect2(label.position + plate.position, plate.size) if plate != null else Rect2()
	a.is_true(shown.has(plate_rect), "a shown caption counts as its plate (%s)" % plate_rect)
	for rect in shown:
		a.is_true((rect as Rect2).size.x < 600.0, "no HUD rect spans the screen (%s)" % rect)
	label.modulate.a = 0.0
	var faded: Array = main.hud.occupied_rects()
	a.is_true(not faded.has(plate_rect), "a faded caption no longer counts")
	# Mara in plain view along the bottom, beside where the caption was.
	var mara := Vector2(150, 345)
	a.is_true(not Pointer.place(VIEW, mara, faded).visible, "a fitting in plain view by the faded caption gets no arrow")
	label.text = ""
	label.modulate.a = 1.0


## Main, booted into shift one past the title and the briefing: the arrow
## lives on the HUD and aims at the first duty's fitting, the seal.
func _test_main_points_at_the_seal(a, main) -> void:
	main._refresh_duty_panel()
	var pointer = main.hud.get_node_or_null("ObjectivePointer") if main.hud != null else null
	a.is_true(pointer != null, "the HUD carries the objective arrow")
	if pointer == null:
		return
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


func _boot_main(a):
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return null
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
	return main
