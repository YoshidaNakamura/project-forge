extends RefCounted

## The web build had no music (build 98 on itch and b99; Minh 10/12 14:31,
## "không có, dù đã bật max âm lượng"). Measured by HP in Chromium: the
## HTTPRequest answered result 0, code 200, but did not write download_file
## ("user://music.pck" never existed), and _on_download_completed called a
## success with no file a success: no pack, no music, no word of it.
## (Written by Claude from the spec relayed by System Asus, before the fix.)
##
## The spec:
## 1. a body with data and no file -> the body is written to the cache file,
##    the pack is loaded, its tracks exist;
## 2. code 200 with an empty body and no file -> a failure: no cache file
##    left, no ready signal;
## 3. accept_gzip stays off; the request no longer writes a file itself
##    (download_file empty): the body is kept and written by the pack.
## Plus one fixed console line each way, read in a real browser's console:
## "MUSIC_PACK loaded <n> tracks" and "MUSIC_PACK failed: <why>".

const MusicPack := preload("res://scripts/app/music_pack.gd")

const MARKER := "res://test_music_pack_body_marker.tres"
const ABSENT := "res://test_music_pack_body_absent.tres"


func run(a) -> void:
	var body := _pack_body(a)
	_body_written_and_loaded(a, body)
	_empty_body_fails(a)
	_stale_cache_replaced(a, body)
	_request(a)


## A real pack, made the way export makes one, holding one marker resource.
func _pack_body(a) -> PackedByteArray:
	var source := "user://test_music_pack_body_marker.tres"
	a.equals(ResourceSaver.save(Resource.new(), source), OK, "setup: marker resource saved")
	var pck := "user://test_music_pack_body.pck"
	var packer := PCKPacker.new()
	a.equals(packer.pck_start(pck), OK, "setup: pack started")
	a.equals(packer.add_file(MARKER, ProjectSettings.globalize_path(source)), OK, "setup: marker added")
	a.equals(packer.flush(), OK, "setup: pack written")
	var body := FileAccess.get_file_as_bytes(pck)
	a.is_true(body.size() > 0, "setup: the pack has bytes (%d)" % body.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pck))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
	return body


func _new_pack(cache: String, wants: String) -> Node:
	var pack = MusicPack.new()
	pack.on_web = true
	pack.cache_path = cache
	pack.track_override.assign([wants])
	if FileAccess.file_exists(cache):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cache))
	return pack


func _body_written_and_loaded(a, body: PackedByteArray) -> void:
	var cache := "user://test_music_pack_body_cache.pck"
	var pack = _new_pack(cache, MARKER)
	var heard := [0]
	pack.ready_to_play.connect(func() -> void: heard[0] += 1)
	a.equals(pack.needed(), true, "(1) setup: on the web, the track is missing until the pack is in")
	pack._on_download_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), body)
	a.is_true(FileAccess.file_exists(cache), "(1) a body with no file is written to the cache file")
	a.equals(FileAccess.get_file_as_bytes(cache), body, "(1) ...byte for byte")
	a.is_true(ResourceLoader.exists(MARKER), "(1) the pack is loaded: its track exists")
	a.equals(pack.needed(), false, "(1) ...and nothing more is needed")
	a.equals(String(pack.last_status), "MUSIC_PACK loaded 1 tracks", "(1) the console says so")
	pack._emit_ready_if_possible()
	a.equals(heard[0], 1, "(1) ready to play")
	pack.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache))


func _empty_body_fails(a) -> void:
	var cache := "user://test_music_pack_body_empty.pck"
	var pack = _new_pack(cache, ABSENT)
	var heard := [0]
	pack.ready_to_play.connect(func() -> void: heard[0] += 1)
	pack._on_download_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
	a.is_true(not FileAccess.file_exists(cache), "(2) code 200, empty body, no file: no cache file left")
	a.is_true(String(pack.last_status).begins_with("MUSIC_PACK failed: "),
		"(2) a failure, said in the console (got '%s')" % pack.last_status)
	pack._emit_ready_if_possible()
	a.equals(heard[0], 0, "(2) no ready signal")
	a.equals(pack._ready_emitted, false, "(2) ...and none owed")
	# A failed request says so too.
	pack._on_download_completed(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	a.is_true(String(pack.last_status).begins_with("MUSIC_PACK failed: "), "(2) a failed request is a failure in the console")
	pack.free()


## A cache left from an earlier visit that did not load must not shadow the
## fresh body: the body is what the server sent now.
func _stale_cache_replaced(a, body: PackedByteArray) -> void:
	var cache := "user://test_music_pack_body_stale.pck"
	var pack = _new_pack(cache, MARKER)
	var stale := FileAccess.open(cache, FileAccess.WRITE)
	stale.store_string("not a pack")
	stale.close()
	pack._on_download_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), body)
	a.equals(FileAccess.get_file_as_bytes(cache), body, "a stale cache file is replaced by the fresh body")
	a.equals(String(pack.last_status), "MUSIC_PACK loaded 1 tracks", "...and the pack loads")
	pack.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache))


func _request(a) -> void:
	var pack = MusicPack.new()
	var request: HTTPRequest = pack._new_request()
	a.equals(request.accept_gzip, false, "(3) accept_gzip stays off")
	a.equals(request.download_file, "", "(3) the request keeps the body; the pack writes the file")
	request.free()
	pack.free()
