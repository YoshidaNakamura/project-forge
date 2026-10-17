extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")

var _fixture_paths: Array[String] = []


func run(a) -> void:
	var result: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(result.get("ok", false), "Chapter 1 content should load: %s" % result)
	if not result.get("ok", false):
		return

	var chapter: Dictionary = result["value"]
	a.equals(chapter["id"], "cargo_seal_breach", "Chapter ID should match")
	a.equals(chapter["duties"].size(), 3, "Chapter should have exactly three duties")
	# Four core clues plus two decorative side-channel clues (spec section 11).
	a.equals(chapter["clues"].size(), 6, "Chapter should have exactly six clues")
	# Five core actions, two mutually exclusive optionals, and the report:
	# eight on offer against a budget of seven, so spending is a choice. And
	# one free read, the green lamp by the seal (R4-07).
	a.equals(chapter["interactions"].size(), 9, "Chapter should have exactly nine interactions")
	var free_reads: Array = []
	for entry in chapter["interactions"]:
		if not bool((entry as Dictionary).get("advances_time", true)):
			free_reads.append(String((entry as Dictionary).get("id", "")))
	a.equals(free_reads, ["read_seal_lamp"], "Shift 1's one free read is the lamp by the seal")
	a.equals(int(chapter.get("action_budget", 0)), 7, "and it costs nothing: the budget stays seven")

	var threshold_actions: Array = []
	for threshold in chapter["thresholds"]:
		threshold_actions.append(int(threshold["at_action"]))
	a.equals(threshold_actions, [3, 6], "Threshold actions should be 3 and 6")

	a.equals(chapter["board"]["nodes"].size(), 6, "Board should have exactly six nodes")
	# The true conclusion and two decoys, Mara's and Ilyan's (R4 story pass, P3).
	a.equals(chapter["reports"].size(), 3, "Chapter should have exactly three reports")
	a.equals(
		chapter["interactions"][chapter["interactions"].size() - 1]["kind"],
		"report",
		"The last interaction should be the report"
	)
	a.is_true(
		"contradicts" in chapter["clues"][3]["supports"],
		"Command access clue should declare the contradicts relation"
	)

	for required_key in ContentLoader.REQUIRED_KEYS:
		var missing_key_chapter: Dictionary = chapter.duplicate(true)
		missing_key_chapter.erase(required_key)
		var missing_key_path := "user://chapter_missing_%s.json" % required_key
		var missing_key_result := _load_json_fixture(missing_key_path, missing_key_chapter)
		a.is_true(not missing_key_result.get("ok", false), "Missing %s should be rejected" % required_key)
		a.is_true(
			required_key in missing_key_result.get("error", ""),
			"Missing-key error should identify %s" % required_key
		)

	var duplicate_interaction_chapter: Dictionary = chapter.duplicate(true)
	duplicate_interaction_chapter["interactions"][5]["id"] = duplicate_interaction_chapter["interactions"][0]["id"]
	var duplicate_result := _load_json_fixture(
		"user://chapter_duplicate_interaction.json",
		duplicate_interaction_chapter
	)
	a.is_true(not duplicate_result.get("ok", false), "Duplicate interaction IDs should be rejected")
	a.is_true(
		"interactions" in duplicate_result.get("error", ""),
		"Duplicate interaction error should explain the rejection"
	)

	var malformed_result := _load_text_fixture(
		"user://chapter_malformed.json",
		"{\n  \"id\": "
	)
	a.is_true(not malformed_result.get("ok", false), "Malformed JSON should be rejected")
	a.is_true(
		"line " in malformed_result.get("error", ""),
		"Malformed JSON error should include its line number"
	)

	var root_result := _load_text_fixture("user://chapter_array_root.json", "[]")
	a.is_true(not root_result.get("ok", false), "Non-Dictionary root should be rejected")

	var reports_null: Dictionary = chapter.duplicate(true)
	reports_null["reports"] = null
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_reports_null.json", reports_null),
		"reports",
		"Null reports should be rejected"
	)

	var scalar_clue: Dictionary = chapter.duplicate(true)
	scalar_clue["clues"][0] = 7
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_scalar_clue.json", scalar_clue),
		"clues[0]",
		"Scalar clue should be rejected"
	)

	var scalar_node: Dictionary = chapter.duplicate(true)
	scalar_node["board"]["nodes"][0] = "mara"
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_scalar_node.json", scalar_node),
		"board.nodes[0]",
		"Scalar board node should be rejected"
	)

	var duplicate_clue: Dictionary = chapter.duplicate(true)
	duplicate_clue["clues"][1]["id"] = duplicate_clue["clues"][0]["id"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_duplicate_clue.json", duplicate_clue),
		"clues",
		"Duplicate clue IDs should be rejected"
	)

	var duplicate_slot: Dictionary = chapter.duplicate(true)
	duplicate_slot["board"]["slots"][1]["id"] = duplicate_slot["board"]["slots"][0]["id"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_duplicate_slot.json", duplicate_slot),
		"board.slots",
		"Duplicate board slot IDs should be rejected"
	)

	var dangling_duty: Dictionary = chapter.duplicate(true)
	dangling_duty["interactions"][0]["complete_duties"] = ["missing_duty"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_dangling_duty.json", dangling_duty),
		"missing_duty",
		"Dangling interaction duty should be rejected"
	)

	var dangling_grant: Dictionary = chapter.duplicate(true)
	dangling_grant["interactions"][0]["grant_clues"] = ["missing_clue"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_dangling_grant.json", dangling_grant),
		"missing_clue",
		"Dangling interaction clue should be rejected"
	)

	var dangling_evidence: Dictionary = chapter.duplicate(true)
	dangling_evidence["board"]["nodes"][2]["evidence_id"] = "missing_clue"
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_dangling_evidence.json", dangling_evidence),
		"missing_clue",
		"Dangling node evidence should be rejected"
	)

	var dangling_clue_slot: Dictionary = chapter.duplicate(true)
	dangling_clue_slot["clues"][0]["slots"] = ["missing_slot"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_dangling_clue_slot.json", dangling_clue_slot),
		"missing_slot",
		"Dangling clue slot should be rejected"
	)

	# A clue's slot has to take the clue's own board node: camera_2314 is a
	# Time node, and ACTOR takes people and evidence (R3-01 - the evidence
	# card sent the player to a slot that refused the card).
	var refusing_slot: Dictionary = chapter.duplicate(true)
	a.equals(String(refusing_slot["clues"][2]["id"]), "camera_2314", "clues[2] is the 23:14 still")
	refusing_slot["clues"][2]["slots"] = ["actor", "sequence"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_refusing_slot.json", refusing_slot),
		"actor",
		"A clue slot that does not accept the clue's node type should be rejected"
	)

	var dangling_relation: Dictionary = chapter.duplicate(true)
	dangling_relation["board"]["allowed_relations"][0]["to"] = "missing_node"
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_dangling_relation.json", dangling_relation),
		"missing_node",
		"Dangling relation endpoint should be rejected"
	)

	var globally_undeclared_relation: Dictionary = chapter.duplicate(true)
	globally_undeclared_relation["board"]["allowed_relations"][0]["relation"] = "teleported"
	_assert_rejected(
		a,
		_load_json_fixture(
			"user://chapter_globally_undeclared_relation.json",
			globally_undeclared_relation
		),
		"teleported",
		"Relation absent from all clue declarations should be rejected"
	)

	var undeclared_relation: Dictionary = chapter.duplicate(true)
	undeclared_relation["clues"][3]["supports"].erase("contradicts")
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_undeclared_relation.json", undeclared_relation),
		"contradicts",
		"Relation absent from endpoint evidence should be rejected"
	)

	var dangling_report_clue: Dictionary = chapter.duplicate(true)
	dangling_report_clue["reports"][0]["required_clues"] = ["missing_clue"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_dangling_report_clue.json", dangling_report_clue),
		"missing_clue",
		"Dangling report clue should be rejected"
	)

	var dangling_report_slot: Dictionary = chapter.duplicate(true)
	dangling_report_slot["reports"][0]["required_slots"] = ["missing_slot"]
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_dangling_report_slot.json", dangling_report_slot),
		"missing_slot",
		"Dangling report slot should be rejected"
	)

	# A typo in a flag something waits on (R4-38).
	var unset_require: Dictionary = chapter.duplicate(true)
	(unset_require["interactions"][1]["requires"] as Array).append("seal_loged")
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_unset_require.json", unset_require),
		"seal_loged",
		"A required flag nothing sets should be rejected"
	)
	var unset_duty: Dictionary = chapter.duplicate(true)
	unset_duty["duties"][0]["complete_flag"] = "seal_loged"
	_assert_rejected(
		a,
		_load_json_fixture("user://chapter_unset_duty.json", unset_duty),
		"seal_loged",
		"A duty whose flag nothing sets should be rejected"
	)

	for fixture_path in _fixture_paths:
		a.is_true(
			not FileAccess.file_exists(fixture_path),
			"Fixture should be removed after loading: %s" % fixture_path
		)
	_test_other_chapter_shapes_load(a)
	_test_every_clue_slot_takes_its_node(a)
	_test_the_words(a)


## Values under these keys are ids and references, which the loader checks
## by other means; every other string in content/ is the player's to read.
const REFERENCE_KEYS := [
	"id", "kind", "target", "requires", "forbids", "set", "set_flags", "complete_duties",
	"grant_clues", "supports", "slots", "node_type", "relation", "from", "to", "evidence_id",
	"accepts", "required_clues", "required_slots", "complete_flag", "room_scene",
	"ambience_audio", "music_audio", "chapters", "mapping", "emblem",
]


## The words, checked against the house (R3-06 part A): Rask is they/them
## wherever a line is theirs or a clue names them; the ring has Bank A and
## Bank B and no Bank C; the game does not call itself a prototype or a
## build; the spelling is British; a dash is an em dash, not ' - '. Every
## player-facing string under `root`, so the next slip fails here and not in
## a reader's hands.
func _test_the_words(a, root: String = "res://content") -> void:
	var pronouns := RegEx.create_from_string("(?i)\\b(he|she|his|hers|him|her|himself|herself)\\b")
	var files := _json_files(root)
	a.is_true(files.size() >= 5, "%s should hold the chapters and the endings (found %d files)" % [root, files.size()])
	for path in files:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		a.is_true(parsed != null, "%s should parse" % path)
		if parsed == null:
			continue
		var file := path.get_file()
		var prose: Array = []
		_prose(parsed, file, prose)
		for entry in prose:
			_lint_words(a, String(entry[0]), String(entry[1]))
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		# Rask's lines, and the clues that name them.
		for interaction in (parsed as Dictionary).get("interactions", []):
			if typeof(interaction) != TYPE_DICTIONARY or String(interaction.get("target", "")) != "rask":
				continue
			var lines: Array = []
			_prose(interaction, "%s interaction %s" % [file, String(interaction.get("id", "?"))], lines)
			for entry in lines:
				_lint_pronouns(a, String(entry[0]), String(entry[1]), pronouns)
		for clue in (parsed as Dictionary).get("clues", []):
			if typeof(clue) != TYPE_DICTIONARY:
				continue
			if not String(clue.get("body", "")).contains("Rask") and not String(clue.get("title", "")).contains("Rask"):
				continue
			var lines: Array = []
			_prose(clue, "%s clue %s" % [file, String(clue.get("id", "?"))], lines)
			for entry in lines:
				_lint_pronouns(a, String(entry[0]), String(entry[1]), pronouns)


## 'Bank C' in any case: a terminal readout shouts in capitals.
var _bank_c := RegEx.create_from_string("(?i)\\bbank c\\b")
## One 're-' form (R4 story pass, P5): the game wrote 're-issued' beside
## 'Accessions are not reissued', and 're-open' beside 'reopens'. The closed
## form, as the protected line has it, for every word that has been written
## both ways or hyphenated.
var _re_hyphen := RegEx.create_from_string("(?i)\\bre-(issu|open|seed|certif)")


func _lint_words(a, where: String, text: String) -> void:
	a.is_true(_bank_c.search(text) == null, "%s: the ring has Bank A and Bank B, no 'Bank C'" % where)
	var lower := text.to_lower()
	for banned in ["prototype", "current build", "this build"]:
		a.is_true(not lower.contains(banned), "%s: the game does not call itself a '%s'" % [where, banned])
	a.is_true(not lower.contains("authoriz"), "%s: British spelling - 'authoris', not 'authoriz'" % where)
	a.is_true(not _has_hyphen_dash(text), "%s: a dash is an em dash (' — '), not ' - '" % where)
	var re_hit := _re_hyphen.search(text)
	a.is_true(re_hit == null, "%s: one 're-' form - 'reissue', 'reopen', 'reseed', 'recertify', not '%s'" % [
		where, re_hit.get_string() if re_hit != null else ""])


func _lint_pronouns(a, where: String, text: String, pronouns: RegEx) -> void:
	var hit := pronouns.search(text)
	a.is_true(hit == null, "%s: Rask is they/them, not '%s'" % [where, hit.get_string() if hit != null else ""])


## ' - ' as a dash: not one between two digits (a range like 23:14 - 23:18).
func _has_hyphen_dash(text: String) -> bool:
	var at := text.find(" - ")
	while at >= 0:
		var before := text[at - 1] if at > 0 else ""
		var after := text[at + 3] if at + 3 < text.length() else ""
		if not (before.is_valid_int() and after.is_valid_int()):
			return true
		at = text.find(" - ", at + 3)
	return false


## Every string under `value` that is the player's to read, with the path of
## keys that leads to it. Reference keys and authoring notes ("_...") are skipped.
func _prose(value: Variant, path: String, out: Array) -> void:
	match typeof(value):
		TYPE_STRING:
			out.append([path, value])
		TYPE_DICTIONARY:
			for key in value:
				var name := String(key)
				if name.begins_with("_") or name in REFERENCE_KEYS:
					continue
				_prose(value[key], "%s.%s" % [path, name], out)
		TYPE_ARRAY:
			for index in value.size():
				_prose(value[index], "%s[%d]" % [path, index], out)


## The .json files under `root`, subfolders included, in a stable order.
func _json_files(root: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return found
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		var path := root.path_join(name)
		if dir.current_is_dir():
			if not name.begins_with("."):
				found.append_array(_json_files(path))
		elif name.ends_with(".json"):
			found.append(path)
		name = dir.get_next()
	dir.list_dir_end()
	found.sort()
	return found


## Every registered chapter loads, and in each, every slot a clue names
## accepts the type of that clue's board node - the check above, asked of
## the shipped content.
func _test_every_clue_slot_takes_its_node(a) -> void:
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/chapters.json"))
	var paths: Array = (listed as Dictionary).get("chapters", []) if typeof(listed) == TYPE_DICTIONARY else []
	a.is_true(paths.size() >= 3, "Three chapters should be registered")
	for path in paths:
		var result: Dictionary = ContentLoader.load_chapter(String(path))
		a.is_true(result.get("ok", false), "%s should load: %s" % [path, result.get("error", "")])
		if not result.get("ok", false):
			continue
		var loaded: Dictionary = result["value"]
		var accepts_by_slot: Dictionary = {}
		for slot in loaded["board"]["slots"]:
			accepts_by_slot[slot["id"]] = slot["accepts"]
		for clue in loaded["clues"]:
			for slot_id in clue["slots"]:
				a.is_true(
					(accepts_by_slot.get(slot_id, []) as Array).has(clue["node_type"]),
					"%s: clue %s names slot %s, which does not take a %s node" % [
						loaded["id"], clue["id"], slot_id, clue["node_type"],
					]
				)


func _assert_rejected(a, result: Dictionary, error_fragment: String, message: String) -> void:
	a.is_true(not result.get("ok", false), message)
	a.is_true(
		error_fragment in result.get("error", ""),
		"%s; error should identify %s (actual: %s)" % [message, error_fragment, result]
	)


func _load_json_fixture(path: String, value: Variant) -> Dictionary:
	return _load_text_fixture(path, JSON.stringify(value))


func _load_text_fixture(path: String, text: String) -> Dictionary:
	_fixture_paths.append(path)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var result: Dictionary = ContentLoader.load_chapter(path)
	var absolute_path := ProjectSettings.globalize_path(path)
	DirAccess.remove_absolute(absolute_path)
	return result


func _test_other_chapter_shapes_load(a) -> void:
	# Chapter 1's counts must not be a hard requirement, or no second chapter can
	# ever exist. This builds a chapter with a deliberately different shape and
	# asserts the loader accepts it and derives the right action budget.
	var chapter: Dictionary = _base_chapter()
	chapter["id"] = "shape_check"
	chapter["duties"].append(
		# Its flag is one an action sets: the loader refuses a duty that can
		# never tick (R4-38).
		{"id": "duty_extra", "label": "Extra duty", "complete_flag": "camera_checked"}
	)
	chapter["thresholds"] = [
		{
			"id": "alarm_state",
			"at_action": 2,
			"set_flags": ["amber_alarm"],
			"hud_text": "ACTION 2",
			"caption": "[Amber klaxon]",
			"npc_line": "They heard you ask.",
		},
		{
			"id": "lockdown_state",
			"at_action": 4,
			"set_flags": ["red_lockdown"],
			"hud_text": "ACTION 4",
			"caption": "[Bulkhead lock]",
			"npc_line": "No more checks.",
		},
	]
	chapter["reports"].append(
		{
			"id": "third_theory",
			"label": "A third reading of the same evidence.",
			"required_clues": ["camera_2314"],
			"required_slots": ["actor"],
			"is_canonical": false,
		}
	)

	# This case is about DERIVATION, so the fixture must not carry the authored
	# budget it inherited from chapter 1 - with it erased, the loader falls back
	# to counting the advancing interactions.
	chapter.erase("action_budget")

	var result: Dictionary = _load_json_fixture("user://shape_check.json", chapter)
	a.is_true(
		result.get("ok", false),
		"A chapter with different counts must load (actual: %s)" % result.get("error", "")
	)
	if result.get("ok", false):
		var loaded: Dictionary = result["value"]
		a.equals(loaded["duties"].size(), 4, "Four duties should survive validation")
		a.equals(loaded["reports"].size(), 4, "Chapter 1's three hypotheses and the fixture's fourth should survive validation")
		a.equals(
			int(loaded.get("action_budget", 0)),
			8,
			"Action budget should be derived from time-advancing interactions"
		)

	# a threshold beyond the budget is still a real authoring error
	var overrun: Dictionary = _base_chapter()
	overrun["id"] = "shape_overrun"
	overrun["thresholds"] = [
		{
			"id": "alarm_state",
			"at_action": 99,
			"set_flags": ["amber_alarm"],
			"hud_text": "ACTION 99",
			"caption": "[Amber klaxon]",
			"npc_line": "Unreachable.",
		},
	]
	_assert_rejected(
		a,
		_load_json_fixture("user://shape_overrun.json", overrun),
		"exceeds the chapter action budget",
		"A threshold past the last action should be rejected"
	)


func _base_chapter() -> Dictionary:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	return (loaded["value"] as Dictionary).duplicate(true)
