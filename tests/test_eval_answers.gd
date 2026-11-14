extends RefCounted

## Every answer read back from the browser is read the way the engine really
## returns it (batch 25; written by Claude from the brief before Cursor's
## change). Godot 4.7.1's JavaScriptBridge.eval hands a JavaScript true/false
## back as the int 1/0 (batch 24). Main.open_form_url was fixed then
## (Main.js_said_opened); LanguagePicker.phone_web still ended with
## `return hint == true`, and `1 == true` raises "Invalid operands 'int' and
## 'bool' in operator '=='" in 4.7.1 (run on this machine, 14/11), so on every
## desktop web load the phone check broke. Now one reader,
## SettingsService.js_true(value), turns a boolean answer into yes/no, and both
## places use it: Main.js_said_opened through it, phone_web through its own
## testable step LanguagePicker.phone_answer(hint).

const SETTINGS_PATH := "res://scripts/app/settings_service.gd"
const PICKER_PATH := "res://scripts/ui/language_picker.gd"
const MAIN_PATH := "res://scripts/app/main.gd"
const PHONE_JS := "\"window.matchMedia('(pointer: coarse)').matches || Math.min(screen.width, screen.height) < 600\", true"


func run(a) -> void:
	var settings: GDScript = load(SETTINGS_PATH)
	var picker: GDScript = load(PICKER_PATH)
	var main_script: GDScript = load(MAIN_PATH)
	a.is_true(_has(settings, "js_true"), "SettingsService has static func js_true(value: Variant) -> bool")
	if _has(settings, "js_true"):
		_reader(a, settings, "js_true", "SettingsService.js_true")
	a.is_true(_has(picker, "phone_answer"), "LanguagePicker has static func phone_answer(hint: Variant) -> bool")
	if _has(picker, "phone_answer"):
		_phone(a, picker)
	# Off the web (this run) the phone check still says no, without touching eval.
	a.equals(picker.call("phone_web"), false, "phone_web is false off the web")
	if _has(main_script, "js_said_opened"):
		_reader(a, main_script, "js_said_opened", "Main.js_said_opened")
	else:
		a.is_true(false, "Main.js_said_opened is still there (batch 24's test relies on it)")
	_source(a)


func _has(script: GDScript, name: String) -> bool:
	for m in script.get_script_method_list():
		if String(m.get("name", "")) == name:
			return true
	return false


## The whole table: true only for a real true, the int 1 and the float 1.0.
func _reader(a, script: GDScript, fn: String, label: String) -> void:
	var yes := [true, 1, 1.0]
	var no := [false, 0, 0.0, null, 2, -1, 0.5, "true", "1", "", [], [1], {}, Vector2.ONE]
	for v in yes:
		var got = script.call(fn, v)
		a.equals(got, true, "%s(%s) is true" % [label, var_to_str(v)])
		a.equals(typeof(got), TYPE_BOOL, "%s(%s) gives a real bool" % [label, var_to_str(v)])
	for v in no:
		var got = script.call(fn, v)
		a.is_true(typeof(got) == TYPE_BOOL and got == false, "%s(%s) is false" % [label, var_to_str(v)])


## What phone_web gets back from eval on the web: 1 / 0 today, a bool on an
## engine that one day returns one, null when the script throws.
func _phone(a, picker: GDScript) -> void:
	a.equals(picker.call("phone_answer", 1), true, "phone_answer(1): eval's JS true means a phone")
	a.equals(picker.call("phone_answer", 0), false, "phone_answer(0): eval's JS false means not a phone")
	a.equals(picker.call("phone_answer", true), true, "phone_answer(true) means a phone")
	a.equals(picker.call("phone_answer", false), false, "phone_answer(false) means not a phone")
	a.equals(picker.call("phone_answer", null), false, "phone_answer(null): eval threw, not a phone")
	a.equals(picker.call("phone_answer", "true"), false, "phone_answer(\"true\"): a string is not a yes")
	a.equals(typeof(picker.call("phone_answer", 1)), TYPE_BOOL, "phone_answer gives a real bool")


## Body of `static func <name>(` up to the next top-level declaration.
func _body(source: String, name: String) -> String:
	var start := source.find("static func %s(" % name)
	if start < 0:
		return ""
	var end := -1
	for marker in ["\nfunc ", "\nstatic func ", "\nvar ", "\nconst ", "\nstatic var ", "\nsignal ", "\n## "]:
		var at := source.find(marker, start + 1)
		if at >= 0 and (end < 0 or at < end):
			end = at
	return source.substr(start, (end - start) if end > 0 else -1)


func _source(a) -> void:
	var picker_src := FileAccess.get_file_as_string(PICKER_PATH)
	var phone := _body(picker_src, "phone_web")
	a.is_true(not phone.is_empty(), "phone_web is still a static func of the picker")
	a.is_true(phone.contains("JavaScriptBridge.eval(") and phone.contains(PHONE_JS),
		"phone_web still asks the page the same question (coarse pointer or narrow screen)")
	a.is_true(phone.contains("OS.has_feature(\"web_android\") or OS.has_feature(\"web_ios\")"),
		"phone_web still says yes on a tagged phone before asking the page")
	a.is_true(phone.contains("phone_answer("), "phone_web reads eval's answer with phone_answer")
	a.is_true(not phone.contains("== true"), "phone_web no longer compares the answer with == true")
	var answer := _body(picker_src, "phone_answer")
	a.is_true(answer.contains("SettingsService.js_true("), "phone_answer reads the hint with SettingsService.js_true")
	var main_src := FileAccess.get_file_as_string(MAIN_PATH)
	var opened := _body(main_src, "js_said_opened")
	a.is_true(opened.contains("SettingsService.js_true("), "Main.js_said_opened is the same reader (SettingsService.js_true)")
	var settings_src := FileAccess.get_file_as_string(SETTINGS_PATH)
	a.equals(settings_src.count("static func js_true("), 1, "js_true is defined once, in SettingsService")
	# The music pack's eval answers a URL string, not a boolean: left as it was.
	var music_src := FileAccess.get_file_as_string("res://scripts/app/music_pack.gd")
	a.is_true(music_src.contains("if js_result == null:\n\t\treturn \"\"\n\treturn str(js_result)"),
		"music_pack's string answer is read as before")
