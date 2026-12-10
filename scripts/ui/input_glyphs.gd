class_name InputGlyphs
extends RefCounted

## What to call a key, on the device the player is holding.
##
## Every hint in the game is written in keyboard words - "E", "ENTER", "ESC",
## "B", "L". A player on a gamepad was being told to press keys they do not
## have. Main notes the device of each input it hears; everything that draws
## a key asks here, and the whole interface redraws when the device changes
## (every such node joins GROUP and answers refresh_glyphs()).
##
## The pad names follow the Xbox layout, the one most pads report and most
## players read: A confirms and interacts, B backs out, Y opens the board
## (and, over the pause, goes to the title), X the shift log (and the credits
## on the title), START pauses, SELECT starts a new game from the sign-off,
## the left stick and the D-pad move. Y opens the form from a card that
## carries the form pair (B108); over the pause, where Y is the title, X
## opens it and the pause footer draws it as X (PAUSE_FORM_GLYPH). Running text is not re-worded for O: an O in
## a sentence is a letter, so line() leaves it.

const GROUP := "input_glyphs"

## Keyboard word -> gamepad word.
const PAD_NAMES := {
	"E": "A",
	"ENTER": "A",
	"SPACE": "A",
	"ESC": "B",
	"B": "Y",
	"L": "X",
	"C": "X",
	"Q": "Y",
	"R": "SELECT",
	"O": "Y",
}

## A pad left plugged in drifts: a worn stick rests off-centre and wanders,
## and woke the pad's words mid-way through a keyboard run when any nudge
## past 0.5 counted (R4). A stick now wakes them only pushed past STICK_WAKE
## and held there, one way, for STICK_HOLD_MS - a player walking, not a
## stick settling. A button wakes them at once; a key or a click puts the
## keyboard's back at once; the triggers, which some pads rest at full and
## the game binds to nothing, never wake them.
const STICK_WAKE := 0.75
const STICK_HOLD_MS := 150
const TRIGGERS := [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]

static var pad := false
## The last press was a mouse button: the board's row then says CLICK where
## it said ENTER (oss backlog 12). A key or a pad button takes it back;
## moving the mouse changes nothing.
static var mouse := false
## Each stick axis now past STICK_WAKE: "device:axis" -> [since msec, side].
static var _held := {}


## Record which device an input came from. True when that changed, so the
## caller knows to have the interface redraw. `now_msec` is the clock's for
## the test; the game leaves it to Time.
static func note(event: InputEvent, now_msec: int = -1) -> bool:
	var was := pad
	var was_mouse := mouse
	if event is InputEventJoypadButton:
		if (event as InputEventJoypadButton).pressed:
			pad = true
			mouse = false
	elif event is InputEventJoypadMotion:
		_note_stick(event as InputEventJoypadMotion, _now(now_msec))
	elif (event is InputEventKey and (event as InputEventKey).pressed) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
		pad = false
		mouse = event is InputEventMouseButton
		# A stick still held as the hands go back to the keys is not asked
		# again until it moves.
		_held.clear()
	if pad:
		_held.clear()
		# A held stick woke the pad (review 10/11): the mouse is not in use.
		mouse = false
	return was != pad or was_mouse != mouse


## A stick pushed and held still sends no more events, so the device watch
## asks the clock every frame too. True when that woke the pad.
static func tick(now_msec: int = -1) -> bool:
	if pad or _held.is_empty():
		return false
	var now := _now(now_msec)
	for axis in _held:
		if now - int((_held[axis] as Array)[0]) >= STICK_HOLD_MS:
			pad = true
			mouse = false
			_held.clear()
			return true
	return false


static func _note_stick(motion: InputEventJoypadMotion, now: int) -> void:
	if pad or TRIGGERS.has(motion.axis):
		return
	var axis := "%d:%d" % [motion.device, motion.axis]
	if absf(motion.axis_value) < STICK_WAKE:
		_held.erase(axis)
		return
	var side := signf(motion.axis_value)
	var held: Array = _held.get(axis, [])
	if held.is_empty() or float(held[1]) != side:
		_held[axis] = [now, side]
	elif now - int(held[0]) >= STICK_HOLD_MS:
		pad = true


static func _now(now_msec: int) -> int:
	return Time.get_ticks_msec() if now_msec < 0 else now_msec


## The form key, for the cards and the pause menu alike. Ctrl, alt and meta
## belong to the browser and the desktop, and a repeated key is not a new
## press. O by its layout name, by its label, or by its place when the layout
## gives the key no Latin letter (B114): a Cyrillic layout names it otherwise,
## and a browser whose IME is composing (Vietnamese Telex) names no key. On
## Dvorak O's place is R, and R keeps its own job.
static func is_form_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo \
			or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if key.keycode == KEY_O or key.key_label == KEY_O:
		return true
	var latin := key.keycode >= KEY_A and key.keycode <= KEY_Z
	return key.physical_keycode == KEY_O and not latin


## The pause menu's form button on a pad. Y opens the form from a card, but
## over the pause Y goes to the title; X answers nothing else there (it is
## the shift log's in play and the credits' on the title, both shut while the
## pause is up).
const PAUSE_FORM_BUTTON := JOY_BUTTON_X
const PAUSE_FORM_GLYPH := "X"


static func is_pause_pad_form(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == PAUSE_FORM_BUTTON


static func key(name: String) -> String:
	if not pad:
		return name
	return String(PAD_NAMES.get(name, name))


## A set of keys that act together. WASD is one stick on a pad.
static func keys(names: Array) -> Array:
	if pad and names.size() == 4 and names.has("W") and names.has("S"):
		return ["LS"]
	var out: Array = []
	for name in names:
		out.append(key(String(name)))
	return out


## A hint line in keyboard words, re-worded for the current device: each key
## token that has a pad name is swapped, everything else is left as written.
## All in one pass - ESC becomes B, and that B must not then become Y. A
## key is a token on its own: a capital inside a word in any script ("Bạn",
## "Échap") is a letter, not a key.
static func line(text: String) -> String:
	if not pad:
		return text
	var regex := RegEx.create_from_string("(?<!\\p{L})(ENTER|SPACE|ESC|E|B|L|C|R)(?!\\p{L})")
	var out := ""
	var cursor := 0
	for found in regex.search_all(text):
		out += text.substr(cursor, found.get_start() - cursor) + key(found.get_string())
		cursor = found.get_end()
	return out + text.substr(cursor)
