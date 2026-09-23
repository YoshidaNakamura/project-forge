extends RefCounted

## The keycap rows read the hint lines the screens already write. If the
## grammar drifts - a key read as a word, "or" swallowed into an action - a
## screen tells the player to press something that does not exist.

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")


func run(a) -> void:
	_test_confirmation(a)
	var board: Array = KeyHintRow.parse(
		"LEFT/RIGHT tab · UP/DOWN evidence · ENTER pin or unpin · ESC close · time holds here"
	)
	a.equals(board.size(), 5, "The board hint has five segments")
	a.equals(board[0][0], ["LEFT", "RIGHT"], "LEFT/RIGHT is two arrow keys")
	a.equals(board[0][1], "tab", "and they move between tabs")
	a.equals(board[2][0], ["ENTER"], "ENTER is the pin key")
	a.equals(board[2][1], "pin or unpin", "an 'or' between words stays in the action")
	a.equals(board[4][0], [], "A segment with no keys is a note")
	a.equals(board[4][1], "time holds here", "and keeps its words")

	var log_hint: Array = KeyHintRow.parse("UP / DOWN scroll · L or ESC close · reading is free")
	a.equals(log_hint[0][0], ["UP", "DOWN"], "Spaced 'UP / DOWN' is still two keys")
	a.equals(log_hint[1][0], ["L", "ESC"], "'L or ESC' offers either key")
	a.equals(log_hint[1][1], "close", "and what they do")

	var choice: Array = KeyHintRow.parse("LEFT / RIGHT to consider   ENTER to commit")
	a.equals(choice.size(), 2, "A run of spaces separates segments too")
	a.equals(choice[0][1], "consider", "A leading 'to' is dropped from the action")
	a.equals(choice[1][0], ["ENTER"], "ENTER commits the choice")


## A commit's question: its keys as keycaps and its price as a gauge, both
## only while it is asked; a plain line wears neither.
func _test_confirmation(a) -> void:
	var confirm: Array = KeyHintRow.parse("ENTER  commit    ESC  back")
	a.equals(confirm.size(), 2, "The confirmation line is two keys")
	a.equals(confirm[0][0], ["ENTER"], "ENTER commits")
	a.equals(confirm[1][0], ["ESC"], "ESC backs out")
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.present_confirmation({"prompt": "Log it?", "confirmation": "COMMIT - TIME ADVANCES",
		"spent": 1, "budget": 7})
	a.is_true(panel._confirm_keys.visible, "A commit's question shows its keys as keycaps")
	a.is_true(panel._cost_preview.visible, "and what it costs")
	a.equals(panel._key_hint.text, InputGlyphs.line(panel.KEY_CONFIRM), "KeyHint keeps the words")
	panel.present_confirmation({"prompt": "Log it?", "confirmation": "COMMIT - TIME ADVANCES"})
	a.is_true(not panel._cost_preview.visible, "No count given, no gauge drawn")
	panel.present("SHIFT LOG", "A plain line.")
	a.is_true(not panel._confirm_keys.visible and not panel._cost_preview.visible,
		"A plain line wears neither")
	tree.root.remove_child(panel)
	panel.free()
