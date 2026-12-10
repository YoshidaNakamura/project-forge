# Intro cutscene: two scripts (EN), 10/12/2026

Minh's feedback on the first version: the lines were too short, sounded like
AI, and had no depth. The six pictures stay (crowded ship, Bay C, camera,
time, three decks, FORGE). The words are rewritten in the voice of someone
who lives in the game's world. Each frame has 2-4 sentences, the text types
in, and each frame holds long enough to read at about 15 characters a second.
Neither script tells the twist, the ending or who did it.

Which of Minh's three questions each frame answers:
**goal** (what the game is for), **experience** (what playing it feels like),
**journey** (is the road ahead worth being curious about).

Canon used: the supervisor of Bay C is Ilyan, the supervisor later on is
Adeyemi, the house rule is "Log only what you can prove", walking and reading
are free while each COMMIT spends one of the night's actions, Lane 2's camera
still is stamped 23:14:02, and Growth Ring B and Holding Row (Block G) come
after Bay C. Nothing else is invented about the plot.

---

## Script A: the handover tape

The night auditor before you leaves a recording on the hand unit on your
first night. They are tired and dry, and they have been moved to days.
Header on screen: `HANDOVER, RECORDED`.

| # | Picture | Words | Answers |
|---|---|---|---|
| 1 | Crowded ship | If you're hearing this, nights are yours now. Every bunk on this ship is shared, so even sleep runs in shifts. Down here it's you, the chillers ticking, and the cargo. | journey |
| 2 | Bay C | Bay C runs cold, so keep your gloves on. Read the seal stripe itself, not the tag hanging off it. Tags get printed by whoever's in a hurry. | experience |
| 3 | Camera | Lane 2's camera keeps stills of an empty aisle, all night. Check the clock in the corner against the log. Once in a while they're a minute apart, and I never did work out which one was wrong. | journey |
| 4 | Time | Walking's free, reading's free. Every time you COMMIT, the night gets shorter, and you only get a handful. So be sure before you put your name on it. | experience |
| 5 | Three decks | They'll rotate you after Bay C: Growth Ring B, then the holding row on G. I did Ring B for a while and my jacket still smells of reclaim water. Nobody ever told me what they keep on G. | journey |
| 6 | FORGE | At the end of the shift you file a report, and Ilyan reads every line. His rule: log only what you can prove. I'm on days from tomorrow. Good luck down there. | goal |

## Script B: the night duty book

Entries from the bay's night duty book, the way a desk clerk writes them:
times, numbers, no feelings. Someone has added notes in pencil. Header on
screen: `NIGHT DUTY BOOK, BAY C`.

| # | Picture | Words | Answers |
|---|---|---|---|
| 1 | Crowded ship | 22:58. Relief on deck. All berths at full count, hot-bunking on every ring. Air plant loud tonight. Nothing to report. | journey |
| 2 | Bay C | 23:04. Seal round started, deck at four degrees. C-17 to be read stripe against hazard mark, not by its tag. Pencil: gloves on or the plastic fogs. | experience |
| 3 | Camera | 23:14:02. Lane 2 camera still, aisle clear. The log for the same minute says something else. Pencil: who typed this line? | journey |
| 4 | Time | Desk rule. Walking and reading are not entered. Each COMMIT is entered against the night's count, and the count does not reset. | experience |
| 5 | Three decks | Rota: Bay C, then Growth Ring B, then Holding Row, Block G. Block G entry needs a clearance this auditor does not hold. Pencil: yet. | journey |
| 6 | FORGE | 06:00. Report filed by the night auditor. Lines that can't be proven get struck out. Signature: ________ | goal |

---

Review and pick: see the bottom of this file once done.

## Review (fresh-context reviewer, read cold as a stranger, 10/12)

| | A handover tape | B duty book |
|---|---|---|
| Sounds AI-written? (5 = not at all) | 3 | 3 |
| Voice | 4 | 4 |
| Concrete detail | 4 | 4 |
| Curiosity | 4 | 3 |
| Clarity on the three questions | 4 | 3 |
| Clear to a stranger | 3 | 2 |

A's AI habits it named: the stock opener "nights are yours now", "the stripe,
not the tag" (not-X-but-Y), "Walking's free, reading's free" (matched pair),
"be sure before you put your name on it" (tidy moral), "Good luck down there".
B ends every frame on a crafted punchline ("Pencil: yet.") and is terse, which
was Minh's first complaint again.

**Picked: A**, with the reviewer's edits and a cut to fit 45-70 s at 15
characters a second in every language. The shipped English
(scripts/ui/intro_cutscene.gd, header "HANDOVER TAPE, NIGHT AUDIT"):

1. If you're hearing this, they gave you my nights. Every bunk on this ship is shared, so someone's asleep in yours already. (journey)
2. Bay C sits at four degrees and the seals fog up if you breathe on them. Read the stripe. I caught two wrong tags last week. (experience)
3. Lane 2's camera keeps stills of an empty aisle all night. Some nights its clock and the log are a minute apart. I never found out which was wrong. (journey)
4. Walk and read all you like, that's free. Every COMMIT goes in the log under your name, and you get seven a night. I wasted two my first week. (experience)
5. After Bay C they rotate you: Growth Ring B, then G. My jacket still smells of Ring B's reclaim water. Nobody ever told me what they keep on G. (journey)
6. At the end you file a report, and Ilyan, the bay super, reads every line. Log only what you can prove. If the Lane 2 clock's off again, note which way. (goal)

"Seven a night" is chapter 1's action_budget. COMMIT is written as each
language's own button word (FESTLEGEN, VALIDER, 確定, 执行, XÁC NHẬN...).
