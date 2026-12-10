extends RefCounted

## Batch 86 (System HP, 04/12/2026; written by Claude from the brief before
## Cursor's change): the opening scene, on the itch demo since build 96, is
## also on in the Windows build and the full web build. The switch is the
## export feature opening_trial (SettingsService.opening_trial()).
## The two storefront presets (CrazyGames, Epic) are not part of this batch
## and keep their features; the music packs carry none.

const ExeVersionInfo := preload("res://tests/test_exe_version_info.gd")

const WANT := [
	["Windows Prototype", "opening_trial"],
	["Web", "opening_trial"],
	["Web Music", ""],
	["Web CrazyGames", "crazygames"],
	["Windows Epic", "epic_store,epic_achievements"],
	["Web Demo", "demo_shift1,opening_trial"],
	["Web Demo Music", "demo_music"],  # T5: no ICU copy in the demo's music pack
]


func run(a) -> void:
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	a.is_true(not text.contains("\r"), "export_presets.cfg keeps its \\n line endings")
	a.is_true(text.ends_with("\n"), "...and its final newline")
	var cfg := ConfigFile.new()
	a.equals(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg parses")
	for i in WANT.size():
		var s := "preset.%d" % i
		var row: Array = WANT[i]
		a.equals(String(cfg.get_value(s, "name", "")), row[0], "%s is %s" % [s, row[0]])
		a.equals(String(cfg.get_value(s, "custom_features", "x")), row[1],
			"%s carries exactly the features '%s'" % [row[0], row[1]])
	# T22 (10/12): one preset after these, Windows Full, which ships the
	# opening like Windows Prototype (tests/test_t22_windows_full.gd).
	a.equals(String(cfg.get_value("preset.%d" % WANT.size(), "name", "")), "Windows Full", "the one preset added since is Windows Full (T22)")
	a.is_true(not cfg.has_section("preset.%d" % (WANT.size() + 1)), "no other preset was added")
	a.equals(text.count("opening_trial"), 4, "the feature is named four times: Windows Prototype, Web, Web Demo, Windows Full")
	a.equals(text.count("demo_shift1"), 1, "the demo feature stays on Web Demo alone")
	# The full builds must not turn into the demo, and the demo stays a copy of Web.
	for key in cfg.get_section_keys("preset.1"):
		if key in ["name", "custom_features", "export_path"]:
			continue
		a.equals(cfg.get_value("preset.5", key, null), cfg.get_value("preset.1", key, null),
			"Web Demo: %s still equals Web's" % key)
	a.equals(String(cfg.get_value("preset.0", "export_path", "")), "build/windows/ProjectForge.exe", "Windows Prototype keeps its export path")
	a.equals(String(cfg.get_value("preset.1", "export_path", "")), "build/web/index.html", "Web keeps its export path")
	# The batch left the exe's version alone. Which number that is moves with
	# each release (test_exe_version_info: one past the last RELEASED build),
	# so it is read from there, not pinned: both Windows presets carry it.
	var version := "0.%d.0.0" % (ExeVersionInfo.new()._last_released() + 1)
	a.equals(String(cfg.get_value("preset.0.options", "application/file_version", "")), version, "Windows Prototype keeps the build's file version %s" % version)
	a.equals(String(cfg.get_value("preset.4.options", "application/file_version", "")), version, "Windows Epic keeps the build's file version %s" % version)
