extends RefCounted

## Keys and clicks as a player sends them. An input hunt that sent real
## events through the viewport found (QA, 21/10): a click on the title's BEGIN did nothing (the title's own Controls
## caught it); one click on the first-launch picker - the click a web player
## gives a canvas to focus it - chose whatever language was under the
## pointer; ESC on the title opened nothing, though the friends' kit says it
## leads to LANGUAGE; ESC on a typing line threw the line away unseen; E
## pressed under a chapter card dismissed the briefing nobody had read;
## keypad ENTER did nothing; and the captions stayed in the old language
## after a switch. The suite runs before the tree does, so it cannot push
## events through the viewport: it checks that no Control on those screens
## takes the mouse (the cause of the dead clicks), and hands the keys to the
## handlers that take them. tools/playtest_run.gd and a live probe cover the
## real dispatch.

const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const AUDIO_PLAYERS := [
	"MusicBed", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_keypad_enter(a)
	_test_picker_click_selects_first(a, tree)
	_test_title_click_begins(a, tree)
	_test_title_esc_opens_settings(a, tree)
	_test_esc_finishes_a_typing_line(a, tree)
	_test_captions_follow_language(a, tree)


func _test_keypad_enter(a) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_KP_ENTER
	key.pressed = true
	a.is_true(InputMap.event_is_action(key, "ui_accept"), "Keypad ENTER is ENTER")


func _test_picker_click_selects_first(a, tree: SceneTree) -> void:
	var picker = LanguagePicker.new()
	tree.root.add_child(picker)
	var languages := [
		{"code": "en", "name": "English"}, {"code": "vi", "name": "Tiếng Việt"},
		{"code": "es", "name": "Español"}, {"code": "fr", "name": "Français"},
	]
	picker.configure(languages, "vi")
	var chosen := []
	picker.chosen.connect(func(code: String) -> void: chosen.append(code))
	var point := _point_on_row(picker, 3)
	a.is_true(point.x >= 0.0, "The picker has a row to click")
	picker._unhandled_input(_motion(point))
	a.equals(picker.selected, 1, "Hovering a row does not move the choice")
	for event in _click_events(point):
		picker._unhandled_input(event)
	a.equals(chosen.size(), 0, "One click on a row - the click that focuses a web canvas - chooses nothing")
	a.equals(picker.selected, 3, "It moves the choice to that row")
	for event in _click_events(point):
		picker._unhandled_input(event)
	a.equals(chosen, ["fr"], "A click on the chosen row confirms it")
	if picker.get_parent() != null:
		picker.get_parent().remove_child(picker)
	picker.free()


func _test_title_click_begins(a, tree: SceneTree) -> void:
	var main = _boot(a, tree, "user://saves_test_input_title_%d" % Time.get_ticks_usec())
	if main == null:
		return
	a.is_true(main.title_screen.visible, "The title is up")
	for screen in [main.title_screen, main.dialogue]:
		var stopping := _mouse_stoppers(screen)
		a.is_true(stopping.is_empty(),
			"No Control on %s takes the mouse before Main can (found: %s)" % [screen.name, ", ".join(stopping)])
	var point := _point_on_row(main.title_screen, 0)
	a.is_true(point.x >= 0.0, "The title has a first row to click")
	for event in _click_events(point):
		main._unhandled_input(event)
	a.is_true(not main.title_screen.visible, "A click on the title's first row begins the shift")
	_cleanup(main)


func _test_title_esc_opens_settings(a, tree: SceneTree) -> void:
	var main = _boot(a, tree, "user://saves_test_input_titleesc_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._unhandled_input(_key_event(KEY_ESCAPE))
	a.is_true(main.pause_menu.visible and bool(main.pause_menu.from_title),
		"ESC on the title opens the settings, where LANGUAGE is")
	if main.pause_menu.visible:
		main.pause_menu.close()
	main._set_paused(false)
	_cleanup(main)


func _test_esc_finishes_a_typing_line(a, tree: SceneTree) -> void:
	var main = _boot(a, tree, "user://saves_test_input_esc_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var speaker := String(main.dialogue.speaker_label.text)
	a.is_true(main.dialogue.visible and main.dialogue.is_revealing(), "The briefing is typing")
	main.dialogue._unhandled_input(_key_event(KEY_ESCAPE))
	a.is_true(main.dialogue.visible and String(main.dialogue.speaker_label.text) == speaker,
		"ESC on a typing line does not throw it away unseen")
	a.is_true(not main.dialogue.is_revealing(), "It shows the whole line, as ENTER does")
	_cleanup(main)


func _test_captions_follow_language(a, tree: SceneTree) -> void:
	var probe = SettingsService.new("user://input_caption_probe_%d.json" % Time.get_ticks_usec())
	if not probe.available_codes().has("vi"):
		return
	var main = _boot(a, tree, "user://saves_test_input_caption_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var english: String = main._caption_text("alarm_state")
	main.settings.set_language("vi")
	main._on_language_changed()
	a.is_true(main._caption_text("alarm_state") != english,
		"A caption is read in the language chosen mid-run (was '%s')" % english)
	main.settings.set_language("en")
	_cleanup(main)


# --- the player's hands ------------------------------------------------------

func _point_on_row(node, row: int) -> Vector2:
	for y in range(0, 360):
		for x in [96, 160, 240, 320]:
			var p := Vector2(x, y)
			if node.row_at(p) == row:
				return p
	return Vector2(-1, -1)


func _motion(point: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	return motion


func _click_events(point: Vector2) -> Array:
	var events := []
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = point
		click.global_position = point
		events.append(click)
	return events


func _key_event(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


## Every visible Control under `screen` whose mouse filter would stop a click
## before it reaches the unhandled input that answers it.
func _mouse_stoppers(screen: Node) -> Array:
	var found := []
	var stack: Array = [screen]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		var control := node as Control
		if control != null and control.mouse_filter == Control.MOUSE_FILTER_STOP:
			found.append(String(screen.get_path_to(control)))
	return found


func _boot(a, tree: SceneTree, save_root: String):
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null and player_name != "MusicBed" and player_name != "TensionBed":
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	a.is_true(main.title_screen != null, "Main boots to its title")
	return main


func _cleanup(main) -> void:
	main._set_paused(false)
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null:
		main.settings.clear()
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
