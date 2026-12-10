extends Control

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")

const INSTRUCTION_TITLE := "HOW THE SHIFT RUNS"  # i18n
## The rule page's two cues, found in the shift's time rule. In another
## language they are their translations, which the translated time rule must
## carry word for word (tools/check_translations.py holds it to that).
const INSTRUCTION_COST := "COMMIT"  # i18n
const INSTRUCTION_FREE := "Walking, reading and the case board"  # i18n

## Where the game talks.
##
## A compact box along the bottom third, the way the room stays in view while
## someone speaks: an amber name tab riding the box's top edge, a framed face
## on the left when the speaker has one, a reading column sized for the eye,
## and a blinking mark that says the line is finished. Endings leave the box
## behind entirely - the room drops under a veil and the verdict takes the
## middle of the screen.
##
## Every mode restyles the same four nodes the tests watch. Visibility and
## text semantics never change with the look.

signal confirmed
signal cancelled
signal dismissed
## O, or a click on its words, on a ceremony card that carries a code. The
## card stays up: a browser only opens the tab from the press itself.
signal form_requested
## A ceremony is coming up: Main clears the HUD, the marker, the glints, the
## prompt and the captions from behind it.
signal ceremony_started
## A held line has arrived (present_held): Main lifts the camera for it then,
## not while it was unseen.
signal hold_ended

## How a line comes on: the usual pop; a ceremony's cover; or held unseen
## for a beat after a commit (present_held).
enum Arrival { POP, COVER, HELD }

var speaker_label: Label
var body_label: RichTextLabel
var awaiting_confirmation := false
var portrait: TextureRect

## The endings deserve gravity: bigger centred title in the ending's own
## colour, slower reveal. Ceremony restyles the same panel the tests watch -
## visibility and text semantics are untouched.
var _ceremony := false
var _reveal_speed := 300.0
var _text_scale := 1.0
## Where the box (or the plate) begins, from the last layout - box_top().
var _box_top := BOX_BOTTOM - BOX_HEIGHT

## Speaker faces, 160px masters drawn at 80 - 1:1 with the screen at the
## shipped 2x scale. Recorded supervisors stay voices on purpose.
const PORTRAITS := {
	"MARA": "res://assets/art/portraits/mara.png",
	"RASK": "res://assets/art/portraits/rask.png",
	"HOLM": "res://assets/art/portraits/holm.png",
}
const FACE := 80.0

const INK := UiPalette.INK
const AMBER := UiPalette.COST
## A plain line's way on, as a keycap row like every screen's (R3-02): the
## key and the mark. KeyHint keeps the words; ContinueKeys draws them.
const KEY_CONTINUE := "ENTER ▼"
## A ceremony's way on, once its words are out: keycaps, like every screen's.
const CEREMONY_CONTINUE := "ENTER continue"  # i18n
const KEY_CONFIRM := "ENTER!  commit    ESC~  back"  # i18n

## Box geometry at text scale 1.0, in the 640x360 frame. The box grows upward
## with the accessibility text size so larger text never loses its last line.
const BOX_LEFT := 12.0
const BOX_RIGHT := 628.0
const BOX_BOTTOM := 354.0
const BOX_HEIGHT := 108.0
## The body's room inside the box: BODY_TOP px above it, 4 below.
const BODY_PAD := 14.0
const BODY_TOP := 10.0
const BODY_LEFT_PLAIN := 26.0
const BODY_LEFT_PORTRAIT := 114.0
const BODY_RIGHT := 616.0
## The continue mark's row: its keycaps are drawn at the hint's own KEYS_SIZE
## whatever the text size, right-aligned to BODY_RIGHT, in a row a line tall
## whose bottom sits KEY_ROW_DROP px above the box's bottom. A body whose
## lines would run under the caps ends above the row instead (fit): the box
## grows by the row - a line plus KEY_ROW_PAD, the row's drop less the
## body's own 4 px below.
const KEYS_SIZE := 12
const KEY_ROW_DROP := 6.0
const KEY_ROW_PAD := 2.0
## The reading column (studio review, BUG-02): at most MEASURE px at text
## size 1 - some sixty-five characters of the pixel face, a line the eye can
## travel back from - centred in the box when no face stands beside it. The
## box keeps its height for a line that fits it; a longer one wraps into the
## box's full width, or grows the box (below).
const MEASURE := 400.0
## The box grows for a line the TEXT SIZE setting makes too tall for it
## (R3-09), up to BOX_CAP canvas px - the room still shows above it. Past the
## cap the body scrolls instead, and the ▼ pages it. The body gets every row
## its lines measure (R3-08's leftovers): the two-texel slack that once let
## an eight-line body keep a box two rows short of it cost those lines their
## descenders to the label's clip.
const BOX_CAP := 190.0

## Ceremony: a film title card. No box - the whole screen goes to the
## panel's fill and the verdict stands in the middle of it, the words under
## it in a centred MEASURE-px column, left-aligned (studio review round 2,
## R2-09). The cover steps in on the canvas grid in the house dither - a
## quarter, a half, three quarters, whole - VEIL_STEP_S a step, and the words
## start only once it is whole: nothing of the room or the HUD stands behind
## a verdict, not even for a frame of typing.
const CEREMONY_TITLE := Rect2(20, 118, 600, 40)
const CEREMONY_BODY := Rect2(120, 176, 400, 120)
const CEREMONY_KEY := Rect2(20, 318, 600, 12)
## The accent under the title. It has to follow a title that climbs, or it cuts the words.
const CEREMONY_RULE := Rect2(280, 162, 80, 1)
## A sign-off that carries a code, the form line and the follow line no longer
## fits CEREMONY_BODY at the larger text sizes, and the last lines ran onto
## the key row. Wider first, centred on x 320; only then may the body climb.
const CEREMONY_BODY_WIDE := 480.0
## Above this the title would leave the screen.
const CEREMONY_BODY_CEILING := 64.0
## A line that is only an FS1 code (the demo end card's) is drawn at this
## size, its groups apart (T7, 10/12). 24 = twice the 12 px Forge Pixel face:
## 15 or 18 px double its pixels unevenly. It stays 24 at every text size.
const CODE_SIZE := 24
const CODE_LINE := "^FS1-[0-9A-Z]{4}-[0-9A-Z]{4}$"
const CODE_GAP := " - "
const VEIL_COLOUR := UiPalette.PANEL
## dither_fade's progress for each step before the last: 25, 50, 75% cover.
const VEIL_STEPS := [0.75, 0.5, 0.25]
const VEIL_STEP_S := 0.125
## A ceremony presented this soon after one was dismissed (the closing card
## re-presented) finds the cover already whole.
const VEIL_HELD_MS := 150

## A commit's question stands on its own plate (studio review, BUG-02), not
## in the dialogue box: the box held one short line and a gauge in a panel
## the height of a paragraph. PLATE_SIZE at text size 1, centred on x 320
## and PLATE_MID: the question in the ink; under it the gauge with the pip
## this spends and "n/m after this", the keys at the right; the tab above
## says what it is - COMMIT - in the cost's amber.
const PLATE_SIZE := Vector2(300, 44)
const PLATE_MID := 300.0
const PLATE_PAD := 8.0
## A question that will not fit the plate above is given width up to this
## before it wraps; the type stays the size the text setting asked for.
const PLATE_CAP := 600.0
## Spare the plate keeps inside the 640x360 view, on every side.
const PLATE_MARGIN := 2.0
## Low on the screen: the top sits at this y or further down, so the plate
## does not climb into the room.
const PLATE_LOW_TOP := 200.0
## And the bottom sits at this y or further up, so the keys stay on screen.
const PLATE_LOW_BOTTOM := 352.0
## Least space between the cost words and the keys that share their row, or
## the keycap stands on the last letters of the cost line.
const COST_KEY_GAP := 4.0
## _draw_cost paints its words at this size at every text scale, so the row
## is measured there too and a larger text setting cannot push it under the keys.
const COST_WORD_SIZE := 12

var _veil: ColorRect
var _rule: ColorRect
var _backdrop: Control
var _frame: Control
## The recorded briefings' face: a scope and a waveform in the portrait slot.
var _recording: Control
## The shift log's own lines get a record's face (log_face.gd); `kind_lookup`
## (set by Main) names the icon kind for a line's words.
var _log_face: Control
var kind_lookup: Callable
var log_kind := ""
var _key_hint: Label
var _tab_style: StyleBox
var _no_style := StyleBoxEmpty.new()
var _veiling := false
var _veil_tween: Tween
var _ceremony_dismissed_msec := -100000
## The beat after a commit (studio review round 3, R3-08): the line is
## presented at once - the log and the tests see it - but the panel holds
## at modulate 0 with its reveal waiting, so the stamp, the ring, the pip
## and the light answer first; then it arrives as every line does.
var _holding := false
var _hold_tween: Tween


func _ready() -> void:
	add_to_group(InputGlyphs.GROUP)
	_resolve_nodes()
	_layout()


func refresh_glyphs() -> void:
	if _key_hint != null and awaiting_confirmation:
		_key_hint.text = InputGlyphs.line(tr(KEY_CONFIRM))
	for keys in [_continue_keys, _ceremony_keys, _confirm_keys]:
		if keys != null:
			(keys as Control).queue_redraw()


## Characters per second for the decorative text reveal. Fast enough that
## the briefing lands in about two seconds; a dismiss skips it entirely.
const REVEAL_SPEED := 300.0
## The typing breathes with the sentence (studio review, BUG-02): a beat
## after a full stop, a comma or a dash that ends a clause - one followed by
## a space or a line break, so "C-17", "23.14" and "I. Ilyan" (joined by a
## no-break space) flow on.
const PUNCT_HOLD := 0.12
const PUNCT := [".", ",", "—"]
var _revealing := false
var _revealed := 0.0
var _hold := 0.0
## The line's characters as the reveal counts them (BBCode stripped).
var _plain := ""
## A commit's question shows its keys as keycaps, like every other hint in the
## game, and its price as the HUD's own gauge: what the shift has spent, and
## the pip this spends, lit. The words stay in KeyHint for the tests and the
## screen reader; the keycaps are drawn over it.
var _confirm_keys: Control
var _ceremony_keys: Control
var _continue_keys: Control
var _cost_preview: Control
## Whether the page up is the shift's one rule, drawn as an instruction card.
var _instruction_card := false
var _cost := {}
## The key row under a ceremony (present_ceremony's `keys`), and whether the
## card holds against ENTER and ESC once its words are out (`hold`) - the
## sign-off, whose ways out are its keys (R3-02).
var ceremony_keys := CEREMONY_CONTINUE
## True while the ceremony key row is the erase warning: its first key word
## is tagged danger, and those words are drawn in the danger colour.
var ceremony_warning: bool = false
## The translated form segment at the end of the ceremony key row. Empty
## leaves that row as ceremony_keys alone.
var form_pair: String = ""
var _held := false
## The commit plate takes no key for OPEN_GUARD_MS after it opens (the
## report's pattern, R3-02): on a pad A is interact and confirm at once, and
## the A that opened the question must not be the A that answers it. Actions
## sent by code - the tests - are not keys.
const OPEN_GUARD_MS := 350
var _opened_msec := -100000
## Shift one's closing card carries the code the studio counts players by.
## The second press used to dismiss that card before the code could be read,
## so a line that asks stays this long after its words are all out. Presenting
## another line clears it: the hold must not carry.
var _dismiss_hold_ms := 0
## Counted from the moment the words were all out, so time spent typing is
## not treated as time spent reading.
var _whole_msec := 0
const GAUGE_W := 7.0
const GAUGE_H := 5.0
const GAUGE_GAP := 2.0
const GAUGE_OFF := Color(0.09, 0.12, 0.17)
const GAUGE_EDGE := Color(0.45, 0.52, 0.60, 0.55)
const GAUGE_DIM := Color(0.56, 0.63, 0.70)
## Who the line on screen belongs to ("" for prompts and ceremonies).
var _speaker := ""


func _process(delta: float) -> void:
	if _lead_cap != null and not lead_key_line.is_empty():
		_lead_cap.queue_redraw()
	if _recording != null and _recording.visible:
		_recording.speaking = _revealing and visible
	if _log_face != null and _log_face.visible and body_label != null:
		var total := maxi(1, body_label.get_total_character_count())
		var share := 1.0 if not _revealing else _revealed / float(total)
		_log_face.set_state(_revealing and visible, share, log_kind)
	if _key_hint != null and visible:
		# The mark only appears once the line is fully out, then breathes. Its
		# words stay in KeyHint, unseen; ContinueKeys draws them as keycaps.
		var done := not _revealing and not _veiling and not _holding
		var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 5.0))
		_key_hint.modulate.a = 0.0
		if _continue_keys != null:
			_continue_keys.visible = not awaiting_confirmation and not _ceremony
			_continue_keys.modulate.a = pulse if done else 0.0
	if _ceremony_keys != null:
		_ceremony_keys.visible = _ceremony and visible and not _revealing and not _veiling
	if awaiting_confirmation and _cost_preview != null and _cost_preview.visible:
		_cost_preview.queue_redraw()
	if not _revealing or body_label == null:
		return
	if _hold > 0.0:
		_hold -= delta
		return
	var total := body_label.get_total_character_count()
	var before := int(_revealed)
	_revealed += delta * _reveal_speed
	for i in range(before, mini(int(_revealed), total - 1)):
		if i + 1 < _plain.length() and PUNCT.has(_plain[i]) and (_plain[i + 1] == " " or _plain[i + 1] == "\n"):
			_revealed = float(i + 1)
			_hold = PUNCT_HOLD
			break
	if _revealed >= total:
		_finish_reveal()
	else:
		body_label.visible_characters = int(_revealed)


func _begin_reveal() -> void:
	if body_label == null:
		return
	_revealed = 0.0
	_hold = 0.0
	_plain = body_label.get_parsed_text()
	if body_label.text.is_empty():
		_finish_reveal()
		return
	body_label.visible_characters = 0
	_revealing = true


func present(speaker: String, body: String) -> void:
	_present(speaker, body, Arrival.POP)


## A line after a commit: presented now, held unseen for `hold` seconds,
## then arriving as any line does. Live tree only - headless, and out of a
## tree, the line is up at once, as it always was. A press during the hold
## ends it and shows the whole line (as the veil's press does); it never
## dismisses a line nobody saw.
func present_held(speaker: String, body: String, hold: float) -> void:
	if hold <= 0.0 or not _live():
		present(speaker, body)
		return
	_present(speaker, body, Arrival.HELD, hold)


## How the panel comes on: the usual pop (UiMotion.pop); a ceremony's cover
## - a moving, fading panel would pull the cover off the grid and show the
## room through it; or the beat's hold.
func _present(speaker: String, body: String, arrival: int, hold := 0.0) -> void:
	# Every arrival starts without a form segment, so a card that has no code
	# cannot keep the previous card's key.
	form_pair = ""
	_dismiss_hold_ms = 0
	# A card without the send line lets it go (main sets it for the end card).
	if not lead_key_line.is_empty() and not body.split("\n").has(lead_key_line):
		lead_key_line = ""
	_resolve_nodes()
	if speaker_label == null or body_label == null:
		return
	_cancel_hold()
	if _ceremony:
		_style_normal()
	log_kind = String(kind_lookup.call(body)) if speaker.to_upper() == "SHIFT LOG" and kind_lookup.is_valid() else ""
	_sync_portrait(speaker)
	# The speaker stays as given - it names who speaks, and the faces, the
	# colours and the log read it - and its tab reads in the language: the
	# game's own headings (SHIFT LOG, HOW THE SHIFT RUNS) translate, the
	# cast's names have no translation and stay as they are.
	speaker_label.text = tr(speaker) if not speaker.is_empty() else ""
	speaker_label.add_theme_color_override("font_color", speaker_name_color(speaker))
	_mark_tab(speaker)
	_speaker = speaker
	_set_body(speaker, body)
	body_label.add_theme_color_override("default_color", INK)
	awaiting_confirmation = false
	_held = false
	if _key_hint != null:
		_key_hint.text = KEY_CONTINUE
	_layout()
	show()
	_begin_reveal()
	match arrival:
		Arrival.POP:
			UiMotion.pop(self)
		Arrival.COVER:
			UiMotion.settle(self)
			modulate.a = 1.0
			UiMotion.cue(self, UiMotion.OPEN_CUE, -8.0)
		Arrival.HELD:
			_begin_hold(hold)


## Hold the panel unseen, its reveal waiting, for `seconds`. (`_hold` is
## the typewriter's pause at a full stop; this is the beat's.)
func _begin_hold(seconds: float) -> void:
	# A pop still running (the commit plate's, when it was confirmed the
	# instant it opened) would fade the panel in under the hold.
	UiMotion.settle(self)
	_holding = true
	_revealing = false
	modulate.a = 0.0
	_hold_tween = create_tween()
	_hold_tween.tween_interval(seconds)
	_hold_tween.tween_callback(_end_hold.bind(false))


## The hold ends and the line arrives - whole, for a press; else typing, by
## the usual pop - and Main hears of it (the camera's lift waits on this).
func _end_hold(whole: bool) -> void:
	if not _holding:
		return
	_cancel_hold()
	if whole:
		modulate.a = 1.0
		_finish_reveal()
	else:
		_begin_reveal()
		UiMotion.pop(self)
	hold_ended.emit()


func _cancel_hold() -> void:
	if _hold_tween != null and _hold_tween.is_valid():
		_hold_tween.kill()
	_hold_tween = null
	_holding = false


## True while a held line waits unseen.
func is_holding() -> bool:
	return _holding and visible


## Whether a timed beat can run: inside a live tree, not headless. Out of
## one every beat lands at once, so the harness sees what it always saw.
func _live() -> bool:
	return is_inside_tree() and DisplayServer.get_name() != "headless"


func present_confirmation(interaction: Dictionary) -> void:
	_dismiss_hold_ms = 0
	_resolve_nodes()
	if speaker_label == null or body_label == null:
		return
	if _ceremony:
		_style_normal()
	_sync_portrait("")
	# The tab names the act in the cost's amber ("COMMIT - TIME ADVANCES"
	# keeps its first words; Japanese sets its dash as two U+2015, "確定 ―― 時間が進む");
	# the plate's line is the question.
	speaker_label.text = String(interaction.get("confirmation", "")).get_slice(" \u2014 ", 0).get_slice(" - ", 0) \
		.get_slice(" \u2015\u2015 ", 0)
	speaker_label.add_theme_color_override("font_color", UiPalette.COST)
	_mark_tab("")
	body_label.text = String(interaction.get("prompt", ""))
	body_label.add_theme_color_override("default_color", INK)
	awaiting_confirmation = true
	_held = false
	_opened_msec = Time.get_ticks_msec()
	if _key_hint != null:
		_key_hint.text = InputGlyphs.line(tr(KEY_CONFIRM))
	_cost = {"spent": int(interaction.get("spent", -1)), "budget": int(interaction.get("budget", 0))}
	_layout()
	show()
	_begin_reveal()
	UiMotion.pop(self)


## Start the line's reveal again from its first character - for a line that
## was presented under a title card and should be read out as the card lifts.
func restart_reveal() -> void:
	if visible and body_label != null and not _veiling and not _holding:
		_begin_reveal()


## The line up now carries something that must not be lost to the press that
## moves a finished line on (shift one's code). `msec` is how long it stays
## after its words are all out.
func hold_dismissal(msec: int) -> void:
	_dismiss_hold_ms = msec


func dismiss() -> void:
	form_pair = ""
	awaiting_confirmation = false
	if _ceremony:
		_ceremony_dismissed_msec = Time.get_ticks_msec()
	_end_veil(false)
	if _holding:
		_cancel_hold()
		modulate.a = 1.0
	hide()


func set_text_scale(scale: float) -> void:
	_resolve_nodes()
	_text_scale = maxf(scale, 1.0)
	if speaker_label != null:
		speaker_label.add_theme_font_size_override("font_size", roundi(12.0 * scale))
	if body_label != null:
		body_label.add_theme_font_size_override("normal_font_size", roundi(12.0 * scale))
		body_label.add_theme_font_size_override("bold_font_size", roundi(12.0 * scale))
	_layout()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# O, or pad Y, opens the form whenever the card carries the pair: a press
	# while the cover steps in or the words type shows the card whole and
	# opens the form in the same press (B114; it used to do nothing). A click
	# needs the pair on screen. Every other press, and every press while no
	# form pair is shown, is handled below as it always was.
	if not form_pair.is_empty() and _ceremony \
			and (_is_form_key(event) or _is_pad_form(event) or _is_form_click(event)):
		_arrive_whole()
		form_requested.emit()
		_mark_input_handled()
		return
	# Matched exactly: ALT+ENTER is the full-screen key, not ENTER (R3-02).
	var accept := event.is_action_pressed("ui_accept", false, true)
	var plain := not awaiting_confirmation and not _ceremony
	# A commit plate still backs out on the first ESC: only a line being read
	# shows itself whole first.
	var cancel := not awaiting_confirmation and event.is_action_pressed("ui_cancel")
	# E moves a conversation on. It never commits a plate - only the key that
	# says commit does - and never touches a ceremony.
	var advance := accept or _is_click(event) \
		or (plain and event.is_action_pressed("interact", false, true))
	# ESC, like ENTER, first shows the whole line: it used to dismiss a line
	# - a closing card included - before its words were out (QA, 21/10).
	# A held ceremony's pad B is Main's return to the title only once the
	# cover is gone and the words are whole: not a dismiss, and not marked
	# handled, so the closing card cannot swallow it and come back. While
	# the cover is stepping in, B ends it like ENTER and ESC. While the
	# words are still typing, B keeps showing the line.
	if _held and _ceremony and _is_pad_b(event) and not _revealing and not _veiling:
		return
	if (advance or cancel) and _veiling:
		# Pressed while the cover steps in: it is whole now, and the line
		# is out.
		_end_veil(true)
		_finish_reveal()
		_mark_input_handled()
		return
	if _holding and (advance or event.is_action_pressed("ui_cancel")):
		# Pressed during the beat's hold: the line arrives whole. Never a
		# dismissal of a line nobody saw.
		_end_hold(true)
		_mark_input_handled()
		return
	if (advance or cancel) and _revealing:
		# The first press shows the whole line; the next one moves on. A fast
		# reader used to lose the end of a paragraph - or confirm an action
		# before its last words were out - to a key pressed mid-type.
		_finish_reveal()
		_mark_input_handled()
		return
	if (advance or cancel) and plain and _more_below():
		# A line taller than the capped box (R3-09): the ▼ pages it down
		# before it moves on, so no last line goes unread.
		_scroll_page()
		_mark_input_handled()
		return
	if _held and _ceremony and (advance or (event.is_action_pressed("ui_cancel") and not _is_pad_b(event))):
		# The sign-off: its words are out and its ways on are its keys. ENTER
		# and ESC do nothing - no re-present, no retype (R3-02). B is ui_cancel
		# on a pad but belongs to Main as a way back to the title (QA, 21/10).
		_mark_input_handled()
		return
	if awaiting_confirmation:
		# Committing spends the shift: only the key does it, or a click on
		# the key's own chip (teardown 85, fault 6: the chip looked like a
		# button and ignored clicks) - never a stray click elsewhere on the
		# panel.
		if accept or (_is_click(event) and confirm_chip_rect().has_point((event as InputEventMouseButton).position)):
			if not event is InputEventAction and Time.get_ticks_msec() - _opened_msec < OPEN_GUARD_MS:
				_mark_input_handled()
				return
			# Clear awaiting before emit so Main sync handlers see a dismissed modal.
			dismiss()
			confirmed.emit()
			_mark_input_handled()
		elif event.is_action_pressed("ui_cancel"):
			dismiss()
			cancelled.emit()
			_mark_input_handled()
	elif advance or event.is_action_pressed("ui_cancel"):
		# Free-text / briefing: dismiss without confirming an advancing action.
		# A line asked to stay (the code card) is not dismissed until its words
		# have been whole long enough to be read. A synthetic action is a test
		# and is not held. A held ceremony's pad B never reaches here: it was
		# returned above, unmarked, for Main.
		if _held and _ceremony and _is_pad_b(event):
			return
		if _dismiss_hold_ms > 0 and not event is InputEventAction \
				and Time.get_ticks_msec() - _whole_msec < _dismiss_hold_ms:
			_mark_input_handled()
			return
		dismiss()
		dismissed.emit()
		_mark_input_handled()


## The commit plate's ENTER chip - its keycap and its word - in the canvas
## coordinates a click arrives in; empty while no plate is up. The chip is
## the first pair of KEY_CONFIRM, drawn right-aligned in ConfirmKeys.
func confirm_chip_rect() -> Rect2:
	if not awaiting_confirmation or _confirm_keys == null or not _confirm_keys.visible \
			or _key_hint == null:
		return Rect2()
	var font := _key_hint.get_theme_font("font")
	var size := _key_hint.get_theme_font_size("font_size")
	var text := tr(KEY_CONFIRM)
	var pairs := KeyHintRow.parse(text)
	if pairs.is_empty():
		return Rect2()
	var first: Array = pairs[0]
	first[0] = InputGlyphs.keys(first[0])
	var width := KeyHintRow.line_width(font, text, size)
	var box := _confirm_keys.get_global_rect()
	var left := floorf(box.position.x + box.size.x - width)
	return Rect2(left, box.position.y, KeyHintRow._pair_width(font, first, size), box.size.y)


func _is_click(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT


## O opens the form, read as the pause menu reads it (InputGlyphs.is_form_key).
func _is_form_key(event: InputEvent) -> bool:
	return InputGlyphs.is_form_key(event)


## Pad Y is the form's button on a card that carries the pair (B108). On the
## card it has no other job: the board and the log wait behind any card.
func _is_pad_form(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_Y


## The cover whole, the beat's hold over, the words out: what a press of the
## form key leaves behind, so the player comes back to a card they can read.
func _arrive_whole() -> void:
	if _veiling:
		_end_veil(true)
	if _holding:
		_end_hold(true)
	if _revealing:
		_finish_reveal()


## A left click on the form pair, in the coordinates the click arrives in.
func _is_form_click(event: InputEvent) -> bool:
	if not _is_click(event):
		return false
	return form_pair_rect().has_point((event as InputEventMouseButton).position)


## The words the ceremony key row draws. The form segment is added; ceremony_keys
## itself is left for the tests to read. While the erase warning is up, the
## warning's first key word carries the danger tag; the form pair stays untagged.
func ceremony_row_text() -> String:
	var keys: String = tr(ceremony_keys)
	if ceremony_warning:
		keys = _tag_danger_key(keys)
	if form_pair.is_empty():
		return keys
	return keys + " · " + form_pair


## The warning's first key word, suffixed so that pair parses as danger.
## A row whose first word is not a key is left as written.
func _tag_danger_key(text: String) -> String:
	var words: PackedStringArray = text.split(" ", false)
	if words.is_empty():
		return text
	var word: String = String(words[0])
	var dot: int = word.find("·")
	if dot >= 0:
		word = word.substr(0, dot)
	if word.is_empty() or not KeyHintRow._is_key_word(KeyHintRow._untagged(word)):
		return text
	var at: int = text.find(word)
	if at < 0:
		return text
	return text.substr(0, at + word.length()) + KeyHintRow.DANGER_TAG + text.substr(at + word.length())


## Sets the form segment and redraws the key row. Empty clears it.
func set_form_pair(text: String) -> void:
	form_pair = text
	if _ceremony_keys != null:
		_ceremony_keys.queue_redraw()


## Sets the ceremony key row and redraws it at once. The form segment stays.
## `warning` tags that row's first key as danger until the next present_ceremony.
func set_ceremony_keys(keys: String, warning: bool = false) -> void:
	ceremony_keys = keys
	ceremony_warning = warning
	if _ceremony_keys != null:
		_ceremony_keys.queue_redraw()


## Danger ink while the erase warning is up; the row's usual dim otherwise.
func ceremony_ink() -> Color:
	if ceremony_warning:
		return UiPalette.DANGER
	return UiPalette.DIM


## True while the ceremony key row is on screen: the card is up and its words
## are out. Hidden during the cover and the typing, so a press then is unseen.
func ceremony_keys_shown() -> bool:
	return _ceremony and visible and not _revealing and not _veiling


## The form pair as the row draws it: the last pair of ceremony_row_text(),
## full row height, in the same coordinates confirm_chip_rect() uses. Empty
## while there is no pair, the card is not up, or the row is still hidden.
func form_pair_rect() -> Rect2:
	if form_pair.is_empty() or not visible or not _ceremony or _revealing or _veiling:
		return Rect2()
	if _ceremony_keys == null:
		return Rect2()
	var font := get_theme_default_font()
	if font == null:
		return Rect2()
	var font_size := 12
	var pairs := KeyHintRow.parse(ceremony_row_text())
	if pairs.is_empty():
		return Rect2()
	for pair in pairs:
		pair[0] = InputGlyphs.keys(pair[0])
	var pair_gap := KeyHintRow._gap(KeyHintRow.PAIR_GAP, font_size)
	var total := 0.0
	for pair in pairs:
		total += KeyHintRow._pair_width(font, pair, font_size) + pair_gap
	total -= pair_gap
	var box := _ceremony_keys.get_global_rect()
	var x := floorf((box.size.x - total) / 2.0)
	for index in range(pairs.size() - 1):
		x += KeyHintRow._pair_width(font, pairs[index], font_size) + pair_gap
	var width := KeyHintRow._pair_width(font, pairs[pairs.size() - 1], font_size)
	return Rect2(box.position.x + x, box.position.y, width, box.size.y)


func _is_pad_b(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_B


func _finish_reveal() -> void:
	_revealing = false
	if body_label != null:
		body_label.visible_characters = -1
	_whole_msec = Time.get_ticks_msec()


## True while a scrolling body still has lines under its bottom edge.
func _more_below() -> bool:
	if body_label == null or not body_label.scroll_active:
		return false
	var bar := body_label.get_v_scroll_bar()
	return bar != null and bar.value + bar.page < bar.max_value - 0.5


## Down one body's worth, less a line, so the eye keeps its place.
func _scroll_page() -> void:
	var bar := body_label.get_v_scroll_bar()
	if bar == null:
		return
	var line := 12.0 * _text_scale
	bar.value = minf(bar.max_value - bar.page, bar.value + maxf(line, bar.page - line))


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


## True while a ceremony card holds the screen - Main hides the HUD for it.
func is_ceremony() -> bool:
	return _ceremony and visible


## Whose line is up - the name it was presented under - or "" when the panel
## is closed, asking a question, or holding a ceremony. The room's cast read
## it to know when they are the one talking.
func line_speaker() -> String:
	if not visible or _ceremony or awaiting_confirmation:
		return ""
	return _speaker


## True while the line is still typing out - or still held, before it has
## begun: the photographing tools wait for a whole line either way.
func is_revealing() -> bool:
	return (_revealing or _holding) and visible


## `keys`: the row under the card once its words are out, in the hint
## grammar; `hold`: the card takes no ENTER or ESC after that - the sign-off.
func present_ceremony(title: String, body: String, accent: Color, keys := CEREMONY_CONTINUE,
		hold := false) -> void:
	var covered := _ceremony and not _veiling \
		and (visible or Time.get_ticks_msec() - _ceremony_dismissed_msec < VEIL_HELD_MS)
	_present(title, body, Arrival.COVER)
	_ceremony = true
	ceremony_keys = keys
	ceremony_warning = false
	_held = hold
	_reveal_speed = 90.0
	if speaker_label != null:
		speaker_label.add_theme_font_size_override("font_size", 36)
		speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		speaker_label.add_theme_color_override("font_color", UiPalette.INK)
		speaker_label.add_theme_stylebox_override("normal", _no_style)
		speaker_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		speaker_label.add_theme_constant_override("shadow_offset_y", 3)
	if _rule != null:
		_rule.color = Color(accent, 0.75)
	if portrait != null:
		portrait.visible = false
	_layout()
	ceremony_started.emit()
	if not covered:
		_step_in_veil()


## The cover steps in (VEIL_STEPS, VEIL_STEP_S apart) and the card waits
## for it - the verdict and its rule too, so they never stand over the room;
## a press skips to the whole cover and the whole line.
func _step_in_veil() -> void:
	if _veil == null or not is_inside_tree():
		return
	_veil.color = VEIL_COLOUR
	_veiling = true
	_revealing = false
	_show_card(false)
	if body_label != null:
		body_label.visible_characters = 0
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/presentation/dither_fade.gdshader")
	material.set_shader_parameter("rect_size", _veil.size)
	material.set_shader_parameter("cell", 1.0)
	material.set_shader_parameter("spread", 0.0)
	material.set_shader_parameter("progress", VEIL_STEPS[0])
	_veil.material = material
	if _veil_tween != null and _veil_tween.is_valid():
		_veil_tween.kill()
	_veil_tween = _veil.create_tween()
	for step in range(1, VEIL_STEPS.size()):
		_veil_tween.tween_interval(VEIL_STEP_S)
		_veil_tween.tween_callback(material.set_shader_parameter.bind("progress", VEIL_STEPS[step]))
	_veil_tween.tween_interval(VEIL_STEP_S)
	_veil_tween.tween_callback(_end_veil.bind(true))


## The cover whole (no dither left); the line starts if it was waiting on it.
func _end_veil(start_line: bool) -> void:
	if _veil_tween != null and _veil_tween.is_valid():
		_veil_tween.kill()
	_veil_tween = null
	if _veil != null:
		_veil.material = null
	var waited := _veiling
	_veiling = false
	_show_card(true)
	if waited and start_line:
		_begin_reveal()


func _show_card(shown: bool) -> void:
	for item in [speaker_label, _rule]:
		if item != null:
			(item as CanvasItem).self_modulate.a = 1.0 if shown else 0.0


func _style_normal() -> void:
	_end_veil(false)
	_ceremony = false
	_reveal_speed = 300.0
	if speaker_label != null:
		speaker_label.add_theme_font_size_override("font_size", roundi(12.0 * _text_scale))
		speaker_label.add_theme_color_override("font_color", UiPalette.HEAD)
		speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		speaker_label.remove_theme_color_override("font_shadow_color")
		speaker_label.remove_theme_constant_override("shadow_offset_y")
		if _tab_style != null:
			speaker_label.add_theme_stylebox_override("normal", _tab_style)


## A ceremony whose words fit CEREMONY_BODY keeps that rect. A longer one
## widens, then climbs, so the sign-off's last lines stay above the key row.
func _ceremony_body_rect() -> Rect2:
	var font := body_label.get_theme_font("normal_font")
	var font_size := body_label.get_theme_font_size("normal_font_size")
	var text := body_label.get_parsed_text()
	if text.is_empty():
		text = body_label.text
	# The code line stands taller than the rest (CODE_SIZE).
	var extra := _code_line_extra(font, font_size)
	# + 2: the label's 1 px top margin, as the wide branch pads below.
	if lines_height(font, text, font_size, CEREMONY_BODY.size.x) + extra + 2.0 <= CEREMONY_BODY.size.y:
		return CEREMONY_BODY
	var wide := lines_height(font, text, font_size, CEREMONY_BODY_WIDE) + extra
	# The body label's theme has a 1 px top margin, so a box exactly as tall
	# as the lines clips the last line's bottom row.
	var padded := wide + 2.0
	var left := 320.0 - CEREMONY_BODY_WIDE * 0.5
	if wide <= CEREMONY_BODY.size.y:
		return Rect2(left, CEREMONY_BODY.position.y, CEREMONY_BODY_WIDE, padded)
	var bottom := CEREMONY_BODY.position.y + CEREMONY_BODY.size.y
	var top := bottom - padded
	if top < CEREMONY_BODY_CEILING:
		top = CEREMONY_BODY_CEILING
		bottom = minf(CEREMONY_KEY.position.y - 6.0, top + padded)
	return Rect2(left, top, CEREMONY_BODY_WIDE, bottom - top)


## A card that still starts where CEREMONY_BODY does keeps the title where the
## card always put it. Once the body climbs, the title follows so it does not
## sit on the words.
func _ceremony_title_rect(body: Rect2) -> Rect2:
	if body.position.y == CEREMONY_BODY.position.y:
		return CEREMONY_TITLE
	var gap := CEREMONY_BODY.position.y - (CEREMONY_TITLE.position.y + CEREMONY_TITLE.size.y)
	return Rect2(
		CEREMONY_TITLE.position.x,
		body.position.y - gap - CEREMONY_TITLE.size.y,
		CEREMONY_TITLE.size.x,
		CEREMONY_TITLE.size.y,
	)


## The rule stays on its authored rect while the title does. Once the title
## climbs, the rule keeps the same 4 px gap so it does not cross the words.
func _ceremony_rule_rect(title: Rect2) -> Rect2:
	if title == CEREMONY_TITLE:
		return CEREMONY_RULE
	var under := CEREMONY_RULE.position.y - (CEREMONY_TITLE.position.y + CEREMONY_TITLE.size.y)
	return Rect2(
		CEREMONY_RULE.position.x,
		title.position.y + title.size.y + under,
		CEREMONY_RULE.size.x,
		CEREMONY_RULE.size.y,
	)


## Place every piece for the current mode. Called on each present and on any
## text-size change; cheap, so it never needs to be clever about when.
func _layout() -> void:
	_resolve_nodes()
	if speaker_label == null or body_label == null:
		return
	var has_face: bool = portrait != null and portrait.visible and not _ceremony
	if _frame != null:
		_frame.visible = has_face
	if _veil != null:
		_veil.visible = _ceremony
	if _rule != null:
		_rule.visible = _ceremony
	if _backdrop != null:
		_backdrop.visible = not _ceremony
	if _continue_keys != null:
		_continue_keys.visible = not _ceremony and not awaiting_confirmation
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	if _ceremony:
		_box_top = 0.0
		body_label.scroll_active = false
		speaker_label.visible = true
		var body_rect := _ceremony_body_rect()
		var title_rect := _ceremony_title_rect(body_rect)
		_place(speaker_label, title_rect)
		_place(body_label, body_rect)
		if _rule != null:
			_place(_rule, _ceremony_rule_rect(title_rect))
		if _key_hint != null:
			_key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_place(_key_hint, CEREMONY_KEY)
		if _ceremony_keys != null:
			_place(_ceremony_keys, CEREMONY_KEY.grow_individual(0, 1, 0, 2))
			_ceremony_keys.queue_redraw()
		return

	var line := 12.0 * _text_scale
	UiFrame.apply(_backdrop as NinePatchRect)
	if awaiting_confirmation:
		_layout_plate(line)
		return
	var has_face_left := BODY_LEFT_PORTRAIT if has_face else BODY_LEFT_PLAIN
	var body_font := body_label.get_theme_font("normal_font")
	var body_size := body_label.get_theme_font_size("normal_font_size")
	var body_text := body_label.get_parsed_text()
	var laid := fit(body_font, body_text, body_size, BODY_RIGHT - has_face_left, _text_scale)
	var height: float = laid["box"]
	var top := BOX_BOTTOM - height
	_box_top = top
	_place(_backdrop, Rect2(BOX_LEFT, top, BOX_RIGHT - BOX_LEFT, height))
	# Only a line the capped box cannot hold scrolls; the ▼ then pages it.
	body_label.scroll_active = bool(laid["scrolls"])
	if body_label.scroll_active:
		body_label.scroll_to_line(0)

	# The name tab hugs its text and sits on the box's top edge.
	var font := speaker_label.get_theme_font("font")
	var size := speaker_label.get_theme_font_size("font_size")
	var text_w := 0.0
	if font != null and not speaker_label.text.is_empty():
		text_w = font.get_string_size(speaker_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var tab_w := minf(text_w + 14.0, BOX_RIGHT - BOX_LEFT - 20.0)
	speaker_label.visible = not speaker_label.text.is_empty()
	_place(speaker_label, Rect2(BOX_LEFT + 10.0, top - line - 3.0, tab_w, line + 4.0))

	var body_left: float = laid["left"]
	_place(body_label, Rect2(body_left, top + BODY_TOP, float(laid["width"]), float(laid["body"])))
	if has_face:
		_place(_frame, Rect2(21.0, top + 11.0, FACE + 2.0, FACE + 2.0))
		_place(portrait, Rect2(22.0, top + 12.0, FACE, FACE))
		if _recording != null:
			_place(_recording, Rect2(22.0, top + 12.0, FACE, FACE))
		if _log_face != null:
			_place(_log_face, Rect2(22.0, top + 12.0, FACE, FACE))
	if _key_hint != null:
		_key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place(_key_hint, Rect2(BOX_RIGHT - 230.0, BOX_BOTTOM - line - KEY_ROW_DROP, BODY_RIGHT - (BOX_RIGHT - 230.0), line))
		if _continue_keys != null:
			_place(_continue_keys, Rect2(_key_hint.position, _key_hint.size))
			_continue_keys.queue_redraw()
	_layout_confirmation(body_left, top, line)


## The rule page's two cues, its words left as authored: the time-spending
## verb in the cost ink, the free work in the free ink (the board's key is
## already in the sentence). Explicit RichTextLabel state, not a markup
## convention for dialogue.
func _set_body(speaker: String, body: String) -> void:
	if body_label == null:
		return
	_instruction_card = speaker == INSTRUCTION_TITLE and is_instruction_card(body)
	# The plain words first, always: `text` is what the box is sized and
	# fitted by (and what the tests read), and clear() below leaves it alone.
	body_label.text = body
	if not _instruction_card:
		_draw_code_line(body)
		return
	var card := instruction_card(body, InputGlyphs.pad)
	body_label.clear()
	body_label.push_color(UiPalette.INK)
	# Painted in reading order: the spans are listed by meaning (cost, free),
	# and the free words come first in the sentence.
	var ordered: Array = (card["spans"] as Array).duplicate()
	ordered.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["start"]) < int(y["start"]))
	var cursor := 0
	for span in ordered:
		var item: Dictionary = span
		var start := int(item["start"])
		var end := int(item["end"])
		if start > cursor:
			body_label.add_text(body.substr(cursor, start - cursor))
		body_label.push_color(item["color"])
		body_label.add_text(body.substr(start, end - start))
		body_label.pop()
		cursor = end
	if cursor < body.length():
		body_label.add_text(body.substr(cursor))
	body_label.pop()


## The code as drawn: "FS1-KGSG-743A" -> "FS1 - KGSG - 743A". The form and
## the checker still get the hyphenated code; only the eye gets the gaps.
static func code_drawn(code: String) -> String:
	return code.replace("-", CODE_GAP)


## Index of the body's code line, -1 when it has none. Only a line that is
## nothing but the code counts; a code inside a sentence stays as written.
static func code_line_index(body: String) -> int:
	var regex := RegEx.create_from_string(CODE_LINE)
	var lines := body.split("\n")
	for i in lines.size():
		if regex.search(String(lines[i])) != null:
			return i
	return -1


## The code line as it is drawn large now, "" when the body has none.
func code_line() -> String:
	if body_label == null:
		return ""
	var at := code_line_index(body_label.text)
	if at < 0:
		return ""
	return code_drawn(String(body_label.text.split("\n")[at]))


## The plain words again, with the code line large and spaced, and the
## send line's key left as room for its cap (T16 N3). `text` keeps the body
## as given (what the box is fitted by and the tests read).
func _draw_code_line(body: String) -> void:
	var at := code_line_index(body)
	var lines := body.split("\n")
	var lead_at := _lead_line_index(lines)
	if at < 0 and lead_at < 0:
		return
	body_label.clear()
	body_label.push_color(INK)
	for i in lines.size():
		if i > 0:
			body_label.add_text("\n")
		if i == at:
			body_label.push_font_size(CODE_SIZE)
			body_label.add_text(code_drawn(String(lines[i])))
			body_label.pop()
		elif i == lead_at:
			var key := lead_key_of(String(lines[i]))
			body_label.add_text(_lead_room(key) + String(lines[i]).substr(key.length()))
		else:
			body_label.add_text(String(lines[i]))
	body_label.pop()


## T16 N3 (T15 stranger review): the demo end card's send line, "O send it -
## opens the form..." (pad "Y send it"), started with a bare letter while
## the key row under it drew O as a cap; in Vietnamese the O can read as a
## word. The line named here (main sets it to the card's send line) has its
## leading key drawn as a keycap. Only a whole line of the body that is
## exactly this, and starts with one key then a space, gets the cap.
var lead_key_line := ""
var _lead_cap: Control


## The key a line starts with ("O", "Y"), "" when it does not start with a
## key token and a space.
static func lead_key_of(line: String) -> String:
	var space := line.find(" ")
	if space <= 0 or space > 5:
		return ""
	var key := line.substr(0, space)
	if RegEx.create_from_string("^[A-Z]+$").search(key) == null:
		return ""
	return key


func _lead_line_index(lines: PackedStringArray) -> int:
	if lead_key_line.is_empty() or lead_key_of(lead_key_line).is_empty():
		return -1
	return lines.find(lead_key_line)


func _lead_font() -> Array:
	return [body_label.get_theme_font("normal_font"), body_label.get_theme_font_size("normal_font_size")]


## The cap's width at the body's size: a letter's cap, as the key rows draw it.
func _lead_cap_width(key: String) -> float:
	var f: Array = _lead_font()
	var font: Font = f[0]
	var size: int = f[1]
	if font == null:
		return float(size)
	return maxf(float(size), font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 6.0)


## Blank room for the cap: spaces that, with the line's own space after the
## key, leave the cap and 3 px before the words.
func _lead_room(key: String) -> String:
	var f: Array = _lead_font()
	var font: Font = f[0]
	var size: int = f[1]
	var space := 3.0
	if font != null:
		space = maxf(1.0, font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var count := maxi(1, ceili((_lead_cap_width(key) + 3.0) / space) - 1)
	return " ".repeat(count)


## Where the send key's cap is drawn, in the body label's own space:
## {key, rect, shown}; {} when the body has no such line (another card, or
## the tab was refused and "note it down" took the line's place).
func lead_key_cap() -> Dictionary:
	if body_label == null:
		return {}
	var lines := body_label.text.split("\n")
	var at := _lead_line_index(lines)
	if at < 0:
		return {}
	var key := lead_key_of(lead_key_line)
	var parsed := body_label.get_parsed_text().split("\n")
	if at >= parsed.size():
		return {}
	var start := 0
	for i in at:
		start += String(parsed[i]).length() + 1
	var f: Array = _lead_font()
	var font: Font = f[0]
	var size: int = f[1]
	var style := body_label.get_theme_stylebox("normal")
	var left := style.get_margin(SIDE_LEFT) if style != null else 0.0
	var top := style.get_margin(SIDE_TOP) if style != null else 0.0
	var line_top := body_label.get_line_offset(body_label.get_character_line(start))
	var line_h := font.get_height(size) if font != null else float(size)
	var cap_y := floorf(top + line_top + maxf(0.0, (line_h - float(size)) / 2.0))
	var shown := body_label.visible_characters < 0 or body_label.visible_characters > start
	return {"key": key, "rect": Rect2(floorf(left), cap_y, _lead_cap_width(key), float(size)), "shown": shown, "start": start}


func _draw_lead_cap() -> void:
	var cap := lead_key_cap()
	if cap.is_empty() or not bool(cap["shown"]):
		return
	var f: Array = _lead_font()
	UiDraw.draw_keycap(_lead_cap, cap["rect"], String(cap["key"]), INK, false, f[0], int(f[1]))


## Height the code line adds over a plain line at `font_size`; 0 with none.
func _code_line_extra(font: Font, font_size: int) -> float:
	if body_label == null or code_line_index(body_label.text) < 0:
		return 0.0
	return maxf(0.0, line_height(font, CODE_SIZE) - line_height(font, font_size))


## One line of the card's words swapped for another, the card kept as it is:
## no cover, no typing again, the key row and its form pair untouched. Used
## when the tab fails to open (the send line gives way to "note it down").
## Nothing happens when `old_line` is not a whole line of the body.
func swap_body_line(old_line: String, new_line: String) -> void:
	if body_label == null:
		return
	var lines := body_label.text.split("\n")
	var at := lines.find(old_line)
	if at < 0:
		return
	lines[at] = new_line
	var keep_typing := _revealing
	var shown := body_label.visible_characters
	_set_body(_speaker, "\n".join(lines))
	if _veiling:
		# The cover is still stepping in: the words wait for it, then type.
		body_label.visible_characters = shown
	elif not keep_typing:
		body_label.visible_characters = -1
	_layout()


## True while every character of the body is shown.
func visible_characters_all() -> bool:
	return body_label != null and body_label.visible_characters == -1


## The instruction card's data is deliberately small and testable: the raw
## line stays whole while the two semantic spans and one key name are named.
static func instruction_card(rule: String, pad: bool) -> Dictionary:
	var spans: Array[Dictionary] = []
	for cue in [[_t(INSTRUCTION_COST), UiPalette.COST], [_t(INSTRUCTION_FREE), UiPalette.FREE]]:
		var words := String(cue[0])
		var start := rule.find(words)
		if start >= 0:
			spans.append({"start": start, "end": start + words.length(), "color": cue[1]})
	return {
		"plain": rule,
		"cost": _t(INSTRUCTION_COST),
		"free": _t(INSTRUCTION_FREE),
		"board_key": "Y" if pad else "B",
		"spans": spans,
	}


## Only shift one's full rule needs the card; later shifts retain their short
## reminder and its ordinary dialogue layout.
static func is_instruction_card(rule: String) -> bool:
	return rule.contains(_t(INSTRUCTION_COST)) and rule.contains(_t(INSTRUCTION_FREE))


## tr() for the static helpers, which have no object to ask.
static func _t(message: String) -> String:
	return String(TranslationServer.translate(message))


## The name on a tab (studio review, UI-01): the speaker's portrait rim
## light, lifted to read; anyone without a face in the room - the log, a
## recording - in the steel head ink. A commit's tab wears its price.
## The name's own colour on its tab: the speaker's, unless it would read as
## the cost's amber (within COST_HUE_NEAR degrees of it) - then INK, and the
## colour goes to the tab's marker alone (studio review round 2, R2-08).
const COST_HUE_NEAR := 20.0


static func speaker_name_color(speaker: String) -> Color:
	var colour := speaker_color(speaker)
	if colour == UiPalette.HEAD:
		return colour
	var apart := absf(fposmod(colour.h * 360.0 - UiPalette.COST.h * 360.0 + 180.0, 360.0) - 180.0)
	return UiPalette.INK if apart <= COST_HUE_NEAR else colour


## The tab's marker: FOCUS_MARKER px of the speaker's colour down its left
## edge; none for a plain notice.
func _mark_tab(speaker: String) -> void:
	if speaker_label == null or not _tab_style is StyleBoxFlat:
		return
	var colour := speaker_color(speaker)
	if speaker.is_empty() or colour == UiPalette.HEAD:
		speaker_label.add_theme_stylebox_override("normal", _tab_style)
		return
	var marked := (_tab_style as StyleBoxFlat).duplicate() as StyleBoxFlat
	marked.border_width_left = UiPalette.FOCUS_MARKER
	marked.border_color = colour
	marked.anti_aliasing = false
	speaker_label.add_theme_stylebox_override("normal", marked)


static func speaker_color(speaker: String) -> Color:
	var name := speaker.to_upper()
	if name.contains("MARA"):
		return UiPalette.SPEAKER_MARA
	if name.contains("RASK"):
		return UiPalette.SPEAKER_RASK
	if name.contains("HOLM"):
		return UiPalette.SPEAKER_HOLM
	return UiPalette.HEAD


## The box's height at a text scale when nothing asks for more: the box every
## line had before it could grow (R3-09), so at 100% nothing moves.
static func box_floor(scale: float) -> float:
	return BOX_HEIGHT + (maxf(scale, 1.0) - 1.0) * 96.0


## The lines `text` needs at `width`, in px.
static func lines_height(font: Font, text: String, font_size: int, width: float) -> float:
	if font == null or text.is_empty():
		return 0.0
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y


## A line's height at `font_size`: the face's own, ascent and descent.
static func line_height(font: Font, font_size: int) -> float:
	return font.get_height(font_size) if font != null else float(font_size)


## Each line's width at `width`, as the engine breaks the text - what says
## whether a line runs under the continue mark's caps.
static func line_widths(font: Font, text: String, font_size: int, width: float) -> PackedFloat32Array:
	var widths := PackedFloat32Array()
	if font == null or text.is_empty():
		return widths
	var paragraph := TextParagraph.new()
	paragraph.width = width
	paragraph.add_string(text, font, font_size)
	for index in paragraph.get_line_count():
		widths.append(paragraph.get_line_width(index))
	return widths


## The reading column's width for `text`, `available` being all the body can
## have (narrower beside a face). The width is chosen first and the height
## follows from it (round 3's sharper fix), so nothing is circular:
## - the box every line had (box_floor) when the text fits it, at MEASURE
##   (at the text size) or, failing that, at the full width;
## - else the box grows: MEASURE's width unless the text at it needs more
##   than the capped box, in which case the full width.
## Shared with the text-fit test.
static func column_width(font: Font, text: String, font_size: int, available: float,
		scale: float = 1.0) -> float:
	var measure := minf(available, MEASURE * scale)
	if font == null or text.is_empty():
		return measure
	var floor_body := box_floor(scale) - BODY_PAD
	var at_measure := lines_height(font, text, font_size, measure)
	if at_measure <= floor_body:
		return measure
	if lines_height(font, text, font_size, available) <= floor_body:
		return available
	return measure if at_measure <= BOX_CAP - BODY_PAD else available


## Where a `width`-wide column starts in `available`: beside a face, at the
## face's edge; else centred in the box.
static func column_left(width: float, available: float) -> float:
	if available < BODY_RIGHT - BODY_LEFT_PLAIN:
		return BODY_RIGHT - available
	return floorf(BOX_LEFT + (BOX_RIGHT - BOX_LEFT - width) / 2.0)


## Where the continue mark's caps begin, in canvas x.
static func keys_left(font: Font) -> float:
	if font == null:
		return BODY_RIGHT
	return BODY_RIGHT - ceilf(KeyHintRow.line_width(font, KEY_CONTINUE, KEYS_SIZE))


## The rows the continue mark's caps cover in a `box_h` box, from its top:
## the row is the box's last line + KEY_ROW_DROP px, and the cap (CAP_H
## tall) sits centred in it, as KeyHintRow draws it.
static func cap_rows(font: Font, font_size: int, box_h: float) -> Vector2:
	var line := line_height(font, font_size)
	var cap_top := box_h - line - KEY_ROW_DROP + floorf((line - KeyHintRow.CAP_H) / 2.0)
	return Vector2(cap_top, cap_top + KeyHintRow.CAP_H)


## Whether a line of `text` shares rows with the caps of a `box_h` box and
## runs under them (R3-08's leftovers): the body starts BODY_TOP down, and
## a line from `left` that crosses the cap's rows and ends past `keys_x`
## clashes - its descender dipped three px into the ENTER cap.
static func keys_clash(font: Font, text: String, font_size: int, width: float, left: float,
		box_h: float, keys_x: float) -> bool:
	var line := line_height(font, font_size)
	var cap := cap_rows(font, font_size, box_h)
	var widths := line_widths(font, text, font_size, width)
	for index in widths.size():
		var top := BODY_TOP + index * line
		if top + line <= cap.x:
			continue
		if top >= cap.y:
			break
		if left + widths[index] > keys_x:
			return true
	return false


## The body's layout for `text` at a text scale, in one place for the panel
## and the text-fit test: the column's width and left edge, the box - its
## floor when the lines fit it, else grown to hold them, capped at BOX_CAP -
## the body's height inside the box, the key row's reserve, and whether the
## body scrolls. The body gets every row its lines measure (a); when a line
## would run under the continue mark's caps, or the body scrolls, the box
## grows by the key row so the body ends above it (b).
static func fit(font: Font, text: String, font_size: int, available: float,
		scale: float = 1.0) -> Dictionary:
	var floor_h := box_floor(scale)
	var width := column_width(font, text, font_size, available, scale)
	var left := column_left(width, available)
	var needed := lines_height(font, text, font_size, width)
	var box := floor_h if needed <= floor_h - BODY_PAD else minf(BOX_CAP, ceilf(needed) + BODY_PAD)
	var scrolls := needed > BOX_CAP - BODY_PAD
	var reserve := 0.0
	if scrolls or keys_clash(font, text, font_size, width, left, box, keys_left(font)):
		reserve = line_height(font, font_size) + KEY_ROW_PAD
		if not scrolls:
			box = minf(BOX_CAP, maxf(floor_h, ceilf(needed) + BODY_PAD + reserve))
			scrolls = needed > box - BODY_PAD - reserve
	return {
		"width": width, "left": left, "box": box,
		"body": box - BODY_PAD - reserve, "reserve": reserve, "scrolls": scrolls,
	}


## The box's height for `text` at a text scale (fit).
static func box_height(font: Font, text: String, font_size: int, available: float,
		scale: float = 1.0) -> float:
	return float(fit(font, text, font_size, available, scale)["box"])


## The top edge of what the panel holds at the bottom of the screen, in
## canvas px, from its last layout: the line's box (taller at a larger text
## size), or the commit's plate; 0 under a ceremony, which has the screen.
## The room camera clears it while a line is up.
func box_top() -> float:
	return _box_top


## The widest line of a question, so the plate can open for it before wrapping.
static func _widest_line(font: Font, text: String, font_size: int) -> float:
	if font == null or text.is_empty():
		return 0.0
	var widest := 0.0
	for part in text.split("\n"):
		widest = maxf(widest, font.get_string_size(String(part), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return widest


## The gauge plus the "n/m after this" words, in the px _draw_cost spends.
func _cost_row_width() -> float:
	var budget := int(_cost.get("budget", 0))
	var spent := int(_cost.get("spent", -1))
	if spent < 0 or budget <= 0 or body_label == null:
		return 0.0
	var font := body_label.get_theme_font("normal_font")
	if font == null:
		return 0.0
	var after := mini(spent + 1, budget)
	var words := tr("%d/%d after this") % [after, budget]
	var words_w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, COST_WORD_SIZE).x
	return float(budget) * (GAUGE_W + GAUGE_GAP) + 6.0 + words_w


## Plate width that lets the cost row finish COST_KEY_GAP px before the keys.
func _cost_plate_width(keys_w: float) -> float:
	var row := _cost_row_width()
	if row <= 0.0:
		return 0.0
	return row + keys_w + PLATE_PAD * 2.0 + COST_KEY_GAP


## Widest centred plate that keeps PLATE_MARGIN px inside the 640-wide view.
func _plate_width_limit() -> float:
	return 640.0 - PLATE_MARGIN * 2.0


## The commit's plate. The size every short question had (PLATE_SIZE at the
## text scale, centred on PLATE_MID) stays when the question and the cost
## row both fit it. A longer question widens it up to PLATE_CAP and only
## then wraps, the plate growing by those lines; the cost row widens it so
## its words end before the keys. Past PLATE_LOW_BOTTOM the plate moves up.
func _layout_plate(line: float) -> void:
	var base := Vector2(minf(PLATE_CAP, PLATE_SIZE.x * _text_scale), PLATE_SIZE.y * _text_scale).round()
	var body_font := body_label.get_theme_font("normal_font")
	var body_size := body_label.get_theme_font_size("normal_font_size")
	var question := body_label.get_parsed_text()
	if question.is_empty():
		question = body_label.text
	var widest := _widest_line(body_font, question, body_size)
	var keys_w := 0.0
	if _key_hint != null:
		var hint_font := _key_hint.get_theme_font("font")
		keys_w = ceilf(KeyHintRow.line_width(hint_font, tr(KEY_CONFIRM), _key_hint.get_theme_font_size("font_size")))
	var width := base.x
	if widest > width - PLATE_PAD * 2.0:
		width = minf(PLATE_CAP, maxf(width, ceilf(widest + PLATE_PAD * 2.0)))
	var for_cost := _cost_plate_width(keys_w)
	if for_cost > width:
		width = minf(_plate_width_limit(), maxf(width, ceilf(for_cost)))
	var for_keys := keys_w + PLATE_PAD * 2.0
	if for_keys > width:
		width = minf(_plate_width_limit(), maxf(width, ceilf(for_keys)))
	var body_w := width - PLATE_PAD * 2.0
	var one_slot := line + 4.0
	# A question the old plate already held keeps that plate, including the
	# one-line body. Anything wider, or a question that wraps, is measured.
	var fits_today := width == base.x and not question.contains("\n") and widest <= body_w
	var body_h := one_slot
	if not fits_today and body_font != null and not question.is_empty():
		var text_h := lines_height(body_font, question, body_size, body_w)
		if text_h > one_slot:
			body_h = text_h
	var height := base.y
	if body_h > one_slot:
		height += ceilf(body_h - one_slot)
	var plate_size := Vector2(width, height)
	var pos := (Vector2(320.0, PLATE_MID) - plate_size / 2.0).floor()
	if pos.y + plate_size.y > PLATE_LOW_BOTTOM:
		pos.y = PLATE_LOW_BOTTOM - plate_size.y
	elif pos.y < PLATE_LOW_TOP:
		pos.y = PLATE_LOW_TOP
	if pos.x < PLATE_MARGIN:
		pos.x = PLATE_MARGIN
	if pos.y < PLATE_MARGIN:
		pos.y = PLATE_MARGIN
	if pos.x + plate_size.x > 640.0 - PLATE_MARGIN:
		pos.x = 640.0 - PLATE_MARGIN - plate_size.x
	if pos.y + plate_size.y > 360.0 - PLATE_MARGIN:
		pos.y = 360.0 - PLATE_MARGIN - plate_size.y
	var plate := Rect2(pos, plate_size)
	_box_top = plate.position.y
	body_label.scroll_active = false
	_place(_backdrop, plate)
	var font := speaker_label.get_theme_font("font")
	var size := speaker_label.get_theme_font_size("font_size")
	var tab_w := 0.0
	if font != null and not speaker_label.text.is_empty():
		tab_w = font.get_string_size(speaker_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 14.0
	speaker_label.visible = not speaker_label.text.is_empty()
	_place(speaker_label, Rect2(plate.position.x + 10.0, plate.position.y - line - 3.0, tab_w, line + 4.0))
	var inner := plate.grow(-PLATE_PAD)
	_place(body_label, Rect2(inner.position.x, inner.position.y - 2.0, inner.size.x, body_h))
	if _key_hint != null:
		_key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place(_key_hint, Rect2(inner.end.x - keys_w, inner.end.y - line - 2.0, keys_w, line + 2.0))
	_layout_confirmation(inner.position.x, inner.end.y - line * 2.0 - 4.0, line)
	if _cost_preview != null and _cost_preview.visible:
		_place(_cost_preview, Rect2(inner.position.x, inner.end.y - line - 3.0, inner.size.x - keys_w - 6.0, line + 4.0))


## The confirmation's keycaps over KeyHint's place, and the cost gauge a line
## under the price. Hidden for anything that is not a commit's question.
func _layout_confirmation(body_left: float, top: float, line: float) -> void:
	var asking := awaiting_confirmation and not _ceremony
	if _confirm_keys != null:
		_confirm_keys.visible = asking
		if asking and _key_hint != null:
			_place(_confirm_keys, Rect2(_key_hint.position, _key_hint.size))
			_confirm_keys.queue_redraw()
	if _cost_preview != null:
		var priced: bool = asking and int(_cost.get("spent", -1)) >= 0 and int(_cost.get("budget", 0)) > 0
		_cost_preview.visible = priced
		if priced:
			_place(_cost_preview, Rect2(body_left, top + 10.0 + line * 2.2, 320.0, line + 4.0))
			_cost_preview.queue_redraw()


func _draw_confirm_keys() -> void:
	if _key_hint == null or _key_hint.text.is_empty():
		return
	var font := _key_hint.get_theme_font("font")
	var size := _key_hint.get_theme_font_size("font_size")
	var width := KeyHintRow.line_width(font, tr(KEY_CONFIRM), size)
	# Right-aligned in KeyHint's box, where its words sat.
	KeyHintRow.draw_line_of_keys(_confirm_keys, font, tr(KEY_CONFIRM),
		Rect2(_confirm_keys.size.x - width, 0.0, width, _confirm_keys.size.y), size, UiPalette.DIM)


## The continue mark, right-aligned where KeyHint's words sat; the row's own
## modulate carries the breathing.
func _draw_continue_keys() -> void:
	if _key_hint == null:
		return
	var font := _key_hint.get_theme_font("font")
	var size := _key_hint.get_theme_font_size("font_size")
	var width := KeyHintRow.line_width(font, KEY_CONTINUE, size)
	KeyHintRow.draw_line_of_keys(_continue_keys, font, KEY_CONTINUE,
		Rect2(_continue_keys.size.x - width, 0.0, width, _continue_keys.size.y), size, UiPalette.DIM)


func _draw_cost() -> void:
	var spent := int(_cost.get("spent", 0))
	var budget := int(_cost.get("budget", 0))
	if budget <= 0:
		return
	var font := body_label.get_theme_font("normal_font") if body_label != null else null
	if font == null:
		return
	var size := COST_WORD_SIZE
	var base := 11.0
	# The HUD's gauge, so it needs no name here.
	var x := 0.0
	# The pip this commit would spend breathes; the spent ones sit in amber.
	var breath := 0.55 + 0.45 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 6.0))
	for i in budget:
		var seg := Rect2(x + i * (GAUGE_W + GAUGE_GAP), base - 7.0, GAUGE_W, GAUGE_H)
		if i < spent:
			_cost_preview.draw_rect(seg, AMBER)
		elif i == spent:
			_cost_preview.draw_rect(seg, GAUGE_OFF)
			_cost_preview.draw_rect(seg, Color(AMBER, breath))
		else:
			_cost_preview.draw_rect(seg, GAUGE_OFF)
			UiDraw.frame(_cost_preview, seg, GAUGE_EDGE)
	x += budget * (GAUGE_W + GAUGE_GAP) + 6.0
	var after := mini(spent + 1, budget)
	_cost_preview.draw_string(font, Vector2(x, base), tr("%d/%d after this") % [after, budget],
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, GAUGE_DIM)


func _place(node: Control, rect: Rect2) -> void:
	if node == null:
		return
	node.position = rect.position
	node.size = rect.size


## Whether a line under `speaker` stands beside a face - a portrait, the
## recording's scope or the log's record - and so has the narrower column.
## Shared with the text-fit test, which measures each line at its own width.
static func speaker_has_face(speaker: String) -> bool:
	if speaker.to_lower().ends_with("recorded") or speaker.to_upper() == "SHIFT LOG":
		return true
	for key in PORTRAITS:
		if speaker.to_upper().contains(key) and ResourceLoader.exists(String(PORTRAITS[key])):
			return true
	return false


## The face beside the words. Speakers map by name; the shared silhouette
## with per-character tint is exactly how the rooms cast these people.
func _sync_portrait(speaker: String) -> void:
	if portrait == null:
		return
	# A recorded voice has no face in the room; it gets a recording's face.
	var recorded := speaker.to_lower().ends_with("recorded")
	var logged := speaker.to_upper() == "SHIFT LOG"
	if _recording != null:
		_recording.visible = recorded
	if _log_face != null:
		_log_face.visible = logged
	if recorded or logged:
		portrait.texture = null
		portrait.visible = true
		return
	for key in PORTRAITS:
		if speaker.to_upper().contains(key) and ResourceLoader.exists(String(PORTRAITS[key])):
			portrait.texture = load(String(PORTRAITS[key]))
			portrait.modulate = Color.WHITE
			portrait.visible = true
			return
	portrait.visible = speaker_has_face(speaker)


func _resolve_nodes() -> void:
	if speaker_label == null:
		speaker_label = get_node_or_null("SpeakerLabel") as Label
		if speaker_label != null:
			_tab_style = speaker_label.get_theme_stylebox("normal")
	if body_label == null:
		body_label = get_node_or_null("BodyLabel") as RichTextLabel
		# Lay the whole line out before typing it (studio review, BUG-02): a
		# partial line then starts at its final x and wraps where it will end
		# up - no word jumping lines mid-type, no centred line sliding left.
		if body_label != null:
			body_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
			# A click on the words moves the line on, as a click above it does:
			# the label stopped it (QA, 21/10).
			body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var frame := get_node_or_null("PortraitFrame") as Control
		if frame != null:
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if portrait == null:
		portrait = get_node_or_null("PortraitRect") as TextureRect
	if _veil == null:
		_veil = get_node_or_null("Veil") as ColorRect
	if _rule == null:
		_rule = get_node_or_null("CeremonyRule") as ColorRect
	if _backdrop == null:
		_backdrop = get_node_or_null("Backdrop") as Control
	if _frame == null:
		_frame = get_node_or_null("PortraitFrame") as Control
	if _key_hint == null:
		_key_hint = get_node_or_null("KeyHint") as Label
	if _ceremony_keys == null:
		_ceremony_keys = Control.new()
		_ceremony_keys.name = "CeremonyKeys"
		_ceremony_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ceremony_keys.visible = false
		add_child(_ceremony_keys)
		_ceremony_keys.draw.connect(func() -> void:
			KeyHintRow.draw_line_of_keys(_ceremony_keys, get_theme_default_font(), ceremony_row_text(),
				Rect2(Vector2.ZERO, _ceremony_keys.size), 12, UiPalette.DIM))
	if _lead_cap == null and body_label != null:
		_lead_cap = Control.new()
		_lead_cap.name = "LeadKeyCap"
		_lead_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lead_cap.set_anchors_preset(Control.PRESET_FULL_RECT)
		body_label.add_child(_lead_cap)
		_lead_cap.draw.connect(_draw_lead_cap)
	if _continue_keys == null:
		_continue_keys = Control.new()
		_continue_keys.name = "ContinueKeys"
		_continue_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_continue_keys.visible = false
		add_child(_continue_keys)
		_continue_keys.draw.connect(_draw_continue_keys)
	if _confirm_keys == null:
		_confirm_keys = Control.new()
		_confirm_keys.name = "ConfirmKeys"
		_confirm_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_confirm_keys.visible = false
		add_child(_confirm_keys)
		_confirm_keys.draw.connect(_draw_confirm_keys)
	if _cost_preview == null:
		_cost_preview = Control.new()
		_cost_preview.name = "CostPreview"
		_cost_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cost_preview.visible = false
		add_child(_cost_preview)
		_cost_preview.draw.connect(_draw_cost)
	if _recording == null and portrait != null:
		_recording = preload("res://scripts/ui/recording_face.gd").new()
		_recording.name = "RecordingFace"
		_recording.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_recording.visible = false
		add_child(_recording)
		move_child(_recording, portrait.get_index() + 1)
	if _log_face == null and portrait != null:
		_log_face = preload("res://scripts/ui/log_face.gd").new()
		_log_face.name = "LogFace"
		_log_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_log_face.visible = false
		add_child(_log_face)
		move_child(_log_face, portrait.get_index() + 1)
