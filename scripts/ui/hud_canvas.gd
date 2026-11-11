extends Control

## The HUD's furniture: plates, the action gauge, the status lamp.
##
## The labels on the HUD carry the words (and the tests read them); this layer
## draws what sits behind and beside them, so the numbers read as an
## instrument panel instead of text dropped on the paint. Redrawn only when
## the HUD tells it something changed.

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

# Near opaque (R2-08): the room never shows through a panel.
const PLATE := Color(0.024, 0.035, 0.058, 0.96)
const PLATE_EDGE := Color(0.22, 0.27, 0.35, 0.95)
const ACCENT := UiPalette.COST
const DIM := UiPalette.DIM
const SEGMENT_OFF := Color(0.09, 0.12, 0.17)
const SEGMENT_W := 7.0
const SEGMENT_H := 5.0
const SEGMENT_GAP := 2.0
const INK := UiPalette.INK
const DONE := UiPalette.OK
const BOX := 7.0
## A keycap's width where one stands in for a box (the filing line's B).
const KEYCAP_W := 13.0
const FREE_WORDS := UiPalette.FREE
const STEEL_WORDS := UiPalette.HEAD
## How long a newly spent pip or a newly ticked duty stays lit.
const FLASH_MS := 700.0

var hud: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(InputGlyphs.GROUP)
	_resolve_hud()


## The HUD is the parent; found on demand too, since the headless harness
## asks for the plates' rects before anything is ready.
func _resolve_hud() -> void:
	if hud == null:
		hud = get_parent()


func refresh_glyphs() -> void:
	queue_redraw()


func _process(_delta: float) -> void:
	if hud == null:
		return
	if hud.has_method("controls_alpha") and hud.controls_alpha() > 0.0:
		queue_redraw()
	elif _flash(int(hud.get("pip_flash_msec") if "pip_flash_msec" in hud else -100000), 100.0) > -1.0:
		queue_redraw()
	elif "duty_flash_msec" in hud:
		for label in hud.duty_flash_msec:
			if _flash(int(hud.duty_flash_msec[label]), 100.0) > -1.0:
				queue_redraw()
				break


## How lit something flashed at `since_msec` is now: 1 at the flash, 0 as it
## ends, and -1 once it is over (with `grace` ms to draw it out cleanly).
func _flash(since_msec: int, grace: float = 0.0) -> float:
	var age := float(Time.get_ticks_msec() - since_msec)
	if age < 0.0 or age > FLASH_MS + grace:
		return -1.0
	return clampf(1.0 - age / FLASH_MS, 0.0, 1.0)


func _draw() -> void:
	if hud == null or not "action_budget" in hud:
		return
	var font := get_theme_default_font()
	_draw_status(font)
	_draw_duties(font)
	_draw_lower_band(font)


## The words on the HUD are authored at 12 px; the TEXT SIZE setting puts
## them at 15 or 18 (hud.set_text_scale), and the plates follow the words
## (R3-09): each is measured at its own label's size, its height and its
## rows stepping with the size, while the gauge's pips, the duty boxes and
## the horizontal paddings keep their pixels. `_step` is that size over 12.
static func _step(size: int) -> float:
	return float(size) / 12.0


## The state line's font size - what the status plate is measured at.
func _state_size() -> int:
	_resolve_hud()
	var state_label: Label = hud.state_label if hud != null else null
	return state_label.get_theme_font_size("font_size") if state_label != null else 12


## Where the state line sits under the status plate's top: 15 px at 12.
## hud.set_text_scale moves the label here; the plate is drawn round it.
static func state_line_offset(size: int) -> int:
	return roundi(15.0 * _step(size))


## 34 px at 12: the state line's offset, its own height, and 7 px under it.
static func status_plate_height(size: int) -> float:
	return float(state_line_offset(size) + size + roundi(7.0 * _step(size)))


## The status plate, as _draw_status draws it: wide enough for the gauge's
## row and for the state line at its own size, plus the lamp's 10.
func status_plate_rect() -> Rect2:
	var font := get_theme_default_font()
	var size := _state_size()
	if hud == null or not "action_budget" in hud:
		return Rect2()
	var budget: int = maxi(int(hud.action_budget), 1)
	var spent: int = clampi(int(hud.action_count), 0, budget)
	var state_w := 0.0
	if hud.state_label != null:
		state_w = font.get_string_size(hud.state_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var gauge_w := budget * (SEGMENT_W + SEGMENT_GAP) - SEGMENT_GAP
	var label_w := font.get_string_size(tr("ACTIONS"), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var count_w := font.get_string_size("%d/%d" % [spent, budget], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var row1_w := label_w + 6.0 + gauge_w + 6.0 + count_w
	var width := maxf(row1_w, state_w + 10.0) + 18.0
	return Rect2(6, 6, width, status_plate_height(size))


## Top left: the shift's clock as a segmented gauge, and the status lamp.
func _draw_status(font: Font) -> void:
	var budget: int = maxi(int(hud.action_budget), 1)
	var spent: int = clampi(int(hud.action_count), 0, budget)
	var size := _state_size()
	var s := _step(size)
	var gauge_w := budget * (SEGMENT_W + SEGMENT_GAP) - SEGMENT_GAP
	var label_w := font.get_string_size(tr("ACTIONS"), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var count_text := "%d/%d" % [spent, budget]
	var plate := status_plate_rect()
	_plate(plate, true)

	var x := plate.position.x + 9.0
	var baseline := plate.position.y + roundf(12.0 * s)
	draw_string(font, Vector2(x, baseline), tr("ACTIONS"), HORIZONTAL_ALIGNMENT_LEFT, -1, size, DIM)
	x += label_w + 6.0
	var lamp: Color = hud.state_color() if hud.has_method("state_color") else ACCENT
	# Spent time is the cost's amber - through the caution step too - and
	# red once the shift has been locked down around you.
	var fill := lamp if lamp.is_equal_approx(UiPalette.ALERT) else ACCENT
	var pip_lit := _flash(int(hud.get("pip_flash_msec"))) if "pip_flash_msec" in hud else -1.0
	for i in budget:
		var seg := Rect2(x + i * (SEGMENT_W + SEGMENT_GAP), baseline - 7.0, SEGMENT_W, SEGMENT_H)
		if i < spent:
			if i == spent - 1 and pip_lit > 0.0:
				# The pip just spent: white-hot, cooling to the gauge's colour.
				draw_rect(seg.grow(1.0 * pip_lit), Color(fill, 0.35 * pip_lit))
				draw_rect(seg, fill.lerp(Color(1.0, 0.97, 0.9), pip_lit))
			else:
				draw_rect(seg, fill)
		else:
			draw_rect(seg, SEGMENT_OFF)
			UiDraw.frame(self, seg, Color(DIM, 0.55))
	x += gauge_w + 6.0
	draw_string(font, Vector2(x, baseline), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		Color(0.82, 0.87, 0.91))
	# The status lamp beside the state line: 4 px square at 12, growing with
	# the words and keeping its foot level with their caps.
	var lamp_px := floorf(4.0 * s)
	draw_rect(Rect2(plate.position.x + 9.0, plate.position.y + roundf(20.0 * s) + 4.0 - lamp_px,
		lamp_px, lamp_px), lamp)


## Top right: the duties, as a checklist - drawn boxes, a tick in the green
## of a routine night for what is done, and the done ones stepping back so
## the eye goes to what is left. A line whose bracket holds a key ("[B] File
## the report", R3-05) gets that key's cap, in the device's own name for it,
## where its box would be. The label keeps the words (and the tests their
## "[x]"); this layer draws them.
func _draw_duties(font: Font) -> void:
	var label: Label = hud.duty_label
	if label == null or label.text.is_empty():
		return
	var size := label.get_theme_font_size("font_size")
	var entries: Array = []
	var keyed := false
	for line in label.text.split("\n"):
		var done := line.begins_with("[x]")
		var mark := line.substr(1, 1) if line.length() > 2 else " "
		var key := "" if mark == " " or mark == "x" else InputGlyphs.key(mark)
		keyed = keyed or not key.is_empty()
		var words := line.substr(4) if line.length() > 4 else line
		var waiting: bool = "FILE_WAIT_LINE" in hud and line == tr(String(hud.FILE_WAIT_LINE))
		entries.append([done, words, key, waiting])
	var line_h := float(size)
	# The mark column is a keycap wide when a line carries one; the boxes
	# centre in it, so every line's words keep the one left edge.
	var mark_w := KEYCAP_W if keyed else BOX
	var plate := duty_plate_rect()
	_plate(plate, false)
	var column := plate.position.x + 7.0
	var y := plate.position.y + 4.0
	for entry in entries:
		var done: bool = entry[0]
		var words := String(entry[1])
		var key := String(entry[2])
		var waiting: bool = entry[3]
		# The box on even canvas pixels, so its texels sit on the 2x2 grid.
		var box_at := (Vector2(column + (mark_w - BOX) / 2.0, y + (line_h - BOX) / 2.0) / 2.0).floor() * 2.0
		var box := Rect2(box_at, Vector2(BOX, BOX))
		var lit := -1.0
		if (done or not key.is_empty()) and "duty_flash_msec" in hud and hud.duty_flash_msec.has(words):
			lit = _flash(int(hud.duty_flash_msec[words]))
		if lit > 0.0:
			# Just ticked, the row lights in the done green and fades back;
			# the filing line, just offered, in the free cyan of the board.
			var glow := FREE_WORDS if not key.is_empty() else DONE
			draw_rect(Rect2(plate.position.x + 3.0, y, plate.size.x - 6.0, line_h), Color(glow, 0.28 * lit))
			if key.is_empty():
				UiDraw.frame(self, box.grow(1.0), Color(glow, 0.6 * lit))
		if not key.is_empty():
			UiDraw.draw_keycap(self, Rect2(column, y, KEYCAP_W, line_h), key, INK, false, font, size)
		elif done:
			draw_rect(box, DONE)
			# The tick, on the box's own pixels.
			for px in [Vector2(1, 3), Vector2(2, 4), Vector2(3, 3), Vector2(4, 2), Vector2(5, 1)]:
				draw_rect(Rect2(box.position + px, Vector2.ONE), Color(0.03, 0.05, 0.07))
		elif waiting:
			# Not yet a duty to do: a faint box, the words stepped back.
			UiDraw.frame(self, box, Color(DIM, 0.6))
		else:
			UiDraw.frame(self, box, Color(INK, 0.85))
		draw_string(font, Vector2(column + mark_w + 5.0, y + roundf(font.get_ascent(size))), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(DIM, 0.9) if done or waiting else INK)
		y += line_h


## The duty plate, as _draw_duties draws it: a row a line tall per duty at
## the duty label's own size, the widest duty beside its box. Empty when
## there are no duties. The evidence card slides in under it.
func duty_plate_rect() -> Rect2:
	_resolve_hud()
	var label: Label = hud.duty_label if hud != null and "duty_label" in hud else null
	if label == null or label.text.is_empty():
		return Rect2()
	var font := get_theme_default_font()
	var size := label.get_theme_font_size("font_size")
	var widest := 0.0
	var rows := 0
	var keyed := false
	for line in label.text.split("\n"):
		# A line whose bracket holds a key ("[B] File the report") widens the
		# mark column to a keycap, as _draw_duties draws it.
		var mark := line.substr(1, 1) if line.length() > 2 else " "
		keyed = keyed or not (mark == " " or mark == "x")
		var words := line.substr(4) if line.length() > 4 else line
		widest = maxf(widest, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		rows += 1
	var inner := (KEYCAP_W if keyed else BOX) + 5.0 + widest
	return Rect2(634.0 - inner - 14.0, 6, inner + 14.0, rows * float(size) + 8.0)


## Bottom: the key prompt chip - the key drawn as a keycap, the words in the
## colour of what pressing it would do (amber spends time, cyan reads free,
## steel is "not now") - and the fading sound caption.
func _draw_lower_band(font: Font) -> void:
	if bool(hud.lower_band_hidden):
		return
	var chip := _chip(font)
	if chip.is_empty():
		if hud.has_method("controls_alpha") and hud.controls_alpha() > 0.0:
			_draw_controls_strip(font, hud.controls_alpha())
		return
	var plate: Rect2 = chip["plate"]
	var size: int = chip["size"]
	var s: float = _step(size)
	var key: String = chip["key"]
	var named: String = chip["named"]
	var cap_w: float = chip["cap_w"]
	_plate(plate, false)
	var x := plate.position.x + 9.0
	var baseline := plate.position.y + roundf(13.0 * s)
	if not key.is_empty():
		UiDraw.draw_keycap(self, Rect2(x, plate.position.y + roundf(2.0 * s), cap_w, roundf(12.0 * s)),
			key, INK, false, font, size)
		x += cap_w + float(chip["gap"])
	if not named.is_empty():
		draw_string(font, Vector2(x, baseline), named, HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK)
		x += float(chip["named_w"])
		draw_string(font, Vector2(x, baseline), String(chip["dot"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size, DIM)
		x += float(chip["dot_w"])
	var lead: String = chip["lead"]
	if not lead.is_empty():
		# "B FILE THE REPORT": the key as a cap, the words after it.
		UiDraw.draw_keycap(self, Rect2(x, plate.position.y + roundf(2.0 * s), float(chip["lead_w"]),
			roundf(12.0 * s)), lead, INK, false, font, size)
		x += float(chip["lead_w"]) + float(chip["lead_gap"])
	draw_string(font, Vector2(x, baseline), String(chip["words"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		chip["tint"])


## The chip's bottom edge, where it has always been; it grows upward with
## the words (R3-09), clear of the caption under it.
const CHIP_BOTTOM := 331.0


## The prompt chip's parts at target_hint's own size: the plate (17 px tall
## at 12, bottom at CHIP_BOTTOM), the keycap's width (13 at 12), the key,
## what E is at, the words and their colour. Empty with no prompt up.
func _chip(font: Font) -> Dictionary:
	var hint: Label = hud.target_hint
	if hint == null or hint.text.is_empty():
		return {}
	var size := hint.get_theme_font_size("font_size")
	var s := _step(size)
	var words := hint.text
	var key := ""
	if words.begins_with("E · "):
		key = InputGlyphs.key("E")
		words = words.substr(4)
	# What E is at, when the prompt names it (studio review round 2,
	# R2-08): "[E] SEAL C-17 · COMMIT — TIME ADVANCES", the name in INK.
	var named := ""
	var parts := words.split(" · ", true, 1)
	if parts.size() == 2:
		named = parts[0]
		words = parts[1]
	var tint := STEEL_WORDS
	# Read in the language the prompt was written in: its COMMIT and READ are
	# the interface's own words (Main's target prompts).
	if words.contains(tr("COMMIT")):
		tint = ACCENT
	elif words.contains(tr("READ —")):
		# The free read's own words - not the READ inside ALREADY LOGGED,
		# which is "not now" steel like the other refusals.
		tint = FREE_WORDS
	# Words that open with a key - "B FILE THE REPORT" after a closed target
	# (R3-05) - get that key's cap, in the device's own name for it, read in
	# the hint grammar so the words themselves stay as written.
	var lead := ""
	var pairs := KeyHintRow.parse(words)
	if pairs.size() == 1 and not (pairs[0][0] as Array).is_empty():
		lead = String(InputGlyphs.keys(pairs[0][0])[0])
		words = String(pairs[0][1])
	var cap_w := roundf(13.0 * s) if not key.is_empty() else 0.0
	var gap := 6.0 if not key.is_empty() else 0.0
	var lead_w := maxf(roundf(13.0 * s), font.get_string_size(lead, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 6.0) \
		if not lead.is_empty() else 0.0
	var lead_gap := 6.0 if not lead.is_empty() else 0.0
	var dot := " · "
	var named_w := font.get_string_size(named, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if not named.is_empty() else 0.0
	var dot_w := font.get_string_size(dot, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if not named.is_empty() else 0.0
	var words_w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var width := cap_w + gap + named_w + dot_w + lead_w + lead_gap + words_w + 18.0
	var height := roundf(17.0 * s)
	return {
		"plate": Rect2(floorf(320.0 - width / 2.0), CHIP_BOTTOM - height, width, height),
		"size": size, "key": key, "named": named, "words": words, "tint": tint,
		"cap_w": cap_w, "gap": gap, "dot": dot, "named_w": named_w, "dot_w": dot_w,
		"lead": lead, "lead_w": lead_w, "lead_gap": lead_gap,
	}


## The prompt chip's plate as drawn now; empty when none is up.
func prompt_chip_rect() -> Rect2:
	_resolve_hud()
	if hud == null or not "lower_band_hidden" in hud or bool(hud.lower_band_hidden):
		return Rect2()
	var chip := _chip(get_theme_default_font())
	return chip["plate"] if chip.has("plate") else Rect2()


## What the first shift's strip names: moving, interacting and pausing - what
## the first minute needs (build 69; oss study 05 A Dark Room and 07 Shattered
## Pixel Dungeon open bare and show each part when it starts to matter). The
## case board is named by the first find's own card ("B case board"), the
## shift log by a find that does not go on the board, and the pause menu
## lists every key. Before build 69 the strip named all five at once.
func controls_strip_pairs() -> Array:
	var pause_key := "ESC"
	if InputGlyphs.pad:
		pause_key = "START"
	elif SettingsService.portal_build():
		# ESC leaves the portal's full screen, so the strip names P.
		pause_key = "P"
	return [
		[InputGlyphs.keys(["W", "A", "S", "D"]), tr("move")],
		[InputGlyphs.keys(["E"]), tr("interact")],
		[[pause_key], tr("pause")],
	]


## The first shift's reminder of the keys: keycaps beside what they do, on a
## plate where the prompt chip sits (the chip takes the spot when there is
## something to press E at).
func _draw_controls_strip(font: Font, alpha: float) -> void:
	var pairs := controls_strip_pairs()
	var widths: Array = []
	var total := 0.0
	for pair in pairs:
		var w := 0.0
		for key in pair[0]:
			w += _strip_cap_width(font, String(key)) + 2.0
		w += 3.0 + font.get_string_size(String(pair[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		widths.append(w)
		total += w
	total += 12.0 * (pairs.size() - 1)
	var plate := _controls_strip_plate(total)
	draw_rect(plate, Color(PLATE, PLATE.a * alpha))
	UiDraw.frame(self, plate, Color(PLATE_EDGE, PLATE_EDGE.a * alpha))
	var x := plate.position.x + 9.0
	for index in pairs.size():
		var pair: Array = pairs[index]
		for key in pair[0]:
			var cap := Rect2(x, plate.position.y + 2.0, _strip_cap_width(font, String(key)), 12.0)
			UiDraw.draw_keycap(self, cap, String(key), INK, false, font, 12, alpha)
			x = cap.end.x + 2.0
		x += 3.0
		draw_string(font, Vector2(x, plate.position.y + 13.0), String(pair[1]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(STEEL_WORDS, alpha))
		x += font.get_string_size(String(pair[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12.0


## The controls strip's plate for keys and words `total` px wide.
static func _controls_strip_plate(total: float) -> Rect2:
	return Rect2(floorf(320.0 - total / 2.0 - 9.0), 314.0, total + 18.0, 17.0)


## The controls strip's plate as drawn now; empty while it is faded out. The
## same sum _draw_controls_strip makes.
func controls_strip_rect() -> Rect2:
	_resolve_hud()
	if hud == null or not hud.has_method("controls_alpha") or float(hud.controls_alpha()) <= 0.0:
		return Rect2()
	var font := get_theme_default_font()
	var pairs := controls_strip_pairs()
	var total := 0.0
	for pair in pairs:
		for key in pair[0]:
			total += _strip_cap_width(font, String(key)) + 2.0
		total += 3.0 + font.get_string_size(String(pair[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	total += 12.0 * (pairs.size() - 1)
	return _controls_strip_plate(total)


func _strip_cap_width(font: Font, key: String) -> float:
	return maxf(12.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 6.0)


func _plate(rect: Rect2, accent: bool) -> void:
	draw_rect(rect, PLATE)
	UiDraw.frame(self, rect, PLATE_EDGE)
	if accent:
		draw_rect(Rect2(rect.position.x, rect.position.y, 2.0, rect.size.y), ACCENT)
