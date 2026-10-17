
I'll review the repository, starting with the specified files.
I'll keep investigating the focus files and scenes to pin down real bugs. Let me read the scenes and remaining scripts.
fb7d4d1 Store: the itch draft page now carries this copy, cover and disclosure
65df055 Docs: cont. 103 - round 4 review, honesty pass and sprint, builds 50
5737763 Merge remote-tracking branch 'origin/claude/round4-sprint' into r4-honesty
a0926ec R4-28 follow-up: "towards", in British spelling
78189df R4-22, R4-37, R4-26, R4-38, R4-39: test harness hygiene
1997bc0 R4-20, R4-21, R4-12: save and boot robustness
37af502 R4-05, R4-06, R4-14, R4-15, R4-16, R4-18, R4-34: shift 3 text
6fb4781 R4-07..R4-11: teach the one rule
b9265fe R4-02, R4-04, R4-17, R4-28, R4-27: the board tells the truth
eb8bcb2 R4-13: the settings answer a click
8ac04a4 R4-03: the end of a shift comes in order
36693f0 Honesty pass: say the story and code were written with Claude
5cd9640 Docs: round 4 studio review
8495f5c Docs: cont. 102 - P6 and P7 from the cloud, builds 48
ffac601 P7b: the board counts a card only in a slot its clue names
6af1029 P7a: the sign-off names the first shift that did not hold
a2ec202 P6: both side scenes open together after the chain's last step
be183fc Docs: cont. 101 - night A, the story evaluation, the R4 story pass, cloud routines; builds 47
fb343ad Merge remote-tracking branch 'origin/claude/feedback-outreach'
2b7e5c3 Merge branch 'r4-story-pass'
151b76e R4 story pass: C0-ASH is Command's key in so many words; eight badges for eight lockers
fb98095 Docs: feedback outreach - where to find human readers, ranked, with drafts
145fdea R4 story verify: the "exactly" cut is P5's, as the work order lists it
84d2401 R4 story verify: test_story_fair_play checks Ilyan's "CLASS K-BLACK" too
dc55146 R4 story pass doc: say exactly what test_story_fair_play checks
---DIFFSTAT---
## Code review: `scripts/` — real bugs found

Read-only review; no files were changed. I focused on the six priority files plus the boot/save/input paths that touch them. I found **no crash/null-dereference, no lost-save, and no double-`connect` defects** in those paths (the `is_connected`/`_signals_wired` guards, `wrapi` indexing, and visibility gates all hold). The five issues below are real, ordered by severity.

### 1. Music-bed cross-fade tweens are never cancelled — `scripts/app/main.gd:1569-1577`
`play_threshold_audio()` builds a fresh `create_tween()` on every threshold and keeps no handle to it. A player can commit two actions back-to-back, so two thresholds can fire inside the tween's 0.75 s. Both tweens then write `tension_bed.volume_db`, and the **older** tween's callback (1571-1576) runs after the newer one, assigning its own captured `next_stream` and calling `play()` — so the shift can end with the wrong alarm bed (e.g. the alarm stream resurfacing under lockdown) and the bed restarted from the top. A `_sync_tension_bed()` (`stop()` at 1499) is equally blind to an in-flight tween.
**Fix:** hold `var _tension_tween: Tween`, `if _tension_tween: _tension_tween.kill()` before creating the new one (the pattern `dialogue_panel._end_veil` already uses).
**Confidence: medium.**

### 2. `report.restore` failures are silently ignored — `scripts/report/report_service.gd:54-62` + `scripts/app/main.gd:2618`
`restore()` returns `void` and quietly drops a `submitted_hypothesis` this build no longer defines (line 60-61). `_restore_snapshot` restores `chapter` *first* (flags `report_submitted`, `applied_interactions`) and then ignores the report result — unlike `evidence.restore`/`board.restore` at 2614-2617, which return `false` and trigger the R4-21 "reset to chapter start" fallback. A save from an older build therefore restores into a state where the chapter thinks the report is filed but the report service does not.
**Fix:** make `restore()` return `bool`, and have `_restore_snapshot` treat it like the other two.
**Confidence: medium.**

### 3. The report service is mutated before the commit is validated — `scripts/app/main.gd:2544-2548`
`report.submit()` sets `_submitted_hypothesis` (`report_service.gd:42`) *before* `commit_interaction()` is called. If the commit is refused (`chapter.apply_interaction` → "interaction already applied", which is exactly the state issue 2 can produce), nothing rolls back: no checkpoint is written, no pillar is recorded, and `report_service.submit` (line 37) then refuses every later attempt. `can_submit` doesn't check `_submitted_hypothesis`, so the report bar still arms amber and every ENTER yields the generic refusal at 2275-2281 — the filing is silently consumed for the rest of the session.
**Fix:** call `commit_interaction()` first and only then `report.submit()`, or reset `_submitted_hypothesis` when `accepted` is false.
**Confidence: medium.**

### 4. An uncounted pin still marks the clue "reviewed" — `scripts/ui/case_board.gd:363-365`
`_pin` calls `evidence.mark_reviewed()` before the `counts_in()` test at 366, so a card the board itself declares uncounted (the R4-02 path, 368-370) still removes that clue from `evidence.unreviewed_ids()`. The report is then opened with a shortened "NOT YET READ" list (`main.gd:2259-2260`), under-reporting evidence the player never placed where it counts.
**Fix:** move the `mark_reviewed` call inside the `if counts_in(...)` branch.
**Confidence: low-medium.**

### 5. F3 is dead while paused — `scripts/ui/frame_meter.gd:20/32` (instantiated `main.gd:184-186`)
`FrameMeter` is added as a child of `Main`, which is `PROCESS_MODE_INHERIT` under a pausable scene, so its `_unhandled_input` stops with the tree. The frame readout — the thing the TECH-01 60 fps release gate is checked with — cannot be toggled while the pause/settings menu is up, which is a likely moment to want it (`InputDeviceWatch` at `input_device_watch.gd:14` sets `PROCESS_MODE_ALWAYS` for exactly this reason).
**Fix:** `process_mode = Node.PROCESS_MODE_ALWAYS` in `FrameMeter._ready()`. (Diagnostic-only impact.)
**Confidence: high that it's real, low impact.**

### Notes on candidates I checked and rejected
`hud`'s duty-flash key (`FILE_LINE.substr(4)`) matches `hud_canvas`'s lookup exactly; `checkpoint_service`'s threshold ordering is safe because `content_loader` enforces strictly increasing `at_action`; `focus_order` is never empty, so `case_board`'s direct indexing is safe; `dialogue_panel.dismiss()` leaves `_ceremony`/`_held` set but every `_present`/`present_confirmation` resets them; `case_board`, `report_panel`, `pause_menu` and `final_choice` all gate on `visible`, and the `_is_modal_ui_open()` blind spots (chapter card, credits) are covered by the briefing dialogue / title screen that are up at the same time.

Want me to dig deeper into any of the five (for example trace the exact save/restore sequence for #2), or is this enough to hand to implementation? Note that I'm in Plan mode, so I can't apply the fixes myself — switch agents if you want them implemented.
