extends RefCounted

## Lô 29 (hidden, Game Lab 2, written before any change): build 78's translation
## fixes, from plans\ca-truc\DICH-VUA-1511.md and Game Lab's brief (15/11), each
## wording settled by a fresh reader per language (lo29\CHUOI-DE-XUAT.md). Every
## changed line must read exactly as below; the lines judged better kept stay as
## they were. Fit and glyph coverage are the suite's own tests.
## Round 2 (spec change, 15/11): the pt_BR and de chapter_end.body wordings were
## one line too tall at 150%; the shorter wordings below were measured to fit.
## Round 3 (spec change, 27/11, lô 72 / B12): pt_BR press_rask's first sentence
## read as if the player logs the cull ("enquanto você olha e registra"); it now
## says Rask does ("diante de você e registra isso"). Lô 29's own fix in that line
## ("o único tipo de sucesso a que este anel sobrevive") is unchanged.
## Round 4 (spec change, 27/11, lô 72 round 3, Minh's "Cho làm vòng ba"): the same line
## now says tonight's count in the passive, as the English does ("before tonight's is
## counted"): "antes que a desta noite seja contada", not "antes de contar a desta noite".

const OVERLAY := [  # [lang, chapter, key, wanted]
	["es", "chapter_3", "interactions.read_cell_names.text", "Abajo en el marco, donde no llega la fregona: nombres. No números de entrada: nombres, de tres manos distintas, los más antiguos tachados y rehechos con la letra más nueva que usa la tripulación. Tras la persiana bajada, algo en la celda 7 desplaza su peso mientras los lees. No hace ningún ruido."],
	["pt_BR", "chapter_2", "interactions.press_rask.text", "Rask elimina o terço mais forte do Banco B diante de você e registra isso como mortandade. Quarto desbaste neste ciclo. Um sucesso mais lento, diz, é o único tipo de sucesso a que este anel sobrevive — e escreve a taxa de mortandade de amanhã antes que a desta noite seja contada. O programa lê as perdas como baixo desempenho e planta mais da linhagem. Rask não pede que você saia. Pede que você não arredonde os números para cima."],
	["pt_BR", "chapter_2", "clues.closure_tags.source.label", "Estante de etiquetas da baia de amostras"],
	["pt_BR", "chapter_2", "chapter_end.body", "O Anel B está registrado e fechado para vistoria. Sobre ENSAIO REPROVADO, o cabeçalho do terminal não mudou o turno todo: ANEL B · SEGUNDO CRESCIMENTO · NO PRAZO."],
	["pt_BR", "chapter_2", "clues.index_fail.source.label", "Terminal de índices de nutrientes"],
	["pt_BR", "chapter_3", "clues.concordance_hit.body", "CERTIFICADO DE ENCERRAMENTO M-3. Série VG encerrada, redistribuídos 331 de 331, EV 214, OH 117, RESÍDUO 0 — considerando-se resíduo qualquer tombo que tenha entrado nas duas séries. Consulta VG-0009: dois sucessores vivos, EV-0114 e OH-0092, ambos ORIG-ACC VG-0009, ambos remetendo a uma única caixa na prateleira C-Cold 4."],
	["pt_BR", "chapter_3", "clues.holm_taxonomy.body", "Holm vive de classificar ausências. Uma falha de mídia deixa a linha presente e marcada como ilegível. Um expurgo por retenção deixa uma lápide: número mantido, título substituído. Uma camada de autorização não deixa linha nenhuma e deixa uma contagem de cabeçalho que não bate. O cabeçalho da série OH diz 117. A listagem mostra 116, e não há lápide nenhuma nela."],
	["pt_BR", "chapter_3", "interactions.read_cell_names.text", "Embaixo na armação, onde o esfregão não alcança: nomes. Não tombos — nomes, em três letras diferentes, os mais antigos riscados e refeitos na letra mais nova que a tripulação usa. Atrás da persiana baixada, algo na cela 7 desloca o peso enquanto você os lê. Não faz nenhum som."],
	["de", "chapter_2", "reports.replacement_trial.label", "SG-2 ist ein Stamm, der ein Ökosystem ersetzen soll, scharf gegen die Nahrungsbeete eingesetzt, und sein Ertragsversagen ist das Design selbst: Es erreicht jedes gedruckte Verdrängungsziel."],
	["de", "chapter_2", "chapter_end.body", "Ring B ist protokolliert und zur Erhebung versiegelt. Über VERSUCH GESCHEITERT zeigte die Kopfzeile die ganze Schicht dasselbe: RING B · SEKUNDÄRWUCHS · PLANMÄSSIG."],
]
const PO := [  # [lang, msgid, wanted]
	["es", "Bay Supervisor Ilyan, recorded", "Ilyan, supervisor de la bahía, grabación"],
	["es", "Ring Supervisor Adeyemi, recorded", "Adeyemi, a cargo del anillo, grabación"],
	["es", "Block Supervisor Adeyemi, recorded", "Adeyemi, a cargo del bloque, grabación"],
	["pt_BR", "Bay Supervisor Ilyan, recorded", "Ilyan, supervisor do porão, gravação"],
	["pt_BR", "Ring Supervisor Adeyemi, recorded", "Adeyemi, responsável pelo anel, gravação"],
	["pt_BR", "Block Supervisor Adeyemi, recorded", "Adeyemi, responsável pelo bloco, gravação"],
	["zh_CN", "LEFT/RIGHT~ consider · ENTER! commit", "LEFT/RIGHT~ 斟酌 · ENTER! 执行"],
	["ja", "moved / accessed", "移動 / アクセス"],
	# Spec change, lô 34 (17/11, Game Lab's brief BRIEF-BUILD79-SUA.md fix 2): ru #28,
	# kept here as "решить" until then, now reads "зафиксировать" (reason in
	# plans\ca-truc\DICH-VUA-1511.md, "Còn lại sau build 78"). test_ru_commit_hint
	# checks the endings overlay and the final choice too.
	["ru", "LEFT/RIGHT~ consider · ENTER! commit", "LEFT/RIGHT~ обдумать · ENTER! зафиксировать"],
]
## Kept on purpose (lo29\CHUOI-DE-XUAT.md and KET-QUA.md give the reasons).
const KEPT_PO := [
	["de", "moved / accessed", "bewegt / geöffnet"],
	["ja", "%d made", "%d 件"],
	["zh_CN", "E · NOTHING IN REACH — WALK CLOSER", "E · 手边没有可用的东西――再走过去些"],
]
const KEPT_OVERLAY := [
	["pt_BR", "chapter_1", "clues.manifest_override.title", "Contra-assinatura da transferência"],
	["pt_BR", "chapter_1", "board.nodes.manifest_override.label", "Contra-assinatura da transferência"],
]

func run(a) -> void:
	for row in OVERLAY + KEPT_OVERLAY:
		var path := "res://localization/content/%s/%s.json" % [row[0], row[1]]
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		a.is_true(typeof(data) == TYPE_DICTIONARY, "%s parses" % path)
		if typeof(data) != TYPE_DICTIONARY:
			continue
		a.equals(String(data.get(row[2], "")), String(row[3]), "[%s] %s %s" % [row[0], row[1], row[2]])
	for row in PO + KEPT_PO:
		TranslationServer.set_locale(String(row[0]))
		a.equals(TranslationServer.translate(String(row[1])), String(row[2]), "[%s] '%s'" % [row[0], row[1]])
	TranslationServer.set_locale("en")
	# The ja overlay still says 閲覧ソフト (ザ is not in the cut ja face).
	TranslationServer.set_locale("ja")
	a.is_true(TranslationServer.translate("This browser did not keep your progress. You can play on, but closing the page will lose this shift.").begins_with("この閲覧ソフトは"), "[ja] the save-lost line keeps 閲覧ソフト")
	TranslationServer.set_locale("en")
