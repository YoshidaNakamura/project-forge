extends RefCounted

## The first-launch LANGUAGE picker and the pause menu's LANGUAGE row
## (docs/i18n-plan.md). A launch with no language saved asks before the
## title - only when there is more than English to offer, and only the
## languages whose overlay exists; with English alone it saves "en" and
## asks nothing. The harness and the tools never see the question.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const FIXTURE_ROOT := "res://tests/fixtures/localization/content"
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var stamp := Time.get_ticks_usec()
	_test_picker_alone(a)
	_test_main_asks_first(a, "user://saves_test_lang_pick_%d" % stamp)
	_test_english_alone_is_saved(a, "user://saves_test_lang_en_%d" % stamp)
	_test_harness_never_asks(a, "user://saves_test_lang_off_%d" % stamp)
	_test_pause_row(a, "user://settings_lang_row_%d.json" % stamp)
	_test_withdrawn_language(a, "user://saves_test_lang_gone_%d" % stamp)
	TranslationServer.set_locale("en")


func _test_picker_alone(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var settings = SettingsService.new("user://settings_lang_alone_%d.json" % Time.get_ticks_usec())
	settings.localisation_root = FIXTURE_ROOT
	var picker = LanguagePicker.new()
	tree.root.add_child(picker)
	picker.configure(settings.available_languages(), "vi")
	a.equals(picker.languages.size(), 2, "The picker lists English and the one overlay there is")
	a.equals(picker.current_code(), "vi", "The system's language is chosen first")
	picker.move(1)
	a.equals(picker.current_code(), "en", "DOWN past the last wraps to the first")
	var got := [""]
	picker.chosen.connect(func(code: String) -> void: got[0] = code)
	var panel: Rect2 = picker.panel_rect()
	a.is_true(panel.position.x > 0.0 and panel.end.x < 640.0 and panel.position.y > 0.0 and panel.end.y < 360.0,
		"The panel sits inside the screen")
	a.is_true(absf(panel.get_center().x - 320.0) <= 1.0, "...centred")
	var row_vi: Rect2 = picker._row_rect(panel, 1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = row_vi.get_center()
	picker._unhandled_input(click)
	# The first click selects; it no longer confirms (QA, 21/10: the click a
	# web player gives the canvas to focus it chose a language at once).
	a.equals(got[0], "", "One click on a language selects it without choosing it")
	a.equals(picker.current_code(), "vi", "...and moves the choice there")
	picker._unhandled_input(click)
	a.equals(got[0], "vi", "A click on the selected language chooses it")
	picker.configure(settings.available_languages(), "fr")
	a.equals(picker.current_code(), "en", "A preselection not on offer leaves the first")
	tree.root.remove_child(picker)
	picker.free()
	TranslationServer.set_locale("en")


func _test_main_asks_first(a, save_root: String) -> void:
	var main = _boot(a, save_root, FIXTURE_ROOT)
	if main == null:
		return
	a.is_true(main.language_picker_open(), "With no language saved and two on offer, the picker opens")
	a.is_true(not main.title_screen.visible, "...in place of the title")
	a.is_true(main._is_modal_ui_open(), "...and holds the controls")
	var picker = main._language_picker
	var codes: Array = []
	for entry in picker.languages:
		codes.append(String(entry["code"]))
	a.equals(codes, ["en", "vi"], "It offers only the languages whose overlay exists")
	# Keys: DOWN to the other language, ENTER to choose it.
	var start: String = picker.current_code()
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	picker._unhandled_input(down)
	var expected := "vi" if start == "en" else "en"
	a.equals(picker.current_code(), expected, "DOWN moves to the next language")
	var enter := InputEventAction.new()
	enter.action = "ui_accept"
	enter.pressed = true
	picker._unhandled_input(enter)
	a.equals(main.settings.language(), expected, "ENTER chooses it")
	var stored = SettingsService.new(save_root + "_settings.json")
	stored.load_settings()
	a.equals(stored.language(), expected, "...and the choice is saved")
	a.is_true(not main.language_picker_open(), "The picker goes")
	a.is_true(main.title_screen.visible, "...and the title opens")
	_cleanup(main)


func _test_english_alone_is_saved(a, save_root: String) -> void:
	var main = _boot(a, save_root, "res://tests/fixtures/no_such_folder")
	if main == null:
		return
	a.is_true(not main.language_picker_open(), "With only English on offer nothing is asked")
	a.is_true(main.title_screen.visible, "...the title opens")
	var stored = SettingsService.new(save_root + "_settings.json")
	stored.load_settings()
	a.equals(stored.language(), "en", "...and English is saved as the choice")
	_cleanup(main)


func _test_harness_never_asks(a, save_root: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_strip_audio(main)
	main.configure_for_test(save_root)
	main.settings.localisation_root = FIXTURE_ROOT
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	a.is_true(not main.language_picker_open(), "A test configuration never shows the picker")
	a.is_true(main.title_screen.visible, "...the title opens as it always did")
	a.is_true(not FileAccess.file_exists(save_root + "_settings.json"),
		"...and nothing is written for it")
	_cleanup(main)


func _test_pause_row(a, path: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var settings = SettingsService.new(path)
	settings.localisation_root = FIXTURE_ROOT
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(settings)
	menu.open(true)
	var row := -1
	var display := -1
	var camera := -1
	for index in menu._rows.size():
		match String(menu._rows[index].get("kind", "")):
			"language":
				row = index
			"display":
				display = index
			"camera":
				camera = index
	a.is_true(row >= 0, "The pause menu offers a LANGUAGE row")
	a.is_true(row == display + 1 and camera == row + 1, "...between DISPLAY and CAMERA")
	a.is_true(menu._rows.size() * menu.ROW_HEIGHT <= 176, "Eight rows still fit the tray")
	var fired := [0]
	menu.language_changed.connect(func() -> void: fired[0] += 1)
	menu.selected = row
	menu._refresh()
	a.equals(String((menu._rows[row]["value"] as Label).text), "English", "The row names the language in itself")
	menu._adjust(1)
	a.equals(settings.language(), "vi", "RIGHT steps to the next language on offer")
	a.equals(TranslationServer.get_locale().get_slice("_", 0), "vi", "...applied at once")
	a.equals(fired[0], 1, "...and announced so Main can re-word the screen")
	menu._adjust(1)
	a.equals(settings.language(), "vi", "RIGHT at the last language stays there")
	a.equals(fired[0], 1, "...and announces nothing")
	var stored = SettingsService.new(path)
	stored.load_settings()
	a.equals(stored.language(), "vi", "The step is saved at once")
	menu._adjust(-1)
	a.equals(settings.language(), "en", "LEFT steps back to English")
	settings.clear()
	tree.root.remove_child(menu)
	menu.free()
	TranslationServer.set_locale("en")


## A language saved while it was offered, then withdrawn: the game reads
## English and asks nothing.
func _test_withdrawn_language(a, save_root: String) -> void:
	var stored = SettingsService.new(save_root + "_settings.json")
	stored.set_language("vi")
	stored.save_settings()
	var main = _boot(a, save_root, "res://tests/fixtures/no_such_folder")
	if main == null:
		return
	a.is_true(not main.language_picker_open(), "A saved language asks nothing")
	a.equals(main.settings.language(), "en", "A language no longer offered reads as English")
	a.equals(TranslationServer.get_locale().get_slice("_", 0), "en", "...in the TranslationServer too")
	_cleanup(main)


func _strip_audio(main) -> void:
	for player_name in AUDIO_PLAYERS:
		var player: Node = main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()


func _boot(a, save_root: String, overlay_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	_strip_audio(main)
	main.configure_for_test(save_root)
	# A launch as the player's: the picker on, the overlays from the fixture.
	main.language_picker = true
	main.settings.localisation_root = overlay_root
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if main.has_method("_set_paused"):
		main._set_paused(false)
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
	TranslationServer.set_locale("en")
