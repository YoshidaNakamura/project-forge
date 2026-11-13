extends RefCounted

## The web's answer to "did the form's tab open" is read the way Godot gives
## it (batch 24, fix round 1; written by Claude from the cause before Cursor's
## change). Godot 4.7.1's JavaScriptBridge.eval hands a JavaScript boolean
## back as an int (platform/web/javascript_bridge_singleton.cpp: the union's
## `uint32_t b` becomes Variant(uint32_t), type INT), so `return true` from the
## page arrived as 1 and the game said "O no tab opened" over a tab that had
## opened (measured in a real Chrome, 13/11). The answer is now read by one
## static function, Main.js_said_opened(value), that open_form_url uses.

const MAIN_PATH := "res://scripts/app/main.gd"


func run(a) -> void:
	var main_script: GDScript = load(MAIN_PATH)
	var names: Array = []
	for m in main_script.get_script_method_list():
		names.append(m.get("name", ""))
	a.is_true(names.has("js_said_opened"), "Main has static func js_said_opened(value: Variant) -> bool")
	if names.has("js_said_opened"):
		_answers(a, main_script)
	_source(a)


func _answers(a, main_script: GDScript) -> void:
	# What eval gives back for `return true` / `return false` on the web.
	a.equals(main_script.call("js_said_opened", 1), true, "eval's int 1 (JS true) means the tab opened")
	a.equals(main_script.call("js_said_opened", 0), false, "eval's int 0 (JS false) means it did not")
	# A real bool (an engine that one day returns BOOL) keeps working.
	a.equals(main_script.call("js_said_opened", true), true, "bool true means opened")
	a.equals(main_script.call("js_said_opened", false), false, "bool false means not opened")
	# A number path (JS number) is read by value.
	a.equals(main_script.call("js_said_opened", 1.0), true, "float 1.0 means opened")
	a.equals(main_script.call("js_said_opened", 0.0), false, "float 0.0 means not opened")
	# eval threw (null comes back) or anything else: not known to have opened.
	a.equals(main_script.call("js_said_opened", null), false, "null (the script threw) is not an open")
	a.equals(main_script.call("js_said_opened", "true"), false, "a string is not an open")
	a.equals(main_script.call("js_said_opened", ""), false, "an empty string is not an open")
	a.equals(main_script.call("js_said_opened", []), false, "an array is not an open")
	a.equals(main_script.call("js_said_opened", {}), false, "a dictionary is not an open")
	a.equals(main_script.call("js_said_opened", 2), false, "only exactly 1 (or true, or 1.0) is an open")
	a.equals(main_script.call("js_said_opened", -1), false, "-1 is not an open")
	# Always a real bool back, never the int.
	a.equals(typeof(main_script.call("js_said_opened", 1)), TYPE_BOOL, "the answer is a bool")


## The web branch of open_form_url hands eval's result to js_said_opened and
## no longer demands TYPE_BOOL (the check that turned every open into "no tab").
func _source(a) -> void:
	var source := FileAccess.get_file_as_string(MAIN_PATH)
	var start := source.find("static func open_form_url(")
	a.is_true(start >= 0, "open_form_url is still in Main")
	if start < 0:
		return
	var end := source.find("\nfunc ", start + 1)
	var end2 := source.find("\nstatic func ", start + 1)
	if end < 0 or (end2 >= 0 and end2 < end):
		end = end2
	var body := source.substr(start, (end - start) if end > 0 else -1)
	a.is_true(body.contains("JavaScriptBridge.eval("), "open_form_url still asks the page through JavaScriptBridge.eval")
	a.is_true(body.contains("js_said_opened("), "open_form_url reads eval's answer with js_said_opened")
	a.is_true(not body.contains("TYPE_BOOL"), "open_form_url no longer requires a TYPE_BOOL answer")
	a.is_true(body.contains("window.open(u,\\\"_blank\\\")"), "the page script is unchanged: window.open(u,\"_blank\")")
	a.is_true(body.contains("OS.shell_open(url) == OK"), "the desktop branch is unchanged")
	a.equals(source.count("js_said_opened("), 2, "js_said_opened is defined once and used once, in open_form_url")
