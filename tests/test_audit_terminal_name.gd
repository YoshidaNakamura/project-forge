extends RefCounted

## The hints call the desk by the word on its sign (fault sweep 11/11; Minh's
## choice, relayed by HP: change the words, keep the picture).
##
## Shift one's second duty is done at the desk under the amber AUDIT sign.
## Every hint called it CARGO TERMINAL ("NOT YET - USE CARGO TERMINAL FIRST",
## "next: USE CARGO TERMINAL"), and two testers did not connect the name to
## the sign; one spent about 110 inputs looking for it. The fitting's shown
## name is now AUDIT TERMINAL, with the sign's own word AUDIT kept in Latin
## capitals in every language, since the sign is a picture and reads AUDIT in
## all of them. The story's own words (the evidence labels in
## content/chapter_1.json) are not touched.

const NEW_EN := "AUDIT TERMINAL"
const OLD_EN := "CARGO TERMINAL"
const EXPECTED := {
	"vi": "MÁY TRẠM AUDIT",
	"es": "TERMINAL AUDIT",
	"pt_BR": "TERMINAL AUDIT",
	"fr": "TERMINAL AUDIT",
	"de": "AUDIT-TERMINAL",
	"ru": "ТЕРМИНАЛ AUDIT",
	"zh_CN": "AUDIT 终端",
	"ja": "AUDIT端末",
}
const AUDIO_PLAYERS := ["TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_the_room_names_it(a)
	_test_translations(a)
	_test_the_hints_say_it(a)
	_test_the_story_is_untouched(a)
	TranslationServer.set_locale("en")


func _test_the_room_names_it(a) -> void:
	var room := (load("res://scenes/cargo_room.tscn") as PackedScene).instantiate()
	var anchor := room.get_node_or_null("InteractionAnchors/CargoTerminal")
	a.is_true(anchor != null, "The cargo room still has its terminal anchor")
	if anchor != null:
		a.equals(String(anchor.get_meta("display_name", "")), NEW_EN, "The terminal's shown name is the sign's word")
		a.equals(String(anchor.get_meta("target_id", "")), "cargo_terminal", "Its target id is what it was")
	a.is_true(room.get_node_or_null("SignAudit") != null, "The AUDIT sign is still in the room")
	room.free()
	var scene_text := FileAccess.get_file_as_string("res://scenes/cargo_room.tscn")
	a.is_true(not scene_text.contains(OLD_EN), "The room scene no longer carries the old name")


func _test_translations(a) -> void:
	var pot := FileAccess.get_file_as_string("res://localization/ui.pot")
	a.is_true(pot.contains("msgid \"%s\"" % NEW_EN), "ui.pot lists the new name")
	a.is_true(not pot.contains("msgid \"%s\"" % OLD_EN), "ui.pot no longer lists the old one")
	for code in EXPECTED:
		var po := FileAccess.get_file_as_string("res://localization/ui.%s.po" % code)
		a.is_true(not po.contains("msgid \"%s\"" % OLD_EN), "%s: the old entry is gone" % code)
		TranslationServer.set_locale(code)
		var shown := String(TranslationServer.translate(NEW_EN))
		a.equals(shown, String(EXPECTED[code]), "%s: the new name is translated as given" % code)
		a.is_true(shown.contains("AUDIT"), "%s: the sign's word is in it, as on the sign" % code)
	TranslationServer.set_locale("en")


func _test_the_hints_say_it(a) -> void:
	for code in ["en", "vi", "ja"]:
		var main = _boot(a, "user://saves_test_audit_name_%s_%d" % [code, Time.get_ticks_usec()])
		if main == null:
			continue
		if code != "en":
			main.settings.set_language(code)
		TranslationServer.set_locale(code)
		main._dismiss_title()
		var want: String = NEW_EN if code == "en" else String(EXPECTED[code])
		a.equals(String(main._anchor_name("cargo_terminal")), want, "%s: the hints name the fitting by the sign's word" % code)
		_cleanup(main)
	TranslationServer.set_locale("en")


func _test_the_story_is_untouched(a) -> void:
	var chapter := FileAccess.get_file_as_string("res://content/chapter_1.json")
	a.equals(chapter.count("Cargo terminal"), 3, "The story's own three mentions of the cargo terminal stand as written")


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.paused = false
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
