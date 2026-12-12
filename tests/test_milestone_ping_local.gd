extends RefCounted

## A web demo opened from the developer's own machine must not ping
## GoatCounter (Minh 12/12/2026: "Sửa đi"). On 12/12 a local play test of
## build 104 at http://localhost:8763 sent "began" and "intro-skipped" and they
## were counted beside a stranger's. Written by Claude (System Asus) before the
## code. The pings stay on for every other host, itch's frame host included.

const MilestonePing := preload("res://scripts/app/milestone_ping.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")

var _sent: Array = []


func run(a) -> void:
	_which_hosts_are_local(a)
	_local_page_sends_nothing(a)
	_itch_page_still_sends(a)
	_no_host_known_still_sends(a)
	_restore()


func _sender(url: String) -> void:
	_sent.append(url)


func _setup(host: Variant) -> void:
	_sent.clear()
	MilestonePing.reset_for_test()
	MilestonePing.site_for_test = "gsmforge"
	MilestonePing.web_forced = 1
	MilestonePing.sender = Callable(self, "_sender")
	MilestonePing.host_for_test = host
	SettingsService.demo_forced = 1


func _restore() -> void:
	MilestonePing.reset_for_test()
	MilestonePing.site_for_test = null
	MilestonePing.web_forced = -1
	MilestonePing.sender = Callable()
	MilestonePing.host_for_test = null
	SettingsService.demo_forced = -1


func _which_hosts_are_local(a) -> void:
	for host in ["localhost", "LOCALHOST", "127.0.0.1", "127.0.0.53", "[::1]", "::1", "forge.localhost", "0.0.0.0"]:
		a.is_true(MilestonePing.local_host(host), "%s is the developer's own machine" % host)
	for host in ["html-classic.itch.zone", "gsmstudio.itch.io", "itch.io", "notlocalhost.com", "localhost.evil.com", "example.com", "1270.0.0.1", ""]:
		a.is_true(not MilestonePing.local_host(host), "'%s' is not local" % host)


func _local_page_sends_nothing(a) -> void:
	for host in ["localhost", "127.0.0.1", "[::1]"]:
		_setup(host)
		a.is_true(not MilestonePing.enabled(), "Web demo served from %s: pings are off" % host)
		a.is_true(not MilestonePing.note(ProgressService.BEGAN), "BEGAN from %s is not sent" % host)
		a.equals(_sent.size(), 0, "Nothing left the page at %s" % host)


func _itch_page_still_sends(a) -> void:
	_setup("html-classic.itch.zone")
	a.is_true(MilestonePing.enabled(), "Web demo in itch's frame: pings stay on")
	a.is_true(MilestonePing.note(ProgressService.BEGAN), "BEGAN from itch's frame is sent")
	a.equals(_sent.size(), 1, "One ping left the itch page")


## An unknown host (the browser gave nothing back) must not switch the counter
## off: losing strangers' pings is worse than counting one odd page.
func _no_host_known_still_sends(a) -> void:
	_setup("")
	a.is_true(MilestonePing.enabled(), "Empty host: pings stay on")
	a.equals(MilestonePing.page_host(), "", "page_host() gives the test's host back")
	_setup("Html-Classic.Itch.Zone")
	a.equals(MilestonePing.page_host(), "html-classic.itch.zone", "page_host() is lower case")
