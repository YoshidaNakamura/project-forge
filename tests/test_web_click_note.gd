extends RefCounted

## The web build's first screen says to click the game once (build 69; oss
## backlog item 2: 03 before-i-fade, 05 A Dark Room, 76 Parchment - the
## first click is the one that gives the keys to the game).
##
## On itch the game runs in a frame: the "Run game" click lands on the page,
## and until a click lands inside the frame the keys go nowhere (teardown 85,
## fault 3). The page's second line says so; a visitor who skipped the page
## met a LANGUAGE screen that ignored the keyboard and said nothing. The
## brief: on the web, the first screen (the language picker, a first visit's
## first screen) carries one line saying to click the game once if the keys
## do nothing; off the web it is not there.

const LanguagePickerScript := preload("res://scripts/ui/language_picker.gd")
const SettingsServiceScript := preload("res://scripts/app/settings_service.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var picker = LanguagePickerScript.new()
	a.is_true("on_web" in picker, "The picker knows whether it runs on the web")
	if not "on_web" in picker:
		picker.free()
		return
	picker.on_web = true
	tree.root.add_child(picker)
	# The harness runs before the tree's first frame: a node added now has
	# not had its _ready yet, so it is called here, as the tree would.
	if picker.get_node_or_null("Root") == null:
		picker._ready()
	# Every language the game offers: the panel at its real height (review).
	picker.configure(SettingsServiceScript.LANGUAGES, "en")
	var note := picker.get_node_or_null("Root/WebNote") as Label
	a.is_true(note != null and note.visible, "On the web the first screen carries the click line")
	if note != null:
		a.equals(note.text, picker.tr(picker.WEB_NOTE), "...in the line's own words")
		var panel: Rect2 = picker.panel_rect()
		a.is_true(note.position.y >= panel.end.y, "...under the language panel, clear of its rows")
		a.is_true(note.position.y + note.size.y <= 360.0, "...and on the screen")
	tree.root.remove_child(picker)
	picker.free()

	var desktop = LanguagePickerScript.new()
	desktop.on_web = false
	tree.root.add_child(desktop)
	if desktop.get_node_or_null("Root") == null:
		desktop._ready()
	desktop.configure([{"code": "en", "name": "English"}, {"code": "vi", "name": "Tiếng Việt"}], "en")
	var none := desktop.get_node_or_null("Root/WebNote") as Label
	a.is_true(none == null or not none.visible, "Off the web there is no click line")
	tree.root.remove_child(desktop)
	desktop.free()
