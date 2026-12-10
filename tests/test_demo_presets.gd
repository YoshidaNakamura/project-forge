extends RefCounted

## The shift-one demo's export presets (batch 43; written by Claude from the
## brief before Cursor's change): "Web Demo" is "Web" with the feature
## demo_shift1 and its own folder, "Web Demo Music" is "Web Music" for that
## folder, both appended after the five old presets, which stay byte-identical.

## (Game Lab, 18/11: the pin of the old file's length and sha256 is left out.
## Each released build raises the version in the Windows presets, so that pin
## would fail at the next build for no fault; tests/test_epic_store.gd pins the
## five old presets' names, platforms, features and paths.)


func run(a) -> void:
	_presets(a)


# ---------------------------------------------------------------- presets

func _presets(a) -> void:
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	a.is_true(not text.contains("\r"), "the file keeps its \\n line endings")
	a.is_true(text.ends_with("\n"), "...and its final newline")
	var cfg := ConfigFile.new()
	a.equals(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg parses")
	var names: Array = []
	var at := 0
	while cfg.has_section("preset.%d" % at):
		names.append(String(cfg.get_value("preset.%d" % at, "name", "")))
		at += 1
	# T22 (10/12): Windows Full follows the demo's two (tests/test_t22_windows_full.gd).
	a.equals(names, ["Windows Prototype", "Web", "Web Music", "Web CrazyGames", "Windows Epic", "Web Demo", "Web Demo Music", "Windows Full"],
		"eight presets: the five old ones, Web Demo and Web Demo Music, then Windows Full (T22)")
	# Batch 85 (Minh, 03/12): the demo opens on the opening scene.
	_copy_of(a, cfg, "preset.5", "preset.1", "Web Demo", "demo_shift1,opening_trial", "build/web_demo/index.html")
	# T5 (10/12): the demo's pack carries shift one's music and no ICU copy
	# (tests/test_demo_music_pack_trim.gd); otherwise it is Web Music.
	_copy_of(a, cfg, "preset.6", "preset.2", "Web Demo Music", "demo_music", "build/web_demo/music.pck", ["export_files"])
	a.equals(text.count("demo_shift1"), 1, "the feature string appears once")


func _copy_of(a, cfg: ConfigFile, s: String, from: String, name: String, features: String, path: String, own: Array = []) -> void:
	if not cfg.has_section(s) or not cfg.has_section(s + ".options"):
		a.is_true(false, "%s and its options exist" % s)
		return
	a.equals(String(cfg.get_value(s, "name", "")), name, "%s is named exactly %s" % [s, name])
	a.equals(String(cfg.get_value(s, "custom_features", "x")), features, "%s carries features '%s'" % [name, features])
	a.equals(String(cfg.get_value(s, "export_path", "")), path, "%s exports to %s" % [name, path])
	a.equals(cfg.get_section_keys(s), cfg.get_section_keys(from), "%s has the same keys as %s" % [name, from])
	for key in cfg.get_section_keys(from):
		if key in ["name", "custom_features", "export_path"] or key in own:
			continue
		a.equals(cfg.get_value(s, key, null), cfg.get_value(from, key, null), "%s: %s equals %s's" % [name, key, from])
	a.equals(cfg.get_section_keys(s + ".options"), cfg.get_section_keys(from + ".options"), "%s: same option keys" % name)
	for key in cfg.get_section_keys(from + ".options"):
		a.equals(cfg.get_value(s + ".options", key, null), cfg.get_value(from + ".options", key, null),
			"%s: option %s equals %s's" % [name, key, from])
