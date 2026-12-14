extends RefCounted

## T41 (Game Lab, 14/12/2026): Project Forge closes as a free game anyone can
## play, and it points players to the studio (Minh 14/12 12:56: "đừng quên
## phần promote cho tôi ... ở trong game"; name shown: GSMstudio only, his
## pick 12:59). Two places carry the studio's own links, gsmwave.com and the
## studio's itch page, written the same in every language:
## - the credits, on a line of their own under the licence notice;
## - the sign-off card at the end of a run, straight after the follow line.
## Builds for other stores (CrazyGames, Epic, the "Windows Full" sell build)
## must point nowhere off their store, so they show neither.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const CompletionHelper := preload("res://tests/test_completion_code.gd")
const CreditsPanel := preload("res://scripts/ui/credits_panel.gd")

const LINKS := "gsmwave.com · gsmstudio.itch.io"
const FOLLOW_EN := "Follow GSMstudio on itch.io to hear when the next game is out."


func run(a) -> void:
	var consts: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	a.equals(String(consts.get("STUDIO_LINKS", "")), LINKS, "main.gd names the studio's links")
	a.equals(String(CreditsPanel.STUDIO_LINKS), LINKS, "the credits name the same links")
	for code in ["en", "vi", "ja", "ru"]:
		_test_sign_off(a, code, "")
	for store in ["portal", "epic", "sell"]:
		_test_sign_off(a, "en", store)
	_test_credits(a, "")
	for store in ["portal", "epic", "sell"]:
		_test_credits(a, store)
	_set_store("")
	TranslationServer.set_locale("en")


func _set_store(store: String) -> void:
	SettingsService.portal_forced = 1 if store == "portal" else 0
	SettingsService.epic_forced = 1 if store == "epic" else 0
	SettingsService.sell_forced = 1 if store == "sell" else 0
	if store.is_empty():
		SettingsService.portal_forced = -1
		SettingsService.epic_forced = -1
		SettingsService.sell_forced = -1


func _test_sign_off(a, code: String, store: String) -> void:
	_set_store(store)
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_t41_%s_%s_%d" % [code, store, Time.get_ticks_usec()])
	if main == null:
		a.is_true(false, "Main boots")
		_set_store("")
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
	var follow: String = main.tr(FOLLOW_EN)
	if main.dialogue != null:
		main.dialogue.dismiss()
	helper._cleanup(main)
	_set_store("")
	var where := "%s %s" % [code, store if not store.is_empty() else "itch"]
	if store.is_empty():
		a.equals(body.count(LINKS), 1, "%s: the sign-off shows the studio's links once" % where)
		a.is_true(body.contains(follow + "\n" + LINKS), "%s: ...straight after the follow line" % where)
	else:
		a.is_true(not body.contains("gsmwave"), "%s: the sign-off points nowhere off the store" % where)


func _test_credits(a, store: String) -> void:
	_set_store(store)
	var tree := Engine.get_main_loop() as SceneTree
	var panel = CreditsPanel.new()
	tree.root.add_child(panel)
	if not panel.is_node_ready():
		panel._ready()
	var label := panel.find_child("StudioLinks", true, false) as Label
	var notice := panel.find_child("LicenseNotice", true, false) as Control
	var rights := panel.find_child("Copyright", true, false) as Control
	var where := store if not store.is_empty() else "itch"
	if store.is_empty():
		a.is_true(label != null and label.visible, "%s: the credits show the studio's links" % where)
		if label != null:
			a.equals(label.text, LINKS, "%s: ...as written, in every language" % where)
			var top := label.position.y
			var bottom := label.position.y + label.size.y
			if notice != null:
				a.is_true(notice.position.y + notice.size.y <= top, "%s: the links sit below the licence notice" % where)
			if rights != null:
				a.is_true(bottom <= rights.position.y, "%s: ...and above the copyright line" % where)
			var font := label.get_theme_font("font")
			var width := font.get_string_size(LINKS, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			a.is_true(width <= 600.0, "%s: the links fit the screen (%.0f px)" % [where, width])
	else:
		a.is_true(label == null or not label.visible, "%s: the credits show no links off the store" % where)
	panel.free()
	_set_store("")
