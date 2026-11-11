extends RefCounted

## The progress code (FP1, oss backlog 18 / file 90 option A): the furthest
## milestone a player reached, kept on their machine and shown as a code in
## the pause menu and the title's SETTINGS at any time. Nothing is sent.

const CompletionCode := preload("res://scripts/app/completion_code.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const RoundTrip := preload("res://tests/test_save_round_trip.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const ROOT := "user://test_progress_code"
const LOCALES := ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const BAND := Rect2(36, 20, 568, 42)


func run(a) -> void:
	_codes(a)
	_service(a)
	_in_play(a)
	_pause_line(a)
	TranslationServer.set_locale("en")


func _codes(a) -> void:
	for m in range(0, 8):
		for shift in range(0, 3):
			var code: String = CompletionCode.encode_progress(m, shift, "vi", true, 1234)
			a.is_true(code.begins_with("FP1-") and code.length() == 13, "FP1-XXXX-XXXX shape: %s" % code)
			var d: Dictionary = CompletionCode.decode_progress(code)
			a.equals(d.get("ok"), true, "decodes: %s" % code)
			a.equals(int(d.get("milestone", -1)), m, "milestone %d round-trips" % m)
			a.equals(int(d.get("shift", -1)), shift, "shift %d round-trips" % shift)
	var c: String = CompletionCode.encode_progress(5, 1, "ja", false, 0x3FFF)
	var d2: Dictionary = CompletionCode.decode_progress(c)
	a.equals([d2.get("lang"), d2.get("pad"), d2.get("salt")], ["ja", false, 0x3FFF], "lang, pad, salt round-trip")
	a.equals(CompletionCode.decode_progress(c.to_lower().replace("-", " ")).get("ok"), true, "lower case, spaces")
	a.equals(CompletionCode.decode_progress(c.substr(4)).get("ok"), true, "body without the FP1 prefix")
	a.equals(int(CompletionCode.decode_progress(CompletionCode.encode_progress(99, 9, "en", false, 1)).get("milestone", -1)), 7,
		"milestone above 7 clamps to 7")
	var flipped := c.substr(0, 12) + ("A" if c[12] != "A" else "B")
	a.equals(CompletionCode.decode_progress(flipped).get("ok"), false, "a changed character fails the check")
	var fs1: String = CompletionCode.encode_shift_one(0, true, 0, "en", false, 77)
	var frg: String = CompletionCode.encode("accept_command", 3, 0, "en", false, 77)
	a.equals(CompletionCode.decode_progress(fs1).get("ok"), false, "an FS1 code is not a progress code")
	a.equals(CompletionCode.decode_progress(frg).get("ok"), false, "an FRG code is not a progress code")
	a.equals(CompletionCode.decode_shift_one(c).get("ok"), false, "a progress code is not an FS1 code")
	a.equals(CompletionCode.decode(c).get("ok"), false, "a progress code is not an FRG code")
	a.equals(CompletionCode.decode_shift_one(fs1).get("ok"), true, "FS1 still decodes")
	a.equals(CompletionCode.decode(frg).get("ok"), true, "FRG still decodes")


func _service(a) -> void:
	var path := ROOT + "_svc.json"
	_remove(path)
	var p = ProgressService.new(path)
	a.equals(p.furthest_milestone(), 0, "a new player has reached nothing")
	p.record_milestone(2)
	p.record_milestone(1)
	a.equals(p.furthest_milestone(), 2, "a lower milestone never lowers the furthest")
	p.record_milestone(5)
	p.record_milestone(42)
	a.equals(p.furthest_milestone(), 7, "out of range clamps to 7")
	var salt: int = p.code_salt()
	a.is_true(salt >= 0 and salt <= 0x3FFF, "salt is 14 bits")
	var q = ProgressService.new(path)
	q.load_progress()
	a.equals(q.furthest_milestone(), 7, "the furthest milestone is on disk")
	a.equals(q.code_salt(), salt, "the salt is on disk: same progress, same code next visit")
	q.clear()
	a.equals(q.furthest_milestone(), 0, "clear() resets it")
	# Every existing player's file has no such keys, and a broken value reads as nothing.
	for text in ['{"endings_seen": ["redirect"]}', '{"endings_seen": [], "furthest": "x", "code_salt": "y"}', '{"furthest": -3}']:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		var r = ProgressService.new(path)
		var loaded: Dictionary = r.load_progress()
		a.equals(loaded.get("ok", true) != false, true, "an older progress file still loads: %s" % text)
		a.equals(r.furthest_milestone(), 0, "missing or broken furthest reads as 0: %s" % text)
		var s2: int = r.code_salt()
		a.is_true(s2 >= 0 and s2 <= 0x3FFF, "a salt is made when missing or broken: %s" % text)
	var keep = ProgressService.new(path)
	var f2 := FileAccess.open(path, FileAccess.WRITE)
	f2.store_string('{"endings_seen": ["redirect"]}')
	f2.close()
	keep.load_progress()
	keep.record_milestone(3)
	var again = ProgressService.new(path)
	again.load_progress()
	a.equals(again.endings_seen(), ["redirect"], "recording a milestone keeps the endings already seen")
	_remove(path)


func _in_play(a) -> void:
	var rt = RoundTrip.new()
	_wipe()
	var main = rt._boot(a, ROOT)
	if main == null:
		return
	a.equals(main.progress.furthest_milestone(), 0, "fresh boot: nothing reached")
	main._dismiss_title()
	rt._read_every_line(main)
	a.equals(main.progress.furthest_milestone(), 1, "the opening lines read: BEGAN")
	a.is_true(rt._commit_next_action(main), "the first action commits")
	rt._read_every_line(main)
	a.equals(main.progress.furthest_milestone(), 2, "first COMMIT")
	main.board_ui.show()
	a.equals(main.progress.furthest_milestone(), 3, "the case board shown: BOARD_OPENED")
	main.board_ui.hide()
	_work_and_file(a, main, rt)
	a.equals(main.progress.furthest_milestone(), 4, "shift one filed")
	var d: Dictionary = CompletionCode.decode_progress(main.progress_code())
	a.equals([d.get("ok"), d.get("milestone"), d.get("shift")], [true, 4, 0], "Main's code says milestone 4 in shift one")
	rt._shutdown(main)
	var next = rt._boot(a, ROOT)
	if next == null:
		return
	a.equals(next.progress.furthest_milestone(), 4, "the next visit still knows milestone 4")
	rt._cleanup(next)
	_wipe()


func _work_and_file(a, main, rt) -> void:
	for _pass in 30:
		var moved := false
		for item in main.content.get("interactions", []):
			var act: Dictionary = item
			var id := String(act.get("id", ""))
			if id in main.chapter.applied_interactions or id == "submit_report":
				continue
			if not main.interaction.conditions_met(act, main.chapter.flags):
				continue
			main.commit_interaction(InteractionResult.from_content(act))
			moved = true
			break
		rt._read_every_line(main)
		if not moved:
			break
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var accepts: Array = (slot as Dictionary).get("accepts", [])
		var minimum := int((slot as Dictionary).get("minimum", 0))
		var counted := 0
		for node in main.content.get("board", {}).get("nodes", []):
			if counted >= minimum:
				break
			var node_def: Dictionary = node
			var evidence_id := String(node_def.get("evidence_id", ""))
			if not accepts.has(String(node_def.get("type", ""))) or evidence_id.is_empty():
				continue
			if not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			if main.board.place_node(slot_id, String(node_def.get("id", ""))):
				counted += 1
	var canonical := ""
	for entry in main.content.get("reports", []):
		if bool((entry as Dictionary).get("is_canonical", false)):
			canonical = String((entry as Dictionary).get("id", ""))
	var result: Dictionary = main.submit_report(canonical)
	a.equals(result.get("ok"), true, "shift one's canonical report files")
	rt._read_every_line(main)


func _pause_line(a) -> void:
	var rt = RoundTrip.new()
	_wipe()
	var main = rt._boot(a, ROOT)
	if main == null:
		return
	main._dismiss_title()
	rt._read_every_line(main)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main._unhandled_input(esc)
	var menu = main.pause_menu
	a.is_true(menu != null and menu.visible, "ESC opens the pause menu")
	if menu == null:
		return
	a.equals(String(menu.progress_code), main.progress_code(), "the pause menu shows Main's progress code")
	a.is_true(String(menu.progress_code).begins_with("FP1-"), "it is an FP1 code")
	var title: Label = menu.get_node("Root/Title")
	for loc in LOCALES:
		TranslationServer.set_locale(loc)
		if menu.has_method("_refresh"):
			menu._refresh()
		var rects: Array = menu.progress_rects()
		a.equals(rects.size(), 2, "two drawn pieces in %s" % loc)
		if rects.size() != 2:
			continue
		var font := title.get_theme_font("font")
		var fsize := title.get_theme_font_size("font_size")
		var title_w := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var title_rect := Rect2(title.position + (title.get_parent() as Control).position, Vector2(title_w, title.size.y))
		for r in rects:
			var rect: Rect2 = r
			a.is_true(BAND.encloses(rect), "%s: %s stays inside %s" % [loc, str(rect), str(BAND)])
			a.is_true(not rect.intersects(title_rect), "%s: %s clears the title text %s" % [loc, str(rect), str(title_rect)])
		a.is_true(not (rects[0] as Rect2).intersects(rects[1]), "%s: the two pieces do not overlap" % loc)
	TranslationServer.set_locale("en")
	menu.progress_code = ""
	a.equals(menu.progress_rects().size(), 0, "no code, nothing drawn")
	menu.close()
	main._set_paused(false)
	# Over the title, SETTINGS shows it too.
	main._open_settings_from_title()
	a.is_true(String(menu.progress_code).begins_with("FP1-"), "the title's SETTINGS shows the code too")
	menu.close()
	main._set_paused(false)
	rt._cleanup(main)
	_wipe()


func _wipe() -> void:
	var abs_root := ProjectSettings.globalize_path(ROOT)
	if DirAccess.dir_exists_absolute(abs_root):
		for f in DirAccess.get_files_at(ROOT):
			DirAccess.remove_absolute(abs_root + "/" + f)
	for extra in [ROOT + "_settings.json", ROOT + "_progress.json"]:
		_remove(extra)


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
