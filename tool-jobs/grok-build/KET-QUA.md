# GB-MP1 result

m11 `first-pin` and m12 `report-opened` are wired. Milestones 1-10 were not renumbered or renamed. No file under `tests/` was edited. No save data, ProgressService milestone, or achievement was touched.

## Files changed

- `scripts/app/milestone_ping.gd`
  - Line 19: one-line comment, same kind as the intro and first-move lines.
  - Lines 20-21: `const FIRST_PIN := 11` and `const REPORT_OPENED := 12`.
  - Lines 33-34: `11: "first-pin"` and `12: "report-opened"` in `NAMES`.
- `scripts/ui/case_board.gd`
  - Line 37: preload `MilestonePing`.
  - Lines 548-549: after `place_node` has returned true, `MilestonePing.note(MilestonePing.FIRST_PIN)`.
- `scripts/app/main.gd`
  - Lines 3552-3553: after `_open_report`'s two early returns, `MilestonePing.note(MilestonePing.REPORT_OPENED)`.

## Where each ping is sent, and why there

`FIRST_PIN` is sent only in `case_board._pin`, on the line after `place_node` succeeds (line 549). That is the player's pin: ENTER (`_unhandled_input` -> `_accept_current`) and a click (`_take_click` -> `_accept_current`) both come through `_pin`. The note sits after the refusal `return`, and before the counted / uncounted split, so a card the slot accepts still pings when it does not count toward the gate. `note()` already sends each milestone once per page load, so a later pin in the same load does not send again.

`REPORT_OPENED` is sent in `main._open_report` at line 3553, immediately after the returns for a missing report UI (lines 3548-3549) and for dialogue still visible (lines 3550-3551). Past those two gates the function always shows the report. The board's report tab is the only caller (`report_requested` connected to `_open_report`).

## Paths checked that do not ping

- Refused pin: `_pin` emits `pin_refused` and returns at lines 546-547, before the note. `main._on_pin_refused` (line 3861) only increments `_refused_pins`.
- Load: `main._restore_snapshot` (line 4329) calls `board.restore` (line 4333). `case_board_state.restore` writes the saved placements itself and does not call `place_node` or `_pin`.
- Rebuild / reopen: showing the board (`_notification`, lines 82-85) clears the refused line and `_refresh()` redraws from the snapshot. It does not call `_pin`.
- Unpin: `_accept_current` (lines 512-515) calls `remove_node` when the card is already on the slot, and does not call `_pin`.
- A link: `add_relation` (lines 524-529) emits `board_changed` and does not call `_pin`. The ping is not on `board_changed`, because that signal also fires for an unpin and a link.
- Blocked report: no report UI, or dialogue visible, returns before line 3553. A filing the report refuses goes through `_on_report_requested`, which does not send `REPORT_OPENED`.

## Checks

Godot is not on this machine (no `godot` binary; only a desktop icon under `/usr/share/icons`). `tests/test_milestone_ping_board.gd` was NOT RUN.

A source check of the same strings that test looks for did pass: `FIRST_PIN` is 11, `REPORT_OPENED` is 12, `NAMES` has `first-pin` and `report-opened`, `case_board.gd` contains `MilestonePing.FIRST_PIN`, `main.gd` contains `MilestonePing.REPORT_OPENED`, and that `FIRST_PIN` call is not before `pin_refused.emit()` in `_pin`. That is not the Godot suite. The suite's boot of the real main (`_report_behaviour`) was not run.
