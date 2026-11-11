extends RefCounted

## A refusal that does not name the gap is a riddle stacked on a mystery -
## and one the player cannot see is not even that.
##
## The submit gate used to answer with the developer's sentence - "required
## clues missing". Once it named the gap, it named it in a line drawn UNDER
## the report's own plate, which covered it and took the next ENTER (R3-01):
## the bar armed, the bar reset, and nothing seemed to happen. Now the report
## asks Main's one readiness source as the player picks. A conclusion the
## record will not take gets a DIM bar that does not arm and its reasons in
## the warning box - the short slots priced the board's way, the uncollected
## evidence by its title, or the step of the shift still to take - and a
## ready one files on the second ENTER, under its own title.
##
## Walked along the player's own path: B, FILE, ENTER, then the keys.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_refusal_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	var canonical := _hypothesis(main, true)
	var wrong := _hypothesis(main, false)
	a.is_true(
		not canonical.is_empty() and not wrong.is_empty() and canonical != wrong,
		"Chapter 1 should offer a right conclusion and a wrong one"
	)
	var warning := main.report_ui.get_node("ReviewWarning") as Label
	var submit := main.report_ui.get_node("Submit") as Label
	var guard: int = int(main.report_ui.OPEN_GUARD_MS) + 20

	# --- second zero: nothing collected, nothing placed, the shift not begun --
	main._unhandled_input(_press("open_board"))
	a.equals(main.board_ui.visible, true, "B opens the board")
	main.board_ui.focus_index = main.board_ui.focus_order.find("report")
	main.board_ui._refresh()
	main.board_ui._unhandled_input(_press("ui_accept"))
	a.equals(main.report_ui.visible, true, "ENTER on FILE opens the report")
	a.equals(main.board_ui.visible, false, "and the board goes down under it")
	a.equals(main.report_ui.selected_index, -1, "The report opens with nothing chosen")
	a.equals(submit.text, main.report_ui.CHOOSE_TEXT, "and its bar asks for a pick")
	_pick(main, canonical)
	a.equals(main.report_ui._selected_id(), canonical, "DOWN reaches the canonical conclusion")
	a.equals(submit.text, main.report_ui.NOT_READY_TEXT, "whose bar reads NOT READY, in so many words")
	a.equals(main.report_ui.can_file(), false, "and would not file")
	OS.delay_msec(guard)
	var before: int = main.chapter.action_count
	for _press_count in 2:
		main.report_ui._unhandled_input(_key(KEY_ENTER))
		a.equals(main.report_ui.armed(), false, "ENTER over a conclusion that is not ready arms nothing")
	a.equals(main.report_ui.visible, true, "The report stays up")
	a.equals(main.dialogue.visible, false, "and no line is drawn under it")
	a.is_true(
		warning.visible and not warning.text.strip_edges().is_empty(),
		"The warning box is on show, with words in it"
	)
	var reasons: String = warning.text
	a.is_true(reasons.contains("ACTOR 0/1"), "It prices the short slot the way the board does (got '%s')" % reasons)
	a.is_true(reasons.contains("SEQUENCE 0/2") and reasons.contains("MOTIVE 0/1"), "every short slot on the one line")
	a.is_true(reasons.contains("Cradle 2-4, empty at 23:14"), "and names the uncollected evidence by its title")
	a.is_true(reasons.contains("+1 more"), "counting the rest")
	a.is_true(reasons.contains("SEAL C-17"), "and the shift's first step (got '%s')" % reasons)
	a.equals(reasons.contains("required clues missing"), false, "The developer's sentence stays out of the player's face")
	a.is_true(reasons.split("\n").size() <= 3, "Three lines at most, for the box that holds them")
	a.equals(main.chapter.action_count, before, "Nothing was spent")
	a.equals(main.chapter.flags.has("report_submitted"), false, "and nothing was filed")

	# The backstop: asked straight, the gate's refusal lands in the same box.
	main._on_report_requested(canonical)
	a.equals(main.dialogue.visible, false, "A refused filing draws no line under the report")
	a.equals(main.report_ui.visible, true, "which stays up")
	a.is_true(
		warning.text.contains("ACTOR 0/1") and warning.text.contains("Cradle 2-4, empty at 23:14"),
		"with the same reasons in its box"
	)
	a.equals(main.chapter.action_count, before, "and spends nothing")
	main.report_ui._unhandled_input(_press("ui_cancel"))
	a.equals(main.report_ui.visible, false, "ESC closes the report")

	# --- a chain gap: the board meets the wrong conclusion, the shift does not --
	for id in ["log_seal", "reconcile_manifest", "question_mara", "inspect_camera"]:
		_commit(main, id)
	_drain(main)
	a.is_true(main.board.place_node("actor", "manifest_override"), "The countersign pins to ACTOR")
	a.is_true(main.board.place_node("sequence", "seal_marks"), "the seal to SEQUENCE")
	a.is_true(main.board.place_node("sequence", "time_2314"), "the 23:14 still beside it")
	a.is_true(main.board.place_node("motive", "manifest_override"), "and the countersign to MOTIVE")
	a.equals(
		main.report.can_submit(wrong, main.board, main.evidence).get("ok", false),
		true,
		"The board and the evidence meet the wrong conclusion's slots and clues"
	)
	a.equals(
		String(main._next_step(main._find_interaction("submit_report")).get("id", "")),
		"recover_audit",
		"The step still to take is the audit cache"
	)
	main._open_report()
	a.equals(main.report_ui.visible, true, "The report opens")
	# Four clues in, none reviewed: the box says so before a pick - as a fact,
	# not with the offer of a filing that ENTER will not take yet.
	a.is_true(warning.text.begins_with("NOT YET READ:"), "Before a pick, the box names what is unread (got '%s')" % warning.text)
	a.equals(warning.text.contains("You can still submit"), false, "without promising a filing while the bar asks for a pick")
	_pick(main, wrong)
	a.equals(submit.text, main.report_ui.NOT_READY_TEXT, "A conclusion behind a chain gap is not ready")
	a.is_true(warning.text.contains("AUDIT TERMINAL"), "and the warning names the fitting to use next (got '%s')" % warning.text)
	a.equals(warning.text.contains("ACTOR"), false, "with no slot short to name")
	a.equals(warning.text.contains("Not yet collected"), false, "and nothing uncollected")
	main.report_ui._unhandled_input(_press("ui_cancel"))

	# --- shift one filed, through the report, under its own title ------------
	_commit(main, "recover_audit")
	_drain(main)
	a.is_true(main.board.place_node("actor", "command_access"), "The audit cache pins to ACTOR")
	a.is_true(main.board.place_node("motive", "command_access"), "and to MOTIVE")
	main._open_report()
	a.equals(main.report_ui.selected_index, -1, "Opened again, nothing is chosen again")
	_pick(main, canonical)
	a.equals(main.report_ui.can_file(), true, "A ready conclusion would file")
	a.equals(submit.text, main.report_ui.SUBMIT_TEXT, "and offers the filing bar")
	a.is_true(warning.text.ends_with("You can still submit."), "and now the unread note offers the filing too (got '%s')" % warning.text)
	OS.delay_msec(guard)
	main.report_ui._unhandled_input(_key(KEY_ENTER))
	a.equals(main.report_ui.armed(), true, "The first ENTER arms the filing")
	a.equals(submit.text, main.report_ui.ARMED_TEXT, "and says so")
	# The second ENTER waits ARM_SETTLE_MS after the first (fault sweep
	# 11/11: a mash filed); a real wait, as the opening guard's above.
	OS.delay_msec(int(main.report_ui.ARM_SETTLE_MS) + 20)
	main.report_ui._unhandled_input(_key(KEY_ENTER))
	a.equals(main.chapter.flags.has("report_submitted"), true, "The second, after the wait, files it")
	a.equals(main.report_ui.visible, false, "The report goes down")
	a.equals(main.dialogue.visible, true, "and the payoff card comes up")
	a.equals(main.dialogue.speaker_label.text, "REPORT FILED — SHIFT ONE", "under its own title, not a prototype's")
	a.equals(main.pillars.size(), 1, "One conclusion is on the record")
	if main.pillars.size() == 1:
		a.equals(bool(main.pillars[0].get("is_canonical", false)), true, "the canonical one")

	_cleanup(main)


## The canonical conclusion's id, or the first that is not.
func _hypothesis(main, canonical: bool) -> String:
	for entry in main.content.get("reports", []):
		var report: Dictionary = entry
		if bool(report.get("is_canonical", false)) == canonical:
			return String(report.get("id", ""))
	return ""


## DOWN until the report's pick is `id` - the player's way to a conclusion.
func _pick(main, id: String) -> void:
	for _step in main.report_ui.hypotheses.size() + 1:
		if main.report_ui._selected_id() == id:
			return
		main.report_ui._unhandled_input(_press("ui_down"))


func _commit(main, interaction_id: String) -> void:
	var action: Dictionary = main._find_interaction(interaction_id)
	if not action.is_empty():
		main.commit_interaction(InteractionResult.from_content(action))


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


## A key as the keyboard sends it, which the open guard counts.
func _key(code: int) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	return key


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
