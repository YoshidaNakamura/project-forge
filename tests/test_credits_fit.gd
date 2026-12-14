extends RefCounted

## The credits' words end above the engine's heading in every language the
## game offers, the translation's own line included: a translated build says
## its translation is machine-made (docs/i18n-plan.md, Honesty), and English,
## the original, says nothing of the kind.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const CreditsPanel := preload("res://scripts/ui/credits_panel.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree")
	if tree == null:
		return
	var offered: Array = SettingsService.new("user://credits_fit_%d.json" % Time.get_ticks_usec()).available_codes()
	for code in offered:
		TranslationServer.set_locale(String(code))
		var credits = CreditsPanel.new()
		tree.root.add_child(credits)
		# The runner's tree has not started its frames: lay the panel out now.
		if not credits.is_node_ready():
			credits._ready()
		var note := credits.find_child("TranslationNote", true, false) as Label
		if String(code) == SettingsService.SOURCE_LANGUAGE:
			a.is_true(note == null, "[en] The credits carry no translation line in the original")
		else:
			a.is_true(note != null and not note.text.is_empty(),
				"[%s] The credits say the translation is machine-made" % code)
		a.is_true(credits.text_bottom() <= CreditsPanel.ENGINE_Y,
			"[%s] The credits' words end at %.0f px, above the engine's heading at %.0f px"
				% [code, credits.text_bottom(), CreditsPanel.ENGINE_Y])
		# T42 (14/12/2026): the music line grew to two lines on 12/12 and the
		# AI line was still placed one line below its top, over its second line.
		var wrapped: Array = []
		for child in credits.find_children("*", "Label", true, false):
			var label := child as Label
			if label.autowrap_mode != TextServer.AUTOWRAP_OFF and not label.text.is_empty():
				wrapped.append(label)
		wrapped.sort_custom(func(x, y): return x.position.y < y.position.y)
		for i in range(1, wrapped.size()):
			var above: Label = wrapped[i - 1]
			var below: Label = wrapped[i]
			# Measured here, not by the panel: a Label counts its lines only once a
			# frame has laid it out, and the panel is placed before any frame.
			var font := above.get_theme_font("font")
			var tall := font.get_multiline_string_size(above.text, HORIZONTAL_ALIGNMENT_CENTER, above.size.x, above.get_theme_font_size("font_size")).y
			var above_bottom: float = above.position.y + tall
			a.is_true(below.position.y >= above_bottom,
				"[%s] credits line %d starts at %.0f px, below the end of line %d at %.0f px"
					% [code, i + 1, below.position.y, i, above_bottom])
		credits.free()
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
