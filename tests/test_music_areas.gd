extends RefCounted

## Music areas (Minh, 10/12): every part of the game has its own piece - the
## title, the intro tape, each shift's room, the final decision - and the
## move from one to the next is a fade, never a cut. Each shift's piece is a
## long loop with rests (only the room's sound) baked in, so the music always
## comes back; the rest lengths are checked by the generator
## (tools/generate_prototype_music.py, MAX_REST). Here: the right piece in
## the right place, the fade, the intro's sections following its frames, and
## loops long enough not to tire.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const TITLE := "res://assets/audio/title_music.ogg"
const INTRO := "res://assets/audio/intro_music.ogg"
const CARGO := "res://assets/audio/cargo_music.ogg"
const GROWTH := "res://assets/audio/growth_music.ogg"
const HOLDING := "res://assets/audio/holding_music.ogg"
const FINALE := "res://assets/audio/finale_music.ogg"

const AUDIO_PLAYERS := ["TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_tracks(a)
	_test_areas(a)
	_test_fade(a)
	_test_intro(a)


## Every piece exists, loops (but the intro), and is long: the old pieces were
## 72 s loops heard ten times a shift.
func _test_tracks(a) -> void:
	for path in [TITLE, INTRO, CARGO, GROWTH, HOLDING, FINALE]:
		a.is_true(ResourceLoader.exists(path), "%s exists" % path)
		var stream := load(path) as AudioStreamOggVorbis
		if stream == null:
			continue
		var minimum := 90.0 if path in [TITLE, INTRO] else 140.0
		if path in [CARGO, GROWTH, HOLDING]:
			minimum = 200.0
		a.is_true(stream.get_length() >= minimum,
			"%s lasts %.0f s, at least %.0f s" % [path.get_file(), stream.get_length(), minimum])
	var main = _boot(a, "user://saves_test_music_areas_t_%d" % Time.get_ticks_usec())
	if main == null:
		return
	a.is_true(main.has_method("music_area_path"), "Main says which piece belongs where")
	if main.has_method("music_area_path"):
		main._play_music(CARGO)
		a.is_true(main.music_bed.stream.loop, "a shift's piece loops")
		main._play_music(INTRO)
		a.is_true(not main.music_bed.stream.loop, "the intro tape does not loop: it ends with the intro")
	_cleanup(main)


func _test_areas(a) -> void:
	var main = _boot(a, "user://saves_test_music_areas_a_%d" % Time.get_ticks_usec())
	if main == null or not main.has_method("music_area_path"):
		if main != null:
			_cleanup(main)
		return
	# Booted, the front door is up.
	if main.title_screen != null and main.title_screen.visible:
		a.equals(main.music_area_path(), TITLE, "the title has its own piece")
		a.equals(_path(main), TITLE, "and plays it")
	main._dismiss_title()
	_drain(main)
	a.equals(main.music_area_path(), CARGO, "shift one: Cargo Bay C")
	a.equals(_path(main), CARGO, "and it plays")
	_finish_shift(main)
	main.advance_to_next_chapter()
	a.equals(_path(main), GROWTH, "shift two: Growth Ring B")
	_finish_shift(main)
	main.advance_to_next_chapter()
	a.equals(_path(main), HOLDING, "shift three: Holding Row")
	_finish_shift(main)
	main._run_complete = true
	main._offer_final_choice()
	a.equals(_path(main), FINALE, "the final decision has its own piece")
	a.equals(main.music_area_path(), FINALE, "and the area says so")
	# A late music pack (web) lands on the piece of the moment, not shift one's.
	main._on_music_pack_ready()
	a.equals(_path(main), FINALE, "a pack arriving at the decision keeps the decision's piece")
	_cleanup(main)


## A change of piece is a fade: the old piece goes on in MusicTail and fades
## out while the new one fades in. Headless runs skip fades unless asked.
func _test_fade(a) -> void:
	var main = _boot(a, "user://saves_test_music_areas_f_%d" % Time.get_ticks_usec())
	if main == null or not main.has_method("music_area_path"):
		if main != null:
			_cleanup(main)
		return
	main.music_fades_headless = true
	main._dismiss_title()
	_drain(main)
	main._play_music(CARGO)
	main.finish_music_fade()
	a.equals(main.music_bed.volume_db, 0.0, "settled, the score plays at full voice")
	main._play_music(GROWTH)
	a.equals(_path(main), GROWTH, "the new piece is on the bed at once")
	a.is_true(main.music_bed.volume_db < -12.0, "and starts low (%.1f dB)" % main.music_bed.volume_db)
	a.is_true(main.music_fading(), "fading in")
	var tail: AudioStreamPlayer = main.get_node_or_null("MusicTail")
	a.is_true(tail != null, "the old piece goes to MusicTail")
	if tail != null:
		a.is_true(tail.stream != null and String(tail.stream.resource_path) == CARGO, "MusicTail holds the old piece")
		a.equals(tail.bus, main.music_bed.bus, "on the same bus, so MUSIC volume covers it")
		a.equals(tail.process_mode, Node.PROCESS_MODE_ALWAYS, "and plays under the pause like the bed")
	main.finish_music_fade()
	a.equals(main.music_bed.volume_db, 0.0, "the fade ends at full voice")
	a.is_true(not main.music_fading(), "and stops")
	if tail != null:
		a.is_true(tail.stream == null and not tail.playing, "the tail is let go when it has faded")
	# A second change inside a fade (skip the intro at once): the piece still
	# fading out keeps fading in its own tail, it is not cut.
	main._play_music(CARGO)
	main.finish_music_fade()
	main._play_music(HOLDING)
	main.step_music_fade(1.0)
	main._play_music(GROWTH)
	var fading: Array = main.music_tail_paths()
	a.is_true(CARGO in fading and HOLDING in fading,
		"both older pieces fade out on their own tails (%s)" % [fading])
	main.finish_music_fade()
	a.equals(main.music_tail_paths(), [], "all tails let go once faded")
	# The same piece again is not a change: no restart, no fade.
	main._play_music(GROWTH)
	a.is_true(not main.music_fading(), "asking for the piece already playing changes nothing")
	# The quit silences the tail too.
	main._play_music(HOLDING)
	main.silence_for_quit()
	if tail != null:
		a.is_true(not tail.playing, "silence_for_quit stops the tail")
	_cleanup(main)


## The intro tape has a 16 s section per frame; each frame jumps to its own.
func _test_intro(a) -> void:
	var main = _boot(a, "user://saves_test_music_areas_i_%d" % Time.get_ticks_usec())
	if main == null or not main.has_method("music_area_path"):
		if main != null:
			_cleanup(main)
		return
	a.equals(main.INTRO_SECTION, 16.0, "16 s a section: longer than any language's longest frame (de, 14.3 s)")
	main._dismiss_title()
	_drain(main)
	main._start_intro(false)
	a.is_true(main.intro_up(), "the intro is up")
	a.equals(main.music_area_path(), INTRO, "the intro has its own piece")
	a.equals(_path(main), INTRO, "and plays it")
	a.equals(main.intro_music_section(), 0, "frame 1 plays section 1")
	main.intro.seek_frame(3)
	main._on_intro_frame(3)
	a.equals(main.intro_music_section(), 3, "frame 4 jumps to section 4")
	main.intro.skip()
	a.is_true(not main.intro_up(), "skipped, the intro is gone")
	a.equals(_path(main), CARGO, "and the shift's piece takes over")
	_cleanup(main)


func _path(main) -> String:
	if main.music_bed == null or main.music_bed.stream == null:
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
