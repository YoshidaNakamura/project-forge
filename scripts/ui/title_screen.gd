extends CanvasLayer

## The first thing a player sees, and the only way back to the beginning.
##
## It earns its place twice. The game autosaves and resumes, which is right for
## a browser build where a tab can be closed mid-shift - but silent resuming
## reads as a bug unless something says "you were here". And a player who
## reaches the end of the run had, before this, no way to start over that did
## not involve clearing site data by hand.
##
## A CanvasLayer rather than a plain Control for two reasons a screenshot made
## obvious: the HUD is itself a CanvasLayer and drew its action counter straight
## across the title, and the room's PointLight2D nodes bled glowing patches
## through the backdrop. Its own layer, above the HUD and out of reach of the
## room's lights, is what a front door actually needs.

const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const PROMPT_PATH := "Root/PromptLabel"
const MENU_PATH := "Root/TitleMenu"
const NEW_RUN_PROMPT := "ENTER — BEGIN SHIFT ONE"  # i18n
## Offered once the intro cutscene has been seen (T1, 10/12).
const WATCH_INTRO := "WATCH INTRO"  # i18n

## What the front door offers, in the order it offers it. One source of
## truth: the drawn menu reads this, the prompt label mirrors it in text,
## and Main acts on whichever entry is selected.
var on_web: bool = OS.has_feature("web")
## On a phone or tablet the line is the itch page's first sentence instead,
## and a press does not take it away (tests set it).
var on_phone: bool = LanguagePicker.phone_web()
var entries: Array[Dictionary] = []
var selected := 0
var _web_note: Label
static var _web_note_dismissed: bool = false
## NEW GAME armed by a first press (R2-10), until this many ms.
const ERASE_WINDOW_MS := 3000
var _erase_until := 0
var _replay_until := 0
var _replay_index := -1


func arm_erase() -> void:
	_replay_until = 0
	_replay_index = -1
	_erase_until = Time.get_ticks_msec() + ERASE_WINDOW_MS
	# The cursor goes to the entry that is asking.
	for i in entries.size():
		if String(entries[i].get("action", "")) == "restart":
			selected = i
	_redraw_menu()


func disarm_erase() -> void:
	var dirty := false
	if _erase_until > 0:
		_erase_until = 0
		dirty = true
	if _replay_until > 0:
		_replay_until = 0
		_replay_index = -1
		dirty = true
	if dirty:
		_redraw_menu()


func erase_armed() -> bool:
	return _erase_until > 0 and Time.get_ticks_msec() < _erase_until


func arm_replay(index: int) -> void:
	_erase_until = 0
	_replay_index = index
	_replay_until = Time.get_ticks_msec() + ERASE_WINDOW_MS
	# The cursor goes to the entry that is asking (QA, 21/10).
	for i in entries.size():
		var entry: Dictionary = entries[i]
		if String(entry.get("action", "")) == "replay" and int(entry.get("index", -1)) == index:
			selected = i
	_redraw_menu()


func replay_armed() -> int:
	if _replay_until > 0 and Time.get_ticks_msec() < _replay_until:
		return _replay_index
	return -1


## Dust turning in the lamplight of the key art. The first screen anyone
## sees was a still picture that slowly breathed; a few motes drifting up
## through the warm pool over the BIO-6 containers make it a place. Square
## pixels, on the art's own scale, behind every word on the card.
func _ready() -> void:
	var root := get_node_or_null("Root") as Control
	var backdrop := get_node_or_null("Root/Backdrop")
	if root == null or backdrop == null:
		return
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.75, 1.0])
	fade.colors = PackedColorArray([
		Color(1.0, 0.86, 0.62, 0.0), Color(1.0, 0.86, 0.62, 0.55),
		Color(1.0, 0.86, 0.62, 0.35), Color(1.0, 0.86, 0.62, 0.0),
	])
	var motes := CPUParticles2D.new()
	motes.name = "LampMotes"
	motes.position = Vector2(312, 292)
	motes.amount = 14
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(72, 18)
	motes.direction = Vector2(0.25, -1)
	motes.spread = 35.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 2.0
	motes.initial_velocity_max = 5.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 1.6
	motes.color_ramp = fade
	root.add_child(motes)
	root.move_child(motes, backdrop.get_index() + 1)
	_sync_web_note()

const BACKDROP_REST := Vector2(-2, -1)


func _ensure_web_note() -> void:
	if _web_note != null:
		return
	var root := get_node_or_null("Root") as Control
	if root == null:
		return
	var existing := root.get_node_or_null("WebNote") as Label
	if existing != null:
		_web_note = existing
		return
	_web_note = Label.new()
	_web_note.name = "WebNote"
	_web_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_web_note.autowrap_mode = TextServer.AUTOWRAP_OFF
	_web_note.add_theme_font_size_override("font_size", 12)
	_web_note.add_theme_color_override("font_color", UiPalette.DIM)
	_web_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_web_note.position = Vector2(36, 310)
	_web_note.size = Vector2(484, 16)
	_web_note.visible = false
	root.add_child(_web_note)


static func reset_web_note() -> void:
	_web_note_dismissed = false


func _sync_web_note() -> void:
	_ensure_web_note()
	if _web_note == null:
		return
	if on_phone:
		_web_note.text = tr(LanguagePicker.PHONE_NOTE)
		_web_note.visible = on_web
		return
	_web_note.text = tr(LanguagePicker.WEB_NOTE)
	_web_note.visible = on_web and not _web_note_dismissed


func _input(event: InputEvent) -> void:
	if _web_note_dismissed or not on_web or on_phone:
		return
	var is_press := false
	if event is InputEventKey:
		is_press = (event as InputEventKey).pressed
	elif event is InputEventMouseButton:
		is_press = (event as InputEventMouseButton).pressed
	elif event is InputEventJoypadButton:
		is_press = (event as InputEventJoypadButton).pressed
	else:
		return
	if not is_press:
		return
	_web_note_dismissed = true
	if _web_note != null:
		_web_note.visible = false


func _process(_delta: float) -> void:
	if not visible:
		return
	if _erase_until > 0 and not erase_armed():
		disarm_erase()
	elif _replay_until > 0 and replay_armed() < 0:
		disarm_erase()
	var t := Time.get_ticks_msec() / 1000.0
	var backdrop := get_node_or_null("Root/Backdrop") as TextureRect
	if backdrop != null:
		# A slow drift in whole canvas pixels over art built two larger each
		# way than the screen: the key art moves and never smears.
		backdrop.scale = Vector2.ONE
		backdrop.position = BACKDROP_REST + Vector2(roundf(2.0 * sin(t * TAU / 48.0)), roundf(sin(t * TAU / 36.0)))
	var prompt := get_node_or_null(PROMPT_PATH) as Label
	if prompt != null:
		prompt.modulate.a = 0.82 + 0.18 * sin(t * 2.2)


## Move the selection, wrapping. A tick marks the move so the menu answers
## the key the way every other surface in the game does.
func move(step: int) -> void:
	if entries.is_empty():
		return
	selected = wrapi(selected + step, 0, entries.size())
	UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
	_redraw_menu()


## Whether a point is on the credits hint in the corner.
func credits_hint_at(point: Vector2) -> bool:
	var menu := get_node_or_null(MENU_PATH)
	return menu != null and menu.has_method("credits_hint_at") and bool(menu.credits_hint_at(point))


## The entry under a point, or -1 (the drawn menu knows its own rows).
func row_at(point: Vector2) -> int:
	var menu := get_node_or_null(MENU_PATH)
	if menu == null or not menu.has_method("row_at"):
		return -1
	return int(menu.row_at(point))


## Point at an entry - the mouse's way of moving the selection.
func select(index: int) -> void:
	if entries.is_empty() or index == selected:
		return
	selected = wrapi(index, 0, entries.size())
	UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
	_redraw_menu()


func current() -> Dictionary:
	if entries.is_empty():
		return {}
	return entries[wrapi(selected, 0, entries.size())]


func _redraw_menu() -> void:
	var menu := get_node_or_null(MENU_PATH)
	if menu != null:
		menu.queue_redraw()


## The recovery notice is on a layer under this card, so a note left there
## is covered. Drawn here, it stays in the column under the menu.
func set_notice(text: String) -> void:
	var root := get_node_or_null("Root") as Control
	if root == null:
		return
	var label := root.get_node_or_null("NoticeLabel") as Label
	if label == null:
		label = Label.new()
		label.name = "NoticeLabel"
		label.position = Vector2(36, 212)
		label.size = Vector2(260, 72)
		label.offset_left = 36.0
		label.offset_top = 212.0
		label.offset_right = 296.0
		label.offset_bottom = 284.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label.add_theme_font_size_override("font_size", 12)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var footer := root.get_node_or_null("FooterLabel") as Label
		if footer != null:
			if footer.has_theme_color_override("font_color"):
				label.add_theme_color_override("font_color", footer.get_theme_color("font_color"))
			if footer.has_theme_color_override("font_shadow_color"):
				label.add_theme_color_override("font_shadow_color", footer.get_theme_color("font_shadow_color"))
			if footer.has_theme_constant_override("shadow_offset_x"):
				label.add_theme_constant_override("shadow_offset_x", footer.get_theme_constant("shadow_offset_x"))
			if footer.has_theme_constant_override("shadow_offset_y"):
				label.add_theme_constant_override("shadow_offset_y", footer.get_theme_constant("shadow_offset_y"))
		root.add_child(label)
	label.text = text
	label.visible = not text.is_empty()


func configure(resume_label: String, summary: Dictionary = {}) -> void:
	var prompt := get_node_or_null(PROMPT_PATH) as Label
	if prompt == null:
		return
	# The card's own words, authored in the scene, in the current language.
	var subtitle := get_node_or_null("Root/SubtitleLabel") as Label
	if subtitle != null:
		subtitle.text = tr("A DETECTIVE GAME")
	var tagline := get_node_or_null("Root/FooterLabel") as Label
	if tagline != null:
		tagline.text = tr("Log only what you can prove.")
	entries.clear()
	selected = 0
	# A later shift's save is still on disk. BEGIN or CONTINUE would play
	# shift one on top of that record; the only offer is to erase it.
	var new_game_only: bool = bool(summary.get("new_game_only", false))
	if new_game_only:
		entries.append({"action": "restart", "label": tr("NEW GAME"), "note": tr("erases your record")})
	elif resume_label.is_empty():
		entries.append({"action": "start", "label": tr("BEGIN SHIFT ONE"), "note": ""})
	else:
		entries.append({"action": "start", "label": tr("CONTINUE %s") % resume_label, "note": ""})
		entries.append({"action": "restart", "label": tr("NEW GAME"), "note": tr("erases your record")})
	if not new_game_only and bool(summary.get("replay_unlocked", false)):
		for index in int(summary.get("chapter_count", 0)):
			entries.append({
				"action": "replay",
				"index": index,
				"label": tr("REPLAY SHIFT %d") % (index + 1),
				"note": tr("keeps what came before"),
			})
	if bool(summary.get("intro_seen", false)):
		entries.append({"action": "intro", "label": tr(WATCH_INTRO), "note": ""})
	# The settings, reachable before a shift starts: a player should not have
	# to begin a run to turn the music down or take the full screen.
	entries.append({"action": "settings", "label": tr("SETTINGS"), "note": ""})
	# And a way out, on the desktop (R2-10); a browser tab closes itself.
	if not OS.has_feature("web"):
		entries.append({"action": "quit", "label": tr("QUIT"), "note": ""})
	# The label mirrors the menu in plain text: it is what a screen reader
	# reads, what the tests assert on, and the record of which key does what.
	var lines: Array[String] = []
	for entry in entries:
		match String(entry.get("action", "")):
			"start":
				lines.append(tr("ENTER — %s") % String(entry.get("label", "")))
			"restart":
				lines.append(tr("R — NEW GAME (erases your record)"))
			"replay":
				lines.append("%d — %s" % [int(entry.get("index", 0)) + 1, String(entry.get("label", ""))])
	prompt.text = "\n".join(lines)
	_redraw_menu()

	# The footer trades its tagline for the tally once there is one - the
	# count is what tells a finished player there is more here than they saw.
	var footer := get_node_or_null("Root/FooterLabel") as Label
	if footer != null and not new_game_only and bool(summary.get("replay_unlocked", false)):
		footer.text = tr("ENDINGS FOUND  %d of %d") % [
			int(summary.get("endings_found", 0)), int(summary.get("endings_total", 0)),
		]
	if new_game_only:
		set_notice(String(summary.get("notice", "")))
	else:
		set_notice("")
	_sync_web_note()
