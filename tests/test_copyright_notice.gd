extends RefCounted

## The game says whose it is (D4, 06/11: Minh asked for a copyright line and
## a no-reverse-engineering line in the game and on the store page, before the
## beta goes public). The credits carry it in every language, in its own line
## between the licence notice and the key hint, inside the screen, and kept
## in English: it is a legal notice, not a translated sentence.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const CreditsPanel := preload("res://scripts/ui/credits_panel.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var font := ThemeDB.fallback_font
	var theme := load("res://assets/ui/forge_theme.tres") as Theme
	if theme != null and theme.default_font != null:
		font = theme.default_font
	for code in ["en", "vi", "ja"]:
		TranslationServer.set_locale(code)
		var credits = CreditsPanel.new()
		tree.root.add_child(credits)
		if not credits.is_node_ready():
			credits._ready()
		var line := credits.find_child("Copyright", true, false) as Label
		a.is_true(line != null, "[%s] The credits carry a copyright line" % code)
		if line != null:
			a.is_true(line.text.begins_with("© 2026 GSMstudio. All rights reserved."),
				"[%s] It names the year and the studio (got '%s')" % [code, line.text])
			a.is_true(line.text.contains("reverse"), "[%s] and forbids reverse engineering" % code)
			var notice := credits.find_child("LicenseNotice", true, false) as Control
			var hint := credits.find_child("Hint", true, false) as Control
			a.is_true(notice != null and line.position.y >= notice.position.y + notice.size.y,
				"[%s] It sits below the licence notice" % code)
			a.is_true(hint != null and line.position.y + 12.0 <= hint.position.y,
				"[%s] and above the key hint" % code)
			var w := font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			a.is_true(w <= 624.0, "[%s] It fits the screen (%d px)" % [code, w])
		credits.free()
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
