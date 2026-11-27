extends RefCounted

## Batch 69 (written by Game Lab 27/11/2026 from the batch 56 brief, after the
## change; no code was changed for it). A cross-review (B03) showed that
## test_silence_for_quit.gd still passed on a copy of the game with the line
## that drops the stream removed and the wait before quit set to 100000 s: it
## reads only `playing`, and it frees Main before the wait can end.
##
## Batch 56 promised two things, and this file holds them:
##   1. after Main.silence_for_quit() no AudioStreamPlayer under Main holds a
##      stream (stopping is not enough: the leak seen on 22/11 was the ogg
##      stream still referenced at exit);
##   2. the wait Main puts before quit ends: a QuitWait given Main's own delay
##      says `finished` once 0.1 s of frames have gone by, not before, and
##      says it once.
## The real check stays 20 closes of the exported exe (lo28/leak92.sh).

const MUSIC := "res://assets/audio/cargo_music.ogg"
const MAIN_SCRIPT := "res://scripts/app/main.gd"
const BEAT_SEC := 0.1


func run(a) -> void:
	_test_silence_drops_every_stream(a)
	_test_wait_ends_after_a_beat(a)
	_test_wait_ticks_while_paused(a)
	_test_quit_path_hands_over_to_the_wait(a)


func _boot(tag: String):
	TranslationServer.set_locale("en")
	var tree := Engine.get_main_loop() as SceneTree
	var save_root := "user://saves_test_quitrel_%s_%d" % [tag, Time.get_ticks_usec()]
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _free(node) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if node.get_parent() == tree.root:
		tree.root.remove_child(node)
	node.free()


func _players(node: Node) -> Array:
	var found: Array = []
	for child in node.get_children():
		if child is AudioStreamPlayer:
			found.append(child)
		found.append_array(_players(child))
	return found


func _test_silence_drops_every_stream(a) -> void:
	var main = _boot("a")
	a.is_true(main.has_method("silence_for_quit"), "Main has silence_for_quit()")
	a.is_true(ResourceLoader.exists(MUSIC), "the first shift's music file is there (the test's own setup)")
	if not main.has_method("silence_for_quit") or main.music_bed == null or not ResourceLoader.exists(MUSIC):
		_free(main)
		return
	main._play_music(MUSIC)
	a.is_true(main.music_bed.stream != null, "the music bed holds a stream before the quit (the test's own setup)")
	# Every player is given something to hold, so a player the game happens to
	# leave empty at this point cannot pass by being empty already.
	var held := 0
	for player in _players(main):
		if player.stream == null:
			player.stream = load(MUSIC)
		if player.stream != null:
			held += 1
	a.is_true(held >= 2, "at least two players hold a stream before the quit (found %d)" % held)
	main.silence_for_quit()
	for player in _players(main):
		a.is_true(player.stream == null, "%s holds no stream after silence_for_quit()" % player.name)
	main.silence_for_quit()
	for player in _players(main):
		a.is_true(player.stream == null, "%s still holds no stream after a second call" % player.name)
	_free(main)


func _new_wait(a):
	var script := load(MAIN_SCRIPT) as GDScript
	var consts: Dictionary = script.get_script_constant_map()
	a.is_true(consts.has("QuitWait"), "main.gd has the QuitWait node that counts the beat before quit")
	a.is_true(consts.has("QUIT_AUDIO_RELEASE_SEC"), "main.gd names the delay before quit")
	if not consts.has("QuitWait") or not consts.has("QUIT_AUDIO_RELEASE_SEC"):
		return null
	var wait = consts["QuitWait"].new()
	# The same hand-over _request_quit() makes.
	wait.limit_sec = float(consts["QUIT_AUDIO_RELEASE_SEC"])
	return wait


func _test_wait_ends_after_a_beat(a) -> void:
	var wait = _new_wait(a)
	if wait == null:
		return
	a.is_true(wait.has_signal("finished"), "QuitWait has the finished signal")
	if not wait.has_signal("finished"):
		wait.free()
		return
	var said: Array = [0]
	wait.finished.connect(func() -> void: said[0] += 1)
	# Frames of 1/60 s, as the main loop would hand them over.
	var frame := 1.0 / 60.0
	var elapsed := 0.0
	while elapsed + frame < BEAT_SEC * 0.5:
		wait._process(frame)
		elapsed += frame
	a.equals(said[0], 0, "QuitWait has not finished at half the beat (%.3f s)" % elapsed)
	# The engine stops calling _process once the node turns its own processing
	# off, so the test stops handing frames over at the first `finished`.
	while said[0] == 0 and elapsed < BEAT_SEC + 2.0 * frame:
		wait._process(frame)
		elapsed += frame
	a.equals(said[0], 1, "QuitWait says finished by %.3f s (the beat is %.1f s)" % [elapsed, BEAT_SEC])
	a.is_true(elapsed >= BEAT_SEC - 0.001, "QuitWait does not finish before the beat is over (finished at %.3f s)" % elapsed)
	var more := 0
	while more < 30 and wait.is_processing():
		wait._process(frame)
		more += 1
	a.equals(said[0], 1, "QuitWait says finished once, not again on later frames")
	a.is_true(not wait.is_processing(), "QuitWait stops counting once it has finished")
	wait.free()


## The pause menu pauses the tree and Main with it; the wait must not be
## something a paused tree leaves standing, or QUIT from pause never quits.
func _test_wait_ticks_while_paused(a) -> void:
	var source := FileAccess.get_file_as_string(MAIN_SCRIPT)
	var at := source.find("func _request_quit(")
	a.is_true(at >= 0, "main.gd has _request_quit()")
	if at < 0:
		return
	var end := source.find("\nfunc ", at + 1)
	if end < 0:
		end = source.length()
	var body := source.substr(at, end - at)
	a.is_true(body.contains("silence_for_quit()"), "_request_quit() silences the players itself, so no quit can skip it")
	a.is_true(body.contains("PROCESS_MODE_ALWAYS"), "the wait _request_quit() adds runs while the tree is paused")
	a.is_true(body.contains("QUIT_AUDIO_RELEASE_SEC"), "the wait _request_quit() adds is given Main's own delay")


## _request_quit() with its comments cut: a word that only sits in a comment
## must not count as the code doing it.
func _quit_body_without_comments() -> String:
	var source := FileAccess.get_file_as_string(MAIN_SCRIPT)
	var at := source.find("func _request_quit(")
	if at < 0:
		return ""
	var end := source.find("\nfunc ", at + 1)
	if end < 0:
		end = source.length()
	var lines := PackedStringArray()
	for line in source.substr(at, end - at).split("\n"):
		var cut := line.find("#")
		lines.append(line if cut < 0 else line.substr(0, cut))
	return "\n".join(lines)


## The beat before quit only happens if _request_quit() makes the wait, puts
## it in the tree so it ticks, and quits when the wait says finished. Without
## any one of the three, the window either closes at once or never closes.
func _test_quit_path_hands_over_to_the_wait(a) -> void:
	var body := _quit_body_without_comments()
	a.is_true(body != "", "main.gd has _request_quit() to read")
	if body == "":
		return
	var wants := [
		["\\bQuitWait\\.new\\(\\)", "_request_quit() makes a QuitWait"],
		["\\.finished\\.connect\\(\\s*_finish_quit\\b", "_request_quit() quits when the QuitWait says finished"],
		["(?m)^\\s*(?:self\\.)?add_child\\(\\s*\\w+\\s*[,)]", "_request_quit() adds the QuitWait to the tree, so it ticks"],
	]
	for want in wants:
		var regex := RegEx.new()
		regex.compile(want[0])
		a.is_true(regex.search(body) != null, want[1])
