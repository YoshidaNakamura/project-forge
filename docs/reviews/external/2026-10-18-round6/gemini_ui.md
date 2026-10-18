### Screenshot Analysis

1. **01_01_title.png**: Player learns the sci-fi title and starts Shift 1; presses Enter to begin; bottom motto and credits prompt have poor contrast against dark gantry machinery.
2. **02_02_briefing.png**: Player receives their 3 shift tasks and 7-action budget from an audio log; presses Enter to clear dialogue; the empty audio waveform grid wastes space and the bottom "ENTER" prompt is minuscule.
3. **03_x1_shift_rules.png**: Player learns the core rules (COMMIT costs 1 of 7 actions; reading and case board are free); presses Enter to move; presenting fundamental mechanics as unformatted text inside a standard dialogue box feels amateur.
4. **04_03_cargo_bay.png**: Player locates Seal C-17 and sees interacting consumes an action; presses E to inspect; the bottom prompt is detached from the interactable object and hazard stripes visually blend into the frame.
5. **05_x2_seal_lamp.png**: Player reads forensic proof that Seal C-17 was tampered with; presses Enter to dismiss; the audio caption awkwardly hovers right against the dialogue frame and the clipboard icon looks like generic clip art.
6. **06_10_mara_alarm.png**: Player learns an alarm locked down the bay and cost an action; presses Enter to finish Mara's dialogue; top-left HUD text ("Bay C under seal review") is cramped and CCTV monitor text is illegibly small.
7. **07_05_case_board.png**: Player understands they must connect evidence to solve deductions (Actor, Sequence, Motive); toggles tabs or pins clues; the layout between "THE CASE" summary and "EVIDENCE" list lacks clear visual hierarchy.
8. **08_12_report_panel.png**: Player sees three report conclusions but cannot file yet; presses ESC to exit and find the CCTV monitor; the missing evidence counters ("Short: ACTOR 0/1...") directly contradict the completed counts on the previous board screen.
9. **09_11_shift_log_panel.png**: Player views a chronological log of shift dialogue and evidence; scrolls to read history; the top text entry is clipped mid-sentence without top padding or a scroll fade.
10. **10_06_growth_ring.png**: Player enters a hydroponics bay with three new tasks; walks toward the dosing station; muddy floor stain textures look blurry compared to sharp grid lines, and the prompt crowds the audio caption.
11. **11_07_holding_row.png**: Player attempts to examine the creature in cell 07 but is blocked; searches for the transfer terminal; the targeting reticle still highlights the animal despite being non-interactable, giving false affordance.
12. **12_08_final_choice.png**: Player faces four endgame shift resolutions and notes card 4 is locked; selects an unlocked card (1–3); card 4's dense diagonal orange hatching makes text difficult to read and duplicates "ENTER locked" prompts.
13. **13_13_settings.png**: Player views pause options and keybinds; adjusts sliders or presses ESC to resume; active toggle states use inconsistent colors (white for Window vs. slate-blue for Moving, On, 100%).

---

### Top 5 UI & Onboarding Fixes (Ranked)

1. **Reconcile Conflicting Case Requirements (08_12_report_panel.png & 07_05_case_board.png)**
   - *Layout & Wording*: In `08_12`, "Short: ACTOR 0/1 · SEQUENCE 0/2 · MOTIVE 0/1" directly contradicts `07_05` where all three tabs display complete green counts (`1/1`, `2/2`, `1/1`). Align the logic to reflect pinned clues, and replace the plain text error string with a structured requirements checklist above the disabled button.

2. **Remove False Interaction Reticles on Gated Objects (11_07_holding_row.png)**
   - *Layout & Colour*: Remove the targeting brackets from the cell animal until the transfer terminal has been used. If the player approaches, tint the bracket dull dark grey and display an in-world lock icon with `Inspect Terminal First` instead of popping a sudden bottom banner after interaction.

3. **Convert Shift Rules into a Dedicated Mechanic Card (03_x1_shift_rules.png)**
   - *Layout, Size & Colour*: Replace the narrative dialogue box with an instructional card. Enlarge the keybind pill `[B] Case Board`, render `COMMIT = 1 Action` in amber (matching the top-left HUD), and color `Free Actions` in cyan to make the resource economy instantly readable.

4. **Anchor Interaction Prompts to In-World Objects (04_03_cargo_bay.png & 10_06_growth_ring.png)**
   - *Layout*: Move `[E] INSPECT ... COMMIT — TIME ADVANCES` from the bottom-center screen edge to a floating prompt anchored directly above the target fixture. This eliminates overlap with ambient audio captions and stops the player's eye from darting away from the character.

5. **Clean Up Locked Card Visual Noise (12_08_final_choice.png)**
   - *Colour & Layout*: On Card 4, replace the high-contrast diagonal orange hatching with a clean 60% translucent dark grey overlay. Remove the redundant internal `ENTER locked` label, enlarge the center padlock icon to 24px, and keep the locked warning exclusively in the bottom detail panel.
gemini exit 0
