extends RefCounted

## Lô 29 (hidden, Game Lab 2, written before any change): the Windows exe
## carries the studio's name and the build number. Explorer's Properties >
## Details read these from the exe's version resource, which Godot writes from
## the "Windows Prototype" preset's application/* options (modify_resources).
## Build 77's exe showed an empty product name and file version 1.0.0.0.
## The version is 0.<N>.0.0, N = the next build: one past the last build in
## tests/test_old_saves_open.gd's RELEASED, so it fails until it is raised.

const PRESETS := "res://export_presets.cfg"
const OLD_SAVES := "res://tests/test_old_saves_open.gd"
const PRESET_NAME := "Windows Prototype"
const WANTED := {
	"application/product_name": "Project Forge",
	"application/company_name": "GSMstudio",
	"application/file_description": "Project Forge",
	"application/copyright": "© 2026 GSMstudio",
}


func run(a) -> void:
	var cfg := ConfigFile.new()
	a.equals(cfg.load(PRESETS), OK, "export_presets.cfg loads")
	var options := ""
	for section in cfg.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options") \
				and String(cfg.get_value(section, "name", "")) == PRESET_NAME:
			options = section + ".options"
	a.is_true(options != "", "a preset named '%s' is still there" % PRESET_NAME)
	if options == "":
		return
	a.is_true(bool(cfg.get_value(options, "application/modify_resources", false)),
		"the Windows preset still writes the exe's resources")
	for key in WANTED:
		a.equals(String(cfg.get_value(options, key, "")), String(WANTED[key]), "%s" % key)
	var next_build := _last_released() + 1
	a.is_true(next_build > 1, "RELEASED is read from test_old_saves_open.gd")
	var version := "0.%d.0.0" % next_build
	a.equals(String(cfg.get_value(options, "application/file_version", "")), version, "file version is the next build")
	a.equals(String(cfg.get_value(options, "application/product_version", "")), version, "product version is the next build")
	# The web presets stay as they were: no Windows-only keys leak into them.
	for section in cfg.get_sections():
		if section.ends_with(".options") and section != options:
			a.is_true(not cfg.has_section_key(section, "application/product_name"),
				"%s carries no Windows product name" % section)


func _last_released() -> int:
	var text := FileAccess.get_file_as_string(OLD_SAVES)
	var re := RegEx.new()
	re.compile("const RELEASED := \\[([0-9, ]+)\\]")
	var m := re.search(text)
	if m == null:
		return 0
	var last := 0
	for part in m.get_string(1).split(","):
		last = maxi(last, int(part.strip_edges()))
	return last
