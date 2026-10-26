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
## The keys (studio review round 2, R2-09): considering is free; ENTER spends
## the run on an open door and is struck out, FAINT, on the locked one - no
## amber on screen while a door is shut.
const HINT_OPEN := "LEFT/RIGHT~ consider · ENTER! commit"  # i18n
const HINT_LOCKED := "LEFT/RIGHT~ consider · ENTER# locked"  # i18n
## The keys' sounds (studio review round 3, R3-10), at sfx_levels.json's
## gains: a move, the locked door's refusal, and the decision's heavy
## stamp - the last thing the run spends.
const MOVE_CUE := "res://assets/audio/ui_move.wav"
const REFUSE_CUE := "res://assets/audio/ui_refuse.wav"
const COMMIT_CUE := "res://assets/audio/commit_heavy.wav"
## The cards' geometry is choice_canvas.gd's; the hit test reads it there
## rather than keeping a second copy of the numbers (QA, 21/10).
const ChoiceCanvas := preload("res://scripts/ui/choice_canvas.gd")

var choices: Array = []
var index := 0
var locked_note := ""
var _hint_open := HINT_OPEN
var _hint_locked := HINT_LOCKED
## When the player last pressed ENTER at a locked door (ticks, ms): the
## card shakes and its padlock flashes (choice_canvas.gd).
var refused_msec := -100000



func _ready() -> void:
	UiFrame.apply(get_node_or_null("Root/Backdrop") as NinePatchRect)

func configure(prompt: Dictionary, offered: Array) -> void:
	choices = offered
	index = 0
	locked_note = String(prompt.get("locked_note", ""))
	_set_text("Root/Title", String(prompt.get("title", tr("END OF SHIFT"))))
	_set_text("Root/Body", String(prompt.get("body", "")))
	_hint_open = String(prompt.get("hint", tr(HINT_OPEN)))
	_hint_locked = String(prompt.get("hint_locked", tr(HINT_LOCKED)))
	_set_text("Root/Hint", _hint_open)
	_refresh()


## ENTER at the closing card must not commit an ending on the screen that
## replaces it (round 2 sign-off): no key, pad button or click is taken for
## OPEN_GUARD_MS. (Actions sent by code - the tests - are not keys.)
const OPEN_GUARD_MS := 350
var _opened_msec := -100000


func open() -> void:
	_opened_msec = Time.get_ticks_msec()
	visible = true
	UiMotion.pop(get_node_or_null("Root") as Control)
	_refresh()


func close() -> void:
	visible = false


func current() -> Dictionary:
	if choices.is_empty():
		return {}
	return choices[wrapi(index, 0, choices.size())]


## The card under a point in viewport coordinates - what a mouse event
## carries - or -1 (QA, 21/10): the canvas's own rects, so the hit area is the
## drawn card. Out of the tree the anchors have not sized it, so 640x360 stands.
func card_at(point: Vector2) -> int:
	if choices.is_empty():
		return -1
	var canvas := get_node_or_null("Root/ChoiceCanvas") as Control
	if canvas == null:
		return -1
	var total := canvas.size.x
	if total <= 0.0:
		total = 640.0
	var local := point - (canvas.global_position if canvas.is_inside_tree() else canvas.position)
	# All four cards stand in one high row: a point above or below it is no
	# card before any text has to be measured.
	if local.y < ChoiceCanvas.ROW_TOP or local.y >= ChoiceCanvas.ROW_BOTTOM_MAX:
		return -1
	var rects := ChoiceCanvas.card_rects(canvas.get_theme_default_font(), choices, locked_note, total)
	for i in rects.size():
		if rects[i].has_point(local):
			return i
	return -1


func _refresh() -> void:
	var choice := current()
	if choice.is_empty():
		return
	var is_locked := bool(choice.get("locked", false))

	var counter := tr("%d of %d") % [wrapi(index, 0, choices.size()) + 1, choices.size()]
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
		hint.text = _hint_locked if is_locked else _hint_open
		hint.add_theme_color_override("font_color", DIM)

	var canvas := get_node_or_null("Root/ChoiceCanvas") as Control
	if canvas != null:
		canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if take(event):
		_mark_handled()


## Act on the event if it is the decision's - and while the decision is up,
## every key, pad press and mouse button is: R, SELECT, the digits, L, B, ESC,
## nothing reaches the run-level keys under it (R3-02). True when it was taken.
func take(event: InputEvent) -> bool:
	if not visible:
		return false
	# Every button is the decision's while it is up (QA, 21/10): nothing under
	# the panel hears the click. The left one on a card considers or commits
	# it; hover is not a click and moves nothing.
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_click_at(click.position)
		return true
	if choices.is_empty():
		return false
	var numbered := _digit_of(event)
	if event.is_action_pressed("ui_right"):
		index = wrapi(index + 1, 0, choices.size())
		_refresh()
		UiMotion.cue(self, MOVE_CUE, -8.0)
	elif event.is_action_pressed("ui_left"):
		index = wrapi(index - 1, 0, choices.size())
		_refresh()
		UiMotion.cue(self, MOVE_CUE, -8.0)
	elif numbered > 0:
		# The cards are numbered; a digit picks its card (R3-02: on a replay
		# run, 2 at the card numbered 2 fell through to Main's replay keys and
		# wiped the run).
		if numbered <= choices.size():
			index = numbered - 1
			_refresh()
			UiMotion.cue(self, MOVE_CUE, -8.0)
	elif event.is_action_pressed("ui_accept", false, true):
		if not event is InputEventAction and Time.get_ticks_msec() - _opened_msec < OPEN_GUARD_MS:
			return true
		_commit()
	elif not _is_press(event):
		return false
	return true


## A left click: the card under it, when it is not the one considered, is
## considered for free as an arrow does; the one already considered is ENTER,
## through the same commit - guard, refusal and all (QA, 21/10).
func _click_at(point: Vector2) -> void:
	var card := card_at(point)
	if card < 0:
		return
	if card != wrapi(index, 0, choices.size()):
		index = card
		_refresh()
		UiMotion.cue(self, MOVE_CUE, -8.0)
		return
	if Time.get_ticks_msec() - _opened_msec < OPEN_GUARD_MS:
		return
	_commit()


## What ENTER does, and what a click on the considered card does too.
func _commit() -> void:
	var choice := current()
	# A locked choice refuses rather than resolving. The refusal is the
	# information: you could have had this.
	if not bool(choice.get("locked", false)):
		UiMotion.cue(self, COMMIT_CUE, 0.0)
		close()
		choice_committed.emit(String(choice.get("id", "")))
	else:
		refused_msec = Time.get_ticks_msec()
		UiMotion.cue(self, REFUSE_CUE, -8.0)
		var canvas := get_node_or_null("Root/ChoiceCanvas") as Control
		if canvas != null:
			canvas.queue_redraw()


## The card a digit names - the top row's 1-4 or the keypad's - or 0.
func _digit_of(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return 0
	for first in [KEY_1, KEY_KP_1]:
		var numbered := int(key.keycode) - int(first) + 1
		if numbered >= 1 and numbered <= 4:
			return numbered
	return 0


## A key or a pad button going down.
func _is_press(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.pressed
	var button := event as InputEventJoypadButton
	return button != null and button.pressed


func _set_text(path: String, text: String) -> void:
	var label := get_node_or_null(path) as Label
	if label != null:
		label.text = text


func _mark_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
