extends RefCounted

## Round 4's last group (docs/reviews/round4.md, group 8; R4-13 was done
## before it), each checked where the player meets it.
##
## R4-29  every duty ticked while the shift is still a step short of filing:
##        the list looked finished. A dim "not yet" line stands in for the
##        filing line until the shift can file.
## R4-30  the side-scene prompts named "the next klaxon cycle" and "the
##        midnight cull"; the scenes now open after the chain's last step,
##        as the bay shuts and the night's cull begins.
## R4-31  one form per name: "Dr Sofi Rask" (no full stop), "Cell 7", and a
##        board node titled as its card.
## R4-32  shift two dates itself against the lot that came up from Bay C.
## R4-33  the receipt's card claims only what the receipt shows; the line
##        naming his wife and two children stays (the founder approved it).
## R4-35  shift two's third conclusion is refuted in test_story_fair_play.

const Story := preload("res://tests/story_lookup.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	_test_names(a)
	var one := Story.load_json("res://content/chapter_1.json")
	var two := Story.load_json("res://content/chapter_2.json")

	a.equals(String(Story.interaction(one, "linger_mara").get("prompt", "")), "Stay with Mara while the bay is shut?",
		"R4-30: Mara's side scene fits its moment")
	a.equals(String(Story.interaction(two, "press_rask").get("prompt", "")), "Stay while Rask does the night's cull?",
		"R4-30: and so does Rask's")

	a.is_true(String((two.get("briefing", {}) as Dictionary).get("text", "")).contains("two weeks since the Bay C lot came up"),
		"R4-32: shift two dates itself")

	var card := String(Story.clue(one, "ilyan_receipt").get("body", ""))
	a.equals(card.contains("questioning"), false, "R4-33: the receipt's card does not say why his extension went")
	a.is_true(card.contains("the K-BLACK extension on his card was struck through"),
		"R4-33: it says what the card shows")
	var receipt := String(Story.interaction(one, "pull_berth_receipt").get("text", ""))
	a.is_true(receipt.contains("Three berths: his wife and two children."), "R4-33: the approved line stays")

	a.equals((two.get("reports", []) as Array).size(), 3, "R4-35: shift two offers three conclusions")

	_test_not_yet_line(a)


func _test_names(a) -> void:
	for path in Story.chapter_paths() + ["res://content/endings.json"]:
		var text := FileAccess.get_file_as_string(String(path))
		a.equals(text.contains("Dr. "), false, "R4-31: %s writes Dr without a full stop" % path)
		a.equals(text.to_lower().contains("cell seven"), false, "R4-31: %s writes Cell 7 in figures" % path)
	var script := FileAccess.get_file_as_string("res://tools/export_script.py")
	a.equals(script.contains("Dr. "), false, "R4-31: the script's header does too")
	for path in Story.chapter_paths():
		var chapter := Story.load_json(String(path))
		var titles := {}
		for entry in chapter.get("clues", []):
			titles[String((entry as Dictionary).get("id", ""))] = String((entry as Dictionary).get("title", ""))
		for entry in (chapter.get("board", {}) as Dictionary).get("nodes", []):
			var node: Dictionary = entry
			var evidence_id := String(node.get("evidence_id", ""))
			if evidence_id.is_empty():
				continue
			a.equals(String(node.get("label", "")), String(titles.get(evidence_id, "")),
				"R4-31: %s's board node %s is titled as its card" % [path.get_file(), String(node.get("id", ""))])


func _test_not_yet_line(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if tree == null or packed == null:
		a.is_true(false, "R4-29: Main should boot")
		return
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test("user://saves_test_r4_late_%d" % Time.get_ticks_usec())
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	_drain(main)
	for id in ["log_seal", "reconcile_manifest", "question_mara", "inspect_camera"]:
		main.commit_interaction(InteractionResult.from_content(main._find_interaction(id)))
		_drain(main)
	main._refresh_duty_panel()
	var lines: PackedStringArray = String(main.hud.duty_label.text).split("\n")
	a.equals(main.filing_ready(), false, "R4-29: every duty is ticked and filing is a step away")
	a.equals(lines[lines.size() - 1], main.hud.FILE_WAIT_LINE, "R4-29: the HUD says the report is not yet (got '%s')" % lines[lines.size() - 1])
	a.equals(main.hud.FILE_WAIT_LINE, "[ ] File the report — not yet", "R4-29: in those words, with an empty box")
	main.commit_interaction(InteractionResult.from_content(main._find_interaction("recover_audit")))
	_drain(main)
	main._refresh_duty_panel()
	lines = String(main.hud.duty_label.text).split("\n")
	a.equals(lines[lines.size() - 1], main.hud.FILE_LINE, "R4-29: and gives way to the filing line once it can file")
	a.equals(String(main.hud.duty_label.text).contains("not yet"), false, "R4-29: with no 'not yet' left")
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	tree.root.remove_child(main)
	main.free()


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
