extends RefCounted

## The commit's question is read whole (fault sweep 11/11: a slow reader on
## the web build 73, in Vietnamese; then measured in every language).
##
## A COMMIT spends one of the shift's actions for good, and its plate asks
## the question on one 284 px line. Longer questions lost their end under the
## plate - "Reconcile container BIO-6: accept its transfer line into your"
## with "shift log?" cut, in English; a third of the sentence in French - and
## in the languages whose key words are longer the ENTER keycap stood on the
## end of the cost line ("còn 1/7 sau đ[ENTER]"). 218 of 648 plates
## (9 languages x every question x 3 text sizes) had one fault or both.
## The brief: every question shows whole inside its plate, the cost line ends
## before the keys begin, the plate stays on screen, and a question that
## already fits keeps the plate it has.

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const DialoguePanel := preload("res://scripts/ui/dialogue_panel.gd")
const CODES := ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const SCALES := [1.0, 1.25, 1.5]
const SCREEN := Rect2(0, 0, 640, 360)


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var list: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://content/chapters.json")) as Dictionary).get("chapters", [])
	a.is_true(list.size() >= 3, "The chapter list names the three shifts")
	var packed: PackedScene = load("res://scenes/ui/dialogue_panel.tscn")
	var seen := 0
	var bad := 0
	var faults: Array[String] = []
	for code in CODES:
		TranslationServer.set_locale(code)
		var panel = packed.instantiate()
		tree.root.add_child(panel)
		for path in list:
			var loaded: Dictionary = ContentLoader.load_chapter(String(path), code)
			if not loaded.get("ok", false):
				faults.append("%s %s did not load" % [code, path])
				continue
			var content: Dictionary = loaded["value"]
			var budget := int(content.get("action_budget", 7))
			for it in content.get("interactions", []):
				var data: Dictionary = it
				if String(data.get("prompt", "")).is_empty() or String(data.get("confirmation", "")).is_empty():
					continue
				for scale in SCALES:
					panel.set_text_scale(scale)
					var priced: Dictionary = data.duplicate()
					priced["spent"] = budget - 1
					priced["budget"] = budget
					panel.present_confirmation(priced)
					seen += 1
					var tag := "%s %s %s at %d%%" % [code, String(path).get_file(), String(data.get("id", "")), int(scale * 100.0)]
					var found := _faults(panel, budget)
					if not found.is_empty():
						bad += 1
					for fault in found:
						faults.append("%s: %s" % [tag, fault])
		tree.root.remove_child(panel)
		panel.free()
	TranslationServer.set_locale("en")
	a.is_true(seen >= 600, "Every commit question was laid out in every language at every text size (%d)" % seen)
	a.equals(bad, 0, "Every commit plate shows its question whole, clear of the keys, on screen (%d of %d do not)" % [bad, seen])
	# The first of them by name, so a failure says where to look.
	for i in mini(12, faults.size()):
		a.is_true(false, faults[i])
	_test_a_question_that_fits_keeps_its_plate(a)


## What is wrong with the plate as it stands now; empty when nothing is.
func _faults(panel, budget: int) -> Array[String]:
	var out: Array[String] = []
	var body: RichTextLabel = panel.body_label
	var plate: Rect2 = (panel._backdrop as Control).get_rect()
	var keys: Rect2 = (panel._key_hint as Control).get_rect()
	var cost: Rect2 = (panel._cost_preview as Control).get_rect()
	var font: Font = body.get_theme_font("normal_font")
	var size: int = body.get_theme_font_size("normal_font_size")
	# The question: every line of it inside the label, the label inside the
	# plate, and its last line above the row the cost and the keys share.
	var need_w := font.get_string_size(body.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var need_h: float = DialoguePanel.lines_height(font, body.text, size, body.size.x)
	if need_h > body.size.y + 0.5:
		out.append("the question needs %.0f px of height in a %.0f px box (its line is %.0f px wide in %.0f)" % [
			need_h, body.size.y, need_w, body.size.x])
	if not plate.grow(1.0).encloses(body.get_rect()):
		out.append("the question's box %s leaves the plate %s" % [body.get_rect(), plate])
	if body.position.y + need_h > keys.position.y + 2.0:
		out.append("the question's last line (ends y %.0f) runs into the keys' row (y %.0f)" % [
			body.position.y + need_h, keys.position.y])
	# The cost line: the gauge and "n/m after this", drawn from the cost
	# row's left edge at 12 px (dialogue_panel._draw_cost), ends before the
	# keys begin.
	var cost_font: Font = font
	var words := String(TranslationServer.translate("%d/%d after this")) % [budget, budget]
	var cost_end := cost.position.x + budget * (DialoguePanel.GAUGE_W + DialoguePanel.GAUGE_GAP) + 6.0 \
		+ cost_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	if cost_end + 4.0 > keys.position.x:
		out.append("the cost line ends at x %.0f and the keys begin at x %.0f" % [cost_end, keys.position.x])
	if absf(cost.position.y - keys.position.y) > 6.0:
		out.append("the cost line (y %.0f) and the keys (y %.0f) are no longer one row" % [cost.position.y, keys.position.y])
	# The plate: on screen, low on it, and holding its keys.
	if not SCREEN.grow(-2.0).encloses(plate):
		out.append("the plate %s leaves the screen" % plate)
	if plate.position.y < 200.0 or plate.end.y > 352.0:
		out.append("the plate %s is not in the lower band (y 200 to 352)" % plate)
	if not plate.grow(1.0).encloses(keys):
		out.append("the keys %s leave the plate %s" % [keys, plate])
	var chip: Rect2 = panel.confirm_chip_rect()
	if not chip.has_area() or not plate.grow(1.0).encloses(chip):
		out.append("the ENTER chip %s is not inside the plate %s" % [chip, plate])
	if absf(panel.box_top() - plate.position.y) > 0.5:
		out.append("box_top() %.0f is not the plate's top %.0f" % [panel.box_top(), plate.position.y])
	var tab: Rect2 = (panel.speaker_label as Control).get_rect()
	if tab.position.y < 0.0 or tab.end.y > plate.position.y + 3.0 or tab.position.x < plate.position.x:
		out.append("the tab %s does not sit on the plate's top edge %s" % [tab, plate])
	return out


## A short question in English at 100% is laid out as it always was.
func _test_a_question_that_fits_keeps_its_plate(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	TranslationServer.set_locale("en")
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.set_text_scale(1.0)
	panel.present_confirmation({
		"confirmation": "COMMIT — TIME ADVANCES",
		"prompt": "Ask Mara about the boot prints inside C-17?",
		"spent": 2, "budget": 7,
	})
	a.equals((panel._backdrop as Control).get_rect(), Rect2(170, 278, 300, 44), "A question that fits keeps the 300 x 44 plate where it was")
	a.equals((panel.body_label as Control).get_rect(), Rect2(178, 284, 284, 16), "and its line where it was")
	a.equals((panel._key_hint as Control).get_rect(), Rect2(328, 300, 134, 14), "and its keys where they were")
	a.equals(panel.confirm_chip_rect(), Rect2(328, 300, 70, 14), "and its ENTER chip where it was")
	tree.root.remove_child(panel)
	panel.free()
