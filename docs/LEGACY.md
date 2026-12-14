# Project Forge: legacy record

Closed out on 14/12/2026 by Minh's word: "sửa soạn những chi tiết cuối rồi khép lại Project Forge như 1 di sản" (get the last details ready, then close Project Forge as a legacy). Read this file first if you ever reopen the game. Everything else in `docs/` is working history.

## 1. What the game is

A single-player, no-combat 2D top-down mystery made in Godot 4.7.1. You are a night-shift auditor on an overcrowded pioneer ark. Your duty route slowly shows that the colony mission covers an ecological weapons programme. You only log what you can prove.

- Signature mechanic: action-based soft time. Each shift has a budget of meaningful actions (marked COMMIT). Walking, reading and the case board are free, so thinking is never punished. The shift escalates GREEN, AMBER, RED as actions are spent.
- Loop per shift: walk the room, spend COMMITs to gather evidence, pin evidence on the case board under ACTOR, SEQUENCE and MOTIVE, then file a report with one conclusion.
- Length: three shifts, about 35 to 60 minutes. Then one final choice with four authored endings, exactly one of them good.
- Languages: English plus de, es, fr, ja, pt_BR, ru, vi, zh_CN (interface 259/259 strings in every language; story text from `content/` with per-language overlays). Translations were written and cross-read by AI tools only. No native speaker has read them.
- Input: keyboard, mouse and gamepad, all certified by scripted runs (section 4).
- Platforms: browser (itch.io, shift-one demo) and Windows (full three shifts).

### The three chapters

| Shift | Room | Case |
|---|---|---|
| 1 | Cargo Bay C, "Seal Breach" | Container BIO-6 moved under a Command key before the record existed; worker Mara Vale is framed with her own later badge entry. |
| 2 | Growth Ring B, "Second Growth" | What is really growing in the ring, and who doses it. |
| 3 | Holding Row, Block G, "Common Stock" | The holding row and DV-4, the one engineered organism the design shows directly. |

The case text is in `content/chapter_*.json` and `content/endings.json`. The story, dialogue and endings belong to Minh; no agent edits `content/` without his word.

## 2. Where everything is

| Thing | Place |
|---|---|
| Source of truth | this repo, branch `main` |
| Store page | https://gsmstudio.itch.io/project-forge (free; no payments, donations off) |
| What is live on itch, with hashes | `docs/store/builds.md` (proof of authorship, one row per push) |
| Design spec and original plan | `docs/superpowers/specs/2026-07-16-project-forge-design.md`, `docs/superpowers/plans/` |
| Working context (old, Aug 2026) | `docs/CONTEXT.md` |
| Every session, oldest first | `docs/SESSION-LOG.md` |
| Reviews, playtests, stranger reads | `docs/reviews/` |
| Asset licences | `assets/provenance.csv` |
| Release gates | `tools/release_gates.ps1` (Windows), `docs/store/release-gates-vi.md` |

## 3. Build history in one table

| When | Builds | What changed |
|---|---|---|
| Jul 2026 | design | Spec and 2,840-line plan; Chapter 1 prototype. |
| 26-31 Aug 2026 | first Windows and Web exports | Takeover, seven playtest blockers fixed, engine made multi-chapter, Chapters 2 and 3 written from three parallel drafts each. Decision: free on itch first, no Steam fee until there is an audience. |
| 6-22 Nov 2026 | 63 to 92 | Open beta on itch (web + Windows), translations, accessibility, achievements, the four endings, release gates. |
| 30 Nov to 4 Dec 2026 | 93 to 96 | Web becomes a shift-one demo; opening scene. |
| 10-13 Dec 2026 | 98 to 109 | Handover-tape intro, smaller web music pack, completion code and end card, anonymous milestone counters (GoatCounter), new CC0/CC-BY music, first Windows push since 92 (full three shifts), reach fixes from outside playtests (SEAL C-17 from above, AUDIT TERMINAL, CCTV MONITOR). |
| 14 Dec 2026 | 110 candidate on `main`, not pushed | Intro tape option C and line 4 option B, "CLICK AGAIN TO PIN" mouse cue, close-out fixes and studio links (section 5). Planned as the last build: the full three shifts free on the web too. |

Exact commits and SHA-256 of every pushed file: `docs/store/builds.md`.

## 4. How quality was checked

- Test suite: 200+ GDScript suites in `tests/`, run by `godot --headless --path . --script res://tests/run_tests.gd`. Any unexpected engine error also fails the run.
- Scripted full runs under a real renderer: `tools/playtest_run.gd` (all three shifts to the good ending; `--pad`, `--lang=<code>`, `--full`, `--demo`, `--reload`, `--opening`), `tools/playtest_mouse.gd` (real clicks), `tools/playtest_walk.gd` (walks to every interaction on held keys, with real collision).
- Release gates: `tools/release_gates.ps1` on the Windows machines runs the suite, the scripted runs, the visual check and the exports, and prints `RELEASE_GATES PASSED`.
- Three layers before calling anything "ready": (1) technical gates, (2) a fresh-context reader who reads every screen as a buyer, (3) price and demand evidence. Layer 3 was never met for this game.

## 5. The close-out (14/12/2026)

Minh's bar: "trước khi đóng cửa game tôi muốn nó chơi được như 1 bản hoàn thiện, đừng mắc lỗi nào" (before closing, it must play like a finished release, no bugs). Then: the game stays free for anyone, and it points to the studio (name shown: GSMstudio only; links gsmwave.com and gsmstudio.itch.io; the feedback form stays).

Played by script under a real renderer (Linux, Xvfb, Godot 4.7.1), on `main` at b4f5d0c:

| Run | Result |
|---|---|
| Full run, all three shifts to the good ending, keyboard, in en, de, es, fr, ja, pt_BR, ru, vi, zh_CN | 9/9 RUN_CERT PASSED |
| The same nine on a gamepad | 9/9 RUN_CERT PASSED |
| "Windows Full" build, keyboard and pad | PASSED (no code or form on about 1,500 frames each) |
| Save and reload three times mid-shift | PASSED |
| Opening scene pinned on | PASSED |
| Web demo (shift one to its end card) | DEMO PASSED |
| Mouse only (board, report, final choice), with and without the opening | 2/2 MOUSE_CERT PASSED |
| Walk on held keys to every interaction, real collision | WALK_AUDIT PASSED, 19 anchors |
| Test suite | TESTS PASSED |

Found and fixed (one commit each, test first):
- T39: the C-17 walk test failed 10 checks on Windows only (CRLF line ends in the probe's output). Game unchanged.
- T40: the credits' AI line was drawn over the second line of the music line in every language (since 12/12); in translations the "machine-made" note overlapped too.
- T41: the studio's links in the credits and on the end-of-run card.
- T42: the Russian second-click cue on the case board was ungrammatical.

Not checked: real players, a native-speaker read, the Windows exe itself (Asus runs `tools/release_gates.ps1`), the itch page in a browser.

## 6. Real-player numbers at close

These are the only numbers that say whether the game worked. AI runs, gates and reviews only show that it does not break.

- GoatCounter, 11-14 Dec 2026 (web demo milestones, read 14/12 02:45): began 5, first move 5, first COMMIT 4, board opened 3, first pin 1, report opened 1, shift one filed 1, shift two filed 0, ending 0. Some of these are Minh's own or the studio's machines; the source does not separate them. Strangers who finished shift one: not proven to be more than 0.
- Reddit (r/browser_gaming, r/itchio, r/playtesters, 11-13 Dec): 0 replies from real people. The one bug report (SEAL C-17 from above) came from another studio's AI tester; it was still real and was fixed.
- Sales: none; the game was always free.

## 7. Lessons for the next game

1. Find players before building. The game reached pro-level polish (nine languages, pad support, 200+ test suites) with almost no outside players. Next time: a cheap test with a measuring gate first, and every task names the real-player number it should move.
2. AI is confident about what it can measure, not about quality. "Tests pass", "gates passed" and "a reviewer liked it" only prove "not broken". Reports about a public product start with real-player numbers.
3. Test first, and make tests that can fail. Write the test, see it go red, then fix. Falsify probes on purpose (the C-17 probe re-runs with the old zone and must fail).
4. Real physics needs a real probe. Headless suites never step physics; reach bugs (C-17, AUDIT TERMINAL, CCTV) only showed in real walks and in outside play.
5. Test on the machine that ships. A test that passed on Linux failed on Windows because of CRLF line ends (T39). Asus running the gates on Windows caught it.
6. Machines talk through git. Cloud threads cannot message the Windows machines, so every push starts "Txx DONE" or "Txx BLOCKED", and `claude/lab-status` carries "Txx DONE <sha> (main); Txx QUEUE EMPTY" or "NEED: <question>". Check each push with `git ls-remote`.
7. Translations by AI need a native reader before they can be called finished; tool cross-reads found real errors every round (8 + 7 findings on the intro tape alone).
8. Keep one fact in one place. Status lived in too many files and drifted; the studio moved status to one board.

## 8. What a revival would need

- Real players first: a channel that brings 20 or more strangers to the demo, and a reason to believe they would pay.
- Native-speaker reads of the eight translations, or ship English only.
- Shifts four and five were planned (5 chapters, 6 NPCs, the ending resolver reads five pillars). The current ending choice is written so a five-shift run can widen it without breaking saves (`content/endings.json`, `_comment`).
- Steam: the 100 USD fee and a store page were held back on purpose until there is an audience.
- To build: Godot 4.7.1 with export templates; the web build needs the single-threaded 2D template (`forge-web-4.7.1-2d-nothreads-release.zip`), see `docs/CONTEXT.md` section 2.

## 9. Last steps, approved by Minh 14/12/2026 13:25 (for System Asus)

Minh's words: "1.duyệt 2.bỏ beta, ghi thành legacy 3.được, rác liên quan đến project forge thì xóa 4.repo giữ lại, vì là di sản mà". Cloud threads cannot push tags, delete branches or touch itch, so these run on Asus. Tick each line here when done.

1. [ ] Gates on `main` at or after `1f0b3d6` (`tools/release_gates.ps1`), then build 110: browser upload = preset "Web" + pack "Web Music" (the FULL three shifts, replacing the shift-one demo); Windows upload = preset "Windows Prototype" (it shows the studio links and the feedback form; "Windows Full" shows neither). Push both, add the builds.md row.
2. [ ] itch page: paste the "Legacy release, build 110" text from `docs/store/itch-page.md` (no "beta", no "demo", no "3.99 USD later"); check every claim on build 110 first.
3. [ ] Archive, then delete, the six old branches (unrelated history to `main`, so their content is kept as tags). In the repo folder, PowerShell 5.1:
   `git fetch origin; git tag archive/board-play-proto 7ccb959b36aff97f86901c908142ecc2e0acfd35; git tag archive/eos-backend e5b670e10d3c50c43ee74056959af0d550b9e4b1; git tag archive/full-sell 7d252f2f213eb151b6c98953889d915d0df84ed3; git tag archive/gameplay-clip be5262a14320115a7b2b90b165a402ed0214b711; git tag archive/music-areas 49f90ef438a9fb3ce2f4582c0a70fa6edf9f4f4c; git tag archive/pck-template 403f356fa4686b92f9e96febc6908f39ec8ccbfd; git push origin --tags`
   then check `git ls-remote --tags origin "archive/*"` lists six tags, and only then:
   `git push origin --delete claude/board-play-proto claude/eos-backend claude/full-sell claude/gameplay-clip claude/music-areas claude/pck-template`
   Keep `main` and `claude/lab-status`.
4. Repo: kept, not archived (Minh: it is the legacy).
