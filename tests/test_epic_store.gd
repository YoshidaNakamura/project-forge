extends RefCounted

## A "Windows Epic" export preset (batch 40; written by Claude from the brief
## before Cursor's change). The preset carries the features epic_store and
## epic_achievements. Under epic_store the game follows the store rules the
## CrazyGames build follows: no form link or key, no completion or progress
## code, no follow line. The rules that belong to a portal's iframe (the game
## draws no full screen of its own, ESC leaves the portal's full screen so P
## pauses) must NOT follow: a desktop store build keeps F11, the DISPLAY row
## and ESC. The itch builds behave as before.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const AchievementTracker := preload("res://scripts/app/achievement_tracker.gd")
const CompletionHelper := preload("res://tests/test_completion_code.gd")
const ShiftOneHelper := preload("res://tests/test_shift_one_code.gd")

const FRG := "FRG-[0-9A-Z]{4}-[0-9A-Z]{4}"
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const FOLLOW_EN := "Follow GSMstudio on itch.io to hear when the next game is out."
const FOLLOW_VI := "Theo dõi GSMstudio trên itch.io để biết khi nào có game mới."
## (Batch 86, 04/12: Windows Prototype and Web carry opening_trial; the
## spec changed, see tests/test_lo86_opening_presets.gd.)
const OLD := [
	["Windows Prototype", "Windows Desktop", "opening_trial", "build/windows/ProjectForge.exe"],
	["Web", "Web", "opening_trial", "build/web/index.html"],
	["Web Music", "Web", "", "build/web/music.pck"],
	["Web CrazyGames", "Web", "crazygames", "build/web_crazygames/index.html"],
]


var _S = null


func run(a) -> void:
	_S = load("res://scripts/app/settings_service.gd")
	_preset(a)
	_flags(a)
	for pins in [[0, 1], [-1, 1], [0, 0], [1, 0]]:
		_pin(int(pins[0]), int(pins[1]))
		_sign_off(a, "en", pins)
		_shift_one(a, pins)
		_progress_and_links(a, pins)
		_desktop_rules(a, pins)
	_pin(0, 1)
	_sign_off(a, "vi", [0, 1])
	_achievements(a)
	_pin(-1, -1)
	TranslationServer.set_locale("en")


func _pin(portal: int, epic: int) -> void:
	SettingsService.portal_forced = portal
	_S.set("epic_forced", epic)


func _label(pins: Array) -> String:
	if int(pins[1]) == 1:
		return "epic"
	if int(pins[0]) == 1:
		return "portal"
	return "itch"


# ---------------------------------------------------------------- the preset

func _preset(a) -> void:
	var cfg := ConfigFile.new()
	a.equals(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg parses")
	var names: Array = []
	var at := 0
	while cfg.has_section("preset.%d" % at):
		names.append(String(cfg.get_value("preset.%d" % at, "name", "")))
		at += 1
	a.equals(names.slice(0, 5), ["Windows Prototype", "Web", "Web Music", "Web CrazyGames", "Windows Epic"],
		"the first five presets: the four old ones, then Windows Epic (later presets may follow)")
	for i in OLD.size():
		var s := "preset.%d" % i
		var row: Array = OLD[i]
		a.equals(String(cfg.get_value(s, "name", "")), row[0], "%s keeps its name" % row[0])
		a.equals(String(cfg.get_value(s, "platform", "")), row[1], "%s keeps its platform" % row[0])
		a.equals(String(cfg.get_value(s, "custom_features", "x")), row[2], "%s keeps its features" % row[0])
		a.equals(String(cfg.get_value(s, "export_path", "")), row[3], "%s keeps its export path" % row[0])
	if not cfg.has_section("preset.4"):
		a.is_true(false, "a fifth preset exists")
		return
	a.equals(String(cfg.get_value("preset.4", "name", "")), "Windows Epic", "the new preset is named exactly Windows Epic")
	a.equals(String(cfg.get_value("preset.4", "platform", "")), "Windows Desktop", "...for Windows Desktop")
	a.equals(String(cfg.get_value("preset.4", "custom_features", "")), "epic_store,epic_achievements", "...with exactly the two features")
	a.equals(String(cfg.get_value("preset.4", "export_path", "")), "build/windows-epic/ProjectForge.exe", "...and its own export path")
	a.equals(bool(cfg.get_value("preset.4", "runnable", false)), true, "...runnable")
	for key in cfg.get_section_keys("preset.0"):
		if key == "name" or key == "custom_features" or key == "export_path":
			continue
		a.is_true(cfg.has_section_key("preset.4", key), "Windows Epic has the key %s" % key)
		a.equals(cfg.get_value("preset.4", key, null), cfg.get_value("preset.0", key, null), "Windows Epic: %s equals Windows Prototype's" % key)
	for key in cfg.get_section_keys("preset.4"):
		a.is_true(cfg.has_section_key("preset.0", key), "Windows Epic has no key that Windows Prototype lacks: %s" % key)
	a.is_true(cfg.has_section("preset.4.options"), "Windows Epic has its options")
	if not cfg.has_section("preset.4.options"):
		return
	a.equals(cfg.get_section_keys("preset.4.options"), cfg.get_section_keys("preset.0.options"), "same option keys as Windows Prototype")
	for key in cfg.get_section_keys("preset.0.options"):
		a.equals(cfg.get_value("preset.4.options", key, null), cfg.get_value("preset.0.options", key, null), "option %s equals Windows Prototype's" % key)
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	a.equals(text.count("name=\"Windows Epic\""), 1, "the name appears once")
	a.equals(text.count("epic_store,epic_achievements"), 1, "the feature string appears once")


# ----------------------------------------------------------------- the flags

func _flags(a) -> void:
	a.equals(String(_S.get("EPIC_FEATURE")), "epic_store", "the store build's export feature is epic_store")
	a.equals(String(SettingsService.PORTAL_FEATURE), "crazygames", "the portal's feature is unchanged")
	a.equals(String(AchievementTracker.FEATURE), "epic_achievements", "the tracker's feature is epic_achievements")
	a.equals(_S.get("epic_forced"), -1, "epic_forced starts at -1 (ask OS.has_feature)")
	var table := [
		# portal_forced, epic_forced, portal_build, epic_build, store_build
		[0, 0, false, false, false],
		[1, 0, true, false, true],
		[0, 1, false, true, true],
		[1, 1, true, true, true],
		[-1, -1, false, false, false],
		[-1, 1, false, true, true],
	]
	for row in table:
		_pin(int(row[0]), int(row[1]))
		var tag := "portal_forced %d, epic_forced %d" % [row[0], row[1]]
		a.equals(SettingsService.portal_build(), row[2], "%s: portal_build() is %s" % [tag, row[2]])
		a.equals(_S.call("epic_build"), row[3], "%s: epic_build() is %s" % [tag, row[3]])
		a.equals(_S.call("store_build"), row[4], "%s: store_build() is %s" % [tag, row[4]])
	_pin(-1, -1)


# ------------------------------------------------------------ store rules

## The sign-off card as a finished run shows it.
func _sign_off_body(a, code: String) -> Dictionary:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_epic_signoff_%s_%d" % [code, Time.get_ticks_usec()])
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
	var card_code := String(main._card_form_code)
	var stored := String(main.stored_completion_code())
	if main.dialogue != null:
		main.dialogue.dismiss()
	helper._cleanup(main)
	return {"body": body, "hint": hint, "card_code": card_code, "stored": stored}


func _sign_off(a, code: String, pins: Array) -> void:
	var got := _sign_off_body(a, code)
	if got.is_empty():
		return
	var who := _label(pins)
	var body := String(got["body"])
	var hint := String(got["hint"])
	var follow := FOLLOW_EN if code == "en" else FOLLOW_VI
	var has_code := RegEx.create_from_string(FRG).search(body) != null
	if who == "itch":
		a.is_true(has_code, "itch %s: the sign-off shows the completion code" % code)
		a.is_true(body.contains(hint), "itch %s: ...and the line about the form" % code)
		a.is_true(body.contains(hint + "\n" + follow), "itch %s: ...and the follow line after it" % code)
		a.is_true(not String(got["card_code"]).is_empty(), "itch %s: the card holds a code for the form key" % code)
	else:
		a.is_true(not has_code, "%s %s: the sign-off shows no completion code" % [who, code])
		a.is_true(not body.contains(hint), "%s %s: ...no line about the feedback form" % [who, code])
		a.is_true(not body.contains(follow) and not body.contains("itch.io"), "%s %s: ...no follow line and no itch.io" % [who, code])
		a.is_true(not body.to_lower().contains("beta"), "%s %s: ...no beta wording" % [who, code])
		a.is_true(not body.strip_edges().is_empty(), "%s %s: the card still says how the run closed" % [who, code])
		a.equals(String(got["card_code"]), "", "%s %s: no form key is armed on the card" % [who, code])
		a.equals(String(got["stored"]), "", "%s %s: no completion code is shown from progress" % [who, code])


func _shift_one(a, pins: Array) -> void:
	var who := _label(pins)
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_epic_s1_%d" % Time.get_ticks_usec())
	if main == null:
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
	if who == "itch":
		a.is_true(has_code, "itch: shift one's card shows the FS1 code")
		a.is_true(body.contains(hint), "itch: ...and its line")
	else:
		a.is_true(not has_code, "%s: shift one's card shows no FS1 code" % who)
		a.is_true(not body.contains(hint), "%s: ...and no line about the form" % who)
		a.is_true(not body.strip_edges().is_empty(), "%s: the card still shows its conclusion" % who)
	main.dialogue.dismiss()
	helper._cleanup(main)


func _progress_and_links(a, pins: Array) -> void:
	var who := _label(pins)
	var main_script := load("res://scripts/app/main.gd")
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_epic_pc_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var reports: Array = main.content.get("reports", [])
	main._record_pillar(String((reports[0] as Dictionary).get("id", "")))
	var code := String(main.progress_code())
	var link: String = main_script.form_url("FRG-FG1K-7C70", "FP1-VG1V-3YZ3")
	if who == "itch":
		a.is_true(code.begins_with("FP1-"), "itch: the progress code is shown")
		a.is_true(not link.is_empty(), "itch: the form link is made")
	else:
		a.equals(code, "", "%s: there is no progress code to show" % who)
		a.equals(link, "", "%s: no form link is made" % who)
		a.equals(main_script.open_form_url("https://example.invalid/x"), false, "%s: no form link is opened" % who)
	helper._cleanup(main)


## The rules a desktop store build keeps although the portal drops them.
func _desktop_rules(a, pins: Array) -> void:
	var who := _label(pins)
	var keeps_desktop: bool = who != "portal"
	# F11
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_epic_f11_%d" % Time.get_ticks_usec())
	var before: bool = main.settings.fullscreen()
	var key := InputEventKey.new()
	key.keycode = KEY_F11
	key.pressed = true
	main._take_display_key(key)
	var after: bool = main.settings.fullscreen()
	if keeps_desktop:
		a.is_true(after != before, "%s: F11 still toggles full screen" % who)
	else:
		a.is_true(after == before, "%s: F11 does not toggle full screen" % who)
	main.settings.set_fullscreen(false)
	# P pauses only on the portal.
	main._dismiss_title()
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	var p := InputEventKey.new()
	p.keycode = KEY_P
	p.physical_keycode = KEY_P
	p.pressed = true
	main._unhandled_input(p)
	if keeps_desktop:
		a.is_true(not main.pause_menu.visible, "%s: P does not open the pause menu" % who)
	else:
		a.is_true(main.pause_menu.visible, "%s: P opens the pause menu" % who)
	main._set_paused(false)
	helper._cleanup(main)
	# DISPLAY row
	var tree := Engine.get_main_loop() as SceneTree
	var settings = SettingsService.new("user://test_epic_rows_%d.json" % Time.get_ticks_usec())
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(settings)
	var kinds: Array = []
	for row in menu._rows:
		var kind := String((row as Dictionary).get("kind", "bus"))
		if kind != "bus":
			kinds.append(kind)
	if keeps_desktop:
		a.equals(kinds, ["display", "language", "camera", "captions", "text"], "%s: the DISPLAY row is there" % who)
	else:
		a.equals(kinds, ["language", "camera", "captions", "text"], "%s: no DISPLAY row" % who)
	tree.root.remove_child(menu)
	menu.free()
	settings.clear()
	# The controls strip names ESC or P.
	var shift_helper = ShiftOneHelper.new()
	var m2 = shift_helper._boot(a, "user://saves_test_epic_strip_%d" % Time.get_ticks_usec())
	if m2 != null:
		m2._dismiss_title()
		var pairs: Array = m2.hud.get_node("HudCanvas").controls_strip_pairs()
		var pause_pair: Array = pairs[pairs.size() - 1]
		a.equals(pause_pair[0], ["ESC"] if keeps_desktop else ["P"], "%s: the strip names %s for pausing" % [who, "ESC" if keeps_desktop else "P"])
		shift_helper._cleanup(m2)


# ------------------------------------------------------------ achievements

func _achievements(a) -> void:
	var main_script = load("res://scripts/app/main.gd")
	var main = main_script.new()
	a.equals(String(main.achievements.file_path()), "user://achievements.json", "a shipped Main records achievements at the default path")
	a.equals(AchievementTracker.DEFAULT_PATH, "user://achievements.json", "the tracker's default path is user://achievements.json")
	main.free()
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	if cfg.has_section("preset.4"):
		var feats := String(cfg.get_value("preset.4", "custom_features", "")).split(",")
		a.is_true(feats.has("epic_achievements"), "the Epic preset carries the tracker's feature")
		a.is_true(feats.has("epic_store"), "...and the store feature")
