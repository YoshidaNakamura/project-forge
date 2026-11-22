extends RefCounted

## Batch 55 (written by Game Lab from the brief, before the change).
##
## Seen on the Epic exe at TEXT SIZE 150%, in Vietnamese, 22/11/2026:
##   1. under the RED lockdown the status plate (top left) ran under the duty
##      plate (top right): the state line's last words sat at the edge of a
##      plate drawn over them;
##   2. the duty plate, four rows tall, covered the head of the person the
##      player was standing at (Holm, at the top of shift three's room).
##
## The contract:
##   A. in every language, chapter, alarm state, text size and duty stage the
##      two plates keep 4 px between them, both stay on the 640x360 screen,
##      and the state line's words are all inside the status plate;
##   B. at 100% in English nothing moves (test_pause_and_settings pins the
##      plates' rects; here the duty plate's corner is checked again);
##   C. a plate that covers the focused target steps back: the HUD is told
##      the bracket's screen rect (set_focus_rect) and the canvas answers
##      with the plate's alpha (0.25-0.5 while covered, 1.0 otherwise);
##   D. Main tells the HUD: a bracket up gives a focus rect, no bracket gives
##      none.

const LANGS := ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const SCALES := [1.0, 1.25, 1.5]
const GAP := 4.0
const SCREEN := Rect2(0, 0, 640, 360)
const MainScript := preload("res://scripts/app/main.gd")


func run(a) -> void:
	_test_plates_apart(a)
	_test_plate_steps_back(a)
	_test_main_tells_the_hud(a)
	TranslationServer.set_locale("en")


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _new_hud():
	var tree := Engine.get_main_loop() as SceneTree
	var hud = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	tree.root.add_child(hud)
	return hud


func _free(node) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if node.get_parent() == tree.root:
		tree.root.remove_child(node)
	node.free()


## The chapter's duties and alarm lines in one language, as the player reads
## them: the English content with that language's words put in.
func _in_language(chapter: Dictionary, file: String, code: String) -> Array:
	var duties: Array = (chapter.get("duties", []) as Array).duplicate(true)
	var thresholds: Array = (chapter.get("thresholds", []) as Array).duplicate(true)
	if code != "en":
		var words := _load_json("res://localization/content/%s/%s" % [code, file])
		for duty in duties:
			var key := "duties.%s.label" % String((duty as Dictionary).get("id", ""))
			if words.has(key):
				duty["label"] = String(words[key])
		for threshold in thresholds:
			var key := "thresholds.%s.hud_text" % String((threshold as Dictionary).get("id", ""))
			if words.has(key):
				threshold["hud_text"] = String(words[key])
	return [duties, thresholds]


func _apart(status: Rect2, duty: Rect2) -> bool:
	if not duty.has_area() or not status.has_area():
		return true
	return status.end.x + GAP <= duty.position.x or duty.end.x + GAP <= status.position.x \
		or status.end.y + GAP <= duty.position.y or duty.end.y + GAP <= status.position.y


func _widest_word(font: Font, text: String, size: int) -> float:
	var widest := 0.0
	for word in text.split(" ", false):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return widest


func _test_plates_apart(a) -> void:
	var hud = _new_hud()
	var canvas = hud.get_node("HudCanvas")
	var font: Font = canvas.get_theme_default_font()
	a.is_true(canvas.has_method("state_line_rect"), "HudCanvas.state_line_rect() says where the state line's words are")
	if not canvas.has_method("state_line_rect"):
		_free(hud)
		return
	var listed := _load_json("res://content/chapters.json")
	var checked := 0
	var collided: Array = []
	var off_screen: Array = []
	var spilled: Array = []
	var wrapped := 0
	for code in LANGS:
		TranslationServer.set_locale(code)
		for path in listed.get("chapters", []):
			var chapter := _load_json(String(path))
			var id := String(chapter.get("id", ""))
			var pair := _in_language(chapter, String(path).get_file(), code)
			var duties: Array = pair[0]
			var thresholds: Array = pair[1]
			var all_flags: Dictionary = {}
			for duty in duties:
				all_flags[String((duty as Dictionary).get("complete_flag", ""))] = true
			var states: Array = [""]
			for threshold in thresholds:
				states.append(String((threshold as Dictionary).get("id", "")))
			for scale in SCALES:
				hud.configure(int(chapter.get("action_budget", 6)), thresholds)
				hud.set_text_scale(scale)
				for state in states:
					if not String(state).is_empty():
						hud.show_threshold(String(state))
					# No duty done; all done and filing not yet open; filing open.
					for stage in [[{}, false], [all_flags, false], [all_flags, true]]:
						hud.show_duties(duties, stage[0], stage[1])
						var status: Rect2 = canvas.status_plate_rect()
						var duty: Rect2 = canvas.duty_plate_rect()
						var line: Rect2 = canvas.state_line_rect()
						var text: String = hud.state_label.text
						var size: int = hud.state_label.get_theme_font_size("font_size")
						var tag := "%s %s %d%% '%s' (%d duty rows)" % [code, id, roundi(scale * 100.0), text,
							hud.duty_label.text.split("\n").size()]
						checked += 1
						if not _apart(status, duty):
							collided.append("%s: status %s, duties %s" % [tag, str(status), str(duty)])
						if not (SCREEN.encloses(status) and SCREEN.encloses(duty)):
							off_screen.append("%s: status %s, duties %s" % [tag, str(status), str(duty)])
						# The words: inside the plate, every word on a line that holds
						# it, and as many lines as the words need at that width.
						var need := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, line.size.x, size)
						if not status.encloses(line) or line.size.x + 0.5 < _widest_word(font, text, size) \
								or line.size.y + 1.0 < need.y:
							spilled.append("%s: plate %s, line %s, needs %s" % [tag, str(status), str(line), str(need)])
						if line.size.y > float(size) * 1.5:
							wrapped += 1
						if code == "en" and is_equal_approx(scale, 1.0):
							a.equals(Vector2(duty.end.x, duty.position.y), Vector2(634, 6),
								"%s: in English at 100%% the duty plate hangs where it did" % tag)
							a.equals(status.position, Vector2(6, 6), "%s: and the status plate starts where it did" % tag)
							a.equals(status.size.y, 34.0, "%s: one line tall, as it was" % tag)
	a.is_true(checked >= LANGS.size() * 3 * SCALES.size() * 3 * 3, "Every language, chapter, size, state and duty stage was laid out (%d)" % checked)
	a.equals(collided.size(), 0, "The status plate and the duty plate keep %d px apart; %d layouts collide, e.g. %s" % [
		int(GAP), collided.size(), str(collided.slice(0, 2))])
	a.equals(off_screen.size(), 0, "Both plates stay on the screen; %d do not, e.g. %s" % [off_screen.size(), str(off_screen.slice(0, 2))])
	a.equals(spilled.size(), 0, "The state line's words are all inside the status plate; %d are not, e.g. %s" % [
		spilled.size(), str(spilled.slice(0, 2))])
	# The case that was seen: Vietnamese, shift three, RED, 150%, filing open.
	TranslationServer.set_locale("vi")
	var three := _load_json("res://content/chapter_3.json")
	var vi := _in_language(three, "chapter_3.json", "vi")
	var flags: Dictionary = {}
	for duty in vi[0]:
		flags[String((duty as Dictionary).get("complete_flag", ""))] = true
	hud.configure(int(three.get("action_budget", 7)), vi[1])
	hud.set_text_scale(1.5)
	hud.show_threshold("lockdown_state")
	hud.show_duties(vi[0], flags, true)
	a.is_true(_apart(canvas.status_plate_rect(), canvas.duty_plate_rect()),
		"Vietnamese, shift three, RED, 150%%, filing open: status %s and duties %s do not touch" % [
			str(canvas.status_plate_rect()), str(canvas.duty_plate_rect())])
	# The toast and the evidence card still arrive under the plates.
	a.is_true(hud.evidence_card_top() >= canvas.duty_plate_rect().end.y + 6.0, "The evidence card arrives under the duty plate")
	var rects: Array = hud.occupied_rects()
	a.is_true(rects.size() >= 2, "The HUD still reports both plates as covered screen")
	TranslationServer.set_locale("en")
	hud.set_text_scale(1.0)
	_free(hud)


func _test_plate_steps_back(a) -> void:
	TranslationServer.set_locale("en")
	var hud = _new_hud()
	var canvas = hud.get_node("HudCanvas")
	var have: bool = hud.has_method("set_focus_rect") and hud.has_method("focus_rect") \
		and canvas.has_method("duty_plate_alpha") and canvas.has_method("status_plate_alpha")
	a.is_true(have, "hud.set_focus_rect / focus_rect and HudCanvas.duty_plate_alpha / status_plate_alpha exist")
	if not have:
		_free(hud)
		return
	var chapter := _load_json("res://content/chapter_3.json")
	hud.configure(int(chapter.get("action_budget", 7)), chapter.get("thresholds", []))
	hud.set_text_scale(1.5)
	hud.show_duties(chapter.get("duties", []), {})
	var duty: Rect2 = canvas.duty_plate_rect()
	var status: Rect2 = canvas.status_plate_rect()
	a.equals(hud.focus_rect(), Rect2(), "No focus rect until one is given")
	a.equals(canvas.duty_plate_alpha(), 1.0, "With no focus the duty plate is solid")
	a.equals(canvas.status_plate_alpha(), 1.0, "...and the status plate")
	# A bracket half under the duty plate's bottom edge.
	hud.set_focus_rect(Rect2(duty.position.x + 20.0, duty.end.y - 10.0, 30.0, 40.0))
	var faded: float = canvas.duty_plate_alpha()
	a.is_true(faded >= 0.25 and faded <= 0.5, "A duty plate over the focused target steps back to 0.25-0.5 (got %.2f)" % faded)
	a.equals(canvas.status_plate_alpha(), 1.0, "...while the status plate, clear of it, stays solid")
	# The bracket under the status plate instead.
	hud.set_focus_rect(Rect2(status.position.x + 4.0, status.position.y + 4.0, 20.0, 20.0))
	a.equals(canvas.duty_plate_alpha(), 1.0, "The duty plate is solid again when the target is elsewhere")
	var faded_status: float = canvas.status_plate_alpha()
	a.is_true(faded_status >= 0.25 and faded_status <= 0.5, "A status plate over the focused target steps back too (got %.2f)" % faded_status)
	# Clear of both.
	hud.set_focus_rect(Rect2(300, 200, 30, 30))
	a.equals(canvas.duty_plate_alpha(), 1.0, "A target in the open leaves the duty plate solid")
	a.equals(canvas.status_plate_alpha(), 1.0, "...and the status plate")
	# Touching edges is not covering.
	hud.set_focus_rect(Rect2(duty.position.x, duty.end.y, 30.0, 30.0))
	a.equals(canvas.duty_plate_alpha(), 1.0, "A target that only touches the plate's edge is not covered")
	hud.set_focus_rect(Rect2())
	a.equals(hud.focus_rect(), Rect2(), "An empty rect clears the focus")
	a.equals(canvas.duty_plate_alpha(), 1.0, "...and the plate is solid")
	# The plates' rects are not moved by the focus: the pointer and the cards still keep clear of them.
	hud.set_focus_rect(Rect2(duty.position.x + 20.0, duty.end.y - 10.0, 30.0, 40.0))
	a.equals(canvas.duty_plate_rect(), duty, "A faded plate is the same rect")
	hud.set_focus_rect(Rect2())
	hud.set_text_scale(1.0)
	_free(hud)


func _test_main_tells_the_hud(a) -> void:
	TranslationServer.set_locale("en")
	var tree := Engine.get_main_loop() as SceneTree
	var save_root := "user://saves_test_hud_focus_%d" % Time.get_ticks_usec()
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	if main.title_screen != null and main.title_screen.visible:
		main._dismiss_title()
	# The briefing and the rule page away, so the room is the player's.
	for _i in 8:
		if main.dialogue != null and main.dialogue.visible:
			var accept := InputEventAction.new()
			accept.action = "ui_accept"
			accept.pressed = true
			main.dialogue._unhandled_input(accept)
	var hud = main.hud
	var have: bool = hud != null and hud.has_method("focus_rect")
	a.is_true(have, "Main's HUD has focus_rect()")
	if have:
		a.equals(hud.focus_rect(), Rect2(), "Nothing focused: the HUD holds no focus rect")
		main._focused_target = "seal_c17"
		main._refresh_target_prompt()
		a.is_true(main._target_marker != null and main._target_marker.visible, "The bracket stands on the seal")
		var rect: Rect2 = hud.focus_rect()
		a.is_true(rect.has_area(), "A bracket up: the HUD is told its screen rect (got %s)" % str(rect))
		a.is_true(rect.size.x <= 320.0 and rect.size.y <= 320.0, "...a bracket's worth of screen, not the whole of it (%s)" % str(rect))
		main._focused_target = ""
		main._refresh_target_prompt()
		a.equals(hud.focus_rect(), Rect2(), "The bracket gone, the focus rect goes with it")
		# The commit question up, the bracket stands down: no focus then either.
		main._focused_target = "seal_c17"
		main._refresh_target_prompt()
		main._on_interaction_requested("seal_c17")
		a.equals(hud.focus_rect(), Rect2(), "Under the commit question the bracket is down and so is the focus rect")
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
