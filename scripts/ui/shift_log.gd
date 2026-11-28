extends CanvasLayer

## Everything the shift has said so far, readable twice.
##
## This is a game made of text, and until now every line of it was one
## keypress from gone - a briefing skimmed too fast, an NPC line dismissed by
## reflex, a shift-log entry lost under the card that followed it. For a
## mystery, that is not a papercut: the player is supposed to be allowed to
## re-read the evidence of their own shift.
##
## Reading the log is free, like all reading. It never advances time.

signal closed

const DialoguePanel := preload("res://scripts/ui/dialogue_panel.gd")

## Who is speaking decides how the entry looks (studio review round 2,
## R2-08): the cast by their faces and their names as the dialogue's tab
## writes them (Mara's in INK - her colour sits by the cost's amber); every
## other heading in DIM tracked caps. The shift's own record is headed by
## what it found (the evidence's title) or the fitting it was about; with
## neither, a DIM marker alone. Bodies in INK, ENTRY_GAP canvas px apart.
const FACES := {
	"MARA": "res://assets/art/portraits/mara_thumb.png",
	"RASK": "res://assets/art/portraits/rask_thumb.png",
	"HOLM": "res://assets/art/portraits/holm_thumb.png",
}
const WIDE_FONT := "res://assets/fonts/forge_pixel_wide.tres"
const ENTRY_GAP := 6
## The scrollbar, drawn on whole canvas px over the RichTextLabel's own bar
## (which still scrolls, but no longer draws its rounded grey grabber): a
## one-pixel FAINT track and a SCROLL_W grabber in the panels' lit steel
## with a HEAD top.
const SCROLL_W := 4.0
const SCROLL_MIN := 8.0
const SCROLL_GRAB := Color(0.3216, 0.4, 0.5176)

var entries: Array = []


func _ready() -> void:
	UiFrame.apply(get_node_or_null("Root/Backdrop") as NinePatchRect)
	_dress_scrollbar()
	_reword()


## The words the scene authored, in the current language: the key hint's
## words (its keys stay), read by the keycap row beside it.
func _reword() -> void:
	var hint := get_node_or_null("Root/Hint") as Label
	if hint != null:
		hint.text = tr("UP / DOWN scroll · L or ESC close · ~reading is free")


## `headings` maps a record's words to what it was about (Main's
## _log_headings): looked up at render time, so the transcript - and the
## save - stay as they are.
func configure(chapter_title: String, transcript: Array, headings: Dictionary = {}) -> void:
	entries = transcript
	var title := get_node_or_null("Root/Title") as Label
	if title != null:
		title.text = tr("SHIFT LOG — %s") % chapter_title.to_upper() if not chapter_title.is_empty() else tr("SHIFT LOG")
	_reword()
	var body := get_node_or_null("Root/Body") as RichTextLabel
	if body == null:
		return
	var blocks: Array[String] = []
	for entry in transcript:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var speaker := String((entry as Dictionary).get("speaker", ""))
		var text := String((entry as Dictionary).get("body", ""))
		if text.is_empty():
			continue
		blocks.append(_entry(speaker, text, String(headings.get(text, ""))))
	body.add_theme_constant_override("paragraph_separation", 0)
	body.add_theme_constant_override("line_separation", 0)
	if blocks.is_empty():
		body.text = "[color=#%s]%s[/color]" % [_hex(UiPalette.DIM), tr("Nothing has been said this shift.")]
	else:
		body.text = ("\n[font_size=%d] [/font_size]\n" % ENTRY_GAP).join(blocks)


## One entry: a marker (a face for the cast), the heading, and the words
## indented under it. The raw words stay intact - the log is a record, and
## the tests read it as one.
func _entry(speaker: String, text: String, found: String) -> String:
	var body := "[indent][color=#%s]%s[/color][/indent]" % [_hex(UiPalette.INK), text]
	if speaker.is_empty():
		return body
	var head := speaker.to_upper()
	var dim := _hex(UiPalette.DIM)
	for key in FACES:
		if head.contains(key):
			var face := String(FACES[key])
			var marker := "[img=24x24]%s[/img]" % face if ResourceLoader.exists(face) else "▸"
			return "%s  [color=#%s]%s[/color]\n%s" % [
				marker, _hex(DialoguePanel.speaker_name_color(head)), _tracked(head), body]
	if head == "SHIFT LOG":
		if found.is_empty():
			return "[color=#%s]▸[/color]\n%s" % [dim, body]
		return "[color=#%s]▸  %s[/color]\n%s" % [dim, _tracked(found.to_upper()), body]
	# A heading the game writes itself: speaker name translated as given, then
	# capped; game headings whose catalogue key is capitals keep tr(head).
	var as_given: String = tr(speaker)
	var caps: String = tr(head) if as_given == speaker else as_given.to_upper()
	return "[color=#%s]·  %s[/color]\n%s" % [dim, _tracked(caps), body]


## Tracked caps: the wide cut of the house face.
static func _tracked(caps: String) -> String:
	return "[font=%s]%s[/font]" % [WIDE_FONT, caps] if ResourceLoader.exists(WIDE_FONT) else caps


static func _hex(colour: Color) -> String:
	return colour.to_html(false)


func _dress_scrollbar() -> void:
	var body := get_node_or_null("Root/Body") as RichTextLabel
	if body == null:
		return
	var bar := body.get_v_scroll_bar()
	if bar == null:
		return
	bar.modulate = Color(1, 1, 1, 0)
	var mark := Control.new()
	mark.name = "ScrollMark"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.get_parent().add_child(mark)
	mark.draw.connect(func() -> void: _draw_scrollbar(mark, body, bar))
	bar.changed.connect(mark.queue_redraw)
	bar.value_changed.connect(func(_value: float) -> void: mark.queue_redraw())
	bar.visibility_changed.connect(mark.queue_redraw)


func _draw_scrollbar(mark: Control, body: RichTextLabel, bar: VScrollBar) -> void:
	var span := bar.max_value - bar.min_value
	if not bar.visible or span <= bar.page:
		return
	var area := Rect2(body.position + bar.position, bar.size)
	var x := floorf(area.position.x + (area.size.x - SCROLL_W) / 2.0)
	var top := floorf(area.position.y)
	var height := floorf(area.size.y)
	mark.draw_rect(Rect2(x + 1.0, top, 1.0, height), UiPalette.FAINT)
	var grab_h := clampf(roundf(height * bar.page / span), SCROLL_MIN, height)
	var t := clampf((bar.value - bar.min_value) / maxf(1.0, span - bar.page), 0.0, 1.0)
	var y := top + floorf((height - grab_h) * t)
	mark.draw_rect(Rect2(x, y, SCROLL_W, grab_h), SCROLL_GRAB)
	mark.draw_rect(Rect2(x, y, SCROLL_W, 1.0), UiPalette.HEAD)
	_draw_edge_fades(mark, body, edge_fades(bar.value - bar.min_value, bar.page, span))


## Whether the reading window cuts text above or below it. Kept separate
## from the draw call so the two edge states stay covered headlessly.
static func edge_fades(value: float, page: float, content: float) -> Dictionary:
	return {
		"top": value > 0.0,
		"bottom": value + page < content,
	}


## Four pixel rows of the panel colour fade a clipped sentence into the
## record's edge. No covered edge means no fade at all.
func _draw_edge_fades(mark: Control, body: RichTextLabel, edges: Dictionary) -> void:
	var area := Rect2(body.position, body.size)
	const ROWS := 4
	if bool(edges.get("top", false)):
		for row in ROWS:
			mark.draw_rect(Rect2(area.position + Vector2(0, row), Vector2(area.size.x, 1)),
				Color(UiPalette.PANEL, 0.85 - row * 0.2))
	if bool(edges.get("bottom", false)):
		for row in ROWS:
			mark.draw_rect(Rect2(area.position + Vector2(0, area.size.y - 1 - row), Vector2(area.size.x, 1)),
				Color(UiPalette.PANEL, 0.85 - row * 0.2))


func open() -> void:
	visible = true
	UiMotion.pop(get_node_or_null("Root") as Control)
	# The newest line is why the player opened this; start at the bottom the
	# way a paper log falls open at the last page written.
	var body := get_node_or_null("Root/Body") as RichTextLabel
	if body != null:
		body.scroll_to_line(body.get_line_count())


func close() -> void:
	visible = false
	UiMotion.closed(self)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or _is_log_key(event):
		close()
		_mark_handled()
		return
	var body := get_node_or_null("Root/Body") as RichTextLabel
	if body == null:
		return
	var bar := body.get_v_scroll_bar()
	if bar == null:
		return
	if event.is_action_pressed("ui_down"):
		bar.value += 48
		_mark_handled()
	elif event.is_action_pressed("ui_up"):
		bar.value -= 48
		_mark_handled()


func _is_log_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_L:
		return true
	return event.is_action_pressed("shift_log")


func _mark_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
