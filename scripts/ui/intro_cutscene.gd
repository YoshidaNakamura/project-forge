extends Control

## The intro cutscene (T1, 10/12/2026): six frames that flicker on and cut
## out, before shift one's opening lines, the first time the game is played.
## Minh's brief: a newcomer should come away knowing three things - what the
## game is for (goal), what playing it feels like (experience), and whether
## the road ahead is worth being curious about (journey). Each frame answers
## one of them; none tells the twist, the ending or who did it.
##
## Pictures are the game's own: the title's starfield, the crowd, the rooms'
## painted backdrops cut close, the worker, the camera still, the wordmark -
## with black, a caption and CRT noise. No new image was made for it.
## ESC (pad B or START) skips it; any other key, click, tap or pad button
## first puts the frame's words up whole, then goes on to the next frame
## (stranger review 10/12, item 1: one stray press used to throw the whole
## 45-70 s away). A short guard keeps the ENTER that began the shift from
## counting; the mouse wheel counts for nothing. With the steady-motion
## setting on, frames cut in and out without flicker, pan or noise.
## Single-threaded and timer-free: the clock is step(), driven by _process,
## so the web build (nothreads) and the tests run the same code.

signal finished
signal frame_shown(index: int)

## The script (docs/intro-script-options.md, script A, 10/12 rewrite after
## Minh found the first words too short and too AI-sounding): the night
## auditor before you, moved to days, left a tape on the hand unit. Each
## frame answers one of Minh's three questions ("answers"); none tells the
## twist or the ending. Frames hold for their own words (seconds_for).
const FRAMES := [
	{"id": "ark", "answers": "journey", "text": "They gave you my nights, then. Every bunk on this ship is shared; someone's asleep in yours already."},  # i18n: text
	{"id": "bay", "answers": "experience", "text": "Bay C sits at four degrees and the seals fog up if you breathe on them. Check the seal, not its tag. I caught two wrong tags last week."},  # i18n: text
	{"id": "camera", "answers": "journey", "text": "Lane 2's camera keeps stills of an empty aisle all night. Some nights its clock and the log are a minute apart. I never found out which was wrong."},  # i18n: text
	{"id": "time", "answers": "experience", "text": "Walk and read all you like, that's free. Every COMMIT goes in the log under your name, and you get seven a night. I wasted two my first week."},  # i18n: text
	{"id": "decks", "answers": "journey", "text": "After Bay C they rotate you: Growth Ring B, then G. My jacket still smells of Ring B's reclaim water. Nobody ever told me what they keep on G."},  # i18n: text
	{"id": "report", "answers": "goal", "text": "At the end you file a report, and Ilyan, the bay super, reads every line. Log only what you can prove."},  # i18n: text
]
## The hint, in keyboard words; InputGlyphs.line() makes them A and B on a pad.
const SKIP_HINT := "ENTER next · ESC skip"  # i18n
const SKIP_HINT_CLICK := "CLICK next · ESC skip"  # i18n
## Whose words these are, over the text: a person on the ship, not a narrator.
const SOURCE := "HANDOVER TAPE, NIGHT AUDIT"  # i18n

## Reading pace (Minh, 10/12): about 15 characters a second, so a frame holds
## for its own words in the player's language. A Chinese or Japanese
## character carries about two Latin letters' worth of reading.
const READ_CPS := 15.0
## The words type in quicker than they are read, then hold.
const TYPE_CPS := 45.0
const HOLD_AFTER := 1.0
const MIN_SECONDS := 5.0

const SCREEN := Vector2(640, 360)
const CAPTION_SIZE := 12
const CAPTION_LINES := 4
const SOURCE_SIZE := 12
## The text box: the source line, then up to four lines of words. Narrower
## than the screen so a line reads at about 85 letters, not 110 (item 6).
const BOX := Rect2(120, 262, 400, 82)
const CAPTION_WIDTH := 380.0
const HINT_SIZE := 12
## A press this soon after the intro starts is the one that started it.
const SKIP_GUARD := 0.4
## Japanese wraps only after these (item 7: lines broke inside words, "見つ /
## けた。"); every other pair of characters is held together by a word joiner.
const JA_BREAK_AFTER := "、。！？」』"
const WORD_JOINER := 0x2060
## How long a frame takes to flicker on, and to cut out at its end.
const ON_SECONDS := 0.36
const OFF_SECONDS := 0.3
const STEADY_OFF := 0.2

const STARS := preload("res://assets/art/title_backdrop.png")
const CROWD := preload("res://assets/art/crowd_hd.png")
const CARGO := preload("res://assets/art/backdrops/cargo_backdrop.png")
const WORKER := preload("res://assets/art/worker.png")
const CAMERA := preload("res://assets/art/surveillance.png")
const GROWTH := preload("res://assets/art/backdrops/growth_backdrop.png")
const HOLDING := preload("res://assets/art/backdrops/holding_backdrop.png")
const WORDMARK := preload("res://assets/ui/wordmark.png")
## The monitor sprite's STILL time (23:14:02), in sprite pixels. It is shift
## one's answer - the still is from before the 23:19 breach - so the intro
## covers it and draws a lost clock instead (stranger review 10/12, item 2).
const CAMERA_CLOCK_MASK := Rect2(31, 31, 29, 5)
## Left edges of the six digit cells and the two colons under the mask.
const CLOCK_DIGITS := [32, 36, 42, 46, 52, 56]
const CLOCK_COLONS := [40, 50]
## The time frame shows one pip per action of the night: shift one's
## action_budget, the "seven" the tape speaks of (review item 3), all in
## the HUD's spent-time amber: no colour steps the shift's own thresholds
## do not have.
const ACTION_PIPS := 7

## Crops of the rooms' painted backdrops (1280x720, two art px per screen px
## would blur; these are drawn one to one). The holding crop keeps below the
## cell with the animal in it.
const BAY_CROP := Rect2(300, 212, 640, 360)
const BAY_PAN := 24.0
const GROWTH_CROP := Rect2(80, 150, 640, 360)
const HOLDING_CROP := Rect2(640, 360, 640, 360)
const DECK_CUT := 0.6
const CROWD_CELL := Vector2(48, 40)
const WORKER_CELL := Vector2(32, 48)

const BLACK := Color(0.008, 0.01, 0.018, 1.0)

var _clock := 0.0
var _over := false
var _skipped := false
var _finished_sent := false
var _shown := -1
var _caption: Label
var _hint: Label
var _source: Label
## Each frame's seconds and words in the language of the moment it was presented,
## and the words as drawn (with break marks, in Japanese).
var _seconds: Array[float] = []
var _texts: Array[String] = []
var _drawn: Array[String] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = SCREEN
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_labels()


func present() -> void:
	_clock = 0.0
	_over = false
	_skipped = false
	_finished_sent = false
	_shown = -1
	_measure()
	_build_labels()
	visible = true
	set_process(true)
	_update()


func total_seconds() -> float:
	if _seconds.is_empty():
		_measure()
	var total := 0.0
	for seconds in _seconds:
		total += seconds
	return total


## How long a frame holds for a text: the flicker on, the reading, a breath,
## the cut out.
static func seconds_for(text: String) -> float:
	var reading := reading_weight(text) / READ_CPS
	return maxf(MIN_SECONDS, ON_SECONDS + reading + HOLD_AFTER + OFF_SECONDS)


static func reading_weight(text: String) -> float:
	var weight := 0.0
	for i in text.length():
		var cp := text.unicode_at(i)
		var wide := (cp >= 0x3000 and cp <= 0x9FFF) or (cp >= 0xFF00 and cp <= 0xFFEF)
		weight += 2.0 if wide else 1.0
	return weight


func frame_seconds(index: int) -> float:
	if _seconds.is_empty():
		_measure()
	return _seconds[clampi(index, 0, _seconds.size() - 1)]


func _measure() -> void:
	_seconds.clear()
	_texts.clear()
	_drawn.clear()
	var lang := TranslationServer.get_locale()
	for frame in FRAMES:
		var text := tr(String(frame["text"]))
		_texts.append(text)
		_drawn.append(breakable(text, lang))
		_seconds.append(seconds_for(text))


## The text as the caption draws it: in Japanese a word joiner between every
## two characters except after a stop or a comma, so a line breaks only
## there. Other languages wrap at their spaces (or anywhere, in Chinese,
## where that is the custom) and are left as they are.
static func breakable(text: String, lang: String) -> String:
	if not lang.begins_with("ja") or text.is_empty():
		return text
	var joiner := char(WORD_JOINER)
	var out := ""
	for i in text.length():
		var ch := text[i]
		out += ch
		if i < text.length() - 1 and not JA_BREAK_AFTER.contains(ch) and ch != " " and text[i + 1] != " ":
			out += joiner
	return out


func step(delta: float) -> void:
	if _over:
		return
	_clock += maxf(delta, 0.0)
	if _clock >= total_seconds():
		_finish()
		return
	_update()


## For the capture tool and the tests: stand still at a moment of the intro.
func seek(seconds: float) -> void:
	_clock = clampf(seconds, 0.0, total_seconds() - 0.001)
	_update()


func seek_frame(index: int) -> void:
	var i := clampi(index, 0, FRAMES.size() - 1)
	# The moment every word has typed in, before the cut.
	if _texts.is_empty():
		_measure()
	var typed := ON_SECONDS + float(_texts[i].length()) / TYPE_CPS + 0.3
	seek(_frame_start(i) + minf(typed, frame_seconds(i) - OFF_SECONDS - 0.05))


func skip() -> void:
	if _over:
		return
	_skipped = true
	_finish()


## A press that is not a skip: the words still typing in go up whole; words
## already up give way to the next frame; past the last frame it ends, as if
## it had run out (not a skip).
func advance() -> void:
	if _over:
		return
	if _texts.is_empty():
		_measure()
	var i := _index_at(_clock)
	var start := _frame_start(i)
	var typed_at := start + ON_SECONDS + float(_texts[i].length()) / TYPE_CPS + 0.01
	var cut_at := start + frame_seconds(i) - OFF_SECONDS - 0.01
	if not UiMotion.steady and _clock < typed_at and typed_at < cut_at:
		_clock = typed_at
		_update()
		return
	if i >= FRAMES.size() - 1:
		_finish()
		return
	_clock = _frame_start(i + 1)
	_update()


func is_over() -> bool:
	return _over


func ended_by_skip() -> bool:
	return _skipped


func frame_index() -> int:
	if _over:
		return -1
	return _index_at(_clock)


func caption_visible() -> bool:
	if _over:
		return false
	var i := _index_at(_clock)
	var local := _clock - _frame_start(i)
	var length := frame_seconds(i)
	if UiMotion.steady:
		return local < length - STEADY_OFF
	return local >= ON_SECONDS and local < length - OFF_SECONDS


## The words on screen now: as far as they have typed in.
func caption_text() -> String:
	if not caption_visible() or _caption == null:
		return ""
	var i := _index_at(_clock)
	var whole := _texts[i] if i < _texts.size() else _caption.text
	var shown := _typed_count()
	if shown < 0:
		return whole
	return whole.substr(0, shown)


func source_text() -> String:
	return tr(SOURCE)


## How many characters have typed in; -1 for all of them.
func _typed_count() -> int:
	if UiMotion.steady or _texts.is_empty():
		return -1
	var i := _index_at(_clock)
	var local := _clock - _frame_start(i) - ON_SECONDS
	var count := int(floorf(maxf(local, 0.0) * TYPE_CPS))
	return -1 if count >= _texts[i].length() else count


func skip_hint_text() -> String:
	var words := SKIP_HINT_CLICK if InputGlyphs.mouse and not InputGlyphs.pad else SKIP_HINT
	return InputGlyphs.line(tr(words))


## How much of the frame's picture is lit now, 0 (black) to 1: the flicker.
func light() -> float:
	if _over:
		return 0.0
	var i := _index_at(_clock)
	return _light_at(_clock - _frame_start(i), frame_seconds(i))


const WHEEL := [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]

## A hidden tab, an alt-tab or a load hitch hands over one long frame; capped,
## so it cannot run the intro out unseen and mark it seen.
const MAX_FRAME_STEP := 0.1


func _process(delta: float) -> void:
	step(minf(delta, MAX_FRAME_STEP))


func _input(event: InputEvent) -> void:
	if _over or not visible:
		return
	var press := false
	var skips := false
	if event is InputEventKey:
		var key := event as InputEventKey
		press = key.pressed and not key.echo
		skips = key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		# A wheel turn arrives as a pressed button (item 9): not a press.
		press = button.pressed and not WHEEL.has(button.button_index)
	elif event is InputEventJoypadButton:
		var pad := event as InputEventJoypadButton
		press = pad.pressed
		skips = pad.button_index == JOY_BUTTON_B or pad.button_index == JOY_BUTTON_START
	elif event is InputEventScreenTouch:
		press = (event as InputEventScreenTouch).pressed
	# The intro takes every press, so the device watch under it never hears
	# them: it notes the device itself, so its own hint (and every hint after
	# it) speaks of the keyboard, the mouse or the pad in hand.
	if InputGlyphs.note(event) and is_inside_tree():
		get_tree().call_group(InputGlyphs.GROUP, "refresh_glyphs")
	if not press:
		return
	# Every press is the intro's while it stands: nothing under it acts on one.
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
	if _clock < SKIP_GUARD:
		return
	if skips:
		skip()
	else:
		advance()


func _finish() -> void:
	if _over:
		return
	_over = true
	set_process(false)
	visible = false
	if not _finished_sent:
		_finished_sent = true
		finished.emit()


func _frame_start(index: int) -> float:
	var start := 0.0
	for i in index:
		start += frame_seconds(i)
	return start


func _index_at(t: float) -> int:
	var start := 0.0
	for i in FRAMES.size():
		start += frame_seconds(i)
		if t < start:
			return i
	return FRAMES.size() - 1


## A tube coming on: dark, a blink, dark, half, dark, then on; at the end a
## cut, one last blink, black. Steady motion: on at once, a plain cut.
func _light_at(local: float, length: float) -> float:
	if UiMotion.steady:
		return 0.0 if local >= length - STEADY_OFF else 1.0
	if local < 0.1:
		return 0.0
	if local < 0.16:
		return 1.0
	if local < 0.24:
		return 0.0
	if local < 0.3:
		return 0.6
	if local < ON_SECONDS:
		return 0.0
	var left := length - local
	if left < OFF_SECONDS:
		if left < 0.16:
			return 0.0
		if left < 0.22:
			return 0.7
		return 0.0
	return 1.0


func _update() -> void:
	var i := _index_at(_clock)
	if i != _shown:
		while _shown < i:
			_shown += 1
			frame_shown.emit(_shown)
	if _caption != null:
		_caption.text = _drawn[i] if i < _drawn.size() else tr(String(FRAMES[i]["text"]))
		_caption.visible_characters = _drawn_count(i, _typed_count())
		_caption.modulate.a = light() if caption_visible() else 0.0
	if _source != null:
		_source.text = source_text()
		_source.modulate.a = light() if caption_visible() else 0.0
	if _hint != null:
		_hint.text = skip_hint_text()
		_hint.visible = _clock >= SKIP_GUARD
	queue_redraw()


## The typed count in the drawn text, where word joiners sit between letters.
func _drawn_count(index: int, typed: int) -> int:
	if typed < 0 or index >= _drawn.size():
		return typed
	var drawn := _drawn[index]
	var letters := 0
	for j in drawn.length():
		if drawn.unicode_at(j) == WORD_JOINER:
			continue
		if letters == typed:
			return j
		letters += 1
	return -1


func _build_labels() -> void:
	if _caption != null:
		return
	_caption = Label.new()
	_caption.name = "Caption"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.position = BOX.position + Vector2(10, 21)
	_caption.size = Vector2(CAPTION_WIDTH, BOX.size.y - 23)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_caption.clip_text = true
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", CAPTION_SIZE)
	_caption.add_theme_color_override("font_color", UiPalette.INK)
	_caption.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_caption.add_theme_constant_override("shadow_offset_x", 1)
	_caption.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_caption)
	_source = Label.new()
	_source.name = "Source"
	_source.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_source.position = BOX.position + Vector2(10, 5)
	_source.size = Vector2(BOX.size.x - 20, SOURCE_SIZE + 4)
	_source.add_theme_font_size_override("font_size", SOURCE_SIZE)
	# The words' own face and size: the wide face at 12 px looked bigger than
	# the words under it (item 6). Colour alone sets it apart.
	_source.add_theme_color_override("font_color", UiPalette.HEAD)
	add_child(_source)
	_hint = Label.new()
	_hint.name = "SkipHint"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.position = Vector2(BOX.end.x - 310, BOX.end.y + 2)
	_hint.size = Vector2(310, HINT_SIZE + 4)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", HINT_SIZE)
	_hint.add_theme_color_override("font_color", UiPalette.DIM)
	add_child(_hint)


# --- Drawing ------------------------------------------------------------------


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), BLACK)
	if _over:
		return
	var i := _index_at(_clock)
	var local := _clock - _frame_start(i)
	var lit := light()
	if lit <= 0.0:
		return
	var tint := Color(lit, lit, lit, 1.0)
	match String(FRAMES[i]["id"]):
		"ark":
			_draw_ark(local, tint)
		"bay":
			_draw_bay(local, tint)
		"camera":
			_draw_camera(local, tint)
		"time":
			_draw_time(local, tint)
		"decks":
			_draw_decks(local, tint)
		"report":
			_draw_report(local, tint)
	# The caption's band, then the screen's own grain over everything.
	# The tape's transcript box: dark, a steel edge on top, a red REC dot.
	draw_rect(BOX, Color(0.0, 0.0, 0.0, 0.72))
	draw_rect(Rect2(BOX.position, Vector2(BOX.size.x, 1)), Color(UiPalette.EDGE, lit))
	if UiMotion.steady or int(_clock * 2.0) % 2 == 0:
		draw_rect(Rect2(BOX.end.x - 14, BOX.position.y + 8, 4, 4), Color(UiPalette.ALERT, lit))
	var heavy := String(FRAMES[i]["id"]) == "camera"
	_draw_noise(i, heavy)
	_draw_scanlines()


func _drift(local: float, distance: float, length: float) -> float:
	if UiMotion.steady:
		return 0.0
	return roundf(distance * clampf(local / length, 0.0, 1.0))


func _draw_ark(local: float, tint: Color) -> void:
	var x := -_drift(local, 8.0, frame_seconds(0))
	draw_texture_rect(STARS, Rect2(x, 0, SCREEN.x + 8, SCREEN.y), false, tint)
	# A low glow behind the queue, so the figures read as figures.
	for band in 12:
		var y := 104.0 + float(band) * 10.0
		draw_rect(Rect2(0, y, SCREEN.x, 10), Color(UiPalette.EDGE, (0.04 + 0.035 * float(band)) * tint.r))
	# A queue of people as silhouettes, rim-lit from above.
	var cols := int(CROWD.get_width() / CROWD_CELL.x)
	var rows := int(CROWD.get_height() / CROWD_CELL.y)
	var scale := 2.0
	var cell := CROWD_CELL * scale
	var count := int(ceilf(SCREEN.x / (cell.x - 18.0))) + 1
	for n in count:
		var pick := (n * 7 + 3) % (cols * rows)
		var src := Rect2(Vector2(pick % cols, floori(float(pick) / float(cols))) * CROWD_CELL, CROWD_CELL)
		var at := Vector2(-10.0 + float(n) * (cell.x - 18.0), 150.0 + float((n * 5) % 3) * 4.0)
		draw_texture_rect_region(CROWD, Rect2(at + Vector2(0, -1), cell), src, Color(UiPalette.HEAD, 0.9 * tint.r))
		draw_texture_rect_region(CROWD, Rect2(at, cell), src, Color(0, 0, 0, 1))
	draw_rect(Rect2(0, 226, SCREEN.x, SCREEN.y - 226), Color(0, 0, 0, 1))


func _draw_bay(local: float, tint: Color) -> void:
	var crop := BAY_CROP
	crop.position.x += _drift(local, BAY_PAN, frame_seconds(1))
	draw_texture_rect_region(CARGO, Rect2(Vector2.ZERO, SCREEN), crop, tint)
	var src := Rect2(Vector2.ZERO, WORKER_CELL)
	draw_texture_rect_region(WORKER, Rect2(Vector2(276, 174), WORKER_CELL), src, tint)


func _draw_camera(local: float, tint: Color) -> void:
	var scale := 4.0
	var art := Vector2(CAMERA.get_width(), CAMERA.get_height()) * scale
	var roll := 0.0
	if not UiMotion.steady:
		var beat := int(local * 6.0)
		roll = float((beat * 37) % 7 - 3) if beat % 5 == 2 else 0.0
	var at := ((SCREEN - art) * 0.5).floor() + Vector2(0, -30 + roll)
	draw_texture_rect(CAMERA, Rect2(at, art), false, tint)
	_draw_lost_clock(at, scale, tint, CAMERA_CLOCK_MASK)
	# A bright band rolling down the monitor, as on an old tube.
	if not UiMotion.steady:
		var band_y := at.y + fmod(local * 90.0, art.y)
		draw_rect(Rect2(at.x, band_y, art.x, 6), Color(1, 1, 1, 0.08 * tint.r))


func _draw_lost_clock(at: Vector2, scale: float, tint: Color, mask: Rect2) -> void:
	draw_rect(Rect2(at + mask.position * scale, mask.size * scale), Color(Color8(16, 22, 32), tint.r))
	var lit := Color(Color8(200, 208, 216), tint.r)
	for x in CLOCK_DIGITS:
		draw_rect(Rect2(at + Vector2(x, 33) * scale, Vector2(3, 1) * scale), lit)
	for x in CLOCK_COLONS:
		draw_rect(Rect2(at + Vector2(x, 32) * scale, Vector2(scale, scale)), lit)
		draw_rect(Rect2(at + Vector2(x, 34) * scale, Vector2(scale, scale)), lit)


func _draw_time(local: float, tint: Color) -> void:
	var size := 20.0
	var gap := 12.0
	var width := size * ACTION_PIPS + gap * (ACTION_PIPS - 1)
	var left := floorf((SCREEN.x - width) * 0.5)
	for n in ACTION_PIPS:
		var at := Vector2(left + float(n) * (size + gap), 150)
		var on := UiMotion.steady or local >= 0.7 + float(n) * 0.45
		if on:
			draw_rect(Rect2(at, Vector2(size, size)), Color(UiPalette.COST, tint.r))
		else:
			draw_rect(Rect2(at, Vector2(size, size)), Color(UiPalette.FAINT, tint.r), false, 1.0)
	draw_rect(Rect2(left, 180, width, 1), Color(UiPalette.EDGE, tint.r))


func _draw_decks(local: float, tint: Color) -> void:
	var cut := int(local / DECK_CUT) if not UiMotion.steady else 3
	var growth := cut % 2 == 0 and cut < 4
	if growth:
		draw_texture_rect_region(GROWTH, Rect2(Vector2.ZERO, SCREEN), GROWTH_CROP, tint)
	else:
		draw_texture_rect_region(HOLDING, Rect2(Vector2.ZERO, SCREEN), HOLDING_CROP, tint)
	# A dark edge on each cut: the picture is a glimpse, not a tour.
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, 0.25))


func _draw_report(_local: float, tint: Color) -> void:
	var scale := 2.0
	var art := Vector2(WORDMARK.get_width(), WORDMARK.get_height()) * scale
	var at := ((SCREEN - art) * 0.5).floor() + Vector2(0, -40)
	draw_texture_rect(WORDMARK, Rect2(at, art), false, tint)


func _draw_noise(index: int, heavy: bool) -> void:
	if UiMotion.steady:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(index * 100003 + int(_clock * 20.0))
	var dots := 160 if heavy else 40
	for _n in dots:
		var p := Vector2(rng.randi_range(0, int(SCREEN.x) - 2), rng.randi_range(0, int(SCREEN.y) - 1))
		var w := float(rng.randi_range(1, 3 if heavy else 2))
		draw_rect(Rect2(p, Vector2(w, 1)), Color(1, 1, 1, rng.randf_range(0.04, 0.18 if heavy else 0.1)))


func _draw_scanlines() -> void:
	var y := 0.0
	while y < SCREEN.y:
		draw_rect(Rect2(0, y, SCREEN.x, 1), Color(0, 0, 0, 0.22))
		y += 2.0
