extends RefCounted

## Words the game no longer says (oss backlog item 13, the part still open on
## 10/11: no test scanned for them). Build 68 (58adafb, fault 2) renamed the
## HUD's threshold lines from "ACTION n" to AMBER ALERT / RED ALERT, and the
## duties are named by their own words, not as a "duty route". This scans the
## English source a player can read - every msgid of the interface catalogue
## (localization/ui.pot, wrapped msgids joined) and every string of the story
## (content/, every .json at any depth) - so an old term coming back in a new
## line fails here, with its file. The translations (localization/content
## and the .po files) are not scanned: the terms are English.
## Add a term to BANNED when a word is retired.

const BANNED := [
	{"name": "duty route", "pattern": "(?i)\\bduty routes?\\b"},
	{"name": "ACTION n", "pattern": "\\bACTION [0-9]"},
]
## Lower bounds near today's counts (10/11: 232 msgids, 916 story strings),
## so a scan that silently reads much less fails.
const MIN_UI := 220
const MIN_CONTENT := 850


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
	a.equals(_msgids('msgid ""\n"Follow the duty "\n"route."\nmsgstr ""\n'), ["Follow the duty route."],
		"A wrapped msgid is read whole")

	var ui := _msgids(FileAccess.get_file_as_string("res://localization/ui.pot"))
	for line in ui:
		for name in _hits(rules, line):
			a.is_true(false, "localization/ui.pot says '%s': %s" % [name, String(line).left(80)])
	var story := 0
	for path in _json_files("res://content"):
		var strings: Array = []
		_collect(JSON.parse_string(FileAccess.get_file_as_string(path)), strings)
		story += strings.size()
		for line in strings:
			for name in _hits(rules, String(line)):
				a.is_true(false, "%s says '%s': %s" % [path, name, String(line).left(80)])
	a.is_true(ui.size() >= MIN_UI, "The scan read the interface's msgids (%d)" % ui.size())
	a.is_true(story >= MIN_CONTENT, "The scan read the story's strings (%d)" % story)


func _hits(rules: Array, text: String) -> Array:
	var names: Array = []
	for rule in rules:
		if (rule[1] as RegEx).search(text) != null:
			names.append(rule[0])
	return names


## Every non-empty msgid of a PO/POT text, its wrapped lines joined.
func _msgids(text: String) -> Array:
	var out: Array = []
	var current := ""
	var reading := false
	for raw in text.split("\n"):
		var line := String(raw).strip_edges()
		if line.begins_with("msgid \""):
			if reading and not current.is_empty():
				out.append(current)
			current = line.substr(7, line.length() - 8)
			reading = true
		elif reading and line.begins_with("\"") and line.ends_with("\""):
			current += line.substr(1, line.length() - 2)
		else:
			if reading and not current.is_empty():
				out.append(current)
			current = ""
			reading = false
	if reading and not current.is_empty():
		out.append(current)
	return out


func _json_files(dir_path: String) -> Array:
	var out: Array = []
	for file_name in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(".json"):
			out.append("%s/%s" % [dir_path, file_name])
	for sub in DirAccess.get_directories_at(dir_path):
		out.append_array(_json_files("%s/%s" % [dir_path, sub]))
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
