extends RefCounted

## Cross-vendor review of 09c508c (10/12, Copilot read-only; Asus confirmed
## finding 2). Written by Claude from the findings before the fix.
##
## 2. The cache file was always user://music.pck, and a cache that loaded was
##    never fetched again. b99 is the first build that really writes it, so a
##    later build with new music at the same res:// paths would keep playing a
##    returning player's old pack. Now the cache's name carries a key made
##    from the music itself (PACK_KEYS: the md5s of the tracks this build's
##    pack carries); any other music*.pck in user:// is deleted at start, and
##    a test fails the moment the music changes and the key does not.
## 1. A body cut short or damaged with result SUCCESS was written and cached,
##    and load_from only asks whether the tracks exist. Now a body is written
##    only when it reads as a whole pack (GDPC header, directory inside the
##    body, every file inside the body) and, when the server sent a
##    Content-Length for an unencoded body, it is that long. A gzip body is
##    unpacked by the browser, so its Content-Length is the packed size and is
##    not compared. CHANGED by the second review (83a2d64): the browser may
##    hide Content-Encoding, so a length that differs is only noted.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const MusicPack := preload("res://scripts/app/music_pack.gd")

const MARKER_OLD := "res://test_music_pack_key_old.tres"
const MARKER_NEW := "res://test_music_pack_key_new.tres"


func run(a) -> void:
	_keys_follow_the_music(a)
	_old_caches_dropped(a)
	_whole_body_only(a)
	_itch_numbers(a)
	SettingsService.demo_forced = -1


## The key is the music: change a track and the key must change with it.
func _keys_follow_the_music(a) -> void:
	for demo in [1, 0]:
		SettingsService.demo_forced = demo
		var pack = MusicPack.new()
		var want := _key_of(pack.tracks())
		a.equals(String(pack.pack_key()), want,
			"PACK_KEYS[%s] is the md5 of this build's tracks - music changed? set it to %s" % ["demo" if demo == 1 else "full", want])
		a.equals(String(pack.cache_file()), "user://music-%s.pck" % want, "the cache file is named by that key")
		pack.free()
	SettingsService.demo_forced = 1
	var demo_pack = MusicPack.new()
	SettingsService.demo_forced = 0
	var full_pack = MusicPack.new()
	SettingsService.demo_forced = 1
	var demo_key := String(demo_pack.pack_key())
	SettingsService.demo_forced = 0
	a.is_true(demo_key != String(full_pack.pack_key()), "the demo's pack and the full game's have different keys")
	demo_pack.free()
	full_pack.free()


static func _key_of(tracks: Array) -> String:
	var sums: PackedStringArray = []
	for path in tracks:
		sums.append(FileAccess.get_md5(String(path)))
	return "\n".join(sums).md5_text().substr(0, 12)


## A cache from an older build, same track paths, under the old name or
## another key: never loaded, deleted, and a fresh download is tried.
func _old_caches_dropped(a) -> void:
	var body := _pack_body(a, MARKER_OLD)
	for name in ["user://music.pck", "user://music-0123456789ab.pck"]:
		var file := FileAccess.open(name, FileAccess.WRITE)
		file.store_buffer(body)
		file.close()
	SettingsService.demo_forced = 1
	var pack = MusicPack.new()
	pack.on_web = true
	pack.track_override.assign([MARKER_OLD])
	pack.url = "http://127.0.0.1:9/music.pck"
	a.is_true(not FileAccess.file_exists(pack.cache_file()), "setup: no cache under this build's key")
	pack.start()
	a.is_true(not FileAccess.file_exists("user://music.pck"), "(2) the old-named cache is deleted")
	a.is_true(not FileAccess.file_exists("user://music-0123456789ab.pck"), "(2) ...and one under another key")
	a.is_true(not ResourceLoader.exists(MARKER_OLD), "(2) the old pack was never loaded: its track is not there")
	a.is_true(String(pack.last_status).begins_with("MUSIC_PACK failed: request"),
		"(2) a fresh download was tried (got '%s')" % pack.last_status)
	pack.free()
	# This build's own cache is still used.
	var own_body := _pack_body(a, MARKER_NEW)
	var mine = MusicPack.new()
	mine.on_web = true
	mine.track_override.assign([MARKER_NEW])
	var own := FileAccess.open(mine.cache_file(), FileAccess.WRITE)
	own.store_buffer(own_body)
	own.close()
	mine.start()
	a.equals(String(mine.last_status), "MUSIC_PACK loaded 1 tracks", "this build's own cache is loaded")
	a.is_true(FileAccess.file_exists(mine.cache_file()), "...and kept")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mine.cache_file()))
	mine.free()


## Cut, damaged or short-by-Content-Length bodies are not written.
func _whole_body_only(a) -> void:
	var body := _pack_body(a, "res://test_music_pack_key_whole.tres")
	var cut := body.slice(0, body.size() - 24)
	var bad := body.duplicate()
	bad[0] = 0x58  # not GDPC
	var cases := [
		[cut, PackedStringArray(), "a body cut short"],
		[bad, PackedStringArray(), "a body without the pack header"],
		[body.slice(0, 16), PackedStringArray(), "a body shorter than a header"],
	]
	for row in cases:
		var pack = _fresh("user://test_music_pack_key_whole.pck", "res://test_music_pack_key_whole.tres")
		pack._on_download_completed(HTTPRequest.RESULT_SUCCESS, 200, row[1], row[0])
		a.is_true(not FileAccess.file_exists(pack.cache_path), "(1) %s is not written" % row[2])
		a.is_true(String(pack.last_status).begins_with("MUSIC_PACK failed: "), "(1) ...and is a failure (got '%s')" % pack.last_status)
		pack.free()
	# Whole bodies pass: with a matching length, gzip-unpacked with the packed
	# length, and (second review of 83a2d64, 10/12) unpacked by the browser
	# with the packed Content-Length but NO Content-Encoding header in sight
	# (cross-origin, or a proxy/CDN dropping it). A length that differs is
	# logged, never a reason to refuse: the pack's own structure decides.
	for headers in [PackedStringArray(["content-length: %d" % body.size()]),
			PackedStringArray(["Content-Encoding: gzip", "Content-Length: %d" % (body.size() / 3)]),
			PackedStringArray(["Content-Length: %d" % (body.size() / 3)])]:
		var pack = _fresh("user://test_music_pack_key_whole.pck", "res://test_music_pack_key_whole.tres")
		pack._on_download_completed(HTTPRequest.RESULT_SUCCESS, 200, headers, body)
		a.equals(String(pack.last_status), "MUSIC_PACK loaded 1 tracks", "(1) a whole body loads (%s)" % ", ".join(headers))
		a.equals(FileAccess.get_file_as_bytes(pack.cache_path), body, "(1) ...and is cached (%s)" % ", ".join(headers))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pack.cache_path))
		pack.free()
	# The mismatch is said in the console, once, before the pack loads.
	var noted = _fresh("user://test_music_pack_key_whole.pck", "res://test_music_pack_key_whole.tres")
	noted._on_download_completed(HTTPRequest.RESULT_SUCCESS, 200,
		PackedStringArray(["Content-Length: %d" % (body.size() + 100)]), body)
	a.equals(String(noted.length_note), "MUSIC_PACK note: body %d bytes, Content-Length %d (kept: the pack is whole)" % [body.size(), body.size() + 100],
		"(1) a length that differs is only noted")
	a.equals(String(noted.last_status), "MUSIC_PACK loaded 1 tracks", "(1) ...and the pack still loads")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(noted.cache_path))
	noted.free()


## Measured on itch by HP (10/12 17:24, build 98 frame, same-origin fetch):
## music.pck answered 200, content-encoding gzip, content-length 6761035,
## body after the browser unpacked it 8656292 bytes. Whether Godot's web
## HTTPRequest hands content-encoding to GDScript is unchecked, so both must
## load: without the header and with it.
const ITCH_LENGTH := 6761035
const ITCH_BODY := 8656292


func _itch_numbers(a) -> void:
	var marker := "res://test_music_pack_key_itch.tres"
	var body := _pack_body_of_size(a, marker, ITCH_BODY)
	a.equals(body.size(), ITCH_BODY, "setup: a whole pack of exactly %d bytes" % ITCH_BODY)
	for headers in [PackedStringArray(["Content-Length: %d" % ITCH_LENGTH]),
			PackedStringArray(["content-encoding: gzip", "content-length: %d" % ITCH_LENGTH])]:
		var pack = _fresh("user://test_music_pack_key_itch.pck", marker)
		pack._on_download_completed(HTTPRequest.RESULT_SUCCESS, 200, headers, body)
		a.equals(String(pack.last_status), "MUSIC_PACK loaded 1 tracks", "itch: the %d-byte body loads (%s)" % [ITCH_BODY, ", ".join(headers)])
		a.equals(FileAccess.get_file_as_bytes(pack.cache_path).size(), ITCH_BODY, "itch: ...and is cached whole (%s)" % ", ".join(headers))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pack.cache_path))
		pack.free()


## A whole pack of exactly `want` bytes: the marker and a filler file sized
## to make up the rest (the packer pads, so it is measured and adjusted).
func _pack_body_of_size(a, marker: String, want: int) -> PackedByteArray:
	var source := "user://test_music_pack_key_src.tres"
	ResourceSaver.save(Resource.new(), source)
	var filler := "user://test_music_pack_key_filler.bin"
	var pck := "user://test_music_pack_key_sized.pck"
	var filler_size := want - 4096
	var body := PackedByteArray()
	for _try in 6:
		var file := FileAccess.open(filler, FileAccess.WRITE)
		var chunk := PackedByteArray()
		chunk.resize(filler_size)
		file.store_buffer(chunk)
		file.close()
		var packer := PCKPacker.new()
		packer.pck_start(pck)
		packer.add_file(marker, ProjectSettings.globalize_path(source))
		packer.add_file("res://test_music_pack_key_filler.bin", ProjectSettings.globalize_path(filler))
		packer.flush()
		body = FileAccess.get_file_as_bytes(pck)
		if body.size() <= want and body.size() > want - 64:
			break
		filler_size += want - body.size() - 32
	# The packer aligns files to 16 bytes, so the last few bytes are made up
	# with zeros after the directory: still a whole pack (and Godot loads it).
	if body.size() < want:
		body.resize(want)
	for path in [source, filler, pck]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return body


func _fresh(cache: String, wants: String) -> Node:
	var pack = MusicPack.new()
	pack.on_web = true
	pack.cache_path = cache
	pack.track_override.assign([wants])
	if FileAccess.file_exists(cache):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cache))
	return pack


func _pack_body(a, marker: String) -> PackedByteArray:
	var source := "user://test_music_pack_key_src.tres"
	a.equals(ResourceSaver.save(Resource.new(), source), OK, "setup: marker saved")
	var pck := "user://test_music_pack_key_body.pck"
	var packer := PCKPacker.new()
	packer.pck_start(pck)
	packer.add_file(marker, ProjectSettings.globalize_path(source))
	packer.flush()
	var body := FileAccess.get_file_as_bytes(pck)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pck))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
	return body
