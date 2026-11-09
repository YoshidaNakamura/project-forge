extends RefCounted

## The web build's title says to click the game once, until the game has
## heard from the player (oss backlog item 2, "done in part": build 69 put the
## line on the language picker only, and a returning visitor - the language
## already chosen - opens on the title, where nothing said it).
##
## On itch the "Run game" click lands on the page; until a click lands inside
## the frame the keys go nowhere (teardown 85, fault 3). The brief: on the web
## the title carries the picker's line, in the picker's words (no new string),
## on one line clear of the menu, the key row, the footer and the credits
## corner; the first press of any kind - key, mouse button, pad button - takes
## it away for good, and the press still reaches the game; off the web the
## line is not there.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const TitleMenu := preload("res://scripts/ui/title_menu.gd")
const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_the_line_is_there_on_the_web_in_every_language(a, tree)
	_test_a_press_takes_the_line_away_and_still_reaches_the_game(a, tree)
	_test_moving_or_letting_go_is_not_a_press(a, tree)
	_test_off_the_web_there_is_no_line(a, tree)
	_test_the_line_is_made_once_and_placed_as_specified(a, tree)
	_test_a_press_before_the_title_is_worded_still_counts(a, tree)
	_test_a_press_outlives_the_title_being_built_again(a, tree)
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)


## Batch 2: on a first visit the picker's Enter reaches the title, then the
## chosen language reloads the scene (main.gd _on_language_chosen ->
## reload_current_scene) and a NEW title is built - which forgot the press and
## showed the line again until the next one. The press belongs to the game's
## run, not to one title node.
func _test_a_press_outlives_the_title_being_built_again(a, tree: SceneTree) -> void:
	var first = _title(a, tree, true)
	if first == null:
		return
	a.is_true(first.has_method("reset_web_note"), "The title can forget the first press (reset_web_note)")
	first.configure("", {})
	first._input(_key(true))
	_free(tree, first)
	# What reload_current_scene does to the title: the old node goes, a new
	# one is instantiated from the same scene.
	var second = _title(a, tree, true, false)
	if second == null:
		return
	second.configure("", {})
	var note := second.get_node_or_null("Root/WebNote") as Label
	a.is_true(note == null or not note.visible,
		"A press heard before the scene reloads keeps the line away on the rebuilt title")
	_free(tree, second)
	var third = _title(a, tree, true)
	if third == null:
		return
	third.configure("", {})
	note = third.get_node_or_null("Root/WebNote") as Label
	a.is_true(note != null and note.visible, "After reset_web_note a new visitor sees the line again")
	_free(tree, third)
	_reset(_title_script())


func _title_script() -> Script:
	return load("res://scripts/ui/title_screen.gd")


func _reset(script: Script) -> void:
	if script != null and "reset_web_note" in _method_names(script):
		script.call("reset_web_note")


func _method_names(script: Script) -> Array:
	var names: Array = []
	for method in script.get_script_method_list():
		names.append(String(method.get("name", "")))
	return names


## Review round 1: the spec's exact place and look, one label however often
## the title is readied or worded, and nothing showing off the web even
## before the first configure().
func _test_the_line_is_made_once_and_placed_as_specified(a, tree: SceneTree) -> void:
	var desktop = _title(a, tree, false)
	if desktop != null:
		var early := desktop.get_node_or_null("Root/WebNote") as Label
		a.is_true(early == null or not early.visible, "Off the web there is no visible click line even before the title is worded")
		_free(tree, desktop)
	var title = _title(a, tree, true)
	if title == null:
		return
	for _i in 3:
		title.configure("", {})
	title._ready()
	title.configure("", {})
	var count := 0
	for child in title.get_node("Root").get_children():
		if child.name.begins_with("WebNote"):
			count += 1
	a.equals(count, 1, "However often the title is readied or worded, there is one click line")
	var note := title.get_node_or_null("Root/WebNote") as Label
	if note != null:
		a.equals(note.position, Vector2(36, 310), "The line sits where the brief puts it")
		a.equals(note.size, Vector2(484, 16), "...at the brief's size")
		a.equals(note.get_theme_font_size("font_size"), 12, "...at 12 px")
		a.equals(note.get_theme_color("font_color"), UiPalette.DIM, "...in the dim ink")
		a.equals(note.horizontal_alignment, HORIZONTAL_ALIGNMENT_LEFT, "...left-aligned")
	_free(tree, title)


func _test_a_press_before_the_title_is_worded_still_counts(a, tree: SceneTree) -> void:
	var title = _title(a, tree, true)
	if title == null or not title.has_method("_input"):
		if title != null:
			_free(tree, title)
		return
	# The picker's first press reaches the title before the title is worded.
	title._input(_key(true))
	title.configure("", {})
	var note := title.get_node_or_null("Root/WebNote") as Label
	a.is_true(note == null or not note.visible, "A press heard before the title was worded keeps the line away")
	_free(tree, title)


func _test_the_line_is_there_on_the_web_in_every_language(a, tree: SceneTree) -> void:
	var title = _title(a, tree, true)
	if title == null:
		return
	var offered: Array = SettingsService.new("user://title_web_note_%d.json" % Time.get_ticks_usec()).available_codes()
	a.is_true(offered.size() >= 2, "More than one language is offered (%d)" % offered.size())
	for code in offered:
		TranslationServer.set_locale(String(code))
		title.configure("", {})
		var note := title.get_node_or_null("Root/WebNote") as Label
		a.is_true(note != null and note.visible, "[%s] On the web the title carries the click line" % code)
		if note == null:
			continue
		a.equals(note.text, TranslationServer.translate(LanguagePicker.WEB_NOTE),
			"[%s] ...in the picker's own words" % code)
		a.equals(note.autowrap_mode, TextServer.AUTOWRAP_OFF, "[%s] ...on one line" % code)
		a.equals(note.mouse_filter, Control.MOUSE_FILTER_IGNORE, "[%s] ...and it lets the mouse through" % code)
		var font: Font = note.get_theme_font("font")
		var size: int = note.get_theme_font_size("font_size")
		var width: float = font.get_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var rect: Rect2 = note.get_rect()
		a.is_true(width <= rect.size.x + 0.5,
			"[%s] The line fits its %.0f px (%.0f px of words)" % [code, rect.size.x, width])
		a.is_true(rect.size.y >= float(size), "[%s] The line is tall enough for its words" % code)
		a.is_true(Rect2(0, 0, 640, 360).encloses(rect), "[%s] The line is on the screen (%s)" % [code, rect])
		var footer := title.get_node_or_null("Root/FooterLabel") as Control
		var keep_clear := {
			"the menu": Rect2(TitleMenu.MENU_LEFT, TitleMenu.MENU_TOP, TitleMenu.CARD_W, TitleMenu.MENU_ROOM),
			"the key row": Rect2(0, TitleMenu.HINT_Y - 12.0, 640, 16),
			"the credits corner": TitleMenu.CREDITS_HINT,
		}
		if footer != null:
			keep_clear["the footer"] = footer.get_rect()
		for what in keep_clear:
			a.is_true(not rect.intersects(keep_clear[what]),
				"[%s] The line keeps clear of %s (%s vs %s)" % [code, what, rect, keep_clear[what]])
	_free(tree, title)


func _test_a_press_takes_the_line_away_and_still_reaches_the_game(a, tree: SceneTree) -> void:
	var presses := {
		"a key": _key(true),
		"a mouse button": _mouse_button(true),
		"a pad button": _pad_button(true),
	}
	for what in presses:
		var title = _title(a, tree, true)
		if title == null:
			return
		title.configure("", {})
		a.is_true(title.has_method("_input"), "The title hears presses (%s)" % what)
		if not title.has_method("_input"):
			_free(tree, title)
			return
		# The runner's tree has no frame yet: the root window is the viewport
		# the title's presses arrive through.
		var viewport: Viewport = tree.root
		var handled_before := viewport.is_input_handled()
		title._input(presses[what])
		var note := title.get_node_or_null("Root/WebNote") as Label
		a.is_true(note == null or not note.visible, "After %s, the click line is gone" % what)
		a.equals(viewport.is_input_handled(), handled_before, "...and %s still reaches the game" % what)
		# A language change re-words the title; the line stays gone.
		TranslationServer.set_locale("vi")
		title.configure("", {})
		note = title.get_node_or_null("Root/WebNote") as Label
		a.is_true(note == null or not note.visible, "...and it does not come back when the title is re-worded (%s)" % what)
		TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
		_free(tree, title)


func _test_moving_or_letting_go_is_not_a_press(a, tree: SceneTree) -> void:
	var title = _title(a, tree, true)
	if title == null:
		return
	title.configure("", {})
	if not title.has_method("_input"):
		_free(tree, title)
		return
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(300, 200)
	for event in [motion, _key(false), _mouse_button(false), _pad_button(false)]:
		title._input(event)
	var note := title.get_node_or_null("Root/WebNote") as Label
	a.is_true(note != null and note.visible, "Moving the mouse or letting a key go leaves the click line up")
	_free(tree, title)


func _test_off_the_web_there_is_no_line(a, tree: SceneTree) -> void:
	var title = _title(a, tree, false)
	if title == null:
		return
	title.configure("", {})
	var note := title.get_node_or_null("Root/WebNote") as Label
	a.is_true(note == null or not note.visible, "Off the web the title has no click line")
	if title.has_method("_input"):
		title._input(_key(true))
	note = title.get_node_or_null("Root/WebNote") as Label
	a.is_true(note == null or not note.visible, "...nor after a press")
	_free(tree, title)


## A title as a new visitor meets it (fresh: the run's first press forgotten,
## so cases do not share it), or as the reloaded scene rebuilds it.
func _title(a, tree: SceneTree, web: bool, fresh: bool = true):
	var packed: PackedScene = load(TITLE_SCENE)
	if packed == null:
		a.is_true(false, "%s should load" % TITLE_SCENE)
		return null
	if fresh:
		_reset(_title_script())
	var title = packed.instantiate()
	a.is_true("on_web" in title, "The title knows whether it runs on the web")
	if not "on_web" in title:
		title.free()
		return null
	title.on_web = web
	tree.root.add_child(title)
	# The runner's tree has not started its frames: a node added now has not
	# had its _ready yet, so it is called here, as the tree would.
	if not title.is_node_ready():
		title._ready()
	return title


func _free(tree: SceneTree, title) -> void:
	if title.get_parent() == tree.root:
		tree.root.remove_child(title)
	title.free()


func _key(pressed: bool) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	key.pressed = pressed
	return key


func _mouse_button(pressed: bool) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(320, 180)
	click.pressed = pressed
	return click


func _pad_button(pressed: bool) -> InputEventJoypadButton:
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = pressed
	return button
