extends SceneTree

## B32 reference test by System Asus (NOT Copilot's test): the contract "after closing and CONTINUE,
## the REPORT FILED card comes back and the code on the END OF SHIFT card is the code seen before".
## Run: godot --headless --path <root> --script res://tests/b32_asus_resume_cards.gd
## Prints "B32 PRE|BEHAVIOUR PASS|FAIL <id> | <observed>" lines; exit 1 if any check fails.

const Flow := preload("res://tests/test_run_ending_flow.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const AssertionsScript := preload("res://tests/test_assertions.gd")
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const FRG := "FRG-[0-9A-Z]{4}-[0-9A-Z]{4}"

var _fails := 0
var _pre_fails := 0


func _initialize() -> void:
	TranslationServer.set_locale("en")
	SettingsService.portal_forced = 0
	SettingsService.epic_forced = 0
	var a = AssertionsScript.new()
	var flow = Flow.new()
	for demo in [true, false]:
		_s1_close_at_report_filed(a, flow, demo)
		_s2_close_at_end_card(a, flow, demo)
	_s3_full_run_ending(a, flow)
	print("B32 SUMMARY behaviour_fails=%d pre_fails=%d harness_failures=%d" % [_fails, _pre_fails, a.failures.size()])
	quit(1 if (_fails + _pre_fails) > 0 else 0)


func _check(kind: String, ok: bool, id: String, detail: String) -> void:
	if not ok:
		if kind == "PRE":
			_pre_fails += 1
		else:
			_fails += 1
	print("B32 %s %s %s | %s" % [kind, "PASS" if ok else "FAIL", id, detail])


func _card(main) -> String:
	if main.dialogue == null or not main.dialogue.visible:
		return "<no card>"
	return "[%s] %s" % [String(main.dialogue.speaker_label.text), String(main.dialogue.body_label.text).replace("\n", " / ")]


func _code(text: String, pattern: String) -> String:
	var found := RegEx.create_from_string(pattern).search(text)
	return found.get_string() if found != null else ""


func _head(text: String) -> String:
	return text.substr(0, 120)


## File the report the way the game's own harness does (test_run_ending_flow.gd _reach_the_end), then
## set aside the payoff card exactly as main.gd _on_report_requested() does and show it.
const InteractionResult := preload("res://scripts/core/interaction_result.gd")


func _file_and_show_payoff(main, flow) -> String:
	main._dismiss_title()
	flow._drain(main)
	flow._work_the_shift(main, false)
	var hyp: String = flow._hypothesis(main, true)
	var report_action: Dictionary = main._find_interaction("submit_report")
	main.commit_interaction(InteractionResult.from_content(report_action))
	main._record_pillar(hyp)
	main.saves.save_stable(main.make_snapshot())
	main._record_filed_shift(main.chapter_paths.find(main.chapter_path))
	var conclusion: Dictionary = main.content.get("conclusion_copy", {})
	main._filed_card = {
		"speaker": String(conclusion.get("title", "")),
		"body": "%s

%s

%s" % [
			String(conclusion.get("body", "")),
			String(conclusion.get("command_line", "")),
			String(conclusion.get("npc_line", conclusion.get("mara_line", ""))),
		],
	}
	# Cards the commit queued (lines of the shift) go first; the payoff follows them in the game.
	main._on_report_filed_closed()
	return hyp


## Dismiss cards one at a time until one contains `needle` (at most 12 steps); "" if none did.
func _step_to(main, needle: String) -> String:
	for _i in 12:
		var card := _card(main)
		if card.contains(needle):
			return card
		if card == "<no card>":
			return ""
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return ""


## S1: close the game while the REPORT FILED card is up, come back with CONTINUE.
func _s1_close_at_report_filed(a, flow, demo: bool) -> void:
	SettingsService.demo_forced = 1 if demo else 0
	var tag := "demo" if demo else "full"
	var root := "user://b32_s1_%s_%d" % [tag, Time.get_ticks_usec()]
	var main = flow._boot(a, root)
	_file_and_show_payoff(main, flow)
	var title := String(main.content.get("conclusion_copy", {}).get("title", ""))
	var before := _card(main)
	_check("PRE", title != "" and before.contains(title), "s1.%s.payoff_on_screen_before_close" % tag, _head(before))
	_check("PRE", main.pillars.size() == 1, "s1.%s.conclusion_saved_before_close" % tag, "pillars=%d" % main.pillars.size())
	flow._shutdown(main)  # the tab closes; files stay
	var main2 = flow._boot(a, root)
	_check("PRE", main2._resume_label() != "", "s1.%s.continue_is_offered" % tag, "resume label=%s" % str(main2._resume_label()))
	main2._dismiss_title()  # CONTINUE
	var first := _card(main2)
	_check("BEHAVIOUR", title != "" and first.contains(title), "s1.%s.A1_payoff_card_comes_back_first" % tag, _head(first))
	if first.contains(title):
		main2.dialogue.dismiss()
		main2._on_dialogue_dismissed()
		var after := _step_to(main2, "END OF SHIFT")
		_check("BEHAVIOUR", after != "", "s1.%s.A2_end_of_shift_card_follows_the_payoff" % tag, _head(after))
	else:
		_check("BEHAVIOUR", false, "s1.%s.A2_end_of_shift_card_follows_the_payoff" % tag, "the payoff card did not come back, so nothing follows it; first card was: %s" % _head(first))
	flow._cleanup(main2)
	SettingsService.demo_forced = -1


## S2: dismiss the payoff, see the END OF SHIFT card with its code, close, come back with CONTINUE.
func _s2_close_at_end_card(a, flow, demo: bool) -> void:
	SettingsService.demo_forced = 1 if demo else 0
	var tag := "demo" if demo else "full"
	var root := "user://b32_s2_%s_%d" % [tag, Time.get_ticks_usec()]
	var main = flow._boot(a, root)
	_file_and_show_payoff(main, flow)
	var end_card := _step_to(main, "END OF SHIFT")
	var code_a := _code(end_card, FS1)
	_check("PRE", end_card.contains("END OF SHIFT") and code_a != "", "s2.%s.end_card_with_code_before_close" % tag, "%s | code=%s" % [_head(end_card), code_a])
	flow._shutdown(main)
	var main2 = flow._boot(a, root)
	main2._dismiss_title()  # CONTINUE
	var back := _card(main2)
	var code_b := _code(back, FS1)
	_check("PRE", back.contains("END OF SHIFT") and code_b != "", "s2.%s.end_card_with_a_code_after_continue" % tag, "%s | code=%s" % [_head(back), code_b])
	_check("BEHAVIOUR", code_a != "" and code_a == code_b, "s2.%s.B_same_code_after_continue" % tag, "before=%s after=%s" % [code_a, code_b])
	flow._cleanup(main2)
	SettingsService.demo_forced = -1


## S3: full run, close while an ending card is up: the FRG code is kept and reachable.
func _s3_full_run_ending(a, flow) -> void:
	SettingsService.demo_forced = 0
	var root := "user://b32_s3_%d" % Time.get_ticks_usec()
	var main = flow._boot(a, root)
	flow._reach_the_end(main, true)
	flow._dismiss_until_choice(main)
	main.final_choice.index = flow._index_of_open(main.final_choice.choices)
	main.final_choice._unhandled_input(flow._accept())
	var kept := String(main.progress.completion_code())
	var card := _card(main)
	_check("PRE", _code(kept, FRG) != "" and card.contains("ENDING"), "s3.full.ending_card_up_and_code_kept", "%s | kept=%s" % [_head(card), kept])
	var seen_on_card := _code(card, FRG)
	flow._shutdown(main)
	var main2 = flow._boot(a, root)
	var stored: String = main2.stored_completion_code()
	_check("PRE", stored == kept and stored != "", "s3.full.C_code_kept_and_reachable_after_reopen", "stored=%s kept=%s" % [stored, kept])
	if seen_on_card != "":
		_check("BEHAVIOUR", seen_on_card == stored, "s3.full.C_card_code_equals_stored", "card=%s stored=%s" % [seen_on_card, stored])
	else:
		_check("PRE", true, "s3.full.C_ending_card_shows_no_FRG_text_at_this_step", "card has no FRG string; code is shown later")
	flow._cleanup(main2)
