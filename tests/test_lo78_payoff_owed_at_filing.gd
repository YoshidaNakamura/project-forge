extends RefCounted

## Batch 78 (finding B90, 30/11/2026). Written from the spec, before the code.
##
## Spec: from the moment a report is accepted, every checkpoint on disk says the
## REPORT FILED card is still owed, until the player has dismissed that card.
## A game closed after the filing and before the card came up (in a live tree the
## report stands stamped for 0.45 s first) comes back, with CONTINUE, to the
## REPORT FILED card and then to the END OF SHIFT card. It used to come back
## straight to END OF SHIFT: the conclusion's own card was never seen.

const Flow := preload("res://tests/test_run_ending_flow.gd")
const Order := preload("res://tests/test_shift_end_order.gd")
const FairPlay := preload("res://tests/test_story_fair_play.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

var _order = null


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "lo78: headless runner should provide a SceneTree")
		return
	var flow = Flow.new()
	_order = Order.new()
	for demo in [true, false]:
		SettingsService.demo_forced = 1 if demo else 0
		var tag := "demo" if demo else "full"
		_test_closed_between_filing_and_card(a, flow, tag)
		_test_card_seen_and_dismissed_is_not_owed_again(a, flow, tag)
	SettingsService.demo_forced = -1
	_test_nothing_owed_before_a_filing(a, flow)


func _root(tag: String) -> String:
	return "user://saves_test_lo78_%s_%d" % [tag, Time.get_ticks_usec()]


func _card(main) -> String:
	if main.dialogue == null or not main.dialogue.visible:
		return "<no card>"
	return "[%s] %s" % [String(main.dialogue.speaker_label.text), String(main.dialogue.body_label.text)]


func _title(main) -> String:
	return String(main.content.get("conclusion_copy", {}).get("title", ""))


## Shift one worked the way the game files it (the fair-play chain, the board at its
## minimum - as tests/b27_hidden_real_path.gd does); returns the hypothesis to file.
func _ready_to_file(main, _flow) -> String:
	main._dismiss_title()
	_order._drain_to_room(main)
	var chain: Array = FairPlay.chain_actions(main.content)
	chain.reverse()
	for action in chain:
		main.commit_interaction(InteractionResult.from_content(action))
		_order._drain_to_room(main)
	var canonical: String = _order._canonical(main)
	_order._fill_board(main, canonical)
	return canonical


## Dismiss cards one at a time until one contains `needle` (at most 12); "" if none did.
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


## The report is accepted; the game closes before anything else is called (the
## tab shut while the report stood stamped). CONTINUE owes the card.
func _test_closed_between_filing_and_card(a, flow, tag: String) -> void:
	var root := _root("hold_" + tag)
	var main = flow._boot(a, root)
	if main == null:
		return
	var hyp := _ready_to_file(main, flow)
	var filed: Dictionary = main.submit_report(hyp)
	a.is_true(bool(filed.get("ok", false)), "lo78 %s: precondition - the report is accepted (%s)" % [tag, str(filed.get("error", ""))])
	var title := _title(main)
	a.is_true(title != "", "lo78 %s: precondition - the shift has a conclusion title" % tag)
	a.is_true(main.chapter.is_prototype_complete(), "lo78 %s: precondition - the shift is complete once filed" % tag)
	flow._shutdown(main)  # the tab closes; files stay

	var main2 = flow._boot(a, root)
	if main2 == null:
		return
	a.is_true(String(main2._resume_label()) != "", "lo78 %s: CONTINUE is offered after the filing" % tag)
	main2._dismiss_title()  # CONTINUE
	var first := _card(main2)
	a.is_true(title != "" and first.contains(title),
		"lo78 %s: closed between filing and card, CONTINUE opens on the REPORT FILED card; got: %s" % [tag, first.substr(0, 90)])
	a.is_true(not first.contains("END OF SHIFT"),
		"lo78 %s: the END OF SHIFT card is not what CONTINUE opens on; got: %s" % [tag, first.substr(0, 90)])
	if first.contains(title):
		main2.dialogue.dismiss()
		main2._on_dialogue_dismissed()
		a.is_true(_step_to(main2, "END OF SHIFT") != "", "lo78 %s: END OF SHIFT follows the owed card" % tag)
	flow._cleanup(main2)


## The usual path: filed, card shown, card dismissed, END OF SHIFT up, game closed.
## CONTINUE goes to END OF SHIFT; the REPORT FILED card is not shown a second time.
func _test_card_seen_and_dismissed_is_not_owed_again(a, flow, tag: String) -> void:
	var root := _root("seen_" + tag)
	var main = flow._boot(a, root)
	if main == null:
		return
	var hyp := _ready_to_file(main, flow)
	main._on_report_requested(hyp)
	var title := _title(main)
	var shown := _step_to(main, title)
	a.is_true(title != "" and shown != "", "lo78 %s: precondition - the REPORT FILED card comes up after a filing" % tag)
	main.dialogue.dismiss()
	main._on_dialogue_dismissed()
	a.is_true(_step_to(main, "END OF SHIFT") != "", "lo78 %s: precondition - END OF SHIFT follows the card" % tag)
	flow._shutdown(main)

	var main2 = flow._boot(a, root)
	if main2 == null:
		return
	main2._dismiss_title()  # CONTINUE
	var first := _card(main2)
	a.is_true(first.contains("END OF SHIFT"),
		"lo78 %s: after the card was dismissed, CONTINUE opens on END OF SHIFT; got: %s" % [tag, first.substr(0, 90)])
	a.is_true(title == "" or not first.contains(title),
		"lo78 %s: a dismissed REPORT FILED card is not shown again" % tag)
	flow._cleanup(main2)


## Before any filing, no checkpoint says a card is owed.
func _test_nothing_owed_before_a_filing(a, flow) -> void:
	SettingsService.demo_forced = 0
	var root := _root("before")
	var main = flow._boot(a, root)
	if main == null:
		SettingsService.demo_forced = -1
		return
	_ready_to_file(main, flow)
	a.is_true(not main.make_snapshot().has("payoff_owed"), "lo78: nothing is owed before a report is filed")
	flow._shutdown(main)

	var main2 = flow._boot(a, root)
	if main2 != null:
		main2._dismiss_title()
		var title := _title(main2)
		a.is_true(title == "" or not _card(main2).contains(title),
			"lo78: CONTINUE into an unfiled shift shows no REPORT FILED card")
		flow._cleanup(main2)
	SettingsService.demo_forced = -1
