extends RefCounted

## Batch 73 (27/11/2026): shift one's audit cache says which key opened
## incident SB-17. The true report calls the 23:19 breach "a cover, not a
## cause"; until this batch no line said who opened the incident, so "a cover"
## rested on a link the player had to supply. The cache now carries it: the
## same Command key (C0-ASH) that moved BIO-6 at 23:12 opened SB-17 at 23:19.
## Two strings, in the English source and in every translation:
##   - the audit cache readout (interactions.recover_audit.text) ends its
##     23:19 line with the key's code;
##   - the clue filed from it (clues.command_access.body) says the incident
##     was opened on the same key.
## Nothing else about the case moves: answer, budget and other clues are
## checked by the tests that already own them.

const SOURCE := "res://content/chapter_1.json"
const OVERLAYS := "res://localization/content"

const READOUT_EN := "AUDIT CACHE · BAY C | 23:12 lane power, Lane 2, key C0-ASH, class K-BLACK | 23:14 transfer verified | 23:16 seal C-17 certificate reissued | 23:18 outer cage, badge MV-04 (VALE, M.) | 23:19 incident SB-17 opened against MV-04, key C0-ASH. The operator field your manifest left blank is filled in here: a C0 key, Command's own. Before you file, there is room for one thing nobody asked you to do."
const CLUE_EN := "The cache carries what the working manifest left blank: 23:12, lane power to Lane 2, key C0-ASH, class K-BLACK. Then 23:14 transfer verified, 23:18 outer cage opened on badge MV-04, 23:19 incident SB-17 opened on the same key against MV-04 for loss of seal integrity at C-17. Three lines above the incident, the C-17 seal certificate was reissued at 23:16. C0 is Command's own key series; no desk on this deck holds one."

## The word each translation already uses for "key" in these two strings.
const KEY_WORD := {
	"vi": "khoá",
	"es": "clave",
	"pt_BR": "chave",
	"fr": "clé",
	"de": "Schlüssel",
	"ru": "ключ",
	"zh_CN": "密钥",
	"ja": "キー",
}


func run(a) -> void:
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	a.is_true(typeof(source) == TYPE_DICTIONARY, "chapter_1 loads")
	if typeof(source) != TYPE_DICTIONARY:
		return
	var readout := ""
	for action in source.get("interactions", []):
		if String(action.get("id", "")) == "recover_audit":
			readout = String(action.get("text", ""))
	var clue := ""
	for entry in source.get("clues", []):
		if String(entry.get("id", "")) == "command_access":
			clue = String(entry.get("body", ""))
	a.equals(readout, READOUT_EN, "[source] the audit cache readout names the key that opened SB-17")
	a.equals(clue, CLUE_EN, "[source] the clue says SB-17 was opened on the same key")

	var english: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/en/chapter_1.json" % OVERLAYS))
	a.is_true(typeof(english) == TYPE_DICTIONARY, "[en] chapter_1 overlay loads")
	if typeof(english) == TYPE_DICTIONARY:
		a.equals(String(english.get("interactions.recover_audit.text", "")), READOUT_EN, "[en] the readout matches the source")
		a.equals(String(english.get("clues.command_access.body", "")), CLUE_EN, "[en] the clue matches the source")

	var checked := 0
	for code in KEY_WORD:
		var overlay: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/chapter_1.json" % [OVERLAYS, code]))
		a.is_true(typeof(overlay) == TYPE_DICTIONARY, "[%s] chapter_1 overlay loads" % code)
		if typeof(overlay) != TYPE_DICTIONARY:
			continue
		checked += 1
		var word := String(KEY_WORD[code])
		var said_readout := String(overlay.get("interactions.recover_audit.text", ""))
		var said_clue := String(overlay.get("clues.command_access.body", ""))

		# The readout keeps its six fields and prints the key's code twice:
		# once on the 23:12 line as before, once on the 23:19 line.
		var fields := _fields(said_readout)
		a.equals(fields.size(), 6, "[%s] the readout keeps its six fields" % code)
		a.equals(said_readout.count("C0-ASH"), 2, "[%s] the readout prints C0-ASH twice" % code)
		if fields.size() == 6:
			a.is_true(String(fields[1]).contains("C0-ASH"), "[%s] the 23:12 field still carries C0-ASH" % code)
			var last := String(fields[5])
			a.is_true(last.contains("23:19") and last.contains("SB-17") and last.contains("MV-04"),
				"[%s] the 23:19 field keeps 23:19, SB-17 and MV-04 (%s)" % [code, last.left(60)])
			var at_incident := last.find("SB-17")
			var at_key := last.find("C0-ASH")
			var at_field := last.find("C0", at_key + 6) if at_key >= 0 else -1
			a.is_true(at_key >= 0, "[%s] the 23:19 field names C0-ASH" % code)
			a.is_true(at_key >= 0 and last.substr(0, at_key).contains(word),
				"[%s] the 23:19 field calls it a key ('%s') before the code" % [code, word])
			# The code sits in the incident's own sentence, before the sentence
			# about the operator field (which speaks of "a C0 key", no -ASH).
			a.is_true(at_incident >= 0 and at_key >= 0 and at_field > at_key,
				"[%s] C0-ASH comes on the incident line, before the operator-field sentence" % code)

		# The clue: between 23:19 and the 23:16 sentence that follows it, the
		# incident is opened on a key. That stretch had no key in it before.
		var from := said_clue.find("23:19")
		var to := said_clue.find("23:16", from)
		a.is_true(from >= 0 and to > from, "[%s] the clue still runs 23:19 then 23:16" % code)
		if from >= 0 and to > from:
			var stretch := said_clue.substr(from, to - from)
			a.is_true(stretch.contains("SB-17") and stretch.contains("MV-04") and stretch.contains("C-17"),
				"[%s] the clue's 23:19 stretch keeps SB-17, MV-04 and C-17" % code)
			a.is_true(stretch.contains(word),
				"[%s] the clue's 23:19 stretch says the incident was opened on a key ('%s'): %s" % [code, word, stretch.left(70)])
		# The clue does not gain a second copy of the code: "the same key"
		# points back at the one on the 23:12 line.
		a.equals(said_clue.count("C0-ASH"), 1, "[%s] the clue prints C0-ASH once" % code)
		a.equals(said_clue.count("SB-17"), 1, "[%s] the clue names SB-17 once" % code)
	a.equals(checked, 8, "all eight translations were checked")


func _fields(text: String) -> Array:
	var out: Array = []
	for part in text.split("|"):
		out.append(String(part).strip_edges())
	return out
