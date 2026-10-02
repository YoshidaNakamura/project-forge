extends RefCounted

## Every token the interface writes content in reads on its panels (studio
## review round 2, R2-08): at least 4.5:1 against PANEL (WCAG's AA for body
## text). FAINT is for what is disabled or decorative and is not held to it.
## And the room's own marks wear the same tokens (round 3, R3-05): the
## bracket's FREE used to be a cyan of its own, not the one the glint and
## the prompt under it use.

const TargetMarker := preload("res://scripts/presentation/target_marker.gd")
const TimePulse := preload("res://scripts/presentation/time_pulse.gd")
const ChapterCard := preload("res://scripts/ui/chapter_card.gd")
const MainScript := preload("res://scripts/app/main.gd")

const CONTENT := ["INK", "DIM", "HEAD", "OK", "CAUTION", "ALERT", "DANGER", "COST", "FREE"]
const MINIMUM := 4.5


func run(a) -> void:
	var tokens: Dictionary = (load("res://scripts/ui/ui_palette.gd") as Script).get_script_constant_map()
	for token in CONTENT:
		a.is_true(tokens.has(token), "UiPalette has %s" % token)
		if not tokens.has(token):
			continue
		var ratio := _contrast(tokens[token], UiPalette.PANEL)
		a.is_true(ratio >= MINIMUM, "%s reads on PANEL (%.2f:1)" % [token, ratio])
	_test_room_marks_wear_the_tokens(a)
	_test_chapter_card_wears_the_tokens(a)
	_test_toast_waits_for_the_card(a)


## The chapter card (round 3, R3-08): its SHIFT label and rule in the head
## steel, its title in the body ink - the cost's amber is for what spends
## the shift, and a title card spends nothing.
func _test_chapter_card_wears_the_tokens(a) -> void:
	a.equals(ChapterCard.LABEL, UiPalette.HEAD, "The card's label colour is HEAD")
	a.equals(ChapterCard.RULE, UiPalette.HEAD, "Its rule is HEAD")
	a.equals(ChapterCard.TITLE, UiPalette.INK, "Its title is INK")
	var card = ChapterCard.new()
	card.present("SHIFT TWO", "Second Growth", "Who let the trays overrun?")
	var labels: Array = []
	for child in card._root.get_children():
		if child is Label:
			labels.append(child)
	a.is_true(labels.size() >= 3, "The card draws its label, title and question")
	if labels.size() >= 3:
		a.equals((labels[0] as Label).get_theme_color("font_color"), UiPalette.HEAD, "A presented card's SHIFT label is HEAD")
		a.equals((labels[1] as Label).get_theme_color("font_color"), UiPalette.INK, "...its title INK")
		a.equals((labels[2] as Label).get_theme_color("font_color"), UiPalette.DIM, "...its question DIM")
	a.is_true(card._rule != null, "...and it has its rule")
	if card._rule != null:
		var rule: Color = card._rule.color
		a.equals(Color(rule.r, rule.g, rule.b), Color(UiPalette.HEAD.r, UiPalette.HEAD.g, UiPalette.HEAD.b), "...drawn in HEAD")
		a.is_true(not Color(rule.r, rule.g, rule.b).is_equal_approx(Color(UiPalette.COST.r, UiPalette.COST.g, UiPalette.COST.b)), "...never the cost's amber")
	card.free()


## PROGRESS SAVED shows when the card lifts, not under it; where no card goes
## up (the harness) it shows at once, as it did.
func _test_toast_waits_for_the_card(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	var hud := _ToastStubHud.new()
	main.hud = hud
	main.configure_for_test("user://saves_test_toast_%d" % Time.get_ticks_usec())
	main.saves.clear_saves()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	# A card up: the receipt waits for it.
	main._toast_pending = "PROGRESS SAVED"
	a.equals(hud.toasts, [], "With the card up the receipt waits")
	main._on_card_lifted()
	a.equals(hud.toasts, ["PROGRESS SAVED"], "The card lifts and the receipt shows")
	main._on_card_lifted()
	a.equals(hud.toasts, ["PROGRESS SAVED"], "...once")
	# No card (the harness has no live tree): the next shift's receipt shows at once.
	hud.toasts.clear()
	a.is_true(main.advance_to_next_chapter(), "The run advances to shift two")
	a.equals(hud.toasts, ["PROGRESS SAVED"], "Where no card goes up, the receipt shows at once")
	a.equals(main._toast_pending, "", "...and nothing is left waiting")
	main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	tree.root.remove_child(main)
	main.free()


class _ToastStubHud:
	extends RefCounted
	var toasts: Array = []

	func show_toast(text: String) -> void:
		toasts.append(text)

	func show_caption(_text: String) -> void:
		pass


## The bracket and the time pulse are drawn in the interface's words for
## what they mean: the cost's amber, the free cyan, the two steps down.
func _test_room_marks_wear_the_tokens(a) -> void:
	a.equals(TargetMarker.COLORS[TargetMarker.Mode.FREE], UiPalette.FREE, "The bracket's FREE is UiPalette.FREE")
	a.equals(TargetMarker.COLORS[TargetMarker.Mode.COMMIT], UiPalette.COST, "Its COMMIT is the cost's amber")
	a.equals(TargetMarker.COLORS[TargetMarker.Mode.LOCKED], UiPalette.DIM, "LOCKED is DIM")
	a.equals(TargetMarker.COLORS[TargetMarker.Mode.SPENT], UiPalette.FAINT, "SPENT is FAINT")
	a.equals(TimePulse.COLOR, UiPalette.COST, "The time pulse's rings are the cost's amber")


static func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var channels := [c.r, c.g, c.b]
	for i in 3:
		var v: float = channels[i]
		channels[i] = v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
