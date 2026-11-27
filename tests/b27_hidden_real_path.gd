extends SceneTree

## Hidden check for batch 70 (Game Lab 2, 27/11/2026). Cursor never sees this file.
## The B32 contracts through the game's own filing path (_on_report_requested: the
## chain, the board at its minimum, the report's request - test_shift_end_order's walk),
## which the B32 reference test does not take, plus two guards B32 does not have:
## NEW GAME still mints a new FS1 code, and shift two's payoff comes back too.
## Run: godot --headless --path <root> --script res://tests/b27_hidden_real_path.gd
## Prints "H <kind> PASS|FAIL <id> | <observed>"; exit 1 if any check fails.

const Order := preload("res://tests/test_shift_end_order.gd")
const FairPlay := preload("res://tests/test_story_fair_play.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const AssertionsScript := preload("res://tests/test_assertions.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"

var _fails := 0
var _order = null
var _a = null


func _initialize() -> void:
	TranslationServer.set_locale("en")
	SettingsService.portal_forced = 0
	SettingsService.epic_forced = 0
	_a = AssertionsScript.new()
	_order = Order.new()
	for demo in [true, false]:
		_h1_close_at_payoff(demo)
		_h2_close_at_end_card(demo)
		_h3_new_game_new_code(demo)
	_h4_shift_two_payoff()
	print("H SUMMARY fails=%d harness_failures=%d %s" % [_fails, _a.failures.size(), str(_a.failures)])
	quit(1 if _fails > 0 or _a.failures.size() > 0 else 0)


func _check(kind: String, ok: bool, id: String, detail: String) -> void:
	if not ok:
		_fails += 1
	print("H %s %s %s | %s" % [kind, "PASS" if ok else "FAIL", id, detail.substr(0, 140)])


func _speaker(main) -> String:
	if main.dialogue == null or not main.dialogue.visible:
		return "<no card>"
	return String(main.dialogue.speaker_label.text)


func _body(main) -> String:
	if main.dialogue == null or not main.dialogue.visible:
		return ""
	return String(main.dialogue.body_label.text)


func _code(text: String) -> String:
	var found := RegEx.create_from_string(FS1).search(text)
	return found.get_string() if found != null else ""


func _next(main) -> void:
	main.dialogue.dismiss()
	main._on_dialogue_dismissed()


## The tab closes: the Main goes, every file stays.
func _shutdown(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


## Work and file the shift the way the game files. Afterwards the payoff card is up.
func _file_for_real(main) -> void:
	_order._drain_to_room(main)
	var chain: Array = FairPlay.chain_actions(main.content)
	chain.reverse()
	for action in chain:
		main.commit_interaction(InteractionResult.from_content(action))
		_order._drain_to_room(main)
	var canonical: String = _order._canonical(main)
	_order._fill_board(main, canonical)
	main._on_report_requested(canonical)


func _set_build(demo: bool) -> String:
	SettingsService.demo_forced = 1 if demo else 0
	return "demo" if demo else "full"


## Close while the payoff is up; CONTINUE shows the same payoff first, then END OF SHIFT.
func _h1_close_at_payoff(demo: bool) -> void:
	var tag := _set_build(demo)
	var root := "user://b27h_h1_%s_%d" % [tag, Time.get_ticks_usec()]
	var main = _order._boot(_a, root)
	main._dismiss_title()
	_file_for_real(main)
	var speaker := _speaker(main)
	var body := _body(main)
	_check("PRE", speaker.begins_with("REPORT FILED"), "h1.%s.payoff_up_after_real_filing" % tag, speaker)
	_shutdown(main)
	var main2 = _order._boot(_a, root)
	_check("PRE", main2._resume_label() != "", "h1.%s.continue_offered" % tag, str(main2._resume_label()))
	main2._dismiss_title()
	var first := _speaker(main2)
	_check("BEHAVIOUR", first == speaker and _body(main2) == body,
		"h1.%s.same_payoff_first_after_continue" % tag, "first=%s | same body=%s" % [first, str(_body(main2) == body)])
	if first == speaker:
		_next(main2)
		var then := _speaker(main2)
		_check("BEHAVIOUR", then.begins_with("END OF SHIFT"), "h1.%s.end_of_shift_right_after" % tag, then)
	else:
		_check("BEHAVIOUR", false, "h1.%s.end_of_shift_right_after" % tag, "the payoff did not come back")
	_order._cleanup(main2)
	SettingsService.demo_forced = -1


## Close on END OF SHIFT after the payoff went; CONTINUE shows END OF SHIFT first, same code.
func _h2_close_at_end_card(demo: bool) -> void:
	var tag := _set_build(demo)
	var root := "user://b27h_h2_%s_%d" % [tag, Time.get_ticks_usec()]
	var main = _order._boot(_a, root)
	main._dismiss_title()
	_file_for_real(main)
	_next(main)
	var end_speaker := _speaker(main)
	var code_a := _code(_body(main))
	_check("PRE", end_speaker.begins_with("END OF SHIFT") and code_a != "",
		"h2.%s.end_card_with_code" % tag, "%s | code=%s" % [end_speaker, code_a])
	_shutdown(main)
	var main2 = _order._boot(_a, root)
	main2._dismiss_title()
	var back := _speaker(main2)
	var code_b := _code(_body(main2))
	_check("BEHAVIOUR", back.begins_with("END OF SHIFT"), "h2.%s.end_card_first_not_the_payoff_again" % tag, back)
	_check("BEHAVIOUR", code_a != "" and code_b == code_a, "h2.%s.same_code" % tag, "before=%s after=%s" % [code_a, code_b])
	_order._cleanup(main2)
	SettingsService.demo_forced = -1


## NEW GAME after a filed shift one: the next filing gets a code of its own.
func _h3_new_game_new_code(demo: bool) -> void:
	var tag := _set_build(demo)
	var root := "user://b27h_h3_%s_%d" % [tag, Time.get_ticks_usec()]
	var main = _order._boot(_a, root)
	main._dismiss_title()
	_file_for_real(main)
	_next(main)
	var code_a := _code(_body(main))
	main._restart_run()  # NEW GAME; outside a tree the reload is the next boot below
	_shutdown(main)
	var main2 = _order._boot(_a, root)
	if main2.title_screen != null and main2.title_screen.visible:
		main2._dismiss_title()
	_file_for_real(main2)
	var payoff := _speaker(main2)
	_next(main2)
	var code_c := _code(_body(main2))
	_check("PRE", code_a != "" and code_c != "", "h3.%s.both_runs_show_a_code" % tag,
		"first=%s second=%s (second payoff=%s)" % [code_a, code_c, payoff])
	_check("BEHAVIOUR", code_c != "" and code_a != code_c, "h3.%s.new_game_mints_a_new_code" % tag,
		"first run=%s after NEW GAME=%s" % [code_a, code_c])
	_order._cleanup(main2)
	SettingsService.demo_forced = -1


## Full game, shift two: close at its payoff; CONTINUE shows that payoff first.
func _h4_shift_two_payoff() -> void:
	SettingsService.demo_forced = 0
	var root := "user://b27h_h4_full_%d" % Time.get_ticks_usec()
	var main = _order._boot(_a, root)
	main._dismiss_title()
	_file_for_real(main)
	_next(main)  # the payoff goes: END OF SHIFT ONE
	_next(main)  # END OF SHIFT ONE goes: shift two
	_file_for_real(main)
	var speaker := _speaker(main)
	var body := _body(main)
	var index: int = main.chapter_paths.find(main.chapter_path)
	_check("PRE", speaker.begins_with("REPORT FILED") and index == 1, "h4.full.shift_two_payoff_up", "%s | shift index=%d" % [speaker, index])
	_shutdown(main)
	var main2 = _order._boot(_a, root)
	main2._dismiss_title()
	var first := _speaker(main2)
	_check("BEHAVIOUR", first == speaker and _body(main2) == body, "h4.full.shift_two_payoff_first_after_continue",
		"first=%s | same body=%s" % [first, str(_body(main2) == body)])
	_order._cleanup(main2)
	SettingsService.demo_forced = -1
