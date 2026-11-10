extends RefCounted

## Words the game no longer says (oss backlog item 13, the part still open on
## 10/11: no test scanned for them). Build 68 (58adafb, fault 2) renamed the
## HUD's threshold lines from "ACTION n" to AMBER ALERT / RED ALERT, and the
## duties are named by their own words, not as a "duty route". This scans
## every English source string a player can read - the interface catalogue
## (localization/ui.pot) and the story (content/*.json, content/copy) - so
## an old term coming back in a new line fails here, with its file.
## Add a term to BANNED when a word is retired.

const BANNED := [
	{"name": "duty route", "pattern": "(?i)\\bduty routes?\\b"},
	{"name": "ACTION n", "pattern": "\\bACTION [0-9]"},
]


func run(a) -> void:
	var rules: Array = []
	for term in BANNED:
		var re := RegEx.new()
		a.equals(re.compile(String(term["pattern"])), OK, "'%s' compiles" % term["name"])
		rules.append([String(term["name"]), re])
	# The scanner itself catches the old words (so a green run means absence).
	a.equals(_hits(rules, "Follow the duty route to C-17."), ["duty route"], "The scan finds 'duty route'")
	a.equals(_hits(rules, "ACTION 3 - lockdown"), ["ACTION n"], "The scan finds 'ACTION 3'")
	a.equals(_hits(rules, "ACTIONS 0/7 · AMBER ALERT"), [], "...and not today's HUD words")

	var scanned := 0
	for line in _ui_source_strings():
		scanned += 1
		for name in _hits(rules, line):
			a.is_true(false, "localization/ui.pot says '%s': %s" % [name, line.left(80)])
	for path in _content_files():
		var strings: Array = []
		_collect(JSON.parse_string(FileAccess.get_file_as_string(path)), strings)
		for line in strings:
			scanned += 1
			for name in _hits(rules, String(line)):
				a.is_true(false, "%s says '%s': %s" % [path, name, String(line).left(80)])
	a.is_true(scanned > 500, "The scan read the game's words (%d strings)" % scanned)


func _hits(rules: Array, text: String) -> Array:
	var names: Array = []
	for rule in rules:
		if (rule[1] as RegEx).search(text) != null:
			names.append(rule[0])
	return names


func _ui_source_strings() -> Array:
	var out: Array = []
	var text := FileAccess.get_file_as_string("res://localization/ui.pot")
	for raw in text.split("\n"):
		var line := String(raw)
		if line.begins_with("msgid \"") and line.length() > 8:
			out.append(line.substr(7, line.length() - 8))
	return out


func _content_files() -> Array:
	var out: Array = []
	for dir_path in ["res://content", "res://content/copy"]:
		if not DirAccess.dir_exists_absolute(dir_path):
			continue
		for file_name in DirAccess.get_files_at(dir_path):
			if file_name.ends_with(".json"):
				out.append("%s/%s" % [dir_path, file_name])
	return out


func _collect(value: Variant, out: Array) -> void:
	match typeof(value):
		TYPE_STRING:
			out.append(value)
		TYPE_ARRAY:
			for item in value:
				_collect(item, out)
		TYPE_DICTIONARY:
			for key in value:
				_collect(value[key], out)
