extends RefCounted

## Shift one's closing card says shift two is next (Minh's choice, 11/11/2026,
## relayed by HP), no longer that stopping is fine: the old line invited a
## stranger to quit at the one point most of them reach. The pause menu keeps
## its own copy of the old line. The FS1 code still shows. No verdict hint.
## Written by Claude from the brief, before Cursor's change (batch 8). Batch 16
## changed only the expected words: "Paste" became "Note ... down, then type".

const ShiftOneCode := preload("res://tests/test_shift_one_code.gd")
const NEW_EN := "Shift two is next. Note this code down, then type it into the feedback form on the game's page."
const OLD_EN := "Stopping here is fine: note it down, then type it into the feedback form on the game's page."
const EXPECTED := {
	"vi": "Tiếp theo là ca hai. Hãy ghi lại mã này, rồi gõ vào form góp ý ở trang game.",
	"es": "Ahora sigue el turno dos. Anota este código y luego escríbelo en el formulario de opinión de la página del juego.",
	"pt_BR": "A seguir, o turno dois. Anote este código e depois digite-o no formulário de feedback da página do jogo.",
	"fr": "Ensuite : le deuxième quart. Notez ce code, puis saisissez-le dans le formulaire de retour de la page du jeu.",
	"de": "Als Nächstes: die zweite Schicht. Notieren Sie diesen Code und tippen Sie ihn dann in das Feedback-Formular auf der Spielseite ein.",
	"ru": "Дальше — вторая смена. Запишите этот код, а затем введите его в форму отзыва на странице игры.",
	"zh_CN": "接下来是第二班。请把此码记下来，再填入游戏页面上的意见表。",
	"ja": "次は第二当直です。このコードをメモして、ゲームページのアンケートに入力してください。",
}
## Words that would tell the player how their conclusions went.
const VERDICT_WORDS := ["correct", "right", "wrong", "true", "false", "good", "bad", "well done"]
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"


func run(a) -> void:
	_test_constants(a)
	_test_translations(a)
	_test_card_in(a, "en")
	_test_card_in(a, "vi")
	_test_card_in(a, "ja")
	TranslationServer.set_locale("en")


func _test_constants(a) -> void:
	var main_consts: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	a.equals(String(main_consts.get("SHIFT_ONE_CODE_HINT", "")), NEW_EN, "Shift one's card line points at shift two")
	var pause_consts: Dictionary = (load("res://scripts/ui/pause_canvas.gd") as Script).get_script_constant_map()
	a.equals(String(pause_consts.get("PROGRESS_HINT", "")), OLD_EN, "The pause menu keeps its own line")
	var lower := NEW_EN.to_lower()
	for word in VERDICT_WORDS:
		a.is_true(not lower.contains(word), "The new line has no verdict word '%s'" % word)
	a.is_true(not lower.contains("stop"), "The new line does not invite a stop")


func _test_translations(a) -> void:
	for code in EXPECTED:
		TranslationServer.set_locale(code)
		a.equals(TranslationServer.translate(NEW_EN), String(EXPECTED[code]), "%s: the new line is translated as given" % code)
		a.is_true(TranslationServer.translate(OLD_EN) != OLD_EN, "%s: the pause menu's old line is still translated" % code)
	TranslationServer.set_locale("en")


func _test_card_in(a, code: String) -> void:
	var helper = ShiftOneCode.new()
	var root := "user://saves_test_shift_one_next_%s_%d" % [code, Time.get_ticks_usec()]
	var main = helper._boot(a, root)
	if main == null:
		return
	if code != "en":
		main.settings.set_language(code)
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	var reports: Array = main.content.get("reports", [])
	main._record_pillar(String((reports[0] as Dictionary).get("id", "")))
	main._present_chapter_end()
	var body := String(main.dialogue.body_label.text)
	var want: String = NEW_EN if code == "en" else String(EXPECTED[code])
	a.is_true(body.contains(want), "%s: shift one's card shows the new line" % code)
	a.is_true(not body.contains(TranslationServer.translate(OLD_EN)), "%s: ...and not the old one" % code)
	a.is_true(RegEx.create_from_string(FS1).search(body) != null, "%s: ...and still the FS1 code" % code)
	main.dialogue.dismiss()
	helper._cleanup(main)
	TranslationServer.set_locale("en")
