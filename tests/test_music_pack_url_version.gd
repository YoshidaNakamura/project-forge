extends RefCounted

## Cross-vendor review of b111e0f (12/12, Copilot CP-MU1, finding 1; Asus
## confirmed by reading music_pack.gd). Written by Claude before the fix.
##
## The web build always fetched the same URL, music.pck beside index.html.
## PACK_KEYS only renamed the local cache file, and load_from() only asks
## whether the tracks exist at their res:// paths, which do not change when
## the music does. So a browser or CDN that still held the old response for
## music.pck would hand a returning player the OLD music, and the game would
## cache it under the NEW key and keep it.
## Fix under test: the request URL carries the pack key, ?v=<key>, so new
## music means a new URL that no cache can answer with the old body.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const MusicPack := preload("res://scripts/app/music_pack.gd")


func run(a) -> void:
	_versioned_url(a)
	_resolve_uses_it(a)
	_key_follows_the_build_kind(a)
	_start_asks_for_the_resolved_url(a)


func _versioned_url(a) -> void:
	var pack: Node = MusicPack.new()
	a.is_true(pack.has_method("versioned_url"),
		"MusicPack has versioned_url(href) to put the pack key on the request URL")
	if not pack.has_method("versioned_url"):
		pack.free()
		return
	var key: String = pack.pack_key()
	a.equals(String(pack.versioned_url("https://html.itch.zone/x/music.pck")),
		"https://html.itch.zone/x/music.pck?v=%s" % key,
		"the key goes on as ?v=<key>")
	a.equals(String(pack.versioned_url("https://h/music.pck?a=1")),
		"https://h/music.pck?a=1&v=%s" % key,
		"a URL that already has a query gets &v=<key>")
	a.equals(String(pack.versioned_url("")), "",
		"no URL stays no URL (the caller reports 'no url')")
	pack.free()


func _resolve_uses_it(a) -> void:
	# _resolve_url needs the browser (JavaScriptBridge), so its wiring is
	# checked in the source: the href it builds must pass through
	# versioned_url before it is returned.
	var src := FileAccess.get_file_as_string("res://scripts/app/music_pack.gd")
	var at := src.find("func _resolve_url")
	a.is_true(at >= 0, "setup: _resolve_url exists")
	if at < 0:
		return
	var end := src.find("\nfunc ", at + 5)
	var body := src.substr(at, (end - at) if end > at else -1)
	a.is_true(body.find("versioned_url(") >= 0,
		"_resolve_url returns the browser's href through versioned_url()")
	a.is_true(body.find("return str(js_result)") < 0,
		"_resolve_url no longer returns the bare href")
	# Copilot CP-T1 (12/12): a fix that calls versioned_url() and throws the
	# answer away, or returns an alias of the bare href, passed the two checks
	# above. So every return in _resolve_url is one of three known lines.
	var allowed := ["return url", "return \"\"", "return versioned_url(_page_href())"]
	var saw_versioned := false
	for line in body.split("\n"):
		var text := String(line).strip_edges()
		if not text.begins_with("return"):
			continue
		a.is_true(allowed.has(text), "_resolve_url returns only known values, not: %s" % text)
		if text == "return versioned_url(_page_href())":
			saw_versioned = true
	a.is_true(saw_versioned, "_resolve_url ends with return versioned_url(_page_href())")


## CP-T1: a key hard-coded for one build kind passed in a run of the other.
func _key_follows_the_build_kind(a) -> void:
	for demo in [1, 0]:
		SettingsService.demo_forced = demo
		var kind := "demo" if demo == 1 else "full"
		var pack: Node = MusicPack.new()
		if pack.has_method("versioned_url"):
			a.equals(String(pack.versioned_url("https://h/music.pck")),
				"https://h/music.pck?v=%s" % String(MusicPack.PACK_KEYS[kind]),
				"the %s build asks for its own key" % kind)
		pack.free()
	SettingsService.demo_forced = -1


## Copilot CP-MU4 (12/12): a start() that fetched _page_href() itself would
## pass everything above and lose ?v= on the real request.
func _start_asks_for_the_resolved_url(a) -> void:
	var src := FileAccess.get_file_as_string("res://scripts/app/music_pack.gd")
	var at := src.find("func start(")
	a.is_true(at >= 0, "setup: start exists")
	if at < 0:
		return
	var end := src.find("\nfunc ", at + 5)
	var body := src.substr(at, (end - at) if end > at else -1)
	a.is_true(body.find("var fetch_url := _resolve_url()") >= 0,
		"start() takes its URL from _resolve_url()")
	a.is_true(body.find("_http.request(fetch_url)") >= 0,
		"start() requests exactly that URL")
	a.equals(src.count(".request("), 1, "music_pack makes one request, the one in start()")
	a.is_true(body.find("_page_href(") < 0, "start() does not read the page href itself")
