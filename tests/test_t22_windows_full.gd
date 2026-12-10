extends RefCounted

## T22: a "Windows Full" export preset that can be sold. It plays all three
## shifts to the ending and, like the portal and Epic builds, points nowhere
## off itself: no FS1 or completion code, no progress code, no form key or
## link, no follow line. It reuses the store rule (SettingsService.store_build)
## through its own export feature, sell_build, and keeps the opening scene
## (opening_trial) that Windows Prototype ships with. The desktop rules stay
## (F11, the DISPLAY row, ESC). The other presets, the demo's included, keep
## their names, features and paths.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const AchievementTracker := preload("res://scripts/app/achievement_tracker.gd")
const CompletionHelper := preload("res://tests/test_completion_code.gd")
const ShiftOneHelper := preload("res://tests/test_shift_one_code.gd")

const CODE := "(FRG|FS1|FP1)-[0-9A-Z]{4}-[0-9A-Z]{4}"
const FULL := ["Windows Full", "Windows Desktop", "sell_build,opening_trial", "build/windows-full/ProjectForge.exe"]
## Every preset that existed before T22, as it is (name, features, path).
const BEFORE := [
	["Windows Prototype", "opening_trial", "build/windows/ProjectForge.exe"],
	["Web", "opening_trial", "build/web/index.html"],
	["Web Music", "", "build/web/music.pck"],
	["Web CrazyGames", "crazygames", "build/web_crazygames/index.html"],
	["Windows Epic", "epic_store,epic_achievements", "build/windows-epic/ProjectForge.exe"],
	["Web Demo", "demo_shift1,opening_trial", "build/web_demo/index.html"],
	["Web Demo Music", "demo_music", "build/web_demo/music.pck"],
]

var _S = null


func run(a) -> void:
	_S = load("res://scripts/app/settings_service.gd")
	_presets(a)
	_flags(a)
	_pin(1)
	for lang in ["en", "vi"]:
		_sign_off(a, lang)
	_shift_one(a)
	_progress_and_links(a)
	_desktop_rules(a)
	_saved_file(a)
	_beta_profile(a)
	_pin(-1)
	TranslationServer.set_locale("en")


func _pin(sell: int) -> void:
	SettingsService.portal_forced = 0 if sell == 1 else -1
	_S.set("epic_forced", 0 if sell == 1 else -1)
	_S.set("sell_forced", sell)
	SettingsService.demo_forced = 0 if sell == 1 else -1


# ---------------------------------------------------------------- presets

func _presets(a) -> void:
	var cfg := ConfigFile.new()
	a.equals(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg parses")
	var sections: Dictionary = {}
	var at := 0
	while cfg.has_section("preset.%d" % at):
		sections[String(cfg.get_value("preset.%d" % at, "name", ""))] = "preset.%d" % at
		at += 1
	for row in BEFORE:
		var s := String(sections.get(row[0], ""))
		a.is_true(not s.is_empty(), "%s is still there" % row[0])
		if s.is_empty():
			continue
		a.equals(String(cfg.get_value(s, "custom_features", "x")), row[1], "%s keeps its features" % row[0])
		a.equals(String(cfg.get_value(s, "export_path", "")), row[2], "%s keeps its export path" % row[0])
	var full := String(sections.get(FULL[0], ""))
	a.is_true(not full.is_empty(), "a preset named exactly Windows Full exists")
	if full.is_empty():
		return
	a.equals(full, "preset.%d" % BEFORE.size(), "Windows Full comes after the old presets")
	a.equals(String(cfg.get_value(full, "platform", "")), FULL[1], "Windows Full is for Windows Desktop")
	a.equals(String(cfg.get_value(full, "custom_features", "")), FULL[2], "Windows Full carries exactly sell_build and opening_trial")
	a.equals(String(cfg.get_value(full, "export_path", "")), FULL[3], "Windows Full has its own export path")
	var feats := String(cfg.get_value(full, "custom_features", "")).split(",")
	for banned in ["demo_shift1", "epic_store", "epic_achievements", "crazygames"]:
		a.is_true(not feats.has(banned), "Windows Full does not carry %s" % banned)
	# Everything else as Windows Prototype: filters, version, icon, options.
	for key in cfg.get_section_keys("preset.0"):
		if key in ["name", "custom_features", "export_path"]:
			continue
		a.equals(cfg.get_value(full, key, null), cfg.get_value("preset.0", key, null), "Windows Full: %s equals Windows Prototype's" % key)
	for key in cfg.get_section_keys(full):
		a.is_true(cfg.has_section_key("preset.0", key), "Windows Full has no key that Windows Prototype lacks: %s" % key)
	var opts := full + ".options"
	a.is_true(cfg.has_section(opts), "Windows Full has its options")
	if cfg.has_section(opts):
		a.equals(cfg.get_section_keys(opts), cfg.get_section_keys("preset.0.options"), "same option keys as Windows Prototype")
		for key in cfg.get_section_keys("preset.0.options"):
			a.equals(cfg.get_value(opts, key, null), cfg.get_value("preset.0.options", key, null), "Windows Full option %s equals Windows Prototype's" % key)
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	a.equals(text.count("name=\"Windows Full\""), 1, "the name Windows Full appears once")
	a.equals(text.count("sell_build"), 1, "only Windows Full carries sell_build")


# ------------------------------------------------------------------ flags

func _flags(a) -> void:
	a.equals(_S.get("SELL_FEATURE"), "sell_build", "the sell build's export feature is sell_build")
	a.equals(_S.get("sell_forced"), -1, "sell_forced starts at -1 (ask OS.has_feature)")
	if not _S.has_method("sell_build"):
		a.is_true(false, "SettingsService.sell_build() exists")
		return
	a.equals(_S.call("sell_build"), false, "a build without the feature is not the sell build")
	_pin(1)
	a.equals(_S.call("sell_build"), true, "sell pinned: sell_build() is true")
	a.equals(_S.call("store_build"), true, "...and it is a store build (the existing rule hides codes and the form)")
	a.equals(SettingsService.portal_build(), false, "...but not the portal")
	a.equals(_S.call("epic_build"), false, "...and not Epic")
	a.equals(SettingsService.demo_build(), false, "...and not the demo")
	a.equals(AchievementTracker.enabled(), false, "...and it records no achievements (no store to send them to)")
	_pin(0)
	a.equals(_S.call("store_build"), false, "sell pinned off with portal and Epic off: not a store build")
	_pin(-1)


# ----------------------------------------------------------- what it shows

func _sign_off(a, lang: String) -> void:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_t22_signoff_%s_%d" % [lang, Time.get_ticks_usec()])
	if main == null:
		a.is_true(false, "Main boots")
		return
	if lang != "en":
		main.settings.set_language(lang)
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
	var body := String(main.dialogue.body_label.text)
	var consts: Dictionary = main.get_script().get_script_constant_map()
	a.is_true(not body.strip_edges().is_empty(), "full %s: the sign-off still says how the run closed" % lang)
	a.is_true(RegEx.create_from_string(CODE).search(body) == null, "full %s: the sign-off shows no code" % lang)
	for key in ["COMPLETION_CODE_HINT", "FOLLOW_LINE"]:
		var words: String = main.tr(String(consts.get(key, "")))
		a.is_true(not body.contains(words), "full %s: the sign-off has no %s" % [lang, key])
	a.is_true(not body.contains("itch.io") and not body.to_lower().contains("beta"), "full %s: no itch.io, no beta" % lang)
	a.equals(String(main._card_form_code), "", "full %s: no form key is armed on the card" % lang)
	a.equals(String(main.dialogue.form_pair), "", "full %s: the key row has no form key" % lang)
	a.equals(String(main.stored_completion_code()), "", "full %s: no kept code is shown" % lang)
	main.dialogue.dismiss()
	helper._cleanup(main)


func _shift_one(a) -> void:
	var helper = ShiftOneHelper.new()
	var root := "user://saves_test_t22_s1_%d" % Time.get_ticks_usec()
	var main = helper._boot(a, root)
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
	a.is_true(RegEx.create_from_string(CODE).search(body) == null, "full: shift one's card shows no FS1 code")
	a.is_true(not body.contains(hint), "full: ...and no line about the form")
	a.is_true(not body.strip_edges().is_empty(), "full: the card still shows its conclusion")
	a.equals(String(main._card_form_code), "", "full: no form key is armed after shift one")
	a.equals(String(main.dialogue.form_pair), "", "full: the card's key row has no form key")
	a.is_true(not bool(main._demo_end_up), "full: shift one does not end the game (it is not the demo)")
	# T26: nothing is minted for the form either, so nothing reaches the save.
	main.progress.save_progress()
	var raw := FileAccess.get_file_as_string(root + "_progress.json")
	a.is_true(not raw.is_empty(), "full: progress.json is written after shift one")
	a.is_true(RegEx.create_from_string(CODE).search(raw) == null, "full: progress.json holds no FS1 code after shift one")
	a.equals(String(main._shift_one_code), "", "full: no FS1 code is minted in memory")
	main.dialogue.dismiss()
	a.is_true(main.advance_to_next_chapter(), "full: shift two follows shift one")
	helper._cleanup(main)


func _progress_and_links(a) -> void:
	var main_script := load("res://scripts/app/main.gd")
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_t22_pc_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var reports: Array = main.content.get("reports", [])
	main._record_pillar(String((reports[0] as Dictionary).get("id", "")))
	a.equals(String(main.progress_code()), "", "full: there is no progress code to show")
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main._unhandled_input(esc)
	a.is_true(main.pause_menu.visible, "full: ESC opens the pause menu")
	a.equals(String(main.pause_menu.progress_code), "", "full: the pause menu holds no progress code")
	a.equals(String(main.pause_menu.form_pair_text()), "", "full: the pause menu offers no form")
	main._set_paused(false)
	a.equals(main_script.form_url("FRG-FG1K-7C70", "FP1-VG1V-3YZ3"), "", "full: no form link is made")
	a.equals(main_script.open_form_url("https://example.invalid/x"), false, "full: no form link is opened")
	helper._cleanup(main)


## A desktop build that is not the portal keeps F11 and the DISPLAY row.
func _desktop_rules(a) -> void:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_t22_f11_%d" % Time.get_ticks_usec())
	var before: bool = main.settings.fullscreen()
	var key := InputEventKey.new()
	key.keycode = KEY_F11
	key.pressed = true
	main._take_display_key(key)
	a.is_true(main.settings.fullscreen() != before, "full: F11 still toggles full screen")
	main.settings.set_fullscreen(false)
	helper._cleanup(main)
	var tree := Engine.get_main_loop() as SceneTree
	var settings = SettingsService.new("user://test_t22_rows_%d.json" % Time.get_ticks_usec())
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(settings)
	var kinds: Array = []
	for row in menu._rows:
		var kind := String((row as Dictionary).get("kind", "bus"))
		if kind != "bus":
			kinds.append(kind)
	a.is_true(kinds.has("display"), "full: the DISPLAY row is there")
	tree.root.remove_child(menu)
	menu.free()
	settings.clear()


## T26 (Copilot CP-FULL on 00aed2e): the sign-off hid the code, but the run
## still minted an FRG code and wrote it to progress.json, where the same
## profile's Windows Prototype then showed it with the form. The sold build
## must not mint it and must not write it. Read the file itself, not the
## guarded getter.
func _saved_file(a) -> void:
	_pin(1)
	var helper = CompletionHelper.new()
	var root := "user://saves_test_t22_save_%d" % Time.get_ticks_usec()
	var main = helper._boot(root)
	if main == null:
		a.is_true(false, "Main boots")
		return
	main._dismiss_title()
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	main.pillars = [
		{"chapter_id": "a", "hypothesis": "x", "is_canonical": true},
		{"chapter_id": "b", "hypothesis": "y", "is_canonical": true},
		{"chapter_id": "c", "hypothesis": "z", "is_canonical": true},
	]
	main._on_final_choice("redirect")
	a.is_true(not main._ending.is_empty(), "full: the run resolves an ending")
	a.equals(String(main._completion_code), "", "full: no completion code is minted")
	a.equals(String(main.progress.completion_code()), "", "full: progress keeps no completion code")
	var raw := FileAccess.get_file_as_string(root + "_progress.json")
	a.is_true(raw.contains("redirect"), "full: progress.json records the ending")
	a.is_true(RegEx.create_from_string(CODE).search(raw) == null, "full: progress.json holds no FRG code")
	helper._free(main)
	# The same profile opened by the beta build (Windows Prototype).
	_pin(0)
	var beta = helper._boot(root)
	if beta != null:
		a.equals(String(beta.progress.completion_code()), "", "same profile in Windows Prototype: no FRG code was kept")
		a.equals(String(beta.stored_completion_code()), "", "...so its pause menu and SETTINGS show none")
		helper._cleanup(beta)
	_pin(1)


## T26b (Copilot CP-T26): a store build opened on a profile the beta build
## wrote loaded its FRG/FS1 codes and wrote them back on its next save. A
## store build drops the code fields when it loads and never writes them;
## the beta build keeps them as before.
func _beta_file(root: String) -> Dictionary:
	_pin(0)
	var CompletionCode = load("res://scripts/app/completion_code.gd")
	var frg: String = CompletionCode.encode("redirect", 3, 0, "en", false, 1234)
	var fs1: String = CompletionCode.encode_shift_one(0, true, 0, "en", false, 4321)
	var ProgressScript = load("res://scripts/app/progress_service.gd")
	var ps = ProgressScript.new(root + "_progress.json")
	ps.record_completion_code(frg)
	# T27: shift one's play minutes (T25) ride beside the FS1 code: 2 min 5 s
	# before it (3 whole minutes), then 70 s more on a new run.
	ps.add_shift_one_play(125000)
	ps.record_shift_one_code(fs1)
	ps.add_shift_one_play(70000)
	return {"frg": frg, "fs1": fs1, "raw": FileAccess.get_file_as_string(root + "_progress.json")}


func _beta_profile(a) -> void:
	var root := "user://saves_test_t22_beta_%d" % Time.get_ticks_usec()
	var made := _beta_file(root)
	var raw0 := String(made["raw"])
	a.is_true(raw0.contains(String(made["frg"])) and raw0.contains(String(made["fs1"])), "beta: the beta build writes both codes")
	# The sold build opens that profile.
	_pin(1)
	var helper = CompletionHelper.new()
	var main = helper._boot(root)
	if main == null:
		a.is_true(false, "Main boots")
		return
	a.equals(String(main.progress.completion_code()), "", "full on a beta profile: the FRG code is not loaded")
	a.equals(String(main.progress.shift_one_code()), "", "...nor the FS1 code")
	a.equals(String(main.progress.last_shift_one_code()), "", "...nor the last FS1 code")
	# T27: the minutes the beta build counted are code-shaped data too.
	a.is_true(raw0.contains("shift_one_minutes") and raw0.contains("shift_one_play_ms"), "beta: the beta build writes the play minutes")
	a.equals(int(main.progress.shift_one_minutes()), -1, "full on a beta profile: the shift-one minutes are not loaded")
	a.equals(int(main.progress.shift_one_play_ms()), 0, "...nor the shift-one play time")
	main._dismiss_title()
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	main.pillars = [
		{"chapter_id": "a", "hypothesis": "x", "is_canonical": true},
		{"chapter_id": "b", "hypothesis": "y", "is_canonical": true},
		{"chapter_id": "c", "hypothesis": "z", "is_canonical": true},
	]
	main._on_final_choice("redirect")
	var raw := FileAccess.get_file_as_string(root + "_progress.json")
	a.is_true(raw.contains("redirect"), "full on a beta profile: the ending is recorded")
	a.is_true(RegEx.create_from_string(CODE).search(raw) == null, "full on a beta profile: the saved file holds no code (got %s)" % raw.left(200))
	# A direct write is refused too.
	main.progress.record_completion_code(String(made["frg"]))
	main.progress.record_shift_one_code(String(made["fs1"]))
	main.progress.add_shift_one_play(180000)
	main.progress.save_progress()
	raw = FileAccess.get_file_as_string(root + "_progress.json")
	a.is_true(RegEx.create_from_string(CODE).search(raw) == null, "full: recording a code by hand writes none either")
	a.is_true(not raw.contains("shift_one_minutes") and not raw.contains("shift_one_play_ms"), "full: no play-minutes field is written (got %s)" % raw.left(200))
	a.equals(int(main.progress.shift_one_play_ms()), 0, "full: shift-one play time is not counted")
	helper._cleanup(main)
	# The beta build is unchanged: it loads its codes and writes them back.
	var root2 := "user://saves_test_t22_beta2_%d" % Time.get_ticks_usec()
	var made2 := _beta_file(root2)
	var beta = helper._boot(root2)
	if beta != null:
		a.equals(String(beta.progress.completion_code()), String(made2["frg"]), "beta: its own FRG code still loads")
		a.equals(String(beta.progress.shift_one_code()), String(made2["fs1"]), "beta: its own FS1 code still loads")
		a.equals(int(beta.progress.shift_one_minutes()), 3, "beta: its shift-one minutes still load")
		a.equals(int(beta.progress.shift_one_play_ms()), 70000, "beta: its shift-one play time still loads")
		beta.progress.record_milestone(1)
		beta.progress.save_progress()
		var raw2 := FileAccess.get_file_as_string(root2 + "_progress.json")
		a.is_true(raw2.contains(String(made2["frg"])) and raw2.contains(String(made2["fs1"])), "beta: both codes are written back")
		a.is_true(raw2.contains("\"shift_one_minutes\":3") and raw2.contains("\"shift_one_play_ms\":70000"), "beta: the play minutes are written back (got %s)" % raw2.right(120))
		helper._cleanup(beta)
	_pin(1)
