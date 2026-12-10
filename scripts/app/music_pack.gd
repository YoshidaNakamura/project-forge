extends Node

const SettingsService := preload("res://scripts/app/settings_service.gd")

signal ready_to_play

const TRACKS: Array[String] = [
	"res://assets/audio/title_music.ogg",
	"res://assets/audio/intro_music.ogg",
	"res://assets/audio/cargo_music.ogg",
	"res://assets/audio/growth_music.ogg",
	"res://assets/audio/holding_music.ogg",
	"res://assets/audio/finale_music.ogg",
]

## The demo stops on shift one's card, so its pack (preset "Web Demo Music")
## carries shift one's music alone (T5, 10/12): wanting all four there would
## throw the pack away on every visit and leave the demo silent.
## Music areas (10/12): the demo also plays the title's piece and the intro
## tape, so those ride with shift one's.
const DEMO_TRACKS: Array[String] = [
	"res://assets/audio/title_music.ogg",
	"res://assets/audio/intro_music.ogg",
	"res://assets/audio/cargo_music.ogg",
]

var on_web: bool = OS.has_feature("web")
var cache_path := "user://music.pck"
var url := ""

var _http: HTTPRequest = null
var _busy := false
var _ready_emitted := false


## The tracks this build's pack carries: shift one's in the demo, all four
## in the full game.
func tracks() -> Array[String]:
	return DEMO_TRACKS if SettingsService.demo_build() else TRACKS


func needed() -> bool:
	if not on_web:
		return false
	for path in tracks():
		if not ResourceLoader.exists(path):
			return true
	return false


## A browser has already unpacked the gzip response body before Godot receives
## it, so accepting gzip again would unpack the PCK twice and fail the download.
func _new_request() -> HTTPRequest:
	var request := HTTPRequest.new()
	request.timeout = 60.0
	request.download_file = cache_path
	request.accept_gzip = false
	return request


func start() -> void:
	if _busy:
		return
	if not needed():
		call_deferred("_emit_ready_if_possible")
		return
	if FileAccess.file_exists(cache_path) and load_from(cache_path):
		call_deferred("_emit_ready_if_possible")
		return
	var fetch_url := _resolve_url()
	if fetch_url.is_empty():
		_delete_cache()
		return
	_busy = true
	_http = _new_request()
	_http.request_completed.connect(_on_download_completed)
	add_child(_http)
	var error := _http.request(fetch_url)
	if error != OK:
		_finish_download(false)


func load_from(path: String) -> bool:
	ProjectSettings.load_resource_pack(path)
	return _tracks_exist()


func _tracks_exist() -> bool:
	for path in tracks():
		if not ResourceLoader.exists(path):
			return false
	return true


func _resolve_url() -> String:
	if not url.is_empty():
		return url
	if not on_web:
		return ""
	var js_result: Variant = JavaScriptBridge.eval(
		"new URL('music.pck', document.baseURI).href", true
	)
	if js_result == null:
		return ""
	return str(js_result)


func _on_download_completed(
	result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray
) -> void:
	var ok := result == HTTPRequest.RESULT_SUCCESS and response_code == 200
	if ok and FileAccess.file_exists(cache_path):
		ok = load_from(cache_path)
	_finish_download(ok)


func _finish_download(ok: bool) -> void:
	_busy = false
	if _http != null and is_instance_valid(_http):
		_http.queue_free()
	_http = null
	if ok:
		call_deferred("_emit_ready_if_possible")
	else:
		_delete_cache()


func _emit_ready_if_possible() -> void:
	if _ready_emitted:
		return
	if needed() and not _tracks_exist():
		return
	_ready_emitted = true
	ready_to_play.emit()


func _delete_cache() -> void:
	if not FileAccess.file_exists(cache_path):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
