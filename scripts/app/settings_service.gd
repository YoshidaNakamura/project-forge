extends RefCounted

## Player settings that outlive a run.
##
## Volumes, the display, the camera, captions, the text size and the language. They live in their own file rather than in the
## checkpoint on purpose: a player who wipes their record to start a new game
## should not also lose the fact that they turned the music down, and a corrupt
## checkpoint must never be able to take the audio settings with it.
##
## Every read is defensive. This file is on the player's disk - or, in the
## browser build, in IndexedDB, where it can come back truncated after a tab is
## killed mid-write - so a bad value must degrade to the default rather than
## reach AudioServer and deafen someone.

const DEFAULT_PATH := "user://settings.json"

## The CrazyGames portal draws full screen itself and ESC leaves it, so this
## export keeps P for pause and does not toggle fullscreen from the game.
const PORTAL_FEATURE := "crazygames"
## The harness pins the build before boot (0 the itch build, 1 the portal)
## and puts this back to -1; a shipped build reads the export feature.
static var portal_forced: int = -1

const EPIC_FEATURE := "epic_store"
## The harness pins the store build before boot (0 off, 1 on) and puts this
## back to -1; a shipped build reads the export feature.
static var epic_forced: int = -1

## The full game sold as a download (the "Windows Full" preset, T22): a store
## build in all but name, so it shows no code, no form and no follow line.
const SELL_FEATURE := "sell_build"
## The harness pins the sell build before boot (0 off, 1 on) and puts this
## back to -1; a shipped build reads the export feature.
static var sell_forced: int = -1

const DEMO_FEATURE := "demo_shift1"
## The harness pins the demo before boot (0 off, 1 on) and puts this
## back to -1; a shipped build reads the export feature.
static var demo_forced: int = -1

const OPENING_FEATURE := "opening_trial"
## The harness pins the opening trial before boot (0 off, 1 on) and puts this
## back to -1; a shipped build reads the export feature.
static var opening_forced: int = -1

## T30 prototype, off in every preset: the board as play (T28 proposals 2
## and 1). Slots show only what is pinned, a refused filing gives a count,
## and the player draws links of their own, checked in threes.
const BOARD_V2_FEATURE := "board_play_v2"
## The harness pins it before boot (0 off, 1 on) and puts this back to -1;
## a build reads the export feature, which no preset carries.
static var board_v2_forced: int = -1


## The T30 board prototype is on (board_v2_forced, else the export feature).
static func board_play_v2() -> bool:
	if board_v2_forced == 0 or board_v2_forced == 1:
		return board_v2_forced == 1
	return OS.has_feature(BOARD_V2_FEATURE)

## True on the CrazyGames export (and when the harness pins portal_forced).
static func portal_build() -> bool:
	if portal_forced == 0 or portal_forced == 1:
		return portal_forced == 1
	return OS.has_feature(PORTAL_FEATURE)


static func epic_build() -> bool:
	if epic_forced == 0 or epic_forced == 1:
		return epic_forced == 1
	return OS.has_feature(EPIC_FEATURE)


static func sell_build() -> bool:
	if sell_forced == 0 or sell_forced == 1:
		return sell_forced == 1
	return OS.has_feature(SELL_FEATURE)


static func demo_build() -> bool:
	if demo_forced == 0 or demo_forced == 1:
		return demo_forced == 1
	return OS.has_feature(DEMO_FEATURE)


static func opening_trial() -> bool:
	if opening_forced == 0 or opening_forced == 1:
		return opening_forced == 1
	return OS.has_feature(OPENING_FEATURE)


## A storefront build may not point off itself (portal, Epic, or the full
## game sold as a download).
static func store_build() -> bool:
	return portal_build() or epic_build() or sell_build()


## JavaScriptBridge.eval gives a JS boolean back as an int, not a bool.
static func js_true(value: Variant) -> bool:
	var t: int = typeof(value)
	if t == TYPE_BOOL:
		return value == true
	if t == TYPE_INT:
		return value == 1
	if t == TYPE_FLOAT:
		return value == 1.0
	return false

## Bus name -> label shown in the pause menu, in display order. Master first
## because that is the one a player reaches for.
const BUSES := [
	{"bus": "Master", "label": "MASTER"},  # i18n: label
	{"bus": "Music", "label": "MUSIC"},  # i18n: label
	{"bus": "SFX", "label": "EFFECTS"},  # i18n: label
]

const DEFAULT_VOLUME := 0.8
const STEP := 0.1
# Below this a bus is muted outright: linear_to_db(0) is -inf, which Godot
# accepts but which makes a "0%" bus indistinguishable from a broken one.
const SILENCE := 0.001

## Text sizes a player can pick (spec 17.3). Steps, not a slider:each size was
## checked against the panels, and an arbitrary 137% was not.
const TEXT_SCALES := [1.0, 1.25, 1.5]

var _path: String = DEFAULT_PATH
var _volumes: Dictionary = {}
var _text_scale := 1.0
## How the game meets the screen: a window, full screen filling it, or full
## screen in whole pixels (CRISP) - every art pixel the same number of screen
## pixels, bordered where the screen is not a multiple of 640x360. Filling a
## 1536x864 laptop screen scales by 2.4, and pixel art scaled by a fraction
## has columns of uneven width that crawl as the camera moves.
const DISPLAY_MODES := ["window", "fill", "crisp"]
var _display := "window"
## The full-screen style F11 returns to.
var _last_full := "fill"
## True while apply_window_mode() is inside the display server's switch, so
## the resize it causes is not read as the player leaving full screen.
var _switching := false
var _steady_camera := false
## Sound captions - the alarms and the cues written out on screen. On by
## default: a player who cannot hear the klaxon still needs to know it went.
var _captions := true
## The interface and story language, an ISO code from LANGUAGES. Empty until
## the player has chosen one: a first launch opens the LANGUAGE picker.
var _language := ""
## The intro cutscene plays by itself once, before shift one's first opening
## (T1, 10/12): this remembers that it was seen or skipped.
var _intro_seen := false
## Where the story-text overlays live, one folder per language. A language is
## offered only once its folder holds an overlay, so an unfinished one never
## shows. Tests point this at a fixture.
var localisation_root := DEFAULT_LOCALISATION_ROOT

const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const DEFAULT_LOCALISATION_ROOT := "res://localization/content"
## The source language: its text is the content itself, never an overlay.
const SOURCE_LANGUAGE := "en"
## Every language the game knows, each named in itself (docs/i18n-plan.md).
## Which of them are offered is available_languages().
const LANGUAGES := [
	{"code": "en", "name": "English"},
	{"code": "vi", "name": "Tiếng Việt"},
	{"code": "es", "name": "Español"},
	{"code": "pt_BR", "name": "Português (Brasil)"},
	{"code": "fr", "name": "Français"},
	{"code": "de", "name": "Deutsch"},
	{"code": "ru", "name": "Русский"},
	{"code": "zh_CN", "name": "简体中文"},
	{"code": "ja", "name": "日本語"},
]


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	for entry in BUSES:
		_volumes[String(entry["bus"])] = DEFAULT_VOLUME


func text_scale() -> float:
	return _text_scale


func set_text_scale(value: float) -> void:
	# Snap to the nearest allowed step so a stored 1.3 cannot leak in.
	var best: float = TEXT_SCALES[0]
	for step in TEXT_SCALES:
		if absf(float(step) - value) < absf(best - value):
			best = float(step)
	_text_scale = best


func nudge_text_scale(direction: int) -> void:
	var index: int = TEXT_SCALES.find(_text_scale)
	if index < 0:
		index = 0
	index = clampi(index + direction, 0, TEXT_SCALES.size() - 1)
	_text_scale = float(TEXT_SCALES[index])


## The chosen language's code, or "" before the player has chosen one.
func intro_seen() -> bool:
	return _intro_seen


func set_intro_seen(value: bool) -> void:
	_intro_seen = value


func language() -> String:
	return _language


func has_language() -> bool:
	return not _language.is_empty()


## Sets and applies a language the game knows; anything else is ignored.
func set_language(code: String) -> void:
	if not is_known_language(code):
		return
	_language = code
	apply_language()


## The locale every tr() reads: the chosen language, English until there is one.
func apply_language() -> void:
	TranslationServer.set_locale(_language if has_language() else SOURCE_LANGUAGE)
	FontFallbacks.apply(_language)


static func is_known_language(code: String) -> bool:
	for entry in LANGUAGES:
		if String(entry["code"]) == code:
			return true
	return false


## A language's name in itself, or the code for one the game does not know.
static func native_name(code: String) -> String:
	for entry in LANGUAGES:
		if String(entry["code"]) == code:
			return String(entry["name"])
	return code


## English, then every language whose story-text overlay exists, in LANGUAGES
## order - {code, name} each.
func available_languages() -> Array:
	var offered: Array = []
	for entry in LANGUAGES:
		var code := String(entry["code"])
		if code == SOURCE_LANGUAGE or has_overlay(code):
			offered.append((entry as Dictionary).duplicate())
	return offered


func available_codes() -> Array:
	var codes: Array = []
	for entry in available_languages():
		codes.append(String(entry["code"]))
	return codes


## Whether `code` has an overlay folder holding at least one JSON file.
func has_overlay(code: String) -> bool:
	var folder := DirAccess.open("%s/%s" % [localisation_root, code])
	if folder == null:
		return false
	for file_name in folder.get_files():
		if file_name.ends_with(".json"):
			return true
	return false


## The language a first launch offers first: the system's own when the game
## offers it - the full locale (pt_BR, zh_CN), then its language alone (pt
## finds pt_BR) - otherwise English.
func suggested_language(locale: String = OS.get_locale(), language: String = OS.get_locale_language()) -> String:
	var offered := available_codes()
	if offered.has(locale):
		return locale
	if offered.has(language):
		return language
	for code in offered:
		if String(code).get_slice("_", 0) == language:
			return String(code)
	return SOURCE_LANGUAGE


func fullscreen() -> bool:
	# The portal supplies full screen itself; a saved FILL must not take the page.
	if portal_build():
		return false
	return _display != "window"


func display_mode() -> String:
	return _display


func set_display_mode(mode: String) -> void:
	if not DISPLAY_MODES.has(mode):
		return
	_display = mode
	if mode != "window":
		_last_full = mode
	apply_display()


## A steady camera, for players whom motion makes unwell: no establishing
## zoom, no push on a commit, no jolt at an alarm, no lead ahead of a walk.
func steady_camera() -> bool:
	return _steady_camera


func set_steady_camera(value: bool) -> void:
	_steady_camera = value


func captions() -> bool:
	return _captions


func set_captions(value: bool) -> void:
	_captions = value


## Full screen or a window. The desktop build applies it at boot; a browser
## only lets a page take the screen from inside a keypress or a click, so there
## it is applied when the player asks for it, never at load.
func set_fullscreen(value: bool) -> void:
	set_display_mode(_last_full if value else "window")


## Both halves of the display setting, in the order a change needs them: how
## the art meets the canvas, then whether the canvas is the whole screen. The
## pause menu and F11 come through here, inside a keypress.
func apply_display() -> void:
	apply_stretch()
	apply_window_mode()


## The stretch half: whole pixels or a fractional fit for the canvas as it is
## now. It touches no window mode, so it is safe on every platform at any
## moment - Main runs it at boot and again on every resize.
func apply_stretch() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	tree.root.content_scale_stretch = stretch_for(tree.root.size, _display, OS.has_feature("web"))


## The window-mode half. Never from a resize handler: a browser refuses the
## screen outside a keypress or a click, and asking again from the resize
## that follows an ESC would be refused a second time. The portal build never
## asks: that portal draws its own full-screen control.
func apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_WINDOWED
	if not portal_build() and fullscreen():
		mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	if DisplayServer.window_get_mode() == mode:
		return
	# The switch resizes the window, on Windows sometimes through a windowed
	# step (a maximized window is restored first); note_window_mode() must
	# not take that step for the player leaving full screen.
	_switching = true
	DisplayServer.window_set_mode(mode)
	_switching = false


## Called from the resize that follows a window-mode change we did not make.
## In a browser, ESC drops the canvas back into the page without asking: the
## setting would otherwise stay on FILL, the menu would say so, and F11 would
## do nothing. The setting follows the window; the style the player had is
## kept in _last_full for the next F11.
func note_window_mode() -> void:
	if _switching or DisplayServer.get_name() == "headless":
		return
	_display = display_after_window_mode(_display, DisplayServer.window_get_mode())


## The display setting once the window reports `mode`: a window that reports
## windowed while the setting says full screen has left it without us, so the
## setting follows. Nothing promotes the other way - the setting takes the
## screen, never the window.
static func display_after_window_mode(display: String, mode: DisplayServer.WindowMode) -> String:
	if display != "window" and mode == DisplayServer.WINDOW_MODE_WINDOWED:
		return "window"
	return display


## In a window - on the web, the browser's canvas - whole-pixel scaling is
## the default when the canvas is at or just over a whole multiple of 640x360,
## within NEAR_WHOLE above it (studio review, TECH-01): a 1350-wide canvas
## draws at 2x with a thin border rather than at 2.1x with uneven pixel columns.
## A canvas just under a whole multiple is not near, because integer stretch
## draws at the floor (1133x637 would draw at 1x). FILL is the player's explicit
## choice to fill a screen and keeps fractional scaling.
const NEAR_WHOLE := 0.15


static func near_whole_scale(size: Vector2i) -> bool:
	var scale := minf(size.x / 640.0, size.y / 360.0)
	var whole := floorf(scale)
	return whole >= 1 and scale - whole <= NEAR_WHOLE * whole


## Which stretch a canvas of `size` gets under `display`. Whole pixels
## (INTEGER) for CRISP anywhere; in a window when the canvas is at or just over
## a whole multiple of 640x360 (within NEAR_WHOLE above it, not just under);
## and in a browser whenever the canvas is 2x or more
## (studio review, R3-04). A browser canvas is sized in device pixels, so a
## 1280x720 embed on a 125% laptop is 1600x900 - a 2.5x fit whose texels
## alternate between two and three pixels wide and crawl under the camera.
## A 2x picture bordered inside it is the only whole-pixel one, and it beats
## the crawl; this holds for FILL too, since on the web FILL is still the
## way to take the screen, and the screen is where the fraction shows. Under
## 2x a 1x picture would waste most of the canvas, so the fraction stays.
static func stretch_for(size: Vector2i, display: String, web: bool) -> Window.ContentScaleStretch:
	if display == "crisp":
		return Window.CONTENT_SCALE_STRETCH_INTEGER
	if display == "window" and near_whole_scale(size):
		return Window.CONTENT_SCALE_STRETCH_INTEGER
	if web and minf(size.x / 640.0, size.y / 360.0) >= 2.0:
		return Window.CONTENT_SCALE_STRETCH_INTEGER
	return Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func volume(bus: String) -> float:
	return float(_volumes.get(bus, DEFAULT_VOLUME))


func set_volume(bus: String, value: float) -> void:
	_volumes[bus] = clampf(value, 0.0, 1.0)
	apply_bus(bus)


func nudge(bus: String, direction: int) -> void:
	set_volume(bus, snappedf(volume(bus) + STEP * signf(direction), STEP))


## Push every stored volume at the mixer. Safe to call before the buses exist -
## a headless test harness has no audio server worth the name.
func apply_all() -> void:
	for entry in BUSES:
		apply_bus(String(entry["bus"]))


func apply_bus(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var value := volume(bus)
	AudioServer.set_bus_mute(index, value <= SILENCE)
	if value > SILENCE:
		AudioServer.set_bus_volume_db(index, linear_to_db(value))


func load_settings() -> Dictionary:
	if not FileAccess.file_exists(_path):
		return {"ok": true, "existed": false}
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "could not open %s" % _path}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "settings file is not an object"}
	var stored: Variant = (parsed as Dictionary).get("volumes", {})
	if typeof(stored) != TYPE_DICTIONARY:
		return {"ok": false, "error": "volumes must be an object"}
	# Only the buses still listed are read: an older file's Ambience volume
	# (the room beds, removed 18/10/2026) is left where it lies.
	for entry in BUSES:
		var bus := String(entry["bus"])
		if not (stored as Dictionary).has(bus):
			continue
		var value: Variant = (stored as Dictionary)[bus]
		# A string, a null or a NaN here would otherwise become a bus volume.
		if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
			continue
		if not is_finite(float(value)):
			continue
		_volumes[bus] = clampf(float(value), 0.0, 1.0)
	var scale: Variant = (parsed as Dictionary).get("text_scale", 1.0)
	if (typeof(scale) == TYPE_FLOAT or typeof(scale) == TYPE_INT) and is_finite(float(scale)):
		set_text_scale(float(scale))
	var display: Variant = (parsed as Dictionary).get("display", null)
	if typeof(display) == TYPE_STRING and DISPLAY_MODES.has(display):
		_display = display
	else:
		# Settings written before the display modes: a bool for full screen.
		var full: Variant = (parsed as Dictionary).get("fullscreen", false)
		if typeof(full) == TYPE_BOOL:
			_display = "fill" if full else "window"
	if _display != "window":
		_last_full = _display
	var steady: Variant = (parsed as Dictionary).get("steady_camera", false)
	if typeof(steady) == TYPE_BOOL:
		_steady_camera = steady
	var captioned: Variant = (parsed as Dictionary).get("captions", true)
	if typeof(captioned) == TYPE_BOOL:
		_captions = captioned
	# A language the game no longer knows reads as none chosen: the picker asks.
	var chosen: Variant = (parsed as Dictionary).get("language", "")
	if typeof(chosen) == TYPE_STRING and is_known_language(chosen):
		_language = chosen
	var seen: Variant = (parsed as Dictionary).get("intro_seen", false)
	_intro_seen = typeof(seen) == TYPE_BOOL and bool(seen)
	return {"ok": true, "existed": true}


func save_settings() -> Dictionary:
	var payload := {
		"volumes": _volumes, "text_scale": _text_scale,
		"display": _display, "fullscreen": fullscreen(), "steady_camera": _steady_camera,
		"captions": _captions, "language": _language, "intro_seen": _intro_seen,
	}
	var tmp := _path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "could not write %s" % tmp}
	file.store_string(JSON.stringify(payload))
	file.close()
	# Same discipline as the checkpoint: write beside, then move over, so a kill
	# between the two leaves the old settings intact rather than a half file.
	var error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(_path)
	)
	if error != OK:
		return {"ok": false, "error": "could not replace settings: %d" % error}
	return {"ok": true}


func clear() -> void:
	for path in [_path, _path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
