extends RefCounted

## Chinese and Japanese are drawn by Forge Pixel's fallbacks, Fusion Pixel cut
## to the characters each translation prints (tools/subset_cjk_font.py,
## scripts/app/font_fallbacks.gd). A character the cut lacks does not fail
## loudly in the game - the engine draws it in whatever face it can find, or
## as a box - so every character of an offered zh_CN or ja translation is
## checked here against Forge Pixel and the cut face. When a translation
## changes, this fails until the face is cut again.

const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const FORGE_PIXEL := "res://assets/fonts/forge_pixel.fnt"
const NAMES := {"zh_CN": "简体中文", "ja": "日本語"}


func run(a) -> void:
	var forge := load(FORGE_PIXEL) as FontFile
	a.is_true(forge != null, "Forge Pixel loads")
	if forge == null:
		return
	var settings = SettingsService.new("user://cjk_coverage_probe_settings.json")
	var offered: Array = settings.available_codes()
	for code in NAMES:
		if not offered.has(code):
			continue
		var face := FontFallbacks.face_for(code)
		a.is_true(face != null, "%s is offered and its face is cut (%s)" % [code, FontFallbacks.FACES[code]])
		if face == null:
			continue
		var missing := {}
		for text in _texts(code):
			for i in text.length():
				var cp := text.unicode_at(i)
				if cp <= 0x20 or forge.has_char(cp) or face.has_char(cp):
					continue
				missing[String.chr(cp)] = true
		# T30c: on Asus this failed on 詞 although the committed cut had it -
		# the editor's import of the .otf was older than the file. Say so.
		a.is_true(missing.is_empty(), ("Every character of the %s translation is drawn (missing: %s). If the "
			+ "committed .otf has them, the import is stale: run --editor --quit, then the suite again; "
			+ "else re-cut with tools/subset_cjk_font.py") % [code, "".join(missing.keys())])
	# Every face the interface sets text in reaches the CJK faces: the wide
	# headings' variation too (the shift log's headings drew boxes without).
	FontFallbacks.apply("zh_CN")
	for path in [FontFallbacks.FORGE_PIXEL] + FontFallbacks.VARIANTS:
		var face := load(path) as Font
		var reaches := face != null and not face.fallbacks.is_empty()
		for code in NAMES:
			if FontFallbacks.face_for(code) == null:
				reaches = true   # nothing to reach yet
		a.is_true(reaches, "%s carries the CJK fallbacks" % path)
		if face != null and FontFallbacks.face_for("zh_CN") != null:
			a.is_true(face.get_string_size("值班日志", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x >= 44.0,
				"%s sets Han characters at their full width (no boxes)" % path)
	FontFallbacks.apply("")
	# The picker names each offered language in itself, whatever is chosen.
	for code in NAMES:
		if not offered.has(code):
			continue
		var name: String = NAMES[code]
		for i in name.length():
			var cp := name.unicode_at(i)
			var drawn := false
			for other in NAMES:
				var face := FontFallbacks.face_for(other)
				drawn = drawn or (face != null and face.has_char(cp))
			a.is_true(drawn, "The picker can write %s's name (%s)" % [code, String.chr(cp)])


## Every string of a language's story overlay and interface file.
func _texts(code: String) -> Array[String]:
	var out: Array[String] = []
	var dir := "res://localization/content/%s" % code
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".json"):
			_collect(JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [dir, file])), out)
	var po := "res://localization/ui.%s.po" % code
	if FileAccess.file_exists(po):
		for line in FileAccess.get_file_as_string(po).split("\n"):
			if line.begins_with("msgstr \"") or line.begins_with("\""):
				out.append(line)
	return out


func _collect(value, out: Array[String]) -> void:
	match typeof(value):
		TYPE_STRING:
			out.append(value)
		TYPE_DICTIONARY:
			for v in value.values():
				_collect(v, out)
		TYPE_ARRAY:
			for v in value:
				_collect(v, out)
