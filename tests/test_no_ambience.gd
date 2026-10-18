extends RefCounted

## The room ambience beds are gone (the founder's first play-test, 18/10/2026:
## the constant hiss was far too loud). Nothing may bring them back by the
## side door: no player in the main scene or a room plays on an Ambience bus,
## no chapter names an ambience track or a room-sound caption, the mixer has
## no Ambience bus, and an older settings file that still holds an Ambience
## volume loads without complaint and is simply not read.

const SettingsService := preload("res://scripts/app/settings_service.gd")

const SCENES := [
	"res://scenes/main.tscn",
	"res://scenes/cargo_room.tscn",
	"res://scenes/growth_ring.tscn",
	"res://scenes/holding_row.tscn",
]


func run(a) -> void:
	_test_no_player_on_an_ambience_bus(a)
	_test_no_chapter_carries_ambience(a)
	_test_no_ambience_bus_or_row(a)
	_test_old_settings_with_ambience_load(a)
	_test_no_stale_room_caption(a)


## The HUD's caption label carried a room-sound line as its authored text;
## with the beds gone nothing replaced it, so the label showed a sound that
## is not there, in English, on every room (found on the Vietnamese check,
## 18/10). It starts empty.
func _test_no_stale_room_caption(a) -> void:
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	var caption := hud.get_node_or_null("CaptionLabel") as Label
	a.is_true(caption != null, "The HUD has its caption label")
	if caption != null:
		a.equals(caption.text, "", "The caption label starts empty, not with a room sound")
	hud.free()


func _test_no_player_on_an_ambience_bus(a) -> void:
	var scenes: Array = SCENES.duplicate()
	for chapter_path in _chapter_paths():
		var room := String(_chapter(chapter_path).get("room_scene", ""))
		if not room.is_empty() and not scenes.has(room):
			scenes.append(room)
	for path in scenes:
		var packed := load(path) as PackedScene
		a.is_true(packed != null, "scene loads: %s" % path)
		if packed == null:
			continue
		var root := packed.instantiate()
		var players := 0
		for node in _walk(root):
			if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
				players += 1
				a.is_true(
					String(node.get("bus")) != "Ambience",
					"%s: %s plays on the Ambience bus" % [path, root.get_path_to(node)]
				)
		if path == "res://scenes/main.tscn":
			a.is_true(players > 0, "main scene still has its music and cue players")
			a.is_true(root.get_node_or_null("CargoAmbience") == null, "main scene has no CargoAmbience player")
		root.free()


func _test_no_chapter_carries_ambience(a) -> void:
	var paths := _chapter_paths()
	a.is_true(paths.size() >= 3, "chapters listed (found %d)" % paths.size())
	for path in paths:
		var chapter := _chapter(path)
		a.is_true(not chapter.is_empty(), "chapter parses: %s" % path)
		a.is_true(not chapter.has("ambience_audio"), "%s carries no ambience_audio" % path)
		a.is_true(not chapter.has("ambience_caption"), "%s carries no room-sound caption" % path)
		var loaded: Dictionary = ContentLoader.load_chapter(path)
		a.is_true(loaded.get("ok", false), "%s loads without ambience: %s" % [path, str(loaded.get("error", ""))])
	var captions: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://content/copy/accessibility_captions.json")
	)
	a.is_true(captions is Dictionary and not (captions as Dictionary).has("cargo_ambience"),
		"the caption table has no room-sound caption")


func _test_no_ambience_bus_or_row(a) -> void:
	a.equals(AudioServer.get_bus_index("Ambience"), -1, "the mixer has no Ambience bus")
	for bus in ["Master", "Music", "SFX"]:
		a.is_true(AudioServer.get_bus_index(bus) >= 0, "the mixer keeps its %s bus" % bus)
	var buses: Array = []
	for entry in SettingsService.BUSES:
		buses.append(String(entry["bus"]))
	a.equals(buses, ["Master", "Music", "SFX"], "settings offer a volume for each channel there is")
	var notes: Dictionary = preload("res://scripts/ui/pause_menu.gd").ROW_NOTES
	a.is_true(not notes.has("Ambience"), "the pause menu has no AMBIENCE row")


func _test_old_settings_with_ambience_load(a) -> void:
	var path := "user://settings_test_old_ambience_%d.json" % Time.get_ticks_usec()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"volumes": {"Master": 0.7, "Ambience": 0.3, "Music": 0.5, "SFX": 0.9}}))
	file.close()
	var settings := SettingsService.new(path)
	var loaded: Dictionary = settings.load_settings()
	a.is_true(loaded.get("ok", false), "an old settings file with an Ambience volume loads: %s" % str(loaded.get("error", "")))
	a.equals(settings.volume("Music"), 0.5, "the old file's Music volume still reads")
	a.equals(settings.volume("SFX"), 0.9, "the old file's SFX volume still reads")
	DirAccess.remove_absolute(path)


func _chapter_paths() -> Array:
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/chapters.json"))
	if not listed is Dictionary:
		return []
	return (listed as Dictionary).get("chapters", [])


func _chapter(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _walk(node: Node) -> Array:
	var out: Array = [node]
	for child in node.get_children():
		out.append_array(_walk(child))
	return out
