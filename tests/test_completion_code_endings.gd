extends RefCounted

## Lô 34 fix 4 (hidden, written before any fix, 17/11/2026, from Game Lab's
## message to the lead): the code a player gets at the end says which of the
## four endings they reached. main._on_final_choice resolves the door with
## EndingResolver.resolve - "id" is the ending (obedience, scapegoat, ruin,
## redirect), "choice" the door, per content/endings.json "mapping" - and
## makes the code. The code's ending field holds the DOOR: CompletionCode.
## ENDINGS and tools/check_completion_code.py's table are choice ids, and
## decode returns one. Through 085c4ab main passed the ending id, which that
## table does not hold, and encode() fell back to index 0.
##
## Driven the way a run ends: boot Main, a record whose three conclusions are
## all true (every door open), main._on_final_choice(door); then the code
## Main made is decoded. With LO34_CODES_OUT set (lô 34's shell gate), one
## "door code" line per ending is written there for the Python checker.

const CompletionCode := preload("res://scripts/app/completion_code.gd")
const AUDIO_PLAYERS := ["TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
const ENDINGS_PATH := "res://content/endings.json"


func run(a) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ENDINGS_PATH))
	a.is_true(typeof(data) == TYPE_DICTIONARY, "content/endings.json loads")
	if typeof(data) != TYPE_DICTIONARY:
		return
	var mapping: Dictionary = (data as Dictionary).get("mapping", {})
	a.equals(mapping.size(), 4, "four doors map to four endings")
	var lines := PackedStringArray()
	for door in mapping.keys():
		var main = _boot("user://saves_test_code_endings_%d" % Time.get_ticks_usec())
		main._dismiss_title()
		main._dialogue_queue.clear()
		if main.dialogue != null:
			main.dialogue.dismiss()
		main.pillars = [
			{"chapter_id": "chapter_1", "hypothesis": "x", "is_canonical": true},
			{"chapter_id": "chapter_2", "hypothesis": "y", "is_canonical": true},
			{"chapter_id": "chapter_3", "hypothesis": "z", "is_canonical": true},
		]
		main._on_final_choice(String(door))
		var at := "%s -> %s" % [door, mapping[door]]
		a.equals(String(main._ending.get("id", "")), String(mapping[door]), "%s: the run reaches its ending" % at)
		var code := String(main._completion_code)
		a.is_true(code.begins_with("FRG-"), "%s: the run ends with a completion code ('%s')" % [at, code])
		var back: Dictionary = CompletionCode.decode(code)
		a.is_true(bool(back.get("ok", false)), "%s: the code checks" % at)
		a.equals(String(back.get("ending", "")), String(door), "%s: the code %s names the door that led there" % [at, code])
		a.equals(int(back.get("true_count", -1)), 3, "%s: three true conclusions" % at)
		a.equals(String(main.stored_completion_code()), code, "%s: the same code is kept with progress" % at)
		lines.append("%s %s" % [door, code])
		_cleanup(main)
	var out := OS.get_environment("LO34_CODES_OUT")
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		if file != null:
			file.store_string("\n".join(lines) + "\n")
			file.close()


func _boot(root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(root)
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.progress != null:
		main.progress.clear()
	if main.settings != null:
		main.settings.clear()
	main._set_paused(false)
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()
