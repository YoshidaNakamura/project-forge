extends RefCounted

## Coming back to a shift under way, where the player left it (teardown 85,
## fault 7; build 68).
##
## The stranger-eye review of build 64 came back to a shift with two actions
## spent and found the player at the room's door again, a walk away from
## where they had been working. A one-hour game is played in sittings. The
## brief: the save keeps where the player stands; CONTINUE puts them there;
## a stand that does not belong to the room is never used; a save without
## one (every save before build 68) loads as before.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]
const STAND := Vector2(200, 300)


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_escape_keeps_the_stand_and_continue_returns_to_it(a)
	_test_losing_focus_keeps_the_stand(a)
	_test_a_shift_with_nothing_done_starts_at_the_door(a)
	_test_a_stand_from_another_room_is_not_used(a)
	_test_a_malformed_stand_leaves_the_player_at_the_door(a)
	_test_a_save_without_a_stand_loads_as_before(a)


## Escape (the pause menu) saves where the player stands; the next launch's
## CONTINUE opens with the player there.
func _test_escape_keeps_the_stand_and_continue_returns_to_it(a) -> void:
	var save_root := "user://saves_test_resume_stand_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	_commit_first_action(main)
	_read_every_line(main)
	var door: Vector2 = _door(main)
	main.player.position = STAND
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	main._unhandled_input(escape)
	a.equals(main.pause_menu.visible, true, "Escape opens the pause menu")
	_shutdown(main)

	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	relaunched._dismiss_title()
	a.equals(relaunched.chapter.action_count, 1, "The shift comes back with its action spent")
	a.equals(relaunched.player.position, STAND, "CONTINUE puts the player where they stood")
	a.is_true(relaunched.player.position != door, "...not at the room's door")
	_cleanup(relaunched)


## The window losing focus - another tab, the page closed from the taskbar -
## saves where the player stands, as Escape does.
func _test_losing_focus_keeps_the_stand(a) -> void:
	var save_root := "user://saves_test_resume_stand_focus_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	_commit_first_action(main)
	_read_every_line(main)
	main.player.position = STAND
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var saved: Dictionary = main.saves.load_with_recovery()
	var stand: Dictionary = (saved.get("snapshot", {}) as Dictionary).get("player_at", {})
	a.equals(Vector2(float(stand.get("x", -1)), float(stand.get("y", -1))), STAND,
		"Losing focus saves where the player stands")
	_shutdown(main)
	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	relaunched._dismiss_title()
	a.equals(relaunched.player.position, STAND, "...and CONTINUE puts the player there")
	_cleanup(relaunched)


## A shift one with nothing done is not a record (R4-12): the next launch
## offers BEGIN SHIFT ONE and plays the briefing, so the player starts at the
## door, wherever they had walked to.
func _test_a_shift_with_nothing_done_starts_at_the_door(a) -> void:
	var save_root := "user://saves_test_resume_stand_r412_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	var door: Vector2 = _door(main)
	main.player.position = STAND
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_shutdown(main)
	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	a.equals(relaunched.chapter.action_count, 0, "Nothing was done in the shift")
	relaunched._dismiss_title()
	a.equals(relaunched.player.position, door, "A shift with nothing done starts at the door")
	_cleanup(relaunched)


func _test_a_stand_from_another_room_is_not_used(a) -> void:
	_relaunch_with_stand(a, {"room": "res://scenes/growth_ring.tscn", "x": STAND.x, "y": STAND.y},
		"A stand saved in another room leaves the player at this room's door")


func _test_a_malformed_stand_leaves_the_player_at_the_door(a) -> void:
	_relaunch_with_stand(a, {"room": "res://scenes/cargo_room.tscn", "x": "far", "y": NAN},
		"A malformed stand leaves the player at the door")
	_relaunch_with_stand(a, {"room": "res://scenes/cargo_room.tscn", "x": 5000.0, "y": 20.0},
		"A stand outside the room leaves the player at the door")


func _test_a_save_without_a_stand_loads_as_before(a) -> void:
	_relaunch_with_stand(a, null, "A save without a stand (before build 68) loads, the player at the door")


## A shift with one action spent, saved with `stand` in place of the real
## one (null: no stand at all), then launched again.
func _relaunch_with_stand(a, stand, message: String) -> void:
	var save_root := "user://saves_test_resume_stand_x_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	_commit_first_action(main)
	_read_every_line(main)
	var door: Vector2 = _door(main)
	var snapshot: Dictionary = main.make_snapshot()
	if stand == null:
		snapshot.erase("player_at")
	else:
		snapshot["player_at"] = stand
	var written: Dictionary = main.saves.save_stable(snapshot)
	a.is_true(written.get("ok", false), "The test save is written")
	_shutdown(main)
	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	relaunched._dismiss_title()
	a.equals(relaunched.chapter.action_count, 1, "%s: the shift loads with its action spent" % message)
	a.equals(relaunched.player.position, door, message)
	_cleanup(relaunched)


## Where a fresh room puts the player.
func _door(main) -> Vector2:
	var packed: PackedScene = load(String(main.content.get("room_scene", "")))
	var room: Node = packed.instantiate()
	var at: Vector2 = (room.get_node("Player") as Node2D).position
	room.free()
	return at


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _shutdown(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	_shutdown(main)


func _read_every_line(main) -> void:
	for _i in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _commit_first_action(main) -> void:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if not bool(action.get("advances_time", false)):
			continue
		if not main.interaction.conditions_met(action, main.chapter.flags):
			continue
		main.commit_interaction(InteractionResult.from_content(action))
		return
