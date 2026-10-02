extends RefCounted

## The rooms' small machinery (studio review, ENV-05): every painted room
## has some, the belt moves in whole frames only, and the steady camera
## (reduced motion) holds everything on its first frame. And the bay's belt
## stops when Mara says it does (round 3, R3-08): after the first threshold
## it eases to a stop within 1.5 s and stays stopped; at once on a steady
## camera.

const RoomLife := preload("res://scripts/presentation/room_life.gd")


func run(a) -> void:
	for room in ["CargoRoom", "GrowthRing", "HoldingRow"]:
		var life = RoomLife.new()
		a.is_true(life.setup(room), "%s has its machinery" % room)
		life.free()
	var none = RoomLife.new()
	a.is_true(not none.setup("Nowhere"), "A room without any gets none")
	none.free()

	var bay = RoomLife.new()
	bay.setup("CargoRoom")
	a.is_true(bay._belt != null, "The bay has its belt")
	a.equals(bay._cfg.get("lamps", []).size(), 6, "One status lamp per BIO-6 container")
	bay._process(0.0)
	a.equals(bay._belt.frame, 0, "The belt starts on its first frame")
	bay._process(0.13)
	a.equals(bay._belt.frame, 1, "An eighth of a second moves it one whole pixel")
	bay.steady = true
	bay._process(0.5)
	a.equals(bay._belt.frame, 0, "Reduced motion holds the belt on its first frame")
	bay.free()
	_test_belt_stops_at_the_alarm(a)


func _test_belt_stops_at_the_alarm(a) -> void:
	var alarmed = RoomLife.new()
	alarmed.setup("CargoRoom")
	alarmed._process(1.0 / 60.0)  # a shift under way when the alarm lands
	alarmed.set_alert(1)
	var frames: Array = []
	for _tick in 90:  # 1.5 s at 60 fps
		alarmed._process(1.0 / 60.0)
		frames.append(alarmed._belt.frame)
	a.is_true(frames[0] != frames[12] or frames[12] != frames[24], "The belt is still turning as the alarm lands")
	var tail: Array = frames.slice(72)  # the last 0.3 s
	var settled := true
	for frame in tail:
		settled = settled and frame == tail[0]
	a.is_true(settled, "...and stops within 1.5 s (%s)" % str(frames))
	for _tick in 60:
		alarmed._process(1.0 / 60.0)
	a.equals(alarmed._belt.frame, tail[0], "...and stays stopped")
	alarmed.set_alert(2)
	for _tick in 30:
		alarmed._process(1.0 / 60.0)
	a.equals(alarmed._belt.frame, tail[0], "Lockdown keeps it stopped")
	alarmed.free()

	var still = RoomLife.new()
	still.setup("CargoRoom")
	still.steady = true
	still.set_alert(1)
	still._process(0.5)
	a.equals(still._belt.frame, 0, "On a steady camera the belt stops at once")
	still.free()

	# A room entered after the alarm (a resumed shift): no run-down, the belt
	# stands from its first frame.
	var resumed = RoomLife.new()
	resumed.setup("CargoRoom")
	resumed.set_alert(1)
	var first := -1
	var moved := false
	for _tick in 30:
		resumed._process(1.0 / 60.0)
		if first < 0:
			first = resumed._belt.frame
		moved = moved or resumed._belt.frame != first
	a.is_true(not moved, "A room entered after the alarm has its belt already stopped")
	resumed.free()

	var ring = RoomLife.new()
	ring.setup("GrowthRing")
	var drips: Array = ring._cfg.get("drips", [])
	a.is_true(drips.size() >= 6 and drips.size() <= 8, "Six to eight drips on the dosed line (%d)" % drips.size())
	for drip in drips:
		a.is_true(int(drip["fall"]) >= 3 and int(drip["fall"]) <= 5, "A drip falls three to five px")
	ring.free()

	var row = RoomLife.new()
	row.setup("HoldingRow")
	a.is_true(row._cfg.get("fans", []).size() > 0, "The holding row's vents have fans")
	a.equals(int(row._cfg.get("chase", {}).get("count", 0)), 6, "The watch bank chases six screens")
	row.free()
