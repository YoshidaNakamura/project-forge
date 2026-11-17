extends RefCounted

## The achievement list for the store portals (batch 33; written by Claude
## from SPEC-ACHIEVEMENTS.md before Cursor ran). Epic's rules, read on
## 17/11/2026 (research/phat-hanh-forge/EPIC-ACHIEVEMENTS-VA-ANH.md A1-A8):
## exactly 1,000 XP in total, each achievement a multiple of 5 from 5 to 200,
## a hidden flag, each text at most 256 characters, ids without banned
## symbols (camelCase for the bulk importer), and one list for every PC
## store. The spec adds: the list is the table below, plain ASCII English,
## no character's name in any text, every ending (and the set of them)
## hidden behind one generic locked text, and the list kept out of
## content/, where the story tests and the content loader read.

const LIST_PATH := "res://data/achievements.json"
const ENDINGS_PATH := "res://content/endings.json"
const CHAPTERS_PATH := "res://content/chapters.json"
const POT_PATH := "res://localization/ui.pot"
const PRESETS_PATH := "res://export_presets.cfg"
const FEATURE := "epic_achievements"
const ProgressService := preload("res://scripts/app/progress_service.gd")
const TEXT_FIELDS := ["locked_name", "locked_description", "unlocked_name", "unlocked_description"]
const KINDS := ["milestone", "side_scene", "replay", "ending", "all_endings"]
## The spec's table, in its order: [id, eos_id, xp, hidden, condition].
const SPEC := [
	["first_commit", "firstCommit", 10, false, {"kind": "milestone", "milestone": 2}],
	["board_opened", "boardOpened", 10, false, {"kind": "milestone", "milestone": 3}],
	["side_scene", "sideScene", 25, false, {"kind": "side_scene"}],
	["shift_one_filed", "shiftOneFiled", 60, false, {"kind": "milestone", "milestone": 4}],
	["shift_two_filed", "shiftTwoFiled", 80, false, {"kind": "milestone", "milestone": 5}],
	["shift_three_filed", "shiftThreeFiled", 100, false, {"kind": "milestone", "milestone": 6}],
	["run_finished", "runFinished", 100, false, {"kind": "milestone", "milestone": 7}],
	["replay_shift", "replayShift", 25, false, {"kind": "replay"}],
	["ending_obedience", "endingObedience", 80, true, {"kind": "ending", "ending": "obedience"}],
	["ending_scapegoat", "endingScapegoat", 80, true, {"kind": "ending", "ending": "scapegoat"}],
	["ending_ruin", "endingRuin", 80, true, {"kind": "ending", "ending": "ruin"}],
	["ending_redirect", "endingRedirect", 200, true, {"kind": "ending", "ending": "redirect"}],
	["all_endings", "allEndings", 150, true, {"kind": "all_endings", "endings": ["obedience", "scapegoat", "ruin", "redirect"]}],
]
## Which milestone constant each milestone achievement stands on: a
## renumbering in progress_service.gd must fail here, not drift silently.
const ON_MILESTONE := {
	"first_commit": "FIRST_COMMIT",
	"board_opened": "BOARD_OPENED",
	"shift_one_filed": "SHIFT1_FILED",
	"shift_two_filed": "SHIFT2_FILED",
	"shift_three_filed": "SHIFT3_FILED",
	"run_finished": "ENDING",
}


func run(a) -> void:
	a.is_true(FileAccess.file_exists(LIST_PATH), "the list is at %s" % LIST_PATH)
	if not FileAccess.file_exists(LIST_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST_PATH))
	a.is_true(typeof(parsed) == TYPE_DICTIONARY, "the list parses as a JSON object")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	a.is_true(_whole(parsed.get("schema_version")) and int(parsed.get("schema_version")) == 1, "the list's schema_version is 1")
	var raw: Variant = (parsed as Dictionary).get("achievements")
	a.is_true(typeof(raw) == TYPE_ARRAY, "the list holds an 'achievements' array")
	if typeof(raw) != TYPE_ARRAY:
		return
	var list: Array = []
	for entry in raw:
		a.is_true(typeof(entry) == TYPE_DICTIONARY, "every achievement is an object")
		if typeof(entry) == TYPE_DICTIONARY:
			list.append(entry)
	_the_table(a, list)
	_epic_rules(a, list)
	_hidden(a, list)
	_endings(a, list)
	_milestones(a, list)
	_side_scenes_exist(a)
	_no_names(a, list)
	_not_player_text(a, list)
	_where_it_lives(a)
	_only_the_epic_preset_has_the_tags(a)


## Exactly the spec's table, in its order.
func _the_table(a, list: Array) -> void:
	var ids: Array = []
	for entry in list:
		ids.append(String((entry as Dictionary).get("id", "")))
	var want: Array = []
	for row in SPEC:
		want.append(String(row[0]))
	a.equals(ids, want, "the list is the spec's thirteen ids, in the spec's order")
	for row in SPEC:
		var entry := _find(list, String(row[0]))
		if entry.is_empty():
			continue
		var id := String(row[0])
		a.equals(String(entry.get("eos_id", "")), String(row[1]), "%s: eos_id is the spec's" % id)
		a.is_true(_whole(entry.get("xp")) and int(entry.get("xp")) == int(row[2]), "%s: %d XP as the spec says (got %s)" % [id, row[2], str(entry.get("xp"))])
		a.is_true(typeof(entry.get("hidden")) == TYPE_BOOL and bool(entry.get("hidden")) == bool(row[3]), "%s: hidden is %s" % [id, str(row[3])])
		a.equals(_canonical(entry.get("condition")), _canonical(row[4]), "%s: the condition is the spec's" % id)


## Epic's own rules, independent of the table.
func _epic_rules(a, list: Array) -> void:
	a.is_true(list.size() >= 8 and list.size() <= 15, "between 8 and 15 achievements (%d)" % list.size())
	var total := 0
	var ids := {}
	var eos := {}
	var names := {}
	var id_re := RegEx.create_from_string("^[a-z0-9_]+$")
	var eos_re := RegEx.create_from_string("^[a-z][A-Za-z0-9]*$")
	var ascii := RegEx.create_from_string("^[\\x20-\\x7E]+$")
	for entry in list:
		var id := String(entry.get("id", ""))
		var xp: Variant = entry.get("xp")
		a.is_true(_whole(xp), "%s: XP is a whole number (%s)" % [id, str(xp)])
		if _whole(xp):
			total += int(xp)
			a.is_true(int(xp) >= 5 and int(xp) <= 200, "%s: XP %d is from 5 to 200" % [id, int(xp)])
			a.equals(int(xp) % 5, 0, "%s: XP %d is a multiple of 5" % [id, int(xp)])
		a.is_true(id_re.search(id) != null and id.length() <= 256, "'%s' matches ^[a-z0-9_]+$" % id)
		a.is_true(not ids.has(id), "'%s' is used once" % id)
		ids[id] = true
		var eos_id := String(entry.get("eos_id", ""))
		a.is_true(eos_re.search(eos_id) != null and eos_id.length() <= 256, "%s: eos_id '%s' is camelCase letters and digits" % [id, eos_id])
		a.equals(eos_id, _camel(id), "%s: eos_id is the id in camelCase" % id)
		a.is_true(not eos.has(eos_id), "eos_id '%s' is used once" % eos_id)
		eos[eos_id] = true
		for field in TEXT_FIELDS:
			var value: Variant = entry.get(field)
			a.is_true(typeof(value) == TYPE_STRING, "%s: %s is a string" % [id, field])
			var text := String(value) if typeof(value) == TYPE_STRING else ""
			a.is_true(not text.strip_edges().is_empty(), "%s: %s is not empty" % [id, field])
			a.is_true(text.length() <= 256, "%s: %s is at most 256 characters (%d)" % [id, field, text.length()])
			a.is_true(text.is_empty() or ascii.search(text) != null, "%s: %s is plain ASCII: %s" % [id, field, text])
			a.equals(text, text.strip_edges(), "%s: %s has no leading or trailing space" % [id, field])
		var shown := String(entry.get("unlocked_name", ""))
		a.is_true(not names.has(shown), "the name '%s' is used once" % shown)
		names[shown] = true
	a.equals(total, 1000, "the XP adds up to exactly 1,000 (platinum is Epic's own, outside it)")


## Every ending, and the set of them, is hidden; while hidden each shows the
## same generic locked pair, which says nothing about any one of them.
func _hidden(a, list: Array) -> void:
	var locked_pairs := {}
	var shown_texts := {}
	for entry in list:
		shown_texts[String(entry.get("unlocked_name", ""))] = true
		shown_texts[String(entry.get("unlocked_description", ""))] = true
	for entry in list:
		var id := String(entry.get("id", ""))
		var kind := String((entry.get("condition", {}) as Dictionary).get("kind", "")) if typeof(entry.get("condition")) == TYPE_DICTIONARY else ""
		if kind == "ending" or kind == "all_endings":
			a.is_true(bool(entry.get("hidden", false)), "%s (an ending) is hidden" % id)
		if not bool(entry.get("hidden", false)):
			continue
		var pair := "%s | %s" % [String(entry.get("locked_name", "")), String(entry.get("locked_description", ""))]
		locked_pairs[pair] = true
		a.is_true(not shown_texts.has(String(entry.get("locked_name", ""))), "%s: the locked name is not any unlocked text" % id)
		a.is_true(not shown_texts.has(String(entry.get("locked_description", ""))), "%s: the locked description is not any unlocked text" % id)
	a.equals(locked_pairs.size(), 1, "every hidden achievement shows the same locked name and description (%s)" % str(locked_pairs.keys()))


## The ending ids are content/endings.json's, all four of them, and the set
## achievement asks for exactly those.
func _endings(a, list: Array) -> void:
	var content: Variant = JSON.parse_string(FileAccess.get_file_as_string(ENDINGS_PATH))
	a.is_true(typeof(content) == TYPE_DICTIONARY and typeof(content.get("endings")) == TYPE_DICTIONARY, "content/endings.json reads")
	if typeof(content) != TYPE_DICTIONARY or typeof(content.get("endings")) != TYPE_DICTIONARY:
		return
	var authored: Array = (content["endings"] as Dictionary).keys()
	authored.sort()
	a.equals(authored.size(), 4, "the content has four endings")
	var single: Array = []
	var sets: Array = []
	for entry in list:
		if typeof(entry.get("condition")) != TYPE_DICTIONARY:
			a.is_true(false, "%s: the condition is an object" % String(entry.get("id", "")))
			continue
		var condition: Dictionary = entry["condition"]
		var kind := String(condition.get("kind", ""))
		a.is_true(kind in KINDS, "%s: the condition kind '%s' is one the spec names" % [String(entry.get("id", "")), kind])
		if kind == "ending":
			single.append(String(condition.get("ending", "")))
		elif kind == "all_endings":
			var named: Array = []
			if typeof(condition.get("endings")) == TYPE_ARRAY:
				for e in condition["endings"]:
					named.append(String(e))
			sets.append(named)
	single.sort()
	a.equals(single, authored, "one achievement per authored ending, no more")
	a.equals(sets.size(), 1, "one achievement for the whole set of endings")
	for named in sets:
		var sorted_named: Array = (named as Array).duplicate()
		sorted_named.sort()
		a.equals(sorted_named, authored, "the set achievement names each authored ending once")


## The milestone values are ProgressService's own constants, one achievement each.
func _milestones(a, list: Array) -> void:
	var constants: Dictionary = (ProgressService as Script).get_script_constant_map()
	var seen := {}
	for entry in list:
		if typeof(entry.get("condition")) != TYPE_DICTIONARY:
			continue
		var condition: Dictionary = entry["condition"]
		if String(condition.get("kind", "")) != "milestone":
			continue
		var id := String(entry.get("id", ""))
		var value: Variant = condition.get("milestone")
		a.is_true(_whole(value) and int(value) >= 2 and int(value) <= 7, "%s: milestone %s is one of 2..7" % [id, str(value)])
		a.is_true(ON_MILESTONE.has(id), "%s: a milestone achievement the spec names" % id)
		if ON_MILESTONE.has(id) and _whole(value):
			a.equals(int(value), int(constants.get(String(ON_MILESTONE[id]), -1)),
				"%s stands on ProgressService.%s" % [id, String(ON_MILESTONE[id])])
		a.is_true(not seen.has(int(value) if _whole(value) else -1), "%s: no other achievement on milestone %s" % [id, str(value)])
		seen[int(value) if _whole(value) else -1] = true


## The side scene can happen in every shift: each chapter has at least one
## commit that sets side_channel_spent (Main.is_side_scene).
func _side_scenes_exist(a) -> void:
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTERS_PATH))
	var paths: Array = (listed as Dictionary).get("chapters", []) if typeof(listed) == TYPE_DICTIONARY else []
	a.is_true(paths.size() >= 3, "three chapters are registered")
	for path in paths:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(path)))
		var count := 0
		if typeof(data) == TYPE_DICTIONARY:
			for action in (data as Dictionary).get("interactions", []):
				if typeof(action) == TYPE_DICTIONARY and (action.get("set", []) as Array).has("side_channel_spent") \
						and bool(action.get("advances_time", false)):
					count += 1
		a.equals(count, 2, "%s has its two side scenes" % String(path))


## No text in the list names a character. The names come from the content:
## the board's Person cards, the people a player talks to, the speakers
## "X Supervisor Name, recorded", and the "NAME: " tags that open a line.
func _no_names(a, list: Array) -> void:
	var names := _character_names()
	a.is_true(names.size() >= 8, "the content scan found the cast's names (%s)" % str(names))
	var patterns: Array = []
	for name in names:
		patterns.append([String(name), RegEx.create_from_string("(?i)\\b%s\\b" % String(name))])
	for entry in list:
		for field in TEXT_FIELDS:
			var text := String(entry.get(field, ""))
			for pair in patterns:
				a.is_true((pair[1] as RegEx).search(text) == null,
					"%s: %s names '%s': %s" % [String(entry.get("id", "")), field, String(pair[0]), text])


func _character_names() -> Array:
	var found := {}
	var paths: Array = []
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTERS_PATH))
	if typeof(listed) == TYPE_DICTIONARY:
		for path in (listed as Dictionary).get("chapters", []):
			paths.append(String(path))
	paths.append(ENDINGS_PATH)
	var tag := RegEx.create_from_string("^([A-Z][A-Z]+):\\s")
	var recorded := RegEx.create_from_string("([A-Z][a-z]+), recorded$")
	for path in paths:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(path)))
		if typeof(data) != TYPE_DICTIONARY:
			continue
		var board: Variant = (data as Dictionary).get("board", {})
		if typeof(board) == TYPE_DICTIONARY:
			for node in (board as Dictionary).get("nodes", []):
				if typeof(node) == TYPE_DICTIONARY and String(node.get("type", "")) == "Person":
					for word in String(node.get("label", "")).split(" ", false):
						if String(word).length() >= 3:
							found[String(word).to_lower()] = true
		for action in (data as Dictionary).get("interactions", []):
			if typeof(action) == TYPE_DICTIONARY and String(action.get("kind", "")) in ["person", "dialogue"]:
				found[String(action.get("target", "")).to_lower()] = true
		var strings: Array = []
		_collect(data, strings)
		for text in strings:
			var t := tag.search(String(text))
			if t != null:
				found[t.get_string(1).to_lower()] = true
			var r := recorded.search(String(text))
			if r != null:
				found[r.get_string(1).to_lower()] = true
	found.erase("")
	var names: Array = found.keys()
	names.sort()
	return names


## The texts are data for the store portals: none is an interface string.
func _not_player_text(a, list: Array) -> void:
	var pot := FileAccess.get_file_as_string(POT_PATH)
	a.is_true(pot.length() > 1000, "localization/ui.pot reads")
	for entry in list:
		for field in TEXT_FIELDS:
			var text := String(entry.get(field, ""))
			a.is_true(not pot.contains("msgid \"%s\"" % text), "%s: '%s' is not in ui.pot" % [String(entry.get("id", "")), text])


## Not in content/: test_banned_terms.gd and test_content_loader.gd read
## every .json there as story, and the list is not story.
func _where_it_lives(a) -> void:
	a.is_true(not LIST_PATH.begins_with("res://content/"), "the list is not under content/")
	var stray: Array = []
	for path in _files("res://content"):
		if String(path).get_file().to_lower().contains("achiev"):
			stray.append(path)
	a.equals(stray, [], "no achievement file under content/")


## Epic's parity rule: the itch and portal builds keep the tracker inert, so
## no preset but "Windows Epic" carries epic_achievements, and none of the four
## older presets carries epic_store either; "Windows Epic" carries both.
func _only_the_epic_preset_has_the_tags(a) -> void:
	var presets := ConfigFile.new()
	a.equals(presets.load(PRESETS_PATH), OK, "export_presets.cfg reads")
	var checked := 0
	var epic_seen := false
	for section in presets.get_sections():
		if not RegEx.create_from_string("^preset\\.[0-9]+$").search(section):
			continue
		checked += 1
		var name := String(presets.get_value(section, "name", ""))
		var features := String(presets.get_value(section, "custom_features", ""))
		if name == "Windows Epic":
			epic_seen = true
			a.is_true(features.contains(FEATURE), "%s (%s) carries %s" % [section, name, FEATURE])
			a.is_true(features.contains("epic_store"), "%s (%s) carries epic_store" % [section, name])
		else:
			a.is_true(not features.contains(FEATURE), "%s (%s) does not carry %s" % [section, name, FEATURE])
			a.is_true(not features.contains("epic_store"), "%s (%s) does not carry epic_store" % [section, name])
	a.is_true(epic_seen, "a preset named Windows Epic is there")
	a.is_true(checked >= 5, "the five export presets were read (%d)" % checked)


func _find(list: Array, id: String) -> Dictionary:
	for entry in list:
		if String((entry as Dictionary).get("id", "")) == id:
			return entry
	return {}


func _whole(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) != TYPE_FLOAT:
		return false
	return float(value) == floor(float(value))


func _camel(id: String) -> String:
	var parts := id.split("_", false)
	var out := ""
	for i in parts.size():
		var part := String(parts[i])
		out += part if i == 0 else part.substr(0, 1).to_upper() + part.substr(1)
	return out


## A value as JSON text with sorted keys, after one JSON round trip, so a
## literal int and the float a parsed file holds read the same.
func _canonical(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)), "", true)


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


func _files(dir_path: String) -> Array:
	var out: Array = []
	for file_name in DirAccess.get_files_at(dir_path):
		out.append("%s/%s" % [dir_path, file_name])
	for sub in DirAccess.get_directories_at(dir_path):
		out.append_array(_files("%s/%s" % [dir_path, sub]))
	return out
