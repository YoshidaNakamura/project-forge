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
		credits.free()
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
