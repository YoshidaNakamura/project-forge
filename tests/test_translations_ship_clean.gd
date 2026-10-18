extends RefCounted

## Every language the game offers carries the English's facts unchanged
## (docs/i18n-plan.md, Checks): the suite's half of
## tools/check_translations.py, so an offered overlay cannot drift past CI.
## Each overlay key is a key of the English, and every code, time and
## {token} in an English line is in its translation. English alone is
## offered today, so this holds trivially until the first overlay ships.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const ENGLISH_ROOT := "res://localization/content/en"
const PATTERNS := [
	"(?<![A-Za-z0-9])[A-Z][A-Z0-9]*-[A-Z0-9-]*[A-Z0-9](?![A-Za-z0-9])",
	"\\b\\d\\d:\\d\\d\\b",
	"\\{[a-z_]+\\}",
]


func run(a) -> void:
	var settings = SettingsService.new("user://ship_clean_%d.json" % Time.get_ticks_usec())
	for code in settings.available_codes():
		if String(code) == SettingsService.SOURCE_LANGUAGE:
			continue
		a.is_true(_check_language(a, String(code), settings.localisation_root) > 0,
			"%s is offered, so it has an overlay to check" % code)
	# The checks themselves bite: a fixture line that drops its code is caught.
	var english := {"clues.seal_marks.title": "Seal C-17 at 23:14, {actions} left"}
	a.equals(_dropped(english["clues.seal_marks.title"], "Niêm phong lúc 23:14, {actions}"), ["C-17"],
		"A translation that drops a code is caught")
	a.equals(_dropped(english["clues.seal_marks.title"], "Niêm phong C-17 lúc 23:14, còn {actions}"), [],
		"...and one that keeps them passes")


func _check_language(a, code: String, root: String) -> int:
	var files := 0
	for rel in _json_files(ENGLISH_ROOT, ""):
		var overlay_path := "%s/%s/%s" % [root, code, rel]
		if not FileAccess.file_exists(overlay_path):
			continue
		files += 1
		var english := _json("%s/%s" % [ENGLISH_ROOT, rel])
		var overlay := _json(overlay_path)
		for key in overlay:
			a.is_true(english.has(key), "%s/%s: %s is a key of the English" % [code, rel, key])
			var line: Variant = overlay[key]
			if not english.has(key) or typeof(line) != TYPE_STRING or String(line).strip_edges().is_empty():
				continue
			var lost := _dropped(String(english[key]), String(line))
			a.is_true(lost.is_empty(), "%s/%s: %s keeps %s" % [code, rel, key, ", ".join(lost)])
	return files


func _dropped(english: String, translated: String) -> Array:
	var lost: Array = []
	for pattern in PATTERNS:
		var regex := RegEx.create_from_string(pattern)
		for found in regex.search_all(english):
			var token := found.get_string()
			if not translated.contains(token) and not lost.has(token):
				lost.append(token)
	return lost


func _json_files(root: String, prefix: String) -> Array:
	var out: Array = []
	var folder := DirAccess.open(root if prefix.is_empty() else "%s/%s" % [root, prefix])
	if folder == null:
		return out
	for file_name in folder.get_files():
		if file_name.ends_with(".json"):
			out.append(file_name if prefix.is_empty() else "%s/%s" % [prefix, file_name])
	for sub in folder.get_directories():
		out.append_array(_json_files(root, sub if prefix.is_empty() else "%s/%s" % [prefix, sub]))
	return out


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
