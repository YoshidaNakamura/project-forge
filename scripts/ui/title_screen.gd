extends CanvasLayer

## The first thing a player sees, and the only way back to the beginning.
##
## It earns its place twice. The game autosaves and resumes, which is right for
## a browser build where a tab can be closed mid-shift - but silent resuming
## reads as a bug unless something says "you were here". And a player who
## reaches the end of the run had, before this, no way to start over that did
## not involve clearing site data by hand.
##
## A CanvasLayer rather than a plain Control for two reasons a screenshot made
## obvious: the HUD is itself a CanvasLayer and drew its action counter straight
## across the title, and the room's PointLight2D nodes bled glowing patches
## through the backdrop. Its own layer, above the HUD and out of reach of the
## room's lights, is what a front door actually needs.

const PROMPT_PATH := "Root/PromptLabel"
const NEW_RUN_PROMPT := "ENTER — BEGIN SHIFT ONE"


func configure(resume_label: String) -> void:
	var prompt := get_node_or_null(PROMPT_PATH) as Label
	if prompt == null:
		return
	if resume_label.is_empty():
		prompt.text = NEW_RUN_PROMPT
	else:
		prompt.text = "ENTER — CONTINUE %s\nR — NEW GAME (erases your record)" % resume_label
