extends RefCounted

## The web build fetches its music after the title (music.pck, oss backlog
## follow-up 11/11). Headless runs are never "web" and always have the music
## files, so this pins the off-web path: the pack exists, asks for nothing,
## and the music plays exactly as before.

const RoundTrip := preload("res://tests/test_save_round_trip.gd")
const ROOT := "user://test_music_pack"
const TRACKS := [
	"res://assets/audio/title_music.ogg", "res://assets/audio/intro_music.ogg",
	"res://assets/audio/cargo_music.ogg", "res://assets/audio/growth_music.ogg",
	"res://assets/audio/holding_music.ogg", "res://assets/audio/finale_music.ogg",
]


func run(a) -> void:
	var rt = RoundTrip.new()
	var main = rt._boot(a, ROOT)
	if main == null:
		return
	var pack = main.music_pack()
	a.is_true(pack != null, "Main has a music pack node")
	if pack == null:
		rt._cleanup(main)
		return
	a.equals(pack.on_web, false, "configure_for_test keeps the pack off the web")
	a.equals(pack.needed(), false, "off the web nothing is fetched")
	pack.on_web = true
	a.equals(pack.needed(), false, "with all six tracks present nothing is fetched even on the web")
	pack.on_web = false
	for path in TRACKS:
		a.is_true(ResourceLoader.exists(path), "%s is loadable" % path)
	a.equals(pack.load_from("user://no_such_music.pck"), true, "a missing pack file leaves the present tracks loadable")
	main._dismiss_title()
	rt._read_every_line(main)
	a.is_true(main.music_bed != null and main.music_bed.stream != null, "shift one's music is set as before")
	rt._cleanup(main)
