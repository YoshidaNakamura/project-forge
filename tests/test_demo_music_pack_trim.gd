extends RefCounted

## T5 (10/12; written by Claude from the brief before the change): the web
## demo's second download, music.pck, was 8.66 MB for 1 MB of music it plays.
## Measured on the Asus (build 98 export): icudt_godot.dat 4.80 MB, growth
## 1.07, holding 1.05, cargo 1.03, finale 0.69 MB.
##
## - icudt_godot.dat (ICU data: line breaking for ja/zh, and more) is a copy:
##   the demo's own index.pck carries it too, and the engine reads it from
##   there at boot, before music.pck is fetched. Godot writes it into every
##   pack whose translations need it, ignoring the file filters, so the
##   preset gets the feature demo_music, under which the translation list is
##   empty (project.godot: locale/translations.demo_music) and Godot adds
##   no ICU data. The game itself never has that feature.
## - The demo stops on shift one's card: only shift one's music plays. The
##   later shifts' music and the finale (played only at the final choice,
##   which the demo never reaches) are not packed.
## - MusicPack used to want all four tracks before it counted a pack as
##   loaded: a pack with one track would be thrown away on every visit and the
##   demo would have no music at all. In the demo it now wants shift one's.
##
## Checked on the packs themselves by tools/verify_export.py (list of files in
## build/web_demo/music.pck; ICU still in index.pck), which only a machine
## with the export templates runs.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const MusicPack := preload("res://scripts/app/music_pack.gd")

const CARGO := "res://assets/audio/cargo_music.ogg"
## Music areas (10/12): the demo plays the title, the intro tape and shift
## one, so its pack carries those three pieces and nothing else.
const DEMO := [
	"res://assets/audio/title_music.ogg", "res://assets/audio/intro_music.ogg",
	"res://assets/audio/cargo_music.ogg",
]
const ALL := [
	"res://assets/audio/title_music.ogg", "res://assets/audio/intro_music.ogg",
	"res://assets/audio/cargo_music.ogg", "res://assets/audio/growth_music.ogg",
	"res://assets/audio/holding_music.ogg", "res://assets/audio/finale_music.ogg",
]


func run(a) -> void:
	_presets(a)
	_override(a)
	_chapter_one_music(a)
	_music_pack_wants(a)


func _presets(a) -> void:
	var cfg := ConfigFile.new()
	a.equals(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg parses")
	var demo_music := _section(cfg, "Web Demo Music")
	var web_music := _section(cfg, "Web Music")
	var demo := _section(cfg, "Web Demo")
	a.is_true(not demo_music.is_empty() and not web_music.is_empty() and not demo.is_empty(), "the three web presets are there")
	if demo_music.is_empty() or web_music.is_empty() or demo.is_empty():
		return
	a.equals(Array(cfg.get_value(demo_music, "export_files", PackedStringArray())), DEMO,
		"Web Demo Music packs the title's, the intro's and shift one's music, nothing else")
	a.equals(String(cfg.get_value(demo_music, "custom_features", "")), "demo_music",
		"Web Demo Music carries the feature demo_music (no ICU copy)")
	a.equals(String(cfg.get_value(demo_music, "export_filter", "")), "resources", "...and still packs only the files it lists")
	a.equals(Array(cfg.get_value(web_music, "export_files", PackedStringArray())), ALL,
		"the full game's Web Music packs all six pieces")
	a.equals(String(cfg.get_value(web_music, "custom_features", "x")), "", "...with no feature: the full game's pack is not touched")
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	a.equals(text.count("demo_music"), 1, "no other preset carries demo_music (the game keeps its ICU data)")
	# A web preset that leaves the music to music.pck leaves all of it there:
	# a piece forgotten here would ride in index.pck, before the first frame.
	for section in cfg.get_sections():
		if not section.begins_with("preset.") or section.ends_with(".options"):
			continue
		var excluded := String(cfg.get_value(section, "exclude_filter", ""))
		if not excluded.contains("cargo_music.ogg"):
			continue
		for path in ALL:
			a.is_true(excluded.contains(String(path).trim_prefix("res://")),
				"%s keeps %s out of its main pack" % [cfg.get_value(section, "name", section), String(path).get_file()])


## Under demo_music the translation list is empty, so Godot packs no ICU data;
## everywhere else it is the full list.
func _override(a) -> void:
	var plain: PackedStringArray = ProjectSettings.get_setting_with_override_and_custom_features(
		"internationalization/locale/translations", PackedStringArray(["web", "demo_shift1", "opening_trial"]))
	a.equals(plain.size(), 8, "the demo itself keeps its 8 translations (and so its ICU data)")
	var trimmed: PackedStringArray = ProjectSettings.get_setting_with_override_and_custom_features(
		"internationalization/locale/translations", PackedStringArray(["web", "demo_music"]))
	a.equals(trimmed.size(), 0, "under demo_music the translation list is empty")
	a.equals(bool(ProjectSettings.get_setting("internationalization/locale/include_text_server_data", false)), false,
		"ICU data is not forced into every pack")
	var fallback := String(ProjectSettings.get_setting("internationalization/locale/fallback", "en"))
	a.is_true(not TextServerManager.get_primary_interface().is_locale_using_support_data(fallback),
		"the fallback locale (%s) needs no ICU data either" % fallback)


## The demo's only shift is chapter one, and its music is the one packed.
func _chapter_one_music(a) -> void:
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/chapters.json"))
	var first := String((listed as Dictionary)["chapters"][0])
	var chapter: Variant = JSON.parse_string(FileAccess.get_file_as_string(first))
	a.equals(String((chapter as Dictionary).get("music_audio", "")), CARGO, "chapter one plays the music the demo packs")


func _music_pack_wants(a) -> void:
	SettingsService.demo_forced = 1
	var pack = MusicPack.new()
	a.equals(pack.tracks(), DEMO, "in the demo MusicPack wants the title's, the intro's and shift one's music")
	SettingsService.demo_forced = 0
	a.equals(pack.tracks(), ALL, "in the full game it wants all six")
	SettingsService.demo_forced = -1
	pack.free()


func _section(cfg: ConfigFile, name: String) -> String:
	for section in cfg.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options") \
				and String(cfg.get_value(section, "name", "")) == name:
			return section
	return ""
