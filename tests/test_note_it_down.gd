extends RefCounted

## The code cards stop saying "Paste" (batch 16, task 1; written by Claude
## from the brief before Cursor's change). The game cannot copy a code - the
## words sit in the canvas and nothing calls the clipboard - yet three lines
## told the player to paste one. The itch page now reads "Note it down, then
## type it into the feedback form"; the cards say the same, in all nine
## languages, and no shipped line still says paste.

const EN := {
	"COMPLETION_CODE_HINT": "Note it down, then type it into the feedback form on the game's page.",
	"SHIFT_ONE_CODE_HINT": "Shift two is next. Note this code down, then type it into the feedback form on the game's page.",
	"PROGRESS_HINT": "Stopping here is fine: note it down, then type it into the feedback form on the game's page.",
}
const ORDER := ["COMPLETION_CODE_HINT", "SHIFT_ONE_CODE_HINT", "PROGRESS_HINT"]
const EXPECTED := {
	"vi": ["Hãy ghi lại mã này, rồi gõ vào form góp ý ở trang game.",
		"Tiếp theo là ca hai. Hãy ghi lại mã này, rồi gõ vào form góp ý ở trang game.",
		"Dừng ở đây cũng được: ghi lại mã này, rồi gõ vào form góp ý ở trang game."],
	"es": ["Anótalo y luego escríbelo en el formulario de opinión de la página del juego.",
		"Ahora sigue el turno dos. Anota este código y luego escríbelo en el formulario de opinión de la página del juego.",
		"Puedes parar aquí: anótalo y luego escríbelo en el formulario de opinión de la página del juego."],
	"pt_BR": ["Anote-o e depois digite-o no formulário de feedback da página do jogo.",
		"A seguir, o turno dois. Anote este código e depois digite-o no formulário de feedback da página do jogo.",
		"Pode parar aqui: anote-o e depois digite-o no formulário de feedback da página do jogo."],
	"fr": ["Notez-le, puis saisissez-le dans le formulaire de retour de la page du jeu.",
		"Ensuite : le deuxième quart. Notez ce code, puis saisissez-le dans le formulaire de retour de la page du jeu.",
		"Vous pouvez vous arrêter ici : notez-le, puis saisissez-le dans le formulaire de retour de la page du jeu."],
	"de": ["Notieren Sie ihn und tippen Sie ihn dann in das Feedback-Formular auf der Spielseite ein.",
		"Als Nächstes: die zweite Schicht. Notieren Sie diesen Code und tippen Sie ihn dann in das Feedback-Formular auf der Spielseite ein.",
		"Sie können hier aufhören: Notieren Sie den Code und tippen Sie ihn ins Feedback-Formular der Spielseite ein."],
	"ru": ["Запишите его, а затем введите в форму отзыва на странице игры.",
		"Дальше — вторая смена. Запишите этот код, а затем введите его в форму отзыва на странице игры.",
		"Можно остановиться здесь: запишите его, а затем введите в форму отзыва на странице игры."],
	"zh_CN": ["请把此码记下来，再填入游戏页面上的意见表。",
		"接下来是第二班。请把此码记下来，再填入游戏页面上的意见表。",
		"在这里停下也可以：请把此码记下来，再填入游戏页面上的意见表。"],
	"ja": ["コードをメモして、ゲームページのアンケートに入力してください。",
		"次は第二当直です。このコードをメモして、ゲームページのアンケートに入力してください。",
		"ここでやめてもかまいません。コードをメモして、ゲームページのアンケートに入力してください。"],
}
## The verb "paste" as each language's old lines wrote it.
const PASTE_WORDS := {
	"vi": ["dán "], "es": ["pégalo", "pega este"], "pt_BR": ["cole-o", "cole este"],
	"fr": ["collez"], "de": ["einfügen", "fügen sie"], "ru": ["вставьте"],
	"zh_CN": ["粘贴"], "ja": ["貼り付け"],
}
const FRG := "FRG-[0-9A-Z]{4}-[0-9A-Z]{4}"
const CompletionHelper := preload("res://tests/test_completion_code.gd")


func run(a) -> void:
	_constants(a)
	_translations(a)
	_no_paste_shipped(a)
	for code in ["en", "de", "ja"]:
		_last_card(a, code)
	TranslationServer.set_locale("en")


func _constants(a) -> void:
	var main_consts: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	var pause_consts: Dictionary = (load("res://scripts/ui/pause_canvas.gd") as Script).get_script_constant_map()
	a.equals(String(main_consts.get("COMPLETION_CODE_HINT", "")), EN["COMPLETION_CODE_HINT"], "The last card says note it down, then type it")
	a.equals(String(main_consts.get("SHIFT_ONE_CODE_HINT", "")), EN["SHIFT_ONE_CODE_HINT"], "Shift one's card says note this code down, then type it")
	a.equals(String(pause_consts.get("PROGRESS_HINT", "")), EN["PROGRESS_HINT"], "The pause and SETTINGS hint says note it down, then type it")
	# tools/extract_ui_strings.py collects a constant only from a line marked
	# "# i18n"; unmarked, a run of the tool dropped the pause hint from every
	# .po and the menu read it in English (found in batch 16).
	var marked := false
	for line in FileAccess.get_file_as_string("res://scripts/ui/pause_canvas.gd").split("\n"):
		if line.begins_with("const PROGRESS_HINT :="):
			marked = line.strip_edges().ends_with("# i18n")
	a.is_true(marked, "The pause hint's line is marked # i18n, so the string tool keeps it")


func _translations(a) -> void:
	for code in EXPECTED:
		TranslationServer.set_locale(code)
		for i in ORDER.size():
			var key: String = ORDER[i]
			a.equals(TranslationServer.translate(String(EN[key])), String(EXPECTED[code][i]),
				"%s: %s is translated as given" % [code, key])
	TranslationServer.set_locale("en")


## Nothing the game ships tells the player to paste: not the template's
## English, not any language's lines.
func _no_paste_shipped(a) -> void:
	var pot := FileAccess.get_file_as_string("res://localization/ui.pot")
	a.is_true(not pot.is_empty(), "ui.pot reads")
	var bad: Array[String] = []
	for line in pot.split("\n"):
		if (line.begins_with("msgid ") or line.begins_with("\"")) and line.to_lower().contains("paste"):
			bad.append(line)
	a.equals(bad, [] as Array[String], "No English interface line says paste")
	for code in PASTE_WORDS:
		var po := FileAccess.get_file_as_string("res://localization/ui.%s.po" % code)
		a.is_true(not po.is_empty(), "ui.%s.po reads" % code)
		var found: Array[String] = []
		for line in po.split("\n"):
			if not (line.begins_with("msgstr ") or line.begins_with("msgid ") or line.begins_with("\"")):
				continue
			var lower := line.to_lower()
			if lower.contains("paste"):
				found.append(line)
				continue
			for word in PASTE_WORDS[code]:
				if lower.contains(String(word)):
					found.append(line)
					break
		a.equals(found, [] as Array[String], "%s: no line still says paste" % code)
	for code in EXPECTED:
		var po := FileAccess.get_file_as_string("res://localization/ui.%s.po" % code)
		for key in ORDER:
			a.equals(po.count("msgid \"%s\"" % String(EN[key]).replace("\"", "\\\"")), 1,
				"%s: ui.%s.po carries the new %s once" % [code, code, key])
	for key in ORDER:
		a.equals(pot.count("msgid \"%s\"" % String(EN[key]).replace("\"", "\\\"")), 1, "ui.pot carries the new %s once" % key)


## The last card itself, in the language: the code, the new line, no paste.
func _last_card(a, code: String) -> void:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_note_it_down_%s_%d" % [code, Time.get_ticks_usec()])
	if main == null:
		a.is_true(false, "Main boots")
		return
	if code != "en":
		main.settings.set_language(code)
	main._dismiss_title()
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	main.pillars = [
		{"chapter_id": "a", "hypothesis": "x", "is_canonical": true},
		{"chapter_id": "b", "hypothesis": "y", "is_canonical": true},
		{"chapter_id": "c", "hypothesis": "z", "is_canonical": true},
	]
	main._ending = {"id": "redirect", "ok": true, "title": "T", "cards": []}
	main._present_ending_close()
	var body := String(main.dialogue.body_label.text) if main.dialogue != null else ""
	var want: String = String(EN["COMPLETION_CODE_HINT"]) if code == "en" else String(EXPECTED[code][0])
	a.is_true(RegEx.create_from_string(FRG).search(body) != null, "%s: the last card shows the FRG code" % code)
	a.is_true(body.contains(want), "%s: ...with the new line" % code)
	a.is_true(not body.to_lower().contains("paste"), "%s: ...and no paste" % code)
	if main.dialogue != null:
		main.dialogue.dismiss()
	helper._cleanup(main)
	TranslationServer.set_locale("en")
