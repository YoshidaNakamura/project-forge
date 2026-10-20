extends RefCounted

## The score has to belong to the moment it is playing under.
##
## Three rules, all of them about not sounding wrong rather than about
## sounding good - the founder's ears judge good; these keep the machine
## honest. The chapter's piece follows the chapter. The score ducks while the tension bed speaks, because the two are
## written in different keys and layering them is the one way this quiet
## soundtrack could turn ugly. And the final decision gets its own piece,
## with the alarm standing down for it - that moment is a question, not an
## emergency.
##
## Node-level assertions, learned from the tension-bed guard: pure functions
## reset with the chapter whether or not anyone told the audio.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

# MusicBed and TensionBed stay: their stream and volume assignments are the
# whole subject. Only playback needs a tree, and both players guard play().
const AUDIO_PLAYERS := [
	"TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_music_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)

	a.is_true(main.music_bed != null, "Main should carry the music bed")
	if main.music_bed == null:
		_cleanup(main)
		return
	a.is_true(
		_stream_path(main).contains("cargo_music"),
		"Chapter 1 should open on its own piece"
	)
	a.equals(main.music_bed.volume_db, 0.0, "A routine shift hears the score plainly")

	# Spend to the first threshold: the escalation speaks, the score yields.
	for _spend in 3:
		_commit_next(main)
		_drain(main)
	a.is_true(
		main.chapter.triggered_thresholds.size() >= 1,
		"Three spends should have escalated"
	)
	# The escalation is heard as its klaxon alone (founder, 21/10): the looping
	# tension pulse that used to replace the score here was the "xinh xich" he
	# heard under every alarm. The score plays on; no bed takes its place.
	a.equals(main.music_bed.volume_db, 0.0, "The score plays on at full voice under an alarm")
	a.is_true(
		main.tension_bed == null or (main.tension_bed.stream == null and not main.tension_bed.playing),
		"No looping bed plays under an alarm"
	)

	# A new chapter: its own piece, at full voice again.
	_finish_shift(main)
	a.equals(main.advance_to_next_chapter(), true, "There should be a next chapter")
	a.is_true(
		_stream_path(main).contains("growth_music"),
		"Chapter 2 should bring its own piece, not inherit chapter 1's"
	)
	a.equals(main.music_bed.volume_db, 0.0, "The new shift opens routine, score up")

	# The decision: the alarm stands down, the finale piece takes the room.
	_finish_shift(main)
	main.advance_to_next_chapter()
	_finish_shift(main)
	main._run_complete = true
	# The live game's tension stream arrives through a tween the headless
	# harness never runs - load it by hand, as the lockdown would have, so the
	# stand-down below is a real assertion and not a vacuous one.
	if main.tension_bed != null:
		main.tension_bed.stream = load("res://assets/audio/tension_high.ogg")
	main._offer_final_choice()
	a.is_true(
		_stream_path(main).contains("finale_music"),
		"The final choice has its own piece"
	)
	a.equals(main.music_bed.volume_db, 0.0, "The finale plays at full voice")
	a.is_true(
		main.tension_bed == null or main.tension_bed.stream == null,
		"The alarm stands down for the question"
	)

	_cleanup(main)


func _stream_path(main) -> String:
	if main.music_bed.stream == null:
		return ""
	return String(main.music_bed.stream.resource_path)


func _commit_next(main) -> void:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if String(action.get("id", "")) in main.chapter.applied_interactions:
			continue
		if String(action.get("id", "")) == "submit_report":
			continue
		if not bool(action.get("advances_time", false)):
			continue
		if not main.interaction.conditions_met(action, main.chapter.flags):
			continue
		main.commit_interaction(InteractionResult.from_content(action))
		return


func _finish_shift(main) -> void:
	for _pass in 12:
		_commit_next(main)
		_drain(main)
	var report: Dictionary = main._find_interaction("submit_report")
	if not report.is_empty() \
			and main.interaction.conditions_met(report, main.chapter.flags):
		main.commit_interaction(InteractionResult.from_content(report))
	_drain(main)


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		if main.final_choice != null and main.final_choice.visible:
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
