extends Node

const SettingsService := preload("res://scripts/app/settings_service.gd")

signal ready_to_play

const TRACKS: Array[String] = [
	"res://assets/audio/cargo_music.ogg",
	"res://assets/audio/growth_music.ogg",
	"res://assets/audio/holding_music.ogg",
	"res://assets/audio/finale_music.ogg",
]

## The demo stops on shift one's card, so its pack (preset "Web Demo Music")
## carries shift one's music alone (T5, 10/12): wanting all four there would
## throw the pack away on every visit and leave the demo silent.
const DEMO_TRACKS: Array[String] = [
	"res://assets/audio/cargo_music.ogg",
]

## The cache file is named by the music it holds (review of 09c508c, 10/12):
## a fixed name kept a returning player on an older build's pack forever
## once new music shipped at the same paths. Each key is the first 12 hex of
## the md5 of the tracks' own md5s, one per line, in tracks() order; a test
## (test_music_pack_cache_key) fails, naming the new key, when the music
## changes and this does not.
const PACK_KEYS := {
	"demo": "090f0e42578a",
	"full": "eb25d3352b6c",
}
const CACHE_PREFIX := "music"

var on_web: bool = OS.has_feature("web")
## The harness names its own cache file; the game leaves it empty and uses
## cache_file(), named by the music's key.
var cache_path := ""
var url := ""

## The harness names the tracks to want instead (the real ones always exist
## off the web). Empty in the game.
var track_override: Array[String] = []
## The last MUSIC_PACK line printed to the console (and the browser's).
var last_status := ""
## The last "body and Content-Length differ" note, "" when they agreed.
var length_note := ""

var _http: HTTPRequest = null
var _busy := false
var _ready_emitted := false


## The tracks this build's pack carries: shift one's in the demo, all four
## in the full game.
func tracks() -> Array[String]:
	if not track_override.is_empty():
		return track_override
	return DEMO_TRACKS if SettingsService.demo_build() else TRACKS


func pack_key() -> String:
	return String(PACK_KEYS["demo" if SettingsService.demo_build() else "full"])


func cache_file() -> String:
	if not cache_path.is_empty():
		return cache_path
	return "user://%s-%s.pck" % [CACHE_PREFIX, pack_key()]


func needed() -> bool:
	if not on_web:
		return false
	for path in tracks():
		if not ResourceLoader.exists(path):
			return true
	return false


## A browser has already unpacked the gzip response body before Godot receives
## it, so accepting gzip again would unpack the PCK twice and fail the download.
## No download_file: in Chromium the web HTTPRequest answered 200 and wrote
## no file (HP, 10/12: build 98 had no music). The body comes back in memory
## and _on_download_completed writes it to the cache itself.
func _new_request() -> HTTPRequest:
	var request := HTTPRequest.new()
	request.timeout = 60.0
	request.download_file = ""
	request.accept_gzip = false
	return request


func start() -> void:
	if _busy:
		return
	if not needed():
		call_deferred("_emit_ready_if_possible")
		return
	_drop_other_caches()
	if FileAccess.file_exists(cache_file()) and load_from(cache_file()):
		_say("MUSIC_PACK loaded %d tracks" % tracks().size())
		call_deferred("_emit_ready_if_possible")
		return
	var fetch_url := _resolve_url()
	if fetch_url.is_empty():
		_delete_cache()
		_say("MUSIC_PACK failed: no url")
		return
	if not is_inside_tree():
		_finish_download(false, "request not sent: not in the tree")
		return
	_busy = true
	_http = _new_request()
	_http.request_completed.connect(_on_download_completed)
	add_child(_http)
	var error := _http.request(fetch_url)
	if error != OK:
		_finish_download(false, "request error %d" % error)


func load_from(path: String) -> bool:
	ProjectSettings.load_resource_pack(path)
	return _tracks_exist()


func _tracks_exist() -> bool:
	for path in tracks():
		if not ResourceLoader.exists(path):
			return false
	return true


## A browser or CDN can still hold the old body for the same music.pck URL.
## The pack key on the request makes new music a new URL, so that cache
## cannot answer it. An empty href stays empty (the caller reports "no url").
func versioned_url(href: String) -> String:
	if href.is_empty():
		return ""
	var sep := "&" if href.contains("?") else "?"
	return "%s%sv=%s" % [href, sep, pack_key()]


func _resolve_url() -> String:
	if not url.is_empty():
		return url
	if not on_web:
		return ""
	return versioned_url(_page_href())


## The answer is a URL string read as before.
func _page_href() -> String:
	var js_result: Variant = JavaScriptBridge.eval(
		"new URL('music.pck', document.baseURI).href", true
	)
	if js_result == null:
		return ""
	return str(js_result)


## A success is a pack that loads with its tracks, and nothing less: a 200
## with no body and no file used to count as one, silently, and the web build
## played no music. The body the server sent now is written over any cache
## left from an earlier visit (that one did not load, or start() would not
## have fetched).
func _on_download_completed(
	result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray
) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_finish_download(false, "result %d, code %d" % [result, response_code])
		return
	if body.size() > 0:
		var broken := _body_problem(body, _headers)
		if not broken.is_empty():
			_finish_download(false, broken)
			return
		var file := FileAccess.open(cache_file(), FileAccess.WRITE)
		if file == null:
			_finish_download(false, "cannot write %s (%d)" % [cache_file(), FileAccess.get_open_error()])
			return
		file.store_buffer(body)
		file.close()
	if not FileAccess.file_exists(cache_file()):
		_finish_download(false, "empty body, no file")
		return
	if not load_from(cache_file()):
		_finish_download(false, "pack has not the tracks (%d bytes)" % body.size())
		return
	_finish_download(true)


func _finish_download(ok: bool, why := "") -> void:
	_busy = false
	if _http != null and is_instance_valid(_http):
		_http.queue_free()
	_http = null
	if ok:
		_say("MUSIC_PACK loaded %d tracks" % tracks().size())
		call_deferred("_emit_ready_if_possible")
	else:
		_say("MUSIC_PACK failed: " + why)
		_delete_cache()


## Why a body is not a whole pack, or "" when it is (review of 09c508c): a
## body cut short with result SUCCESS was cached, and Godot can hang loading
## a pack whose directory lies past its end. A whole pack starts GDPC, its
## directory and every file lie inside the body, and an unencoded body is as
## Content-Length is only compared to note a difference: a gzip body arrives
## unpacked by the browser, and the browser may hide that it was gzip.
func _body_problem(body: PackedByteArray, headers: PackedStringArray) -> String:
	var encoded := false
	var length := -1
	for header in headers:
		var parts := String(header).split(":", true, 1)
		if parts.size() < 2:
			continue
		var name := parts[0].strip_edges().to_lower()
		if name == "content-encoding" and parts[1].strip_edges().to_lower() != "identity":
			encoded = true
		elif name == "content-length" and parts[1].strip_edges().is_valid_int():
			length = parts[1].strip_edges().to_int()
	# A length that differs is only noted (second review of 83a2d64, and HP
	# on itch 10/12: content-length 6761035 for an 8656292-byte unpacked body,
	# with content-encoding gzip that the web HTTPRequest may not show us).
	# Refusing on it would leave the web build silent again; the pack's own
	# structure below decides.
	length_note = ""
	if not encoded and length >= 0 and length != body.size():
		length_note = "MUSIC_PACK note: body %d bytes, Content-Length %d (kept: the pack is whole)" % [body.size(), length]
	if body.size() < 40 or body.slice(0, 4).get_string_from_ascii() != "GDPC":
		return "body is not a pack (%d bytes)" % body.size()
	var version := body.decode_u32(4)
	if version < 2 or version > 4:
		return "pack format %d" % version
	var flags := body.decode_u32(20)
	if flags & 1:
		return "pack directory encrypted"
	var file_base := body.decode_u64(24)
	var at := 32 + 16 * 4
	if version >= 3:
		at = body.decode_u64(32)
	if at < 0 or at + 4 > body.size():
		return "pack directory past the end (%d of %d bytes)" % [at, body.size()]
	var count := body.decode_u32(at)
	at += 4
	var base := file_base if flags & 2 else 0
	for _i in count:
		if at + 4 > body.size():
			return "pack directory cut short"
		var name_length := body.decode_u32(at)
		at += 4 + name_length
		if at + 16 + 16 + 4 > body.size():
			return "pack directory cut short"
		var offset := body.decode_u64(at)
		var size := body.decode_u64(at + 8)
		at += 16 + 16 + 4
		if offset < 0 or size < 0 or base + offset + size > body.size():
			return "pack file past the end"
	if not length_note.is_empty():
		print(length_note)
	return ""


## Every cache file but this build's own is from an older build's music.
func _drop_other_caches() -> void:
	if not cache_path.is_empty():
		return
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	var own := cache_file().get_file()
	for name in dir.get_files():
		if name.begins_with(CACHE_PREFIX) and name.ends_with(".pck") and name != own:
			dir.remove(name)


## One fixed line, so a real browser's console shows whether the music came.
func _say(line: String) -> void:
	last_status = line
	print(line)


func _emit_ready_if_possible() -> void:
	if _ready_emitted:
		return
	if needed() and not _tracks_exist():
		return
	_ready_emitted = true
	ready_to_play.emit()


func _delete_cache() -> void:
	if not FileAccess.file_exists(cache_file()):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_file()))
