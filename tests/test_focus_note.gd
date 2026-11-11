extends RefCounted

## A web game that has lost the keyboard says so (fault sweep 11/11: the
## button-masher run on the web build 73).
##
## On the web the canvas takes keys only while it has the focus. A click on
## the page around the frame, or on another window, takes it away, and the
## game then ignored every key with nothing on screen to say why - the title
## carries the line "Keys do nothing? Click inside the game once.", but only
## the title, and only until the first press. The brief: while the canvas is
## without the focus, on the web only, that same line stands over whatever
## is up; it goes when the focus comes back. No new words.

const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const AUDIO_PLAYERS := ["TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
const CODES := ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const SCREEN := Rect2(0, 0, 640, 360)


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_focus_note_%d" % Time.get_ticks_usec())
	if main == null:
		return
	a.is_true("focus_note_on_web" in main, "Main says whether it is the web's focus it watches")
	for method in ["focus_note_visible", "focus_note_text", "focus_note_rect"]:
		a.is_true(main.has_method(method), "Main answers %s()" % method)
	if not "focus_note_on_web" in main or not main.has_method("focus_note_visible") \
			or not main.has_method("focus_note_text") or not main.has_method("focus_note_rect"):
		_cleanup(main)
		return
	a.equals(bool(main.focus_note_on_web), false, "Off the web the flag is down (the harness is a desktop)")
	a.equals(bool(main.focus_note_visible()), false, "Nothing shows at boot")

	# A desktop window that loses the focus is the player's own doing: no line.
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	a.equals(bool(main.focus_note_visible()), false, "Off the web, losing the focus shows nothing")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)

	main.focus_note_on_web = true
	var want := String(TranslationServer.translate(LanguagePicker.WEB_NOTE))
	# On the title.
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	a.equals(bool(main.focus_note_visible()), true, "On the web, the canvas losing the focus shows the line")
	a.equals(String(main.focus_note_text()), want, "...the title's own words, no new ones")
	# The game's own face, the one every canvas draws with (the project
	# theme's, with its Chinese and Japanese fallbacks) - not the engine's
	# default font, which the web export has no glyphs behind.
	var plate: Node = main.get_node_or_null("FocusNote/Plate")
	a.is_true(plate != null and "font" in plate, "The line's plate is FocusNote/Plate and says which font it draws with")
	if plate != null and "font" in plate:
		var game_font: Font = (main.hud.get_node("HudCanvas") as Control).get_theme_default_font()
		a.is_true(plate.font == game_font, "The line is drawn in the game's own face (%s, got %s)" % [
			game_font.resource_path if game_font != null else "none",
			(plate.font as Font).resource_path if plate.font != null else "none"])
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	a.equals(bool(main.focus_note_visible()), false, "The focus coming back takes it away")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	a.equals(bool(main.focus_note_visible()), true, "The application losing the focus shows it too")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	a.equals(bool(main.focus_note_visible()), false, "and its return takes it away")

	# In the room, over a dialogue line, over the board, and paused.
	main._dismiss_title()
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	a.equals(bool(main.focus_note_visible()), true, "It shows over a line of dialogue")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_read_every_line(main)
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	a.equals(bool(main.focus_note_visible()), true, "It shows in the room")
	var actions := int(main.chapter.action_count)
	a.is_true(not main._is_modal_ui_open(), "...and opens nothing: the room is still free")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	main.board_ui.show()
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	a.equals(bool(main.focus_note_visible()), true, "It shows over the board")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	main.board_ui.hide()
	main._unhandled_input(_escape())
	a.is_true(main.pause_menu.visible, "ESC pauses")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	a.equals(bool(main.focus_note_visible()), true, "It shows over the pause menu, with the tree stopped")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	a.equals(bool(main.focus_note_visible()), false, "and goes with the tree still stopped")
	a.is_true(main.pause_menu.visible, "The pause menu is as it was")
	main.pause_menu.close()
	main._set_paused(false)
	a.equals(int(main.chapter.action_count), actions, "None of it spent an action")

	# Every language: the line in that language, whole on the screen.
	for code in CODES:
		TranslationServer.set_locale(code)
		main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		var shown := String(main.focus_note_text())
		a.equals(shown, String(TranslationServer.translate(LanguagePicker.WEB_NOTE)), "[%s] The line is in the language" % code)
		var rect: Rect2 = main.focus_note_rect()
		a.is_true(rect.has_area() and SCREEN.grow(-2.0).encloses(rect), "[%s] It lies on the screen (%s)" % [code, rect])
		a.is_true(rect.size.y >= 12.0 and rect.size.y <= 40.0, "[%s] One line tall (%s)" % [code, rect])
		main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	TranslationServer.set_locale("en")
	_cleanup(main)


func _escape() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event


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
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _read_every_line(main) -> void:
	for _i in 16:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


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
