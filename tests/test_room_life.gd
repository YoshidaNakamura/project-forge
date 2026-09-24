extends RefCounted

## The rooms' small machinery (studio review, ENV-05): every painted room
## has some, the belt moves in whole frames only, and the steady camera
## (reduced motion) holds everything on its first frame.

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
