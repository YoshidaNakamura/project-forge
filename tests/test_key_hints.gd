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
	_test_cost_tags(a)


## Studio review, UI-01: "!" marks a key that spends the shift, "~" one - or
## a note - that costs nothing; the words take the cost's amber or the free
## cyan, the tags are never drawn, and untagged words keep the row's ink.
func _test_cost_tags(a) -> void:
	var confirm: Array = KeyHintRow.parse("ENTER!  commit    ESC~  back")
	a.equals(confirm[0][0], ["ENTER"], "The tag is not part of the key")
	a.equals(confirm[0][2], "cost", "ENTER! spends the shift")
	a.equals(confirm[1][2], "free", "ESC~ costs nothing")
	a.equals(KeyHintRow.pair_tint(confirm[0], Color.WHITE), UiPalette.COST, "a cost's words are amber")
	a.equals(KeyHintRow.pair_tint(confirm[1], Color.WHITE), UiPalette.FREE, "a free key's words are cyan")
	var note: Array = KeyHintRow.parse("ESC close · ~time holds here")
	a.equals(note[1][0], [], "A tagged note has no keys")
	a.equals(note[1][1], "time holds here", "and its tag is not in its words")
	a.equals(note[1][2], "free", "and it is free")
	a.equals(note[0][2], "", "An untagged pair has no tag")
	# Neutral words are DIM on every screen (R2-08); the row lends its alpha.
	a.equals(KeyHintRow.pair_tint(note[0], Color.WHITE), UiPalette.DIM, "and wears DIM")
	a.equals(KeyHintRow.pair_tint(note[0], Color(1, 1, 1, 0.5)).a, 0.5, "at the row's alpha")
	var either: Array = KeyHintRow.parse("L or ESC~ close")
	a.equals(either[0][0], ["L", "ESC"], "A tag after 'or' still reads the key")
	# The screens that ask for time say so.
	var panel_script = load("res://scripts/ui/dialogue_panel.gd")
	a.equals(KeyHintRow.parse(panel_script.KEY_CONFIRM)[0][2], "cost", "A commit's ENTER is a cost")
	# The sign-off's key row (R3-02): digits are keys too, one per shift.
	var sign_off: Array = KeyHintRow.parse("R new game · 1/2/3~ replay")
	a.equals(sign_off.size(), 2, "The sign-off row is two pairs")
	a.equals(sign_off[0][0], ["R"], "R starts over")
	a.equals(sign_off[0][1], "new game", "...in so many words")
	a.equals(sign_off[1][0], ["1", "2", "3"], "The digits are keycaps")
	a.equals(sign_off[1][2], "free", "and replaying is free")
	var mark: Array = KeyHintRow.parse(panel_script.KEY_CONTINUE)
	a.equals(mark.size(), 1, "The continue mark is one pair")
	a.equals(mark[0][0], ["ENTER"], "ENTER moves a line on")
	a.equals(mark[0][1], "▼", "with the mark for its word")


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
	a.is_true(panel._continue_keys.visible, "A plain line's continue mark is a keycap row")
	a.equals(panel._key_hint.text, panel.KEY_CONTINUE, "KeyHint keeps its words")
	tree.root.remove_child(panel)
	panel.free()
