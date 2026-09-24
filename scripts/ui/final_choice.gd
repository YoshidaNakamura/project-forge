extends CanvasLayer

## The last thing the player decides, and the only place the game has ever
## asked them to do more than record.
##
## Locked choices are shown, not hidden. A door the player can see and cannot
## open is the entire reason a second run means anything; a door they never
## knew about is just content they did not get.

signal choice_committed(choice_id: String)

const INK := UiPalette.INK
const DIM := UiPalette.DIM
const AMBER := UiPalette.COST
const LOCKED := UiPalette.DANGER

var choices: Array = []
var index := 0
var locked_note := ""
## When the player last pressed ENTER at a locked door (ticks, ms): the
## card shakes and its padlock flashes (choice_canvas.gd).
var refused_msec := -100000



## The house frame (studio review, UI-01), its tab amber - the last decision.
func _ready() -> void:
	UiFrame.apply(get_node_or_null("Root/Backdrop") as NinePatchRect, "cost")

func configure(prompt: Dictionary, offered: Array) -> void:
	choices = offered
	index = 0
	locked_note = String(prompt.get("locked_note", ""))
	_set_text("Root/Title", String(prompt.get("title", "END OF SHIFT")))
	_set_text("Root/Body", String(prompt.get("body", "")))
	_set_text("Root/Hint", String(prompt.get("hint", "LEFT / RIGHT to consider   ENTER! to commit")))
	_refresh()


func open() -> void:
	visible = true
	UiMotion.pop(get_node_or_null("Root") as Control)
	_refresh()


func close() -> void:
	visible = false


func current() -> Dictionary:
	if choices.is_empty():
		return {}
	return choices[wrapi(index, 0, choices.size())]


func _refresh() -> void:
	var choice := current()
	if choice.is_empty():
		return
	var is_locked := bool(choice.get("locked", false))

	var counter := "%d of %d" % [wrapi(index, 0, choices.size()) + 1, choices.size()]
	_set_text("Root/Counter", counter)

	var label := get_node_or_null("Root/ChoiceLabel") as Label
	if label != null:
		label.text = String(choice.get("label", ""))
		label.add_theme_color_override("font_color", LOCKED if is_locked else UiPalette.FOCUS)

	_set_text("Root/ChoiceDetail", String(choice.get("detail", "")))

	# The reason is drawn inside the locked card now (choice_canvas.gd); the
	# label keeps the words for anything that reads them.
	var note := get_node_or_null("Root/LockedNote") as Label
	if note != null:
		note.text = locked_note if is_locked else ""
		note.visible = false

	var hint := get_node_or_null("Root/Hint") as Label
	if hint != null:
		hint.add_theme_color_override("font_color", DIM if not is_locked else LOCKED)

	var canvas := get_node_or_null("Root/ChoiceCanvas") as Control
	if canvas != null:
		canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or choices.is_empty():
		return
	if event.is_action_pressed("ui_right"):
		index = wrapi(index + 1, 0, choices.size())
		_refresh()
		_mark_handled()
	elif event.is_action_pressed("ui_left"):
		index = wrapi(index - 1, 0, choices.size())
		_refresh()
		_mark_handled()
	elif event.is_action_pressed("ui_accept"):
		var choice := current()
		# A locked choice refuses rather than resolving. The refusal is the
		# information: you could have had this.
		if not bool(choice.get("locked", false)):
			close()
			choice_committed.emit(String(choice.get("id", "")))
		else:
			refused_msec = Time.get_ticks_msec()
			var canvas := get_node_or_null("Root/ChoiceCanvas") as Control
			if canvas != null:
				canvas.queue_redraw()
		_mark_handled()


func _set_text(path: String, text: String) -> void:
	var label := get_node_or_null(path) as Label
	if label != null:
		label.text = text


func _mark_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
