extends RefCounted

## Lô 42 (hidden, written from lo42\target.json before any change): LOW translation fixes
## and the German AUTHORITY word. Each target is found by its key (JSON key, or .po msgid
## through the TranslationServer), never by line number: it holds exactly the new text and not
## the old text. The skipped items keep the English point "2.0" in the capitals tag (lô 37).
## Fit and glyph coverage are the suite's own tests, not repeated here.

const EDITS := [  # [lang, file, key (JSON key or .po msgid), kind, new text, old text]
	["vi", "localization/ui.vi.po", "PROGRESS SAVED", "po", "ĐÃ LƯU TIẾN ĐỘ", "ĐÃ LƯU TIẾN TRÌNH"],
	["es", "localization/content/es/chapter_3.json", "reports.expendable_subjects.label", "json", "Dos programas, uno que toma prestado del otro: el límite de exposición de la cepa se escribió después de dividirse la serie y se copió a la tripulación, así que un cuidador está habilitado según un límite escrito para un animal.", "Dos programas, uno que toma prestado del otro: el límite de exposición de la cepa se escribió después de dividirse la serie y se copió a la tripulación, así que un cuidador está habilitado a un límite escrito para un animal."],
	["pt_BR", "localization/content/pt_BR/chapter_3.json", "interactions.walk_holding_row.text", "json", "Dez celas conferem com o painel. A cela 14 é uma silhueta atrás de vidro fosco e a cela 11 é uma leitura de massa e um som. A cela 7 está no ciclo de serviço com a janela limpa, e o animal lá dentro limpa um antebraço, sem pressa, como algo faz quando nada está errado. A persiana desce enquanto você ainda está escrevendo.", "Dez celas conferem com o painel. A cela 14 é uma silhueta atrás de vidro fosco e a cela 11 é uma leitura de massa e um som. A cela 7 está no ciclo de serviço com a janela limpa, e o animal lá dentro limpa um antebraço, sem pressa, como faz algo quando nada está errado. A persiana desce enquanto você ainda está escrevendo."],
	["pt_BR", "localization/content/pt_BR/chapter_1.json", "interactions.question_mara.text", "json", "Ela está sentada no piso, de costas contra a armação da gaiola, onde colocam você quando querem você à vista. Ela entrou às 23:18, diz, quando o berço já estava vazio, e não saiu de mãos vazias. O que levou ela não vai dizer: é tudo o que a tripulação dela tem, e depois que é posto no papel passa a ser deles e deixa de existir.", "Ela está sentada no piso, de costas contra a armação da gaiola, onde colocam você quando querem você à vista. Ela entrou às 23:18, diz, quando o berço já estava vazio, e não saiu de mãos vazias. O que levou ela não vai dizer: é tudo o que a equipe dela tem, e depois que é posto no papel passa a ser deles e deixa de existir."],
	["fr", "localization/content/fr/chapter_3.json", "title", "json", "Rangée de détention — Cheptel commun", "Rangée de détention — Souche commune"],
	["fr", "localization/ui.fr.po", "moved / accessed", "po", "déplacé / consulté", "déplacé / accédé"],
	["de", "localization/content/de/chapter_2.json", "clues.second_growth.source.label", "json", "Dr. Sofi Rask", "Dr Sofi Rask"],
	["de", "localization/content/de/chapter_2.json", "clues.rask_culls.source.label", "json", "Dr. Sofi Rask", "Dr Sofi Rask"],
	["de", "localization/content/de/chapter_2.json", "board.nodes.rask.label", "json", "Dr. Sofi Rask", "Dr Sofi Rask"],
	["de", "localization/content/de/chapter_2.json", "reports.rask_sabotage.label", "json", "Dr. Sofi Rask hat einen Nahrungsversuch sabotiert: Rask hat den undosierten Bypass von Bank B selbst eingebaut, damit SG-2 bei der Analyse durchfällt und entfernt wird.", "Dr Sofi Rask hat einen Nahrungsversuch sabotiert: Rask hat den undosierten Bypass von Bank B selbst eingebaut, damit SG-2 bei der Analyse durchfällt und entfernt wird."],
	["de", "localization/ui.de.po", "AUTHORITY", "po", "BEFUGNIS", "ZUSTÄNDIGKEIT"],
	["ru", "localization/content/ru/chapter_1.json", "interactions.recover_audit.prompt", "json", "Восстановить защищённый кэш полномочий?", "Восстановить защищённый кэш санкций?"],
	["ru", "localization/content/ru/chapter_1.json", "clues.camera_2314.source.label", "json", "Монитор камер", "Монитор видеонаблюдения"],
	["ru", "localization/content/ru/chapter_2.json", "clues.second_growth.source.label", "json", "Д-р Sofi Rask", "Dr Sofi Rask"],
	["ru", "localization/content/ru/chapter_2.json", "clues.rask_culls.source.label", "json", "Д-р Sofi Rask", "Dr Sofi Rask"],
	["ru", "localization/content/ru/chapter_2.json", "board.nodes.rask.label", "json", "Д-р Sofi Rask", "Dr Sofi Rask"],
	["ru", "localization/ui.ru.po", "DR. SOFI RASK", "po", "Д-Р SOFI RASK", "DR. SOFI RASK"],
	["ru", "localization/content/ru/chapter_1.json", "clues.crew_ledger.body", "json", "С момента перевода Mara подписала четыре акта о простое. На время двух из них журнал коек показывает её вне смены, спящей. Подпись закрывает простой в тот же день; слушание снимает весь экипаж на целую ротацию и собирает все модифицированные пропуски в одной комнате с Командованием. Экипаж подписывает. Так дешевле, а считать на ряду умеет каждый.", "С момента перевода Mara подписала четыре акта о простое. На время двух из них журнал коек показывает её вне смены, спящей. Подпись закрывает простой в тот же день; слушание снимает весь экипаж на целую ротацию и собирает все модифицированные пропуска в одной комнате с Командованием. Экипаж подписывает. Так дешевле, а считать на ряду умеет каждый."],
	["ru", "localization/content/ru/endings.json", "endings.redirect.cards.2", "json", "MARA: Слушание. Все модифицированные пропуски в одной комнате с Командованием, и на этот раз за простой расписывается Командование.", "MARA: Слушание. Все модифицированные пропуска в одной комнате с Командованием, и на этот раз за простой расписывается Командование."],
	["ja", "localization/content/ja/chapter_1.json", "interactions.question_mara.text", "json", "Maraはケージの枠に背をもたせて、デッキに座っている。人目にさらしておきたい者を座らせる場所だ。入ったのは23:18、架台はもう空だった、とMaraは言う。そして手ぶらでは出てこなかった。持ち出したものの名は言わない。それは乗員に残されたすべてで、書き留められた途端に向こうのものになり、存在しなくなる。", "Maraはケージの枠に背をもたせて、デッキに座っている。人目にさらしておきたい者を座らせる場所だ。入ったのは23:18、架台はもう空だった、とMaraは言う。そして手ぶらでは出てこなかった。持ち出したものの名は言わない。それは班に残されたすべてで、書き留められた途端に向こうのものになり、存在しなくなる。"],
]

const KEPT := [  # [lang, file, key, fragment that must stay]
	["vi", "localization/content/vi/chapter_2.json", "clues.closure_tags.body", "2.0"],
	["pt_BR", "localization/content/pt_BR/chapter_2.json", "clues.closure_tags.body", "2.0"],
	["de", "localization/content/de/chapter_2.json", "clues.closure_tags.body", "2.0"],
	["ru", "localization/content/ru/chapter_2.json", "clues.closure_tags.body", "2.0"],
]


func run(a) -> void:
	var json_cache := {}
	for e in EDITS:
		var lang: String = e[0]
		var path: String = e[1]
		var key: String = e[2]
		var kind: String = e[3]
		var wanted: String = e[4]
		var old: String = e[5]
		var label := "[%s] %s %s" % [lang, path, key]
		if kind == "json":
			if not json_cache.has(path):
				json_cache[path] = JSON.parse_string(FileAccess.get_file_as_string("res://" + path))
			var data = json_cache[path]
			a.is_true(typeof(data) == TYPE_DICTIONARY, "%s parses" % path)
			if typeof(data) == TYPE_DICTIONARY:
				var got := String(data.get(key, ""))
				a.equals(got, wanted, label + " new text")
				a.is_true(got != old, label + " old text gone")
		else:
			TranslationServer.set_locale(lang)
			var got2 := TranslationServer.translate(key)
			a.equals(got2, wanted, label + " new text")
			a.is_true(got2 != old, label + " old text gone")
	for k in KEPT:
		var data2 = JSON.parse_string(FileAccess.get_file_as_string("res://" + String(k[1])))
		var text := String((data2 as Dictionary).get(k[2], "")) if typeof(data2) == TYPE_DICTIONARY else ""
		a.is_true(text.contains(String(k[3])), "[%s] %s %s keeps '%s'" % [k[0], k[1], k[2], k[3]])
	TranslationServer.set_locale("en")
