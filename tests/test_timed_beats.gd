extends RefCounted

## The two timed beats - the klaxon KLAXON_AFTER_S behind a threshold's
## stamp (Main.play_threshold_audio) and the report's FILED hold
## (report_panel.close_filed) - run on SceneTree timers in a live tree. The
## engine's default timer is process_always: it runs through a pause, so a
## pause opened inside the window let the klaxon sound and the filed report
## go while the world was stopped (R3-08's verifier). Both now go through
## UiMotion.beat, whose one create_timer passes process_always = false and
## process_in_physics = false.
##
## Why this pins the source and does not pause: the runner is synchronous -
## no frame runs between a test's calls, so a timer never ticks here, paused
## or not - and a SceneTreeTimer exposes nothing but time_left (ClassDB in
## 4.7.1: properties ["time_left"], methods set_/get_time_left), so the flags
## cannot be read back off a timer it made. So: the helper's call carries the
## two falses, the two beats call the helper, and no script under scripts/
## makes a SceneTree timer any other way.

const BEAT_CALL := "create_timer(seconds, false, false)"
const HELPER := "res://scripts/ui/ui_motion.gd"
const BEATS := {
	"res://scripts/app/main.gd": "UiMotion.beat(self, KLAXON_AFTER_S)",
	"res://scripts/ui/report_panel.gd": "UiMotion.beat(self, FILED_HOLD_S)",
}


func run(a) -> void:
	_test_helper_pins_the_flags(a)
	_test_beats_use_the_helper(a)
	_test_no_timer_made_any_other_way(a)
	_test_helper_in_a_tree(a)


func _test_helper_pins_the_flags(a) -> void:
	var source := _read(HELPER)
	a.is_true(source.contains("static func beat(node: Node, seconds: float) -> SceneTreeTimer:"),
		"UiMotion has the beat helper")
	a.is_true(source.contains(BEAT_CALL),
		"UiMotion.beat makes its timer with process_always and process_in_physics false")
	a.equals(source.count("create_timer("), 1, "and makes no other timer")


func _test_beats_use_the_helper(a) -> void:
	for path in BEATS:
		var source := _read(String(path))
		a.is_true(source.contains(String(BEATS[path])),
			"%s runs its beat through UiMotion.beat (%s)" % [path, BEATS[path]])


## Every script under scripts/: the helper is the one place a SceneTree timer
## is made, so no new beat can run through a pause by default.
func _test_no_timer_made_any_other_way(a) -> void:
	var offenders: Array[String] = []
	for path in _scripts("res://scripts"):
		if path == HELPER:
			continue
		if _read(path).contains("create_timer("):
			offenders.append(path)
	a.equals(offenders, [], "No script makes a SceneTree timer except UiMotion.beat")


## In the runner's tree the helper hands back a timer set for the beat.
func _test_helper_in_a_tree(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var node := Node.new()
	tree.root.add_child(node)
	if not node.is_inside_tree():
		# Nothing added from _initialize is inside the tree in this harness
		# (cont. 98); the source checks above carry the guarantee.
		tree.root.remove_child(node)
		node.free()
		return
	var timer := UiMotion.beat(node, 0.25)
	a.is_true(timer != null, "UiMotion.beat returns the tree's timer")
	if timer != null:
		a.is_true(absf(timer.time_left - 0.25) < 0.001,
			"set for the beat asked (%.3f s)" % timer.time_left)
	tree.root.remove_child(node)
	node.free()


func _scripts(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		var path := "%s/%s" % [dir_path, name]
		if dir.current_is_dir():
			if not name.begins_with("."):
				found.append_array(_scripts(path))
		elif name.ends_with(".gd"):
			found.append(path)
		name = dir.get_next()
	dir.list_dir_end()
	return found


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text()
