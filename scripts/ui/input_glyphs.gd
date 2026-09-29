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
## the left stick and the D-pad move.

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
}

## A stick nudge smaller than this is drift, not a player picking up the pad.
const STICK_WAKE := 0.5

static var pad := false


## Record which device an input came from. True when that changed, so the
## caller knows to have the interface redraw.
static func note(event: InputEvent) -> bool:
	var was := pad
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) >= STICK_WAKE:
			pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	return was != pad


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
## All in one pass - ESC becomes B, and that B must not then become Y.
static func line(text: String) -> String:
	if not pad:
		return text
	var regex := RegEx.create_from_string("(?<![A-Za-z])(ENTER|SPACE|ESC|E|B|L|C|R)(?![A-Za-z])")
	var out := ""
	var cursor := 0
	for found in regex.search_all(text):
		out += text.substr(cursor, found.get_start() - cursor) + key(found.get_string())
		cursor = found.get_end()
	return out + text.substr(cursor)
