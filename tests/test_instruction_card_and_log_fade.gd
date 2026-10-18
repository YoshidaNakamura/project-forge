extends RefCounted

## The shift's one rule is an instruction card: its exact authored words,
## the cost and free cues, and the board keycap all stay explicit.

const DialoguePanel := preload("res://scripts/ui/dialogue_panel.gd")
const ShiftLog := preload("res://scripts/ui/shift_log.gd")
const Story := preload("res://tests/story_lookup.gd")
const UiPalette := preload("res://scripts/ui/ui_palette.gd")


func run(a) -> void:
	_test_shift_rule_card(a)
	_test_log_edge_fades(a)


func _test_shift_rule_card(a) -> void:
	var chapter := Story.load_json("res://content/chapter_1.json")
	var rule := String((chapter.get("briefing", {}) as Dictionary).get("time_rule", "")).replace("{actions}", "6")
	var card: Dictionary = DialoguePanel.instruction_card(rule, false)

	a.equals(String(card.get("plain", "")), rule, "The instruction card keeps every authored rule word")
	a.equals(String(card.get("cost", "")), "COMMIT", "COMMIT is the explicit cost span")
	a.equals(String(card.get("free", "")), "Walking, reading and the case board", "The free actions are the explicit free span")
	a.equals(String(card.get("board_key", "")), "B", "Keyboard instruction card draws the B board keycap")
	var spans: Array = card.get("spans", [])
	a.equals(spans.size(), 2, "The instruction card has exactly its two coloured text spans")
	if spans.size() == 2:
		a.equals((spans[0] as Dictionary).get("color"), UiPalette.COST, "COMMIT uses the cost colour token")
		a.equals((spans[1] as Dictionary).get("color"), UiPalette.FREE, "Free actions use the free colour token")
	var pad: Dictionary = DialoguePanel.instruction_card(rule, true)
	a.equals(String(pad.get("board_key", "")), "Y", "Pad instruction card draws the Y board keycap")


func _test_log_edge_fades(a) -> void:
	var clear := ShiftLog.edge_fades(0.0, 288.0, 288.0)
	a.equals(clear, {"top": false, "bottom": false}, "A fully visible log has no edge fades")
	var above := ShiftLog.edge_fades(48.0, 288.0, 480.0)
	a.equals(above, {"top": true, "bottom": true}, "A middle log view fades both clipped edges")
	var last := ShiftLog.edge_fades(192.0, 288.0, 480.0)
	a.equals(last, {"top": true, "bottom": false}, "The final log view fades only the clipped top edge")
