extends SceneTree

## Photographs every frame of the intro cutscene (T1, 10/12/2026) in the real
## game, for Minh to look at: Main boots as a fresh first run, the title is
## dismissed, the intro comes up, and each frame is held still at its middle
## (caption up, flicker over) and saved as a PNG.
##
## Run on a machine with a screen (not headless: the headless renderer draws
## nothing), from the repo folder:
##   godot --path . --script res://tools/capture_intro.gd
##   godot --path . --script res://tools/capture_intro.gd -- --lang=vi
##   godot --path . --script res://tools/capture_intro.gd -- --all-langs
##   add --steady for the steady-motion look (no flicker, pan or noise).
## Writes build/intro/<lang>/intro_<n>_<id>.png (640x360, the game's own
## pixels) and prints one `INTRO_SHOT <path>` per frame, then
## `INTRO_CAPTURE DONE: <k> shots` (exit 0) or `INTRO_CAPTURE FAILED: <why>`
## (exit 1). It touches no save or setting of the player's: Main runs under
## configure_for_test with a throwaway root.

const Settings := preload("res://scripts/app/settings_service.gd")
const Intro := preload("res://scripts/ui/intro_cutscene.gd")
const CANVAS := Vector2i(640, 360)
const LANGS := ["en", "de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const OUT_DIR := "res://build/intro"
const SAVE_ROOT := "user://saves_capture_intro"

var main: Node = null
var _steady := false


func _initialize() -> void:
	# A stray key or click in this window would skip the intro mid-capture.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(CANVAS)
	root.content_scale_size = CANVAS
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var langs: Array[String] = ["en"]
	for arg in OS.get_cmdline_user_args():
		var text := String(arg)
		if text == "--all-langs":
			langs.assign(LANGS)
		elif text.begins_with("--lang="):
			var code := text.trim_prefix("--lang=")
			if not LANGS.has(code):
				print("INTRO_CAPTURE FAILED: unknown language %s (one of %s)" % [code, ", ".join(LANGS)])
				quit(1)
				return
			langs = [code]
		elif text == "--steady":
			_steady = true
	_run(langs)


func _run(langs: Array[String]) -> void:
	var shots := 0
	for lang in langs:
		var why: String = await _capture_language(lang)
		if why.begins_with("FAIL:"):
			print("INTRO_CAPTURE FAILED: %s" % why.trim_prefix("FAIL:"))
			_teardown()
			quit(1)
			return
		shots += int(why)
		_teardown()
	print("INTRO_CAPTURE DONE: %d shots" % shots)
	quit(0)


func _capture_language(lang: String) -> String:
	Settings.opening_forced = 1
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		return "FAIL:scenes/main.tscn did not load"
	main = packed.instantiate()
	main.call("configure_for_test", SAVE_ROOT)
	main.set("intro_cutscene", true)
	var settings: Variant = main.get("settings")
	if settings != null:
		settings.call("set_language", lang)
		settings.call("set_intro_seen", false)
		# Main reads the motion setting when the room opens; set it there.
		settings.call("set_steady_camera", _steady)
		settings.call("save_settings")
	var saves: Variant = main.get("saves")
	if saves != null:
		saves.call("clear_saves")
	root.add_child(main)
	if (main.get("content") as Dictionary).is_empty():
		main.call("boot")
	await process_frame
	main.call("_dismiss_title")
	if not bool(main.call("intro_up")):
		return "FAIL:the intro is not up after the title (%s)" % lang
	var intro: Control = main.get("intro")
	intro.set_process(false)
	intro.set_process_input(false)
	var dir := "%s/%s" % [OUT_DIR, lang]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var count := 0
	for i in Intro.FRAMES.size():
		intro.call("seek_frame", i)
		for _f in 4:
			await process_frame
		var image := _grab()
		if image == null:
			return "FAIL:no viewport image (%s frame %d)" % [lang, i]
		var path := "%s/intro_%d_%s.png" % [dir, i + 1, String(Intro.FRAMES[i]["id"])]
		var error := image.save_png(ProjectSettings.globalize_path(path))
		if error != OK:
			return "FAIL:could not write %s" % path
		print("INTRO_SHOT %s" % ProjectSettings.globalize_path(path))
		count += 1
	return str(count)


func _grab() -> Image:
	var texture := root.get_texture()
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null:
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image


func _teardown() -> void:
	Settings.opening_forced = -1
	if main == null or not is_instance_valid(main):
		return
	var settings: Variant = main.get("settings")
	if settings != null and settings.has_method("clear"):
		settings.call("clear")
	var saves: Variant = main.get("saves")
	if saves != null and saves.has_method("clear_saves"):
		saves.call("clear_saves")
	if main.get_parent() == root:
		root.remove_child(main)
	main.free()
	main = null
