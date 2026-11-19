extends RefCounted

## After the web's first click the language screen says how the mouse chooses
## (review of lo45, note B: a mouse-only player clicked a language, saw
## nothing happen, and the line under the panel still told them to click the
## game once).
##
## The brief: once the picker has swallowed the web's first left press, the
## line under the panel reads WEB_CLICK_AGAIN in the language shown, and
## keeps to it as the player moves through the languages. Before that press,
## after a key came first, and on a phone, the line is what it was. The eight
## languages each translate the new line.

const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const AGAIN := "Click a language, then click it again to confirm."
const KEYS := "Keys do nothing? Click inside the game once."
const LANGS := ["vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const OFFERED := [
	{"code": "en", "name": "English"},
	{"code": "vi", "name": "Tiếng Việt"},
	{"code": "fr", "name": "Français"},
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var constants: Dictionary = (LanguagePicker as Script).get_script_constant_map()
	a.equals(String(constants.get("WEB_CLICK_AGAIN", "")), AGAIN, "The picker has the line's words, WEB_CLICK_AGAIN")
	if String(constants.get("WEB_CLICK_AGAIN", "")) != AGAIN:
		return
	_test_the_line_changes_with_the_first_click(a)
	_test_a_key_first_leaves_the_line(a)
	_test_a_phone_keeps_its_own_line(a)
	_test_no_label_no_error(a)
	_test_every_language_has_the_line(a)
	TranslationServer.set_locale("en")


func _test_the_line_changes_with_the_first_click(a) -> void:
	var picker = _picker(true, false, true)
	var note := picker.get_node_or_null("Root/WebNote") as Label
	a.is_true(note != null, "On the web the line is there")
	if note == null:
		_done(picker)
		return
	a.equals(note.text, KEYS, "Before any click it says to click the game once")
	var fr := _row_centre(picker, 2)
	picker._unhandled_input(_press(fr))
	a.equals(picker.current_code(), "en", "The first click still selects nothing")
	a.equals(note.text, AGAIN, "After the first click the line says how the mouse chooses")
	a.equals(String(picker._note_words()), AGAIN, "...and _note_words gives the same")
	picker._unhandled_input(_press(fr))
	a.equals(picker.current_code(), "fr", "The second click selects FRANÇAIS")
	var french := String(TranslationServer.translate(AGAIN))
	a.equals(note.text, french, "...and the line is the same line in French")
	a.is_true(french != AGAIN and not french.is_empty(), "French has its own words for it ('%s')" % french)
	a.is_true(note.text != String(TranslationServer.translate(KEYS)), "...not the click-the-game-once line")
	picker.move(-1)
	a.equals(picker.current_code(), "vi", "UP moves to Tiếng Việt")
	var viet := String(TranslationServer.translate(AGAIN))
	a.equals(note.text, viet, "...and the line follows, still the how-to-choose line")
	a.is_true(viet != AGAIN and viet != french, "Vietnamese has its own words for it ('%s')" % viet)
	# A key pressed later does not bring the click-the-game-once line back.
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	picker._unhandled_input(down)
	a.equals(picker.current_code(), "fr", "DOWN moves on to FRANÇAIS")
	a.equals(note.text, french, "...and the line is still the how-to-choose line, after a key too")
	a.equals(String(picker._note_words()), french, "..._note_words agrees")
	_done(picker)


func _test_a_key_first_leaves_the_line(a) -> void:
	var picker = _picker(true, false, true)
	var note := picker.get_node_or_null("Root/WebNote") as Label
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	picker._unhandled_input(down)
	picker._unhandled_input(_press(_row_centre(picker, 2)))
	a.equals(picker.current_code(), "fr", "After a key the first click selects at once")
	a.equals(String(picker._note_words()), String(TranslationServer.translate(KEYS)),
		"...and the line stays the click-the-game-once line")
	if note != null:
		a.equals(note.text, String(TranslationServer.translate(KEYS)), "...on the label too")
	_done(picker)


func _test_a_phone_keeps_its_own_line(a) -> void:
	var picker = _picker(true, true, true)
	var before := String(picker._note_words())
	a.is_true(before.contains("phones") or before.contains("computer"), "A phone has its own line ('%s')" % before)
	picker._unhandled_input(_press(_row_centre(picker, 2)))
	a.equals(String(picker._note_words()), before, "A phone's line is the same after the first tap")
	_done(picker)


# The harness's nodes have had no _ready: there is no label, and no error.
func _test_no_label_no_error(a) -> void:
	var picker = _picker(true, false, false)
	a.equals(String(picker._note_words()), KEYS, "With no label built, the words are still the first line")
	picker._unhandled_input(_press(_row_centre(picker, 1)))
	a.equals(String(picker._note_words()), AGAIN, "...and the how-to-choose line after the first click")
	a.equals(picker.current_code(), "en", "...which selected nothing")
	_done(picker)


func _test_every_language_has_the_line(a) -> void:
	var seen := {}
	for lang in LANGS:
		var text := FileAccess.get_file_as_string("res://localization/ui.%s.po" % lang)
		a.is_true(not text.is_empty(), "ui.%s.po opens" % lang)
		var lines := text.replace("\r", "").split("\n")
		var at := lines.find('msgid "%s"' % AGAIN)
		a.is_true(at >= 0, "ui.%s.po has the line's msgid" % lang)
		if at < 0:
			continue
		a.equals(lines.count('msgid "%s"' % AGAIN), 1, "ui.%s.po has it once" % lang)
		var msgstr := String(lines[at + 1]) if at + 1 < lines.size() else ""
		a.is_true(msgstr.begins_with('msgstr "') and msgstr.ends_with('"'), "ui.%s.po: a msgstr follows on one line" % lang)
		var words := msgstr.trim_prefix('msgstr "').trim_suffix('"')
		a.is_true(words.length() >= 6 and words != AGAIN, "ui.%s.po translates it ('%s')" % [lang, words])
		a.is_true(not seen.has(words), "ui.%s.po's words are its own" % lang)
		seen[words] = true
		a.is_true(at >= 1 and String(lines[at - 1]) == "#: scripts/ui/language_picker.gd", "ui.%s.po: the entry names its source file" % lang)
		# Directly after the click-the-game-once entry.
		var keys_at := lines.find('msgid "%s"' % KEYS)
		a.is_true(keys_at >= 0 and at > keys_at and at - keys_at <= 4,
			"ui.%s.po: it sits right after the click-the-game-once entry (lines %d and %d)" % [lang, keys_at + 1, at + 1])


# --- helpers ----------------------------------------------------------------

func _picker(web: bool, phone: bool, built: bool):
	TranslationServer.set_locale("en")
	var tree := Engine.get_main_loop() as SceneTree
	var picker = LanguagePicker.new()
	picker.on_web = web
	picker.on_phone = phone
	tree.root.add_child(picker)
	if built and picker.get_node_or_null("Root") == null:
		picker._ready()
	picker.configure(OFFERED, "en")
	return picker


func _done(picker) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.remove_child(picker)
	picker.free()
	TranslationServer.set_locale("en")


func _row_centre(picker, index: int) -> Vector2:
	return (picker._row_rect(picker.panel_rect(), index) as Rect2).get_center()


func _press(at: Vector2) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	return click
