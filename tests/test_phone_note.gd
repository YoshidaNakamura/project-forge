extends RefCounted

## On a phone or tablet the web build says it is not for phones (Craft
## Anything study 10/11: at 390 px the game is 390x219 and its words a few
## pixels tall; nothing in scripts/ handles touch). The page already says so
## to a visitor who reads it; the game told the same visitor "Keys do
## nothing? Click inside the game once." - advice that is wrong on a phone.
## The brief (HP 10/11): on a touch device or a narrow screen, the click line
## gives way to the itch page's own words, in every offered language - the
## first screen (language picker) carries both of the page's sentences, the
## title (a returning visit) the first; a press does not take it away; off a
## phone nothing changes.

const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"
const PAGE_FIRST := "Play on a computer - phones and tablets aren't supported."
const PAGE_SECOND := "On a phone? Send yourself the link to open on your computer."


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	a.equals(String(_constants().get("PHONE_NOTE", "")), PAGE_FIRST,
		"PHONE_NOTE is the itch page's first sentence, word for word")
	a.equals(String(_constants().get("PHONE_LINK", "")), PAGE_SECOND,
		"PHONE_LINK is the itch page's second sentence, word for word")
	_test_every_language_has_both_sentences(a)
	_test_picker_on_a_phone(a, tree)
	_test_title_on_a_phone(a, tree)
	_test_off_a_phone_nothing_changes(a, tree)
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)


func _test_every_language_has_both_sentences(a) -> void:
	for code in _codes():
		if code == "en":
			continue
		TranslationServer.set_locale(code)
		for sentence in [PAGE_FIRST, PAGE_SECOND]:
			var said := TranslationServer.translate(sentence)
			a.is_true(said != sentence and not said.is_empty(), "[%s] '%s' is translated" % [code, sentence.left(24)])
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)


func _test_picker_on_a_phone(a, tree: SceneTree) -> void:
	var picker = LanguagePicker.new()
	a.is_true("on_phone" in picker, "The picker knows whether it runs on a phone")
	if not "on_phone" in picker:
		picker.free()
		return
	a.equals(picker.on_phone, false, "Off the web (this run) the picker is not on a phone")
	picker.on_web = true
	picker.on_phone = true
	tree.root.add_child(picker)
	if picker.get_node_or_null("Root") == null:
		picker._ready()
	picker.configure(SettingsService.LANGUAGES, "en")
	var font: Font = null
	for code in _codes():
		TranslationServer.set_locale(code)
		picker._preview()
		var note := picker.get_node_or_null("Root/WebNote") as Label
		a.is_true(note != null and note.visible, "[%s] On a phone the first screen carries a line" % code)
		if note == null:
			continue
		var expected := "%s %s" % [TranslationServer.translate(PAGE_FIRST), TranslationServer.translate(PAGE_SECOND)]
		a.equals(note.text, expected, "[%s] ...the page's two sentences, not the click advice" % code)
		a.is_true(not note.text.contains(TranslationServer.translate(LanguagePicker.WEB_NOTE)),
			"[%s] ...and no 'Keys do nothing?'" % code)
		font = note.get_theme_font("font")
		var size: int = note.get_theme_font_size("font_size")
		var lines := _lines(font, note.text, note.size.x, size)
		a.is_true(lines <= 2, "[%s] ...on at most two lines of its %.0f px (%d)" % [code, note.size.x, lines])
		a.is_true(note.position.y >= picker.panel_rect().end.y and note.position.y + note.size.y <= 360.0,
			"[%s] ...under the panel and on the screen" % code)
	var held := picker.get_node_or_null("Root/WebNote") as Label
	if picker.has_method("_input"):
		picker._input(_key())
	a.is_true(held != null and held.visible, "A press does not take the phone line away")
	tree.root.remove_child(picker)
	picker.free()


func _test_title_on_a_phone(a, tree: SceneTree) -> void:
	var title = _title(a, tree, true, true)
	if title == null:
		return
	for code in _codes():
		TranslationServer.set_locale(code)
		title.configure("", {})
		var note := title.get_node_or_null("Root/WebNote") as Label
		a.is_true(note != null and note.visible, "[%s] On a phone the title carries a line" % code)
		if note == null:
			continue
		a.equals(note.text, TranslationServer.translate(PAGE_FIRST), "[%s] ...the page's first sentence" % code)
		var font: Font = note.get_theme_font("font")
		var size: int = note.get_theme_font_size("font_size")
		var width: float = font.get_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		a.is_true(width <= note.size.x + 0.5, "[%s] ...on one line of its %.0f px (%.0f px of words)" % [code, note.size.x, width])
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
	title.configure("", {})
	title._input(_key())
	var after := title.get_node_or_null("Root/WebNote") as Label
	a.is_true(after != null and after.visible, "A press does not take the title's phone line away")
	_free(tree, title)
	_reset_title()


func _test_off_a_phone_nothing_changes(a, tree: SceneTree) -> void:
	var title = _title(a, tree, true, false)
	if title == null:
		return
	title.configure("", {})
	var note := title.get_node_or_null("Root/WebNote") as Label
	a.is_true(note != null and note.visible and note.text == TranslationServer.translate(LanguagePicker.WEB_NOTE),
		"On the web but not a phone, the title still says to click once")
	_free(tree, title)
	var desktop = _title(a, tree, false, true)
	if desktop != null:
		desktop.configure("", {})
		var none := desktop.get_node_or_null("Root/WebNote") as Label
		a.is_true(none == null or not none.visible, "Off the web there is no line, phone or not")
		_free(tree, desktop)
	_reset_title()


func _codes() -> Array:
	return SettingsService.new("user://phone_note_probe_%d.json" % Time.get_ticks_usec()).available_codes()


## How many lines a centred, word-wrapped label of this width needs.
func _lines(font: Font, text: String, width: float, size: int) -> int:
	var tall: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, size).y
	return int(round(tall / font.get_height(size)))


func _title(a, tree: SceneTree, web: bool, phone: bool):
	_reset_title()
	var packed: PackedScene = load(TITLE_SCENE)
	var title = packed.instantiate()
	a.is_true("on_phone" in title, "The title knows whether it runs on a phone")
	if not "on_phone" in title:
		title.free()
		return null
	title.on_web = web
	title.on_phone = phone
	tree.root.add_child(title)
	if not title.is_node_ready():
		title._ready()
	return title


func _reset_title() -> void:
	var script: Script = load("res://scripts/ui/title_screen.gd")
	for method in script.get_script_method_list():
		if String(method.get("name", "")) == "reset_web_note":
			script.call("reset_web_note")


func _free(tree: SceneTree, node) -> void:
	if node.get_parent() == tree.root:
		tree.root.remove_child(node)
	node.free()


func _key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	return key


func _constants() -> Dictionary:
	var script: Script = load("res://scripts/ui/language_picker.gd")
	return script.get_script_constant_map()
