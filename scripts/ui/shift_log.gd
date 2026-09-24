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

## Who is speaking decides how the entry looks: the player's own record in
## amber, recorded supervisors in cold blue-grey, the cast with their faces
## and their portrait colours, closing cards dim. One glance down the log
## says who said what.
const CAST := {
	"MARA": {"color": "e8ac76", "face": "res://assets/art/portraits/mara_thumb.png"},
	"RASK": {"color": "96d28c", "face": "res://assets/art/portraits/rask_thumb.png"},
	"HOLM": {"color": "80acde", "face": "res://assets/art/portraits/holm_thumb.png"},
}
## Your own lines in the focus white, the cast in their tab colours
## (UiPalette.SPEAKER_*): amber is the cost's alone (studio review, UI-01).
const OWN_COLOR := "edf2f7"
const RECORDED_COLOR := "7f9db3"
const QUIET_COLOR := "59667a"
const WIDE_FONT := "res://assets/fonts/forge_pixel_wide.tres"

var entries: Array = []



## The house frame (studio review, UI-01), its tab cyan - the log: reading is free.
func _ready() -> void:
	UiFrame.apply(get_node_or_null("Root/Backdrop") as NinePatchRect, "free")

func configure(chapter_title: String, transcript: Array) -> void:
	entries = transcript
	var title := get_node_or_null("Root/Title") as Label
	if title != null:
		title.text = "SHIFT LOG — %s" % chapter_title.to_upper() if not chapter_title.is_empty() else "SHIFT LOG"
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
		blocks.append(_entry(speaker, text))
	if blocks.is_empty():
		body.text = "[color=#%s]Nothing has been said this shift.[/color]" % SPEAKER_COLOR
	else:
		body.text = "

".join(blocks)


## One entry: a marker (a face for the cast), the speaker in tracked caps, and
## the words indented under it. The raw words stay intact - the log is a
## record, and the tests read it as one.
func _entry(speaker: String, text: String) -> String:
	var body := "[indent][color=#%s]%s[/color][/indent]" % [BODY_COLOR, text]
	if speaker.is_empty():
		return body
	var head := speaker.to_upper()
	var color := QUIET_COLOR
	var marker := "·"
	for key in CAST:
		if head.contains(key):
			var spec: Dictionary = CAST[key]
			color = String(spec["color"])
			marker = "[img=24x24]%s[/img]" % String(spec["face"]) if ResourceLoader.exists(String(spec["face"])) else "▸"
			break
	if head == "SHIFT LOG":
		color = OWN_COLOR
		marker = "▸"
	elif head.contains("RECORDED"):
		color = RECORDED_COLOR
		marker = "·"
	var name := "[font=%s]%s[/font]" % [WIDE_FONT, head] if ResourceLoader.exists(WIDE_FONT) else head
	return "[color=#%s]%s  %s[/color]
%s" % [color, marker, name, body]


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
