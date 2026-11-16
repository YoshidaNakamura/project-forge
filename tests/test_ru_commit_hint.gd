extends RefCounted

## Lô 34 (hidden, written before any fix, 17/11/2026): #28 of
## plans\ca-truc\DICH-VUA-1511.md ("Còn lại sau build 78"). The Russian key hint
## of the final choice reads "ENTER! зафиксировать" - a verb like "обдумать",
## keeping the term ФИКСАЦИЯ - not "ENTER! решить". Both places that hold it
## say so: the interface string (ui.ru.po) and the endings' prompt.hint
## (localization/content/ru/endings.json), which final_choice.configure takes
## before tr(HINT_OPEN) - the overlay is what a Russian player sees. The locked
## door's hint is unchanged. The row still fits the hint's box: the final
## choice draws it at its label's 12 px, centred in 608 px, on a keyboard, a
## pad and a mouse, in every offered language.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const EndingResolver := preload("res://scripts/core/ending_resolver.gd")
const OPEN_EN := "LEFT/RIGHT~ consider · ENTER! commit"
const LOCKED_EN := "LEFT/RIGHT~ consider · ENTER# locked"
const OPEN_RU := "LEFT/RIGHT~ обдумать · ENTER! зафиксировать"
const LOCKED_RU := "LEFT/RIGHT~ обдумать · ENTER# закрыто"


func run(a) -> void:
	TranslationServer.set_locale("ru")
	a.equals(String(TranslationServer.translate(OPEN_EN)), OPEN_RU, "[ru] ui.ru.po: the final choice's open hint")
	a.equals(String(TranslationServer.translate(LOCKED_EN)), LOCKED_RU, "[ru] ui.ru.po: the locked hint is unchanged")
	var resolver = EndingResolver.new()
	resolver.load_content(EndingResolver.CONTENT_PATH, "ru")
	var prompt: Dictionary = resolver.prompt()
	a.equals(String(prompt.get("hint", "")), OPEN_RU, "[ru] endings prompt.hint (localization/content/ru/endings.json)")
	a.equals(String(prompt.get("hint_locked", "")), LOCKED_RU, "[ru] endings prompt.hint_locked is unchanged")

	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/final_choice.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var hint := panel.get_node("Root/Hint") as Label
	var keys := panel.get_node("Root/HintKeys") as Control
	var open_door := [{"id": "open_door", "label": "A", "detail": "", "locked": false}]
	var shut_door := [{"id": "shut_door", "label": "B", "detail": "", "locked": true}]
	panel.configure(prompt, open_door)
	a.equals(hint.text, OPEN_RU, "[ru] the final choice shows the open hint on an open door")
	panel.configure(prompt, shut_door)
	a.equals(hint.text, LOCKED_RU, "[ru] the final choice shows the locked hint on a shut door")

	var box := hint.size.x if hint.size.x > 0.0 else hint.offset_right - hint.offset_left
	a.is_true(box >= 600.0, "the hint's box is measured (%d px)" % int(box))
	var was_pad := InputGlyphs.pad
	var was_mouse := InputGlyphs.mouse
	var offered: Array = SettingsService.new("user://ru_commit_hint_%d.json" % Time.get_ticks_usec()).available_codes()
	a.is_true(offered.has("ru"), "ru is offered")
	for code in offered:
		TranslationServer.set_locale(String(code))
		FontFallbacks.apply(String(code))
		resolver.load_content(EndingResolver.CONTENT_PATH, String(code))
		var shown: Dictionary = resolver.prompt()
		var font: Font = keys.get_theme_default_font()
		var size := hint.get_theme_font_size("font_size")
		for door in [open_door, shut_door]:
			panel.configure(shown, door)
			for device in ["keyboard", "pad", "mouse"]:
				InputGlyphs.pad = device == "pad"
				InputGlyphs.mouse = device == "mouse"
				var need := KeyHintRow.line_width(font, hint.text, size)
				a.is_true(need <= box,
					"[%s] %s, %s door: the final choice's key row '%s' needs %d px at %d px, its box gives %d px" % [
						code, device, "shut" if bool(door[0]["locked"]) else "open", hint.text, ceili(need), size, int(box)])
	InputGlyphs.pad = was_pad
	InputGlyphs.mouse = was_mouse
	TranslationServer.set_locale("en")
	FontFallbacks.apply("en")
	tree.root.remove_child(panel)
	panel.free()
