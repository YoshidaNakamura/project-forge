extends RefCounted

## Batch 75 (written by Game Lab 28/11/2026 from the spec, before the change).
## Seen on the Epic exe in seven languages: the briefing card names its
## speaker in the language ("Ilyan, supervisor de la bahía, grabación"), and
## the shift log heads the same line in English ("BAY SUPERVISOR ILYAN,
## RECORDED"). The log put the name in capitals first and looked the capitals
## up, and no translation is filed under the capitals.
##
## The spec:
##   1. in every language the game ships, the shift log heads each chapter's
##      recorded briefing with the speaker's name in that language, in
##      capitals, and no longer with the English one;
##   2. the headings the game writes itself (HOW THE SHIFT RUNS, END OF SHIFT)
##      still read in the language;
##   3. the cast's lines (Mara) are headed as before, in every language;
##   4. the dialogue card's tab is unchanged: the name in the language, as
##      written;
##   5. in English nothing changes;
##   6. a heading whose translation is filed under its capitals only still
##      reads in the language, as it did before.

const LANGUAGES := ["vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const CHAPTERS := [
	"res://content/chapter_1.json",
	"res://content/chapter_2.json",
	"res://content/chapter_3.json",
]
const OWN_HEADINGS := ["HOW THE SHIFT RUNS", "END OF SHIFT"]
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var speakers := _briefing_speakers(a)
	if speakers.size() != CHAPTERS.size():
		return
	var main = _boot(a)
	if main == null:
		return
	main._dismiss_title()
	a.is_true(main.shift_log != null, "Main has its shift log (the test's own setup)")
	a.is_true(main.dialogue != null, "Main has its dialogue panel (the test's own setup)")
	if main.shift_log == null or main.dialogue == null:
		_shutdown(main)
		return

	_test_english_is_as_it_was(a, main, speakers)
	for language in LANGUAGES:
		TranslationServer.set_locale(language)
		_test_briefing_speakers(a, main, speakers, language)
		_test_own_headings(a, main, language)
		_test_heading_given_in_small_letters(a, main, language)
		_test_cast(a, main, language)
		_test_card_tab(a, main, speakers, language)
	TranslationServer.set_locale("en")
	_test_the_real_record(a, main, speakers[0])
	TranslationServer.set_locale("en")
	_shutdown(main)


func _briefing_speakers(a) -> Array:
	var speakers: Array = []
	for path in CHAPTERS:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		var speaker := ""
		if typeof(parsed) == TYPE_DICTIONARY:
			speaker = String((parsed.get("briefing", {}) as Dictionary).get("speaker", ""))
		a.is_true(not speaker.is_empty(), "%s names who speaks its briefing (the test's own setup)" % path)
		if not speaker.is_empty():
			speakers.append(speaker)
	return speakers


## What the log shows for one line, markup and all.
func _log_text(main, speaker: String, body: String) -> String:
	main.shift_log.configure("TEST", [{"speaker": speaker, "body": body}], {})
	var label := main.shift_log.get_node_or_null("Root/Body") as RichTextLabel
	return label.text if label != null else ""


func _test_english_is_as_it_was(a, main, speakers: Array) -> void:
	TranslationServer.set_locale("en")
	for speaker in speakers:
		var text := _log_text(main, speaker, "A line.")
		a.is_true(
			text.contains(String(speaker).to_upper()),
			"en: the log heads the briefing with %s" % String(speaker).to_upper()
		)


func _test_briefing_speakers(a, main, speakers: Array, language: String) -> void:
	for speaker in speakers:
		var named := String(TranslationServer.translate(speaker))
		a.is_true(
			named != String(speaker) and not named.is_empty(),
			"%s: \"%s\" has a translation (the test's own setup)" % [language, speaker]
		)
		if named == String(speaker) or named.is_empty():
			continue
		var text := _log_text(main, speaker, "A line.")
		a.is_true(
			text.contains(named.to_upper()),
			"%s: the log heads the briefing with %s" % [language, named.to_upper()]
		)
		a.is_true(
			not text.contains(String(speaker).to_upper()),
			"%s: the log no longer heads the briefing with the English %s" % [language, String(speaker).to_upper()]
		)
		a.is_true(text.contains("A line."), "%s: the briefing's words are still under its heading" % language)


func _test_own_headings(a, main, language: String) -> void:
	for heading in OWN_HEADINGS:
		var named := String(TranslationServer.translate(heading))
		a.is_true(named != heading, "%s: %s has a translation (the test's own setup)" % [language, heading])
		var text := _log_text(main, heading, "A line.")
		a.is_true(text.contains(named), "%s: the log still heads %s as %s" % [language, heading, named])
		if named != heading:
			a.is_true(not text.contains(heading), "%s: the log does not show %s in English" % [language, heading])


## A heading that read in the language before still does: one handed over in
## small letters, whose translation is filed under its capitals only.
func _test_heading_given_in_small_letters(a, main, language: String) -> void:
	var named := String(TranslationServer.translate("HOW THE SHIFT RUNS"))
	a.equals(
		String(TranslationServer.translate("How the shift runs")), "How the shift runs",
		"%s: no translation is filed under the small letters (the test's own setup)" % language
	)
	var text := _log_text(main, "How the shift runs", "A line.")
	a.is_true(text.contains(named), "%s: a heading given in small letters still reads %s" % [language, named])


## The cast's names have no translation: the same heading in every language.
func _test_cast(a, main, language: String) -> void:
	TranslationServer.set_locale("en")
	var english := _log_text(main, "Mara", "A line.")
	TranslationServer.set_locale(language)
	var text := _log_text(main, "Mara", "A line.")
	a.is_true(english.contains("MARA"), "en: Mara's line is headed MARA (the test's own setup)")
	a.equals(text, english, "%s: Mara's line is headed as it is in English" % language)


func _test_card_tab(a, main, speakers: Array, language: String) -> void:
	for speaker in speakers:
		main.dialogue.present(speaker, "A line.")
		a.equals(
			String(main.dialogue.speaker_label.text),
			String(TranslationServer.translate(speaker)),
			"%s: the card's tab names the speaker as the translation writes it" % language
		)
		main.dialogue.dismiss()


## Not a made-up line: the record the game itself kept of chapter 1's
## briefing, shown the way L shows it.
func _test_the_real_record(a, main, speaker: String) -> void:
	var transcript: Array = main._transcript
	var recorded := false
	for entry in transcript:
		if typeof(entry) == TYPE_DICTIONARY and String(entry.get("speaker", "")) == speaker:
			recorded = true
	a.is_true(recorded, "the game's own record holds the briefing under \"%s\" (the test's own setup)" % speaker)
	if not recorded:
		return
	for language in ["es", "ja"]:
		TranslationServer.set_locale(language)
		main.shift_log.configure(String(main.content.get("title", "")), transcript, main._log_headings())
		var label := main.shift_log.get_node_or_null("Root/Body") as RichTextLabel
		var text := label.text if label != null else ""
		var named := String(TranslationServer.translate(speaker)).to_upper()
		a.is_true(text.contains(named), "%s: the game's own record is headed %s" % [language, named])
		a.is_true(
			not text.contains(speaker.to_upper()),
			"%s: the game's own record is not headed %s" % [language, speaker.to_upper()]
		)


func _boot(a):
	TranslationServer.set_locale("en")
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if tree == null or packed == null:
		a.is_true(false, "scenes/main.tscn should load in a SceneTree")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name) as Node
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test("user://saves_test_lo75_%d" % Time.get_ticks_usec())
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _shutdown(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
