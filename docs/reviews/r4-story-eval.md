# Story evaluation, R4 (2026-10-17)

The founder has not read the story and asked for it to be judged from many
angles before any story edit lands. Seven independent readers looked at
docs/script/project_forge_script.md (tools/export_script.py, the whole
game text in play order) and content/*.json:

- five Claude lenses, each in its own context: (1) mystery editor -
  fair play, (2) game narrative designer, (3) literary/prose editor,
  (4) first-time player, (5) consistency and sensitivity reader;
- two other models: Google Gemini (Auto, free) and ChatGPT (free), the
  latter as a BLIND solve - the script without its answer key
  (docs/reviews/external/).

Every claim below was made by at least one reader and checked against the
content; where readers disagree it says so.

## Scorecard

| Dimension | Score | Reader |
|---|---|---|
| Premise / hook | 9 (Gemini), 7 (player: the code wall in shift 1) | Gemini, L4 |
| Theme - bureaucracy | 9 | L5 |
| Theme - complicity, people as stock | 8, 8 | L5 |
| Escalation across the shifts | 9 (Gemini), 7 (designer: the mechanics barely escalate) | Gemini, L2 |
| Sensitivity and care | 8 | L5 |
| Voices - Rask 8, Holm 8, Command 8, Mara 7, Ilyan 7, Adeyemi 5 | | L3 |
| Prose quality 7, register 8, freshness 6, text-box fitness 6 | | L3 |
| Clarity for an international reader | 6 (Gemini, L3) | Gemini, L3 |
| Jargon load (shift 3's codes, C0-ASH) | 5 | L3 |
| Fair play - shift 1 / shift 2 / shift 3 | 8 / 8 / **4** | L1 |
| Blind solve - shift 1 / 2 / 3 | right 9/10 / right 9/10 / **WRONG at 7/10** | ChatGPT |
| Quality of the false conclusions | 4 (shifts 1-2 strawmen; shift 3's are largely true) | L1 |
| Fairness of the all-three final gate | 4 | L1 |
| Player agency 5, action budget as decision 3, board as play 4 | | L2 |
| Endings' payoff | 8 (Gemini), 6 (L2, L4: the good ending goes to a stranger) | |
| Replay desire / design | 7 (Gemini), 5 (L2), 4 (L4) | |
| Would recommend | 6 - "for the writing and atmosphere, not as a deduction game" | L4 |

**Verdict.** The writing is above the average of free narrative games on
itch.io - the forensic bureaucratic voice, the escalation from a crate to
an ecosystem to the crew themselves, shift 2's tags-against-assay
deduction and the endings' restraint were praised by every reader. The play
is thinner than the story: shifts 1 and 2 are easy binaries whose wrong
answer is the official cover story, the true conclusion is listed first and
is the longest in every shift, the board checks nothing, and **shift 3 -
the one real deduction, which the good ending depends on - is not fair:
both "false" conclusions are largely true, one is provable from the cards,
and a careful blind solver filed the wrong one.** Readers put it at about
7-8 on story and 5-6 on play.

## The seven proposed edits (R3-06 part B, branch r4-story)

All seven readers' votes: KEEP all, with these tweaks.

| Edit | Call | Tweak |
|---|---|---|
| 1 Holm's archive in the good ending | KEEP (all) | Optional (L3): "Ester Holm takes the log without asking what it is, checks the timestamps against her own, and files it by number in the store Command has never been able to reach into." - avoids a third "X does not Y" opener |
| 1b Mara's card | KEEP (all) - **use the "...and this time it is Command that signs for the stop." variant** (L2, L3, L4, L5): after edit 3, "loses the rotation" is set up only in a clue nobody sees |
| 2 the 02:41 gap on the row board | KEEP - ship only together with 6 (L5) | Optional sharper (L5): "ninety seconds at 02:41 flagged unreadable, media fault, work order raised" |
| 3 Mara's alarm line | KEEP (all) | L4's variant keeps "hearing" for everyone: "There it is. That tone means the bay stops and somebody signs for the stop, so nobody has to sit a hearing. This one they will want signed before wake cycle." |
| 4 the side scenes' payoffs | KEEP (all) | press_rask: re-anchor "They" after "The programme" and do not "raise the dose" on the un-dosed bank (L5, L3); return line: "Whoever holds the far side" - no key was mentioned (L3) |
| 5 the cell plates | KEEP | finish it with the locker read (L1, L5): lockers and cells must share one sequence |
| 6 consistency | KEEP | shift 1 closing: keep the "...the same thing all shift" refrain (L3); shift 2 closing must say the header reads ON SCHEDULE over TRIAL FAILED or it reads as a bug (L5); scapegoat card: L3's "It was never short of stock, and the crew were always stock. You released the strip that said so." |

## The R4 story pass - ranked

**P1 - Make shift 3 fair (blocker; L1, L2, ChatGPT, L4).** Rewrite the two
false conclusions so the evidence every player holds refutes them, keep
the true one (one_programme):
- expendable_subjects -> L1: "Two programmes, one borrowing from the
  other: the stock's exposure limit was written after the series split and
  copied to the crew, so a handler is cleared to a limit written for an
  animal." Refuted: both standards carry ORIG-ACC VG-0009, a prefix retired
  before the split, and accessions are not reissued.
- records_forgery -> L1: "The crew's standard has been purged: OH-0092
  went under its retention class when the series split, which is why
  MV-11's clearance names a standard that will not open." Refuted: Holm -
  a purge leaves a tombstone and there is none; M-3 lists two live
  successors.
- Let the player find the aha: the placard carries "ORIG-ACC VG-0009" in
  its footer; the archive query becomes "The placard's VG-0009 returns two
  live successors: EV-0114 and OH-0092." (L1, L4); the certificate reads
  "VG series closed" (not "VG-0331", one digit from VG-0031) (L3, L4).
- The free read at action 0 stops answering the question ("One notice, two
  populations, one line." -> pinned in the crew galley) (L1).

**P2 - Break the tells (L2).** Reorder the reports: shift 1
[mara_sabotage, command_coverup], shift 3 [expendable_subjects,
records_forgery, one_programme]; even out the label lengths in the prose
pass.

**P3 - Tempting decoys for shifts 1 and 2 (L1, L2, L4).**
- Shift 1 gets a third conclusion, Ilyan's transfer (refuted by his being
  off the floor from 23:00, his struck-through K-BLACK extension and
  Command's key C0-ASH) - L2's/L4's label.
- Shift 2's false conclusion becomes the terminal's own verdict: "SG-2 is a
  food stock that failed its trial, 4.1 per cent edible against a minimum
  of 60, and it escaped into Bank A as a contaminant to be stripped and
  re-seeded." (L1)
- Rask stops announcing the aha before the evidence: "Write contamination.
  Contamination has a procedure - sterilise, strip, re-seed, close the
  file. Write anything else and the file stays open, and Bank B keeps
  growing." (L1)

**P4 - Endings true on every path (L5).** ruin card 2 ("The tag stock said
what it was for. Nothing told you what else it was doing..."); shift 3's
conclusion copy names OH-0092 instead of "the standard you named";
accept_command says "complete" not "accurate"; the scapegoat card (edit 6).

**P5 - Clarity cuts (L3).** Mara's lockdown line (331 -> 187 chars),
shift 1's true conclusion read in one pass, Holm's confession ("She cut the
ninety seconds ... herself"), the motive clue (545 -> 492, says what the
struck extension means), question_mara (376 -> 337), shift 2's slot prompt
"How is it taking Bank A?", "COMPETITOR SUPPRESSION" on the tag, one
"re-" form, drop "exactly" from shift 2's true conclusion (L1).

**P6 - Make the one choice per shift visible (L2, L4).** Open both side
scenes together after the chain's last step and say so in the time rule:
"Before you file, there is room for one thing nobody asked you to do." -
content (requires lists), re-run RUN_CERT and WALK_AUDIT.

**P7 - Small code (L2).** The sign-off names the first shift whose
conclusion did not hold, after the run; the board counts a card only in a
slot its clue names.

**P8 - Pay off "nine days" (L2):** shift 3's briefing opens "Nine days on
from Ring B, and the second growth has closed over Bank A."

## Must not change (every reader)

- No verdict per shift; Command's absorbing refrain ("attached ... as
  supporting material" -> "consolidated ... under incident GC-6"); the
  obedience ending's "it did not need to."
- Shift 2's assay-to-tag numbers (4.1/60, 9 d/<=10 d, 3%/>=95%, 2.4/>=2.0 m,
  11 deg/<=12 C) - edit one side, edit the other.
- Shift 1's minute chain (23:10 ... 23:19) and the hand cart against "no
  wheel marks either side"; the night-3 clock (05:12 / 05:19 / 04:40 /
  04:44).
- The thread across shifts: BIO-6, K-BLACK, C0-ASH, ORIG-ACC VG-0031,
  "Accessions are not reissued", Mara's "AMENDED, SB-17"; Holm's rule for
  fault, purge and missing count (117 against 116, no tombstone).
- The lines: "It is what stands there after the first thing is gone.";
  "A thing that cannot fail was not being tested."; "The other three had
  keys."; "A specimen does not work shifts."; "I thought you were reading
  the deck..."; the names in cell seven's frame; Rask's unremarked they/them.
- The strict evidence chain that gives every filer every report-valid card;
  side scenes never decisive.
