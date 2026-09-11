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

const SPEAKER_COLOR := "6f96ab"
const BODY_COLOR := "e0e6ec"

var entries: Array = []


func configure(chapter_title: String, transcript: Array) -> void:
	entries = transcript
	var title := get_node_or_null("Root/Title") as Label
	if title != null:
		title.text = "SHIFT LOG — %s" % chapter_title.to_upper() if not chapter_title.is_empty() else "SHIFT LOG"
	var body := get_node_or_null("Root/Body") as RichTextLabel
	if body == null:
		return
	var lines: Array[String] = []
	for entry in transcript:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var speaker := String((entry as Dictionary).get("speaker", ""))
		var text := String((entry as Dictionary).get("body", ""))
		if text.is_empty():
			continue
		if speaker.is_empty():
			lines.append("[color=#%s]%s[/color]" % [BODY_COLOR, text])
		else:
			lines.append("[color=#%s]%s[/color]\n[color=#%s]%s[/color]" % [
				SPEAKER_COLOR, speaker, BODY_COLOR, text,
			])
	if lines.is_empty():
		body.text = "[color=#%s]Nothing has been said this shift.[/color]" % SPEAKER_COLOR
	else:
		body.text = "\n\n".join(lines)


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
	return key != null and key.pressed and not key.echo and key.keycode == KEY_L


func _mark_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
