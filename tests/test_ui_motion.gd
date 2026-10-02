extends RefCounted

## A panel's arrival (UiMotion.pop) never scales it (studio review round 3,
## R3-08): the 0.98 -> 1 scale about the centre drew every panel's pixel text
## off the 2-px grid for its first frames. The arrival is a fade and a rise
## of POP_RISE canvas px in whole steps, ending at the panel's rest. The
## harness has no tree to run the tween in, so the frame function the tween
## drives is stepped here directly, frame by frame.


func run(a) -> void:
	var node := Control.new()
	node.position = Vector2(10, 20)
	var rest := node.position
	a.equals(UiMotion.pop(node), null, "Out of a tree nothing arrives")
	a.equals(node.scale, Vector2.ONE, "...and the scale is one")
	a.equals(node.position, rest, "...and the panel rests where it was placed")

	var last := INF
	for frame in 9:
		var t := float(frame) / 8.0
		UiMotion.pop_step(node, rest, t)
		a.equals(node.scale, Vector2.ONE, "frame %d: scale stays one" % frame)
		a.equals(node.position.x, rest.x, "frame %d: the rise is vertical" % frame)
		var below := node.position.y - rest.y
		a.is_true(is_equal_approx(below, roundf(below)), "frame %d: a whole canvas pixel (%.2f)" % [frame, below])
		a.is_true(below >= 0.0 and below <= UiMotion.POP_RISE, "frame %d: within the rise (%.0f)" % [frame, below])
		a.is_true(below <= last, "frame %d: rising, never dropping back" % frame)
		last = below
	a.equals(node.position, rest, "At the end the panel rests where it was placed")
	a.equals(UiMotion.pop_offset(0.0), UiMotion.POP_RISE, "The rise starts POP_RISE px down")
	a.equals(UiMotion.pop_offset(1.0), 0.0, "...and ends at the rest")
	a.equals(UiMotion.POP_S, 0.12, "...over 0.12 s")
	a.equals(UiMotion.steady, false, "The steady flag is off until Main sets it")

	# A pop cut short (a held line, a ceremony's cover): the panel is put at
	# its rest at once, and nothing of the pop is left on it.
	node.set_meta("pop_rest", rest)
	UiMotion.pop_step(node, rest, 0.0)
	a.equals(node.position, rest + Vector2(0.0, UiMotion.POP_RISE), "Mid-pop the panel stands below its rest")
	UiMotion.settle(node)
	a.equals(node.position, rest, "settle puts it back at its rest")
	a.equals(node.scale, Vector2.ONE, "...at scale one")
	a.is_true(not node.has_meta("pop_rest") and not node.has_meta("pop_tween"), "...with the pop's notes gone")
	UiMotion.settle(node)
	a.equals(node.position, rest, "...and a second settle is harmless")
	node.free()
