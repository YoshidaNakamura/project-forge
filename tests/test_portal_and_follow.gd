extends RefCounted

## Batch 13 (written by Claude from the brief, before Cursor's change):
## the itch build's sign-off gains one line inviting the player to follow
## GSMstudio (HP for Minh, 11/11/2026: the first game should keep its
## strangers for the next one); the CrazyGames build (export feature
## "crazygames") shows no codes and no pointers off the portal, offers no
## full screen of its own, and pauses on P as well as ESC (CrazyGames
## requirements, read 11/11/2026). The itch build is otherwise unchanged.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const CompletionHelper := preload("res://tests/test_completion_code.gd")
const ShiftOneHelper := preload("res://tests/test_shift_one_code.gd")
const FitsHelper := preload("res://tests/test_text_fits_panels.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")

const FOLLOW_EN := "Follow GSMstudio on itch.io to hear when the next game is out."
const EXPECTED := {
	"vi": "Theo dõi GSMstudio trên itch.io để biết khi nào có game mới.",
	"es": "Sigue a GSMstudio en itch.io y entérate de su próximo juego.",
	"pt_BR": "Siga o GSMstudio no itch.io para saber quando sair o próximo jogo.",
	"fr": "Suivez GSMstudio sur itch.io pour savoir quand sortira le prochain jeu.",
	"de": "Folgen Sie GSMstudio auf itch.io, um vom nächsten Spiel zu erfahren.",
	"ru": "Следите за GSMstudio на itch.io, чтобы узнать о следующей игре.",
	"zh_CN": "在 itch.io 上关注 GSMstudio，就不会错过下一个游戏。",
	"ja": "itch.io で GSMstudio を Follow すると、次のゲームが出たときにわかります。",
}
const FRG := "FRG-[0-9A-Z]{4}-[0-9A-Z]{4}"
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"


func run(a) -> void:
	_test_flag(a)
	_test_translations(a)
	for code in ["en", "vi", "ja"]:
		_test_sign_off(a, code, false)
	_test_sign_off(a, "en", true)
	_test_shift_one_card(a, false)
	_test_shift_one_card(a, true)
	_test_progress_code(a)
	_test_display_key(a, false)
	_test_display_key(a, true)
	_test_pause_rows(a, false)
	_test_pause_rows(a, true)
	_test_p_key(a, false)
	_test_p_key(a, true)
	_test_strip(a, false)
	_test_strip(a, true)
	_test_sign_off_fits(a)
	SettingsService.portal_forced = -1
	TranslationServer.set_locale("en")


func _set_portal(on: bool) -> void:
	SettingsService.portal_forced = 1 if on else 0


func _test_flag(a) -> void:
	a.equals(String(SettingsService.PORTAL_FEATURE), "crazygames", "The portal build's export feature is crazygames")
	SettingsService.portal_forced = -1
	a.is_true(not SettingsService.portal_build(), "A run without the feature is the itch build")
	SettingsService.portal_forced = 1
	a.is_true(SettingsService.portal_build(), "Forced on, it is the portal build")
	SettingsService.portal_forced = 0
	a.is_true(not SettingsService.portal_build(), "Forced off, it is the itch build")
	var consts: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	a.equals(String(consts.get("FOLLOW_LINE", "")), FOLLOW_EN, "The follow line is the one the studio approved")


func _test_translations(a) -> void:
	for code in EXPECTED:
		TranslationServer.set_locale(code)
		a.equals(TranslationServer.translate(FOLLOW_EN), String(EXPECTED[code]), "%s: the follow line is translated as given" % code)
	TranslationServer.set_locale("en")


## The sign-off card as a finished run shows it.
func _sign_off_body(a, code: String) -> Dictionary:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_portal_signoff_%s_%d" % [code, Time.get_ticks_usec()])
	if main == null:
		a.is_true(false, "Main boots")
		return {}
	if code != "en":
		main.settings.set_language(code)
	main._dismiss_title()
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	main.pillars = [
		{"chapter_id": "a", "hypothesis": "x", "is_canonical": true},
		{"chapter_id": "b", "hypothesis": "y", "is_canonical": true},
		{"chapter_id": "c", "hypothesis": "z", "is_canonical": false},
	]
	main._ending = {"id": "redirect", "ok": true, "title": "T", "cards": []}
	main._present_ending_close()
	var body := String(main.dialogue.body_label.text) if main.dialogue != null else ""
	var hint: String = main.tr(String(main.get_script().get_script_constant_map().get("COMPLETION_CODE_HINT", "")))
	if main.dialogue != null:
		main.dialogue.dismiss()
	helper._cleanup(main)
	return {"body": body, "hint": hint}


func _test_sign_off(a, code: String, portal: bool) -> void:
	_set_portal(portal)
	var got := _sign_off_body(a, code)
	_set_portal(false)
	if got.is_empty():
		return
	var body := String(got["body"])
	var hint := String(got["hint"])
	var follow: String = FOLLOW_EN if code == "en" else String(EXPECTED[code])
	var has_code := RegEx.create_from_string(FRG).search(body) != null
	if portal:
		a.is_true(not has_code, "portal %s: the sign-off shows no completion code" % code)
		a.is_true(not body.contains(hint), "portal %s: ...no line about the feedback form" % code)
		a.is_true(not body.contains(follow) and not body.contains("itch.io"), "portal %s: ...and no follow line" % code)
		a.is_true(not body.strip_edges().is_empty(), "portal %s: the card still says how the run closed" % code)
	else:
		a.is_true(has_code, "itch %s: the sign-off still shows the completion code" % code)
		a.is_true(body.contains(hint), "itch %s: ...and the line about the form" % code)
		a.is_true(body.contains(hint + "\n" + follow), "itch %s: the follow line comes straight after it" % code)
		a.equals(body.count(follow), 1, "itch %s: ...once" % code)


func _test_shift_one_card(a, portal: bool) -> void:
	_set_portal(portal)
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_portal_s1_%d" % Time.get_ticks_usec())
	if main == null:
		_set_portal(false)
		return
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	var reports: Array = main.content.get("reports", [])
	main._record_pillar(String((reports[0] as Dictionary).get("id", "")))
	main._present_chapter_end()
	var body := String(main.dialogue.body_label.text)
	var hint: String = main.tr(String(main.get_script().get_script_constant_map().get("SHIFT_ONE_CODE_HINT", "")))
	var has_code := RegEx.create_from_string(FS1).search(body) != null
	if portal:
		a.is_true(not has_code, "portal: shift one's card shows no FS1 code")
		a.is_true(not body.contains(hint), "portal: ...and no line about the form")
		a.is_true(not body.strip_edges().is_empty(), "portal: the card still shows its conclusion")
	else:
		a.is_true(has_code, "itch: shift one's card still shows the FS1 code")
		a.is_true(body.contains(hint), "itch: ...and its line")
	main.dialogue.dismiss()
	helper._cleanup(main)
	_set_portal(false)


func _test_progress_code(a) -> void:
	var helper = ShiftOneHelper.new()
	_set_portal(false)
	var main = helper._boot(a, "user://saves_test_portal_pc_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var reports: Array = main.content.get("reports", [])
	main._record_pillar(String((reports[0] as Dictionary).get("id", "")))
	var itch_code := String(main.progress_code())
	_set_portal(true)
	a.equals(String(main.progress_code()), "", "portal: there is no progress code to show")
	_set_portal(false)
	a.equals(String(main.progress_code()), itch_code, "itch: the progress code is as before")
	helper._cleanup(main)


func _f11() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_F11
	key.pressed = true
	return key


func _test_display_key(a, portal: bool) -> void:
	_set_portal(portal)
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_portal_f11_%d" % Time.get_ticks_usec())
	var before: bool = main.settings.fullscreen()
	main._take_display_key(_f11())
	var after: bool = main.settings.fullscreen()
	if portal:
		a.is_true(not after, "portal: F11 does not make the game full screen")
		var alt_enter := InputEventKey.new()
		alt_enter.keycode = KEY_ENTER
		alt_enter.alt_pressed = true
		alt_enter.pressed = true
		main._take_display_key(alt_enter)
		a.is_true(not main.settings.fullscreen(), "portal: Alt+Enter does not toggle full screen")
		# Main is off the tree in this harness, so the handled flag cannot be
		# read here; the source must still take the key (R3-02: an untaken
		# Alt+Enter reaches the title and the picker as ENTER).
		var source := FileAccess.get_file_as_string("res://scripts/app/main.gd")
		var at := source.find("func _take_display_key(")
		var body := source.substr(at, maxi(0, source.find("\nfunc ", at + 10) - at))
		a.is_true(at >= 0 and body.contains("portal_build()") and body.contains("_is_display_key(event)") \
				and body.contains("_mark_input_handled()"),
			"portal: _take_display_key takes Alt+Enter and F11 without toggling")
		main.settings.set_fullscreen(true)
		a.is_true(not main.settings.fullscreen(), "portal: the setting cannot say full screen")
	else:
		a.is_true(after != before, "itch: F11 still toggles full screen")
	main.settings.set_fullscreen(false)
	helper._cleanup(main)
	_set_portal(false)


func _test_pause_rows(a, portal: bool) -> void:
	_set_portal(portal)
	var tree := Engine.get_main_loop() as SceneTree
	var path := "user://test_portal_rows_%d.json" % Time.get_ticks_usec()
	var settings = SettingsService.new(path)
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(settings)
	var kinds: Array = []
	for row in menu._rows:
		var kind := String((row as Dictionary).get("kind", "bus"))
		if kind != "bus":
			kinds.append(kind)
	if portal:
		a.equals(kinds, ["language", "camera", "captions", "text"], "portal: the settings offer no DISPLAY row")
	else:
		a.equals(kinds, ["display", "language", "camera", "captions", "text"], "itch: the DISPLAY row is still there")
	tree.root.remove_child(menu)
	menu.free()
	settings.clear()
	_set_portal(false)


func _p() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_P
	key.physical_keycode = KEY_P
	key.pressed = true
	return key


func _test_p_key(a, portal: bool) -> void:
	_set_portal(portal)
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_portal_p_%d" % Time.get_ticks_usec())
	main._dismiss_title()
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	a.is_true(not main._is_modal_ui_open(), "%s: nothing is open in the room" % ("portal" if portal else "itch"))
	main._unhandled_input(_p())
	if portal:
		a.is_true(main.pause_menu.visible, "portal: P opens the pause menu")
		if main.pause_menu.visible:
			main.pause_menu._unhandled_input(_p())
			a.is_true(not main.pause_menu.visible, "portal: P closes it again")
			a.is_true(not (Engine.get_main_loop() as SceneTree).paused, "portal: ...and the shift goes on")
	else:
		a.is_true(not main.pause_menu.visible, "itch: P does nothing new")
	main._set_paused(false)
	helper._cleanup(main)
	_set_portal(false)


func _test_strip(a, portal: bool) -> void:
	_set_portal(portal)
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_portal_strip_%d" % Time.get_ticks_usec())
	if main == null:
		_set_portal(false)
		return
	main._dismiss_title()
	var canvas = main.hud.get_node("HudCanvas")
	var pairs: Array = canvas.controls_strip_pairs()
	var pause_pair: Array = pairs[pairs.size() - 1]
	a.equals(String(pause_pair[1]), main.tr("pause"), "the strip's last pair is pausing")
	if portal:
		a.equals(pause_pair[0], ["P"], "portal: the strip names P for pausing")
	else:
		a.equals(pause_pair[0], ["ESC"], "itch: the strip still names ESC")
	helper._cleanup(main)
	_set_portal(false)


## Every sign-off still fits its card, in every language and text size, on
## the panel's own layout (batch 13 F): the verdict of a run that broke at
## the last shift and of a good run, the code, the form line and the follow
## line, on a keyboard and with a pad's REPLAY words. A short card keeps
## today's layout.
func _test_sign_off_fits(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var main_script = load("res://scripts/app/main.gd")
	var consts: Dictionary = (main_script as Script).get_script_constant_map()
	var fits = FitsHelper.new()
	var paths: Array = fits._chapter_paths()
	var broke_last: Array = []
	var all_right: Array = []
	for index in paths.size():
		broke_last.append({"is_canonical": index < paths.size() - 1})
		all_right.append({"is_canonical": true})
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var title_text := String(consts.get("SIGN_OFF_TITLE", "THE RECORD CLOSES"))
	for code in ["en"] + EXPECTED.keys():
		TranslationServer.set_locale(String(code))
		var la = FitsHelper.LocaleAssertions.new(a, String(code))
		# T41: the studio's links follow the follow line on the itch card.
		var tail := "\n\n%s\n%s\n%s\n%s" % [
			TranslationServer.translate(String(consts.get("COMPLETION_CODE_LINE", "%s"))) % "FRG-WWWW-WWWW",
			TranslationServer.translate(String(consts.get("COMPLETION_CODE_HINT", ""))),
			TranslationServer.translate(FOLLOW_EN),
			String(consts.get("STUDIO_LINKS", "")),
		]
		var pad := "\n\n" + TranslationServer.translate(String(consts.get("PAD_REPLAY_PROMPT", "")))
		var broke: String = main_script.closing_text(paths.size() - 1, paths.size(), broke_last)
		var good: String = main_script.closing_text(paths.size(), paths.size(), all_right)
		var texts := {"broke, keyboard": broke + tail, "broke, pad": broke + tail + pad, "good, keyboard": good + tail}
		for step in SettingsService.TEXT_SCALES:
			var scale := float(step)
			panel.set_text_scale(scale)
			for what in texts:
				var text := String(texts[what])
				panel.present_ceremony(TranslationServer.translate(title_text), text, Color.WHITE, "keys", true)
				var body: Rect2 = panel.body_label.get_rect()
				var head: Rect2 = panel.speaker_label.get_rect()
				var font: Font = panel.body_label.get_theme_font("normal_font")
				var size: int = panel.body_label.get_theme_font_size("normal_font_size")
				var need: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, body.size.x, size).y
				var at := "%s at %d%%" % [what, roundi(scale * 100.0)]
				la.is_true(need <= body.size.y + 2.0, "sign-off (%s) needs %dpx, its body gives %dpx" % [at, int(need), int(body.size.y)])
				if body != DialoguePanelScript.CEREMONY_BODY:
					la.is_true(body.size.y >= need + 2.0, "sign-off (%s): a grown body leaves the label's top margin (needs %d+2, gives %d)" % [at, int(need), int(body.size.y)])
				la.is_true(body.end.y <= 312.5, "sign-off (%s): the body ends above the key row (at %d)" % [at, int(body.end.y)])
				la.is_true(body.position.y >= 63.5 and body.position.x >= 0.0 and body.end.x <= 640.0,
					"sign-off (%s): the body stays on screen (%s)" % [at, str(body)])
				la.is_true(head.end.y <= body.position.y, "sign-off (%s): the title does not sit on the body" % at)
				la.is_true(head.position.y >= 0.0, "sign-off (%s): the title stays on screen" % at)
				var rule := panel.get_node("CeremonyRule") as Control
				var line: Rect2 = rule.get_rect()
				la.is_true(line.position.y >= head.end.y and line.end.y <= body.position.y,
					"sign-off (%s): the accent rule sits between the title and the words (rule %s, title ends %d, words start %d)" % [
						at, str(line), int(head.end.y), int(body.position.y)])
				panel.dismiss()
	# A card that fits keeps today's layout.
	TranslationServer.set_locale("en")
	panel.set_text_scale(1.0)
	panel.present_ceremony("THE RECORD CLOSES", "The shift record closes.", Color.WHITE, "keys", true)
	a.equals(panel.body_label.get_rect(), DialoguePanelScript.CEREMONY_BODY, "a short card keeps the body where it was")
	a.equals(panel.speaker_label.get_rect(), DialoguePanelScript.CEREMONY_TITLE, "...and the title")
	a.equals((panel.get_node("CeremonyRule") as Control).get_rect(), Rect2(280, 162, 80, 1), "...and the accent rule")
	panel.dismiss()
	tree.root.remove_child(panel)
	panel.free()
	TranslationServer.set_locale("en")
