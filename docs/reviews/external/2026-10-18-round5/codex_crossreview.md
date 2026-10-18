## Review result

I found **one real defect** in the changed `scripts/` code. I did not modify files.

1. **[scripts/presentation/room_lighting.gd:345](C:/Users/minhn/dev/project-forge/scripts/presentation/room_lighting.gd:345)** — Steady Camera does not actually keep alarm lighting still.

   When an alarm is active, `_process()` continues calculating the `throb` from wall-clock time, changes `_night.color`, marks the light map dirty, and re-arms its `SubViewport` every frame. For a player who enabled **STEADY**, the room-wide alarm illumination still pulses; it also defeats the performance pass’s promise that the light map holds one frame unless something genuinely changes.

   Fix: skip the animated alarm-throb block while `steady` is true, leaving the base alarm cast established by `set_alert()` and the constant beacon values written by `_write_steady()`. Add a regression test that, after an alert has rendered once in steady mode, sets the viewport update mode to `UPDATE_DISABLED`, advances another frame, and verifies it stays disabled and `_night.color` is unchanged.

   **Confidence: high.** The code path directly contradicts both the in-code Steady Camera contract and the performance-pass commit description.

I did not find additional serious defects in the requested diff: the new save-restore failure handling, board-close checkpoint, pause-menu input handling, signal wiring lifecycle, and tween cancellation paths are internally consistent on inspection.


