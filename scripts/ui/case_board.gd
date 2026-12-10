extends Control

signal report_requested
## The board's place_node refused this pin (beta, 01/11): Main counts refusals
## for the sign-off completion code.
signal pin_refused
## A pin placed or lifted, or a link made: Main saves at once (QA, 21/10:
## the board was saved only when it closed, so a tab closed with it open lost
## the work).
signal board_changed

var board
var evidence
var node_definitions: Dictionary = {}
var clue_definitions: Dictionary = {}
var node_ids: Array[String] = []
var relation_options: Array[Dictionary] = []
# Slot ids come from the chapter's board schema; relations and report are the
# two fixed tail entries every chapter has.
var slot_order: Array[String] = ["actor", "sequence", "motive"]
var slot_prompts: Dictionary = {}
var slot_minimums: Dictionary = {}
var central_question := ""
var focus_order: Array[String] = ["actor", "sequence", "motive", "relations", "report"]
var focus_index := 0
var option_index := 0
## Main's filing_readiness: () -> {ok, step}, for the FILE pane. Left unset
## - the board on its own, in a test - the pane reads its own counts.
var readiness: Callable
## What the last press was refused for, shown in the readout until the next.
var _refused_line := ""
## The TEXT SIZE step the board is drawn at (set_text_scale): 1.0, 1.25, 1.5.
var text_scale := 1.0
## T30 (board_play_v2 on): CONNECTIONS is a picker. 0 the first card (or a
## link made, to take it off), 1 the verb, 2 the second card.
var link_step := 0
var link_from := ""
var link_verb := ""

const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")

## Authored relation verbs are ids. This is the one place they become words:
## the board's panes, the readout and the tests all ask here.
const VERB_WORDS := {
	"occurred_before_after": "before / after",  # i18n
	"moved_accessed": "moved / accessed",  # i18n
	"was_at": "was at",  # i18n
	"authorized": "authorised",  # i18n
	"contradicts": "contradicts",  # i18n
	"supports": "supports",  # i18n
}
## The readout under a card pinned where it does not count (R4-02).
const UNCOUNTED_LINE := "Pinned, not counted. This card does not answer: %s"  # i18n
## The hint row's words, authored in the scene; its keycaps follow them.
const HINT := "LEFT/RIGHT tab · UP/DOWN evidence · ENTER pin or unpin · ESC close · ~time holds here"  # i18n
## The same row while the mouse is in use: a click pins (oss backlog 12).
const HINT_MOUSE := "LEFT/RIGHT tab · UP/DOWN evidence · CLICK pin or unpin · ESC close · ~time holds here"  # i18n
## T30b (board_play_v2): CONNECTIONS' own row - it picks links, it pins
## nothing - and mid-link, where ESC steps back.
const HINT_LINK := "LEFT/RIGHT tab · UP/DOWN choose · ENTER pick or take off · ESC close · ~time holds here"  # i18n
const HINT_LINK_MOUSE := "LEFT/RIGHT tab · UP/DOWN choose · CLICK pick or take off · ESC close · ~time holds here"  # i18n
const HINT_LINK_BACK := "LEFT/RIGHT tab · UP/DOWN choose · ENTER pick · ESC back · ~time holds here"  # i18n
const HINT_LINK_BACK_MOUSE := "LEFT/RIGHT tab · UP/DOWN choose · CLICK pick · ESC back · ~time holds here"  # i18n
const HOLDS := BoardCanvas.HOLDS
## T30b: why a press on the picker did nothing.
const LOCKED_LINE := "This link holds. It stays on the board."  # i18n
const DRAFTS_FULL_LINE := "%d unchecked links at most. Take one off first."  # i18n
## T30b: every draw, take-off and lock, for Main to keep in the local log:
## op "draw" / "remove" / "lock", the link as from|verb|to, true or not.
signal link_logged(op: String, link: String, is_true: bool)



## The house frame (studio review, UI-01), its tab cyan - the board: time holds here.
func _ready() -> void:
	UiFrame.apply(get_node_or_null("Backdrop") as NinePatchRect)
	add_to_group(InputGlyphs.GROUP)
	_reword_hint()


## The device changed (InputGlyphs): the row names the mouse or the keys.
func refresh_glyphs() -> void:
	_reword_hint()


## The hint row's words in the current language: at load, and on every
## refresh, so a LANGUAGE change (which restyles the board) reaches them.
func _reword_hint() -> void:
	var hint := get_node_or_null("HintLabel") as Label
	if hint != null:
		hint.text = tr(HINT_MOUSE) if InputGlyphs.mouse else tr(HINT)
		if BoardCanvas.v2() and not focus_order.is_empty() \
				and focus_order[wrapi(focus_index, 0, focus_order.size())] == "relations":
			if link_step > 0:
				hint.text = tr(HINT_LINK_BACK_MOUSE) if InputGlyphs.mouse else tr(HINT_LINK_BACK)
			else:
				hint.text = tr(HINT_LINK_MOUSE) if InputGlyphs.mouse else tr(HINT_LINK)
	_fit_hint_font_size()


## Reopened, the board starts clean: the last visit's refused pin is not
## this visit's (sprint A's verifier; as report_panel does on open). Sent
## for show() and for Main's visible toggle alike, in and out of the tree.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		_refused_line = ""
		_reset_link()
		_refresh()

## Main's choice of tab on opening (board_open_focus): a slot's id or
## "report"; "" or an id the board has not got keeps the focus it had.
func focus_tab(tab: String) -> void:
	var index := focus_order.find(tab)
	if tab.is_empty() or index < 0:
		return
	focus_index = index
	option_index = 0
	_reset_link()
	_refresh()


func verb_words(id: String) -> String:
	return tr(String(VERB_WORDS.get(id, id.replace("_", " "))))


## The TEXT SIZE setting reaches the board (main._apply_text_scale): every
## word the board shows - the question, the tabs, the panes, the readout and
## the keys under it - at roundi(12 x scale), laid out by board_canvas.frame
## at that size. At 100% every rect is the one the scene authored.
func set_text_scale(scale: float) -> void:
	text_scale = maxf(scale, 1.0)
	var size := BoardCanvas.font_size_for(text_scale)
	for label_name in ["Title", "EvidenceText", "HintLabel"]:
		var label := get_node_or_null(String(label_name)) as Label
		if label != null:
			label.add_theme_font_size_override("font_size", size)
	_fit_hint_font_size()
	_refresh()


## The board's frame at its text size (board_canvas.frame), with the readout
## as tall as the focused tab's words need.
func board_frame() -> Dictionary:
	return BoardCanvas.frame(_board_font(), text_scale, readout_need())


## What the focused tab's readout needs past 100%, in px: on a slot's tab
## the tallest clue the chapter has - so the panes keep one height whichever
## piece is picked - on CONNECTIONS the links on the board as they stand, on
## FILE nothing. At least a line, for a refusal. 0 at 100%, where the readout
## keeps its authored box.
func readout_need() -> float:
	if text_scale <= 1.0:
		return 0.0
	var focus: String = focus_order[wrapi(focus_index, 0, focus_order.size())] if not focus_order.is_empty() else ""
	if focus == "report":
		return 0.0
	var font := _board_font()
	var size := BoardCanvas.font_size_for(text_scale)
	var width := BoardCanvas.readout_width(text_scale)
	var spacing := _readout_spacing()
	var need := BoardCanvas.words_height(font, "x", size, width, spacing)
	if focus == "relations":
		return maxf(need, BoardCanvas.words_height(font, _placed_relations_text(), size, width, spacing))
	for clue_id in clue_definitions:
		need = maxf(need, BoardCanvas.words_height(font,
			String((clue_definitions[clue_id] as Dictionary).get("body", "")), size, width, spacing))
	return maxf(need, BoardCanvas.words_height(font, _refused_line, size, width, spacing))


## TEXT SIZE 150%: translated rows were wider than the 608-px box; ja was cut at the right edge.
func _fit_hint_font_size() -> void:
	var hint := get_node_or_null("HintLabel") as Label
	if hint == null or hint.text.is_empty():
		return
	var keys_node := get_node_or_null("HintKeys") as Control
	var font: Font = keys_node.get_theme_default_font() if keys_node != null else get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return
	var max_fs: int = BoardCanvas.font_size_for(text_scale)
	var limit: float = BoardCanvas.HINT.size.x
	var fs: int = max_fs
	while fs >= 12:
		if KeyHintRow.line_width(font, hint.text, fs) <= limit:
			break
		fs -= 1
	if fs < 12:
		fs = 12
	hint.add_theme_font_size_override("font_size", fs)


func _board_font() -> Font:
	var readout := get_node_or_null("EvidenceText") as Label
	var font: Font = readout.get_theme_font("font") if readout != null else get_theme_default_font()
	return font if font != null else ThemeDB.fallback_font


func _readout_spacing() -> float:
	var readout := get_node_or_null("EvidenceText") as Label
	return float(readout.get_theme_constant("line_spacing")) if readout != null else BoardCanvas.LINE_SPACING


## The labels the frame places: the question's line, the readout and the
## hint row (its keycaps follow it). A readout with no room - FILE, past
## 100%, where the panes take the height - steps out rather than keep a
## Label's least line over the hint row.
func _place_labels() -> void:
	var f := board_frame()
	for pair in [["Title", f["title"]], ["EvidenceText", f["readout"]], ["HintLabel", f["hint"]]]:
		var label := get_node_or_null(String(pair[0])) as Label
		if label != null:
			var rect: Rect2 = pair[1]
			label.position = rect.position
			label.size = rect.size
	var readout := get_node_or_null("EvidenceText") as Label
	if readout != null:
		readout.visible = (f["readout"] as Rect2).size.y > 0.0


func configure(model, schema: Dictionary, registry, clues: Array) -> void:
	board = model
	evidence = registry
	node_definitions.clear()
	clue_definitions.clear()
	node_ids.clear()
	relation_options.clear()
	slot_order.clear()
	slot_prompts.clear()
	slot_minimums.clear()
	_refused_line = ""
	for slot in schema.get("slots", []):
		if typeof(slot) != TYPE_DICTIONARY:
			continue
		var slot_id := String(slot.get("id", ""))
		if not slot_id.is_empty():
			slot_order.append(slot_id)
			slot_prompts[slot_id] = String(slot.get("prompt", ""))
			slot_minimums[slot_id] = int(slot.get("minimum", 0))
	if not slot_order.is_empty():
		focus_order = slot_order.duplicate()
		focus_order.append("relations")
		focus_order.append("report")
		focus_index = 0
		option_index = 0
	for node in schema.get("nodes", []):
		if typeof(node) != TYPE_DICTIONARY:
			continue
		var node_id := String(node.get("id", ""))
		if node_id.is_empty():
			continue
		node_ids.append(node_id)
		node_definitions[node_id] = node
	for clue in clues:
		if typeof(clue) != TYPE_DICTIONARY:
			continue
		var clue_id := String(clue.get("id", ""))
		if not clue_id.is_empty():
			clue_definitions[clue_id] = clue
	for relation in schema.get("allowed_relations", []):
		if typeof(relation) == TYPE_DICTIONARY:
			relation_options.append(relation.duplicate(true))
	_refresh()


## The board is a place to arrange what you have found, not a place to read the
## chapter. A node backed by evidence appears only once that evidence is
## collected; nodes with no evidence (people, places) are things the player can
## already see in the room, so they are always available.
## The chapter's question becomes the board's standing header. The old title
## line's teaching ("arranging evidence does not advance time") moves to the
## hint row at the bottom, where the other controls already live.
func set_question(question: String) -> void:
	central_question = question
	var title := get_node_or_null("Title") as Label
	if title == null:
		return
	if question.is_empty():
		title.text = tr("CASE BOARD")
	else:
		title.text = question


func _is_available(node_id: String) -> bool:
	if not node_definitions.has(node_id):
		return false
	var evidence_id := String((node_definitions[node_id] as Dictionary).get("evidence_id", ""))
	if evidence_id.is_empty():
		return true
	if evidence == null or not evidence.has_method("collected_ids"):
		return false
	return evidence_id in evidence.collected_ids()


func _available_nodes() -> Array[String]:
	var available: Array[String] = []
	for node_id in node_ids:
		if _is_available(node_id):
			available.append(node_id)
	return available


## What a slot's tab offers: the available nodes of a type the slot takes.
## Every tab used to offer people and places that no slot of shifts two and
## three accepts, and the pin they refused still played board_pin (R3-01).
## People and places stay on offer where they belong, in CONNECTIONS.
func _offered_nodes(slot_id: String) -> Array[String]:
	if board == null or not board.has_method("accepts"):
		return _available_nodes()
	var accepts: Array = board.accepts(slot_id)
	var offered: Array[String] = []
	for node_id in _available_nodes():
		if accepts.has(String((node_definitions[node_id] as Dictionary).get("type", ""))):
			offered.append(node_id)
	return offered


## The FILE pane's question - would any conclusion file, and if none, what
## is the next step - put to Main when it is wired, else read off the counts.
func filing_readiness() -> Dictionary:
	if readiness.is_valid():
		var state: Variant = readiness.call()
		if typeof(state) == TYPE_DICTIONARY:
			return state
	var holds: bool = board != null and board.has_method("valid_evidence_count")
	for slot_id in slot_order:
		if not holds or int(board.valid_evidence_count(slot_id, evidence)) < int(slot_minimums.get(slot_id, 0)):
			holds = false
	return {"ok": holds, "step": ""}


## A relation is only offered once both of its endpoints are available, so the
## relation list cannot spell out a conclusion the player has not earned.
func _available_relations() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for relation in relation_options:
		var from_id := String(relation.get("from", ""))
		var to_id := String(relation.get("to", ""))
		if _is_available(from_id) and _is_available(to_id):
			available.append(relation)
	return available


## What CONNECTIONS lists: the authored links whose ends are gathered, or
## with the T30 switch on the picker's choices at its step.
func _relations_offered() -> Array:
	return link_choices() if BoardCanvas.v2() else _available_relations()


## The verbs the picker offers, each once (the chapter's own).
func link_verbs() -> Array[String]:
	if board == null or not board.has_method("verbs"):
		return []
	return board.verbs()


## The picker's choices at its step, each {kind, id} - kind "node", "verb",
## or "link" (a link on the board, id from|verb|to, with the link itself):
## the gathered cards and the links made first; the verbs; then every
## gathered card but the first. Wrong links are as easy to draw as true ones.
func link_choices() -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	match link_step:
		1:
			for verb in link_verbs():
				choices.append({"kind": "verb", "id": verb})
		2:
			for node_id in _available_nodes():
				if node_id != link_from:
					choices.append({"kind": "node", "id": node_id})
		_:
			for node_id in _available_nodes():
				choices.append({"kind": "node", "id": node_id})
			if board != null and board.has_method("snapshot"):
				for relation in (board.snapshot() as Dictionary).get("relations", []):
					var link: Dictionary = relation
					var from_id := String(link.get("from", ""))
					var verb := String(link.get("relation", ""))
					var to_id := String(link.get("to", ""))
					choices.append({"kind": "link", "link": link, "id": CaseBoardState.link_key(from_id, verb, to_id),
						"locked": board.has_method("is_locked") and board.is_locked(from_id, verb, to_id)})
	return choices


## The link as picked so far, in words ("" at the first step).
func link_so_far() -> String:
	match link_step:
		1:
			return _node_label(link_from)
		2:
			return "%s  %s" % [_node_label(link_from), verb_words(link_verb)]
	return ""


func _reset_link() -> void:
	link_step = 0
	link_from = ""
	link_verb = ""


## ENTER on the picker's choice: a card or a verb moves it on, the second
## card draws the link (right or wrong, one sound for both), a link made
## comes back off.
func _accept_link() -> void:
	var choices := link_choices()
	if choices.is_empty():
		return
	var choice: Dictionary = choices[wrapi(option_index, 0, choices.size())]
	var id := String(choice.get("id", ""))
	if link_step == 0 and String(choice.get("kind", "")) == "link":
		var link: Dictionary = choice["link"]
		if bool(choice.get("locked", false)):
			UiMotion.cue(self, "res://assets/audio/board_tick.wav", -8.0)
			_refused_line = tr(LOCKED_LINE)
			return
		var from_id := String(link.get("from", ""))
		var verb := String(link.get("relation", ""))
		var to_id := String(link.get("to", ""))
		var was_true: bool = board.is_true_link(from_id, verb, to_id)
		if board.has_method("remove_relation") and board.remove_relation(from_id, verb, to_id):
			UiMotion.cue(self, "res://assets/audio/board_tick.wav", -8.0)
			link_logged.emit("remove", id, was_true)
			board_changed.emit()
		option_index = 0
		return
	if link_step == 0 and board.drafts_full():
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -8.0)
		_refused_line = tr(DRAFTS_FULL_LINE) % CaseBoardState.MAX_DRAFTS
		return
	if link_step == 0:
		link_from = id
		link_step = 1
		option_index = 0
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
		return
	if link_step == 1:
		link_verb = id
		link_step = 2
		option_index = 0
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
		return
	UiMotion.cue(self, "res://assets/audio/board_pin.wav", -6.0)
	var drawn: bool = board.add_relation(link_from, link_verb, id)
	if drawn:
		link_logged.emit("draw", CaseBoardState.link_key(link_from, link_verb, id),
			board.is_true_link(link_from, link_verb, id))
		for key in board.last_locked():
			link_logged.emit("lock", key, true)
	board_changed.emit()
	_reset_link()
	option_index = 0


func _node_label(node_id: String) -> String:
	if node_definitions.has(node_id):
		return String((node_definitions[node_id] as Dictionary).get("label", node_id))
	return node_id


## True when `point` (the same coordinates tab_at takes) lies on the hint
## row's ESC pair — the keycap and its word — while the board is open. The
## pair is found by its key, so a translation of "close" still answers. False
## for the row's other pairs, the tabs and the entries, and while hidden.
func close_at(point: Vector2) -> bool:
	if not visible:
		return false
	var rect := _close_pair_rect()
	return rect.has_area() and rect.has_point(point)


## The hint row's ESC pair as HintKeys draws it: KeyHintRow's own parse,
## line width and pair width, centred in the label the way _draw centres the
## line. The label's place, not a cached draw — the harness asks before a frame.
func _close_pair_rect() -> Rect2:
	var hint := get_node_or_null("HintLabel") as Label
	if hint == null or hint.text.is_empty():
		return Rect2()
	var keys_node := get_node_or_null("HintKeys") as Control
	var font: Font = keys_node.get_theme_default_font() if keys_node != null else get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return Rect2()
	var font_size := hint.get_theme_font_size("font_size")
	var box := Rect2(hint.position, hint.size)
	if keys_node != null and bool(keys_node.get("align_left")):
		box.size.x = KeyHintRow.line_width(font, hint.text, font_size)
	return _key_pair_rect(font, hint.text, box, font_size, "ESC")


## The pair whose keys include `key`, as draw_line_of_keys lays `text` out in
## `box`: its width, and the cap's height where the line centres the caps.
static func _key_pair_rect(font: Font, text: String, box: Rect2, font_size: int, key: String) -> Rect2:
	var pairs: Array = KeyHintRow.parse(text)
	var found := -1
	for index in pairs.size():
		var keys: Array = (pairs[index] as Array)[0]
		if keys.has(key):
			found = index
			break
	if found < 0:
		return Rect2()
	for pair in pairs:
		(pair as Array)[0] = InputGlyphs.keys((pair as Array)[0])
	var gap := KeyHintRow._gap(KeyHintRow.PAIR_GAP, font_size)
	var total := KeyHintRow.line_width(font, text, font_size)
	var x := floorf(box.position.x + (box.size.x - total) / 2.0)
	var cap_h := KeyHintRow.cap_height(font_size)
	var top := floorf(box.position.y + (box.size.y - cap_h) / 2.0)
	for index in pairs.size():
		var item: Array = pairs[index]
		var pair_width := KeyHintRow._pair_width(font, item, font_size)
		if index == found:
			return Rect2(x, top, pair_width, cap_h)
		x += pair_width + gap
	return Rect2()


## The tab under a viewport point - the `position` _unhandled_input is given -
## or -1. The canvas owns the strip's geometry (QA, 21/10).
func tab_at(point: Vector2) -> int:
	var canvas := get_node_or_null("BoardCanvas")
	if canvas == null or not canvas.has_method("tab_index_at"):
		return -1
	return int(canvas.tab_index_at(point))


## The entry under a viewport point in the focused tab's list, or -1. FILE's
## one entry is the prompt its pane draws (QA, 21/10).
func option_at(point: Vector2) -> int:
	var canvas := get_node_or_null("BoardCanvas")
	if canvas == null or not canvas.has_method("option_index_at"):
		return -1
	return int(canvas.option_index_at(point))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# A refusal shows until the next press the board takes. A key coming back
	# up or the mouse moving is not one - the ENTER's own release used to
	# clear it, and the readout kept stale words until the next refresh.
	if _is_press(event):
		_refused_line = ""
	var mouse := event as InputEventMouse
	if mouse != null:
		# The board is all that is under the pointer while it is up: every
		# mouse event is its own, and a left press goes to what it draws.
		var click := mouse as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_take_click(mouse.position)
		_mark_input_handled()
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
	if event.is_action_pressed("ui_right"):
		focus_index = wrapi(focus_index + 1, 0, focus_order.size())
		option_index = 0
		_reset_link()
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_left"):
		focus_index = wrapi(focus_index - 1, 0, focus_order.size())
		option_index = 0
		_reset_link()
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_down"):
		option_index += 1
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_up"):
		option_index -= 1
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_accept", false, true):
		# Exact: ALT+ENTER is the full-screen key, not a pin (R3-02).
		_accept_current()
		_mark_input_handled()
	elif event.is_action_pressed("ui_cancel") and link_step > 0:
		# T30: mid-link, ESC takes back the last pick rather than the board.
		link_step -= 1
		option_index = 0
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
		_refresh()
		_mark_input_handled()
	elif event.is_action_pressed("ui_cancel"):
		# Closed by ESC as by B (main.gd): with the closing cue (R3-10).
		UiMotion.closed(self)
		hide()
		_mark_input_handled()


## A left click the board takes: the hint row's ESC pair closes, as ESC does;
## a tab not focused goes to it as LEFT/RIGHT do; an entry not picked is
## picked; the picked entry is ENTER, through _accept_current (QA, 21/10).
func _take_click(point: Vector2) -> void:
	if close_at(point) and link_step > 0:
		# T30: mid-link, the ESC pair steps back as ESC does.
		link_step -= 1
		option_index = 0
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
		_refresh()
		return
	if close_at(point):
		UiMotion.closed(self)
		hide()
		return
	var tab := tab_at(point)
	if tab >= 0:
		if tab == focus_index:
			return
		focus_index = tab
		option_index = 0
		_reset_link()
		_refresh()
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
		return
	var option := option_at(point)
	if option < 0:
		return
	var focus: String = focus_order[focus_index]
	# FILE has one entry, and ENTER opens the report whatever option_index
	# says there (case_board._accept_current).
	if focus == "report":
		_accept_current()
		return
	var offered: Array = _relations_offered() if focus == "relations" else _offered_nodes(focus)
	if offered.is_empty():
		return
	if wrapi(option_index, 0, offered.size()) == option:
		_accept_current()
		return
	option_index = option
	_refresh()
	UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)


## One of the presses the handler above answers (ui_accept exact, as there).
func _is_press(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	for action in ["ui_right", "ui_left", "ui_up", "ui_down", "ui_cancel"]:
		if event.is_action_pressed(action):
			return true
	return event.is_action_pressed("ui_accept", false, true)


func _accept_current() -> void:
	if board == null:
		return
	var focus: String = focus_order[focus_index]
	if focus in slot_order:
		var offered := _offered_nodes(focus)
		if offered.is_empty():
			return
		var node_id := offered[wrapi(option_index, 0, offered.size())]
		# Accept toggles: a card already on this slot comes back off, so a wrong
		# placement is never permanent.
		if board.has_method("is_placed") and board.is_placed(focus, node_id):
			board.remove_node(focus, node_id)
			UiMotion.cue(self, "res://assets/audio/board_tick.wav", -8.0)
			board_changed.emit()
		elif _pin(focus, node_id):
			board_changed.emit()
	elif focus == "relations" and BoardCanvas.v2():
		_accept_link()
	elif focus == "relations":
		var offered := _available_relations()
		if offered.is_empty():
			return
		var relation: Dictionary = offered[wrapi(option_index, 0, offered.size())]
		UiMotion.cue(self, "res://assets/audio/board_pin.wav", -6.0)
		board.add_relation(
			String(relation.get("from", "")),
			String(relation.get("relation", "")),
			String(relation.get("to", ""))
		)
		board_changed.emit()
	else:
		report_requested.emit()
	_refresh()


## Pin a node to a slot, or say why not. The board's own rule decides
## (place_node); a refusal is a tick, a DIM line in the readout and no review
## mark - it used to be the pin's own sound over nothing (R3-01). A card the
## slot takes by type but its clue does not name pins and stands there
## uncounted: a tick too, not the pin's sound, and the readout names the
## question it does not answer (R4-02 - it played board_pin under a green
## PINNED while the slot read short).
func _pin(slot_id: String, node_id: String) -> bool:
	if not board.place_node(slot_id, node_id):
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -8.0)
		_refused_line = tr("%s does not take %s.") % [BoardCanvas.slot_name(slot_id), _node_label(node_id)]
		pin_refused.emit()
		return false
	var evidence_id := String(node_definitions.get(node_id, {}).get("evidence_id", ""))
	if not evidence_id.is_empty() and evidence != null:
		evidence.mark_reviewed(evidence_id)
	# T30, switch on: every pin sounds and reads alike; the gate answers at FILE.
	if counts_in(slot_id, node_id) or BoardCanvas.v2():
		UiMotion.cue(self, "res://assets/audio/board_pin.wav", -6.0)
	else:
		UiMotion.cue(self, "res://assets/audio/board_tick.wav", -8.0)
		_refused_line = tr(UNCOUNTED_LINE) % String(slot_prompts.get(slot_id, BoardCanvas.slot_name(slot_id)))
	return true


## Whether a pinned evidence card counts in `slot_id`: its clue names the
## slot (EvidenceRegistry.slots_for, the gate's own rule). A node with no
## evidence never counts.
func counts_in(slot_id: String, node_id: String) -> bool:
	var evidence_id := String(node_definitions.get(node_id, {}).get("evidence_id", ""))
	if evidence_id.is_empty() or evidence == null or not evidence.has_method("slots_for"):
		return false
	return (evidence.slots_for(evidence_id) as Array).has(slot_id)


func _refresh() -> void:
	_reword_hint()
	var canvas := get_node_or_null("BoardCanvas")
	if canvas != null:
		canvas.queue_redraw()
	var focus_label := get_node_or_null("FocusLabel") as Label
	var option_label := get_node_or_null("OptionLabel") as Label
	var evidence_text := get_node_or_null("EvidenceText") as Label
	var placed_label := get_node_or_null("PlacedLabel") as Label
	if focus_label == null or option_label == null or evidence_text == null or placed_label == null:
		return

	var focus: String = focus_order[focus_index]
	var prompt := String(slot_prompts.get(focus, ""))
	if prompt.is_empty():
		focus_label.text = tr("FOCUS: %s") % BoardCanvas.slot_name(focus)
	else:
		focus_label.text = "%s  %s" % [BoardCanvas.slot_name(focus), prompt]
	if focus in slot_order:
		var offered := _offered_nodes(focus)
		if offered.is_empty():
			option_label.text = tr("NOTHING GATHERED YET")
			evidence_text.text = ""
		else:
			var node_id := offered[wrapi(option_index, 0, offered.size())]
			var on_slot: bool = board != null and board.has_method("is_placed") and board.is_placed(focus, node_id)
			option_label.text = tr("NODE: %s   [%s]") % [
				String(node_definitions[node_id].get("label", node_id)),
				tr("ON BOARD - ENTER REMOVES") if on_slot else tr("ENTER PLACES"),
			]
			var evidence_id := String(node_definitions[node_id].get("evidence_id", ""))
			if evidence_id.is_empty() or not clue_definitions.has(evidence_id):
				evidence_text.text = ""
			else:
				evidence_text.text = String(clue_definitions[evidence_id].get("body", ""))
	elif focus == "relations" and BoardCanvas.v2():
		var choices := link_choices()
		if choices.is_empty():
			option_label.text = tr("NO CONNECTIONS AVAILABLE YET")
		else:
			option_label.text = link_so_far()
		evidence_text.text = _placed_relations_text()
	elif focus == "relations":
		var offered := _available_relations()
		if offered.is_empty():
			option_label.text = tr("NO CONNECTIONS AVAILABLE YET")
		else:
			var relation: Dictionary = offered[wrapi(option_index, 0, offered.size())]
			option_label.text = "%s  %s  %s" % [
				_node_label(String(relation.get("from", ""))),
				verb_words(String(relation.get("relation", ""))),
				_node_label(String(relation.get("to", ""))),
			]
		# The case as built, reviewable. Until this, a placed connection
		# existed only as a count - reviewing your own reasoning meant
		# remembering it.
		evidence_text.text = _placed_relations_text()
	else:
		option_label.text = tr("OPEN REPORT")
		evidence_text.text = ""
	# A refused pin: its reason, quietly, where the readout was.
	if _refused_line.is_empty():
		evidence_text.remove_theme_color_override("font_color")
	else:
		evidence_text.text = _refused_line
		evidence_text.add_theme_color_override("font_color", UiPalette.DIM)

	var placements: Dictionary = {}
	var relation_count := 0
	if board != null and board.has_method("snapshot"):
		var snap: Dictionary = board.snapshot()
		placements = snap.get("placements", {})
		relation_count = snap.get("relations", []).size()
	placed_label.text = tr("%s | RELATIONS: %d") % [_placement_summary(placements), relation_count]
	# The readout's box follows what the focused tab can show (at a larger
	# text size; at 100% every label keeps its authored rect).
	_place_labels()


func _placed_relations_text() -> String:
	if board == null or not board.has_method("snapshot"):
		return ""
	var placed: Array = (board.snapshot() as Dictionary).get("relations", [])
	if placed.is_empty():
		return tr("NO CONNECTIONS MADE YET")
	var lines: Array[String] = [tr("ON THE BOARD:")]
	# T30: the stamp heads the list it judges, and names no line of it.
	var canvas := get_node_or_null("BoardCanvas")
	if canvas != null and canvas.has_method("link_stamp_text"):
		var stamp := String(canvas.link_stamp_text())
		if not stamp.is_empty():
			lines[0] = "%s   [%s]" % [lines[0], stamp]
	for relation in placed:
		var line := "%s — %s — %s" % [
			_node_label(String((relation as Dictionary).get("from", ""))),
			verb_words(String((relation as Dictionary).get("relation", ""))),
			_node_label(String((relation as Dictionary).get("to", ""))),
		]
		# T30b: a link the check locked says so; it is shown, and it stays.
		if BoardCanvas.v2() and board.has_method("is_locked") and board.is_locked(
				String((relation as Dictionary).get("from", "")), String((relation as Dictionary).get("relation", "")),
				String((relation as Dictionary).get("to", ""))):
			line += "   [%s]" % tr(HOLDS)
		lines.append(line)
	return "\n".join(lines)


## Each slot carries its count against the chapter's authored minimum, so the
## only way to learn whether the case is complete is no longer to fire the
## irreversible submit and see what happens. The count is the gate's -
## collected, report-valid evidence, each piece once - not the pins' (R3-01).
func _placement_summary(placements: Dictionary) -> String:
	var parts: Array[String] = []
	for slot_id in slot_order:
		var names: Array[String] = []
		for node_id in placements.get(slot_id, []):
			var key := String(node_id)
			if node_definitions.has(key):
				names.append(String(node_definitions[key].get("label", key)))
			else:
				names.append(key)
		if BoardCanvas.v2():
			parts.append("%s %s: %s" % [BoardCanvas.slot_name(slot_id),
				tr(BoardCanvas.PINNED_COUNT) % names.size(), ", ".join(names) if not names.is_empty() else "-"])
			continue
		var minimum: int = int(slot_minimums.get(slot_id, 0))
		var counted := 0
		if board != null and board.has_method("valid_evidence_count"):
			counted = int(board.valid_evidence_count(slot_id, evidence))
		parts.append("%s %d/%d: %s" % [
			BoardCanvas.slot_name(slot_id),
			counted,
			minimum,
			", ".join(names) if not names.is_empty() else "-",
		])
	return "  ".join(parts)


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
