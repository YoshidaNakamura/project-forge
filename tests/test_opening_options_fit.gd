extends RefCounted

## 09/12/2026: two new players (Minh's mother and a friend) got stuck in the
## shift-one opening. Three rewrites of its who / where / first-step lines
## are in tests/fixtures/opening_options.json, each in English and the eight
## shipped languages; the one named "chosen" is the one main.gd and the .po
## files carry. Minh picks the final words. Whichever he picks must already
## be safe to ship, so every option is held to the same rules here:
##
## - each line fits the 600 px row at the opening's 12 px text, in the
##   game's own face with the language's fallbacks, the first step with the
##   fitting's translated name in it (like PR #5's warned-row test);
## - the first step keeps one %s, and on a pad exactly one key token is
##   re-worded, and it is E (a stray capital C, B, L or R - Portuguese "E"
##   for "and" - would turn into a pad button);
## - the English four lines stay inside lo77's budget: at most 30 words and
##   20 seconds on screen;
## - a line that says UP is true: seal C-17 stands straight up from where the
##   player starts in the cargo room;
## - the chosen option is what the game shows, in every language.

const FIXTURE := "res://tests/fixtures/opening_options.json"
const LANGS := ["en", "de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const PARTS := ["who", "where", "step"]
const ROW_PX := 600.0
const FONT_SIZE := 12
const GOAL := "Do tonight's three tasks, then file the report."
const SEAL := "SEAL C-17"
const MAX_WORDS := 30
const MAX_SECONDS := 20.0
const LINE_SECONDS := 4.0
const WORDS_PER_SECOND := 1.5
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")


func run(a) -> void:
	var data := _load(a)
	if data.is_empty():
		return
	var options: Dictionary = data.get("options", {})
	a.equals(options.size(), 3, "options: three, no more (the brief's cap)")
	a.is_true(options.has(String(data.get("chosen", ""))), "options: 'chosen' names one of them")
	for id in options:
		var option: Dictionary = options[id]
		a.is_true(not String(option.get("why", "")).is_empty(), "[%s] says why a newcomer will not get stuck" % id)
		_test_complete(a, id, option)
		_test_english_budget(a, id, option)
		_test_pad_words(a, id, option)
		_test_up_is_true(a, id, option)
	_test_rows_fit(a, options)
	_test_chosen_is_shipped(a, options[String(data.get("chosen", "A"))] if options.has(String(data.get("chosen", ""))) else {})
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")


func _load(a) -> Dictionary:
	var text := FileAccess.get_file_as_string(FIXTURE)
	a.is_true(not text.is_empty(), "options: %s reads" % FIXTURE)
	var parsed: Variant = JSON.parse_string(text)
	a.is_true(parsed is Dictionary, "options: the fixture is a JSON object")
	return parsed if parsed is Dictionary else {}


func _test_complete(a, id: String, option: Dictionary) -> void:
	for part in PARTS:
		var words: Dictionary = option.get(part, {})
		for lang in LANGS:
			var line := String(words.get(lang, ""))
			a.is_true(not line.strip_edges().is_empty(), "[%s] %s has a %s line" % [id, lang, part])
			if lang != "en":
				a.is_true(line != String(words.get("en", "")), "[%s] %s %s is translated" % [id, lang, part])
			if part == "step":
				a.equals(line.count("%s"), 1, "[%s] %s first step has one %%s ('%s')" % [id, lang, line])
				a.equals(line.count("%"), 1, "[%s] %s first step has no other %% sign" % [id, lang])
			else:
				a.is_true(not line.contains("%"), "[%s] %s %s has no %% sign" % [id, lang, part])


func _hold(line: String) -> float:
	return maxf(LINE_SECONDS, float(line.split(" ", false).size()) / WORDS_PER_SECOND)


func _test_english_budget(a, id: String, option: Dictionary) -> void:
	var lines: Array[String] = [
		String(option["who"]["en"]),
		String(option["where"]["en"]),
		GOAL,
		String(option["step"]["en"]) % SEAL,
	]
	var words := 0
	var seconds := 0.0
	for line in lines:
		words += line.split(" ", false).size()
		seconds += _hold(line)
	a.is_true(words <= MAX_WORDS, "[%s] the four English lines are at most %d words (%d)" % [id, MAX_WORDS, words])
	a.is_true(seconds <= MAX_SECONDS + 0.001, "[%s] ...and at most %.0f s on screen (%.2f)" % [id, MAX_SECONDS, seconds])


## On a pad the first step is re-worded by InputGlyphs.line: exactly one
## token may change, and it is the E the line asks for.
func _test_pad_words(a, id: String, option: Dictionary) -> void:
	var was := InputGlyphs.pad
	InputGlyphs.pad = true
	for lang in LANGS:
		var line := String(option["step"][lang])
		var out := InputGlyphs.line(line)
		var head := 0
		while head < mini(line.length(), out.length()) and line[head] == out[head]:
			head += 1
		var tail := 0
		while tail < mini(line.length(), out.length()) - head \
				and line[line.length() - 1 - tail] == out[out.length() - 1 - tail]:
			tail += 1
		var changed := line.substr(head, line.length() - head - tail)
		var became := out.substr(head, out.length() - head - tail)
		a.equals(changed, "E", "[%s] %s: on a pad only the key E is re-worded ('%s' -> '%s')" % [id, lang, line, out])
		a.equals(became, InputGlyphs.key("E"), "[%s] %s: ...into the pad's E button" % [id, lang])
	InputGlyphs.pad = was


## "UP" in the English first step is a claim about the room: the seal stands
## above the player's start, and walking straight up passes its frame.
func _test_up_is_true(a, id: String, option: Dictionary) -> void:
	if not String(option["step"]["en"]).contains(" UP "):
		return
	var packed := load("res://scenes/cargo_room.tscn") as PackedScene
	a.is_true(packed != null, "[%s] the cargo room loads" % id)
	if packed == null:
		return
	var room := packed.instantiate()
	var player := room.get_node_or_null("Player") as Node2D
	var seal := room.get_node_or_null("InteractionAnchors/SealC17") as Node2D
	a.is_true(player != null and seal != null, "[%s] the room has its Player and SealC17" % id)
	if player != null and seal != null:
		a.equals(String(seal.get_meta("target_id", "")), "seal_c17", "[%s] SealC17 is seal_c17" % id)
		var frame: Rect2 = seal.get_meta("frame_rect", Rect2())
		a.is_true(seal.position.y < player.position.y - 64.0,
			"[%s] the seal is well above the start (%.0f vs %.0f)" % [id, seal.position.y, player.position.y])
		a.is_true(frame.has_area() and player.position.x >= frame.position.x and player.position.x <= frame.end.x,
			"[%s] straight up from the start (x %.0f) runs into the seal's frame %s" % [id, player.position.x, frame])
	room.free()


func _font() -> Font:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.default_font != null:
		return theme.default_font
	return ThemeDB.fallback_font


func _test_rows_fit(a, options: Dictionary) -> void:
	for lang in LANGS:
		TranslationServer.set_locale(lang)
		FontFallbacks.apply("" if lang == "en" else lang)
		var font := _font()
		a.is_true(font != null, "%s: a font to measure with" % lang)
		if font == null:
			continue
		var name := String(TranslationServer.translate(SEAL))
		a.is_true(not name.is_empty(), "%s: the seal has a name" % lang)
		for id in options:
			var option: Dictionary = options[id]
			for part in PARTS:
				var line := String(option[part][lang])
				if part == "step":
					line = line % name
				var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
				a.is_true(width <= ROW_PX, "[%s] %s %s fits the row: %.0f <= %.0f px ('%s')" % [id, lang, part, width, ROW_PX, line])


func _test_chosen_is_shipped(a, option: Dictionary) -> void:
	if option.is_empty():
		return
	var consts: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	var live := {
		"who": String(consts.get("OPENING_WHO", "")),
		"where": String(consts.get("OPENING_WHERE", "")),
		"step": String(consts.get("FIRST_STEP_HINT", "")),
	}
	for part in PARTS:
		a.equals(live[part], String(option[part]["en"]), "chosen: main.gd's %s line is the chosen option's" % part)
		for lang in LANGS:
			if lang == "en":
				continue
			TranslationServer.set_locale(lang)
			a.equals(String(TranslationServer.translate(live[part])), String(option[part][lang]),
				"chosen: ui.%s.po carries the chosen %s line" % [lang, part])
	TranslationServer.set_locale("en")
