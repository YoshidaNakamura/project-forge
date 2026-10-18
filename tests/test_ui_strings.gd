extends RefCounted

## The interface's words go through tr() (docs/i18n-plan.md): English is the
## key and reads as itself, a ui.<lang>.po is loaded from project.godot, and
## a translation reaches the screen while the logic underneath keeps reading
## English (a slot's name translates, its id does not).

const FIXTURE_PO := "res://tests/fixtures/localization/ui.vi.po"


func run(a) -> void:
	_test_catalogues_are_listed(a)
	_test_english_reads_as_itself(a)
	_test_a_translation_reaches_the_screen(a)
	_test_pad_words_in_other_scripts(a)
	TranslationServer.set_locale("en")


func _test_catalogues_are_listed(a) -> void:
	var listed: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	a.is_true(listed.has("res://localization/ui.vi.po"), "project.godot loads localization/ui.vi.po")
	for path in listed:
		var catalogue := load(String(path)) as Translation
		a.is_true(catalogue != null, "%s loads as a translation" % path)
		if catalogue != null:
			a.equals(catalogue.locale, String(path).get_file().trim_prefix("ui.").trim_suffix(".po"),
				"%s names its own locale" % path)
	a.is_true(FileAccess.file_exists("res://localization/ui.pot"), "The template ships beside the catalogues")


func _test_english_reads_as_itself(a) -> void:
	TranslationServer.set_locale("en")
	var probe := Node.new()
	a.equals(probe.tr("SETTINGS"), "SETTINGS", "In English a key reads as itself")
	a.equals(probe.tr("REPLAY SHIFT %d") % 2, "REPLAY SHIFT 2", "...formats included")
	probe.free()
	# The empty Vietnamese catalogue changes nothing either: an untranslated
	# string falls back to its English key.
	TranslationServer.set_locale("vi")
	probe = Node.new()
	a.equals(probe.tr("PINNED"), "PINNED", "An untranslated string reads in English")
	probe.free()
	TranslationServer.set_locale("en")


func _test_a_translation_reaches_the_screen(a) -> void:
	var catalogue := load(FIXTURE_PO) as Translation
	a.is_true(catalogue != null, "The fixture catalogue loads")
	if catalogue == null:
		return
	TranslationServer.add_translation(catalogue)
	TranslationServer.set_locale("vi")
	var tree := Engine.get_main_loop() as SceneTree
	var settings = preload("res://scripts/app/settings_service.gd").new(
		"user://settings_ui_strings_%d.json" % Time.get_ticks_usec())
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(settings)
	menu.open(true)
	a.equals((menu.get_node("Root/Title") as Label).text, "CÀI ĐẶT", "The settings' heading reads in Vietnamese")
	tree.root.remove_child(menu)
	menu.free()
	var title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	tree.root.add_child(title)
	title.configure("", {"replay_unlocked": true, "chapter_count": 3, "endings_found": 1, "endings_total": 4})
	var labels: Array = []
	for entry in title.entries:
		labels.append(String(entry.get("label", "")))
	a.is_true(labels.has("CHƠI LẠI CA 2"), "A formatted entry reads translated, its number in place")
	a.is_true(labels.has("CÀI ĐẶT"), "...and SETTINGS on the title")
	var actions: Array = []
	for entry in title.entries:
		actions.append(String(entry.get("action", "")))
	a.is_true(actions.has("settings") and actions.has("replay"), "The entries' actions stay as they were")
	tree.root.remove_child(title)
	title.free()
	var BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
	a.equals(BoardCanvas.slot_name("actor"), "TÁC NHÂN", "A slot's name translates")
	a.equals(BoardCanvas.slot_name("no_such_slot"), "NO_SUCH_SLOT", "...and one with no name stays its id")
	TranslationServer.remove_translation(catalogue)
	TranslationServer.set_locale("en")
	a.equals(BoardCanvas.slot_name("actor"), "ACTOR", "Back in English the name is English")
	settings.clear()


## A pad re-words a hint's keys; a capital inside another script's word is a
## letter, not a key (InputGlyphs.line).
func _test_pad_words_in_other_scripts(a) -> void:
	var was: bool = InputGlyphs.pad
	InputGlyphs.pad = true
	a.equals(InputGlyphs.line("ESC back"), "B back", "On a pad ESC still reads as its button")
	a.equals(InputGlyphs.line("Bạn đã ghi Échap"), "Bạn đã ghi Échap", "Letters inside words in any script stay letters")
	a.equals(InputGlyphs.line("B Đóng"), "Y Đóng", "...while a key on its own is still swapped")
	InputGlyphs.pad = was
