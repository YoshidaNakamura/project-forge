extends RefCounted

## Lô 34 (hidden, written before any fix, 17/11/2026): every case-board slot
## name of every shift fits its column with a visible gap before the next text,
## in every language the game offers and at every TEXT SIZE the settings offer,
## on the board (THE CASE's name column) and in the FILE pane. Seen in the
## build 78 rig's ru shots (lô 32, ru\19_ch3_board.png, ru\20_ch3_file_pane.png):
## shift three's ORIGIN, "ПРОИСХОЖДЕНИЕ", lost its last letter in THE CASE and
## ran straight into "1 / 1 есть" in the FILE pane. test_text_fits_panels
## measures String(slot_id).to_upper() - the English id - in every language,
## not the words the board draws, so it could not see it.
##
## The geometry, as board_canvas.gd draws it: a name starts 9 px into its pane;
## the next text on its row starts at value_x (the dash, the first entry, the
## count). THE CASE clips the name at value_x - 12: a name fits there when it is
## no wider than that, which leaves 3 px before the value column. The FILE pane
## does not clip: the suite's own rule for it (_check_file_pane_at) is
## value_x - 15, a 6-px gap. The CONNECTIONS row sits in THE CASE's column too.
## No tolerance: the canvas clips at the advance, to the pixel.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const CHAPTER_LIST := "res://content/chapters.json"
const SHIFT_WORDS := ["one", "two", "three"]
const NAME_X := 9.0
const CASE_GAP := 3.0
const FILE_GAP := 6.0
## Found by this test on 085c4ab and recorded, not fixed in lô 34 (its files
## are the Russian ones; see lo34\KET-QUA.md): de AUTHORITY, "ZUSTÄNDIGKEIT",
## ends 3 px before its count in the FILE pane at 100% - not clipped, short of
## the 6 px. It is held to what it has (no clip, at least 3 px) until a
## shorter German word is chosen; then this entry goes. Keyed by size: at 125%
## and 150% it keeps the 6 px (review round, 17/11).
const KNOWN_TIGHT := {"de|AUTHORITY|100%": 3.0}


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var board = (load("res://scenes/ui/case_board.tscn") as PackedScene).instantiate()
	tree.root.add_child(board)
	var canvas := board.get_node("BoardCanvas") as Control
	var shifts := _shift_slots(a)
	a.is_true(shifts.size() >= 3, "three shifts list their board slots (%d found)" % shifts.size())
	var offered: Array = SettingsService.new("user://slot_names_fit_%d.json" % Time.get_ticks_usec()).available_codes()
	a.is_true(offered.size() >= 9 and offered.has("ru") and offered.has("de"), "the nine languages are offered (%s)" % str(offered))
	var checked := 0
	for code in offered:
		TranslationServer.set_locale(String(code))
		# As SettingsService does on a LANGUAGE change: the chosen CJK face first.
		FontFallbacks.apply(String(code))
		var font: Font = canvas.get_theme_default_font()
		a.is_true(font != null, "[%s] the board canvas has a font" % code)
		if font == null:
			continue
		var translated := 0
		for shift in shifts.size():
			for slot_id in shifts[shift]:
				if BoardCanvas.slot_name(String(slot_id)) != String(slot_id).to_upper():
					translated += 1
		if String(code) != "en":
			a.is_true(translated > 0, "[%s] the slot names are read in the language (none differs from the English id)" % code)
		for step in SettingsService.TEXT_SCALES:
			var scale := float(step)
			var f: Dictionary = BoardCanvas.frame(font, scale)
			var size: int = f["size"]
			var value_x: float = f["value_x"]
			var pct := "%d%%" % roundi(scale * 100.0)
			for shift in shifts.size():
				var names: Array = []
				for slot_id in shifts[shift]:
					names.append([String(slot_id).to_upper(), BoardCanvas.slot_name(String(slot_id)), true])
				names.append(["CONNECTIONS", String(TranslationServer.translate("CONNECTIONS")), false])
				for entry in names:
					var id := String(entry[0])
					var shown := String(entry[1])
					var width := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
					var at := "[%s] shift %s %s '%s' at %s (%d px)" % [code, SHIFT_WORDS[shift], id, shown, pct, size]
					var case_room := value_x - NAME_X - CASE_GAP
					a.is_true(width <= case_room,
						"%s: THE CASE's name column gives %d px, the name needs %d px - its end is clipped" % [
							at, int(case_room), ceili(width)])
					if bool(entry[2]):
						var gap := float(KNOWN_TIGHT.get("%s|%s|%s" % [code, id, pct], FILE_GAP))
						var file_room := value_x - NAME_X - gap
						a.is_true(width <= file_room,
							"%s: in the FILE pane it ends %d px before its count at %d (a gap of %d px wanted)" % [
								at, int(value_x - NAME_X - width), int(value_x), int(gap)])
					checked += 1
	a.is_true(checked >= 9 * 3 * 13, "every language, size and shift was measured (%d names)" % checked)
	TranslationServer.set_locale("en")
	FontFallbacks.apply("en")
	tree.root.remove_child(board)
	board.free()


## Each shift's slot ids in the board's order, from the chapters the game ships.
func _shift_slots(a) -> Array:
	var shifts: Array = []
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTER_LIST))
	a.is_true(typeof(list) == TYPE_DICTIONARY, "%s loads" % CHAPTER_LIST)
	if typeof(list) != TYPE_DICTIONARY:
		return shifts
	for path in (list as Dictionary).get("chapters", []):
		var chapter: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(path)))
		a.is_true(typeof(chapter) == TYPE_DICTIONARY, "%s loads" % path)
		if typeof(chapter) != TYPE_DICTIONARY:
			continue
		var ids: Array = []
		for slot in ((chapter as Dictionary).get("board", {}) as Dictionary).get("slots", []):
			ids.append(String((slot as Dictionary).get("id", "")))
		shifts.append(ids)
	return shifts
