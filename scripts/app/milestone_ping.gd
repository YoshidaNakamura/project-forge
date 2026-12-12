extends RefCounted

## Anonymous milestone counts for the web demo (Minh approved 11/12/2026).
## Each milestone the game records sends one GoatCounter pixel request, once
## per page load: the path names the milestone and nothing else, no cookie,
## no code, no player id. Off until SITE holds the GoatCounter site code Minh
## made; never on a desktop build, a non-demo web build or a store build.
## Never from a page served by the developer's own machine.

const SettingsService := preload("res://scripts/app/settings_service.gd")

## The GoatCounter site code (https://<SITE>.goatcounter.com). "" = off.
const SITE := "gsmstudio"
## Not a progress milestone: the feedback form opened in a new tab.
const FORM_OPENED := 8
## Not progress milestones: the player skipped the intro, or first really walked.
const INTRO_SKIPPED := 9
const FIRST_MOVE := 10
## Not progress milestones: the first card really pinned, or the report really opened.
const FIRST_PIN := 11
const REPORT_OPENED := 12
const NAMES := {
	1: "began",
	2: "first-commit",
	3: "board-opened",
	4: "shift1-filed",
	5: "shift2-filed",
	6: "shift3-filed",
	7: "ending",
	8: "form-opened",
	9: "intro-skipped",
	10: "first-move",
	11: "first-pin",
	12: "report-opened",
}

## Tests only. null = use SITE.
static var site_for_test: Variant = null
## Tests only. -1 = ask the engine, 0 = not web, 1 = web.
static var web_forced: int = -1
## Tests only. null = ask the browser.
static var host_for_test: Variant = null
## Tests only. Empty = the browser loads the pixel.
static var sender: Callable = Callable()
static var _sent: Dictionary = {}


static func site() -> String:
	if site_for_test != null:
		return String(site_for_test)
	return SITE


static func is_web() -> bool:
	if web_forced == 0 or web_forced == 1:
		return web_forced == 1
	return OS.has_feature("web")


static func enabled() -> bool:
	return not site().is_empty() and is_web() and SettingsService.demo_build() \
			and not SettingsService.store_build() and not local_host(page_host())


## Lower-cased page hostname. host_for_test when it is set; otherwise
## location.hostname on a real web build. A null answer is "". Desktop
## (including tests that only force web_forced) never calls the bridge.
static func page_host() -> String:
	if host_for_test != null:
		return String(host_for_test).to_lower()
	if not OS.has_feature("web"):
		return ""
	var js_result: Variant = JavaScriptBridge.eval("location.hostname", true)
	if js_result == null:
		return ""
	return String(js_result).to_lower()


## The developer's own machine. Empty is not local, and neither is a
## lookalike such as localhost.evil.com or 1270.0.0.1.
static func local_host(host: String) -> bool:
	var name := host.to_lower()
	if name == "localhost" or name.ends_with(".localhost"):
		return true
	if name == "0.0.0.0" or name == "::1" or name == "[::1]":
		return true
	if not name.begins_with("127."):
		return false
	var parts := name.split(".")
	if parts.size() != 4:
		return false
	for part in parts:
		if part.is_empty() or not part.is_valid_int():
			return false
		var n := int(part)
		if n < 0 or n > 255:
			return false
	return true


static func url_for(milestone: int) -> String:
	if not NAMES.has(milestone) or site().is_empty():
		return ""
	var path := "/forge-demo/m%d-%s" % [milestone, NAMES[milestone]]
	return "https://%s.goatcounter.com/count?p=%s&e=true&rnd=%d" % [site(), path.uri_encode(), randi() % 100000]


## Sends the milestone's pixel unless it went already on this page load.
## True when a request went out.
static func note(milestone: int) -> bool:
	if not enabled() or not NAMES.has(milestone) or _sent.has(milestone):
		return false
	_sent[milestone] = true
	var url := url_for(milestone)
	if sender.is_valid():
		sender.call(url)
	else:
		JavaScriptBridge.eval("(function(u){try{var i=new Image();i.src=u;}catch(e){}})(" + JSON.stringify(url) + ")", true)
	return true


static func reset_for_test() -> void:
	_sent.clear()
