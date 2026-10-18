extends RefCounted

## The title card is the front door and the only way back through it.
##
## Two things it must not get wrong. It must not offer to CONTINUE a shift the
## player has never played - boot writes a fresh checkpoint of its own, so the
## question "is there a record?" has to be asked before that write or every
## first launch lies. And the closing card of the last chapter must offer a way
## back to the start, because a browser player who finishes otherwise has no
## exit that does not involve clearing site data by hand.

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree")
	if tree == null:
		return
	var save_root := "user://saves_test_title_%d" % Time.get_ticks_usec()
	_test_title_gates_the_briefing(a, save_root)
	_test_enter_starts_the_shift(a, save_root)
	_test_click_starts_the_shift(a, save_root)
	_test_credits_open_and_close(a, save_root)
	_test_final_card_offers_a_way_back(a, save_root)
	_test_second_launch_offers_to_continue(a, save_root)
	_test_no_progress_is_not_a_record(a, "user://saves_test_title_none_%d" % Time.get_ticks_usec())


func _test_title_gates_the_briefing(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	a.is_true(main.title_screen != null, "Main should carry a title screen")
	if main.title_screen == null:
		_cleanup(main, true)
		return
	a.equals(main.title_screen.visible, true, "A launch should open on the title card")
	a.equals(main.dialogue.visible, false, "The briefing should wait behind the title card")
	a.equals(
		main._is_modal_ui_open(),
		true,
		"The player must not walk the room while the title card is up"
	)
	var prompt := main.title_screen.get_node_or_null("Root/PromptLabel") as Label
	a.is_true(prompt != null, "The title card should have a prompt label")
	if prompt != null:
		a.equals(
			prompt.text.contains("CONTINUE"),
			false,
			"A first launch has nothing to continue and must not claim otherwise"
		)
	_cleanup(main, true)


func _test_enter_starts_the_shift(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	main._unhandled_input(accept)
	a.equals(main.title_screen.visible, false, "ENTER should clear the title card")
	a.equals(main.dialogue.visible, true, "ENTER should present the shift briefing")
	var expected := String((main.content.get("briefing", {}) as Dictionary).get("speaker", ""))
	a.equals(
		main.dialogue.speaker_label.text,
		expected,
		"The card behind the title should be this chapter's briefing"
	)
	_cleanup(main, true)


## A web player's first move on a menu is a click. The drawn rows answer the
## pointer: hovering an entry selects it, and a left click there acts on it
## exactly as ENTER would.
func _test_click_starts_the_shift(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	var menu := main.title_screen.get_node_or_null("Root/TitleMenu") as Control
	a.is_true(menu != null, "The title should draw its menu")
	if menu == null:
		_cleanup(main, true)
		return
	# The first row's middle, in the title layer's coordinates: the menu stands
	# in the title's left column (title_menu.gd MENU_LEFT, MENU_TOP).
	var layout = load("res://scripts/ui/title_menu.gd")
	var first := Vector2(layout.MENU_LEFT + layout.CARD_W / 2.0, layout.MENU_TOP + 8.0)
	a.equals(int(main.title_screen.row_at(first)), 0, "The first row should be under its own middle")
	a.equals(
		int(main.title_screen.row_at(Vector2(4, 4))),
		-1,
		"A corner of the screen is not a menu row"
	)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = first
	main._unhandled_input(click)
	a.equals(main.title_screen.visible, false, "A click on BEGIN should clear the title card")
	a.equals(main.dialogue.visible, true, "A click on BEGIN should present the briefing")
	_cleanup(main, true)

## The credits carry the engine's own MIT notice - the licence asks that it
## travel with every copy - and step aside again without touching the title.
func _test_credits_open_and_close(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	var c_key := InputEventKey.new()
	c_key.keycode = KEY_C
	c_key.pressed = true
	main._unhandled_input(c_key)
	var credits = main._credits
	a.is_true(credits != null and is_instance_valid(credits), "C on the title should open the credits")
	if credits != null and is_instance_valid(credits):
		if not credits.is_node_ready():
			credits._ready()
		var notice: String = credits.license_text()
		a.is_true(
			notice.contains("Godot Engine") and notice.contains("Permission is hereby granted"),
			"The credits should show the engine's MIT notice"
		)
		a.is_true(notice.contains("Fusion Pixel Font") and notice.contains("SIL OPEN FONT LICENSE"),
			"The credits carry the CJK face's OFL notice")
		var back := InputEventAction.new()
		back.action = "ui_cancel"
		back.pressed = true
		credits._unhandled_input(back)
		a.is_true(credits.is_queued_for_deletion(), "ESC should close the credits")
	a.equals(main.title_screen.visible, true, "Closing the credits should leave the title up")
	_cleanup(main, true)

func _test_final_card_offers_a_way_back(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	a.is_true(main.chapter_paths.size() > 0, "Chapters should be registered")
	if main.chapter_paths.is_empty():
		_cleanup(main, true)
		return
	# Stand at the last chapter, where there is nothing to advance into.
	main.chapter_path = String(main.chapter_paths[main.chapter_paths.size() - 1])
	a.equals(main.next_chapter_path(), "", "The last chapter should have no successor")
	main._present_chapter_end()
	a.equals(main._run_complete, true, "The closing card of the last chapter ends the run")
	# Where the run goes from here - the filed conclusions, the final choice and
	# the ending - is walked end to end by tests/test_run_ending_flow.gd. What
	# matters to the title card is that R is the way back - and only from the
	# sign-off card (R3-02): on the closing card, the filed conclusions and the
	# decision, R wipes nothing.
	var restart := InputEventKey.new()
	restart.keycode = KEY_R
	restart.pressed = true
	a.equals(main._is_restart_key(restart), true, "R should read as the restart key")
	var other := InputEventKey.new()
	other.keycode = KEY_B
	other.pressed = true
	a.equals(main._is_restart_key(other), false, "Only R should read as the restart key")
	a.equals(main._sign_off_up, false, "The last shift's closing card is not yet the sign-off")
	main._unhandled_input(restart)
	a.equals(
		String(main.saves.peek_chapter_id().get("chapter_id", "")).is_empty(),
		false,
		"R before the sign-off must not wipe the run"
	)
	main._present_ending_close()
	a.equals(main._sign_off_up, true, "The sign-off is where R acts")
	a.is_true(
		String(main.dialogue.ceremony_keys).contains("new game"),
		"and its key row names the way back"
	)
	# Out of the tree for the press itself: a restart reloads the scene, and
	# the harness has none to reload.
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.remove_child(main)
	main._unhandled_input(restart)
	a.equals(
		String(main.saves.peek_chapter_id().get("chapter_id", "")),
		"",
		"R at the sign-off starts over"
	)
	# And starts over means shift one's briefing, not the title with NEW GAME a
	# press further on: the request rides progress.json to the reload's boot.
	var again = _boot(a, save_root)
	if again != null:
		a.equals(again._title_dismissed, true, "The boot after 'new game' comes in past the title")
		a.equals(again.title_screen.visible, false, "which is not shown")
		a.equals(again.chapter_path, String(again.chapter_paths[0]), "into shift one")
		a.equals(again.pillars, [], "with nothing filed before it")
		a.equals(again.progress.consume_replay_request(), {}, "and the request is spent")
		_cleanup(again, true)
	_cleanup(main, true)


func _test_second_launch_offers_to_continue(a, save_root: String) -> void:
	# Leave a record behind, the way closing the tab mid-shift would.
	var first = _boot(a, save_root)
	if first == null:
		return
	first._dismiss_title()
	# A record is a shift with something done in it (R4-12).
	_commit(first, "log_seal")
	_cleanup(first, false)

	var second = _boot(a, save_root)
	if second == null:
		return
	a.equals(second._had_save_at_boot, true, "A second launch should find the first one's record")
	a.equals(
		second._resume_label().is_empty(),
		false,
		"A launch with a record should name what it is continuing"
	)
	var prompt := second.title_screen.get_node_or_null("Root/PromptLabel") as Label
	if prompt != null:
		a.equals(
			prompt.text.contains("CONTINUE"),
			true,
			"A launch with a record should offer to continue it"
		)
		a.equals(
			prompt.text.contains("NEW GAME"),
			true,
			"A launch with a record should also offer to discard it"
		)
	_cleanup(second, true)


## A visitor who loaded the page and left without playing (R4-12): what is on
## disk is shift one at its first second. It is not a record: the next launch
## offers BEGIN SHIFT ONE, no NEW GAME that erases anything, and the keys'
## strip is due once the briefing is read.
func _test_no_progress_is_not_a_record(a, save_root: String) -> void:
	var first = _boot(a, save_root)
	if first == null:
		return
	first._dismiss_title()
	a.is_true(not String(first.saves.peek_chapter_id().get("chapter_id", "")).is_empty(),
		"Opening the shift writes its first checkpoint")
	_cleanup(first, false)
	var second = _boot(a, save_root)
	if second == null:
		return
	a.equals(second._had_save_at_boot, false, "A save with nothing done is not a record")
	a.equals(second._resume_label(), "", "so the title names nothing to continue")
	var labels: Array = []
	for entry in second.title_screen.entries:
		labels.append(String((entry as Dictionary).get("label", "")))
	a.is_true(labels.has("BEGIN SHIFT ONE") and not labels.has("NEW GAME"),
		"It offers BEGIN SHIFT ONE and nothing to erase (got %s)" % str(labels))
	second._dismiss_title()
	for _page in 4:
		if second.dialogue.visible:
			second.dialogue.dismiss()
			second._on_dialogue_dismissed()
	# The keys' strip needs a live tree (the harness has none), so what is
	# checked is what it asks: shift one, nothing spent, nothing up - and no
	# longer whether a save was found at boot.
	a.equals(second.dialogue.visible, false, "The briefing and the rule read, nothing is up")
	a.equals(second.chapter.action_count, 0, "in shift one with nothing spent: the keys' strip is due")
	_cleanup(second, true)


func _commit(main, interaction_id: String) -> void:
	main.commit_interaction(load("res://scripts/core/interaction_result.gd").from_content(main._find_interaction(interaction_id)))


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	# No frame is ever processed in the headless harness, so the audio server
	# refuses playback. Drop the players before Main enters the tree; Main
	# already tolerates their absence.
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


func _cleanup(main, clear_saves: bool) -> void:
	if clear_saves and main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
