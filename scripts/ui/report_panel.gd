extends Control

signal submit_requested(hypothesis_id: String)
## The filed report has gone (close_filed): after its FILED hold in a live
## tree, in the same call where there is none. Main presents the payoff
## card on this, never under the stamp - the panels take unhandled input in
## reverse tree order, so a line held under the report saw the fast ENTER
## the stamp refused: one press showed it whole under the report, a second
## dismissed it before the report had gone (R3-08).
signal filed_closed

# Authored hypotheses as {id, label}. Populated from chapter content via
# configure(); the defaults only keep the panel usable if it is shown unconfigured.
var hypotheses: Array[Dictionary] = [
	{"id": "command_coverup", "label": "command_coverup"},
	{"id": "mara_sabotage", "label": "mara_sabotage"},
]
## Nothing chosen until the player picks (R3-01: the panel opened on its
## first conclusion, and the first was the right answer in every shift).
var selected_index := -1
var clue_titles: Dictionary = {}
## Main's report_readiness: hypothesis_id -> {ok, lines}. Left unset - the
## panel on its own, in a test - every conclusion is ready.
var readiness: Callable
var _unread_names: Array[String] = []
var _ready_state: Dictionary = {"ok": true, "lines": []}
## A refusal from the gate itself (Main's backstop), up until the pick moves.
var _refusal := ""
## The TEXT SIZE step the report is drawn at (set_text_scale).
var text_scale := 1.0

const ReportCanvas := preload("res://scripts/ui/report_canvas.gd")



## The house frame (studio review, UI-01), its tab amber - the report: filing spends the shift.
func _ready() -> void:
	UiFrame.apply(get_node_or_null("Backdrop") as NinePatchRect)

func configure(reports: Array, clues: Array = []) -> void:
	for clue in clues:
		if typeof(clue) != TYPE_DICTIONARY:
			continue
		var clue_id := String(clue.get("id", ""))
		if clue_id.is_empty():
			continue
		clue_titles[clue_id] = String(clue.get("title", clue_id))
	var next: Array[Dictionary] = []
	for report in reports:
		if typeof(report) != TYPE_DICTIONARY:
			continue
		var id := String(report.get("id", ""))
		if id.is_empty():
			continue
		var label := String(report.get("label", ""))
		next.append({"id": id, "label": label if not label.is_empty() else id})
	if next.is_empty():
		return
	hypotheses = next
	selected_index = -1
	_refusal = ""
	_refresh()


func hypothesis_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry in hypotheses:
		ids.append(String(entry.get("id", "")))
	return ids


func show_review_warning(unreviewed: Array) -> void:
	_unread_names.clear()
	for item in unreviewed:
		var clue_id := String(item)
		_unread_names.append(String(clue_titles.get(clue_id, clue_id)))
	_refresh()


## The gate's own refusal, in the warning box (Main's backstop behind a bar
## that would not arm) - never a line under this plate, which covered it.
func show_refusal(text: String) -> void:
	_refusal = text
	_disarm()
	_refresh()


## A conclusion is picked.
func chosen() -> bool:
	return selected_index >= 0 and not hypotheses.is_empty()


## The picked conclusion would file: the bar is amber and ENTER arms.
func can_file() -> bool:
	return chosen() and bool(_ready_state.get("ok", true))


## Filing cannot be undone (round 2 sign-off): the panel takes no ENTER for
## OPEN_GUARD_MS after it opens - a key still down from the board does not
## file - and the first ENTER arms the filing, the second files, within
## ARM_MS; moving to another conclusion disarms it.
const OPEN_GUARD_MS := 350
const ARM_MS := 3000
## A mash of ENTER, or a double click on the bar, filed on the second press
## a few milliseconds later, and a filed report cannot be revised. The press
## that files waits this long after the last filing press taken while armed
## (the arming press included). An earlier one starts that wait again and
## does not keep the window open.
const ARM_SETTLE_MS := 300
const SUBMIT_TEXT := "ENTER! to SUBMIT — TIME ADVANCES — CANNOT REVISE"  # i18n
const ARMED_TEXT := "ENTER! again to SUBMIT — CANNOT REVISE"  # i18n
## The bar with nothing picked, and over a conclusion the record will not
## take: quiet notes in DIM - no amber, since nothing will be spent (R3-01).
const CHOOSE_TEXT := "UP/DOWN choose a conclusion"  # i18n
const NOT_READY_TEXT := "NOT READY TO FILE"  # i18n
## Under the FILED stamp the bar says what just happened, quietly, and the
## warning box is empty: asked afresh, readiness answers for a shift that
## has just been filed - NOT READY TO FILE and "The shift is not done." -
## which the first stamp frames showed under the stamp (R3-08).
const FILED_TEXT := "FILED — TIME ADVANCES"  # i18n
## Filed (studio review round 3, R3-08): the chosen card wears a FILED
## stamp (report_canvas) for FILED_HOLD_S before the panel goes - in a live
## tree; where there is none the panel goes at once, as it always did. No
## key is taken while the stamp stands.
const FILED_HOLD_S := 0.45
## The cues the keys answer with (R3-10), at sfx_levels.json's gains.
const MOVE_CUE := "res://assets/audio/ui_move.wav"
const ARM_CUE := "res://assets/audio/ui_arm.wav"
const REFUSE_CUE := "res://assets/audio/ui_refuse.wav"
const FILE_CUE := "res://assets/audio/commit_heavy.wav"
var _opened_msec := -100000
var _armed_until := 0
var _settle_from_msec := 0
var _filed := false


## Every opening starts with nothing chosen and asks readiness afresh. Main
## opens the report through here; a bare show() (the capture tool) is caught
## by the visibility notification below, which the tree sends.
func open() -> void:
	selected_index = -1
	_refusal = ""
	_filed = false
	_opened_msec = Time.get_ticks_msec()
	_disarm()
	show()
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_opened_msec = Time.get_ticks_msec()
		selected_index = -1
		_refusal = ""
		_filed = false
		_disarm()
		_refresh()


## The report is filed: stamp the chosen card and hold it FILED_HOLD_S, then
## go; out of a live tree, go at once. filed_closed follows the hide either
## way. The hold is a beat the pause holds (UiMotion.beat): the engine's
## default timer ran through a pause opened inside the window. Returns how
## long the panel stays.
func close_filed() -> float:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		hide()
		filed_closed.emit()
		return 0.0
	_filed = true
	_refresh()
	UiMotion.beat(self, FILED_HOLD_S).timeout.connect(func() -> void:
		_filed = false
		hide()
		filed_closed.emit())
	return FILED_HOLD_S


## True while the FILED stamp stands on the chosen card.
func filed() -> bool:
	return _filed


## True while the next ENTER files.
func armed() -> bool:
	return Time.get_ticks_msec() < _armed_until


func _disarm() -> void:
	_armed_until = 0
	_refresh_bar()


## The arm window can end without a key; refresh the bar then, since
## _unhandled_input only disarms when the next press arrives.
func _process(_delta: float) -> void:
	if not visible or _filed or _armed_until <= 0 or armed():
		return
	_disarm()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _filed:
		# Filed and stamped: the panel is on its way out and takes no key.
		_mark_input_handled()
		return
	if _armed_until > 0 and not armed():
		_disarm()
	# As on the first-launch picker: the report takes every mouse event while
	# it is up (QA, 21/10). A click on a conclusion picks it, a click on the
	# one already picked or on the filing bar is ENTER, hover moves nothing.
	var mouse := event as InputEventMouse
	if mouse != null:
		_mark_input_handled()
		var click := mouse as InputEventMouseButton
		if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
			return
		# ESC's pair, before a card or the bar: it files nothing, armed or
		# not, and the opening guard does not apply — ESC is not guarded.
		if back_at(click.position):
			UiMotion.closed(self)
			hide()
			return
		# C-2: the second click of a double click on the board's FILE bar used
		# to land on the report and pick the middle conclusion.
		if click.double_click:
			return
		var card := card_at(mouse.position)
		if card >= 0 and card != _pick():
			selected_index = card
			_move_pick()
			UiMotion.cue(self, MOVE_CUE, -8.0)
		elif card >= 0 or file_bar_at(mouse.position):
			_take_file(false)
		return
	# The conclusions stand in a column, so UP/DOWN move through them too -
	# a player who sees a stack presses the vertical keys first. From nothing
	# chosen, DOWN lands on the first card and UP on the last.
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		selected_index = hypotheses.size() - 1 if selected_index < 0 \
			else wrapi(selected_index - 1, 0, hypotheses.size())
		_move_pick()
		UiMotion.cue(self, MOVE_CUE, -8.0)
		_mark_input_handled()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		selected_index = 0 if selected_index < 0 else wrapi(selected_index + 1, 0, hypotheses.size())
		_move_pick()
		UiMotion.cue(self, MOVE_CUE, -8.0)
		_mark_input_handled()
	elif event.is_action_pressed("ui_accept", false, true):
		# Exact: ALT+ENTER is the full-screen key, not a filing (R3-02).
		_mark_input_handled()
		_take_file(event is InputEventAction)
	elif event.is_action_pressed("ui_cancel"):
		UiMotion.closed(self)
		hide()
		_mark_input_handled()


## A filing press, from ENTER or a click on the picked conclusion or the bar:
## the opening guard and the arm-then-file beat in one place (QA, 21/10).
## `instant` is a synthetic action event, which the guard has always let by.
func _take_file(instant: bool) -> void:
	if not instant and Time.get_ticks_msec() - _opened_msec < OPEN_GUARD_MS:
		return
	# Nothing chosen, or a conclusion the record will not take: ENTER
	# files nothing - the bar and the warning under it say why, and the
	# press is refused aloud (R3-10).
	if not can_file():
		UiMotion.cue(self, REFUSE_CUE, -8.0)
		return
	var now: int = Time.get_ticks_msec()
	if not armed():
		_armed_until = now + ARM_MS
		_settle_from_msec = now
		_refresh()
		UiMotion.cue(self, ARM_CUE, -8.0)
		return
	# Too soon after the arm, or after another mash: filing nothing leaves the
	# window where it is, so a stuck key cannot hold it open.
	if not instant and now - _settle_from_msec < ARM_SETTLE_MS:
		_settle_from_msec = now
		return
	_disarm()
	UiMotion.cue(self, FILE_CUE, 0.0)
	submit_requested.emit(_selected_id())


func _move_pick() -> void:
	_refusal = ""
	_armed_until = 0
	_refresh()



func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()

func _selected_id() -> String:
	if not chosen():
		return ""
	var index := wrapi(selected_index, 0, hypotheses.size())
	return String(hypotheses[index].get("id", ""))


## Ask Main whether the picked conclusion would file - on open and on every
## move of the pick, so the bar and the warning are never a press behind.
func _check_readiness() -> void:
	if not chosen() or not readiness.is_valid():
		_ready_state = {"ok": true, "lines": []}
		return
	var state: Variant = readiness.call(_selected_id())
	_ready_state = state if typeof(state) == TYPE_DICTIONARY else {"ok": true, "lines": []}


func _refresh_bar() -> void:
	var submit := get_node_or_null("Submit") as Label
	if submit == null:
		return
	if _filed:
		submit.text = tr(FILED_TEXT)
	elif not chosen():
		submit.text = tr(CHOOSE_TEXT)
	elif not can_file():
		submit.text = tr(NOT_READY_TEXT)
	elif armed():
		submit.text = tr(ARMED_TEXT)
	else:
		submit.text = tr(SUBMIT_TEXT)


## The warning box: the gate's refusal if there is one; else why the picked
## conclusion is not ready (report_readiness's lines - the unread note would
## say "you can still submit", which is not so); else the unread note.
func _refresh_warning() -> void:
	var warning := get_node_or_null("ReviewWarning") as Label
	if warning == null:
		return
	if _filed:
		warning.text = ""
	elif not _refusal.is_empty():
		warning.text = _refusal
	elif chosen() and not can_file():
		warning.text = "\n".join(_ready_state.get("lines", []))
	elif _unread_names.is_empty():
		warning.text = ""
	else:
		# The offer belongs to a bar that files. Before a pick the bar asks
		# for one and ENTER is inert, so the note is the fact alone.
		var note := tr("NOT YET READ: %s.") % unread_list(_unread_names, TranslationServer.get_locale())
		warning.text = note + tr(" You can still submit.") if chosen() else note


## How the unread note sets card names apart, by language: [name pattern,
## joint]. Japanese and Chinese card names carry their own commas
## ("架台2-4、23:14に空", "2-4 号托架，23:14 已空"), so an ASCII ", " between
## them hid where one name ended (T15 N4). There each name stands in its
## language's quotes, listed with 、 (a region, "ja_JP" or "zh_CN", falls back
## to its language). Everyone else: "A, B".
const UNREAD_FORMS := {"ja": ["「%s」", "、"], "zh": ["“%s”", "、"]}


static func unread_list(names: Array, locale: String) -> String:
	var form: Array = UNREAD_FORMS.get(locale, UNREAD_FORMS.get(locale.get_slice("_", 0), ["%s", ", "]))
	var parts: Array[String] = []
	for name in names:
		parts.append(String(form[0]) % String(name))
	return String(form[1]).join(parts)


var central_question := ""


func set_question(question: String) -> void:
	central_question = question
	_refresh()


## The TEXT SIZE setting reaches the report (main._apply_text_scale): the
## question, the cards, the warning box and the filing bar at
## roundi(12 x scale), laid out by report_canvas.layout at that size. At
## 100% every rect is the one the scene authored.
func set_text_scale(scale: float) -> void:
	text_scale = maxf(scale, 1.0)
	var size := roundi(12.0 * text_scale)
	for label_name in ["ReviewWarning", "Submit"]:
		var label := get_node_or_null(String(label_name)) as Label
		if label != null:
			label.add_theme_font_size_override("font_size", size)
	_refresh()


## The report's layout at its text size (report_canvas.layout), the warning
## box measured round what it holds now.
func report_layout() -> Dictionary:
	var warning := get_node_or_null("ReviewWarning") as Label
	var font: Font = warning.get_theme_font("font") if warning != null else get_theme_default_font()
	var labels: Array = []
	for entry in hypotheses:
		labels.append(String(entry.get("label", "")))
	return ReportCanvas.layout(font, ReportCanvas.wide_font(font), text_scale, central_question, labels,
		warning.text if warning != null else "",
		float(warning.get_theme_constant("line_spacing")) if warning != null else 3.0)


## The conclusion card under `point` in viewport coordinates, or -1: the
## stack's own rects at the text size the canvas draws them (QA, 21/10).
func card_at(point: Vector2) -> int:
	return ReportCanvas.card_index_at(report_layout(), _pick(), point)


## Whether `point` is on the filing bar the canvas draws - layout()'s rect,
## since anchors size no control before the tree (QA, 21/10).
func file_bar_at(point: Vector2) -> bool:
	return ReportCanvas.file_bar_rect(report_layout()).has_point(point)


## True when `point` (the same coordinates card_at takes) lies on the header's
## ESC pair — the keycap and its word — while the report is open and not
## filed. False for the cards, the filing bar, an empty key line, and hidden.
func back_at(point: Vector2) -> bool:
	if not visible or filed():
		return false
	var canvas := get_node_or_null("ReportCanvas")
	if canvas == null or not canvas.has_method("back_pair_rect"):
		return false
	var rect: Rect2 = canvas.back_pair_rect()
	return rect.has_area() and rect.has_point(point)


func _pick() -> int:
	return ReportCanvas.pick_index(selected_index, hypotheses.size())


## The warning box and the bar where the layout puts them (at 100%, the
## scene's own rects).
func _place_labels() -> void:
	var l := report_layout()
	for pair in [["ReviewWarning", l["warning"]], ["Submit", l["submit"]]]:
		var label := get_node_or_null(String(pair[0])) as Label
		if label != null:
			var rect: Rect2 = pair[1]
			label.position = rect.position
			label.size = rect.size


func _refresh() -> void:
	_check_readiness()
	_refresh_bar()
	_refresh_warning()
	_place_labels()
	var canvas := get_node_or_null("ReportCanvas")
	if canvas != null:
		canvas.queue_redraw()
	var hypothesis_label := get_node_or_null("HypothesisLabel") as Label
	if hypothesis_label == null or hypotheses.is_empty():
		return
	var question_line := "" if central_question.is_empty() else central_question + "\n\n"
	if not chosen():
		hypothesis_label.text = question_line + tr("CHOOSE A CONCLUSION  (UP / DOWN to choose)")
		return
	var index := wrapi(selected_index, 0, hypotheses.size())
	hypothesis_label.text = question_line + tr("CONCLUSION %d OF %d  (LEFT / RIGHT to change)

%s") % [
		index + 1,
		hypotheses.size(),
		String(hypotheses[index].get("label", "")),
	]
