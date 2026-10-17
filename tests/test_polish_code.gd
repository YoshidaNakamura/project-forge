extends RefCounted

## The code items of the free-model reviews' triage (polish sprint, group 1;
## docs/reviews/external/2026-10-17-free-models.md).
##
## DeepSeek 1: two thresholds inside one bed cross-fade left the older fade
##   to restart the bed on the stream it captured. A new fade kills the old.
## DeepSeek 2: ReportService.restore said nothing; a save naming a
##   conclusion this build does not define now falls back to the shift's
##   start, as an unknown clue does (R4-21).
## DeepSeek 3: a filing the shift refused left the report marked submitted,
##   and every later attempt was refused as "already submitted".
## DeepSeek 5: F3 was dead with the pause menu up.
## big-pickle 1: a restored transcript was not cut to TRANSCRIPT_LIMIT.
## big-pickle 2-3 (the room punch, the room fade) were checked and need no
##   change: each tween is made by the node it animates (the camera, the
##   room container, the shade) and dies with it.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const ContentLoader := preload("res://scripts/content/content_loader.gd")
const FrameMeterScript := preload("res://scripts/ui/frame_meter.gd")

const SILENT_PLAYERS := [
	"CargoAmbience", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_tension_fade_is_replaced(a)
	_test_report_restore_says_whether_it_took(a)
	_test_unknown_conclusion_falls_back(a)
	_test_refused_filing_withdraws(a)
	_test_frame_meter_answers_while_paused(a)
	_test_transcript_cut_on_restore(a)


func _test_tension_fade_is_replaced(a) -> void:
	var main = _boot(a, "user://saves_test_polish_bed_%d" % Time.get_ticks_usec(), true)
	if main == null:
		return
	a.is_true(main.tension_bed != null, "The tension bed is there to fade")
	main.chapter.triggered_thresholds.append("alarm_state")
	main.play_threshold_audio("alarm_state")
	var first: Tween = main._tension_tween
	a.is_true(first != null and first.is_valid(), "A threshold starts a cross-fade")
	main.chapter.triggered_thresholds.append("lockdown_state")
	main.play_threshold_audio("lockdown_state")
	var second: Tween = main._tension_tween
	a.is_true(first != null and not first.is_valid(),
		"A second threshold inside the fade kills the first fade")
	a.is_true(second != null and second.is_valid() and second != first, "and owns the bed itself")
	main._sync_tension_bed()
	a.is_true(not second.is_valid(), "A sync stops a fade still running")
	a.equals(main.tension_bed.volume_db, 0.0, "and leaves the bed at full volume")
	_cleanup(main)


func _test_report_restore_says_whether_it_took(a) -> void:
	var chapter: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")["value"]
	var service := ReportService.new()
	service.configure(chapter["reports"])
	a.equals(service.restore({"submitted_hypothesis": "command_coverup"}), true,
		"A filed conclusion this build defines restores and says so")
	a.equals(service.restore({"submitted_hypothesis": ""}), true, "Nothing filed restores too")
	a.equals(service.restore({}), true, "and so does an empty record")
	service.restore({"submitted_hypothesis": "command_coverup"})
	a.equals(service.restore({"submitted_hypothesis": "no_such_report"}), false,
		"A conclusion this build does not define is refused, and says so")
	a.equals(service.restore({"submitted_hypothesis": 7}), false, "So is a record of the wrong type")
	a.equals(service.snapshot()["submitted_hypothesis"], "command_coverup", "and neither changes anything")


func _test_unknown_conclusion_falls_back(a) -> void:
	var save_root := "user://saves_test_polish_report_%d" % Time.get_ticks_usec()
	var first = _boot(a, save_root)
	if first == null:
		return
	first._dismiss_title()
	_drain(first)
	first.commit_interaction(InteractionResult.from_content(first._find_interaction("log_seal")))
	_drain(first)
	var path: String = first.saves._path_current()
	_shutdown(first)

	# A later build renamed a conclusion: the save names one this build lacks.
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	saved["report"] = {"submitted_hypothesis": "renamed_conclusion"}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()

	var second = _boot(a, save_root)
	if second == null:
		return
	a.equals(second.chapter.action_count, 0, "A save naming an unknown conclusion starts the shift over")
	a.equals(second.chapter.flags.is_empty(), true, "with no flag left from the refused save")
	a.equals(second.report.snapshot()["submitted_hypothesis"], "", "and nothing filed")
	var label := second.recovery_notice.get_node_or_null("Label") as Label if second.recovery_notice != null else null
	a.is_true(label != null and second.recovery_notice.visible and label.text.contains("could not be read"),
		"The player is told, in the words a save that could not be read gets")
	_cleanup(second)


func _test_refused_filing_withdraws(a) -> void:
	var main = _boot(a, "user://saves_test_polish_refuse_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.board.place_node("actor", "mara")
	main.board.place_node("actor", "manifest_override")
	main.board.place_node("sequence", "seal_marks")
	main.board.place_node("sequence", "time_2314")
	main.board.place_node("motive", "manifest_override")
	main.evidence.apply_committed_event({
		"action_count": 4,
		"grant_clues": ["seal_marks", "manifest_override", "camera_2314"],
	})
	main.chapter.flags["audit_recovered"] = true
	a.equals(main.report.can_submit("mara_sabotage", main.board, main.evidence).get("ok"), true,
		"The board is set for a filing")
	# The shift refuses the commit: it holds the filing as already applied.
	main.chapter.applied_interactions.append("submit_report")
	var refused: Dictionary = main.submit_report("mara_sabotage")
	a.equals(refused.get("ok"), false, "A filing the shift refuses is not filed")
	a.equals(main.report.snapshot()["submitted_hypothesis"], "", "and the report is not left marked submitted")
	a.equals(main.pillars.size(), 0, "and no pillar is recorded")
	main.chapter.applied_interactions.erase("submit_report")
	var filed: Dictionary = main.submit_report("mara_sabotage")
	a.equals(filed.get("ok"), true, "Once the shift takes it, the same filing goes through")
	a.equals(main.report.snapshot()["submitted_hypothesis"], "mara_sabotage", "and is marked submitted")
	_cleanup(main)


func _test_frame_meter_answers_while_paused(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var meter = FrameMeterScript.new()
	tree.root.add_child(meter)
	a.equals(meter.process_mode, Node.PROCESS_MODE_ALWAYS, "The frame meter, and its F3, run while the tree is paused")
	tree.root.remove_child(meter)
	meter.free()


func _test_transcript_cut_on_restore(a) -> void:
	var main = _boot(a, "user://saves_test_polish_log_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var snapshot: Dictionary = main.make_snapshot()
	var long_log: Array = []
	for index in main.TRANSCRIPT_LIMIT + 50:
		long_log.append({"speaker": "LOG", "body": "line %d" % index})
	snapshot["transcript"] = long_log
	a.equals(main._restore_snapshot(snapshot), true, "A save with a long log restores")
	a.equals(main._transcript.size(), main.TRANSCRIPT_LIMIT, "and keeps no more than TRANSCRIPT_LIMIT lines")
	a.equals(String(main._transcript[main._transcript.size() - 1].get("body", "")),
		"line %d" % (main.TRANSCRIPT_LIMIT + 49), "the newest of them")
	a.equals(String(main._transcript[0].get("body", "")), "line 50", "with the oldest cut")
	_cleanup(main)


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _boot(a, save_root: String, keep_bed := false):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	var silenced: Array = SILENT_PLAYERS.duplicate()
	if not keep_bed:
		silenced.append("TensionBed")
	for player_name in silenced:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _shutdown(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	_shutdown(main)
