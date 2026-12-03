extends SceneTree

## The walkability audit: can a player physically play every chapter?
##
## Every other test drives the rules through method calls. This one boots the
## real game in a real window and WALKS - held WASD injected through
## Input.parse_input_event, the same door OS keyboards come through - to every
## interaction anchor in every chapter, with real physics and real collision.
##
## Navigation is honest: a BFS over the room's actual collision space (the
## player's own capsule, shape-queried against the wall layer) plans a path,
## and the walker follows it on held keys. So a STUCK verdict means the level
## geometry, not the prober, kept the player out - the class of bug no rules
## test can see: anchors walled off, probes that never overlap the aisle.
##
## An anchor counts as reached only when the player's own probe reports it
## (nearby_targets) and the HUD hint line says what E would do.
##
## Run:  godot --path . --script res://tools/playtest_walk.gd
##       add `-- --opening` to pin the opening on and end it as ENTER does.
## Falsify: WALK_FALSIFY=1 zeroes the player's speed; every anchor must STUCK.

const TrialSwitch := preload("res://scripts/app/settings_service.gd")
const SAVE_ROOT := "user://saves_playtest_walk"
const CHAPTERS := [
	"res://content/chapter_1.json",
	"res://content/chapter_2.json",
	"res://content/chapter_3.json",
]
const CELL := 8
const GRID_W := 80  # 640 / CELL
const GRID_H := 45  # 360 / CELL
# Real seconds of walking allowed per anchor before it counts as unreachable.
const ANCHOR_TIMEOUT := 30.0

var main
var _chapter := 0
var _anchors: Array = []
var _anchor_index := 0
var _elapsed := 0.0
var _held: Dictionary = {}
var _failures: Array[String] = []
var _reached := 0
## `-- --opening`: the opening is pinned on (batch 85); how many boots showed it.
var _opening := false
var _opening_seen := 0
var _booted := false
var _settle := 0
var _walkable: Array = []
var _path: Array = []  # Vector2 waypoints, first is next
var _planned := false
var _waypoint_stall := 0
var _best_waypoint_distance := INF


func _initialize() -> void:
	# Parked in the screen's far corner with no focus: renders fully, stays out
	# of the way of whoever is working at this machine (founder's request).
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_opening = OS.get_cmdline_user_args().has("--opening")
	if _opening:
		TrialSwitch.opening_forced = 1


func _process(_delta: float) -> bool:
	if not _booted:
		if _chapter >= CHAPTERS.size():
			return _finish()
		_boot_chapter(CHAPTERS[_chapter])
		_booted = true
		_settle = 0
		return false
	# Let the room spawn and the boot dialogue open before driving keys.
	if _settle < 10:
		_settle += 1
		return false
	if main.dialogue != null and main.dialogue.visible:
		_tap_enter()
		return false
	if _anchor_index >= _anchors.size():
		_teardown()
		_chapter += 1
		_booted = false
		return false
	if _walkable.is_empty():
		_scan_walkable()
		return false
	_walk_frame()
	return false


# --- walking ----------------------------------------------------------------

func _walk_frame() -> void:
	var anchor: Dictionary = _anchors[_anchor_index]
	var target_id: String = anchor["id"]
	_elapsed += 1.0 / 60.0

	if main.player.nearby_targets.has(target_id):
		var hint := ""
		if main.hud != null and main.hud.target_hint != null:
			hint = String(main.hud.target_hint.text)
		if hint.strip_edges().is_empty():
			_failures.append("ch%d %s reached but the hint line is empty" % [_chapter + 1, target_id])
			print("WALK ch%d %-22s REACHED but NO HINT" % [_chapter + 1, target_id])
		else:
			_reached += 1
			print("WALK ch%d %-22s REACHED %5.1fs  hint: %s" % [
				_chapter + 1, target_id, _elapsed, hint.replace("\n", " / ")
			])
		_next_anchor()
		return

	if not _planned:
		_path = _plan_path(main.player.global_position, anchor["position"])
		_planned = true
		if _path.is_empty():
			_failures.append("ch%d %s has no walkable path from spawn" % [_chapter + 1, target_id])
			print("WALK ch%d %-22s NO PATH through collision space" % [_chapter + 1, target_id])
			_next_anchor()
			return

	if _elapsed > ANCHOR_TIMEOUT:
		var distance: float = main.player.global_position.distance_to(anchor["position"])
		_failures.append("ch%d %s not reached on a planned path, stopped %.0fpx away" % [
			_chapter + 1, target_id, distance
		])
		print("WALK ch%d %-22s STUCK after %.0fs at %.0fpx  player=%s path_left=%d head=%s" % [
			_chapter + 1, target_id, ANCHOR_TIMEOUT, distance,
			str(main.player.global_position.round()), _path.size(),
			str(_path[0].round()) if not _path.is_empty() else "-",
		])
		_forensics(main.player.global_position)
		var texture := root.get_texture()
		if texture != null and texture.get_image() != null:
			var shot := "res://build/screenshots/walk_fail_ch%d_%s.png" % [_chapter + 1, target_id]
			texture.get_image().save_png(shot)
			print("WALK shot " + shot)
		_next_anchor()
		return

	# Follow the plan exactly, cell by cell. The BFS chain is 4-connected, so
	# holding course onto the head waypoint before taking the next one never
	# cuts a corner the capsule cannot actually round.
	var here: Vector2 = main.player.global_position
	while not _path.is_empty() and here.distance_to(_path[0]) < 5.0:
		_path.pop_front()
		_waypoint_stall = 0
		_best_waypoint_distance = INF
	if _path.is_empty():
		# End of plan without probe contact yet: nudge straight at the anchor,
		# the probe reaches 20px past the body.
		_steer(anchor["position"] - here)
		return
	# A follower pinned on a corner stops making progress; plan again from
	# where it actually stands instead of pushing into the same wall.
	var waypoint_distance: float = here.distance_to(_path[0])
	if waypoint_distance < _best_waypoint_distance - 0.5:
		_best_waypoint_distance = waypoint_distance
		_waypoint_stall = 0
	else:
		_waypoint_stall += 1
		if _waypoint_stall == 60:
			print("WALK live: vel=%s W=%s A=%s S=%s D=%s controls=%s test_up=%s pos=%s" % [
				str(main.player.velocity),
				Input.is_action_pressed("move_up"), Input.is_action_pressed("move_left"),
				Input.is_action_pressed("move_down"), Input.is_action_pressed("move_right"),
				main.player.controls_enabled,
				main.player.test_move(main.player.global_transform, Vector2(0, -4)),
				str(main.player.global_position),
			])
		if _waypoint_stall > 90:
			_path = _plan_path(here, anchor["position"])
			_waypoint_stall = 0
			_best_waypoint_distance = INF
			return
	_steer(_path[0] - here)


func _steer(direction: Vector2) -> void:
	_set_key(KEY_A, direction.x < -2.0)
	_set_key(KEY_D, direction.x > 2.0)
	_set_key(KEY_W, direction.y < -2.0)
	_set_key(KEY_S, direction.y > 2.0)


func _next_anchor() -> void:
	_release_all()
	_anchor_index += 1
	_elapsed = 0.0
	_planned = false
	_path = []
	_waypoint_stall = 0
	_best_waypoint_distance = INF


# --- path planning over real collision --------------------------------------

## Shape-query the player's capsule at every grid cell; a cell is walkable if
## the capsule fits there without touching the wall layer.
func _scan_walkable() -> void:
	var space: PhysicsDirectSpaceState2D = main.player.get_world_2d().direct_space_state
	var shape := CapsuleShape2D.new()
	shape.radius = 5.0
	shape.height = 12.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [main.player.get_rid()]
	_walkable.resize(GRID_H)
	for gy in GRID_H:
		var row: Array = []
		row.resize(GRID_W)
		for gx in GRID_W:
			query.transform = Transform2D(0.0, Vector2(gx * CELL + CELL / 2.0, gy * CELL + CELL / 2.0))
			row[gx] = space.intersect_shape(query, 1).is_empty()
		_walkable[gy] = row
	var open := 0
	for gy in GRID_H:
		for gx in GRID_W:
			if _walkable[gy][gx]:
				open += 1
	print("WALK ch%d grid: %d/%d cells walkable" % [_chapter + 1, open, GRID_W * GRID_H])


func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i(clampi(int(point.x) / CELL, 0, GRID_W - 1), clampi(int(point.y) / CELL, 0, GRID_H - 1))


## BFS from the player's cell toward the cell nearest the anchor; the goal is
## any walkable cell within probe range (24px) of the anchor point.
func _plan_path(from: Vector2, to: Vector2) -> Array:
	var start := _nearest_walkable(_cell_of(from))
	if start.x < 0:
		return []
	var came := {}
	var queue: Array[Vector2i] = [start]
	came[start] = start
	var goal := Vector2i(-1, -1)
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var center := Vector2(cell.x * CELL + CELL / 2.0, cell.y * CELL + CELL / 2.0)
		if center.distance_to(to) <= 24.0:
			goal = cell
			break
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + step
			if next.x < 0 or next.y < 0 or next.x >= GRID_W or next.y >= GRID_H:
				continue
			if came.has(next) or not _walkable[next.y][next.x]:
				continue
			came[next] = cell
			queue.append(next)
	if goal.x < 0:
		return []
	var waypoints: Array = []
	var walk := goal
	while walk != start:
		waypoints.push_front(Vector2(walk.x * CELL + CELL / 2.0, walk.y * CELL + CELL / 2.0))
		walk = came[walk]
	return waypoints


## The spawn point itself may sit between cells; find the closest cell the
## capsule fits in so BFS has a legal start.
func _nearest_walkable(cell: Vector2i) -> Vector2i:
	for radius in 6:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var probe := cell + Vector2i(dx, dy)
				if probe.x < 0 or probe.y < 0 or probe.x >= GRID_W or probe.y >= GRID_H:
					continue
				if _walkable[probe.y][probe.x]:
					return probe
	return Vector2i(-1, -1)


# --- real input -------------------------------------------------------------

## Held keys are re-asserted every frame (echo presses) rather than sent once:
## a window focus change makes Godot release all pressed input, and a one-shot
## sender that believes its own bookkeeping strands the walker mid-aisle.
func _set_key(physical: Key, down: bool) -> void:
	var was := bool(_held.get(physical, false))
	if not was and not down:
		return
	_held[physical] = down
	var event := InputEventKey.new()
	event.physical_keycode = physical
	event.pressed = down
	event.echo = was and down
	Input.parse_input_event(event)


func _release_all() -> void:
	for physical in _held.keys():
		if _held[physical]:
			_set_key(physical, false)


func _tap_enter() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = pressed
		Input.parse_input_event(event)


# --- lifecycle --------------------------------------------------------------

func _boot_chapter(chapter_path: String) -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	main.configure_for_test(SAVE_ROOT)
	main.saves.clear_saves()
	var pinned: Array[String] = [chapter_path]
	main.chapter_paths = pinned
	main.chapter_path = chapter_path
	root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	# `-- --opening` (batch 85): the opening is pinned on and ended as a
	# player's ENTER ends it, so the audit walks the room a new player gets.
	if _opening:
		if main.has_method("opening_up") and main.opening_up():
			_opening_seen += 1
			main.skip_opening()
		if main.has_method("opening_up") and main.opening_up():
			_failures.append("%s: the opening scene did not end on skip" % chapter_path)
	if OS.get_environment("WALK_FALSIFY") == "1":
		main.player.speed = 0.0
	_anchors = []
	_anchor_index = 0
	_elapsed = 0.0
	_planned = false
	_path = []
	_walkable = []
	var anchors: Node = null
	if main.room != null and main.room.get_child_count() > 0:
		anchors = main.room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		_failures.append("ch%d has no InteractionAnchors" % (_chapter + 1))
		return
	for anchor in anchors.get_children():
		if anchor.has_meta("target_id"):
			_anchors.append({
				"id": String(anchor.get_meta("target_id")),
				"position": (anchor as Node2D).global_position,
			})
	print("WALK ch%d: %d anchors from %s" % [_chapter + 1, _anchors.size(), chapter_path])


func _teardown() -> void:
	_release_all()
	if main == null:
		return
	if main.saves != null:
		main.saves.clear_saves()
	if main.get_parent() == root:
		root.remove_child(main)
	main.free()
	main = null


func _finish() -> bool:
	if _opening and _opening_seen == 0:
		_failures.append("--opening was given and no boot showed the opening scene")
	if _failures.is_empty():
		print("WALK_AUDIT PASSED: %d anchors reached on real keys" % _reached)
	else:
		for failure in _failures:
			print("WALK_FAIL " + failure)
		print("WALK_AUDIT FAILED: %d problems" % _failures.size())
		# Exit code 1 on a failed audit (batch 85); it used to leave with 0.
		quit(1)
	return true

## Name whatever the capsule touches on and just above the pinned spot, so a
## stuck report says WHAT blocked, not only where.
func _forensics(here: Vector2) -> void:
	var space: PhysicsDirectSpaceState2D = main.player.get_world_2d().direct_space_state
	var shape := CapsuleShape2D.new()
	shape.radius = 5.0
	shape.height = 12.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 0xFFFFFFFF
	query.exclude = [main.player.get_rid()]
	for offset in [Vector2.ZERO, Vector2(0, -3), Vector2(0, -6), Vector2(-3, -6), Vector2(3, -6)]:
		query.transform = Transform2D(0.0, here + offset)
		var hits := space.intersect_shape(query, 4)
		var names: Array[String] = []
		for hit in hits:
			var collider: Object = hit.get("collider")
			if collider is Node:
				names.append("%s(layer %d)" % [
					(collider as Node).name,
					collider.collision_layer if "collision_layer" in collider else -1,
				])
		print("WALK forensic %s -> %s" % [str(here + offset), ", ".join(names) if not names.is_empty() else "clear"])
