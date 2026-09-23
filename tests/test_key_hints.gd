extends RefCounted

## The keycap rows read the hint lines the screens already write. If the
## grammar drifts - a key read as a word, "or" swallowed into an action - a
## screen tells the player to press something that does not exist.

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")


func run(a) -> void:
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
