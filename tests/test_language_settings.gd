extends RefCounted

## The language setting (docs/i18n-plan.md): it survives a relaunch, a value
## the game does not know never reaches the TranslationServer, and only a
## language whose story-text overlay exists is offered - English always.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const FIXTURE_ROOT := "res://tests/fixtures/localization/content"


func run(a) -> void:
	var stamp := Time.get_ticks_usec()
	_test_round_trip(a, "user://settings_language_%d.json" % stamp)
	_test_available_languages(a)
	_test_suggested_language(a)
	# Whatever ran above, the suite after this reads English.
	TranslationServer.set_locale("en")


func _test_round_trip(a, path: String) -> void:
	var settings = SettingsService.new(path)
	a.equals(settings.language(), "", "A first launch has no language chosen")
	a.is_true(not settings.has_language(), "...so the picker has something to ask")
	settings.load_settings()
	a.equals(settings.language(), "", "No settings file still means no language")
	settings.set_language("vi")
	a.equals(settings.language(), "vi", "A known language is taken")
	a.equals(TranslationServer.get_locale().get_slice("_", 0), "vi", "...and applied to the TranslationServer")
	settings.set_language("xx")
	a.equals(settings.language(), "vi", "An unknown code is ignored")
	settings.save_settings()
	var reloaded = SettingsService.new(path)
	reloaded.load_settings()
	a.equals(reloaded.language(), "vi", "The language survives save and reload")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"volumes": {}, "language": "klingon"}')
	file.close()
	var garbled = SettingsService.new(path)
	garbled.load_settings()
	a.equals(garbled.language(), "", "An unknown stored language reads as none chosen")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"volumes": {}, "language": 7}')
	file.close()
	garbled = SettingsService.new(path)
	garbled.load_settings()
	a.equals(garbled.language(), "", "A non-string language is ignored")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"volumes": {"Music": 0.5}}')
	file.close()
	var older = SettingsService.new(path)
	older.load_settings()
	a.equals(older.language(), "", "A settings file from before the languages loads with none chosen")
	a.equals(snappedf(older.volume("Music"), 0.01), 0.5, "...and keeps its volumes")
	older.apply_language()
	a.equals(TranslationServer.get_locale().get_slice("_", 0), "en", "No language chosen reads English")
	older.clear()


func _test_available_languages(a) -> void:
	var settings = SettingsService.new("user://settings_language_avail_%d.json" % Time.get_ticks_usec())
	var shipped: Array = settings.available_codes()
	a.equals(shipped[0], "en", "English is always offered, first")
	for code in shipped:
		a.is_true(String(code) == "en" or settings.has_overlay(String(code)),
			"%s is offered only because its overlay exists" % code)
	settings.localisation_root = FIXTURE_ROOT
	a.equals(settings.available_codes(), ["en", "vi"],
		"With the fixture: English and Vietnamese, not German (a folder with no overlay) nor the rest")
	var names: Array = []
	for entry in settings.available_languages():
		names.append(String(entry["name"]))
	a.equals(names, ["English", "Tiếng Việt"], "Each language is named in itself")
	settings.localisation_root = "res://tests/fixtures/no_such_folder"
	a.equals(settings.available_codes(), ["en"], "With no overlays at all only English is offered")
	a.equals(SettingsService.LANGUAGES.size(), 9, "Nine languages are known")


func _test_suggested_language(a) -> void:
	var settings = SettingsService.new("user://settings_language_os_%d.json" % Time.get_ticks_usec())
	settings.localisation_root = FIXTURE_ROOT
	a.equals(settings.suggested_language("vi_VN", "vi"), "vi", "A Vietnamese system suggests Vietnamese")
	a.equals(settings.suggested_language("de_DE", "de"), "en", "A language not offered falls back to English")
	a.equals(settings.suggested_language("en_GB", "en"), "en", "An English system suggests English")
