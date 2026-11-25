extends RefCounted

## Batch 56 (written by Game Lab from the brief, before the change; round 2
## of the test 25/11/2026: the suite adds Main under the root from
## SceneTree._initialize, so Main is never inside the tree here and nothing
## can play - the round-1 checks that wanted playback or is_inside_tree() were
## the test's fault, not the change's).
##
## Seen 22/11/2026: the exported Windows exe, closed from its window while the
## first shift's music plays, sometimes leaves the music stream alive at exit
## (2 runs of 8). The real check is 20 runs of the exe (lo28/leak92.sh); this
## test pins the seam the brief asks for:
##   - Main.silence_for_quit() exists; after it every AudioStreamPlayer under
##     Main is stopped; a second call, or a call before anything played, is
##     harmless; it silences and does not quit or free Main;
##   - the title's QUIT entry does not call get_tree().quit() straight away
##     (every quit goes through the silence first);
##   - a close request that reaches Main outside a tree does not raise an
##     engine error and leaves Main alive.

const MUSIC := "res://assets/audio/cargo_music.ogg"


func run(a) -> void:
	_test_silences_everything(a)
	_test_harmless_when_nothing_plays(a)
	_test_title_quit_goes_through_silence(a)
	_test_close_request_out_of_tree(a)


func _boot(tag: String):
	TranslationServer.set_locale("en")
	var tree := Engine.get_main_loop() as SceneTree
	var save_root := "user://saves_test_silence_%s_%d" % [tag, Time.get_ticks_usec()]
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


func _alive(main) -> bool:
	return is_instance_valid(main) and not main.is_queued_for_deletion()


func _test_silences_everything(a) -> void:
	var main = _boot("a")
	a.is_true(main.has_method("silence_for_quit"), "Main has silence_for_quit()")
	if not main.has_method("silence_for_quit"):
		_free(main)
		return
	a.is_true(main.music_bed != null, "Main has its MusicBed")
	if main.music_bed != null and ResourceLoader.exists(MUSIC):
		main._play_music(MUSIC)
		a.is_true(main.music_bed.stream != null, "the music bed holds the first shift's music before the quit (the test's own setup)")
	var players := _players(main)
	a.is_true(players.size() >= 2, "Main has its audio players (found %d)" % players.size())
	main.silence_for_quit()
	for player in _players(main):
		a.is_true(not player.playing, "%s is not playing after silence_for_quit()" % player.name)
	main.silence_for_quit()
	for player in _players(main):
		a.is_true(not player.playing, "%s is still silent after a second call" % player.name)
	a.is_true(_alive(main), "silence_for_quit() silences; it does not quit or free Main")
	_free(main)


func _test_harmless_when_nothing_plays(a) -> void:
	var main = _boot("b")
	if not main.has_method("silence_for_quit"):
		_free(main)
		return
	for player in _players(main):
		player.stop()
	main.silence_for_quit()
	for player in _players(main):
		a.is_true(not player.playing, "%s is silent when nothing played" % player.name)
	a.is_true(_alive(main), "Main is still alive after silence_for_quit() with nothing playing")
	_free(main)


## The arm of the title menu's match that handles "quit" must not end the
## process itself: the brief asks every quit to go through the silence.
func _test_title_quit_goes_through_silence(a) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/app/main.gd")
	var at := source.find("\"quit\":")
	a.is_true(at >= 0, "main.gd still has the title's \"quit\" entry")
	if at < 0:
		return
	var end := source.find("\"replay\":", at)
	if end < 0:
		end = mini(source.length(), at + 400)
	var arm := source.substr(at, end - at)
	a.is_true(not arm.contains("get_tree().quit("), "the title's QUIT does not call get_tree().quit() straight away")


func _test_close_request_out_of_tree(a) -> void:
	var main = _boot("c")
	if not main.has_method("silence_for_quit"):
		_free(main)
		return
	if main.music_bed != null and ResourceLoader.exists(MUSIC):
		main._play_music(MUSIC)
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	a.is_true(_alive(main), "a close request outside a tree leaves Main alive (nothing to quit)")
	for player in _players(main):
		a.is_true(not player.playing, "%s is not playing after the close request" % player.name)
	_free(main)
