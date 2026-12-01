extends CanvasLayer

## Escape, in a game that had no escape.
##
## Before this there was no way to stop, no way to turn the sound down, and no
## way to find out what the keys were once the briefing had scrolled past. Those
## are not features a paying player asks for; they are the things whose absence
## makes a game feel like a student project.
##
## A CanvasLayer above every other layer, and it processes while the tree is
## paused - which is the whole point, since Main stops receiving input the
## moment the pause takes hold. It asks Main to pause and resume; it does not
## reach for the tree itself.

signal resume_requested
## O, or a click on the form words, opens the feedback form. The menu stays.
signal form_requested
signal restart_requested
## Q: the shift is saved where it stands and the game goes to its title.
signal title_requested
## Fired after the text-size step changes, so Main can restyle the surfaces.
signal camera_changed
signal text_scale_changed
## Fired after CAPTIONS is switched, so Main can tell the HUD.
signal captions_changed
## Fired after LANGUAGE is stepped, so Main can re-word the open surfaces.
signal language_changed

const SettingsService := preload("res://scripts/app/settings_service.gd")
const PauseCanvas := preload("res://scripts/ui/pause_canvas.gd")

# 22, not 26: eight rows (three buses, display, language, camera, captions,
# text size) fill the 176-px tray exactly. The portal build has seven rows
# (no DISPLAY).
const ROW_HEIGHT := 22

## The line under the rows: the keys, then what the chosen row is for. The
## round 2 sign-off found WINDOW / FILL / CRISP read as three names for one
## thing; the row now says what sets them apart. The line is anchored at the
## rows' label column, so the keys stay put while the words change.
const ROWS_KEYS := "UP / DOWN to choose · LEFT / RIGHT to set"  # i18n
const ROW_NOTES := {
	"Master": "every sound at once",  # i18n
	"Music": "the score, still playing while you set it",  # i18n
	"SFX": "the cues: time spent, clues, alarms, menus",  # i18n
	"display": "full screen: FILL stretches to the edges, CRISP stays sharp",  # i18n
	"language": "the words on screen; the story's own from the next shift",  # i18n
	"camera": "STEADY holds the camera, the lights and the machines still",  # i18n
	"captions": "the alarms and the cues, written on screen",  # i18n
	"text": "the size of the dialogue and the status text",  # i18n
}
## The stepped rows' names, by kind, in display order under the buses.
const ROW_LABELS := {
	"display": "DISPLAY",  # i18n
	"language": "LANGUAGE",  # i18n
	"camera": "CAMERA",  # i18n
	"captions": "CAPTIONS",  # i18n
	"text": "TEXT SIZE",  # i18n
}
const TRACK_WIDTH := 210
const BAR_HEIGHT := 8
## The keys' sounds (studio review round 3, R3-10), at sfx_levels.json's
## gains: a row move and every value nudge - after the nudge, so the SFX
## row can be judged by ear - and the R that arms a new game. The one-shot
## players inherit this layer's PROCESS_MODE_ALWAYS (pause_menu.tscn), so
## they sound while the world is stopped.
const MOVE_CUE := "res://assets/audio/ui_move.wav"
const ARM_CUE := "res://assets/audio/ui_arm.wav"

const INK := UiPalette.INK
const DIM := UiPalette.DIM
const AMBER := UiPalette.COST
const TRACK := Color(0.15, 0.19, 0.23)

var settings
var selected := 0
## A new game erases the record, so R asks twice (studio review, R2-10): the
## first press arms it for ERASE_WINDOW_MS - the footer says so - and only a
## second R inside that window starts over. Any other key disarms it, and
## the game stays paused.
const ERASE_WINDOW_MS := 3000
var _erase_until := 0

var _rows: Array = []



## The house frame (studio review, UI-01), its tab cyan - the pause: time holds.
func _ready() -> void:
	UiFrame.apply(get_node_or_null("Root/Backdrop") as NinePatchRect)

func configure(settings_service) -> void:
	settings = settings_service
	_build_rows()
	_refresh()


## Opening and closing only move the view. Whether the world is stopped is
## Main's business - it owns the tree, it owns the player, and a menu that
## reaches out to pause the game is a menu that cannot be tested without one.
## True while the menu is open over the title as SETTINGS.
var from_title := false
## FP1, stamped by Main before every open. Empty draws nothing.
var progress_code: String = "":
	set(value):
		if progress_code == value:
			return
		progress_code = value
		if is_node_ready():
			_redraw_canvas()


## The last finished run's FRG code, stamped by Main before every open; empty draws nothing.
var completion_code: String = "":
	set(value):
		if completion_code == value:
			return
		completion_code = value
		if is_node_ready():
			_redraw_canvas()


## The form tab did not open. The footer says so until the menu is opened again.
var form_blocked: bool = false:
	set(value):
		if form_blocked == value:
			return
		form_blocked = value
		if is_node_ready():
			_redraw_canvas()


## The code line and the note under the title, in the 640x360 frame.
## Empty when no code is set.
func progress_rects() -> Array:
	var canvas := get_node_or_null("Root/PauseCanvas")
	if canvas != null and canvas.has_method("progress_rects"):
		return canvas.progress_rects()
	return []


## The completion-code line, in the 640x360 frame. Empty when none is drawn.
func completion_rects() -> Array:
	var canvas := get_node_or_null("Root/PauseCanvas")
	if canvas != null and canvas.has_method("completion_rects"):
		return canvas.completion_rects()
	return []


## The completion line as drawn. "" when none is drawn.
func completion_line() -> String:
	var canvas := get_node_or_null("Root/PauseCanvas")
	if canvas != null and canvas.has_method("completion_line"):
		return String(canvas.completion_line())
	return ""


## The hint under the code, as the canvas draws it now. "" when no progress
## code is set, so a menu with nothing to note does not invent a line.
func progress_hint() -> String:
	if progress_code.is_empty():
		return ""
	var canvas := get_node_or_null("Root/PauseCanvas")
	if canvas != null and canvas.has_method("progress_hint"):
		return String(canvas.progress_hint())
	return ""


func open(title_mode := false) -> void:
	from_title = title_mode
	form_blocked = false
	var heading := get_node_or_null("Root/Title") as Label
	if heading != null:
		heading.text = tr("SETTINGS") if title_mode else tr("SHIFT PAUSED")
	_shade_title(title_mode)
	visible = true
	UiMotion.pop(get_node_or_null("Root") as Control)
	selected = 0
	_refresh()


## Over the title the plate's see-through middle showed the wordmark and the
## title's own menu through the settings - two menus read at once. There it
## sits on a near-black shade; paused mid-shift the room stays visible under it.
func _shade_title(title_mode: bool) -> void:
	var host := get_node_or_null("Root") as Control
	if host == null:
		return
	var shade := host.get_node_or_null("TitleShade") as ColorRect
	if shade == null:
		shade = ColorRect.new()
		shade.name = "TitleShade"
		shade.color = Color(0.02, 0.03, 0.05, 0.88)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.position = Vector2.ZERO
		shade.size = Vector2(640, 360)
		host.add_child(shade)
		host.move_child(shade, 0)
	shade.visible = title_mode


func close() -> void:
	visible = false
	_erase_until = 0
	UiMotion.closed(self)


## Whether a first R is waiting for its second.
func erase_armed() -> bool:
	return _erase_until > 0 and Time.get_ticks_msec() < _erase_until


func _process(_delta: float) -> void:
	# The window closes by itself: the footer goes back to how it was.
	if _erase_until > 0 and not erase_armed():
		_erase_until = 0
		_redraw_canvas()


func _redraw_canvas() -> void:
	var canvas := get_node_or_null("Root/PauseCanvas") as Control
	if canvas != null:
		canvas.queue_redraw()


func _build_rows() -> void:
	var host := get_node_or_null("Root/Rows") as Control
	if host == null or settings == null or not _rows.is_empty():
		return
	# Built in code rather than authored as sixteen nodes in the scene: the rows
	# are a function of the bus list, and two places to edit that list is one too
	# many.
	var buses: Array = settings.BUSES
	for index in buses.size():
		var entry: Dictionary = buses[index]
		var top: int = index * ROW_HEIGHT

		var name_label := Label.new()
		name_label.text = tr(String(entry["label"]))
		name_label.position = Vector2(28, top)
		name_label.size = Vector2(120, 22)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 12)
		host.add_child(name_label)

		var track := ColorRect.new()
		track.color = TRACK
		track.position = Vector2(156, top + 7)
		track.size = Vector2(TRACK_WIDTH, BAR_HEIGHT)
		track.visible = false
		host.add_child(track)

		var fill := ColorRect.new()
		fill.color = UiPalette.FOCUS
		fill.position = Vector2(156, top + 7)
		fill.size = Vector2(TRACK_WIDTH, BAR_HEIGHT)
		fill.visible = false
		host.add_child(fill)

		var value_label := Label.new()
		value_label.position = Vector2(378, top)
		value_label.size = Vector2(60, 22)
		value_label.add_theme_font_size_override("font_size", 12)
		value_label.visible = false
		host.add_child(value_label)

		var cursor := Label.new()
		cursor.text = "▸"
		cursor.position = Vector2(10, top)
		cursor.size = Vector2(16, 22)
		cursor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cursor.add_theme_font_size_override("font_size", 12)
		host.add_child(cursor)

		_rows.append({
			"kind": "bus",
			"bus": String(entry["bus"]),
			"label": String(entry["label"]),
			"name": name_label,
			"fill": fill,
			"value": value_label,
			"cursor": cursor,
		})
	var at := buses.size()
	# The portal draws its own full screen, so this build has no DISPLAY row.
	var kinds: Array[String] = []
	if not SettingsService.portal_build():
		kinds.append("display")
	kinds.append("language")
	kinds.append("camera")
	kinds.append("captions")
	kinds.append("text")
	for kind in kinds:
		_rows.append(_build_stepper_row(host, at, String(ROW_LABELS[kind]), kind))
		at += 1


## A row for a stepped value rather than a bus: same furniture, its fill
## drawn from the step position instead of a volume.
func _build_stepper_row(host: Control, index: int, label_text: String, kind := "text") -> Dictionary:
	var top: int = index * ROW_HEIGHT

	var name_label := Label.new()
	name_label.text = tr(label_text)
	name_label.position = Vector2(28, top)
	name_label.size = Vector2(120, 22)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 12)
	host.add_child(name_label)

	var track := ColorRect.new()
	track.color = TRACK
	track.position = Vector2(156, top + 7)
	track.size = Vector2(TRACK_WIDTH, BAR_HEIGHT)
	track.visible = false
	host.add_child(track)

	var fill := ColorRect.new()
	fill.color = UiPalette.FOCUS
	fill.position = Vector2(156, top + 7)
	fill.size = Vector2(TRACK_WIDTH, BAR_HEIGHT)
	fill.visible = false
	host.add_child(fill)

	var value_label := Label.new()
	value_label.position = Vector2(378, top)
	value_label.size = Vector2(60, 22)
	value_label.add_theme_font_size_override("font_size", 12)
	value_label.visible = false
	host.add_child(value_label)

	var cursor := Label.new()
	cursor.text = "▸"
	cursor.position = Vector2(10, top)
	cursor.size = Vector2(16, 22)
	cursor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cursor.add_theme_font_size_override("font_size", 12)
	host.add_child(cursor)

	return {
		"kind": kind,
		"label": label_text,
		"name": name_label,
		"fill": fill,
		"value": value_label,
		"cursor": cursor,
	}


func _refresh() -> void:
	if settings == null:
		return
	for index in _rows.size():
		var row: Dictionary = _rows[index]
		var value: float
		if String(row.get("kind", "bus")) == "text":
			var scales: Array = settings.TEXT_SCALES
			var lowest: float = float(scales[0])
			var span: float = float(scales[scales.size() - 1]) - lowest
			value = (settings.text_scale() - lowest) / span if span > 0.0 else 1.0
		elif String(row.get("kind", "bus")) == "display":
			value = float(settings.DISPLAY_MODES.find(settings.display_mode())) / 2.0
		elif String(row.get("kind", "bus")) == "language":
			var codes: Array = settings.available_codes()
			value = float(maxi(0, codes.find(_shown_language()))) / float(maxi(1, codes.size() - 1))
		elif String(row.get("kind", "bus")) == "camera":
			value = 1.0 if settings.steady_camera() else 0.0
		elif String(row.get("kind", "bus")) == "captions":
			value = 0.0 if settings.captions() else 1.0
		else:
			value = settings.volume(String(row["bus"]))
		var chosen := index == selected
		(row["fill"] as ColorRect).size = Vector2(maxf(1.0, TRACK_WIDTH * value), BAR_HEIGHT)
		(row["fill"] as ColorRect).color = UiPalette.FOCUS if chosen else DIM
		if String(row.get("kind", "bus")) == "text":
			(row["value"] as Label).text = "%d%%" % int(round(settings.text_scale() * 100.0))
		elif String(row.get("kind", "bus")) == "display":
			(row["value"] as Label).text = tr(settings.display_mode().to_upper())
		elif String(row.get("kind", "bus")) == "language":
			(row["value"] as Label).text = settings.native_name(_shown_language())
		elif String(row.get("kind", "bus")) == "camera":
			(row["value"] as Label).text = tr("STEADY") if settings.steady_camera() else tr("MOVING")
		elif String(row.get("kind", "bus")) == "captions":
			(row["value"] as Label).text = tr("ON") if settings.captions() else tr("OFF")
		else:
			(row["value"] as Label).text = "%d%%" % int(round(value * 100.0))
		(row["value"] as Label).add_theme_color_override("font_color", INK if chosen else DIM)
		(row["name"] as Label).add_theme_color_override("font_color", INK if chosen else DIM)
		(row["cursor"] as Label).visible = chosen
	var hint := get_node_or_null("Root/RowsHint") as Label
	if hint != null and selected >= 0 and selected < _rows.size():
		var chosen_row: Dictionary = _rows[selected]
		var kind := String(chosen_row.get("kind", "bus"))
		var note := String(ROW_NOTES.get(String(chosen_row.get("bus", "")) if kind == "bus" else kind, ""))
		hint.text = tr(ROWS_KEYS) if note.is_empty() else "%s · %s" % [tr(ROWS_KEYS), tr(note)]
	var canvas := get_node_or_null("Root/PauseCanvas") as Control
	if canvas != null:
		canvas.queue_redraw()


## True when `point` (the same coordinates row_at takes) lies on the footer's
## first left pair — ESC and its words — while the menu is open. That pair is
## "resume shift" in play, "keep it" while R is armed, and "back" over the
## title. False for the other pairs, the rows, and while the menu is hidden.
func resume_at(point: Vector2) -> bool:
	if not visible:
		return false
	var canvas := get_node_or_null("Root/PauseCanvas")
	if canvas == null or not canvas.has_method("resume_pair_rect"):
		return false
	var rect: Rect2 = canvas.resume_pair_rect()
	return rect.has_area() and rect.has_point(point)


## True when `point` lies on the footer's form pair while the menu is open.
## False when that pair is not drawn.
func form_at(point: Vector2) -> bool:
	if not visible:
		return false
	var canvas := get_node_or_null("Root/PauseCanvas")
	if canvas == null or not canvas.has_method("form_pair_rect"):
		return false
	var rect: Rect2 = canvas.form_pair_rect()
	return rect.has_area() and rect.has_point(point)


## The form segment for the footer. Empty on the portal build (no progress
## code), on a pad, and while a new game is armed — a pad press would not
## open a tab, and an armed R is asking a different question.
func form_pair_text() -> String:
	if progress_code.is_empty() or InputGlyphs.pad or erase_armed():
		return ""
	if form_blocked:
		return tr(PauseCanvas.FORM_BLOCKED)
	return tr(PauseCanvas.FORM_KEY)


## A web player's first move is a click, and the title answers one; the
## settings did not (round 4, R4-13). Taken in _input, ahead of the GUI: the
## plate's controls would otherwise swallow the click, and over the title a
## click that got through would reach the title's own menu. A left click
## chooses the row under it and, on its track, sets it there; a right click
## goes back, as ESC does. A click while R is armed only disarms it. A left
## click on the footer's ESC pair resumes, as ESC does.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if not visible or settings == null or click == null or not click.pressed:
		return
	if click.button_index != MOUSE_BUTTON_LEFT and click.button_index != MOUSE_BUTTON_RIGHT:
		return
	_mark_handled()
	if erase_armed():
		_erase_until = 0
		_redraw_canvas()
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		close()
		resume_requested.emit()
		return
	if click.button_index == MOUSE_BUTTON_LEFT and form_at(click.position):
		form_requested.emit()
		return
	if click.button_index == MOUSE_BUTTON_LEFT and resume_at(click.position):
		close()
		resume_requested.emit()
		return
	var row := row_at(click.position)
	if row < 0:
		return
	if row != selected:
		selected = row
		_refresh()
		UiMotion.cue(self, MOVE_CUE, -8.0)
	var at := track_fraction(click.position)
	if at >= 0.0:
		_set_at(at)


## Which row a point in the menu layer's coordinates is over, or -1: the same
## geometry _build_rows lays out, label to value, ROW_HEIGHT apart.
func row_at(point: Vector2) -> int:
	var local := point - _rows_origin()
	if local.x < 0.0 or local.x > 440.0 or local.y < 0.0:
		return -1
	var index := int(local.y / ROW_HEIGHT)
	return index if index < _rows.size() else -1


## Where along a row's track a point lies, 0 to 1, or -1 off the track. A
## little slack either side, so the ends are easy to hit.
func track_fraction(point: Vector2) -> float:
	var local := point - _rows_origin()
	if local.x < 150.0 or local.x > 156.0 + TRACK_WIDTH + 6.0:
		return -1.0
	return clampf((local.x - 156.0) / TRACK_WIDTH, 0.0, 1.0)


func _rows_origin() -> Vector2:
	var host := get_node_or_null("Root/Rows") as Control
	if host == null:
		return Vector2.ZERO
	if host.is_inside_tree():
		return host.global_position
	var root := get_node_or_null("Root") as Control
	return host.position + (root.position if root != null else Vector2.ZERO)


## Sets the chosen row to the point at `at` along its track: a volume to the
## nearest step, a stepped row to the step whose part of the track it is.
## The same signals and the same save as a key's nudge.
func _set_at(at: float) -> void:
	if selected < 0 or selected >= _rows.size():
		return
	var row: Dictionary = _rows[selected]
	var kind := String(row.get("kind", "bus"))
	if kind == "text":
		var scales: Array = settings.TEXT_SCALES
		settings.set_text_scale(float(scales[int(round(at * (scales.size() - 1)))]))
		text_scale_changed.emit()
	elif kind == "language":
		var codes: Array = settings.available_codes()
		_set_language(String(codes[int(round(at * (codes.size() - 1)))]))
	elif kind == "display":
		var modes: Array = settings.DISPLAY_MODES
		settings.set_display_mode(String(modes[int(round(at * (modes.size() - 1)))]))
	elif kind == "camera":
		settings.set_steady_camera(at >= 0.5)
		camera_changed.emit()
	elif kind == "captions":
		# ON sits left, as on the keys.
		settings.set_captions(at < 0.5)
		captions_changed.emit()
	else:
		settings.set_volume(String(row["bus"]), snappedf(at, settings.STEP))
	settings.save_settings()
	_refresh()
	UiMotion.cue(self, MOVE_CUE, -8.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or settings == null:
		return
	if erase_armed() and _is_press(event):
		# The second R starts over; anything else keeps the record.
		var again := _is_restart_key(event)
		_erase_until = 0
		_redraw_canvas()
		if again:
			close()
			restart_requested.emit()
		_mark_handled()
		return
	if _is_form_key(event) and not form_pair_text().is_empty():
		form_requested.emit()
		_mark_handled()
		return
	if event.is_action_pressed("ui_cancel") or _is_pad_back(event) \
			or (not from_title and _is_portal_pause_key(event)):
		close()
		resume_requested.emit()
		_mark_handled()
	elif _is_title_key(event) and not from_title:
		close()
		title_requested.emit()
		_mark_handled()
	elif event.is_action_pressed("ui_down"):
		selected = wrapi(selected + 1, 0, maxi(1, _rows.size()))
		_refresh()
		UiMotion.cue(self, MOVE_CUE, -8.0)
		_mark_handled()
	elif event.is_action_pressed("ui_up"):
		selected = wrapi(selected - 1, 0, maxi(1, _rows.size()))
		_refresh()
		UiMotion.cue(self, MOVE_CUE, -8.0)
		_mark_handled()
	elif event.is_action_pressed("ui_right"):
		_adjust(1)
		_mark_handled()
	elif event.is_action_pressed("ui_left"):
		_adjust(-1)
		_mark_handled()
	elif _is_restart_key(event) and not from_title:
		_erase_until = Time.get_ticks_msec() + ERASE_WINDOW_MS
		_redraw_canvas()
		UiMotion.cue(self, ARM_CUE, -8.0)
		_mark_handled()


func _adjust(direction: int) -> void:
	if selected < 0 or selected >= _rows.size():
		return
	var row: Dictionary = _rows[selected]
	if String(row.get("kind", "bus")) == "text":
		settings.nudge_text_scale(direction)
		text_scale_changed.emit()
	elif String(row.get("kind", "bus")) == "display":
		var modes: Array = settings.DISPLAY_MODES
		var at := clampi(modes.find(settings.display_mode()) + direction, 0, modes.size() - 1)
		settings.set_display_mode(String(modes[at]))
	elif String(row.get("kind", "bus")) == "language":
		var codes: Array = settings.available_codes()
		var at := clampi(codes.find(_shown_language()) + direction, 0, codes.size() - 1)
		_set_language(String(codes[at]))
	elif String(row.get("kind", "bus")) == "camera":
		settings.set_steady_camera(direction > 0)
		camera_changed.emit()
	elif String(row.get("kind", "bus")) == "captions":
		# ON sits left, like every row's default: RIGHT turns them off.
		settings.set_captions(direction < 0)
		captions_changed.emit()
	else:
		settings.nudge(String(row["bus"]), direction)
	# Written on every nudge rather than on close, because the browser build can
	# lose the tab without ever reaching a close.
	settings.save_settings()
	_refresh()
	# After the nudge: on the SFX row this is the level just set.
	UiMotion.cue(self, MOVE_CUE, -8.0)


## The language the row shows: the chosen one, English before any is.
func _shown_language() -> String:
	return settings.language() if settings.has_language() else settings.SOURCE_LANGUAGE


## A new language: applied at once, the menu's own words re-read in it, and
## Main told so it can re-word what else is open. Nothing for the same one.
func _set_language(code: String) -> void:
	if code == _shown_language() and settings.has_language():
		return
	settings.set_language(code)
	_reword()
	language_changed.emit()


## The words the menu set once, read again in the current language.
func _reword() -> void:
	var heading := get_node_or_null("Root/Title") as Label
	if heading != null:
		heading.text = tr("SETTINGS") if from_title else tr("SHIFT PAUSED")
	for row in _rows:
		var name_label := (row as Dictionary).get("name") as Label
		if name_label != null and (row as Dictionary).has("label"):
			name_label.text = tr(String((row as Dictionary)["label"]))


## ESC leaves the portal's own full screen, so P resumes a pause opened in play.
func _is_portal_pause_key(event: InputEvent) -> bool:
	if not SettingsService.portal_build():
		return false
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_P


func _is_restart_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_R


## O opens the form. Ctrl, alt and meta belong to the browser and the desktop,
## and a repeated key is not a new press.
func _is_form_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_O \
		and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed


## A pad's BACK (SELECT) resumes: it used to start a new game in one press.
func _is_pad_back(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_BACK


## Q, or a pad's Y (R3-02: the footer drew "[Q] title" to a pad, which has
## no Q). Y is the board's button in play; over the pause nothing else
## answers it.
func _is_title_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.pressed and not key.echo and key.keycode == KEY_Q
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_Y


## A key or a button going down - what disarms a waiting R.
func _is_press(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.pressed and not key.echo
	var button := event as InputEventJoypadButton
	if button != null:
		return button.pressed
	var click := event as InputEventMouseButton
	return click != null and click.pressed


func _mark_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
