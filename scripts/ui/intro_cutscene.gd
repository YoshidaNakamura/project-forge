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
## Any key, click or pad button skips it (after a short guard, so the ENTER
## that began the shift is not taken as a skip). With the steady-motion
## setting on, frames cut in and out without flicker, pan or noise.
## Single-threaded and timer-free: the clock is step(), driven by _process,
## so the web build (nothreads) and the tests run the same code.

signal finished
signal frame_shown(index: int)

## The storyboard (forge-status.md, 10/12). "answers": which of Minh's three
## questions the frame is there for. Captions are at most eight words.
const FRAMES := [
	{"id": "ark", "seconds": 3.5, "answers": "goal", "text": "A crowded ship. You work the night shift."},  # i18n: text
	{"id": "bay", "seconds": 3.5, "answers": "experience", "text": "Walk the bay. Check every seal."},  # i18n: text
	{"id": "camera", "seconds": 4.0, "answers": "journey", "text": "The camera and the log disagree."},  # i18n: text
	{"id": "time", "seconds": 3.5, "answers": "experience", "text": "No fights. Every action costs time."},  # i18n: text
	{"id": "decks", "seconds": 4.0, "answers": "journey", "text": "Three decks. Each one hides something."},  # i18n: text
	{"id": "report", "seconds": 3.5, "answers": "goal", "text": "Find the truth. File your report."},  # i18n: text
]
const SKIP_HINT := "Press any key to skip"  # i18n

const SCREEN := Vector2(640, 360)
const CAPTION_SIZE := 24
const CAPTION_Y := 288.0
const HINT_SIZE := 12
## A press this soon after the intro starts is the one that started it.
const SKIP_GUARD := 0.4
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

## Crops of the rooms' painted backdrops (1280x720, two art px per screen px
## would blur; these are drawn one to one). The holding crop keeps below the
## cell with the animal in it.
const BAY_CROP := Rect2(300, 172, 640, 360)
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
	_build_labels()
	visible = true
	set_process(true)
	_update()


func total_seconds() -> float:
	var total := 0.0
	for frame in FRAMES:
		total += float(frame["seconds"])
	return total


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
	seek(_frame_start(i) + minf(1.2, float(FRAMES[i]["seconds"]) * 0.5))


func skip() -> void:
	if _over:
		return
	_skipped = true
	_finish()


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
	var length := float(FRAMES[i]["seconds"])
	if UiMotion.steady:
		return local < length - STEADY_OFF
	return local >= ON_SECONDS and local < length - OFF_SECONDS


func caption_text() -> String:
	if not caption_visible() or _caption == null:
		return ""
	return _caption.text


func skip_hint_text() -> String:
	return tr(SKIP_HINT)


## How much of the frame's picture is lit now, 0 (black) to 1: the flicker.
func light() -> float:
	if _over:
		return 0.0
	var i := _index_at(_clock)
	return _light_at(_clock - _frame_start(i), float(FRAMES[i]["seconds"]))


## A hidden tab, an alt-tab or a load hitch hands over one long frame; capped,
## so it cannot run the intro out unseen and mark it seen.
const MAX_FRAME_STEP := 0.1


func _process(delta: float) -> void:
	step(minf(delta, MAX_FRAME_STEP))


func _input(event: InputEvent) -> void:
	if _over or not visible:
		return
	var press := false
	if event is InputEventKey:
		var key := event as InputEventKey
		press = key.pressed and not key.echo
	elif event is InputEventMouseButton:
		press = (event as InputEventMouseButton).pressed
	elif event is InputEventJoypadButton:
		press = (event as InputEventJoypadButton).pressed
	elif event is InputEventScreenTouch:
		press = (event as InputEventScreenTouch).pressed
	if not press:
		return
	# Every press is the intro's while it stands: nothing under it acts on one.
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
	if _clock >= SKIP_GUARD:
		skip()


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
		start += float(FRAMES[i]["seconds"])
	return start


func _index_at(t: float) -> int:
	var start := 0.0
	for i in FRAMES.size():
		start += float(FRAMES[i]["seconds"])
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
		_caption.text = tr(String(FRAMES[i]["text"]))
		_caption.modulate.a = light() if caption_visible() else 0.0
	if _hint != null:
		_hint.text = skip_hint_text()
		_hint.visible = _clock >= SKIP_GUARD
	queue_redraw()


func _build_labels() -> void:
	if _caption != null:
		return
	_caption = Label.new()
	_caption.name = "Caption"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.position = Vector2(20, CAPTION_Y)
	_caption.size = Vector2(600, CAPTION_SIZE + 8)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", CAPTION_SIZE)
	_caption.add_theme_color_override("font_color", UiPalette.INK)
	_caption.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_caption.add_theme_constant_override("shadow_offset_x", 1)
	_caption.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_caption)
	_hint = Label.new()
	_hint.name = "SkipHint"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.position = Vector2(320, 340)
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
	draw_rect(Rect2(0, CAPTION_Y - 6, SCREEN.x, CAPTION_SIZE + 18), Color(0, 0, 0, 0.55 * lit))
	var heavy := String(FRAMES[i]["id"]) == "camera"
	_draw_noise(i, heavy)
	_draw_scanlines()


func _drift(local: float, distance: float, length: float) -> float:
	if UiMotion.steady:
		return 0.0
	return roundf(distance * clampf(local / length, 0.0, 1.0))


func _draw_ark(local: float, tint: Color) -> void:
	var x := -_drift(local, 8.0, 3.5)
	draw_texture_rect(STARS, Rect2(x, 0, SCREEN.x + 8, SCREEN.y), false, tint)
	# A low glow behind the queue, so the figures read as figures.
	for band in 12:
		var y := 150.0 + float(band) * 10.0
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
		var at := Vector2(-10.0 + float(n) * (cell.x - 18.0), 196.0 + float((n * 5) % 3) * 4.0)
		draw_texture_rect_region(CROWD, Rect2(at + Vector2(0, -1), cell), src, Color(UiPalette.HEAD, 0.9 * tint.r))
		draw_texture_rect_region(CROWD, Rect2(at, cell), src, Color(0, 0, 0, 1))
	draw_rect(Rect2(0, 272, SCREEN.x, SCREEN.y - 272), Color(0, 0, 0, 1))


func _draw_bay(local: float, tint: Color) -> void:
	var crop := BAY_CROP
	crop.position.x += _drift(local, BAY_PAN, 3.5)
	draw_texture_rect_region(CARGO, Rect2(Vector2.ZERO, SCREEN), crop, tint)
	var src := Rect2(Vector2.ZERO, WORKER_CELL)
	draw_texture_rect_region(WORKER, Rect2(Vector2(276, 214), WORKER_CELL), src, tint)


func _draw_camera(local: float, tint: Color) -> void:
	var scale := 4.0
	var art := Vector2(CAMERA.get_width(), CAMERA.get_height()) * scale
	var roll := 0.0
	if not UiMotion.steady:
		var beat := int(local * 6.0)
		roll = float((beat * 37) % 7 - 3) if beat % 5 == 2 else 0.0
	var at := ((SCREEN - art) * 0.5).floor() + Vector2(0, -30 + roll)
	draw_texture_rect(CAMERA, Rect2(at, art), false, tint)
	# A bright band rolling down the monitor, as on an old tube.
	if not UiMotion.steady:
		var band_y := at.y + fmod(local * 90.0, art.y)
		draw_rect(Rect2(at.x, band_y, art.x, 6), Color(1, 1, 1, 0.08 * tint.r))


func _draw_time(local: float, tint: Color) -> void:
	var colors := [UiPalette.OK, UiPalette.CAUTION, UiPalette.ALERT]
	var size := 20.0
	var gap := 14.0
	var width := size * 3.0 + gap * 2.0
	var left := floorf((SCREEN.x - width) * 0.5)
	for n in 3:
		var at := Vector2(left + float(n) * (size + gap), 150)
		var on := UiMotion.steady or local >= 0.7 + float(n) * 0.7
		if on:
			draw_rect(Rect2(at, Vector2(size, size)), Color(colors[n], tint.r))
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
