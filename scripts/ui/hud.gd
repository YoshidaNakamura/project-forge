extends CanvasLayer

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const CanvasScript := preload("res://scripts/ui/hud_canvas.gd")

## The evidence card starts to slide in: its cue and its caption belong to
## this moment, not to the commit it came from (studio review round 3,
## R3-08) - the card waits for the room, and the commit's own stamp has
## the first beat.
signal evidence_shown

var action_label: Label
var state_label: Label
var caption_label: Label
var target_hint: Label
var duty_label: Label
# Chapter shape, supplied by Main from loaded content. Defaults keep the HUD
# usable if it is shown before configure() runs.
var action_budget := 6
var threshold_text: Dictionary = {}
## Spent actions this shift, for the gauge. The label keeps the words.
var action_count := 0
## True while a dialogue owns the bottom of the screen: the key chip would
## sit under the box, so it stands down until the box closes. The caption
## stays, above the box's top edge (R3-08): hidden under the box, the
## klaxon's and the evidence's captions used to expire unseen.
var lower_band_hidden := false
## The dialogue box's top edge (canvas y) while a line is up, from Main.
var _box_top := 360.0
## Where the caption lies when the room has the screen (hud.tscn), and the
## right edge its plate keeps to above the box - the box's own, less six.
const CAPTION_Y := 337.0
const CAPTION_RIGHT := 622.0
## Until when (ticks, ms) the first-shift controls strip shows. 0 = never.
var controls_until_msec := 0
var hint_above_controls := false:
	set(value):
		if hint_above_controls == value:
			return
		hint_above_controls = value
		_redraw()
var _caption_tween: Tween
## Sound captions on or off - the pause menu's CAPTIONS row, through Main.
var captions_enabled := true
## The TEXT SIZE step the labels wear (set_text_scale).
var _text_scale := 1.0
## The bracket round the target the player stands at, in canvas px. Empty: none.
var _focus_rect := Rect2()
var _current_state_color := UiPalette.OK
## When the newest pip was spent and when each duty was ticked (ticks, ms):
## the canvas lights them for a moment, so the change is seen, not just there.
var pip_flash_msec := -100000
var duty_flash_msec := {}
## The duties' last state, so a tick can be told from a load.
var _duty_done := {}
var _duties_seen := false
## Whether the last look offered the filing line, so its arrival can light.
var _filing_offered := false

## The way a shift ends, as the fourth duty line once the shift can file
## (R3-05): three ticked boxes used to look like a finished HUD, and nothing
## said the shift ends at the board's FILE tab. Written in keyboard words;
## the canvas draws the B as a keycap, Y on a pad.
const FILE_LINE := "[B] File the report"  # i18n
## Every duty ticked while the shift is still a step short of filing: the
## list looked finished and was not (R4-29). Dim, an empty box, no key - it
## gives way to FILE_LINE the moment the shift can file.
const FILE_WAIT_LINE := "[ ] File the report — not yet"  # i18n
## Where the evidence card rests, at the least: under three duty lines.
const CARD_TOP := 60.0

## What the state line says when nothing has escalated. Without the reset
## in configure(), chapter 2 opened still wearing chapter 1's "Bay C
## sealed" - the one line on screen that is supposed to describe NOW.
const ROUTINE_TEXT := "GREEN — ROUTINE"  # i18n

## Escalation is a traffic light: routine green, first threshold amber, the
## lockdown red. Severity comes from authored threshold ORDER, not keywords.
const STATE_GREEN := UiPalette.OK
# The middle alarm step is caution, not a cost (studio review round 2, R2-08).
const STATE_AMBER := UiPalette.CAUTION
const STATE_RED := UiPalette.ALERT
var _threshold_order: Array[String] = []


func _ready() -> void:
	_resolve_nodes()


func configure(budget: int, thresholds: Array) -> void:
	# A new shift: evidence from the last one must not slide on into this room.
	if _evidence_card != null and is_instance_valid(_evidence_card):
		_evidence_card.queue_free()
		_evidence_card = null
	_evidence_announced = true
	if budget > 0:
		action_budget = budget
	threshold_text.clear()
	_threshold_order.clear()
	for threshold in thresholds:
		if typeof(threshold) != TYPE_DICTIONARY:
			continue
		var id := String(threshold.get("id", ""))
		var text := String(threshold.get("hud_text", ""))
		if not id.is_empty() and not text.is_empty():
			threshold_text[id] = text
			_threshold_order.append(id)
	_resolve_nodes()
	action_count = 0
	_current_state_color = STATE_GREEN
	_duty_done.clear()
	duty_flash_msec.clear()
	_duties_seen = false
	_filing_offered = false
	if action_label != null:
		action_label.text = tr("MEANINGFUL ACTIONS 0 / %d") % action_budget
	if state_label != null:
		state_label.text = tr(ROUTINE_TEXT)
		state_label.add_theme_color_override("font_color", STATE_GREEN)
	_redraw()


## The HUD's own words again, in the current language (the pause menu's
## LANGUAGE row): the action count, and the state line while it is routine -
## an escalated state line is the chapter's text and stays as it was shown.
func reword() -> void:
	_resolve_nodes()
	if action_label != null:
		action_label.text = tr("MEANINGFUL ACTIONS %d / %d") % [action_count, action_budget]
	if state_label != null and _current_state_color == STATE_GREEN:
		state_label.text = tr(ROUTINE_TEXT)
	_redraw()


func show_committed(event: Dictionary) -> void:
	_resolve_nodes()
	if action_label == null:
		return
	var spent := int(event.get("action_count", 0))
	if spent > action_count:
		pip_flash_msec = Time.get_ticks_msec()
	action_count = spent
	action_label.text = (
		tr("MEANINGFUL ACTIONS %d / %d") % [action_count, action_budget]
	)
	_redraw()
	# The gauge lands with a pulse, not a silent swap.
	var canvas := get_node_or_null("HudCanvas") as Control
	if canvas != null and canvas.is_inside_tree():
		canvas.modulate = Color(1.6, 1.4, 1.1)
		var tween := canvas.create_tween()
		tween.tween_property(canvas, "modulate", Color.WHITE, 0.35)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func show_threshold(threshold_id: String) -> void:
	_resolve_nodes()
	if state_label == null:
		return
	if threshold_text.has(threshold_id):
		state_label.text = String(threshold_text[threshold_id])
		_current_state_color = severity_color(threshold_id)
		state_label.add_theme_color_override("font_color", _current_state_color)
	_redraw()


## The colour of the moment: what the status lamp and the spent gauge wear.
func state_color() -> Color:
	return _current_state_color


func severity_color(threshold_id: String) -> Color:
	var index := _threshold_order.find(threshold_id)
	if index <= -1:
		return STATE_GREEN
	return STATE_AMBER if index == 0 else STATE_RED


## A quiet receipt in the corner: the game just saved, and says so once.
func show_toast(text: String) -> void:
	_resolve_nodes()
	if caption_label == null or not is_inside_tree():
		return
	var toast := Label.new()
	toast.text = text
	toast.add_theme_font_size_override("font_size", roundi(12.0 * _text_scale))
	toast.add_theme_color_override("font_color", Color(0.62, 0.72, 0.78))
	# Under the status plate - which grows with the text size - and clear of
	# the key chip at the bottom.
	var under := 44.0
	var canvas := get_node_or_null("HudCanvas")
	if canvas != null and canvas.has_method("status_plate_rect"):
		under = maxf(under, canvas.status_plate_rect().end.y + 4.0)
	toast.position = Vector2(10, under)
	add_child(toast)
	toast.modulate.a = 0.0
	var tween := toast.create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.25)
	tween.tween_interval(1.4)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	tween.tween_callback(toast.queue_free)


## What pressing E would do, worded before the keypress instead of answered
## with silence after it. Empty clears the line.
func show_target_hint(text: String) -> void:
	_resolve_nodes()
	if target_hint != null:
		target_hint.text = text
	_redraw()


## The shift's duties, ticked off as their flags land, and - once the shift
## is far enough along to file (`filing_ready`, Main's word) - the way it
## ends. This is the panel that answers "what does the shift want from me"
## without opening anything.
func show_duties(duties: Array, flags: Dictionary, filing_ready := false, filed := false) -> void:
	_resolve_nodes()
	if duty_label == null:
		return
	var lines: Array[String] = []
	var all_done := true
	for entry in duties:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var duty: Dictionary = entry
		var done: bool = flags.has(String(duty.get("complete_flag", "")))
		var label := String(duty.get("label", ""))
		# A duty ticked since the last look lights up; one that loaded ticked
		# (a restored save, a new shift's first look) does not.
		if done and _duties_seen and not bool(_duty_done.get(label, false)):
			duty_flash_msec[label] = Time.get_ticks_msec()
		_duty_done[label] = done
		all_done = all_done and done
		lines.append("[%s] %s" % ["x" if done else " ", label])
	if filed:
		# The report is filed: same words, ticked, no key. The unfiled line
		# below is unchanged, including when it lights.
		lines.append("[x] " + tr(FILE_LINE).substr(4))
	elif filing_ready:
		# Offered since the last look, the line arrives lit like a tick.
		if _duties_seen and not _filing_offered:
			duty_flash_msec[tr(FILE_LINE).substr(4)] = Time.get_ticks_msec()
		lines.append(tr(FILE_LINE))
	elif all_done and not lines.is_empty():
		lines.append(tr(FILE_WAIT_LINE))
	_filing_offered = filing_ready
	_duties_seen = true
	duty_label.text = "\n".join(lines)
	_redraw()


## Off, no caption is shown, and the one on screen goes at once.
func set_captions_enabled(value: bool) -> void:
	captions_enabled = value
	if not value:
		show_caption("")


func show_caption(text: String) -> void:
	_resolve_nodes()
	if caption_label == null:
		return
	var heard := text if captions_enabled else ""
	# Sound captions are authored in brackets, the subtitle convention; on
	# screen the brackets give way to a speaker mark (the pixel face's serifed
	# I beside a "[" read as "[["). The text contract is untouched.
	var shown := heard
	var sound := heard.begins_with("[") and heard.ends_with("]")
	if sound:
		shown = heard.substr(1, heard.length() - 2)
	caption_label.text = shown
	_mark_caption(sound)
	_plate_caption(sound)
	_place_caption()
	# A caption is a subtitle, not a sign: it arrives, holds, and goes.
	if caption_label.is_inside_tree() and not heard.is_empty():
		if _caption_tween != null and _caption_tween.is_valid():
			_caption_tween.kill()
		caption_label.modulate.a = 1.0
		_caption_tween = caption_label.create_tween()
		_caption_tween.tween_interval(4.0)
		_caption_tween.tween_property(caption_label, "modulate:a", 0.0, 0.8)


## The caption's plate (studio review round 2, R2-08): the HUD panels'
## family - near-opaque fill, a one-pixel edge - CAPTION_PAD canvas px round
## the words and the speaker mark; a child of the label, drawn behind it, so
## it fades with it.
const CAPTION_PAD := 6.0
const CAPTION_FILL := Color(0.024, 0.035, 0.058, 0.96)
const CAPTION_EDGE := Color(0.22, 0.27, 0.35, 0.95)


func _plate_caption(sound: bool) -> void:
	var plate := caption_label.get_node_or_null("CaptionPlate") as Panel
	if plate == null:
		plate = Panel.new()
		plate.name = "CaptionPlate"
		plate.show_behind_parent = true
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = CAPTION_FILL
		style.border_color = CAPTION_EDGE
		style.set_border_width_all(1)
		style.anti_aliasing = false
		plate.add_theme_stylebox_override("panel", style)
		caption_label.add_child(plate)
		caption_label.move_child(plate, 0)
	plate.visible = not caption_label.text.is_empty()
	if not plate.visible:
		return
	var font := caption_label.get_theme_font("font")
	var size := caption_label.get_theme_font_size("font_size")
	var width := font.get_string_size(caption_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var left := floorf((caption_label.size.x - width) / 2.0)
	var mark := caption_label.get_node_or_null("SoundMark") as Control
	if sound and mark != null and mark.visible:
		left = minf(left, mark.position.x)
	var right := ceilf((caption_label.size.x + width) / 2.0)
	plate.position = Vector2(left - CAPTION_PAD, -2.0).floor()
	plate.size = Vector2(right - left + CAPTION_PAD * 2.0, caption_label.size.y + 4.0).round()


## The speaker mark before a sound caption: a child of the label, so it
## fades with it; placed against the centred text's left edge.
func _mark_caption(sound: bool) -> void:
	var mark := caption_label.get_node_or_null("SoundMark") as TextureRect
	if mark == null:
		mark = TextureRect.new()
		mark.name = "SoundMark"
		mark.texture = load("res://assets/ui/sound_icon.png")
		mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption_label.add_child(mark)
	mark.visible = sound and not caption_label.text.is_empty()
	if not mark.visible:
		return
	var font := caption_label.get_theme_font("font")
	var size := caption_label.get_theme_font_size("font_size")
	var width := font.get_string_size(caption_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var left := (caption_label.size.x - width) / 2.0
	mark.size = mark.texture.get_size()
	mark.position = Vector2(roundf(left - mark.size.x - 5.0), roundf((caption_label.size.y - mark.size.y) / 2.0))
	mark.self_modulate = caption_label.get_theme_color("font_color")


## Where the caption lies. With the room on screen: along the bottom, the
## mark and the words centred together, not the words alone. While a line
## is up: above the dialogue box's name tab - which rides the box's top
## edge - its plate right-aligned to the box, so it stands clear of the tab
## at every text size, and its clock keeps running. The label is a
## full-width centred line whose plate and mark hang off its text, so the
## label is moved as a whole.
func _place_caption() -> void:
	if caption_label == null:
		return
	var mark := caption_label.get_node_or_null("SoundMark") as Control
	var mark_w := mark.size.x + 5.0 if mark != null and mark.visible else 0.0
	if not lower_band_hidden:
		caption_label.position = Vector2(floorf(mark_w / 2.0), CAPTION_Y)
		return
	var font := caption_label.get_theme_font("font")
	var size := caption_label.get_theme_font_size("font_size")
	var width := font.get_string_size(caption_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var right := ceilf((caption_label.size.x + width) / 2.0)
	var height := maxf(caption_label.size.y, float(size))
	var tab_top := _box_top - 12.0 * _text_scale - 3.0
	caption_label.position = Vector2(CAPTION_RIGHT - CAPTION_PAD - right, tab_top - 4.0 - height).floor()


## What the HUD covers on the screen right now, in screen px: the status
## and duty plates, the prompt chip or the controls strip, a caption's plate
## while it shows, the evidence card. The edge arrow keeps out of all of it
## (build 65 review).
func occupied_rects() -> Array:
	var out: Array = []
	var canvas = get_node_or_null("HudCanvas")
	if canvas != null:
		for rect in [canvas.status_plate_rect(), canvas.duty_plate_rect(), canvas.prompt_chip_rect(), canvas.controls_strip_rect()]:
			if (rect as Rect2).has_area():
				out.append(rect)
	# The plate, not the label: the label is a full-width line (round-2
	# review: counting it covered the whole bottom band, faded or not).
	var caption_shows := caption_label != null and caption_label.visible \
		and not caption_label.text.is_empty() and caption_label.modulate.a > 0.01
	if caption_shows:
		var plate := caption_label.get_node_or_null("CaptionPlate") as Control
		if plate != null and plate.visible and plate.size.x > 0.0:
			out.append(Rect2(caption_label.position + plate.position, plate.size))
	if _evidence_card != null and is_instance_valid(_evidence_card) and _evidence_card.visible:
		out.append(Rect2(_evidence_card.position, _evidence_card.size))
	return out


## The caption's rect on the canvas - the label as placed (tests).
func caption_rect() -> Rect2:
	if caption_label == null:
		return Rect2()
	return Rect2(caption_label.position, caption_label.size)


## Evidence arrives as a card: it slides in under the duty plate, says what
## was found and where, points at the board, and slides away. Collecting a
## clue is the reward this game gives - it should feel like one. A second
## clue arriving mid-hold replaces the first rather than stacking.
##
## While anything modal holds the screen - a line, a question, the log - the
## card stands aside and its clock stops (studio review, BUG-02): it used to
## sit over the commit question it had nothing to do with, and over the CCTV
## still a line was describing. It comes back for the rest of its time when
## the screen is the room's again, if it is still the newest find.
var _evidence_card: Control
var _evidence_age := 0.0
var _evidence_rest := 0.0
## Whether the card on its way has had its moment (evidence_shown).
var _evidence_announced := true
var transients_hidden := false
const CARD_IN := 0.28
const CARD_HOLD := 3.0
const CARD_OUT := 0.35
const CARD_AWAY := 648.0


## Everything that comes and goes steps aside, and waits.
func clear_transients() -> void:
	transients_hidden = true
	if _evidence_card != null and is_instance_valid(_evidence_card):
		_evidence_card.visible = false


## The screen is the room's again: what was waiting comes back.
func restore_transients() -> void:
	transients_hidden = false
	if _evidence_card != null and is_instance_valid(_evidence_card):
		_evidence_card.visible = true


func _process(delta: float) -> void:
	if _evidence_card == null or not is_instance_valid(_evidence_card) or transients_hidden:
		return
	if not _evidence_announced:
		# The card starts to slide in: its cue and caption are Main's to play now.
		_evidence_announced = true
		evidence_shown.emit()
	_evidence_age += delta
	var x := _evidence_rest
	if _evidence_age < CARD_IN:
		var t := _evidence_age / CARD_IN
		x = lerpf(CARD_AWAY, _evidence_rest, 1.0 - pow(1.0 - t, 3.0))
	elif _evidence_age > CARD_IN + CARD_HOLD + CARD_OUT:
		_evidence_card.queue_free()
		_evidence_card = null
		return
	elif _evidence_age > CARD_IN + CARD_HOLD:
		var t := (_evidence_age - CARD_IN - CARD_HOLD) / CARD_OUT
		x = lerpf(_evidence_rest, CARD_AWAY, t * t * t)
	# The slide in whole canvas pixels, so the card's pixel type never smears.
	_evidence_card.position.x = roundf(x)


## The evidence card's way to the board, in the hint grammar: the key, and
## the slot the clue goes to when it names one. A find the report cannot use
## (a side scene's) is never on the board: its way back is the shift log
## (R4-10 - "B case board" looked like a bug just before filing).
static func evidence_hint(slot: String, on_board := true) -> String:
	if not on_board:
		return String(TranslationServer.translate("L shift log"))
	return String(TranslationServer.translate("B case board")) \
		+ (" · %s" % String(TranslationServer.translate(slot.to_upper())) if not slot.is_empty() else "")


func show_evidence(title: String, source: String, slot: String = "", kind: String = "",
		on_board := true) -> void:
	if not is_inside_tree() or title.is_empty():
		return
	if _evidence_card != null and is_instance_valid(_evidence_card):
		_evidence_card.queue_free()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.035, 0.05, 0.08, 0.96)
	box.border_color = Color(0.2, 0.25, 0.33)
	box.set_border_width_all(1)
	box.border_width_left = 3
	box.content_margin_left = 10
	box.content_margin_right = 9
	box.content_margin_top = 6
	box.content_margin_bottom = 7
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", box)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	card.add_child(stack)
	var head := Label.new()
	head.text = tr("NEW EVIDENCE")
	head.add_theme_color_override("font_color", UiPalette.FREE)
	if ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		head.add_theme_font_override("font", load("res://assets/fonts/forge_pixel_wide.tres"))
	stack.add_child(head)
	var name_label := Label.new()
	name_label.text = title
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(186, 0)
	name_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.97))
	if kind.is_empty():
		stack.add_child(name_label)
	else:
		# The board's icon for what was found, so the card and the board
		# speak the same language.
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 5)
		var icon := TextureRect.new()
		icon.texture = EvidenceIcon.texture(kind)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		icon.custom_minimum_size = Vector2(EvidenceIcon.SIZE, 13)
		icon.self_modulate = UiPalette.FREE
		line.add_child(icon)
		line.add_child(name_label)
		stack.add_child(line)
	if not source.is_empty():
		var where := Label.new()
		where.text = tr("from %s") % source
		where.add_theme_color_override("font_color", Color(0.56, 0.62, 0.69))
		stack.add_child(where)
	# The way to the board, as keycaps like every other hint in the game.
	stack.add_child(_key_line(evidence_hint(slot, on_board), Color(0.4, 0.46, 0.54), name_label.get_theme_font("font")))
	add_child(card)
	_evidence_card = card
	card.reset_size()
	_evidence_rest = roundf(640.0 - card.size.x - 8.0)
	_evidence_age = 0.0
	_evidence_announced = false
	card.position = Vector2(CARD_AWAY, evidence_card_top())
	card.visible = not transients_hidden


## Where the evidence card rests: under the duty plate, which grows a line
## when filing opens (R3-05) and with the text size (R3-09), never above
## CARD_TOP.
func evidence_card_top() -> float:
	var top := CARD_TOP
	var canvas := get_node_or_null("HudCanvas")
	if canvas != null and canvas.has_method("duty_plate_rect"):
		var duties: Rect2 = canvas.duty_plate_rect()
		if duties.size.y > 0.0:
			top = maxf(top, duties.end.y + 6.0)
	return top


## A hint line drawn as keycaps, left-aligned: sized to what it draws.
func _key_line(text: String, ink: Color, font: Font) -> Control:
	var line := Control.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size = Vector2(ceilf(KeyHintRow.line_width(font, text, 12)), 14)
	# Its own width at the left: a container would stretch it and the line
	# draws centred in whatever it is given.
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.draw.connect(func() -> void:
		KeyHintRow.draw_line_of_keys(line, font, text, Rect2(Vector2.ZERO, line.size), 12, ink)
	)
	line.set_meta("hint_text", text)
	return line


## Main calls this whenever a dialogue opens or closes, with the box's top
## edge (canvas y) while one is up.
func set_lower_band_hidden(hidden: bool, box_top: float = 360.0) -> void:
	_resolve_nodes()
	if lower_band_hidden == hidden and is_equal_approx(_box_top, box_top):
		return
	lower_band_hidden = hidden
	_box_top = box_top
	if hidden:
		clear_transients()
	# The hint's chip is drawn by the canvas, which reads lower_band_hidden;
	# its label stays hidden either way. The caption moves above the box.
	_place_caption()
	_redraw()


## A first-time player's reminder of the keys, along the bottom, for a while.
## Most itch players skip the briefing's text; the strip is the part of it
## they need. The canvas draws it (keycaps, in the pad's words on a pad).
func show_controls(seconds: float) -> void:
	controls_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)
	_redraw()


## 1 while the strip holds, easing to 0 over its last second.
func controls_alpha() -> float:
	var left := controls_until_msec - Time.get_ticks_msec()
	if left <= 0:
		return 0.0
	return clampf(float(left) / 1000.0, 0.0, 1.0)


func _redraw() -> void:
	_apply_state_label()
	var canvas := get_node_or_null("HudCanvas") as Control
	if canvas != null:
		canvas.queue_redraw()


## The bracket round the focused target, in the plates' canvas px. Rect2() is
## none. Setting it redraws.
func set_focus_rect(rect: Rect2) -> void:
	_focus_rect = rect
	_redraw()


func focus_rect() -> Rect2:
	return _focus_rect


func set_text_scale(scale: float) -> void:
	_resolve_nodes()
	_text_scale = maxf(scale, 1.0)
	# Each label scales from its own authored size - the hint and the duty list
	# are deliberately smaller than the counters, and accessibility scaling
	# should keep that relationship, not flatten it.
	for pair in [
		[action_label, 12.0], [state_label, 12.0], [caption_label, 12.0],
		[target_hint, 12.0], [duty_label, 12.0],
	]:
		var label: Label = pair[0]
		if label != null:
			label.add_theme_font_size_override("font_size", roundi(float(pair[1]) * scale))
	# The state line keeps its place in the status plate as both grow
	# (R3-09): the canvas draws the plate round it, at the line's own size.
	_place_caption()
	_redraw()


## The state line's label shows the words the canvas measured: wrapped into
## state_line_rect, and stepped back with the status plate when the bracket
## covers it. Text and font size are left as the caller set them.
func _apply_state_label() -> void:
	if state_label == null:
		return
	var canvas := get_node_or_null("HudCanvas")
	if canvas == null or not canvas.has_method("state_line_rect"):
		_place_state_label_fallback()
		return
	var line: Rect2 = canvas.state_line_rect()
	if line.has_area():
		state_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		state_label.clip_text = false
		state_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		state_label.add_theme_constant_override("line_spacing", 0)
		state_label.position = line.position
		state_label.size = line.size
	else:
		_place_state_label_fallback()
	if canvas.has_method("status_plate_alpha"):
		state_label.modulate.a = float(canvas.status_plate_alpha())


func _place_state_label_fallback() -> void:
	if state_label == null:
		return
	var size := state_label.get_theme_font_size("font_size")
	state_label.position.y = 6.0 + CanvasScript.state_line_offset(size)
	state_label.size.y = float(size)


func _resolve_nodes() -> void:
	if action_label == null:
		action_label = get_node_or_null("ActionLabel") as Label
	if state_label == null:
		state_label = get_node_or_null("StateLabel") as Label
	if caption_label == null:
		caption_label = get_node_or_null("CaptionLabel") as Label
	if target_hint == null:
		target_hint = get_node_or_null("TargetHint") as Label
		# The canvas draws the chip, keycap and all; the label keeps the words.
		if target_hint != null:
			target_hint.visible = false
	if duty_label == null:
		duty_label = get_node_or_null("DutyLabel") as Label
		# The canvas draws the checklist; the label keeps the words.
		if duty_label != null:
			duty_label.visible = false
