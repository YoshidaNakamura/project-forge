# Free-model reviews through OpenCode — 2026-10-17 (builds 50)

The founder installed OpenCode on the studio machine; its free models need no
account. Each ran headless with the read-only `plan` agent
(`opencode-cli run --standalone -m opencode/<model> --agent plan`). The blind
solvers ran in a folder holding only the script cut before the final question,
so they never saw the answer key. Raw replies are in
`2026-10-17-free-models/`.

| Reviewer | Model | Brief |
|---|---|---|
| Blind solver A | DeepSeek v4.1 flash (free) | file all three shifts from the script, quote what rules out each other conclusion |
| Blind solver B | Mimo v2.6 flash (free) | the same, a different model family |
| Fiction editor | GLM 5.3 flash (free) | score the writing, judge the first 30 seconds, the 12 weakest lines |
| Code reviewer A | DeepSeek v4.1 flash (free) | real bugs only in scripts/ |
| Code reviewer B | big-pickle (free) | the same |

Nemotron 3 Ultra (free) was asked first for the code review and failed with
an upstream 503 ("overloaded").

## Results

**Fairness holds across model families.** Both blind solvers filed all three
shifts correctly, each quoting the refuting line for every false conclusion:
DeepSeek confidence 8 / 8 / 7, fairness 7 / 8 / 8; Mimo confidence 9 / 9 / 8,
fairness 8 / 7 / 7. This adds two non-Claude solvers to the two fresh Claude
solvers of cont. 101 and the one of round 4.

Where they say a careful reader could be pulled the wrong way (studio view in
brackets):

- Shift 1, "printed transfer line runs over the ink" reads as Ilyan's
  authorisation (intended pull towards the decoy; C0-ASH refutes it).
- Shift 1, "That is what his silence cost." implies payment (intended: he was
  paid for silence, not for the run; keep).
- Shift 2, the assay phrases every design target as a failure (intended).
- Shift 3, "RESIDUE 0" while VG-0009 sits in both series reads as a
  self-contradicting certificate (it is the lie the player catches; a gloss
  can make "residue" plainer).
- Shift 3, "OH-0092 will not open from the crew listing" baits "purged" until
  Holm's taxonomy (intended; GLM suggests "cannot be opened through").

**Writing: 8/10 (GLM).** Praise for compression and theme-as-mechanic. Against:
legibility debt (no in-fiction gloss for ORIG-ACC, retention classes, sublots),
evidence told twice (room read plus card), the third shift's identical rules
card and alarm grammar. First 30 seconds "competent, not gripping": three nouns
before one image; the real hook — the lamp reading CLEAR beside a cut seal —
is a free read with no pointer. Twelve line edits, in the raw file.

## Triage — what goes into the polish sprint

Taken:

- GLM line edits 1-5, 9 and 11 (fitting → fixture; "blank, not masked";
  "no card at his desk can authorise"; "60 per cent"; "no field on it is for
  food"; "cannot be opened through"; "answers whatever it is asked"). 6, 7, 8,
  10 and 12 are the writer's call. Codes, numbers and names never change.
- "Dr Sofi Rask" without the full stop (also round 4's R4-31).
- A short in-fiction gloss the first time ORIG-ACC, a retention class and a
  sublot appear, and a plainer "residue".
- The full rules page in shift 1 only; shifts 2 and 3 keep a one-line reminder.
- The first free read in Bay C states the contradiction: the lamp says CLEAR
  next to a seal that was cut.
- Code: the tension-bed cross-fade tween is killed before a new one starts
  (DeepSeek 1); ReportService.restore returns bool and joins the R4-21
  fallback (DeepSeek 2); a refused filing commit does not leave the report
  service marked as submitted (DeepSeek 3); the frame meter answers F3 while
  paused (DeepSeek 5); the transcript is cut to its limit on restore
  (big-pickle 1); room and fade tweens checked for freed targets, fixed only
  where the tween is not bound to the node it animates (big-pickle 2-3).

Not taken:

- "An uncounted pin still marks the clue reviewed" (DeepSeek 4): reviewed
  means read, and a pinned card has been read.
- Dialogue-panel tweens outliving the panel (big-pickle 4): they are created
  by the panel's own create_tween() and die with it.
- Pillar field validation (big-pickle 5): hardening only; the ending reads
  is_canonical through bool().
- Pulling Mara one commit earlier (GLM): it changes the shift 1 chain and the
  fairness table for a small gain.

## Addendum — a vision model on the screenshots

Nemotron 3.5 Super VL (free) looked at the five store screenshots plus the
briefing, report and settings captures (raw reply:
`2026-10-17-free-models/vision_nemotron.md`). UI 7/10, screenshot appeal
7/10: "the art direction is compelling enough to wishlist", with a pass asked
for on contrast, spacing and text density. Checked against the captures, most
findings do not hold: the chosen report card already has a white border, a
lighter fill and full-ink text; the locked fourth ending is meant to draw the
eye (it sells the replay); the dim 0/7 counter is dim because nothing is spent
yet. Kept as notes for a later UI pass: the case board's readout is one long
block of small text, and four volumes at the same default read as
placeholders in a screenshot.
