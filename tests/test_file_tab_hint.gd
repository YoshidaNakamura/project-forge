extends RefCounted

## On the case board's FILE tab the bottom hint row does not say "pin or
## unpin". Written by Claude (System Asus) on 13/12/2026 before any fix, from
## Asus's own run of build 108 on itch (16:56): with the FILE tab in focus the
## row still read "UP/DOWN evidence · ENTER pin or unpin" while ENTER there
## opens the report (the pane itself says "ENTER open the report"), and there
## is no evidence to move through. On FILE the row keeps only what is true
## there: the tab keys, ESC, and the time note - the same translated row with
## its second and third parts left out, in every language, for keys and for
## the mouse. Every other tab keeps the whole row.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const BOARD_SCENE := "res://scenes/ui/case_board.tscn"
const KEY_HINT := "LEFT/RIGHT tab · UP/DOWN evidence · ENTER pin or unpin · ESC close · ~time holds here"
const CLICK_HINT := "LEFT/RIGHT tab · UP/DOWN evidence · CLICK pin or unpin · ESC close · ~time holds here"
const SEP := " · "


func _file_row(full: String) -> String:
	var parts := full.split(SEP)
	if parts.size() != 5:
		return ""
	return SEP.join(PackedStringArray([parts[0], parts[3], parts[4]]))


func _set_mouse(on: bool) -> void:
	var script: Script = load("res://scripts/ui/input_glyphs.gd")
	script.set("mouse", on)


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var glyphs: Script = load("res://scripts/ui/input_glyphs.gd")
	var was_mouse: bool = bool(glyphs.get("mouse"))
	var board = (load(BOARD_SCENE) as PackedScene).instantiate()
	tree.root.add_child(board)
	if not board.is_node_ready():
		board._ready()
	var label := board.get_node_or_null("HintLabel") as Label
	a.is_true(label != null, "the board has its hint row")
	a.is_true("report" in board.focus_order, "the board has a FILE tab")
	if label != null and "report" in board.focus_order:
		for code in ["en", "vi", "de", "ja"]:
			TranslationServer.set_locale(code)
			for mouse in [false, true]:
				_set_mouse(mouse)
				var full: String = TranslationServer.translate(CLICK_HINT if mouse else KEY_HINT)
				var short := _file_row(full)
				a.is_true(not short.is_empty(), "[%s] the translated row has five parts" % code)
				board.focus_tab("actor")
				board.refresh_glyphs()
				a.equals(label.text, full, "[%s mouse=%s] on ACTOR the whole row, as before" % [code, mouse])
				board.focus_tab("report")
				a.equals(label.text, short, "[%s mouse=%s] on FILE the row drops 'evidence' and 'pin or unpin'" % [code, mouse])
				board.refresh_glyphs()
				a.equals(label.text, short, "[%s mouse=%s] and a device or language refresh keeps it so" % [code, mouse])
				board.focus_tab("sequence")
				a.equals(label.text, full, "[%s mouse=%s] leaving FILE brings the whole row back" % [code, mouse])
	board.get_parent().remove_child(board)
	board.free()
	_set_mouse(was_mouse)
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
