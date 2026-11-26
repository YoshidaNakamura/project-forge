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
## UP, DOWN, ENTER, ESC, TAB, SPACE, a single capital letter or a single
## digit), joined by "/" or "or", and the rest is what they do. A segment with
## no keys is drawn as a quiet note.
##
## And what it costs (studio review, UI-01): a key written "ENTER!" spends
## the shift - its words are drawn in the cost's amber - and one written
## "ESC~" costs nothing - its words in the free cyan; a note opening with "~"
## ("~time holds here") is a free note; one written "ENTER#" is shut - its
## keycap faint, its words FAINT and struck through (the final choice's
## locked door, R2-09). A key written "R*" is danger: its words are drawn
## in the danger colour, and its keycap and width stay an untagged pair's.
## Untagged words, and notes, are DIM on
## every screen (studio review round 2, R2-08); the row's own colour lends
## only its alpha. The tags are grammar, never drawn.

@export var source_path: NodePath
## Drawn from the label's left edge rather than centred: a line whose keys
## open it and whose words change (the pause menu's row notes) keeps its
## keys still.
@export var align_left := false

## CLICK: the mouse's word, drawn as a cap like a key (the board's row says
## it while the mouse is in use - InputGlyphs.mouse; oss backlog 12).
const KEYS := ["LEFT", "RIGHT", "UP", "DOWN", "ENTER", "ESC", "TAB", "SPACE", "CLICK"]
const COST_TAG := "!"
const FREE_TAG := "~"
const SHUT_TAG := "#"
const DANGER_TAG := "*"
## A shut key's cap, faded to this.
const SHUT_ALPHA := 0.45
const ARROWS := UiDraw.ARROWS
const CAP_INK := UiDraw.CAP_INK
## The cap's face and the gaps at the hints' authored 12 px. A row drawn at
## a larger size (the TEXT SIZE setting) scales every one of them with the
## words - cap_height(), _gap() - so a keycap never sits small beside 18-px
## words; at 12 px each is exactly this.
const CAP_H := 12.0
const PAIR_GAP := 14.0
const KEY_GAP := 2.0
const WORD_GAP := 4.0
const CAP_MIN_W := 13.0
const CAP_PAD := 8.0
const AUTHORED_SIZE := 12.0

var _source: Label
var _shown := ""
var _shown_rect := Rect2()
var _shown_size := 0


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
	# The words, and where and how big the label is: a panel that grows its
	# hint row with the text size moves the label, and the caps follow it.
	if _source.text != _shown or Rect2(_source.position, _source.size) != _shown_rect \
			or _source.get_theme_font_size("font_size") != _shown_size:
		_follow()


func refresh_glyphs() -> void:
	queue_redraw()


func _follow() -> void:
	_shown = _source.text
	_shown_rect = Rect2(_source.position, _source.size)
	_shown_size = _source.get_theme_font_size("font_size")
	position = _source.position
	size = _source.size
	queue_redraw()


## A keycap's face height for words at `font_size`: CAP_H at 12, the words'
## own size above it, on whole pixels.
static func cap_height(font_size: int) -> float:
	return roundf(CAP_H * float(font_size) / AUTHORED_SIZE)


## A gap authored at 12 px, scaled with the words and kept whole.
static func _gap(authored: float, font_size: int) -> float:
	return roundf(authored * float(font_size) / AUTHORED_SIZE)


## Where the words of a row of caps `top` px down sit: the baseline the cap
## draws its own key name on (UiDraw.draw_keycap), so caps and words share
## one line at every size - 10 px down at 12.
static func words_baseline(top: float, font_size: int) -> float:
	return top + floorf((cap_height(font_size) + float(font_size)) / 2.0) - 2.0


## A run of words' width, up to the whole pixel: the 12-px face's advances
## are whole, its scaled sizes' are not, and every cap after them would
## land between pixels.
static func text_width(font: Font, text: String, font_size: int) -> float:
	return ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)


func _draw() -> void:
	if _source == null or _shown.is_empty():
		return
	var font := get_theme_default_font()
	var font_size := _source.get_theme_font_size("font_size")
	var rect := Rect2(Vector2.ZERO, size)
	if align_left:
		# Centred in a box exactly its own width is flush left.
		rect.size.x = line_width(font, _shown, font_size)
	draw_line_of_keys(self, font, _shown, rect, font_size, _source.get_theme_color("font_color"))


## How wide draw_line_of_keys draws `text`, for a caller laying it out
## left-aligned (the evidence card).
static func line_width(font: Font, text: String, font_size: int) -> float:
	var pairs := parse(text)
	var total := 0.0
	var pair_gap := _gap(PAIR_GAP, font_size)
	for pair in pairs:
		pair[0] = InputGlyphs.keys(pair[0])
		total += _pair_width(font, pair, font_size) + pair_gap
	return maxf(0.0, total - pair_gap)


## Draw a hint line - in the grammar parse() reads - as keycaps, centred in
## `rect` of `canvas`. Shared: the title menu draws its hint the same way.
static func draw_line_of_keys(canvas: CanvasItem, font: Font, text: String, rect: Rect2,
		font_size: int, ink: Color) -> void:
	var pairs := parse(text)
	for pair in pairs:
		pair[0] = InputGlyphs.keys(pair[0])
	var pair_gap := _gap(PAIR_GAP, font_size)
	var total := 0.0
	for pair in pairs:
		total += _pair_width(font, pair, font_size) + pair_gap
	total -= pair_gap
	# On whole pixels: every width below is whole, so the line stays on them.
	var x := floorf(rect.position.x + (rect.size.x - total) / 2.0)
	var top := floorf(rect.position.y + (rect.size.y - cap_height(font_size)) / 2.0)
	for pair in pairs:
		x = _draw_pair(canvas, font, x, top, pair, font_size, ink) + pair_gap


## "LEFT/RIGHT tab · ENTER! to commit · ~time holds here" ->
## [[["LEFT", "RIGHT"], "tab", ""], [["ENTER"], "commit", "cost"],
##  [[], "time holds here", "free"]]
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
		var tag := ""
		var i := 0
		while i < words.size():
			var word := String(words[i])
			if (word == "or" or word == "/") and not keys.is_empty() \
					and i + 1 < words.size() and _is_key_word(_untagged(String(words[i + 1]))):
				i += 1
				continue
			var bare := _untagged(word)
			if not _is_key_word(bare):
				break
			if word.ends_with(COST_TAG):
				tag = "cost"
			elif word.ends_with(FREE_TAG):
				tag = "free"
			elif word.ends_with(SHUT_TAG):
				tag = "shut"
			elif word.ends_with(DANGER_TAG):
				tag = "danger"
			for key in bare.split("/", false):
				keys.append(String(key))
			i += 1
		var rest := " ".join(words.slice(i))
		if rest.begins_with("to "):
			rest = rest.substr(3)
		if keys.is_empty() and rest.begins_with(FREE_TAG):
			tag = "free"
			rest = rest.substr(1)
		elif keys.is_empty() and rest.begins_with(COST_TAG):
			tag = "cost"
			rest = rest.substr(1)
		out.append([keys, rest, tag])
	return out


static func _untagged(word: String) -> String:
	return word.trim_suffix(COST_TAG).trim_suffix(FREE_TAG).trim_suffix(SHUT_TAG).trim_suffix(DANGER_TAG)


## The ink a pair's words wear: its tag's token, else the row's own.
static func pair_tint(pair: Array, ink: Color) -> Color:
	var tag := String(pair[2]) if pair.size() > 2 else ""
	if tag == "cost":
		return Color(UiPalette.COST, ink.a)
	if tag == "free":
		return Color(UiPalette.FREE, ink.a)
	if tag == "shut":
		return Color(UiPalette.FAINT, ink.a)
	if tag == "danger":
		return Color(UiPalette.DANGER, ink.a)
	return Color(UiPalette.DIM, ink.a)


static func _is_key_word(word: String) -> bool:
	for key in word.split("/", false):
		var token := String(key)
		var single := token.length() == 1 and token.to_upper() == token and token.to_lower() != token
		# A digit is a key too: the sign-off's replay keys, one per shift.
		var digit := token.length() == 1 and token.is_valid_int()
		if not (KEYS.has(token) or single or digit):
			return false
	return not word.is_empty()


static func _pair_width(font: Font, pair: Array, font_size: int) -> float:
	var width := 0.0
	var key_gap := _gap(KEY_GAP, font_size)
	for key in pair[0]:
		width += _cap_width(font, String(key), font_size) + key_gap
	if not (pair[0] as Array).is_empty():
		width += _gap(WORD_GAP, font_size) - key_gap
	return width + text_width(font, String(pair[1]), font_size)


static func _draw_pair(canvas: CanvasItem, font: Font, x: float, top: float, pair: Array,
		font_size: int, ink: Color) -> float:
	var shut := pair.size() > 2 and String(pair[2]) == "shut"
	var start := x
	var key_gap := _gap(KEY_GAP, font_size)
	for key in pair[0]:
		x = _draw_cap(canvas, font, x, top, String(key), font_size, SHUT_ALPHA if shut else 1.0) + key_gap
	if not (pair[0] as Array).is_empty():
		x += _gap(WORD_GAP, font_size) - key_gap
	var words := String(pair[1])
	canvas.draw_string(font, Vector2(x, words_baseline(top, font_size)), words, HORIZONTAL_ALIGNMENT_LEFT,
		-1, font_size, pair_tint(pair, ink))
	var end := x + text_width(font, words, font_size)
	if shut:
		# Struck through, cap and words, like the locked card's footer.
		canvas.draw_rect(Rect2(start - 1.0, top + floorf(cap_height(font_size) / 2.0), end - start + 2.0, 1.0),
			pair_tint(pair, ink))
	return end


static func _cap_width(font: Font, key: String, font_size: int) -> float:
	var least := _gap(CAP_MIN_W, font_size)
	if ARROWS.has(key):
		return least
	return maxf(least, text_width(font, key, font_size) + _gap(CAP_PAD, font_size))


## A keycap (UiDraw.draw_keycap), the key on it, as tall as the words.
static func _draw_cap(canvas: CanvasItem, font: Font, x: float, top: float, key: String,
		font_size: int, alpha: float = 1.0) -> float:
	var width := _cap_width(font, key, font_size)
	UiDraw.draw_keycap(canvas, Rect2(x, top, width, cap_height(font_size)), key, CAP_INK, false, font,
		font_size, alpha)
	return x + width
