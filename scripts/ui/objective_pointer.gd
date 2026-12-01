extends Node2D

## An arrow at the screen's edge toward the next step's fitting, shown only
## while that fitting is off the screen. A small name plate shows the fitting
## only on a first walk that has spent no actions.
## (buyer-eye review, 08/11/2026: after
## shift one's briefing seal C-17 sat off-screen with nothing pointing at it,
## and a stranger walked the bay for minutes looking for it). On screen the
## room's warm hero light (Main._light_objectives) already marks the fitting,
## so the arrow keeps away; a panel or a line of dialogue holds it back.
##
## It lives on the HUD (a CanvasLayer) in screen pixels. Main sets
## target_world, the fitting's anchor in world space, and the viewport's own
## canvas transform - the room camera's - carries it onto the screen.
## The free cyan, not the cost's amber: walking there spends nothing (house
## rule, UiPalette). A double chevron, not a triangle: a lone white triangle
## read as the mouse cursor on the first capture.

## The arrow keeps out of whatever the HUD covers right now (HUD.occupied_rects:
## the status and duty plates at the player's text size, the prompt chip or
## the controls strip, a caption, the evidence card). Build 65's first cut
## used fixed margins instead and the review caught it on the key band and
## the duty plate (71-SOAT-BUILD65, 08/11).
## How far in from the screen's edges the arrow's whole box stands, px.
const MARGIN := 4.0
## Room left between the arrow's box and a HUD plate, px: enough that the
## arrow does not read as part of the prompt chip beside it.
const CLEARANCE := 4.0
## A fitting's anchor counts as seen only this far inside the screen and out
## from under the HUD: an anchor on the very edge leaves its fitting off it.
## (The first cut counted 8 px past the edge as seen, and hid the arrow at
## shift two's start.)
const SEEN_INSET := 6.0
## How far the arrow steps back along its own line looking for a clear spot.
const STEP := 2.0
## One chevron: arm length along and across the direction, stroke width,
## and the gap to the second chevron behind it.
const LENGTH := 6.0
const HALF_WIDTH := 7.0
const STROKE := 2.0
const GAP := 6.0
const INK := Color(UiPalette.FREE, 0.95)
const KEYLINE := Color(0.03, 0.04, 0.07, 0.85)
## The name plate uses the HUD's 12 px word height before TEXT SIZE scaling.
const LABEL_FONT_SIZE: int = 12
## The name plate keeps breathing room around the fitting name.
const LABEL_PAD := Vector2(5.0, 2.0)
## The name plate leaves a clear gap between its edge and the arrow box.
const LABEL_GAP: float = 3.0
## The arrow's breath along its own direction, px and seconds; none on the
## steady camera.
const BOB_PX := 2.0
const BOB_PERIOD := 1.2

var target_world := Vector2.INF
## True while a panel or a line of dialogue is up.
var hold := false
var steady := false
## The fitting name shown beside the arrow only for a first, unspent walk.
var label: String = ""
## The HUD TEXT SIZE step scales the name plate with the other words.
var text_scale: float = 1.0
var _place := {"visible": false, "pos": Vector2.ZERO, "angle": 0.0}
## The plate's last placed screen rect; empty while no plate should show.
var _label_rect := Rect2()
var _clock := 0.0


## Uses the game's pixel face so every fitting name has its menu glyphs.
func _label_font() -> Font:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.default_font != null:
		return theme.default_font
	return ThemeDB.fallback_font


## Where the arrow goes for a target at `target` in screen space, inside
## `view`, with the HUD covering `occupied`: {visible, pos, angle}. A target
## in the clear on the screen gets none. Otherwise the arrow points along the
## line from the screen's centre to the target, its tip as far out along that
## line as it can stand with its whole box on the screen and clear of the HUD.
static func place(view: Rect2, target: Vector2, occupied: Array = []) -> Dictionary:
	var hidden := {"visible": false, "pos": Vector2.ZERO, "angle": 0.0}
	if not target.is_finite():
		return hidden
	if view.grow(-SEEN_INSET).has_point(target) and not _covered(target, occupied):
		return hidden
	var centre := view.get_center()
	var direction := target - centre
	if direction.is_zero_approx():
		return hidden
	var angle := direction.angle()
	var forward := Vector2.from_angle(angle)
	var exit := INF
	if forward.x > 0.0:
		exit = minf(exit, (view.end.x - centre.x) / forward.x)
	elif forward.x < 0.0:
		exit = minf(exit, (view.position.x - centre.x) / forward.x)
	if forward.y > 0.0:
		exit = minf(exit, (view.end.y - centre.y) / forward.y)
	elif forward.y < 0.0:
		exit = minf(exit, (view.position.y - centre.y) / forward.y)
	var safe := view.grow(-MARGIN)
	var distance := minf(direction.length(), exit)
	while distance > 0.0:
		var pos := centre + forward * distance
		var box := arrow_box(pos, angle)
		if safe.encloses(box) and not _overlaps(box.grow(CLEARANCE), occupied):
			return {"visible": true, "pos": pos, "angle": angle}
		distance -= STEP
	return hidden


static func _covered(point: Vector2, occupied: Array) -> bool:
	for rect in occupied:
		if (rect as Rect2).has_point(point):
			return true
	return false


static func _overlaps(box: Rect2, occupied: Array) -> bool:
	for rect in occupied:
		if (rect as Rect2).intersects(box):
			return true
	return false


## The name plate stays beside the arrow without covering HUD plates or the
## arrow itself.
static func label_box(arrow: Dictionary, size: Vector2, view: Rect2, occupied: Array = []) -> Rect2:
	if not bool(arrow.get("visible", false)) or size.x <= 0.0 or size.y <= 0.0:
		return Rect2()
	var safe: Rect2 = view.grow(-MARGIN)
	if size.x > safe.size.x or size.y > safe.size.y:
		return Rect2()
	var pos: Vector2 = Vector2(arrow.get("pos", Vector2.ZERO))
	var forward: Vector2 = Vector2.from_angle(float(arrow.get("angle", 0.0)))
	var side: Vector2 = forward.orthogonal()
	var box: Rect2 = arrow_box(pos, float(arrow.get("angle", 0.0)))

	var candidates: Array[Vector2] = []
	var plate_w: float = size.x
	var plate_h: float = size.y
	var behind: Vector2 = -forward
	var behind_distance: float = _half_extent(box, behind) + (plate_w * absf(behind.x) + plate_h * absf(behind.y)) * 0.5 + LABEL_GAP
	candidates.append(pos + behind * behind_distance)
	var side_distance: float = _half_extent(box, side) + (plate_w * absf(side.x) + plate_h * absf(side.y)) * 0.5 + LABEL_GAP
	candidates.append(pos + side * side_distance)
	candidates.append(pos - side * side_distance)
	var ahead_distance: float = _half_extent(box, forward) + (plate_w * absf(forward.x) + plate_h * absf(forward.y)) * 0.5 + LABEL_GAP
	candidates.append(pos + forward * ahead_distance)

	for center in candidates:
		var left: int = ceili(safe.position.x)
		var right: int = floori(safe.end.x - size.x)
		var top: int = ceili(safe.position.y)
		var bottom: int = floori(safe.end.y - size.y)
		if left > right or top > bottom:
			continue
		var candidate_pos: Vector2 = Vector2(
			float(clampi(roundi(center.x - size.x * 0.5), left, right)),
			float(clampi(roundi(center.y - size.y * 0.5), top, bottom)))
		var candidate: Rect2 = Rect2(candidate_pos, size)
		if not safe.encloses(candidate):
			continue
		if candidate.intersects(box.grow(LABEL_GAP)):
			continue
		var occupied_clear: bool = true
		for rect in occupied:
			if candidate.intersects((rect as Rect2).grow(CLEARANCE)):
				occupied_clear = false
				break
		if not occupied_clear:
			continue
		if _nearest_edge_distance(candidate, box) > 24.0:
			continue
		return candidate
	# The four places beside the arrow are taken. Other places are allowed
	# only while the plate's nearest edge stays within 24 px of the arrow box.
	return _label_beside(size, safe, box, occupied)


## Finds the arrow-box extent along a direction for plate placement.
static func _half_extent(rect: Rect2, direction: Vector2) -> float:
	var centre: Vector2 = rect.get_center()
	var greatest: float = 0.0
	for corner in [rect.position, rect.position + Vector2(rect.size.x, 0.0),
			rect.position + Vector2(0.0, rect.size.y), rect.end]:
		greatest = maxf(greatest, absf((corner - centre).dot(direction)))
	return greatest


## More places beside the arrow box — right, left, above, below, slid along
## it — but only while the nearest edge is at most 24 px away.
static func _label_beside(size: Vector2, safe: Rect2, box: Rect2, occupied: Array) -> Rect2:
	var best: Dictionary = {"rect": Rect2(), "gap": 25.0}
	var x_right: float = floorf(box.end.x + LABEL_GAP) + 1.0
	var x_left: float = ceilf(box.position.x - LABEL_GAP - size.x) - 1.0
	var y_below: float = floorf(box.end.y + LABEL_GAP) + 1.0
	var y_above: float = ceilf(box.position.y - LABEL_GAP - size.y) - 1.0
	var y: float = box.position.y - size.y - 24.0
	var y_end: float = box.end.y + 24.0
	while y <= y_end:
		_label_offer(best, Vector2(x_right, y), size, safe, box, occupied)
		_label_offer(best, Vector2(x_left, y), size, safe, box, occupied)
		y += 1.0
	var x: float = box.position.x - size.x - 24.0
	var x_end: float = box.end.x + 24.0
	while x <= x_end:
		_label_offer(best, Vector2(x, y_below), size, safe, box, occupied)
		_label_offer(best, Vector2(x, y_above), size, safe, box, occupied)
		x += 1.0
	return best["rect"] as Rect2


static func _label_offer(best: Dictionary, top_left: Vector2, size: Vector2, safe: Rect2, box: Rect2, occupied: Array) -> void:
	var left: int = ceili(safe.position.x)
	var right: int = floori(safe.end.x - size.x)
	var top: int = ceili(safe.position.y)
	var bottom: int = floori(safe.end.y - size.y)
	if left > right or top > bottom:
		return
	var candidate: Rect2 = Rect2(Vector2(
		float(clampi(roundi(top_left.x), left, right)),
		float(clampi(roundi(top_left.y), top, bottom))), size)
	if not safe.encloses(candidate):
		return
	if candidate.intersects(box.grow(LABEL_GAP)):
		return
	for rect in occupied:
		var blocked: Rect2 = rect as Rect2
		if blocked.has_area() and candidate.intersects(blocked.grow(CLEARANCE)):
			return
	var edge: float = _nearest_edge_distance(candidate, box)
	if edge > 24.0:
		return
	if edge < float(best["gap"]):
		best["rect"] = candidate
		best["gap"] = edge


## Measures the nearest edge gap so a plate remains close to the arrow.
static func _nearest_edge_distance(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var dy: float = maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)
	return Vector2(dx, dy).length()


## Measures the fitting name at the HUD text step, with room for its plate.
func label_size() -> Vector2:
	if label.is_empty():
		return Vector2.ZERO
	var font: Font = _label_font()
	var font_size: int = roundi(float(LABEL_FONT_SIZE) * text_scale)
	var measured: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	return Vector2(ceilf(measured.x + LABEL_PAD.x * 2.0), ceilf(measured.y + LABEL_PAD.y * 2.0))


## Reports the plate placed by the latest process pass.
func label_rect() -> Rect2:
	return _label_rect


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, BOB_PERIOD)
	var next := {"visible": false, "pos": Vector2.ZERO, "angle": 0.0}
	var occupied: Array = []
	var viewport: Viewport = null
	if not hold and target_world.is_finite() and is_inside_tree():
		viewport = get_viewport()
		var screen: Vector2 = viewport.get_canvas_transform() * target_world
		var hud := get_parent()
		occupied = hud.occupied_rects() if hud != null and hud.has_method("occupied_rects") else []
		next = place(viewport.get_visible_rect(), screen, occupied)
	var moved: bool = next.visible != _place.visible or not (next.pos as Vector2).is_equal_approx(_place.pos)
	_place = next
	var next_label_rect := Rect2()
	if _place.visible and not hold and not label.is_empty() and viewport != null:
		next_label_rect = label_box(_place, label_size(), viewport.get_visible_rect(), occupied)
	var label_moved: bool = not (
		next_label_rect.position.is_equal_approx(_label_rect.position)
		and next_label_rect.size.is_equal_approx(_label_rect.size))
	_label_rect = next_label_rect
	if moved or label_moved or (_place.visible and not steady):
		queue_redraw()


func _draw() -> void:
	if not _place.visible:
		return
	var plate: Rect2 = label_rect()
	if plate.has_area():
		var font: Font = _label_font()
		var font_size: int = roundi(float(LABEL_FONT_SIZE) * text_scale)
		draw_rect(plate, KEYLINE)
		var text_pos: Vector2 = Vector2(
			plate.position.x + LABEL_PAD.x,
			plate.position.y + LABEL_PAD.y + font.get_ascent(font_size))
		draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT,
			plate.size.x - LABEL_PAD.x * 2.0, font_size, INK)
	var bob := 0.0 if steady else sin(_clock / BOB_PERIOD * TAU) * BOB_PX * 0.5
	var forward := Vector2.from_angle(float(_place.angle))
	var side := forward.orthogonal()
	var tip: Vector2 = (_place.pos as Vector2) + forward * bob
	for pass_index in 2:
		var colour := KEYLINE if pass_index == 0 else INK
		var width := STROKE + 2.0 if pass_index == 0 else STROKE
		for chevron in 2:
			var point := tip - forward * GAP * chevron
			var back := point - forward * LENGTH
			draw_polyline(PackedVector2Array([
				(back + side * HALF_WIDTH).round(), point.round(), (back - side * HALF_WIDTH).round(),
			]), colour, width)


## The arrow's drawn box for a tip at `pos` pointing along `angle`: both
## chevrons, their keyline and the bob.
static func arrow_box(pos: Vector2, angle: float) -> Rect2:
	var forward := Vector2.from_angle(angle)
	var side := forward.orthogonal()
	var box := Rect2(pos, Vector2.ZERO)
	for chevron in 2:
		var point := pos - forward * GAP * chevron
		var back := point - forward * LENGTH
		for corner in [point, back + side * HALF_WIDTH, back - side * HALF_WIDTH]:
			box = box.expand(corner)
	return box.grow((STROKE + 2.0) / 2.0 + BOB_PX * 0.5)
