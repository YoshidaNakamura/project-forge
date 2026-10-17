extends RefCounted

## At the fitting, the room points to the next step (studio review round 3,
## R3-05).
##
## The warm pool used to sit on the first open duty's fitting even when that
## fitting was locked - in shift one, on the CCTV monitor whose prompt said
## NOT YET while Mara, the actual next step, stood unlit. The blocked prompt
## named nothing. Three ticked boxes looked like a finished HUD, and nothing
## said a shift ends at the board. And E at a target that takes nothing
## started the reach and was answered with silence.
##
## Walked over every registered chapter: the pool and the prompt name an open
## step, the exact words in each shift, the fourth duty line once filing
## opens, and a refused press that spends nothing, drops the hands and marks
## the bracket. The bracket's own motion - the acquire and the knock, and
## their absence on the steady camera - is checked on its own.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const TargetMarker := preload("res://scripts/presentation/target_marker.gd")
const InterestGlint := preload("res://scripts/presentation/interest_glint.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]

## How many shifts also pressed at an open fitting after the refusal, so the
## contrast - a taken press keeps its reach - was really drawn.
var _taken_pressed := 0

## The exact blocked prompt each shift must give, and where: [after how many
## duties are ticked, the target, the line].
const BLOCKED_LINES := {
	"cargo_seal_breach": [2, "surveillance_station", "NOT YET — TALK TO MARA VALE FIRST"],
	"hydroponics_second_growth": [2, "index_terminal", "NOT YET — TALK TO DR. SOFI RASK FIRST"],
	"genetics_common_stock": [0, "cell_seven", "NOT YET — INSPECT TRANSFER TERMINAL FIRST"],
}


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_marker_motion(a)
	var main = _boot(a, "user://saves_test_wayfinding_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var checked := 0
	while true:
		_drain(main)
		var id := String(main.content.get("id", ""))
		_check_shift(a, main, id)
		checked += 1
		if not main.advance_to_next_chapter():
			break
	a.equals(checked, main.chapter_paths.size(), "Every registered chapter was walked")
	a.is_true(checked >= BLOCKED_LINES.size(), "...including every shift with an exact prompt to give")
	a.is_true(_taken_pressed > 0, "Some shift pressed at an open fitting too, for the contrast")
	_cleanup(main)


func _check_shift(a, main, id: String) -> void:
	var duties: Array = main.content.get("duties", [])
	a.is_true(duties.size() >= 3, "%s: the shift has three duties" % id)
	var lights = main.room.get_child(0).get_node_or_null("AutoLights")
	a.is_true(lights != null and "_objectives" in lights, "%s: the room has its lights" % id)

	# Second zero: the duty lines alone, no way to file yet; every blocked
	# prompt already names an open step.
	a.equals(main.filing_ready(), false, "%s: nothing to file at second zero" % id)
	a.equals(_duty_lines(main).size(), duties.size(), "%s: the HUD lists the duties alone" % id)
	a.is_true(not main.hud.duty_label.text.contains("File the report"),
		"%s: and does not offer the report before the shift is worked" % id)
	_check_blocked_prompts(a, main, id, "at second zero")
	_check_exact_line(a, main, id, 0)

	# Two duties ticked: the pool goes to the step the player takes next,
	# and that step is open; the locked duty's fitting steps back to dim.
	for index in 2:
		_tick_duty(a, main, id, duties[index])
	main._refresh_duty_panel()
	var objectives: Dictionary = lights._objectives if lights != null else {}
	var current := ""
	for target in objectives:
		if String(objectives[target]) == "current":
			current = String(target)
	a.is_true(not current.is_empty(), "%s: with two duties done a fitting carries the warm pool" % id)
	a.equals(main._target_state(current), "commit",
		"%s: and it is one the player can commit at now (%s)" % [id, current])
	a.equals(_anchor_of(main, current) == Vector2.INF, false, "%s: the pool stands on a fitting in the room" % id)
	var third := _completer_target(main, String((duties[2] as Dictionary).get("id", "")))
	if third != current:
		a.equals(String(objectives.get(third, "")), "open",
			"%s: the third duty's fitting, locked, waits in the dim pool (%s)" % [id, third])
		a.equals(main._target_state(third), "blocked", "%s: (it is the locked one)" % id)
	_check_blocked_prompts(a, main, id, "with two duties done")
	_check_exact_line(a, main, id, 2)
	_check_report_only(a, main, id)

	# E at a locked fitting (the third duty's where it is the locked one):
	# refused in the open, nothing spent.
	var locked := third if main._target_state(third) == "blocked" else ""
	for target in _targets(main):
		if locked.is_empty() and main._target_state(target) == "blocked":
			locked = target
	_check_refusal(a, main, id, locked)

	# A side scene waits for the chain's last step with its sibling (P6), so
	# neither can be spent - or closed by the other - while filing is still
	# steps away: shift two's two wait at hand, saying so.
	if id == "hydroponics_second_growth":
		_commit(main, "question_rask")
		a.equals(main.filing_ready(), false, "%s: filing is still steps away" % id)
		a.equals(main._target_state("rask"), "blocked", "%s: Rask's cull waits for the chain's last step" % id)
		a.equals(main._target_state("dosing_manifold"), "blocked", "%s: and so does the return line" % id)
		a.is_true(_hint_at(main, "rask").begins_with("NOT YET"), "%s: the waiting prompt says not yet (got '%s')" % [id, _hint_at(main, "rask")])

	# The shift worked: filing opens, the HUD says so, and every closed
	# fitting points at the board.
	_work_the_shift(main)
	_drain(main)
	a.equals(main.filing_ready(), true, "%s: the shift worked, filing is open" % id)
	var lines := _duty_lines(main)
	a.equals(lines.size(), duties.size() + 1, "%s: the HUD gains a fourth line" % id)
	a.is_true(lines[lines.size() - 1].contains("File the report"), "%s: 'File the report' (got '%s')" % [id, lines[lines.size() - 1]])
	a.equals(lines[lines.size() - 1], main.hud.FILE_LINE, "%s: with the board key in its bracket" % id)
	a.is_true(main.hud.evidence_card_top() > main.hud.CARD_TOP, "%s: and the evidence card rests under the longer plate" % id)
	var closed := 0
	for target in _targets(main):
		match main._target_state(target):
			"closed":
				closed += 1
				a.equals(_hint_at(main, target), main.CLOSED_LINE + main.CLOSED_FILE,
					"%s: a closed fitting points at the report (%s)" % [id, target])
				a.equals(main._target_marker.mode, TargetMarker.Mode.SPENT, "%s: in the quiet bracket" % id)
			"blocked":
				a.is_true(false, "%s: nothing stays blocked once the shift is worked (%s)" % [id, target])
	a.is_true(closed > 0, "%s: some side channel was passed over" % id)
	# With every duty ticked the pool points at the report, which has no
	# fitting in the room: no pool is left on a finished one.
	main._refresh_duty_panel()
	for target in lights._objectives:
		a.is_true(String(lights._objectives[target]) != "current",
			"%s: no warm pool on a finished fitting (%s)" % [id, target])
	main.player.focus_changed.emit("")


## Every blocked prompt names a step the player can take now: "NOT YET — "
## a verb, the room's name for an open fitting, " FIRST".
func _check_blocked_prompts(a, main, id: String, when: String) -> void:
	var names := {}
	for target in _targets(main):
		var name: String = main._anchor_name(target)
		if not name.is_empty() and main._target_state(target) in ["commit", "free"]:
			names[name] = target
	var seen := 0
	for target in _targets(main):
		if main._target_state(target) != "blocked":
			continue
		seen += 1
		var hint := _hint_at(main, target)
		a.is_true(hint.begins_with("NOT YET — ") and hint.ends_with(" FIRST"),
			"%s: a blocked prompt says what comes first %s (%s: '%s')" % [id, when, target, hint])
		var named := ""
		for name in names:
			if hint.contains(String(name)):
				named = String(name)
		a.is_true(not named.is_empty(), "%s: and names an open fitting %s (%s: '%s')" % [id, when, target, hint])
		a.equals(main._target_marker.mode, TargetMarker.Mode.LOCKED, "%s: under the locked bracket" % id)
	a.is_true(seen > 0, "%s: some fitting is blocked %s" % [id, when])


## Under report_only every world action is forbidden, so nothing at a fitting
## can open again: an action still short of a requirement is then closed,
## not blocked. It read "NOT YET — SOMETHING ELSE COMES FIRST" under the
## locked bracket while its neighbours read "THE SHIFT MOVED PAST THIS · B
## FILE THE REPORT" (R4). The lockdown's flags are set early here, with
## steps still undone, then taken back.
func _check_report_only(a, main, id: String) -> void:
	var before: Dictionary = main.chapter.flags.duplicate()
	var was_blocked: Array = []
	for target in _targets(main):
		if main._target_state(target) == "blocked":
			was_blocked.append(target)
	a.is_true(not was_blocked.is_empty(), "%s: some fitting is blocked before the lockdown" % id)
	main.chapter.flags["red_lockdown"] = true
	main.chapter.flags["report_only"] = true
	a.equals(main.filing_ready(), true, "%s: under report_only the report is open" % id)
	for target in was_blocked:
		a.equals(main._target_state(target), "closed", "%s: under report_only %s is closed, not blocked" % [id, target])
	for target in _targets(main):
		var state: String = main._target_state(target)
		a.is_true(state != "blocked" and state != "commit",
			"%s: under report_only %s takes nothing that spends the shift (%s)" % [id, target, state])
		if state == "closed":
			a.equals(_hint_at(main, target), main.CLOSED_LINE + main.CLOSED_FILE,
				"%s: and %s points at the report" % [id, target])
			a.equals(main._target_marker.mode, TargetMarker.Mode.SPENT, "%s: in the quiet bracket (%s)" % [id, target])
	main.player.focus_changed.emit("")
	for target in main._glints:
		var glint = main._glints[target]
		if glint != null and is_instance_valid(glint):
			a.is_true(glint.kind != InterestGlint.Kind.LOCKED,"%s: no locked glint under report_only (%s)" % [id, target])
	main.chapter.flags = before
	main.player.focus_changed.emit("")


## The shift's own words, at the moment the review names.
func _check_exact_line(a, main, id: String, ticked: int) -> void:
	if not BLOCKED_LINES.has(id) or int(BLOCKED_LINES[id][0]) != ticked:
		return
	var target := String(BLOCKED_LINES[id][1])
	a.equals(main._target_state(target), "blocked", "%s: %s is blocked with %d duties done" % [id, target, ticked])
	a.equals(_hint_at(main, target), String(BLOCKED_LINES[id][2]), "%s: the prompt at %s" % [id, target])


## E at a fitting that takes nothing now, through the player's own press:
## no action spent, no question asked, the reach dropped by the next frame,
## the bracket told.
func _check_refusal(a, main, id: String, target: String) -> void:
	a.is_true(not target.is_empty(), "%s: a blocked fitting to press at" % id)
	if target.is_empty():
		return
	main.player.focus_changed.emit(target)
	var marker = main._target_marker
	var actions: int = main.chapter.action_count
	var applied: int = main.chapter.applied_interactions.size()
	var before := Time.get_ticks_msec()
	a.is_true(marker.refused_msec < before - 1000, "%s: no refusal on the bracket yet" % id)
	main.player.nearby_targets.insert(0, target)
	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	main.player._unhandled_input(interact)
	main.player.nearby_targets.erase(target)
	a.equals(main.chapter.action_count, actions, "%s: a refused press spends nothing" % id)
	a.equals(main.chapter.applied_interactions.size(), applied, "%s: and applies nothing" % id)
	a.equals(main.dialogue.visible, false, "%s: and asks nothing" % id)
	a.equals(main.interaction.pending_id, "", "%s: and leaves no question pending" % id)
	a.is_true(marker.refused_msec >= before, "%s: the bracket is told of the refusal" % id)
	a.equals(marker._refuse_t, 0.0, "%s: and starts its answer" % id)
	a.equals(main.player.is_reaching(), false, "%s: the hands come down at once" % id)
	main.player._animate(1.0 / 60.0, false)
	a.equals(main.player.is_reaching(), false, "%s: and stay down the next frame" % id)
	# A press that is taken starts a reach as before.
	var open := ""
	for candidate in _targets(main):
		if main._target_state(candidate) == "commit" and candidate not in main.player.people:
			open = candidate
	if not open.is_empty():
		main.player.nearby_targets.insert(0, open)
		main.player._unhandled_input(interact)
		main.player.nearby_targets.erase(open)
		a.equals(main.player.is_reaching(), true, "%s: a press that is taken keeps the reach (%s)" % [id, open])
		a.equals(main.dialogue.awaiting_confirmation, true, "%s: and asks" % id)
		_taken_pressed += 1
		main.dialogue.dismiss()
		main._on_dialogue_cancelled()
		_drain(main)


## The bracket's motion (R3-05): a new target is acquired from two world
## pixels out, closing one a frame after a first frame at full stand-off; a
## refusal knocks the corners a pixel each way and flashes them to INK before
## fading back; on the steady camera the corners never move and only the
## colour answers.
func _test_marker_motion(a) -> void:
	var marker = TargetMarker.new()
	marker.show_at(Vector2(100, 100), TargetMarker.Mode.LOCKED)
	a.equals(marker._acquire, TargetMarker.ACQUIRE_PX, "A new target is acquired from two pixels out")
	var corner: Rect2 = marker._corners()[0][0]
	a.equals(corner.position.x, marker._box.position.x - TargetMarker.ACQUIRE_PX, "...the corners drawn out there")
	marker._process(1.0 / 60.0)
	a.equals(marker._acquire, TargetMarker.ACQUIRE_PX, "The first frame shows the full stand-off")
	marker._process(1.0 / 60.0)
	a.equals(marker._acquire, TargetMarker.ACQUIRE_PX - 1, "...then it closes a pixel a frame")
	marker._process(1.0 / 60.0)
	a.equals(marker._acquire, 0, "...to rest")
	marker.show_at(Vector2(100, 100), TargetMarker.Mode.COMMIT)
	a.equals(marker._acquire, 0, "The same target refreshed is not acquired again")
	marker.show_at(Vector2(140, 100), TargetMarker.Mode.COMMIT)
	a.equals(marker._acquire, TargetMarker.ACQUIRE_PX, "A new target is")
	var own: Color = TargetMarker.COLORS[TargetMarker.Mode.LOCKED]
	marker.show_at(Vector2(100, 100), TargetMarker.Mode.LOCKED)
	a.equals(marker._colour(), own, "Unrefused, the corners wear the mode's colour")
	a.equals(marker._knock(), Vector2.ZERO, "...and sit still")
	marker.refuse()
	a.equals(marker._colour(), UiPalette.INK, "Refused, they flash to ink")
	a.is_true(marker._knock().x == TargetMarker.SHAKE_PX, "...and knock a pixel over")
	marker._process(TargetMarker.SHAKE_STEP * 1.5)
	a.is_true(marker._knock().x == -TargetMarker.SHAKE_PX, "...then the other way")
	marker._process(TargetMarker.SHAKE_STEP * TargetMarker.SHAKE_COUNT)
	a.equals(marker._knock(), Vector2.ZERO, "The knocks are done")
	a.is_true(marker._colour() != own and marker._colour() != UiPalette.INK, "...while the colour is still fading back")
	marker._process(TargetMarker.REFUSE_FADE + 0.1)
	a.equals(marker._colour(), own, "...and it rests on the mode's colour")
	marker.show_at(Vector2(100, 100), TargetMarker.Mode.LOCKED)
	marker.refuse()
	marker.show_at(Vector2(160, 100), TargetMarker.Mode.FREE)
	a.equals(marker._colour(), TargetMarker.COLORS[TargetMarker.Mode.FREE], "A new target ends the last one's refusal")
	# The steady camera: the colour answers, nothing moves.
	marker.steady = true
	marker.show_at(Vector2(200, 100), TargetMarker.Mode.LOCKED)
	a.equals(marker._acquire, 0, "Steady: no acquire step")
	marker.refuse()
	a.equals(marker._knock(), Vector2.ZERO, "Steady: no knock")
	a.equals(marker._colour(), UiPalette.INK, "...but the flash")
	marker.free()


# --- helpers -----------------------------------------------------------------

## Tick a duty the way a player would: its completing interaction when it is
## open, else the next step towards it, until its flag lands.
func _tick_duty(a, main, id: String, duty: Dictionary) -> void:
	var duty_id := String(duty.get("id", ""))
	var flag := String(duty.get("complete_flag", ""))
	var completer := _completer(main, duty_id)
	a.is_true(not completer.is_empty(), "%s: duty %s has an interaction that completes it" % [id, duty_id])
	for _step in 8:
		if main.chapter.flags.has(flag):
			return
		var action: Dictionary = completer if main.interaction.conditions_met(completer, main.chapter.flags) else main._next_step(completer)
		if action.is_empty():
			break
		main.commit_interaction(InteractionResult.from_content(action))
		_drain(main)
	a.is_true(main.chapter.flags.has(flag), "%s: duty %s could be ticked" % [id, duty_id])


func _commit(main, interaction_id: String) -> void:
	for item in main.content.get("interactions", []):
		if String((item as Dictionary).get("id", "")) == interaction_id:
			main.commit_interaction(InteractionResult.from_content(item))
			_drain(main)
			return


## Keep taking the first open action, as test_report_ready does, short of
## the report itself.
func _work_the_shift(main) -> void:
	for _pass in 24:
		var moved := false
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
			if String(action.get("id", "")) in main.chapter.applied_interactions:
				continue
			if String(action.get("id", "")) == "submit_report":
				continue
			if not main.interaction.conditions_met(action, main.chapter.flags):
				continue
			main.commit_interaction(InteractionResult.from_content(action))
			_drain(main)
			moved = true
			break
		if not moved:
			return


func _completer(main, duty_id: String) -> Dictionary:
	for item in main.content.get("interactions", []):
		if (item as Dictionary).get("complete_duties", []).has(duty_id):
			return item
	return {}


func _completer_target(main, duty_id: String) -> String:
	return String(_completer(main, duty_id).get("target", ""))


## Every target the room carries an anchor for.
func _targets(main) -> Array:
	var out: Array = []
	var anchors: Node = main.room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		return out
	for anchor in anchors.get_children():
		var target := String(anchor.get_meta("target_id", ""))
		if not target.is_empty():
			out.append(target)
	return out


func _anchor_of(main, target: String) -> Vector2:
	return main._anchor_position(target)


## The prompt line with the player's focus on a target.
func _hint_at(main, target: String) -> String:
	main.player.focus_changed.emit(target)
	return String(main.hud.target_hint.text)


func _duty_lines(main) -> PackedStringArray:
	return String(main.hud.duty_label.text).split("\n")


func _drain(main) -> void:
	for _step in 12:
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
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
