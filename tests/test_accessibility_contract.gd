extends RefCounted

## Every sound has its caption, and every cue its moment (studio review
## round 3, R3-08): one stamp at a commit, thresholds included, the klaxon
## behind it; the clue's cue and caption when its card slides in, not at
## the commit; and a caption raised while a line is up stays in view, above
## the box.

const MainScript := preload("res://scripts/app/main.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")


func run(a) -> void:
	for action in ["move_up", "move_down", "move_left", "move_right", "interact", "open_board"]:
		a.is_true(InputMap.has_action(action), "input action exists: %s" % action)

	var captions: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://content/copy/accessibility_captions.json")
	)
	a.is_true(captions is Dictionary, "accessibility captions file should parse")
	if not captions is Dictionary:
		return

	a.equals(captions.keys().size(), 6, "every gameplay audio class has a caption")
	for key in [
		"time_advance",
		"clue_acquired",
		"board_ready",
		"warning",
		"alarm_state",
		"lockdown_state",
	]:
		a.is_true(captions.has(key), "caption exists: %s" % key)

	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	var chapter: Dictionary = loaded.value
	for clue in chapter.clues:
		a.is_true(String(clue.body).length() > 20, "clue has text, not color-only: %s" % clue.id)

	_test_cue_caption_policy(a)
	_test_boot_requests_no_room_caption(a)
	_test_commit_cues(a)
	_test_commit_ring(a)


## Main, booted into shift one with its real HUD and its cue players, past
## the title and the briefing.
func _boot_main(tree: SceneTree, save_root: String):
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return main


func _free_main(tree: SceneTree, main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


## Commit the shift's open actions, in content order, until one fires a
## threshold: its id ("" when the shift runs out first), with the cues that
## commit started left in `started` and the clues it granted in `granted`.
func _commit_until_threshold(main, started: Array, granted: Array) -> String:
	for _step in 8:
		var next := _open_action(main)
		if next.is_empty():
			return ""
		started.clear()
		var fired: Dictionary = main.commit_interaction(InteractionResult.from_content(next))
		var threshold := String(fired.get("threshold_id", ""))
		if not threshold.is_empty():
			granted.assign(fired.get("grant_clues", []))
			return threshold
	return ""


## The first open, unapplied action of the shift that is not the report.
func _open_action(main) -> Dictionary:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		var id := String(action.get("id", ""))
		if id == "submit_report" or id in main.chapter.applied_interactions:
			continue
		if main.interaction.conditions_met(action, main.chapter.flags):
			return action
	return {}


## The room's answer at a commit (R3-08): the pulse - the ring off the
## fitting, the camera's kick, the light's flash - heard through
## Main.pulse_started (the harness has no tree to put a ring in), at a
## commit made the way every commit is made: from the plate, which clears
## the bracket while it stands (a modal has the controls). The pulse must
## not stand down with the bracket: for a while it did, and the stamp and
## the pip were all that was left of the moment.
func _test_commit_ring(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var main = _boot_main(tree, "user://saves_test_commit_ring_%d" % Time.get_ticks_usec())
	var pulses: Array = []
	main.pulse_started.connect(func(at: Vector2) -> void: pulses.append(at))
	# At the seal, the bracket on it; E asks the commit question.
	main._focused_target = "seal_c17"
	main._refresh_target_prompt()
	a.is_true(main._target_marker != null and main._target_marker.visible, "The bracket stands on the seal")
	var stood: Vector2 = main._target_marker.position.round()
	main._on_interaction_requested("seal_c17")
	a.is_true(main.dialogue.visible and bool(main.dialogue.awaiting_confirmation),
		"E at the seal asks the commit question")
	a.is_true(not main._target_marker.visible, "...and the bracket stands down under the plate")
	a.equals(pulses, [], "No pulse before the commit")
	# The words out, ENTER commits - the plate's own path: dismissed, confirmed.
	if main.dialogue.is_revealing():
		main.dialogue._finish_reveal()
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	main.dialogue._unhandled_input(accept)
	a.is_true(main.chapter.flags.has("seal_logged"), "ENTER on the plate commits the seal")
	a.equals(pulses, [stood], "...and the pulse goes off the seal, bracket or no bracket, where the bracket stood")
	_free_main(tree, main)


## The cues at a commit, heard through Main.cue_started (the harness has no
## tree to play in): the stamp alone at a plain commit, the clue's cue when
## its card slides in; at a threshold commit the stamp and then the klaxon,
## the clue's cue silent there and at its card.
func _test_commit_cues(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var main = _boot_main(tree, "user://saves_test_commit_cues_%d" % Time.get_ticks_usec())
	a.is_true(main.hud != null and main.hud.has_signal("evidence_shown"), "The HUD announces its evidence card")
	var started: Array = []
	main.cue_started.connect(func(player_name: String) -> void: started.append(player_name))

	# A plain commit that grants a clue.
	var seal: Dictionary = main._find_interaction("log_seal")
	var event: Dictionary = main.commit_interaction(InteractionResult.from_content(seal))
	a.equals(String(event.get("threshold_id", "")), "", "log_seal fires no threshold")
	a.equals(event.get("grant_clues", []).size(), 1, "...and grants a clue")
	a.equals(started, ["TimeAdvanceCue"], "A commit starts the stamp (TimeAdvanceCue, commit.wav) and nothing else")
	a.is_true(String(main.hud.caption_label.text).contains("Shift marker"), "...captioned as the shift marker")
	started.clear()
	main.hud.evidence_shown.emit()
	a.equals(started, ["ClueCue"], "ClueCue starts when the evidence card slides in")
	a.equals(String(main.hud.caption_label.text), "Evidence added", "...with the evidence caption")

	# On to the first threshold - chapter 1's third commit, question_mara,
	# which grants nothing: the stamp, then the klaxon.
	var granted: Array = []
	var threshold := _commit_until_threshold(main, started, granted)
	a.equals(threshold, "alarm_state", "The shift reaches its first threshold")
	a.equals(granted, [], "...on a commit that grants no clue")
	a.equals(started, ["TimeAdvanceCue", "WarningCue"],
		"A threshold commit: the stamp, then the klaxon")

	# And the second - the side scene taken once the chain is done (P6),
	# pull_berth_receipt, which grants ilyan_receipt as it fires
	# lockdown_state: the clue's cue is silent at the commit and at its card,
	# whose moment the klaxon owns.
	threshold = _commit_until_threshold(main, started, granted)
	a.equals(threshold, "lockdown_state", "The shift reaches its second threshold")
	a.equals(granted, ["ilyan_receipt"], "...on a commit that grants a clue")
	a.equals(started, ["TimeAdvanceCue", "WarningCue"],
		"A threshold commit with a clue: the stamp, then the klaxon - ClueCue silent")
	started.clear()
	main.hud.evidence_shown.emit()
	a.equals(started, [], "...and the card it granted arrives without the clue's cue")

	_test_caption_over_a_line(a, main.hud)
	_test_evidence_shown_once(a, main.hud)
	_free_main(tree, main)


## A caption raised while a dialogue is open is visible: its plate stands
## above the box's name tab, right-aligned to the box, and goes back to the
## bottom when the box closes.
func _test_caption_over_a_line(a, hud) -> void:
	var box_top := 246.0
	hud.set_text_scale(1.0)
	hud.set_lower_band_hidden(true, box_top)
	hud.show_caption("[Amber klaxon: seal review escalated]")
	a.is_true(hud.caption_label.visible, "A caption raised while a line is up is visible")
	var rect: Rect2 = hud.caption_rect()
	var tab_top := box_top - 12.0 - 3.0
	a.is_true(rect.end.y + 2.0 <= tab_top, "...its plate above the name tab (%d under %d)" % [int(rect.end.y + 2.0), int(tab_top)])
	a.is_true(rect.position.y > 100.0, "...and not flung off the top")
	var font: Font = hud.caption_label.get_theme_font("font")
	var width: float = font.get_string_size(hud.caption_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var text_right: float = rect.position.x + ceilf((rect.size.x + width) / 2.0)
	a.equals(text_right + hud.CAPTION_PAD, hud.CAPTION_RIGHT, "...right-aligned to the box")
	hud.set_lower_band_hidden(false)
	a.equals(hud.caption_rect().position.y, hud.CAPTION_Y, "The line closes and the caption goes back to the bottom")
	a.is_true(hud.caption_label.visible, "...still visible")


## The HUD announces its card once, as it starts to slide in, and not while
## a modal has it waiting.
func _test_evidence_shown_once(a, hud) -> void:
	# An Array, not an int: a lambda copies a local int and counts to itself.
	var seen: Array = []
	var on_shown := func() -> void: seen.append(true)
	hud.evidence_shown.connect(on_shown)
	var card := Control.new()
	hud.add_child(card)
	hud._evidence_card = card
	hud._evidence_age = 0.0
	hud._evidence_announced = false
	hud.transients_hidden = true
	hud._process(0.016)
	a.equals(seen.size(), 0, "A card held behind a modal is not yet shown")
	hud.transients_hidden = false
	hud._process(0.016)
	a.equals(seen.size(), 1, "The card starting to slide in is announced")
	hud._process(0.016)
	a.equals(seen.size(), 1, "...once")
	hud.evidence_shown.disconnect(on_shown)
	hud._evidence_card = null
	card.free()


func _test_cue_caption_policy(a) -> void:
	var main := MainScript.new()
	a.equals(
		main.cue_caption_key_for_committed({"threshold_id": ""}),
		"time_advance",
		"non-threshold commit should caption time_advance"
	)
	a.equals(
		main.cue_caption_key_for_committed({"action_count": 1}),
		"time_advance",
		"missing threshold_id should caption time_advance"
	)
	a.equals(
		main.cue_caption_key_for_committed({"threshold_id": "alarm_state"}),
		"",
		"threshold commit should suppress time_advance caption"
	)
	a.equals(
		main.cue_caption_key_for_clue_acquired(false),
		"clue_acquired",
		"non-threshold clue should caption clue_acquired"
	)
	a.equals(
		main.cue_caption_key_for_clue_acquired(true),
		"",
		"threshold clue should suppress clue_acquired caption"
	)
	main.free()


## The room ambience is gone (18/10/2026), so boot captions no room sound:
## whatever it shows is a cue or an alarm from the caption table.
func _test_boot_requests_no_room_caption(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "SceneTree required for boot caption smoke")
	if tree == null:
		return

	var save_root := "user://saves_test_boot_caption_%d" % Time.get_ticks_usec()
	var packed: PackedScene = load("res://scenes/main.tscn")
	a.is_true(packed != null, "main.tscn should load")
	if packed == null:
		return

	var main = packed.instantiate()
	a.is_true(main != null, "Main should instantiate")
	if main == null:
		return

	var stub_hud := _CaptionStubHud.new()
	main.hud = stub_hud
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()

	for text in stub_hud.captions:
		if text.is_empty():
			continue
		a.is_true(
			main.captions.values().has(text),
			"boot captions only a cue or an alarm, never a room sound: %s" % text
		)

	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


class _CaptionStubHud:
	extends RefCounted
	var captions: Array[String] = []

	func show_caption(text: String) -> void:
		captions.append(text)
