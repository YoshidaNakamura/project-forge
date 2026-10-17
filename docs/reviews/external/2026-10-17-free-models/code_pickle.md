
Let me review the codebase for real bugs only. I'll focus on crashes/null access, unsaved/restored state, double signal connections, input while paused/behind panels, timers/tweens left running, and web-export issues.
✗ Grep "Timer.new\|create_tween\|tween.*kill\|disconnect\|queue_free\|free()" failed
Error: Search path does not exist: scripts/app/main.gd | head -40
1257:		var jolt := camera.create_tween()
1263:	var tween := room.create_tween()
1569:	var tween := create_tween()
2782:	var tween := shade.create_tween()
2785:	tween.tween_callback(shade.queue_free)
2794:		child.queue_free()
2865:		life.free()
123:var _signals_wired := false
600:	if _signals_wired:
I've reviewed the codebase focusing on real bugs (crashes/null access, state save/restore issues, signal issues, input while paused/behind panels, timers/tweens left running, web-export pitfalls). Here are the concrete findings: 

## Findings

### 1. Transcript not bounded on restore
- **File/line:** scripts/app/main.gd:2621-2622 (`_restore_snapshot`)
- **What goes wrong for a player:** When loading a save with a transcript longer than `TRANSCRIPT_LIMIT` (200 lines), the code copies it as-is without truncation. This violates the stated contract ("bounded, saved in the checkpoint") and allows an oversized transcript to remain in memory; if many lines were saved (e.g. from a different build or manipulated save), it consumes extra memory and the enforced limit only takes effect on future log writes.
- **Fix:** After setting `_transcript = remembered.duplicate(true)`, truncate from the front while over limit: `while _transcript.size() > TRANSCRIPT_LIMIT: _transcript.pop_front()`
- **Confidence:** high

### 2. Tweens can operate on freed nodes (room/camera punch)
- **File/line:** scripts/app/main.gd:1246-1267 (`_punch`), also 1263-1267 (room tween)
- **What goes wrong for a player:** The validity check guards `room`/camera at the start, but if either is freed before the tween completes (e.g. chapter advance, scene reload, or room respawn during the 0.3s/0.7s tween), Godot will attempt to set `position`/`jolt` on a freed instance, causing runtime errors. This can lead to crashes or error spam during rapid transitions.
- **Fix:** Either check `is_instance_valid(...)` inside tween callbacks/methods, or kill the tween when the node is freed (connect `tree_exited` or verify validity). Alternatively, store the tween and cancel it in `_spawn_room()`/on teardown, or avoid creating long-lived tweens on nodes that may be freed.
- **Confidence:** medium

### 3. Room fade-in tween can target freed shade/room
- **File/line:** scripts/app/main.gd:2766-2786 (`_fade_in_room`)
- **What goes wrong for a player:** A new room is spawned and this creates a tween on a `ColorRect` child (`shade`) with 0.8s duration. If the room is freed or replaced before completion (scene reload, chapter advance mid-fade), the tween operates on a freed `shade` (child of room) leading to runtime errors.
- **Fix:** Store the tween reference, check validity in the tween method/callback, or kill it on room teardown. Also consider not starting the fade if the node tree is exiting.
- **Confidence:** medium

### 4. Dialogue panel tweens may outlive panel
- **File/line:** scripts/ui/dialogue_panel.gd:577-585 (`_step_in_veil`), 319-345 (`_begin_hold`/`_cancel_hold`)
- **What goes wrong for a player:** `_veil_tween` and `_hold_tween` are killed when replaced or on dismissal, but if the panel is freed mid-tween (scene change) without dismissal, the tween continues targeting `_veil` (a child node) which becomes freed. This can cause runtime errors during transitions.
- **Fix:** In `_exit_tree()` (or when panel is being freed), kill active tweens (`_veil_tween` and `_hold_tween` if valid). Also guard callbacks against freed nodes.
- **Confidence:** medium

### 5. Restore path doesn't enforce pillar array shape beyond type checks
- **File/line:** scripts/save/checkpoint_service.gd:214-224 (pillar validation) and scripts/app/main.gd:2619-2622 (restore)
- **What goes wrong for a player:** Checkpoint validation only checks pillars are arrays of dicts with string fields (`chapter_id`, `hypothesis`), but doesn't validate `label`, `is_canonical`, or other expected fields. On restore, we just copy; if a save has unexpected types, later code that reads `pillar.get("label", ...)` or `bool(pillar.get("is_canonical", false))` may behave unexpectedly. More directly, corrupted/hand-edited saves could introduce inconsistent pillar data that flows into ending resolution.
- **Fix:** Tighten validation in `CheckpointService.validate()` to also validate `pillars[*].label` is String and `pillars[*].is_canonical` is bool (or coerceable), and/or defensively sanitize on restore in `Main._restore_snapshot()`.
- **Confidence:** medium

### 6. Player signal connections rely on node identity after room spawn
- **File/line:** scripts/app/main.gd:2898-2907 (`_wire_player`), 2809 (called from spawn)
- **What goes wrong for a player:** When a new room spawns, we free old children and instantiate a new room with a new Player. We reconnect signals to the new Player if not already connected. This is correct as written. However, if `_wire_player()` is ever called when the old Player still exists but is about to be freed, or if the new Player isn't fully ready, connections could be missed. Also, the old Player's connections to Main (if any existed from prior wiring) are fine - Godot cleans up connections to freed instances. The current guard `is_connected` checks the current Player instance only. This is safe in normal flow; the main risk is if boot logic changes to spawn rooms without going through the expected teardown.
- **Observation (not a direct bug):** The code already documents this case. No immediate fix needed; behavior is correct for the game's flow.
- **Confidence:** low

### 7. Display/fullscreen keys always active (correct for pause)
- **File/line:** scripts/app/main.gd:723-735 (`DisplayKeys._input`)
- **Note:** `DisplayKeys` runs with `PROCESS_MODE_ALWAYS` and is added in boot. This correctly allows F11/ALT+ENTER to toggle fullscreen even when the game is paused or modals are up. This is the intended behavior and not a bug - just confirming it's handled properly for input while paused.
- **Confidence:** high (correct behavior)

## Summary
The most concrete real issues are **#1 (transcript truncation on restore)** which can lead to state not matching the bounded contract, and **#2-#4** (tweens operating on freed nodes) which can cause runtime errors during scene transitions. The others are defensive hardening opportunities rather than immediate crash risks in normal play.
