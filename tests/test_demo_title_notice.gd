extends RefCounted

## The demo's later-save notice must be seen (batch 43, browser run 18/11):
## the recovery notice sits on the Panels layer (2) and the title on layer
## 10, so on a real title screen the notice was drawn under the title and
## never seen. The title now carries the words itself, in its own label
## under the menu: Root/NoticeLabel, in the left column clear of the menu
## rows and the key hints, in every language. Written by Claude before
## Cursor's fix.

const Demo := preload("res://tests/test_demo_shift1.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const NOTICE_RECT := Rect2(36, 212, 260, 72)

var _d = null


func run(a) -> void:
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._read_chapter_ids(a)
	_d._pin(1)
	for code in ["en"] + Demo.LANGS:
		_later_save_title(a, code)
	_plain_title(a)
	_d._pin(-1)
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")


func _later_save_title(a, code: String) -> void:
	var root := "user://saves_test_demo_notice_%s_%d" % [code, Time.get_ticks_usec()]
	var s := SettingsService.new(root + "_settings.json")
	s.set_language(code)
	s.save_settings()
	# A shift-three checkpoint id is enough: the demo only peeks at it.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))
	var f := FileAccess.open(root + "/checkpoint.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema_version": 1, "chapter_id": _d._chapter_ids[2]}))
	f.close()
	var main = _d._boot(a, root)
	if main == null:
		return
	FontFallbacks.apply("" if code == "en" else code)
	var label := main.title_screen.get_node_or_null("Root/NoticeLabel") as Label
	a.is_true(label != null, "[%s] the title has a NoticeLabel" % code)
	if label != null:
		var want: String = main.tr(Demo.LATER_SAVE_EN)
		a.equals(label.text, want, "[%s] it says the later-save notice in the language" % code)
		a.is_true(label.visible and main.title_screen.visible, "[%s] ...and is shown on the title" % code)
		var rect := Rect2(label.position, label.size)
		a.is_true(NOTICE_RECT.encloses(rect), "[%s] the label sits in %s (is %s)" % [code, NOTICE_RECT, rect])
		var font := label.get_theme_font("font")
		var size := label.get_theme_font_size("font_size")
		var need := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, size)
		a.is_true(need.y <= rect.size.y + 2.0, "[%s] the words fit the label (%d px of %d)" % [code, int(need.y), int(rect.size.y)])
		a.is_true(label.autowrap_mode != TextServer.AUTOWRAP_OFF, "[%s] the label wraps" % code)
	_d._cleanup(main)
	FontFallbacks.apply("")


func _plain_title(a) -> void:
	for pin in [1, 0]:
		_d._pin(pin)
		var main = _d._boot(a, "user://saves_test_demo_notice_plain_%d_%d" % [pin, Time.get_ticks_usec()])
		if main == null:
			continue
		var label := main.title_screen.get_node_or_null("Root/NoticeLabel") as Label
		a.is_true(label == null or not label.visible or label.text.is_empty(),
			"demo_forced %d, no later save: no notice on the title" % pin)
		_d._cleanup(main)
	_d._pin(1)
