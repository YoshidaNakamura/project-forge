extends RefCounted

## The handover tape says what shift one really does. Written by Claude
## (System Asus) on 13/12/2026 before any change, from Minh's choice of
## option C (docs/reviews/intro-fix-options.md, 13/12 22:24) and the reason
## for it (docs/reviews/intro-tape-vs-shift1.md: three of the six lines
## promised something shift one contradicts). Two amendments by Asus, both
## recorded in that file: the camera line stays vague (no name, no time: the
## still is shift one's answer), and the report line does not say "Command"
## (test_intro_cutscene's spoiler list).
## T37 (14/12/2026): the time line is option B of T36 (Minh chose "B", 11:41;
## docs/reviews/intro-fix-options.md): the newcomer had never met the name
## SHIFT LOG, so "The log signs it SHIFT LOG." read as a riddle.

const SCENE := "res://scripts/ui/intro_cutscene.gd"
const LANGS := ["de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const WANT := {
	"ark": "They gave you my nights. Every bunk's shared; someone's asleep in yours.",
	"bay": "Bay C sits at four degrees; just check the seal, not its tag. I caught two wrong tags last week.",
	"camera": "Lane 2's camera keeps a still every few minutes. Sometimes it and the log don't tell the same story. I never learned which was wrong.",
	"time": "Walk and read all you like, that's free. A shift is seven actions: up to six COMMITs, then the report. Everything you find goes in the SHIFT LOG.",
	"decks": "After Bay C you rotate to Growth Ring B, then G. Nobody told me what they keep on G.",
	"report": "At the end you file a report. I never learned who reads it; no answer ever came back. Log only what you can prove.",
}
## What the old tape promised and shift one contradicts.
const GONE := ["empty aisle", "a minute apart", "under your name", "reads every line", "you get seven a night"]
const OLD_OPENERS := [
	"The log signs it SHIFT LOG.",
	"They gave you my nights, then.",
	"Bay C sits at four degrees and the seals fog",
	"Lane 2's camera keeps stills of an empty aisle",
	"Every COMMIT goes in the log under your name",
	"After Bay C they rotate you",
	"Ilyan, the bay super, reads every line",
]


func run(a) -> void:
	var consts: Dictionary = (load(SCENE) as Script).get_script_constant_map()
	var frames: Array = consts.get("FRAMES", [])
	a.equals(frames.size(), WANT.size(), "tape: six frames")
	var english: Array[String] = []
	var seen := {}
	for frame in frames:
		var id := String(frame.get("id", ""))
		a.is_true(not seen.has(id), "tape: frame '%s' appears once" % id)
		seen[id] = true
		var text := String(frame.get("text", ""))
		english.append(text)
		a.is_true(WANT.has(id), "tape: frame '%s' is one of the six" % id)
		a.equals(text, String(WANT.get(id, "")), "tape: frame '%s' says option C's line" % id)
		for phrase in GONE:
			a.is_true(not text.contains(phrase), "tape: '%s' is gone from '%s'" % [phrase, id])
		if id == "camera":
			a.is_true(not text.contains("Mara") and not text.contains("23"), "tape: the camera line names nobody and no time")
	# The budget the tape names is the shift's own.
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/chapter_1.json"))
	a.equals(int(chapter.get("action_budget", -1)), 7, "tape: 'seven actions' is shift one's budget")
	# "Six at most are COMMITs": the sixth spend leaves only the report.
	var report_only_at := -1
	for threshold in chapter.get("thresholds", []):
		if "report_only" in (threshold as Dictionary).get("set_flags", []):
			report_only_at = int((threshold as Dictionary).get("at_action", -1))
	a.equals(report_only_at, 6, "tape: 'six at most are COMMITs' is where shift one turns report-only")
	# Every language carries the new lines, and names the log the game's way.
	for lang in LANGS:
		TranslationServer.set_locale(lang)
		var log_name := String(TranslationServer.translate("SHIFT LOG"))
		var button := String(TranslationServer.translate("COMMIT"))
		for frame in frames:
			var text := String(frame.get("text", ""))
			var shown := String(TranslationServer.translate(text))
			a.is_true(shown != text and not shown.is_empty(), "tape: %s has '%s' translated" % [lang, String(frame.get("id", ""))])
			if String(frame.get("id", "")) == "time":
				a.is_true(shown.contains(button), "tape: %s time line names the button as the game does (%s): '%s'" % [lang, button, shown])
				a.is_true(shown.contains(log_name), "tape: %s time line names the log as the game does (%s): '%s'" % [lang, log_name, shown])
	TranslationServer.set_locale("en")
	# No stale lines left behind for translators or the extractor.
	for file in ["ui.pot"] + LANGS.map(func(l): return "ui.%s.po" % l):
		var body := FileAccess.get_file_as_string("res://localization/" + file)
		a.is_true(not body.is_empty(), "tape: %s is readable" % file)
		for opener in OLD_OPENERS:
			a.is_true(not body.contains(opener), "tape: %s no longer carries '%s'" % [file, opener])
		for id in WANT:
			a.is_true(body.contains("msgid \"" + String(WANT[id]).replace("\\", "\\\\").replace("\"", "\\\"") + "\""), "tape: %s has the msgid for '%s'" % [file, id])
