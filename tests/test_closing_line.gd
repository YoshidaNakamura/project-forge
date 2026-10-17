extends RefCounted

## After the run, the sign-off says where the record broke (R4 story pass,
## P7). It still counts how many of the filed conclusions held; when fewer
## held than were filed it names the first shift that did not, and nothing
## else. No shift says it during play: the line only exists once an ending
## has resolved.

const MainScript := preload("res://scripts/app/main.gd")

const COUNT := "Of the 3 conclusions you filed, %d held."


func run(a) -> void:
	var right := {"is_canonical": true}
	var wrong := {"is_canonical": false}

	a.equals(MainScript.closing_text(3, 3, [right, right, right]), COUNT % 3,
		"All three held: the count alone, no shift named")
	a.equals(MainScript.closing_text(1, 3, [right, wrong, wrong]),
		COUNT % 1 + " The first that did not hold: SHIFT TWO.",
		"Shifts two and three wrong: the first that did not hold is SHIFT TWO")
	a.equals(MainScript.closing_text(2, 3, [right, right, wrong]),
		COUNT % 2 + " The first that did not hold: SHIFT THREE.",
		"Only shift three wrong: SHIFT THREE")
	a.equals(MainScript.closing_text(0, 3, [wrong, wrong, wrong]),
		COUNT % 0 + " The first that did not hold: SHIFT ONE.",
		"None held: SHIFT ONE, once")
	a.equals(MainScript.closing_text(0, 0, []), "The shift record closes.",
		"Nothing filed: the record closes, naming no shift")

	_check_through_main(a)


## The same line through Main: read off the resolved ending and the pillars
## the run filed, and absent while no ending has resolved.
func _check_through_main(a) -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return
	var main = packed.instantiate()
	main.pillars = [
		{"chapter_id": "cargo_seal_breach", "is_canonical": true},
		{"chapter_id": "hydroponics_second_growth", "is_canonical": false},
		{"chapter_id": "genetics_common_stock", "is_canonical": false},
	]
	a.equals(main._ending.is_empty(), true, "During the run no ending has resolved")
	main._ending = {"canonical_count": 1, "pillar_count": 3}
	a.equals(main._closing_line(), COUNT % 1 + " The first that did not hold: SHIFT TWO.",
		"Main's sign-off names SHIFT TWO when shifts two and three did not hold")
	main.pillars = [
		{"chapter_id": "cargo_seal_breach", "is_canonical": true},
		{"chapter_id": "hydroponics_second_growth", "is_canonical": true},
		{"chapter_id": "genetics_common_stock", "is_canonical": true},
	]
	main._ending = {"canonical_count": 3, "pillar_count": 3}
	a.equals(main._closing_line(), COUNT % 3, "and names none when all three held")
	main.free()
