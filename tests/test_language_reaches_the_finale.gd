extends RefCounted

## A language chosen mid-run reaches the end of it. The pause menu says the
## story's words follow "from the next shift", but the final question and
## the endings were read once at boot, and each ON FILE card showed a filed
## conclusion in the words it was filed in: a player who switched to
## Vietnamese in shift two met the final question, all four choices, every
## ending card and two of the three ON FILE cards in English (QA, 21/10).

const SettingsService := preload("res://scripts/app/settings_service.gd")
const AUDIO_PLAYERS := [
	"MusicBed", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var probe = SettingsService.new("user://lang_finale_probe_%d.json" % Time.get_ticks_usec())
	if not probe.available_codes().has("vi"):
		a.is_true(true, "No Vietnamese overlay offered: nothing to check")
		return
	var main = _boot(a, "user://saves_test_lang_finale_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.settings.set_language("en")
	var first: Dictionary = main.content
	var english_label := ""
	for report_def in first.get("reports", []):
		if bool((report_def as Dictionary).get("is_canonical", false)):
			english_label = String(report_def.get("label", ""))
			main.pillars = [{
				"chapter_id": String(first.get("id", "")),
				"chapter_title": String(first.get("title", "")),
				"hypothesis": String(report_def.get("id", "")),
				"label": english_label,
				"is_canonical": true,
			}]
	a.is_true(not english_label.is_empty(), "Shift one has a true conclusion to file")

	# Filed in English; the player then switches to Vietnamese.
	main.settings.set_language("vi")
	main._dialogue_queue.clear()
	main._queue_synthesis_cards({})
	var shown := ""
	for item in main._dialogue_queue:
		shown = String((item as Dictionary).get("body", shown))
	a.is_true(not shown.is_empty(), "An ON FILE card is queued")
	a.is_true(shown != english_label,
		"The ON FILE card shows the filed conclusion in the language read now, not the one it was filed in")

	main._run_complete = true
	main._offer_final_choice()
	var prompt: Dictionary = main.endings.prompt()
	a.is_true(String(prompt.get("title", "")) != "WAKE CYCLE IN FORTY MINUTES",
		"The final question is in Vietnamese after a switch mid-run (got '%s')" % String(prompt.get("title", "")))
	main.settings.set_language("en")
	_cleanup(main)


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return null
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null and player_name != "MusicBed" and player_name != "TensionBed":
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	return main


func _cleanup(main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null:
		main.settings.clear()
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
