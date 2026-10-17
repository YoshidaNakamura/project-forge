extends RefCounted

## The holding row's cell plates, read off the painted backdrop (R3-06 part
## B). Shift three's clue is a count that does not match, so the row itself
## has to count straight: the plates run in order down each column, DV-4's
## cell is 07, the empty cell has no plate, and every cell the chapter names
## by number is a plate a player can find. Round 3 found column A reading 08
## above 07 and the walk naming a cell 4 that does not exist.
##
## Read from the pixels build_backdrops painted - the cells from the scene's
## floor tiles, each plate's two 3x5 digits where pen_plate_at hangs it - so
## a backdrop not rebuilt after a scene change fails here as well.

const SCENE := "res://scenes/holding_row.tscn"
const BACKDROP := "res://assets/art/backdrops/holding_backdrop.png"
const CHAPTER := "res://content/chapter_3.json"
const PEN_FLOOR := Vector2i(13, 2)  # build_backdrops.PEN_FLOOR
const TILE := 16
const OUT_SCALE := 2  # build_backdrops.OUT_SCALE: one texel is 2x2 px
const FIRST_NUMBER := 7  # build_backdrops.PEN_FIRST_NUMBER: DV-4's cell
## build_backdrops.DIGITS_3X5, each glyph's five rows run together.
const DIGITS := {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111",
	"3": "111001011001111", "4": "101101111001001", "5": "111100111001111",
	"6": "011100111101111", "7": "111001010010010", "8": "111101111101111",
	"9": "111101111001110",
}
const NUMBER_WORDS := {
	"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8,
	"nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13, "fourteen": 14,
	"fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18, "nineteen": 19, "twenty": 20,
}


func run(a) -> void:
	var pens := _pens()
	a.is_true(pens.size() >= 2, "the holding row has its cells (%d)" % pens.size())
	var image := Image.load_from_file(ProjectSettings.globalize_path(BACKDROP))
	a.is_true(image != null and image.get_width() == 640 * OUT_SCALE, "the holding row's backdrop loads")
	if pens.size() < 2 or image == null:
		return

	var painted: Array[int] = []
	var empty_count := 0
	for pen in pens:
		var number := _read_plate(image, pen["box"])
		pen["number"] = number
		if bool(pen["empty"]):
			empty_count += 1
			a.equals(number, -1, "the empty cell at %s has no plate" % str(pen["box"]))
			continue
		a.is_true(number >= 0, "the cell at %s has a plate a player can read" % str(pen["box"]))
		if number < 0:
			continue
		a.is_true(not painted.has(number), "cell %02d is painted once" % number)
		painted.append(number)
		if bool(pen["warm"]):
			a.equals(number, FIRST_NUMBER, "DV-4's cell is %02d" % FIRST_NUMBER)
	a.equals(empty_count, 1, "one cell stands empty")

	# One run of numbers from 07, none skipped.
	var sorted := painted.duplicate()
	sorted.sort()
	var run_of: Array[int] = []
	for i in sorted.size():
		run_of.append(FIRST_NUMBER + i)
	a.equals(sorted, run_of, "the plates run %02d to %02d without a gap" % [FIRST_NUMBER, FIRST_NUMBER + sorted.size() - 1])

	# Down each column, the numbers climb.
	var columns := {}
	for pen in pens:
		var box: Rect2i = pen["box"]
		if not columns.has(box.position.x):
			columns[box.position.x] = []
		(columns[box.position.x] as Array).append(pen)
	for x in columns:
		var column: Array = columns[x]
		column.sort_custom(func(p, q): return (p["box"] as Rect2i).position.y < (q["box"] as Rect2i).position.y)
		var last := -1
		var read: Array[String] = []
		for pen in column:
			var number := int(pen["number"])
			read.append("bare" if number < 0 else "%02d" % number)
			if number < 0:
				continue
			a.is_true(number > last, "the column at x %d reads in order: %s" % [x, ", ".join(read)])
			last = number

	_test_named_cells(a, painted)
	_test_locker_sequence(a, painted)


## The crew's lockers and the stock's cells are one sequence (R4: round 3
## noticed the locker read numbering lockers 1-8 and pegs 9-12 "without a
## restart" while the cells begin at 07, so 07-12 stood on both sides). The
## locker read's plates end one short of the first cell, and the plate it
## says the cells start from is the first one painted.
func _test_locker_sequence(a, painted: Array[int]) -> void:
	var chapter: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTER))
	var read := ""
	for entry in (chapter as Dictionary).get("interactions", []):
		if String((entry as Dictionary).get("id", "")) == "read_locker_row":
			read = String((entry as Dictionary).get("text", ""))
	var lockers := RegEx.create_from_string("plated (\\d+) to (\\d+)").search(read)
	var first_cell := RegEx.create_from_string("(?i)first cell plate reads (\\d+)").search(read)
	a.is_true(lockers != null and first_cell != null,
		"the locker read gives the lockers' plates and the first cell's: '%s'" % read)
	if lockers == null or first_cell == null or painted.is_empty():
		return
	var lowest: int = painted.min()
	a.equals(first_cell.get_string(1).to_int(), lowest, "the locker read's first cell is the lowest plate painted")
	a.equals(lockers.get_string(2).to_int() + 1, lowest, "the lockers' plates end where the cells' begin")
	a.equals(lockers.get_string(1).to_int(), 1, "and start from one")


## Every cell the chapter names by number ("cell 11", "Cell 7", "cell
## seven") is a plate in the row; and the walk's count - the cells that agree
## plus the ones it names - is the number of plates.
func _test_named_cells(a, painted: Array[int]) -> void:
	var text := FileAccess.get_file_as_string(CHAPTER)
	var words := "|".join(PackedStringArray(NUMBER_WORDS.keys()))
	var named := RegEx.create_from_string("(?i)\\bcell\\s+(\\d+|%s)\\b" % words)
	var found := named.search_all(text)
	a.is_true(not found.is_empty(), "chapter 3 names its cells by number")
	for hit in found:
		var number := _number(hit.get_string(1))
		a.is_true(painted.has(number), "chapter 3 names '%s', and the row has a plate %02d" % [hit.get_string(), number])

	var chapter: Variant = JSON.parse_string(text)
	var walk := ""
	for entry in (chapter as Dictionary).get("interactions", []):
		if String((entry as Dictionary).get("id", "")) == "walk_holding_row":
			walk = String((entry as Dictionary).get("text", ""))
	var agree := RegEx.create_from_string("(?i)\\b(\\w+) cells agree with the board").search(walk)
	a.is_true(agree != null, "the walk counts the cells that agree with the board: '%s'" % walk)
	if agree == null:
		return
	var in_walk: Array[int] = []
	for hit in named.search_all(walk):
		var number := _number(hit.get_string(1))
		if not in_walk.has(number):
			in_walk.append(number)
	var counted := _number(agree.get_string(1)) + in_walk.size()
	a.equals(counted, painted.size(),
		"the walk's cells (%d agreeing, %d named) are the row's %d plates" % [counted - in_walk.size(), in_walk.size(), painted.size()])


func _number(word: String) -> int:
	return word.to_int() if word.is_valid_int() else int(NUMBER_WORDS.get(word.to_lower(), -1))


## The cells: each connected patch of pen floor, its box in world px, and
## whether the scene's AutoLights metadata makes it DV-4's or the empty one.
func _pens() -> Array:
	var room: Node = (load(SCENE) as PackedScene).instantiate()
	var layer := room.get_node_or_null("FloorAndWalls") as TileMapLayer
	var lights := room.get_node_or_null("AutoLights")
	var floor := {}
	if layer != null:
		for cell in layer.get_used_cells():
			if layer.get_cell_atlas_coords(cell) == PEN_FLOOR:
				floor[cell] = true
	var warm: Vector2 = lights.get_meta("warm_pen", Vector2(-1, -1)) if lights != null else Vector2(-1, -1)
	var empty: Vector2 = lights.get_meta("empty_pen", Vector2(-1, -1)) if lights != null else Vector2(-1, -1)
	room.free()
	var pens := []
	var seen := {}
	for start in floor:
		if seen.has(start):
			continue
		seen[start] = true
		var todo: Array = [start]
		var low: Vector2i = start
		var high: Vector2i = start
		while not todo.is_empty():
			var cell: Vector2i = todo.pop_back()
			low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
			high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
			for step in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var next: Vector2i = cell + step
				if floor.has(next) and not seen.has(next):
					seen[next] = true
					todo.append(next)
		var box := Rect2i(low * TILE, (high - low + Vector2i.ONE) * TILE)
		pens.append({"box": box, "warm": Rect2(box).has_point(warm), "empty": Rect2(box).has_point(empty)})
	return pens


## The number on a cell's plate (build_backdrops.pen_plate_at, _id_plate,
## plate_digits): an 11x7 plate centred over the cell on its header, two 3x5
## digits from two texels in. A texel is lit if it differs from the plate's
## face beside the digits. -1 when the two glyphs are not digits - a bare
## bracket, or nothing painted there at all.
func _read_plate(image: Image, box: Rect2i) -> int:
	var x := box.position.x + floori(box.size.x / 2.0) - 5
	var y := box.position.y - 11
	var face := _texel(image, x + 1, y + 3)
	var text := ""
	for glyph in 2:
		var bits := ""
		for dy in 5:
			for dx in 3:
				bits += "0" if _texel(image, x + 2 + glyph * 4 + dx, y + 1 + dy) == face else "1"
		var digit := ""
		for key in DIGITS:
			if DIGITS[key] == bits:
				digit = key
		if digit.is_empty():
			return -1
		text += digit
	return text.to_int()


func _texel(image: Image, x: int, y: int) -> Color:
	return image.get_pixel(x * OUT_SCALE, y * OUT_SCALE)
