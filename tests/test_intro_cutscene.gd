extends RefCounted

## T1, 10/12/2026: an intro cutscene before shift one's opening lines.
## Minh's brief (relayed by System Asus): a few frames that come on and cut
## out with a flicker, enough for a newcomer to know three things -
##   goal:       what this game is for,
##   experience: what playing it will feel like,
##   journey:    whether the road ahead is worth being curious about.
## At most 25 seconds; any key, click or pad button skips; it plays by itself
## only the first time (a flag in settings.json); afterwards the opening's
## option A lines run as before. No twist or ending is told. Art from the
## repo only. Written before the code (storyboard in forge-status.md).

const SCENE := "res://scripts/ui/intro_cutscene.gd"
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]
## Minh, 10/12 rewrite: 45-70 s in all, 2-4 sentences a frame, typed in,
## each frame held long enough to read at about 15 characters a second.
const MIN_TOTAL := 45.0
const MAX_SECONDS := 70.0
const READ_CPS := 15.0
## The first version's AI-sounding maxims, and the habits Minh named.
const AI_TELLS := [
	"Walk the bay.", "Check every seal.", "Each one hides something", "Find the truth",
	"File your report.", "—", "Not just", "not only",
	# Stranger review 10/12, item 5: the stock tape opener, and a line only
	# someone who has played already understands.
	"If you're hearing this", "Read the stripe",
]
const QUESTIONS := ["goal", "experience", "journey"]
## Words that would tell the twist, the ending or who did it.
const SPOILERS := [
	"weapon", "command", "frame", "framed", "mara", "bio-6", "k-black", "ending",
	"ecolog", "lie", "lied", "cover-up", "conspiracy", "kill",
]
const LANGS := ["de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const ROW_PX := 600.0
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
## Art the scene may draw: the repo's own, no new image.
const ALLOWED_ART := [
	"res://assets/art/title_backdrop.png",
	"res://assets/art/crowd_hd.png",
	"res://assets/art/backdrops/cargo_backdrop.png",
	"res://assets/art/worker.png",
	"res://assets/art/surveillance.png",
	"res://assets/art/backdrops/growth_backdrop.png",
	"res://assets/art/backdrops/holding_backdrop.png",
	"res://assets/ui/wordmark.png",
]

var _S = load("res://scripts/app/settings_service.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	a.is_true(ResourceLoader.exists(SCENE), "intro: %s exists" % SCENE)
	if not ResourceLoader.exists(SCENE):
		return
	_test_storyboard(a)
	_test_no_spoilers(a)
	_test_review_fixes(a)
	_test_stranger_round2(a)
	_test_only_repo_art(a)
	_test_web_safe(a)
	_test_settings_flag(a)
	_test_scene_alone(a)
	_test_skip_inputs(a)
	_test_steady_has_no_flicker(a)
	_test_first_run_plays_then_opening(a)
	_test_skip_in_game_then_opening(a)
	_test_second_run_goes_straight_to_opening(a)
	_test_not_without_the_opening_or_for_tests(a)
	_test_replay_from_title(a)
	_test_translated_and_fits(a)
	_pin(-1)
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")


func _pin(value: int) -> void:
	_S.set("opening_forced", value)


func _frames() -> Array:
	var consts: Dictionary = (load(SCENE) as Script).get_script_constant_map()
	return consts.get("FRAMES", [])


func _test_storyboard(a) -> void:
	var frames := _frames()
	a.is_true(frames.size() >= 4 and frames.size() <= 7, "intro: 4-7 frames (%d)" % frames.size())
	var answered := {}
	var scene = load(SCENE).new()
	for frame in frames:
		var text := String(frame.get("text", ""))
		var sentences := _sentences(text)
		a.is_true(sentences >= 2 and sentences <= 4, "intro: '%s' is 2-4 sentences (%d)" % [text, sentences])
		for tell in AI_TELLS:
			a.is_true(not text.contains(tell), "intro: no '%s' in '%s'" % [tell, text])
		var answers := String(frame.get("answers", ""))
		a.is_true(QUESTIONS.has(answers), "intro: '%s' answers one of Minh's three questions ('%s')" % [text, answers])
		answered[answers] = true
	for question in QUESTIONS:
		a.is_true(answered.has(question), "intro: some frame answers '%s'" % question)
	for lang in ["en"] + LANGS:
		TranslationServer.set_locale(lang)
		var total := 0.0
		for frame in frames:
			var shown := String(TranslationServer.translate(String(frame["text"])))
			var seconds := float(scene.seconds_for(shown))
			var reading := float(scene.reading_weight(shown)) / READ_CPS
			a.is_true(seconds >= reading + 1.0, "intro: %s '%s' holds to be read (%.1f s for %.1f s of reading)" % [lang, shown, seconds, reading])
			total += seconds
		a.is_true(total >= MIN_TOTAL and total <= MAX_SECONDS, "intro: %s runs %d-%d s in all (%.1f)" % [lang, int(MIN_TOTAL), int(MAX_SECONDS), total])
	TranslationServer.set_locale("en")
	var sum := 0.0
	for i in frames.size():
		sum += float(scene.frame_seconds(i))
	a.is_true(absf(float(scene.total_seconds()) - sum) < 0.001, "intro: total_seconds() is the frames' sum")
	scene.free()


func _sentences(text: String) -> int:
	var count := 0
	for i in text.length():
		var ch := text[i]
		if (ch == "." or ch == "?" or ch == "!") and (i == text.length() - 1 or text[i + 1] == " "):
			count += 1
	return count


func _test_no_spoilers(a) -> void:
	for frame in _frames():
		var text := String(frame.get("text", "")).to_lower()
		for word in SPOILERS:
			var hit := false
			for token in text.replace(".", " ").replace(",", " ").split(" ", false):
				if token == word or (word.length() > 5 and token.begins_with(word)):
					hit = true
			a.is_true(not hit, "intro: no spoiler '%s' in '%s'" % [word, text])


## Stranger review 10/12 (REVIEW-intro-stranger.md), decided by System Asus
## and Game Lab: (b) the camera picture must not show the still's time - it
## is shift one's answer (23:14 is before the 23:19 breach) - and no line may
## tell the player which clock to doubt; (3) the time frame shows as many
## pips as the night has actions; (4) fr/de/es/pt_BR say "a press on the
## button", never the button word as a bare noun ("Chaque VALIDER").
const BARE_BUTTON := {"fr": ["Chaque "], "de": ["Jedes ", "Jeder "], "es": ["Cada "], "pt_BR": ["Cada "]}


func _test_review_fixes(a) -> void:
	var script := load(SCENE) as Script
	var consts: Dictionary = script.get_script_constant_map()
	var source := String(script.source_code)
	# (b) the still's clock is covered.
	var mask: Rect2 = consts.get("CAMERA_CLOCK_MASK", Rect2())
	var image: Image = (load("res://assets/art/surveillance.png") as Texture2D).get_image()
	var digits := 0
	var outside := 0
	for y in range(30, 36):
		for x in range(30, image.get_width()):
			var c := image.get_pixel(x, y)
			if c.r + c.g + c.b > 1.75:
				digits += 1
				if not mask.has_point(Vector2(x, y) + Vector2(0.5, 0.5)):
					outside += 1
	a.is_true(digits > 20, "intro: the monitor sprite still has its time digits to hide (%d px)" % digits)
	a.is_true(mask.has_area() and outside == 0, "intro: CAMERA_CLOCK_MASK covers every pixel of the still's time (%d left)" % outside)
	a.is_true(_body(source, "_draw_camera").contains("CAMERA_CLOCK_MASK"), "intro: the camera frame draws the clock mask")
	var time := RegEx.new()
	time.compile("\\d{1,2}\\s*([:：h時点]|heures?)\\s*\\d\\d")
	for lang in ["en"] + LANGS:
		TranslationServer.set_locale(lang)
		for frame in _frames():
			var shown := String(TranslationServer.translate(String(frame["text"])))
			a.is_true(time.search(shown) == null, "intro: %s names no time of day: '%s'" % [lang, shown])
	TranslationServer.set_locale("en")
	for frame in _frames():
		if String(frame["id"]) == "report":
			var text := String(frame["text"]).to_lower()
			a.is_true(not text.contains("clock") and not text.contains("lane 2"), "intro: the report frame does not point at a clock: '%s'" % text)
	# (3) as many pips as actions.
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/chapter_1.json"))
	var budget := int(chapter.get("action_budget", -1))
	a.is_true(int(consts.get("ACTION_PIPS", 0)) == budget, "intro: ACTION_PIPS is shift one's action budget (%s vs %d)" % [str(consts.get("ACTION_PIPS")), budget])
	var draw_time := _body(source, "_draw_time")
	a.is_true(draw_time.contains("in ACTION_PIPS"), "intro: the time frame draws ACTION_PIPS pips")
	# One colour, as the HUD's gauge: per-pip steps would teach thresholds
	# the shift does not have (chapter_1: amber at 3, red at 6).
	a.is_true(draw_time.contains("UiPalette.COST"), "intro: pips are the HUD's spent-time amber")
	for step in ["UiPalette.OK", "UiPalette.CAUTION", "UiPalette.ALERT"]:
		a.is_true(not draw_time.contains(step), "intro: no per-pip colour step (%s)" % step)
	var camera := _body(source, "_draw_camera")
	a.is_true(camera.find("CAMERA_CLOCK_MASK") > camera.find("draw_texture_rect(CAMERA"), "intro: the clock mask is drawn over the monitor, not under it")
	# (4) the button is pressed, not used as a noun.
	for lang in BARE_BUTTON:
		TranslationServer.set_locale(lang)
		var button := String(TranslationServer.translate("COMMIT"))
		for frame in _frames():
			if String(frame["id"]) != "time":
				continue
			var shown := String(TranslationServer.translate(String(frame["text"])))
			a.is_true(shown.contains(button), "intro: %s time frame names the button %s: '%s'" % [lang, button, shown])
			for lead in BARE_BUTTON[lang]:
				a.is_true(not shown.contains(lead + button), "intro: %s does not use %s as a bare noun ('%s%s')" % [lang, button, lead, button])
	TranslationServer.set_locale("en")


## Stranger review 10/12, items 5-7 and 9 (items 2-4 are _test_review_fixes;
## item 1 and 9's wheel are in _test_skip_inputs; item 8, Latin letters and
## digits drawn small beside CJK, is the game-wide font fix of another branch).
const SPACED := ["en", "de", "es", "fr", "pt_BR", "ru", "vi"]
## A comfortable line, not a 110-letter one (item 6).
const MAX_LINE_CHARS := 90
## Japanese: a line may end only after these (item 7: "見つ / けた。").
const JA_LINE_ENDS := "、。！？」』"


func _test_stranger_round2(a) -> void:
	var script := load(SCENE) as Script
	var consts: Dictionary = script.get_script_constant_map()
	var size := int(consts.get("CAPTION_SIZE", 12))
	var width := float(consts.get("CAPTION_WIDTH", 0.0))
	a.is_true(width > 0.0, "intro: CAPTION_WIDTH is set")
	# (5) the Vietnamese "read the stripe" went with the English.
	TranslationServer.set_locale("vi")
	for frame in _frames():
		var shown := String(TranslationServer.translate(String(frame["text"])))
		a.is_true(not shown.contains("vạch sơn mà đọc") and not shown.begins_with("Bạn nghe được đoạn này"), "intro: vi has no stock opener or stripe line: '%s'" % shown)
	TranslationServer.set_locale("en")
	# (6) the header is the words' own face and size, not a wider one.
	var scene = _scene()
	var caption: Label = scene.get_node_or_null("Caption")
	var source: Label = scene.get_node_or_null("Source")
	if caption != null and source != null:
		a.is_true(source.get_theme_font("font") == caption.get_theme_font("font"), "intro: the header uses the words' face")
		a.equals(source.get_theme_font_size("font_size"), caption.get_theme_font_size("font_size"), "intro: the header is the words' size")
		a.is_true(caption.size.x <= width + 0.5, "intro: the caption label is CAPTION_WIDTH wide (%d)" % int(caption.size.x))
	else:
		a.is_true(false, "intro: Caption and Source labels exist")
	_drop(scene)
	# (6) no word left alone on the last line; no 110-letter lines.
	# (7) Japanese breaks after punctuation only.
	for lang in ["en"] + LANGS:
		TranslationServer.set_locale(lang)
		FontFallbacks.apply("" if lang == "en" else lang)
		var font := _font()
		if font == null:
			continue
		for frame in _frames():
			var shown := String(TranslationServer.translate(String(frame["text"])))
			var lines := _wrap(script.breakable(shown, lang), font, size, width)
			if lines.is_empty():
				a.is_true(false, "intro: %s '%s' wraps" % [lang, shown])
				continue
			var last := String(lines[-1]).strip_edges()
			if SPACED.has(lang):
				a.is_true(lines.size() == 1 or last.split(" ", false).size() >= 2, "intro: %s no lone word on the last line ('%s' in '%s')" % [lang, last, shown])
				for line in lines:
					a.is_true(String(line).strip_edges().length() <= MAX_LINE_CHARS, "intro: %s line of at most %d letters (%d): '%s'" % [lang, MAX_LINE_CHARS, String(line).strip_edges().length(), line])
			else:
				a.is_true(lines.size() == 1 or last.length() >= 4, "intro: %s no stub last line ('%s')" % [lang, last])
			if lang == "ja":
				for i in lines.size():
					var line := String(lines[i]).strip_edges()
					a.is_true(not "、。".contains(line.left(1)), "intro: ja line does not start on a stop: '%s'" % line)
					if i < lines.size() - 1:
						a.is_true(JA_LINE_ENDS.contains(line.right(1)), "intro: ja line breaks after punctuation, not inside a word: '%s'" % line)
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")
	# The scene shows the breakable text and reports the plain one.
	TranslationServer.set_locale("ja")
	var ja = _scene()
	ja.seek_frame(1)
	var label: Label = ja.get_node_or_null("Caption")
	var plain := String(TranslationServer.translate(String(_frames()[1]["text"])))
	if label != null:
		a.equals(label.text, String(script.breakable(plain, "ja")), "intro: ja caption carries the break marks")
	a.equals(String(ja.caption_text()), plain, "intro: caption_text() is the words without marks")
	_drop(ja)
	TranslationServer.set_locale("en")
	a.equals(String(script.breakable("Walk and read.", "en")), "Walk and read.", "intro: other languages' text is left as it is")


## The lines a Label of `width` breaks `text` into (the caption's own flags).
func _wrap(text: String, font: Font, size: int, width: float) -> Array:
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(text, font, size)
	paragraph.width = width
	var out := []
	for i in paragraph.get_line_count():
		var r := paragraph.get_line_range(i)
		out.append(text.substr(r.x, r.y - r.x).replace(char(0x2060), ""))
	return out


func _body(source: String, name: String) -> String:
	var start := source.find("func %s(" % name)
	if start < 0:
		return ""
	var end := source.find("\nfunc ", start + 1)
	return source.substr(start, (end if end > 0 else source.length()) - start)


func _test_only_repo_art(a) -> void:
	var source := String((load(SCENE) as Script).source_code)
	var regex := RegEx.new()
	regex.compile("res://[A-Za-z0-9_/.-]+\\.(png|jpg|jpeg|webp|svg)")
	var used := 0
	for found in regex.search_all(source):
		var path := found.get_string()
		used += 1
		a.is_true(ALLOWED_ART.has(path), "intro: draws only the repo's own art (%s)" % path)
		a.is_true(ResourceLoader.exists(path), "intro: %s is in the repo" % path)
	a.is_true(used >= 4, "intro: frames are cut from the game's own art (%d images)" % used)


## The web builds are single-threaded (nothreads template): nothing here may
## start a thread or block the main loop.
func _test_web_safe(a) -> void:
	var source := String((load(SCENE) as Script).source_code)
	for banned in ["Thread.new", "WorkerThreadPool", "Semaphore", "Mutex", "OS.delay", "await ", "JavaScriptBridge", "OS.execute"]:
		a.is_true(not source.contains(banned), "intro: web-safe, no '%s'" % banned)
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	a.is_true(not presets.is_empty(), "intro: export_presets.cfg reads")
	for block in presets.split("[preset."):
		if not block.contains("opening_trial"):
			continue
		var name_at := block.find("name=\"")
		var name := block.substr(name_at + 6, block.find("\"", name_at + 6) - name_at - 6) if name_at >= 0 else "?"
		a.is_true(block.contains("export_filter=\"all_resources\""),
			"intro: preset %s packs every resource, so the scene and its art ship" % name)
		for path in ALLOWED_ART + [SCENE]:
			var rel := String(path).trim_prefix("res://")
			var excluded := false
			for line in block.split("\n"):
				if line.begins_with("exclude_filter="):
					excluded = line.contains(rel)
			a.is_true(not excluded, "intro: preset %s does not exclude %s" % [name, rel])


func _test_settings_flag(a) -> void:
	var path := "user://intro_flag_test_%d.json" % Time.get_ticks_usec()
	var settings = _S.new(path)
	a.is_true(settings.has_method("intro_seen") and settings.has_method("set_intro_seen"),
		"settings: intro_seen() / set_intro_seen()")
	if not settings.has_method("intro_seen"):
		return
	a.is_true(not settings.intro_seen(), "settings: a new player has not seen the intro")
	settings.set_intro_seen(true)
	settings.save_settings()
	var again = _S.new(path)
	again.load_settings()
	a.is_true(again.intro_seen(), "settings: the flag survives a restart")
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{\"intro_seen\": \"yes\"}")
	broken.close()
	var odd = _S.new(path)
	odd.load_settings()
	a.is_true(not odd.intro_seen(), "settings: a non-bool flag reads as not seen")
	settings.clear()


func _scene(on_frame: Callable = Callable()):
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load(SCENE).new()
	tree.root.add_child(scene)
	if on_frame.is_valid():
		scene.frame_shown.connect(on_frame)
	scene.present()
	return scene


func _drop(scene) -> void:
	if scene != null and is_instance_valid(scene):
		if scene.get_parent() != null:
			scene.get_parent().remove_child(scene)
		scene.free()


func _test_scene_alone(a) -> void:
	var shown: Array[int] = []
	var scene = _scene(func(index: int) -> void: shown.append(index))
	var ended := [0]
	scene.finished.connect(func() -> void: ended[0] += 1)
	var frames := _frames()
	a.is_true(not scene.is_over(), "scene: up once presented")
	a.equals(scene.frame_index(), 0, "scene: opens on the first frame")
	var total := float(scene.total_seconds())
	var t := 0.0
	while t < total + 0.5:
		scene.step(0.1)
		t += 0.1
		if not scene.is_over():
			var index := int(scene.frame_index())
			if index >= 0 and index < frames.size():
				var full := tr(String(frames[index]["text"]))
				var now := String(scene.caption_text())
				a.is_true(full.begins_with(now) and (now.is_empty() or scene.caption_visible()),
					"scene: the caption is the frame's own words, typed so far ('%s')" % now)
	a.is_true(scene.is_over(), "scene: over on its own after %.1f s" % total)
	a.is_true(not scene.ended_by_skip(), "scene: ...not by a skip")
	a.equals(ended[0], 1, "scene: finished is sent once")
	a.equals(shown.size(), frames.size(), "scene: every frame was shown (%s)" % str(shown))
	scene.skip()
	a.equals(ended[0], 1, "scene: a skip after the end sends nothing more")
	_drop(scene)
	# seek() for the capture tool: a moment of any frame, still and reproducible.
	var still = _scene()
	for i in frames.size():
		still.seek_frame(i)
		a.equals(int(still.frame_index()), i, "scene: seek_frame(%d) lands on it" % i)
		a.is_true(still.caption_visible(), "scene: frame %d's words are up when seeked" % i)
		a.is_true(not still.is_over(), "scene: seeking does not end it")
	_drop(still)
	# The words type in, then stand whole until the cut.
	var typing = _scene()
	var first := tr(String(frames[0]["text"]))
	typing.seek(0.6)
	var early := String(typing.caption_text())
	a.is_true(early.length() > 0 and early.length() < first.length(), "scene: early in a frame only part of the words is up (%d of %d)" % [early.length(), first.length()])
	typing.seek(float(typing.frame_seconds(0)) - 0.5)
	a.equals(String(typing.caption_text()), first, "scene: before the cut every word is up")
	a.is_true(not String(typing.source_text()).is_empty(), "scene: a source line says whose words these are")
	_drop(typing)


func _press_key(code: Key, echo := false) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	key.echo = echo
	return key


func _test_skip_inputs(a) -> void:
	# Stranger review 10/12, item 1: one press used to throw the whole
	# 45-70 s intro away. Now ESC (pad B, pad START) skips it all; any other
	# press finishes the words typing in, then goes on to the next frame.
	var pad_b := InputEventJoypadButton.new()
	pad_b.button_index = JOY_BUTTON_B
	pad_b.pressed = true
	var pad_start := InputEventJoypadButton.new()
	pad_start.button_index = JOY_BUTTON_START
	pad_start.pressed = true
	var skips := {"ESC": _press_key(KEY_ESCAPE), "pad B": pad_b, "pad START": pad_start}
	for label in skips:
		var scene = _scene()
		scene.step(0.6)
		scene._input(skips[label])
		a.is_true(scene.is_over() and scene.ended_by_skip(), "skip: %s ends the intro" % label)
		_drop(scene)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	var steps := {
		"a letter key (X)": _press_key(KEY_X),
		"ENTER": _press_key(KEY_ENTER),
		"SPACE": _press_key(KEY_SPACE),
		"an arrow key": _press_key(KEY_UP),
		"a left click": click,
		"a right click": right,
		"pad A": pad,
		"a tap": touch,
	}
	for label in steps:
		var scene = _scene()
		scene.step(0.6)
		var whole := String(tr(String(_frames()[0]["text"])))
		a.is_true(String(scene.caption_text()).length() < whole.length(), "step: %s - frame 1 is still typing at 0.6 s" % label)
		scene._input(steps[label])
		a.is_true(not scene.is_over(), "step: %s does not end the intro" % label)
		a.equals(int(scene.frame_index()), 0, "step: %s first finishes the words, on frame 1" % label)
		a.equals(String(scene.caption_text()), whole, "step: %s puts every word of frame 1 up" % label)
		scene.step(0.05)
		scene._input(steps[label])
		a.equals(int(scene.frame_index()), 1, "step: %s again goes on to frame 2" % label)
		a.is_true(not scene.is_over(), "step: ...and the intro is still up")
		_drop(scene)
	# Pressing through every frame ends it as if it ran out: not a skip.
	var through = _scene()
	var ended := [0]
	through.finished.connect(func() -> void: ended[0] += 1)
	through.step(0.6)
	var presses := 0
	while not through.is_over() and presses < 40:
		through._input(_press_key(KEY_ENTER))
		through.step(0.05)
		presses += 1
	a.is_true(through.is_over(), "step: pressing on through the last frame ends the intro (%d presses)" % presses)
	a.is_true(presses <= _frames().size() * 2, "step: at most two presses a frame (%d)" % presses)
	a.is_true(not through.ended_by_skip(), "step: read to the end is not a skip")
	a.equals(ended[0], 1, "step: finished is sent once")
	_drop(through)
	# Not taken: a held key's repeat, a release, the stick drifting, the mouse
	# moving, and the mouse wheel (item 9: a wheel turn is a "pressed" button).
	var release := _press_key(KEY_X)
	release.pressed = false
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.4
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(3, 1)
	var quiet := {"a key repeat": _press_key(KEY_ENTER, true), "a key release": release, "the stick": stick, "the mouse moving": move}
	for wheel in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		var turn := InputEventMouseButton.new()
		turn.button_index = wheel
		turn.pressed = true
		quiet["the wheel (%d)" % wheel] = turn
	for label in quiet:
		var scene = _scene()
		scene.step(0.6)
		var before := String(scene.caption_text())
		scene._input(quiet[label])
		a.is_true(not scene.is_over(), "quiet: %s does not end it" % label)
		a.equals(int(scene.frame_index()), 0, "quiet: %s does not move a frame" % label)
		a.equals(String(scene.caption_text()), before, "quiet: %s does not hurry the words" % label)
		_drop(scene)
	# The key that began the shift is not taken: a short guard.
	# One long frame (a hidden tab, a hitch) does not run it out unseen.
	var hitch = _scene()
	hitch._process(30.0)
	a.is_true(not hitch.is_over(), "skip: one 30 s frame does not end the intro")
	_drop(hitch)
	var early = _scene()
	early.step(0.05)
	early._input(_press_key(KEY_ENTER))
	early._input(_press_key(KEY_ESCAPE))
	a.is_true(not early.is_over(), "skip: a press in the first instant (the title's ENTER) does not skip it")
	a.equals(int(early.frame_index()), 0, "skip: ...nor move it on")
	_drop(early)
	# The hint names both keys, in the words of the device in hand.
	var was_pad: bool = InputGlyphs.pad
	var was_mouse: bool = InputGlyphs.mouse
	var hinted = _scene()
	hinted.step(0.6)
	InputGlyphs.pad = false
	InputGlyphs.mouse = false
	var keys := String(hinted.skip_hint_text())
	a.is_true(keys.contains("ENTER") and keys.contains("ESC"), "hint: keyboard says ENTER next, ESC skip ('%s')" % keys)
	a.is_true(not keys.to_lower().contains("any key"), "hint: no 'any key' ('%s')" % keys)
	InputGlyphs.mouse = true
	var mouse := String(hinted.skip_hint_text())
	a.is_true(mouse.contains("CLICK") and mouse.contains("ESC"), "hint: after a click, CLICK next, ESC skip ('%s')" % mouse)
	InputGlyphs.mouse = false
	InputGlyphs.pad = true
	var pad_hint := String(hinted.skip_hint_text())
	a.is_true(pad_hint.contains("A") and pad_hint.contains("B") and not pad_hint.contains("ESC") and not pad_hint.contains("ENTER"),
		"hint: on a pad, A next, B skip ('%s')" % pad_hint)
	# The intro swallows every press, so it must note the device itself:
	# a click makes the hint say CLICK, a pad button A/B (review, 10/12).
	InputGlyphs.pad = false
	InputGlyphs.mouse = false
	var clicked := InputEventMouseButton.new()
	clicked.button_index = MOUSE_BUTTON_LEFT
	clicked.pressed = true
	hinted._input(clicked)
	a.is_true(InputGlyphs.mouse and String(hinted.skip_hint_text()).contains("CLICK"), "hint: a click in the intro turns the hint to CLICK ('%s')" % hinted.skip_hint_text())
	var pad_press := InputEventJoypadButton.new()
	pad_press.button_index = JOY_BUTTON_A
	pad_press.pressed = true
	hinted._input(pad_press)
	a.is_true(InputGlyphs.pad and not String(hinted.skip_hint_text()).contains("ESC"), "hint: a pad button in the intro turns the hint to A/B ('%s')" % hinted.skip_hint_text())
	InputGlyphs.pad = was_pad
	InputGlyphs.mouse = was_mouse
	_drop(hinted)


func _test_steady_has_no_flicker(a) -> void:
	var was: bool = UiMotion.steady
	UiMotion.steady = true
	var scene = _scene()
	var frames := _frames()
	var first := float(scene.frame_seconds(0))
	var dark := 0
	var t := 0.0
	while t < first - 0.35:
		scene.seek(t)
		if float(scene.light()) < 0.99:
			dark += 1
		t += 0.02
	a.equals(dark, 0, "steady motion: no flicker inside a frame")
	_drop(scene)
	UiMotion.steady = false
	var flicker = _scene()
	var seen_dark := false
	t = 0.0
	while t < 0.5:
		flicker.seek(t)
		if float(flicker.light()) < 0.5:
			seen_dark = true
		t += 0.02
	a.is_true(seen_dark, "default motion: the frame flickers on")
	_drop(flicker)
	UiMotion.steady = was


# --- In the game --------------------------------------------------------------


func _boot(a, tag: String, save_root: String = ""):
	if save_root.is_empty():
		save_root = "user://saves_test_intro_%s_%d" % [tag, Time.get_ticks_usec()]
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	if "intro_cutscene" in main:
		main.intro_cutscene = true
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _fresh(a, tag: String, save_root: String = ""):
	var main = _boot(a, tag, save_root)
	if main == null:
		return null
	main._dismiss_title()
	return main


func _cleanup(main, keep_settings := false) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if not keep_settings and main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


func _has(a, main, method: String) -> bool:
	var ok: bool = main.has_method(method)
	a.is_true(ok, "Main has %s()" % method)
	return ok


func _seen_on_disk(save_root: String) -> bool:
	var settings = _S.new(save_root + "_settings.json")
	settings.load_settings()
	return settings.has_method("intro_seen") and bool(settings.intro_seen())


func _test_first_run_plays_then_opening(a) -> void:
	_pin(1)
	var root := "user://saves_test_intro_first_%d" % Time.get_ticks_usec()
	var main = _fresh(a, "first", root)
	if main == null:
		return
	if not _has(a, main, "intro_up"):
		_cleanup(main)
		return
	a.is_true(main.intro_up(), "game: a first shift one opens on the intro")
	a.is_true(not main.opening_up(), "game: the opening lines wait for it")
	a.is_true(main._is_modal_ui_open(), "game: the intro holds the player still")
	if main.player != null and "controls_enabled" in main.player:
		main._sync_player_controls()
		a.is_true(not main.player.controls_enabled, "game: the player cannot walk under it")
	a.is_true(not main.dialogue.visible, "game: no briefing over it")
	a.is_true(not _seen_on_disk(root), "game: not marked seen while it plays")
	var scene = main.intro
	scene.step(float(scene.total_seconds()) + 0.1)
	a.is_true(not main.intro_up(), "game: the intro ends on its own")
	a.is_true(main.opening_up(), "game: then the opening's lines (option A) start")
	var lines: Array = main.opening_lines()
	a.equals(String(lines[1]), "Walk with arrow keys or WASD.", "game: ...with option A's key line (T16: both key sets)")
	a.is_true(_seen_on_disk(root), "game: the intro is marked seen in settings.json")
	main.opening.step(float(main.opening.total_seconds()) + 0.1)
	a.is_true(not main._is_modal_ui_open(), "game: after both, nothing holds the player")
	if main.player != null and "controls_enabled" in main.player:
		a.is_true(main.player.controls_enabled, "game: the player can walk")
	_cleanup(main)
	_pin(-1)


func _test_skip_in_game_then_opening(a) -> void:
	_pin(1)
	var root := "user://saves_test_intro_skip_%d" % Time.get_ticks_usec()
	var main = _fresh(a, "skip", root)
	if main == null or not main.has_method("intro_up") or not main.intro_up():
		a.is_true(false, "game: the intro is up to skip")
		if main != null:
			_cleanup(main)
		_pin(-1)
		return
	main.intro.step(0.6)
	main.intro._input(_press_key(KEY_X))
	a.is_true(main.intro_up(), "game: a letter key does not throw the intro away")
	main.intro._input(_press_key(KEY_ESCAPE))
	a.is_true(not main.intro_up(), "game: ESC skips the intro")
	a.is_true(main.opening_up(), "game: the opening lines follow a skip too")
	a.is_true(_seen_on_disk(root), "game: a skipped intro counts as seen")
	_cleanup(main)
	_pin(-1)


func _test_second_run_goes_straight_to_opening(a) -> void:
	_pin(1)
	var root := "user://saves_test_intro_twice_%d" % Time.get_ticks_usec()
	var first = _fresh(a, "twice1", root)
	if first == null or not first.has_method("intro_up"):
		if first != null:
			_cleanup(first)
		_pin(-1)
		return
	if first.intro_up():
		first.intro.step(float(first.intro.total_seconds()) + 0.1)
	_cleanup(first, true)
	var second = _fresh(a, "twice2", root)
	if second == null:
		_pin(-1)
		return
	a.is_true(not second.intro_up(), "game: the second launch does not play the intro again")
	a.is_true(second.opening_up(), "game: it opens on the opening lines straight away")
	_cleanup(second)
	_pin(-1)


func _test_not_without_the_opening_or_for_tests(a) -> void:
	_pin(0)
	var off = _fresh(a, "no_opening")
	if off != null:
		a.is_true(off.has_method("intro_up") and not off.intro_up(), "game: no intro where the opening is switched off")
		_cleanup(off)
	_pin(1)
	var root := "user://saves_test_intro_harness_%d" % Time.get_ticks_usec()
	var tree := Engine.get_main_loop() as SceneTree
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	a.is_true(main.has_method("intro_up") and not main.intro_up(),
		"game: the test harness (and the cert tools) see no intro unless they ask")
	a.is_true(main.opening_up(), "game: ...the opening is up as before")
	_cleanup(main)
	_pin(-1)


func _test_replay_from_title(a) -> void:
	_pin(1)
	var root := "user://saves_test_intro_title_%d" % Time.get_ticks_usec()
	var unseen = _boot(a, "title0", root)
	if unseen == null:
		_pin(-1)
		return
	a.is_true(not _has_entry(unseen, "intro"), "title: no WATCH INTRO before the intro was seen")
	_cleanup(unseen)
	var seen_settings = _S.new(root + "_settings.json")
	if seen_settings.has_method("set_intro_seen"):
		seen_settings.set_intro_seen(true)
		seen_settings.save_settings()
	var main = _boot(a, "title1", root)
	if main == null:
		_pin(-1)
		return
	a.is_true(_has_entry(main, "intro"), "title: WATCH INTRO is offered once it was seen")
	var index := _entry_index(main, "intro")
	if index >= 0 and main.has_method("intro_up"):
		main.title_screen.selected = index
		main._activate_title_choice()
		a.is_true(main.intro_up(), "title: WATCH INTRO plays the intro")
		a.is_true(main.title_screen.visible, "title: ...over the title, which stays")
		main.intro.step(0.6)
		main.intro._input(_press_key(KEY_ESCAPE))
		a.is_true(not main.intro_up(), "title: ESC ends the replay")
		a.is_true(main.title_screen.visible, "title: back on the title")
		a.is_true(not main.opening_up(), "title: no shift or opening was started by it")
		a.is_true(not main._title_dismissed, "title: the title was not dismissed")
	_cleanup(main)
	_pin(-1)


func _has_entry(main, action: String) -> bool:
	return _entry_index(main, action) >= 0


func _entry_index(main, action: String) -> int:
	if main.title_screen == null or not "entries" in main.title_screen:
		return -1
	var entries: Array = main.title_screen.entries
	for i in entries.size():
		if String(entries[i].get("action", "")) == action:
			return i
	return -1


func _test_translated_and_fits(a) -> void:
	var consts: Dictionary = (load(SCENE) as Script).get_script_constant_map()
	var size := int(consts.get("CAPTION_SIZE", 0))
	var max_lines := int(consts.get("CAPTION_LINES", 0))
	var box: Rect2 = consts.get("BOX", Rect2())
	a.is_true(size >= 12, "intro: the words are at least 12 px (%d)" % size)
	# Forge Pixel is a 12 px bitmap face: at 15 or 18 px its pixels are
	# doubled unevenly and Vietnamese reads wrong ("và" drew like "wà" at 18,
	# Asus capture 10/12). Whole multiples of 12 only.
	for key in ["CAPTION_SIZE", "SOURCE_SIZE", "HINT_SIZE"]:
		var px := int(consts.get(key, 0))
		a.is_true(px > 0 and px % 12 == 0, "intro: %s is a whole multiple of the 12 px pixel face (%d)" % [key, px])
	var width := float(consts.get("CAPTION_WIDTH", box.size.x - 20.0))
	a.is_true(width <= box.size.x - 20.0, "intro: the words fit inside the box (%d of %d px)" % [int(width), int(box.size.x)])
	var strings: Array[String] = []
	for frame in _frames():
		strings.append(String(frame["text"]))
	var short: Array[String] = [String(consts.get("SKIP_HINT", "")), String(consts.get("SKIP_HINT_CLICK", "")), String(consts.get("SOURCE", ""))]
	var title_consts: Dictionary = (load("res://scripts/ui/title_screen.gd") as Script).get_script_constant_map()
	short.append(String(title_consts.get("WATCH_INTRO", "")))
	for english in strings + short:
		a.is_true(not english.is_empty(), "intro: a string to translate")
	for lang in ["en"] + LANGS:
		TranslationServer.set_locale(lang)
		FontFallbacks.apply("" if lang == "en" else lang)
		var font := _font()
		for english in strings + short:
			var shown := String(TranslationServer.translate(english))
			if lang != "en":
				a.is_true(shown != english, "intro: %s has '%s' translated" % [lang, english])
		if font == null:
			continue
		var line_h := font.get_height(size)
		for english in strings:
			var shown := String(TranslationServer.translate(english))
			var lines := _wrap(load(SCENE).breakable(shown, lang), font, size, width).size()
			a.is_true(lines <= max_lines, "intro: %s words fit %d lines of %d px (%d): '%s'" % [lang, max_lines, int(width), lines, shown])
		for english in short:
			var shown := String(TranslationServer.translate(english))
			var px := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			a.is_true(px <= ROW_PX * 0.5, "intro: %s '%s' fits its corner (%.0f px)" % [lang, shown, px])
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")
	# Glyphs: test_cjk_coverage checks every ja / zh_CN msgstr against the cut faces.


func _font() -> Font:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.default_font != null:
		return theme.default_font
	return ThemeDB.fallback_font
