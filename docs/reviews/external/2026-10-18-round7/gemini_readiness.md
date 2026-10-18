### 1) Verdict: READY
The core mystery has been rigorously verified across multiple independent LLM model families, confirming fair-play solvability without contradictions or leaks. All critical launch blockers—honest AI disclosures, truthful case-board feedback, dialogue sequencing, and web performance optimizations—have been implemented and pass headless automated verification. The build is fully stable and ready to be deployed via the secret draft link for initial private human playtesting.

### 2) Three Biggest Remaining Risks

1. **Action-Economy Paralysis in the First Five Minutes (Highest Risk)**
   - *Where:* Cargo Bay C opening (`content/chapter_1.json`, HUD duties).
   - *Risk:* Despite the rules card, unfamiliar players face immediate choice paralysis when confronted with the strict 7-action budget, fearing irreversible mistakes before they understand that exploration and reading are free.
   - *Fix:* Add an explicit, zero-cost initial duty to the HUD ("Inspect Bay C status lamp (Free)") so players physically experience zero-cost investigation before committing their first action.

2. **Web Browser Input Disconnect / Mouse Expectation**
   - *Where:* Web embed frame and canvas (`docs/store/itch-page.md`, `scenes/main.tscn`).
   - *Risk:* Browser players instinctively click the canvas to walk or interact with props; because only menus handle clicks while world navigation strictly requires WASD/E, players may perceive the canvas as unresponsive.
   - *Fix:* Display a brief, fading on-screen control reminder ("WASD / Arrows to Move • E to Interact") upon entering Bay C, and place a prominent control notice directly above the itch embed container.

3. **Context vs. Evidence Confusion on the Case Board**
   - *Where:* Shift 1 Case Board (`scripts/ui/case_board.gd`).
   - *Risk:* New players instinctively assign suspect cards (such as Mara Vale) into the ACTOR slot; seeing a dim "DOES NOT ANSWER THIS" without explanation feels like an arbitrary bug rather than an intentional clue constraint.
   - *Fix:* Provide an explicit tooltip when a Person or Place node is placed into an evidence slot: *"Suspects and locations provide context; board slots require physical evidence cards."*

### 3) 'Not Taken' Decision That Was Wrong
**Rejecting GLM's recommendation to pull Mara's questioning one commit earlier in Shift 1 (`2026-10-17-free-models.md`).**
Dismissing this to preserve the existing dependency chain creates an unnatural roadblock. In a detective story, questioning the sole living witness at the crime scene is the player's primary human instinct; forcing players to inspect the seal and terminal before Mara will speak turns an organic investigation into an artificial dependency gate right at the start.

### 4) What Human Testers' Feedback Should Decide First
**Whether the case board's abstract slot taxonomy (ACTOR, PURPOSE, MECHANISM, DESIGN) feels like genuine deduction or semantic trial-and-error.** Automated solvers parse category tags effortlessly, but only human players can verify whether filing conclusions feels intuitive and earned rather than like wrestling with rigid filing categories.
