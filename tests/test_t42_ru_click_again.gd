extends RefCounted

## T42 (14/12/2026): the Russian mouse cue for a second click on a board card
## read "ЕЩЁ КЛИК: ЗАКРЕПИТЬ", flagged as ungrammatical by OpenCode OC-TR3
## (14/12 12:11, a tool, not a native speaker). It now reads
## "ЕЩЁ РАЗ: ЗАКРЕПИТЬ" ("once more: pin"), the tool's own suggestion.

const AGAIN := "CLICK AGAIN TO PIN"


func run(a) -> void:
	TranslationServer.set_locale("ru")
	a.equals(TranslationServer.translate(AGAIN), "ЕЩЁ РАЗ: ЗАКРЕПИТЬ", "ru: the second-click cue reads as a phrase")
	TranslationServer.set_locale("en")
