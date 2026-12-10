extends RefCounted

## Batch 85: the opening is approved (Minh, 03/12) and gains a fourth line.
## A player said: "the game has no intro, it just drops you in; I don't know
## what to do, and I don't know what the goal is when the game is finished."
## The three approved lines say who, where and the first step; none says what
## the shift is for. The goal line goes third, before the first step:
##
##   1 You check the cargo at night.   (09/12, was: You are the night-shift auditor.)
##   2 Walk with arrow keys or WASD.   (T16 10/12; 09/12 "Walk with the arrow keys."; was: Night shift, Bay C.)
##   3 Three tasks, top right. Then file the report.
##     (T16 10/12, was: Do tonight's three tasks, then file the report.)
##   4 FIRST STEP: WALK TO <seal>, THEN PRESS <E>
##
## The camera's glance at the first step belongs to line 4 now, not line 3.
## The three sentences and the skip hint are in the catalogue, in every
## language the game ships.
##
## Written from the brief (lo85/TASK.md) before the code.

const SCENE := "res://scripts/ui/opening_scene.gd"
const WHO := "You check the cargo at night."
const WHERE := "Walk with arrow keys or WASD."
const GOAL := "Three tasks, top right. Then file the report."
const SKIP := "ENTER skip"
const LANGS := ["de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const LINE_SECONDS := 4.0
const WORDS_PER_SECOND := 1.5

## The batch 82 file's boot, camera and cleanup helpers, used as they are.
var _h = load("res://tests/test_lo82_opening_fixes.gd").new()


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_four_lines_goal_third(a)
	_test_the_glance_waits_for_the_first_step_line(a)
	_test_a_skip_during_the_goal_line_still_glances(a)
	_test_the_catalogue_has_the_words(a)
	_test_the_words_are_translated_when_shown(a)
	_h._pin(-1)


func _hold(line: String) -> float:
	return maxf(LINE_SECONDS, float(line.split(" ", false).size()) / WORDS_PER_SECOND)


func _test_four_lines_goal_third(a) -> void:
	_h._pin(1)
	var main = _h._fresh(a, "goal4")
	if main == null:
		return
	var lines: Array = main.opening_lines()
	a.equals(lines.size(), 4, "goal: the opening has four lines")
	if lines.size() == 4:
		a.equals(String(lines[0]), WHO, "goal: line 1 is the approved who")
		a.equals(String(lines[1]), WHERE, "goal: line 2 is the approved where")
		a.equals(String(lines[2]), GOAL, "goal: line 3 says what the shift is for")
		var seal := String(main._anchor_name("seal_c17"))
		a.is_true(not seal.is_empty() and String(lines[3]).contains(seal),
			"goal: line 4 is the first step ('%s')" % lines[3])
	a.is_true(_h._up(main), "goal: the scene is up on a fresh shift one")
	_h._cleanup(main)


func _test_the_glance_waits_for_the_first_step_line(a) -> void:
	_h._pin(1)
	var main = _h._fresh(a, "glance4")
	if main == null:
		return
	var camera = _h._camera(main)
	a.is_true(camera != null, "glance4: the room has its camera")
	if camera == null or not _h._up(main):
		a.is_true(_h._up(main), "glance4: the scene is up")
		_h._cleanup(main)
		return
	var scene = main.opening
	scene.step(_hold(WHO) + _hold(WHERE) + 0.2)
	a.equals(int(scene.highest_line()), 2, "glance4: the goal line is the newest")
	a.is_true(not camera.is_glancing(), "glance4: nothing glances while the goal line is the newest")
	scene.step(_hold(GOAL))
	a.equals(int(scene.highest_line()), 3, "glance4: the first-step line is the newest")
	a.is_true(_h._up(main), "glance4: the scene is still up")
	a.is_true(camera.is_glancing(), "glance4: the camera glances at the first step when its line arrives")
	_h._cleanup(main)


func _test_a_skip_during_the_goal_line_still_glances(a) -> void:
	_h._pin(1)
	var main = _h._fresh(a, "skipgoal")
	if main == null:
		return
	var camera = _h._camera(main)
	if camera == null or not _h._up(main):
		a.is_true(false, "skipgoal: the scene is up and the room has its camera")
		_h._cleanup(main)
		return
	main.opening.step(_hold(WHO) + _hold(WHERE) + 0.2)
	a.is_true(not camera.is_glancing(), "skipgoal: nothing glances during the goal line")
	main.skip_opening()
	a.is_true(not _h._up(main), "skipgoal: skipped")
	a.is_true(camera.is_glancing(), "skipgoal: a skip during the goal line glances at the first step")
	_h._cleanup(main)


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text().replace("\r", "")


## The msgstr of one msgid, on one line; "" when absent.
func _msgstr(po: String, msgid: String) -> String:
	var head := "msgid \"%s\"\nmsgstr \"" % msgid
	var at := po.find(head)
	if at < 0:
		return ""
	var from := at + head.length()
	var to := po.find("\"\n", from)
	if to < 0:
		return ""
	return po.substr(from, to - from)


func _test_the_catalogue_has_the_words(a) -> void:
	var pot := _read("res://localization/ui.pot")
	a.is_true(pot.length() > 1000, "catalogue: localization/ui.pot reads")
	for text in [WHO, WHERE, GOAL, SKIP]:
		a.is_true(pot.contains("msgid \"%s\"" % text), "catalogue: ui.pot has '%s'" % text)
	for lang in LANGS:
		var po := _read("res://localization/ui.%s.po" % lang)
		a.is_true(po.length() > 1000, "catalogue: ui.%s.po reads" % lang)
		for text in [WHO, WHERE, GOAL, SKIP]:
			var said := _msgstr(po, text)
			a.is_true(not said.strip_edges().is_empty() and said != text,
				"catalogue: %s translates '%s' (has '%s')" % [lang, text, said])
		a.is_true(_msgstr(po, SKIP).contains("ENTER"), "catalogue: %s keeps the key name ENTER in the skip hint" % lang)
		# 09/12: line 2 names the keys that walk, not the bay; its letter C went with it.


## What is drawn goes through the catalogue: a made-up language is put in and
## the scene and Main answer in it.
func _test_the_words_are_translated_when_shown(a) -> void:
	var was := TranslationServer.get_locale()
	var made := Translation.new()
	made.locale = "eo"
	made.add_message(WHO, "WHO-EO")
	made.add_message(WHERE, "WHERE-EO")
	made.add_message(GOAL, "GOAL-EO")
	made.add_message(SKIP, "ENTER saltu")
	TranslationServer.add_translation(made)
	_h._pin(1)
	var main = _h._fresh(a, "eo")
	if main != null:
		# After the boot: Main sets the saved language when it boots.
		TranslationServer.set_locale("eo")
		var lines: Array = main.opening_lines()
		if lines.size() == 4:
			a.equals(String(lines[0]), "WHO-EO", "shown: line 1 comes from the catalogue")
			a.equals(String(lines[1]), "WHERE-EO", "shown: line 2 comes from the catalogue")
			a.equals(String(lines[2]), "GOAL-EO", "shown: line 3 comes from the catalogue")
		else:
			a.is_true(false, "shown: four lines (got %d)" % lines.size())
		if _h._up(main) and main.opening.has_method("skip_hint_text"):
			a.is_true(String(main.opening.skip_hint_text()).contains("saltu"),
				"shown: the skip hint comes from the catalogue ('%s')" % main.opening.skip_hint_text())
		else:
			a.is_true(false, "shown: the scene is up and answers skip_hint_text()")
		_h._cleanup(main)
	TranslationServer.set_locale(was)
	TranslationServer.remove_translation(made)
