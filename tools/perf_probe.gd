extends SceneTree

## How much each room costs to draw, uncapped.
##
## The web build runs on the Compatibility renderer in a browser tab, where
## a hidden or background tab throttles and its numbers lie. This boots the
## real Main in a native window - parked in the screen's corner with no focus,
## like the capture tools - turns vsync off, lets each shift's room settle,
## then times every frame for a few seconds with the lights, the room's life
## and the glints all running (moving camera, not steady). The uncapped frame
## time is the headroom: what the browser has left over for its own overhead.
##
## Run:  godot --path . --audio-driver Dummy --script res://tools/perf_probe.gd
## Out:  PERF <room> avg <ms> p95 <ms> worst <ms> fps <n>  (one line per room)

const SAVE_ROOT := "user://saves_perf_probe"
const ROOMS := [
	"res://content/chapter_1.json",
	"res://content/chapter_2.json",
	"res://content/chapter_3.json",
]
## Frames to let a room settle (its fade from black, the first light pass),
## then frames to time.
const SETTLE := 90
const MEASURE := 600

var main
var _room := 0
var _frame := 0
var _last_usec := 0
var _times: Array[float] = []


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_boot(ROOMS[0])


func _process(_delta: float) -> bool:
	_frame += 1
	var now := Time.get_ticks_usec()
	if _frame == 2:
		main._dismiss_title()
		for _step in 8:
			if main.dialogue == null or not main.dialogue.visible:
				break
			main.dialogue.dismiss()
			main._on_dialogue_dismissed()
	if _frame > SETTLE and _last_usec > 0:
		_times.append((now - _last_usec) / 1000.0)
	_last_usec = now
	if _frame >= SETTLE + MEASURE:
		_report(ROOMS[_room].get_file().get_basename())
		_teardown()
		_room += 1
		if _room >= ROOMS.size():
			print("PERF_DONE")
			return true
		_boot(ROOMS[_room])
	return false


func _report(room: String) -> void:
	var sorted := _times.duplicate()
	sorted.sort()
	var total := 0.0
	for t in sorted:
		total += t
	var avg := total / maxf(1.0, sorted.size())
	var p95: float = sorted[int(sorted.size() * 0.95)] if not sorted.is_empty() else 0.0
	var worst: float = sorted[-1] if not sorted.is_empty() else 0.0
	print("PERF %s avg %.2f p95 %.2f worst %.2f fps %d" % [room, avg, p95, worst, int(1000.0 / maxf(0.001, avg))])


func _boot(chapter_path: String) -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.configure_for_test(SAVE_ROOT)
	main.chapter_cards = false
	main.saves.clear_saves()
	var pinned: Array[String] = [chapter_path]
	main.chapter_paths = pinned
	main.chapter_path = chapter_path
	root.add_child(main)
	if main.content.is_empty():
		main.boot()
	_frame = 0
	_last_usec = 0
	_times.clear()


func _teardown() -> void:
	if main == null:
		return
	if main.saves != null:
		main.saves.clear_saves()
	if main.get_parent() == root:
		root.remove_child(main)
	main.free()
	main = null
