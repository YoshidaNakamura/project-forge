extends Control

## One way to say "press this", on every screen.
##
## The HUD and the pause menu draw their keys as keycaps; the case board, the
## shift log and the final choice still spelled theirs out in a line of text
## ("LEFT/RIGHT tab · UP/DOWN evidence · ENTER pin..."). This reads a sibling
## hint label - which keeps its words, and its colour, so everything that
## sets them still works - hides it, and draws the same line as keycaps
## beside what they do. Arrow keys get drawn arrows, not words.
##
## The grammar it understands is the one the hints are written in: segments
## split by " · " or a run of spaces; each opens with its keys (LEFT, RIGHT,
## UP, DOWN, ENTER, ESC, TAB, SPACE, or a single capital letter), joined by
## "/" or "or", and the rest is what they do. A segment with no keys is drawn
## as a quiet note.

@export var source_path: NodePath

const KEYS := ["LEFT", "RIGHT", "UP", "DOWN", "ENTER", "ESC", "TAB", "SPACE"]
const ARROWS := ["LEFT", "RIGHT", "UP", "DOWN"]
const CAP_FILL := Color(0.09, 0.11, 0.15)
const CAP_EDGE := Color(0.40, 0.46, 0.55)
const CAP_SHADOW := Color(0.02, 0.03, 0.05)
const CAP_INK := Color(0.88, 0.90, 0.93)
const CAP_H := 12.0
const PAIR_GAP := 14.0
const KEY_GAP := 2.0
const WORD_GAP := 4.0

var _source: Label
var _shown := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(InputGlyphs.GROUP)
	_source = get_node_or_null(source_path) as Label
	if _source != null:
		_source.visible = false
		_follow()


func _process(_delta: float) -> void:
	if _source == null:
		return
	if _source.text != _shown:
		_follow()


func refresh_glyphs() -> void:
	queue_redraw()


func _follow() -> void:
	_shown = _source.text
	position = _source.position
	size = _source.size
	queue_redraw()


func _draw() -> void:
	if _source == null or _shown.is_empty():
		return
	draw_line_of_keys(self, get_theme_default_font(), _shown, Rect2(Vector2.ZERO, size),
		_source.get_theme_font_size("font_size"), _source.get_theme_color("font_color"))


## How wide draw_line_of_keys draws `text`, for a caller laying it out
## left-aligned (the evidence card).
static func line_width(font: Font, text: String, font_size: int) -> float:
	var pairs := parse(text)
	var total := 0.0
	for pair in pairs:
		pair[0] = InputGlyphs.keys(pair[0])
		total += _pair_width(font, pair, font_size) + PAIR_GAP
	return maxf(0.0, total - PAIR_GAP)


## Draw a hint line - in the grammar parse() reads - as keycaps, centred in
## `rect` of `canvas`. Shared: the title menu draws its hint the same way.
static func draw_line_of_keys(canvas: CanvasItem, font: Font, text: String, rect: Rect2,
		font_size: int, ink: Color) -> void:
	var pairs := parse(text)
	for pair in pairs:
		pair[0] = InputGlyphs.keys(pair[0])
	var total := 0.0
	for pair in pairs:
		total += _pair_width(font, pair, font_size) + PAIR_GAP
	total -= PAIR_GAP
	var x := rect.position.x + (rect.size.x - total) / 2.0
	var top := rect.position.y + (rect.size.y - CAP_H) / 2.0
	for pair in pairs:
		x = _draw_pair(canvas, font, x, top, pair, font_size, ink) + PAIR_GAP


## "LEFT/RIGHT tab · ENTER to commit · time holds here" ->
## [[["LEFT", "RIGHT"], "tab"], [["ENTER"], "commit"], [[], "time holds here"]]
static func parse(text: String) -> Array:
	var out: Array = []
	var spaced := text
	while spaced.contains("   "):
		spaced = spaced.replace("   ", " · ")
	for part in spaced.split("·"):
		var words := part.strip_edges().split(" ", false)
		if words.is_empty():
			continue
		var keys: Array = []
		var i := 0
		while i < words.size():
			var word := String(words[i])
			if (word == "or" or word == "/") and not keys.is_empty() \
					and i + 1 < words.size() and _is_key_word(String(words[i + 1])):
				i += 1
				continue
			if not _is_key_word(word):
				break
			for key in word.split("/", false):
				keys.append(String(key))
			i += 1
		var rest := " ".join(words.slice(i))
		if rest.begins_with("to "):
			rest = rest.substr(3)
		out.append([keys, rest])
	return out


static func _is_key_word(word: String) -> bool:
	for key in word.split("/", false):
		var token := String(key)
		var single := token.length() == 1 and token.to_upper() == token and token.to_lower() != token
		if not (KEYS.has(token) or single):
			return false
	return not word.is_empty()


static func _pair_width(font: Font, pair: Array, font_size: int) -> float:
	var width := 0.0
	for key in pair[0]:
		width += _cap_width(font, String(key), font_size) + KEY_GAP
	if not (pair[0] as Array).is_empty():
		width += WORD_GAP - KEY_GAP
	return width + font.get_string_size(String(pair[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


static func _draw_pair(canvas: CanvasItem, font: Font, x: float, top: float, pair: Array,
		font_size: int, ink: Color) -> float:
	for key in pair[0]:
		x = _draw_cap(canvas, font, x, top, String(key), font_size) + KEY_GAP
	if not (pair[0] as Array).is_empty():
		x += WORD_GAP - KEY_GAP
	var words := String(pair[1])
	var tint := ink if not (pair[0] as Array).is_empty() else Color(ink, ink.a * 0.7)
	canvas.draw_string(font, Vector2(x, top + 10.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
	return x + font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


static func _cap_width(font: Font, key: String, font_size: int) -> float:
	if ARROWS.has(key):
		return 13.0
	return maxf(13.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0)


## A keycap: a raised face with a darker lip under it, the key on it.
static func _draw_cap(canvas: CanvasItem, font: Font, x: float, top: float, key: String,
		font_size: int) -> float:
	var width := _cap_width(font, key, font_size)
	var face := Rect2(x, top, width, CAP_H)
	canvas.draw_rect(Rect2(face.position + Vector2(0, 2), face.size), CAP_SHADOW)
	canvas.draw_rect(face, CAP_FILL)
	canvas.draw_rect(face, CAP_EDGE, false, 1.0)
	if ARROWS.has(key):
		_arrow(canvas, face.get_center().floor(), key)
	else:
		canvas.draw_string(font, Vector2(x, top + 10.0), key, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, CAP_INK)
	return x + width


## A three-row pixel arrow pointing the key's way.
static func _arrow(canvas: CanvasItem, center: Vector2, key: String) -> void:
	for step in 3:
		var reach := 2 - step
		var bar := Rect2()
		match key:
			"RIGHT":
				bar = Rect2(center + Vector2(step - 1, -reach), Vector2(1, reach * 2 + 1))
			"LEFT":
				bar = Rect2(center + Vector2(1 - step, -reach), Vector2(1, reach * 2 + 1))
			"UP":
				bar = Rect2(center + Vector2(-reach, 1 - step), Vector2(reach * 2 + 1, 1))
			"DOWN":
				bar = Rect2(center + Vector2(-reach, step - 1), Vector2(reach * 2 + 1, 1))
		canvas.draw_rect(bar, CAP_INK)
