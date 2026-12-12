# itch page: draft of the top of the page (10/12/2026, T6)

Status: DRAFT ONLY. Nothing here is on the page. Minh approves the words
first; only then does anyone paste them (Asus/HP, in Minh's Chrome).

Brief (System Asus 10/12, Minh's approval to draft): Grok Bot (lab
Tradeline, G-FS1) read https://gsmstudio.itch.io/project-forge and named
five blockers; Asus matched all five quotes to the live page (their effect
on players is a hypothesis). Real numbers, 30 days: 149 views, 45 plays,
0 comments, 0 FS1 codes from strangers.

1. The top of the page is procedure (phone, click, save, FS1 code, O key,
   form, 8 AI tools) before the visitor has a reason to play.
2. Phone visitors leave: a 20-30 s GIF or video is needed.
3. The page does not say how long shift one takes.
4. Sending the code breaks easily (copy by hand; closing the tab at REPORT
   FILED can lose the card).
5. The AI list sits in the opening block.

Sources used: the live page, read logged out 10/12 05:5x UTC (paraphrased
read; the cloud cannot fetch itch directly, so the live "How it was made"
wording is NOT copied here, see section 4); the demo text of 30/11 in
`docs/store/itch-page.md`; `content/chapter_1.json`; `scripts/app/main.gd`
(end card); tests `test_lo79_fs1_code_kept.gd`.

---

## 1. How long is shift one? (measured parts, and what is not measured)

**Answer: no person has ever been timed playing shift one.** Nothing in the
repo, the session log or the form answers holds a play time (the game
records none; the FS1 code carries none). So a real number needs one real
play on a real machine (command for Asus below). What the cloud could
measure, on main 1af3b04 (= build 98, the live web build), Godot 4.7.1,
Xvfb, `--fixed-fps 60`, frames counted by a scratch wrapper (not committed):

| Part | Method | Result |
|---|---|---|
| Forced waiting (cutscenes, timers the player cannot skip) | `tools/playtest_run.gd` from shift one's start to the end card, frames counted | **324 frames = 5.4 s.** The bot files without walking; under its test boot the opening scene is off. So shift one has no long forced waits. |
| Walking | `tools/playtest_walk.gd` (held WASD, real collision, BFS path) to every one of shift one's anchors | **699 frames = 11.7 s** for the whole tour, incl. boot settle. Walking is not where the time goes. |
| Reading | every distinct English string of 3+ words in `content/chapter_1.json` (briefing, clue texts and bodies, interaction prompts, NPC lines, reports, end card; ids/paths/flags excluded) | **1,484 words** (upper bound: a player who reads every line once). At 238 words/min (average adult silent reading of English non-fiction, Brysbaert 2019, *J. Memory and Language*; I believe this figure, not re-checked today) = **6.2 min**; at 200 wpm (a slower or second-language reader, my assumption) = **7.4 min**. |
| Thinking, case board, re-reading, getting lost | not measurable without a person | **unknown** |

- Not counted: the 4-line opening scene (short, skippable) and UI words on
  the board and report. Build 99 adds the intro video: 65 s in English
  (45-70 s across languages, from `docs/intro-script-options.md` on
  claude/intro-cutscene). The live build 98 has no intro.
- **Floor, computed: about 6-8 minutes** for someone who reads everything
  once and never hesitates. A real first play will be longer; how much
  longer is the number we do not have. Minh's mother and a friend got stuck
  in the opening (memory, 09/12), which says the spread is wide.

**Until a real play is timed, the page may only say:** "about 10-20
minutes (my estimate - nobody has timed it yet)". That is an estimate
(floor 6-8 min plus thinking), labelled as one, the same way the page
already labelled "40 minutes to an hour (my estimate)".

**Real measurement (Asus/HP, needs a person, 1 play ≈ 20 min):**

1. Someone who has never played (best) or Minh: open
   https://gsmstudio.itch.io/project-forge in a private Chrome window.
2. Start a screen recording before clicking: `Win + Alt + R` (Xbox Game Bar;
   saved to `C:\Users\minhn\Videos\Captures`).
3. Click **Run game**, play shift one with no help, stop when the card shows
   `SHIFT ONE CODE: FS1-...`. `Win + Alt + R` again to stop.
4. Read the length off the video file (File Explorer, column *Length*), and
   note two moments from the video: first step taken, REPORT FILED.
5. Write the three times into this file under "Timed plays". One play gives
   a number for the page ("about N minutes", N = the play rounded up to the
   next 5); three plays give a median.

Timed plays:
| Date | Who (stranger / Minh) | Build | Run game → card | Notes |
|---|---|---|---|---|
| - | - | - | - | - |

Also outside the description: the itch field **Average session** still says
"About an hour" (that was the full game). After the timing, set it to match
shift one (I believe itch offers "A few minutes" and "About a half-hour").

---

## 2. Two options for the top of the page

Both replace everything between the tagline and the heading **What you
actually do**. Both keep the tagline line as it is ("The ark's records say
nothing happened tonight. The deck says otherwise."). Every fact is checked
against shift one's content and code; see "Fact check" after the options.
`[TIME]` = "about 10-20 minutes (my estimate - nobody has timed it yet)"
until the real play above, then "about N minutes".

### Option A: story first

```
The ark's records say nothing happened tonight. The deck says otherwise.

**The night log blames one worker for a broken seal. You are the auditor who has to check it.**
Walk Cargo Bay C, read what is physically there - a stripe painted over a hazard mark, a signature under a printed line, a camera that disagrees with the log - pin it to a case board, and file only what you can prove. No combat, no fail screen, no timer: walking and reading are free, and each COMMIT spends one of the night's seven actions.

**Shift one is a free demo: [TIME], in your browser, on a computer with a keyboard or gamepad.**
Press Run game above, then click the game once.

(Before you play: how the feedback code works, and how this game was made, are further down.)
```

### Option B: the facts first, then the hook

```
The ark's records say nothing happened tonight. The deck says otherwise.

**Free detective demo · shift one of three · [TIME] · plays in your browser · keyboard or gamepad**

A seal broke on the night shift, and the record already names who did it. You have seven actions, a case board and a bay full of evidence that does not agree with the paperwork. Build the case, then file the conclusion you can defend. No shift tells you whether you were right.

Press Run game above, then click the game once. Computer only - phones and tablets aren't supported.
Made by one uni student with AI tools - the full list is in "How it was made" below.
```

### Fact check (what each claim stands on)

| Claim | Where it is true |
|---|---|
| "night log blames one worker", "record already names who did it" | chapter_1 central question: "why do the records point to Mara Vale"; page's shift summary already says the breach is "logged against the badge" of one person |
| stripe painted over a hazard mark | clue "Seal C-17, rebuilt after the fact": outer stripe runs over the inner hazard mark |
| signature under a printed line | clue "Countersign under the transfer line" |
| camera disagrees with the log | the Lane 2 still vs the record; the same hook the intro uses ("clock and log a minute apart"). Neither option names 23:14, which is shift one's answer |
| seven actions, COMMIT spends one, walking/reading free | chapter_1 `action_budget` 7 and briefing `time_rule` |
| no combat, no fail screen, no timer | live page "No combat, no dexterity, no fail screen. There is no clock on the wall" |
| "No shift tells you whether you were right" | live page, Honest notes |
| keyboard or gamepad, computer only, click once | live page; `html/experimental_virtual_keyboard=false`, no touch walking |
| free demo, shift one of three | live page; Web Demo preset `demo_shift1` |

Not promised anywhere: endings, shifts two and three, sales, a phone
version, a clipboard copy. Both options leave the "full game" lines where
they are now (under the heading, marked "In the full game").

---

## 3. What moves below "What you actually do"

Nothing is deleted. The blocks below move, in this order, to just above
**Known issues.** (so after Controls). New heading: **Feedback code and
form**. One rewritten line is the code line; the rest is the live text.

```
## Feedback code and form
Your progress saves in this browser as you go.
When shift one ends, the game shows a code (FS1-XXXX-XXXX). Press O to open the feedback form in a new tab with the code filled in. On a gamepad, or if no tab opens, note the code down and type it into the form. Lost the card? The same code is in the pause menu (Esc) and in SETTINGS on the title screen, and O there opens the form too.
All questions optional, but "Do you know the person who made this game?" helps me count new players.
Did you file shift one's conclusion because of the evidence, or did you guess? Bugs, confusion and blunt opinions all help.
```

- The new sentence "Lost the card? Press Esc ..." is backed by the code:
  `main.stored_completion_code()` returns the demo's last FS1 code, the pause
  menu (and SETTINGS on the title) shows it and its O opens the form
  (`tests/test_lo79_fs1_code_kept.gd`). **Not checked in a real browser**:
  Asus should reach the card once, reload the tab, and look at SETTINGS on
  the title and at the pause menu before this line goes live. It
  does NOT fix closing the tab during REPORT FILED (before the card) -
  that known issue stays as it is.
- "Play on a computer ... On a phone? Send yourself the link" stays in the
  top block in short form (Option A: "on a computer"; Option B: "Computer
  only"). The full sentence with "Send yourself the link" moves here, as
  the first line of this section, so no information is lost.

**AI disclosure: moved, not cut.**
- The opening line "Made by one uni student with AI: ... - details below."
  leaves the top in Option A; Option B keeps a short pointer to it.
- The full **How it was made.** paragraph stays word for word where it is
  (after Languages). Before deleting the top line, check that every tool it
  names (live page: Claude, DeepSeek, Cursor, Grok, GitHub Copilot, Codex,
  GLM, Gemini) is also named in that paragraph; the read of 10/12 says it
  is (Claude: story and most code; DeepSeek, Cursor, Grok, GitHub Copilot,
  Codex: some features; GLM: a few story lines; Gemini: backdrops,
  portraits, cover). If any tool is only in the top line, add it to the
  paragraph; never drop it.
- Copy that paragraph from the itch edit page, not from this repo: the copy
  in `docs/store/itch-page.md` is older (4 tools).
- The itch field **AI Disclosure: AI Assisted, Code, Graphics, Text** is
  untouched.

**Blocker 2 (phones, moving picture).** The GIF v3 already sits first in
the screenshots (8 s, walk to seal C-17), but on a phone the screenshots are
far down the page and below the comments. Not done here (text only). Next
step, proposal: a 20-30 s clip from `tools/capture_trailer_video.gd` /
`build_trailer_video.py` showing walk → read a clue → board → COMMIT, no
shift-one answer on screen; and a phone visitor line is already in the top
block. Needs a real machine (capture) and Minh's look.

---

## 4. Proposal for the game (blocker 4). Proposal only, no code.

Today (build 98, `main._present_demo_end`): the code sits inside the end
card's body text, same 12 px size as the rest ("SHIFT ONE CODE: FS1-..."),
with the line "Note it down, then type it into the feedback form on the
game's page." and the key pair "O open the form" (pad: Y). The card holds
1.5 s before it can be dismissed. The code is kept in progress.json and the
pause menu shows it.

Proposed, in order of value for effort:

1. **Big code on its own line**, 24 px (2 x the 12 px Forge Pixel face; the
   intro work showed 15/18 px breaks the face), with a gap between the
   groups: `FS1 - KGSG - 743A`. Letters are already Crockford base32 and the
   checker repairs one look-alike, so reading it off the screen is safe.
2. **Form first, typing last**: make O the primary line on the card ("O
   send it - opens the form with the code filled in"), and the "note it
   down" line the fallback shown only after a blocked tab (the pair already
   switches to "O no tab opened").
3. **C copy the code** (keyboard) / no pad button: on Windows
   `DisplayServer.clipboard_set`; on the web `navigator.clipboard.writeText`
   called inside the key press. Risk: inside itch's iframe the browser may
   refuse clipboard access (depends on itch's iframe permissions - not
   checked); the pair must then say "copy blocked - note it down", never
   claim it copied. Test in Chrome, Edge, Firefox in the itch frame before
   any promise on the page. The page must not mention copy until then.
4. **Record the code earlier**: write the FS1 code to progress.json the
   moment REPORT FILED shows (not when the card shows), so closing the tab
   there cannot lose it; then the known issue line can go. Needs a test
   first (close at REPORT FILED → reopen → Esc shows the code).
5. Every new string = 9 languages and `check_translations` 0 hard miss.

Costs nothing outside time; 1+2 are small, 3 and 4 need tests and a real
browser.

---

## 5. Fresh-context review (stranger read), and the recommended text

One fresh-context subagent, told to read as a stranger browsing itch for
free browser games, read only section 2 (the two options and the `[TIME]`
line). It did not see the brief, the repo or this file's other sections.

| Criterion (1-5) | A story first | B facts first |
|---|---|---|
| Hook: want to press Run game in 5 s | 4 | 4 |
| Clarity: know what I'll do | 5 | 3 |
| Time and cost clear | 4 | 5 |
| Trust: no AI-marketing smell, no overpromise | 4 | 5 |
| Phone visitor knows what to do | 2 | 5 |
| **Total** | **19** | **22** |
| Would click Run game | yes on a laptop, would skim the block | yes, "I know the cost in 2 seconds" |

Reviewer's words: winner **B, if it borrows A's concrete details**. Skimmed
or confusing: "each COMMIT spends one of the night's seven actions"
(COMMIT is jargon to a stranger), "No shift tells you whether you were
right" ("No shift?" reads wrong, slightly off-putting), and A's "(Before
you play: ...)" line (skipped). Nothing in either read as AI hype.

Its 5 edits to B, all taken, each re-checked against the game: role in the
first breath (A's "auditor"); concrete evidence instead of "build the
case" (from A, still no 23:14); "seven actions to commit (walking and
reading are free)" (true: action_budget 7, time_rule); "no combat, no
timer, no fail screen" (live page says no clock, no fail screen); the phone
line says what to do (reworded to the live page's own "send yourself the
link", since itch has no "save for later" the reviewer's wording implied).

### Recommended: Option B, revised (B + the reviewer's edits)

```
The ark's records say nothing happened tonight. The deck says otherwise.

**Free detective demo · shift one of three · [TIME] · plays in your browser · keyboard or gamepad**

A seal broke on the night shift, and the log blames one worker. You're the auditor checking it. Walk the bay, pin what you find to a case board - a hazard stripe painted over, a signature under a printed line, a camera that disagrees with the log - then file only what you can prove. You get seven actions to commit; walking and reading are free. No combat, no timer, no fail screen, and nobody tells you if you were right.

Press Run game above, then click the game once.
On a phone? It won't run there - send yourself the link and open it on your computer.
Made by one uni student with AI tools - the full list is in "How it was made" below.
```

- "nobody tells you if you were right": true of the demo (live Honest
  notes: "The demo does not tell you whether your shift-one conclusion was
  right"). Minh may prefer to drop it from the top (the reviewer found the
  old wording off-putting); it stays in Honest notes either way.
- Not re-reviewed after the edits (one review round, as the rules allow).
- Native read: English only; the page has no translations.

## 5b. Round 2: Option B v2 (10/12, after a second review)

The round-1 text ("Option B, revised" above) stays as it is so Minh can
compare. Round 2 comes from a second, cross-vendor reviewer (OpenCode, model
Big Pickle, text only, run by System Asus). It agreed with the first
reviewer on two points ("seven actions to commit" is unclear and sounds
like it contradicts "walking and reading are free"; "nobody tells you if you
were right" reads like the game lacks feedback) and added three: a stranger
does not know "the ark" is a ship; "Press Run game above" is wrong on a
phone or after scrolling; `[TIME]` must be filled before posting.

```
The ark's records say nothing happened tonight. The deck says otherwise.

**Free detective demo · shift one of three · about 10-20 minutes (my estimate) · keyboard or gamepad**

You work the night shift on a ship. A seal broke, and the log blames one worker. Pin evidence to a case board - a hazard stripe painted over, a camera that disagrees with the log - and file only what you can prove. Walking and reading are free; logging the seal or questioning someone uses one of your seven actions. No combat, no fail screen.

Press Run game, then click the game once.
On a phone? Send yourself the link for your computer.
Made by one uni student with AI tools (details below).
```

109 words under the tagline (counted by script, "10-20" as one word).

What changed and what each line stands on:

| Ask | Change | Checked against |
|---|---|---|
| (1) say it is a ship | "You work the night shift on a ship." | `content/chapter_1.json` has neither "ark" nor "ship" (it says Bay C, deck, "Night shift, Bay C" in the briefing). The game's own word is **ship**: chapters 2-3 ("On this ship", "The ship makes the crossing"), and the build-99 intro ("Every bunk on this ship is shared"). "Generation ship" and "ark" appear nowhere in the game's text, so neither is used. "Crowded" left out: only the b99 intro backs it, and b99 is not live. |
| (2) a concrete example instead of "seven actions to commit" | "Walking and reading are free; logging the seal or questioning someone uses one of your seven actions." | briefing `time_rule`: "Walking, reading and the case board cost nothing. Anything marked COMMIT spends one of tonight's 7 actions"; `log_seal` and `question_mara` have `advances_time: true`; `action_budget` 7. The word COMMIT is gone from the top. |
| (3) "nobody tells you..." down to Honest notes | Removed from the top. | Honest notes on the live page already say it twice ("No individual shift ever tells you whether your conclusion was right - that is the design" and "The demo does not tell you whether your shift-one conclusion was right"), so nothing is added there and nothing is lost. |
| (4) no "above" | "Press Run game, then click the game once." | itch's button reads "Run game" (live page). |
| `[TIME]` filled | "about 10-20 minutes (my estimate)" | Section 1: the computed floor is 6-8 min of reading; nobody has been timed. Replace with "about N minutes" once a real play is timed; until then "(my estimate)" must stay. |

Also shorter than round 1: "in your browser" (the Run game button and the
phone line already say it), "Cargo Bay C" (named in "The three shifts"
below), "no timer" (sat badly next to the seven actions). The tagline with
"ark" is unchanged, as asked; the next sentence now says ship.

Not reviewed again (two review rounds is the cap); Minh reads it.

## 5c. Choices for Minh, to approve together with B v2 (T19, 10/12 22:2x)

Brief from System Asus. Nothing here is on itch. Every sentence below was
checked against `claude/b100-candidate` @ 544ceea (game files as cfa2424);
mismatches are flagged, not silently rewritten. Verdicts: OK = true in the
game; FLAG = misleading or not true as written; NOTE = true, with a caveat.

### (1) 10th tag: `obra-dinn`

- Source: Grok G-IT1 compared 6 detective pages, 3/6 use this tag; Asus
  checked one (nicocid.itch.io/shadows-in-sanluca: 105 ratings, 4.8 stars,
  has the tag). The cloud cannot open itch (proxy), so I did not re-check.
- The page has 9 tags; itch allows 10 (`docs/store/itch-page.md`), so
  this uses the last free slot.
- NOTE: the tag names another studio's game, so it claims "plays like
  that". Fair as far as the loop goes (read physical evidence, deduce, file
  conclusions; no combat). The game does not copy its look or its
  fill-in-the-names mechanic, and nothing on our page should say it is
  "like Obra Dinn" in words.

### (2) New tagline

"A seal broke on the night shift. The log blames a worker. Pin the evidence and prove what really happened."

- Length: **106 characters** (counted by script), not 102 as the brief
  says. Under itch's 120.
- Against chapter_1.json (b100):
  - "A seal broke on the night shift": OK (title "Cargo Bay C - Seal Breach",
    briefing "Night shift, Bay C", duty "Verify seal C-17").
  - "The log blames a worker": OK in substance (central question: "why do the
    records point to Mara Vale"). NOTE: chapter_1 never uses the word
    "worker" (it says crew, operator); the game uses "worker" elsewhere
    (chapter 3, the player sprite `worker.png`). Same word as B v2.
  - "Pin the evidence": OK (case board: "ENTER pin or unpin", "PINNED").
  - "prove what really happened": FLAG (soft). The game asks you to log
    only what you can prove, says more than one conclusion fits, and never
    tells you whether you were right. "Prove what really happened" promises
    an answer the demo does not give. A version that keeps the game's own
    rule, if Minh wants it (not substituted): "...Pin the evidence and file
    only what you can prove." (101 characters).
- History for the decision: the 73-character line live since 18/11 had
  215 browse impressions and 0 clicks in its first clean week
  (`docs/store/itch-page.md`). Grok's own confidence: 60%.
- If it goes live: change only the short description field; the
  description's own first line ("The ark's records...") is separate.

#### (2b) Three alternatives (T29, OpenCode OC-TL1, order as Asus proposes)

Lengths recounted by script (Python `len`), all match Asus's counts and
are under itch's 120. Checked against `content/chapter_1.json` the same
way as above. "worker": same NOTE as above (chapter_1 says crew/operator,
the game uses "worker" elsewhere), not repeated per line.

| | Tagline | Chars | Verdict |
|---|---|---|---|
| a | "A broken seal on the night shift. The log blames one worker. File only what you can prove." | 90 | OK. Closest to the game's own rule: briefing "Log only what you can prove."; "file" matches the card "REPORT FILED - SHIFT ONE" and the opening "Then file the report." (`OPENING_GOAL`, claude/b101-stranger main.gd:661) "One worker": records point to one person ("why do the records point to Mara Vale?"). |
| b | "A seal broke on the night shift. The log blames one worker. Only what you can prove goes on the board." | 102 | FLAG (soft). In the game the case board is free and you pin evidence on it ("Walking, reading and the case board cost nothing"); nothing stops an unproven pin. The prove-rule is about the log/report, not the board. Fix if wanted: "...goes in the report." |
| c | "A seal broke on the night shift and the log blames one worker. File what you can prove." | 87 | NOTE. True, but without "only" it loses the game's rule (the restraint is the point: more than one conclusion fits). Reads as "prove it and file it", which promises a provable answer the demo does not confirm. |

All three: NOTE on "seal broke / broken seal". The chapter is titled "Seal
Breach" and the central question names "the seal breach", but the
evidence later shows the recorded 23:19 breach came after the seal was
recertified ("a cover"). The tagline states the premise the player is
given, not the answer, so it is fair; it just should not be made stronger
(e.g. "someone broke the seal").

Recommendation: **a** (true word for word, the game's own rule, 90 chars).
The 101-character fix of the original line above is still an option. Minh
picks one.

### (3) No "Point & Click" tag

OK. Walking is keys or a gamepad only; a click in the room does not walk
(menus, settings, dialogue and the board answer clicks). The tag would
promise a way to play that does not exist.

### (4) Devlog draft for build 100 (OpenCode OC-DV1), verbatim, 138 words

```
Title: Project Forge demo: new intro, saved code, Windows build

If you played before: it now opens with a short recorded tape, and Esc skips it. The end card shows your completion code big, and O opens the feedback form already filled in. The code saves when you file the report, so closing the tab does not lose it. The Windows download is the same build, with Japanese and Chinese text fixes.

New to it: a night shift, a broken seal, a log that blames a worker. Pin evidence to a case board, file only what you can prove. Seven actions per shift, no combat, no fail screen. Shift one of three, about 10 to 20 minutes, the developer's estimate, not measured.

One university student made it with AI tools for code and art. Play shift one and send me your code, or tell me where you stopped.
```

Sentence by sentence:

| Sentence | Verdict | Evidence |
|---|---|---|
| Title "... new intro, saved code, Windows build" | FLAG | "Windows build": see the Windows row. "new intro": the tape intro shipped in build 99 (itch 2659520, builds.md); new since the last devlog (30/11), not new in 100. |
| "it now opens with a short recorded tape" | NOTE | True since build 99 on the web build. "Short" = 45-70 s by language. |
| "and Esc skips it" | OK | b100 `intro_cutscene.gd`: ESC (pad B or START) skips; any other key, click or pad button goes to the next frame (intro-fixes 1299d4f). |
| "The end card shows your completion code big" | NOTE | True on the **web demo** only (T7 af46e76: 24 px code line, `_present_demo_end`). The game calls it the shift one code (FS1-...), not "completion code" (FRG = full run). |
| "O opens the feedback form already filled in" | OK (web) | Since build 98; on a pad Y. If the browser blocks the tab, the card says "no tab opened". |
| "The code saves when you file the report, so closing the tab does not lose it" | OK (web demo) | T7: the demo's FS1 code is written to progress.json at REPORT FILED (main.gd, b100). Demo only. |
| "The Windows download is the same build, with Japanese and Chinese text fixes" | **FLAG** | (a) Not the same build: preset "Windows Prototype" is the full 3-shift game (`custom_features="opening_trial"`, no `demo_shift1`). Its end of shift one shows the OLD small FS1 line from `_present_chapter_end` (body text + "Press ENTER to begin the next shift"), not the new 24 px card, and the save-at-REPORT-FILED change is demo-only. (b) The Windows file has been hidden on itch since 30/11 by Minh's word and the channel is still at build 92 (builds.md: "the windows channel stays at build 92"); pushing 100 there and showing it again is Minh's decision, not made yet. The ja/zh fixes part is true (cjk-key-glyph + CJK re-cut in b100). |
| "a night shift, a broken seal, a log that blames a worker" | OK | as tagline above. |
| "Pin evidence to a case board, file only what you can prove." | OK | case board pins; briefing "Log only what you can prove". |
| "Seven actions per shift" | OK | action_budget 7 in chapters 1, 2 and 3. Walking/reading free is not said, so it may sound like a limit on everything (the B v2 reviewers' point). |
| "no combat, no fail screen" | OK | live page. |
| "Shift one of three, about 10 to 20 minutes, the developer's estimate, not measured." | OK | section 1 (nobody timed yet). Update if a timed play comes in first. |
| "One university student made it with AI tools for code and art." | **FLAG** | Incomplete AI disclosure: the story text was written with Claude too (page: "The story text and most of the code were written with an AI assistant (Claude)"), and the translations are AI. A devlog that names code and art only reads as hiding the writing. Minimum: "for the story text, code and art". |
| "Play shift one and send me your code, or tell me where you stopped." | OK | form + FS1 code; a player who stopped has a progress code (FP1) in the pause menu (Esc), which the form takes too. |

What the devlog needs before posting (Minh's call; not rewritten here):
1. Windows: either drop the Windows sentence and "Windows build" from the
   title (if the file stays hidden), or, if Minh unhides it, say what it
   is: the full game's first build since 92, all three shifts, without the
   new end card.
2. The AI sentence must name the story text.
3. Post only after build 100 is live on itch (as the brief says), and
   re-read "completion code" vs "shift one code".

### (5) Full-screen hint under Run game (T21, option D of T17b)

```
Tip: for the sharpest text, play in full screen (the button at the bottom right of the game).
```
Vietnamese, for Minh to read (the page itself stays English):
"Mẹo: muốn chữ nét nhất, hãy chơi toàn màn hình (nút ở góc dưới bên phải khung game)."

- Where: its own line straight after "Press Run game, then click the game
  once." in B v2. 18 words; B v2 becomes 109 + 18 = 127 words, over
  the 110 cap Asus set for round 2. Two ways, Minh's pick: let the cap go to
  ~127 words, or put the hint in the **Controls** section instead (the top
  stays 109). Not cut to fit: the AI pointer "(details below)" is part of
  the disclosure.
- Why it is true (docs/reviews/T17-n6-embed-scale.md on claude/b101-stranger):
  the live embed is 1024 x 576; on a 100% laptop the game draws at 1.6x
  (readable, x-height 8 px, but uneven stroke weight); full screen on a
  1366 x 768 or larger screen gives an integer scale (2x or more), every
  stroke even. "Sharpest" is therefore a fair word; "blurry" would not be
  (T17: no blur at 1.6x).
- Unchecked: (a) the itch embed's full-screen button is still on (it was
  set "on" in `docs/store/itch-page.md`; the cloud cannot open itch) and
  where it sits on today's page; check logged out before pasting.
  (b) The game's own F11 / Alt+Enter (`scripts/app/main.gd` ~1328-1359 on
  b100) is not mentioned on purpose: inside the itch iframe a browser may
  refuse full screen from a key press (not tested), while itch's own button
  is a normal click.
- Does not promise anything the game lacks: it points at itch's button, not
  a game feature.

### (6) Labelling the 8 machine translations (T23, G7 of T20). Proposals only.

**What is true today** (checked on claude/b101-stranger 8b3413b):
- All 8 non-English languages (vi, es, pt_BR, fr, de, ru, zh_CN, ja) are
  machine-made (AI). Every "review" in the repo is by AI readers or the
  game's tests (`tools/check_translations.py`, blind solves by models;
  `docs/i18n-plan.md:58-69`). **No native speaker has read any of them**:
  the session log keeps writing "Owed: native review in play"
  (`docs/SESSION-LOG.md:2376, 2396, 2412, 4774, 5289`). Vietnamese was
  planned to be read by the founder in play (`docs/i18n-plan.md:69`); no
  record says it happened.
- In the game the label exists only in the **credits**: "This translation
  is machine-made (AI)." (`scripts/ui/credits_panel.gd:28, 54-56`),
  translated in all 8 (vi: "Bản dịch tiếng Việt do máy (trí tuệ nhân tạo)
  thực hiện."). The **language picker** shows each language in its own
  name and says nothing about translation (`scripts/ui/language_picker.gd`).
- On itch: the "Languages." paragraph already says "machine-made (AI),
  checked by the game's own tests and by AI readers, not yet by native
  speakers"; the Steam draft says the same (`docs/store/steam-page.md:12`).
  So itch is honest already; the gap is the picker, the first screen.

**Option 1 (recommended): one note under the picker, reusing the credits line.**
While the cursor is on a non-English language, the line under the list
shows that language's own credits sentence; on English it shows nothing
(the same `tr(MACHINE_MADE) != MACHINE_MADE` test the credits use).
- Player sees (vi row): "Bản dịch tiếng Việt do máy (trí tuệ nhân tạo) thực hiện."
  (de row: "Diese deutsche Übersetzung ist maschinell erstellt (KI).")
- Cost S: no new string, no new translation, no font re-cut. Risk: the
  picker's note line already carries "Keys do nothing? Click inside the
  game once." on the web; two lines must fit 640 px in all 9 (test).
- itch: no change (the Languages paragraph already says it).
- Vietnamese for Minh: hiện câu "bản dịch do máy (AI)" ngay dưới danh sách
  ngôn ngữ, đúng câu đã có trong phần credits, nên không phải dịch thêm.

**Option 2: an "AI" mark beside each name + one legend line.**
- Picker rows: "Tiếng Việt · AI", "Deutsch · AI", "日本語 · AI"...; English
  plain; legend under the list: "AI = machine translation, not yet checked
  by a native speaker." (new string x9).
- itch, Languages paragraph opens with: "English (original). Machine
  translations (AI), not yet checked by native speakers: Tiếng Việt,
  Español, ..."
- Cost S-M: 1 new string x 9 languages, CJK re-cut, picker row width test.
  Clearest at a glance; a stranger may read "AI" as lower quality and pick
  English (that is honest, and may be the point).
- Vietnamese for Minh: thêm chữ "AI" sau tên từng ngôn ngữ và một dòng giải
  thích dưới danh sách.

**Option 3: say it once, after the choice, and ask for help.**
- After a non-English language is confirmed (first launch only), a one-line
  toast on the title: "This translation is machine-made (AI). Spot a line
  that reads wrong? Tell me in the feedback form." (new string x9).
- itch: add to the Languages paragraph "Native speakers: one corrected
  line helps."
- Cost M: new string x9, a one-time flag in settings.json, toast timing
  test. Turns the label into a request, which may bring the native reads
  G7 also needs; but the player has already chosen before seeing it.
- Vietnamese for Minh: báo một lần sau khi chọn ngôn ngữ, kèm lời nhờ người
  chơi báo câu dịch sai qua form.

Option 1 and 3 can stack. If Minh reads the Vietnamese in play, the vi
line could become "reviewed by the developer" (`docs/i18n-plan.md:75`); until
then every label must say machine-made for vi too.

## 6. To go live (only after Minh approves the words)

1. Fill `[TIME]`: the timed play from section 1, or the labelled estimate.
2. In Minh's Chrome, itch edit page: replace the top block with the chosen
   text; move the blocks as in section 3; keep "How it was made" word for
   word (check the 8 tools first).
3. Check logged out: the hook text once, the code line once, "How it was
   made" names every tool, the AI Disclosure field unchanged.
4. Record the change in `docs/store/itch-page.md` with the date, and read
   views → plays 7 days later against 149 → 45 (30 days to 10/12).
