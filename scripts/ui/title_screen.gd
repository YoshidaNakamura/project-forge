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


func _process(_delta: float) -> void:
	if not visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var backdrop := get_node_or_null("Root/Backdrop") as TextureRect
	if backdrop != null:
		backdrop.pivot_offset = backdrop.size / 2.0
		var swell := 1.03 + 0.03 * sin(t * TAU / 36.0)
		backdrop.scale = Vector2(swell, swell)
	var prompt := get_node_or_null(PROMPT_PATH) as Label
	if prompt != null:
		prompt.modulate.a = 0.82 + 0.18 * sin(t * 2.2)


func configure(resume_label: String, summary: Dictionary = {}) -> void:
	var prompt := get_node_or_null(PROMPT_PATH) as Label
	if prompt == null:
		return
	var lines: Array[String] = []
	if resume_label.is_empty():
		lines.append(NEW_RUN_PROMPT)
	else:
		lines.append("ENTER — CONTINUE %s" % resume_label)
		lines.append("R — NEW GAME (erases your record)")
	if bool(summary.get("replay_unlocked", false)):
		var count := int(summary.get("chapter_count", 0))
		var keys := " / ".join(range(1, count + 1).map(func(n): return str(n)))
		lines.append("%s — REPLAY FROM THAT SHIFT" % keys)
	prompt.text = "\n".join(lines)

	# The footer trades its tagline for the tally once there is one - the
	# count is what tells a finished player there is more here than they saw.
	var footer := get_node_or_null("Root/FooterLabel") as Label
	if footer != null and bool(summary.get("replay_unlocked", false)):
		footer.text = "ENDINGS FOUND  %d of %d" % [
			int(summary.get("endings_found", 0)), int(summary.get("endings_total", 0)),
		]
