extends RefCounted

## The web build's music arrives (Minh on the itch page, 19/11: no music).
## itch serves music.pck with Content-Encoding: gzip. The browser has already
## unpacked the body when Godot gets it; an HTTPRequest that also unpacks
## fails (stream_peer_gzip.cpp:117) and the pack is thrown away.
##
## The brief: music_pack.gd builds its request in _new_request(): accept_gzip
## off, the 60 s timeout and the cache file as before; start() uses it.

const Pack := preload("res://scripts/app/music_pack.gd")


func run(a) -> void:
	var names: Array = []
	for method in (Pack as Script).get_script_method_list():
		names.append(String(method.get("name", "")))
	a.is_true(names.has("_new_request"), "The pack builds its request in _new_request")
	if not names.has("_new_request"):
		return
	var pack = Pack.new()
	pack.cache_path = "user://test_no_second_unzip.pck"
	var request: Variant = pack.call("_new_request")
	a.is_true(request is HTTPRequest, "_new_request gives an HTTPRequest")
	if request is HTTPRequest:
		a.equals(request.accept_gzip, false, "The request leaves the body as the browser hands it over (accept_gzip off)")
		# 10/12: the spec changed. Chromium answered 200 and wrote no download_file,
		# so the request keeps the body and the pack writes the cache file
		# (tests/test_music_pack_body_to_cache.gd).
		a.equals(request.download_file, "", "...and keeps the body in memory (the pack writes the cache file)")
		a.is_true(absf(float(request.timeout) - 60.0) < 0.001, "...with the 60 s timeout")
		if request.get_parent() != null:
			request.get_parent().remove_child(request)
		request.free()
	pack.free()
	var src := FileAccess.get_file_as_string("res://scripts/app/music_pack.gd")
	a.equals(src.count("HTTPRequest.new()"), 1, "Only _new_request makes an HTTPRequest")
	a.is_true(src.count("_new_request()") >= 2, "start() asks _new_request for it")
