extends RefCounted

## Filing a report, in a live tree, stamps the chosen card FILED and holds
## the report 0.45 s before it goes (R3-08). The payoff card used to be
## presented under the stamp, held unseen - and the panels take unhandled
## input in reverse tree order, so the dialogue, after the report in
## main.tscn, saw a fast ENTER first. One press showed the held line whole
## under the report, a second inside the same window dismissed it before
## the report had gone, and a triple tap filed and lost the conclusion
## unseen (R3-08's verifier). Now the card waits for report_panel's
## filed_closed and comes up only once the report has hidden: with nothing
## over it, whole, unread.
##
## Headless the report goes at once and the card follows inside the same
## call, as it always did. The hold is stood in for here by a report that
## answers close_filed the live way - it stays up - and goes when the test
## says, as the real panel's timer would.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


## A report that answers close_filed the live way: it stands, stamped, and
## goes when told. No key is taken while it stands, as the real panel's.
class HeldReport:
	extends Control
	signal filed_closed
	var closing := false
	var presses_taken := 0

	func close_filed() -> float:
		closing = true
		return 0.45

	func go() -> void:
		closing = false
		hide()
		filed_closed.emit()

	func _unhandled_input(_event: InputEvent) -> void:
		if visible and closing:
			presses_taken += 1


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_filed_hold_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	var canonical := _hypothesis(main, true)
	a.is_true(not canonical.is_empty(), "Chapter 1 should offer a canonical conclusion")

	# Shift one, built to filing: every clue, the audit cache, the board pinned.
	for id in ["log_seal", "reconcile_manifest", "question_mara", "inspect_camera", "recover_audit"]:
		_commit(main, id)
		_drain(main)
	a.is_true(main.board.place_node("actor", "command_access"), "The audit cache pins to ACTOR")
	a.is_true(main.board.place_node("sequence", "seal_marks"), "the seal to SEQUENCE")
	a.is_true(main.board.place_node("sequence", "time_2314"), "the 23:14 still beside it")
	a.is_true(main.board.place_node("motive", "command_access"), "and the countersign to MOTIVE")
	a.equals(
		main.report.can_submit(canonical, main.board, main.evidence).get("ok", false),
		true,
		"The case meets the canonical conclusion"
	)

	# --- the real panel, headless: it goes at once and says so, in the call --
	var real = main.report_ui
	a.is_true(real != null and real.has_signal("filed_closed"), "The report panel has a filed_closed signal")
	var seen: Array = []
	real.filed_closed.connect(func() -> void: seen.append(real.visible))
	real.show()
	var hold: float = real.close_filed()
	a.equals(hold, 0.0, "Headless, close_filed holds the report for nothing")
	a.equals(real.visible, false, "and the panel has gone")
	a.equals(seen, [false], "filed_closed fires once, after the hide")
	# While the stamp stands (the live hold), the bar says what happened and
	# the warning box is empty - readiness asked afresh would answer for a
	# shift just filed: NOT READY TO FILE, "The shift is not done."
	real._filed = true
	real._refresh()
	a.equals(real.filed(), true, "The stamp stands while _filed")
	a.equals((real.get_node("Submit") as Label).text, real.FILED_TEXT, "Under the stamp the bar reads FILED")
	a.equals((real.get_node("ReviewWarning") as Label).text, "", "and the warning box is empty")
	# The header's "UP/DOWN choose · ESC back" stood over the stamp, though the
	# panel takes no key while it stands (R4): it names no keys then.
	var canvas = real.get_node_or_null("ReportCanvas")
	a.is_true(canvas != null and canvas.has_method("header_keys"), "The report's canvas says which keys its header names")
	if canvas != null and canvas.has_method("header_keys"):
		if canvas.panel == null:
			canvas.panel = real  # its _ready, which finds the panel, does not run here
		a.equals(canvas.header_keys(), "", "Under the stamp the header names no keys")
	real._filed = false
	real._refresh()
	a.equals((real.get_node("Submit") as Label).text != real.FILED_TEXT, true, "and once it has gone the bar is itself again")
	if canvas != null and canvas.has_method("header_keys"):
		a.equals(canvas.header_keys(), canvas.CHOOSE, "and the header's keys are back")
		a.is_true(String(canvas.CHOOSE).contains("ESC"), "(they are the choose and back keys)")

	# --- the live hold, stood in for: the card waits for the report to go ----
	var held := HeldReport.new()
	held.name = "HeldReport"
	main.add_child(held)
	main.report_ui = held
	held.filed_closed.connect(main._on_report_filed_closed)
	held.show()
	main._on_report_requested(canonical)
	a.equals(main.chapter.flags.has("report_submitted"), true, "The filing is taken")
	a.equals(held.closing, true, "and the report is asked to go (close_filed)")
	a.equals(held.visible, true, "It stands, stamped, for its hold")
	a.equals(main.dialogue.visible, false, "and no payoff card is presented under it")
	a.equals(main.pillars.size(), 1, "The conclusion is on the record already")

	# Two fast ENTERs inside the hold, in the tree's order: the dialogue first,
	# then the report. The dialogue is not up, so neither reaches a card.
	for _press_count in 2:
		main.dialogue._unhandled_input(_press("ui_accept"))
		held._unhandled_input(_press("ui_accept"))
	a.equals(main.dialogue.visible, false, "Two ENTERs inside the hold reach no card")
	a.equals(held.visible, true, "and the report still stands")
	a.equals(held.presses_taken, 2, "which took both presses and did nothing with them")

	held.go()
	a.equals(held.visible, false, "The hold ends: the report goes")
	a.equals(main.dialogue.visible, true, "and the payoff card comes up")
	var title := String(main.dialogue.speaker_label.text)
	a.is_true(title.begins_with("REPORT FILED"), "under its own title (got '%s')" % title)
	a.equals(main.dialogue.is_revealing(), true, "unread: its words are still to type")
	a.equals(int(main.dialogue.body_label.visible_characters), 0, "not one character of it out yet")
	a.equals(main._filed_card.is_empty(), true, "Nothing waits behind it")
	if main.player != null and "controls_enabled" in main.player:
		a.equals(main.player.controls_enabled, false, "and the player waits on the card")

	# The next press reads the card, as any line: whole, and still up.
	main.dialogue._unhandled_input(_press("ui_accept"))
	a.equals(main.dialogue.visible, true, "A press on the card shows it whole and keeps it")
	a.equals(main.dialogue.is_revealing(), false, "its words all out")
	a.equals(int(main.dialogue.body_label.visible_characters), -1, "every character shown")

	main.report_ui = real
	_cleanup(main)


## The canonical conclusion's id, or the first that is not.
func _hypothesis(main, canonical: bool) -> String:
	for entry in main.content.get("reports", []):
		var report: Dictionary = entry
		if bool(report.get("is_canonical", false)) == canonical:
			return String(report.get("id", ""))
	return ""


func _commit(main, interaction_id: String) -> void:
	var action: Dictionary = main._find_interaction(interaction_id)
	if not action.is_empty():
		main.commit_interaction(InteractionResult.from_content(action))


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _drain(main) -> void:
	for _step in 10:
		if main.dialogue == null or not main.dialogue.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
