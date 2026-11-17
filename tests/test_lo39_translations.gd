extends RefCounted

## Lô 39 (hidden; written from the spec and lo39\t1\TASK.md before any code change):
## the new HUD line exists as a UI string and reads in all 8 languages; the old line is untouched.

const NEW_ID := "E · NOTHING TO USE HERE"
const OLD_ID := "E · NOTHING IN REACH — WALK CLOSER"
const WANT := {
	"vi": "E · KHÔNG CÓ GÌ ĐỂ DÙNG Ở ĐÂY",
	"es": "E · NADA QUE USAR AQUÍ",
	"pt_BR": "E · NADA PARA USAR AQUI",
	"fr": "E · RIEN À UTILISER ICI",
	"de": "E · HIER IST NICHTS ZU BENUTZEN",
	"ru": "E · ЗДЕСЬ НЕЧЕГО ИСПОЛЬЗОВАТЬ",
	"zh_CN": "E · 这里没有可用的东西",
	"ja": "E · ここには使えるものがない",
}
const OLD_WANT := {
	"vi": "E · KHÔNG CÓ GÌ TRONG TẦM — LẠI GẦN HƠN",
	"es": "E · NADA AL ALCANCE — ACÉRCATE MÁS",
	"pt_BR": "E · NADA AO ALCANCE — CHEGUE MAIS PERTO",
	"fr": "E · RIEN À PORTÉE — APPROCHEZ-VOUS",
	"de": "E · NICHTS IN REICHWEITE — GEHEN SIE NÄHER HERAN",
	"ru": "E · РЯДОМ НИЧЕГО НЕТ — ПОДОЙДИТЕ БЛИЖЕ",
	"zh_CN": "E · 手边没有可用的东西――再走过去些",
	"ja": "E · 手の届く所に何もない ―― もっとそばへ",
}


func run(a) -> void:
	var pot := FileAccess.get_file_as_string("res://localization/ui.pot")
	a.is_true(pot.contains("msgid \"%s\"\nmsgstr \"\"" % NEW_ID), "ui.pot carries the new string")
	a.is_true(pot.contains("msgid \"%s\"" % OLD_ID), "ui.pot keeps the old string")
	for code in WANT:
		var po := FileAccess.get_file_as_string("res://localization/ui.%s.po" % code)
		a.equals(po.count("msgid \"%s\"\n" % NEW_ID), 1, "[%s] ui.po has the new entry once" % code)
		TranslationServer.set_locale(String(code))
		a.equals(TranslationServer.translate(NEW_ID), String(WANT[code]), "[%s] NOTHING TO USE HERE" % code)
		a.equals(TranslationServer.translate(OLD_ID), String(OLD_WANT[code]), "[%s] NOTHING IN REACH is as it was" % code)
	TranslationServer.set_locale("en")
	a.equals(TranslationServer.translate(NEW_ID), NEW_ID, "[en] reads as itself")
