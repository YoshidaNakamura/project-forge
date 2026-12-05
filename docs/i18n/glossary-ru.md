# Русский — глоссарий и стиль

The translator follows this table so the same thing has the same Russian
name everywhere. A native reader among the testers reviews it; edit freely.

## Never translated

Codes and identifiers stay exactly as written: BIO-6, C-17, K-BLACK, C0-ASH,
VG-0009, VG-0031, OH-0092, EV-0114, MV-04, MV-06, SB-17, HC-9, GC-6, SG-2,
M-3, R-1, R-4, Lane 2, Bank A, Bank B, Cell 7 (as a number: "камера 7"), all
times (23:12), numbers and units. Names stay: Mara Vale, Dr Sofi Rask, Ester
Holm, I. Ilyan, Adeyemi, DV-4. Key names on screen (B, E, L, ENTER, ESC)
stay as keys.

In Russian this means:

- The letter or number of a place stays Latin and unchanged; the noun in
  front of it is translated: Lane 2 → коридор 2, Bank A → секция A, Bay C →
  отсек C, Ring B → кольцо B, Block G → блок G, Cell 7 → камера 7. The
  letters are Latin (A, B, C, G), never the Cyrillic look-alikes (А, В, С).
- Decimals in running text take the Russian comma: 4,1, 2,4 м (batch 37:
  tools/check_translations.py reads 4,1 as 4.1). The printed tag fields
  keep the point, as a readout: «РАССЕЛЕНИЕ ≥ 2.0 м». Codes, times and
  whole numbers stay exactly as written.
- Names stay in Latin script, exactly as in English, because they are
  printed on the art and on the signatures. They are indeclinable foreign
  names: "доктор Rask", "смотритель Holm", "пропуск Mara Vale", "начальник
  Ilyan", "подпись Rask". A sentence is built so that the case is carried by
  the title or the noun in front of the name, not by an ending on the name.
  The speakers in capitals (MARA:, RASK:, HOLM:) stay as they are; COMMAND:
  is a speaker that is not a name and becomes КОМАНДОВАНИЕ:.

## Terms

| English | Русский | Note |
|---|---|---|
| shift (the play unit) | смена | "Shift one" → "Смена первая"; "END OF SHIFT ONE" → "КОНЕЦ ПЕРВОЙ СМЕНЫ" |
| night shift | ночная смена | |
| case board | доска улик | |
| evidence (card) | улика (карточка улики) | |
| clue | улика | the game's clues are its evidence cards |
| conclusion / file a conclusion | вывод / подать вывод | |
| report | рапорт | "File the report" → "Подать рапорт" |
| the record | протокол | "The shift record closes" → "Протокол смены закрыт" |
| on the record (the good ending) | под протокол | "ENDING — ON THE RECORD" → "ФИНАЛ — ПОД ПРОТОКОЛ" |
| shift log | журнал смены | |
| COMMIT — TIME ADVANCES | ФИКСАЦИЯ — ВРЕМЯ ИДЁТ | the amber tag; "COMMIT" alone → ФИКСАЦИЯ |
| SUBMIT — … — CANNOT REVISE | ПОДАЧА — … — БЕЗ ПРАВА ПРАВКИ | |
| READ — FREE | ЧТЕНИЕ — БЕСПЛАТНО | |
| action(s) (budget) | действие | "one of tonight's 7 actions" → "одно из 7 действий этой ночи" |
| free (costs nothing) | бесплатно / ничего не стоит | |
| duty | задача | the HUD checklist |
| Command | Командование | the ship's authority; "the Command chain" → "цепочка Командования" |
| ark ship | ковчег | |
| wake cycle | побудка | "before wake cycle" → "до побудки" |
| cargo bay | грузовой отсек | Cargo Bay C → Грузовой отсек C; Bay C → отсек C |
| seal / seal breach | пломба / вскрытие пломбы | "the seal was laid again" → "пломбу наложили заново" |
| stripe (of a seal) | полоса | |
| seal certificate / recertified | сертификат пломбы / сертификат переоформлен | |
| manifest | манифест | |
| countersign | виза (завизировать) | "COUNTERSIGN I. ILYAN" → "ВИЗА I. ILYAN"; the rubber block → штамп визы |
| lane / lane lock / lane power | коридор / шлюз коридора / питание коридора | Lane 2 → коридор 2; the transfer lock → шлюз передачи |
| cradle | ложемент | cradle 2-4 → ложемент 2-4 |
| cage (the outer cage) | решётка (внешняя решётка) | |
| badge / badge in | пропуск / проходить по пропуску | |
| incident | инцидент | |
| stop / stop-order | простой / акт о простое | "somebody signs for the stop" → "кто-то расписывается за простой" |
| hearing | слушание | |
| berth / wake-tier / hibernation stack | место / ярус пробуждения / гибернационный ярус | |
| growth ring | кольцо выращивания | Growth Ring B → Кольцо выращивания B; Ring B → кольцо B |
| tray / bank | лоток / секция | Bank A → секция A |
| supply loop / dosing loop | контур подачи / контур дозирования | |
| reclaim (water) | оборотная вода | |
| bypass spool / offtake | байпас / отвод | |
| die-off / cull | отмирание / выбраковка | |
| second growth | вторичная поросль | a forestry word: "слово лесоводов" |
| stock (shift 2, the plant line) | культура, линия | "food stock" → "пищевая культура" |
| stock (shift 3, the held animals; "the crew were always stock") | поголовье | the same word for the animals and, at the end, for the crew |
| lot / sublot | партия / подпартия | |
| intake class | класс приёмки | |
| cold line | холодная линия | |
| holding row / block | ряд содержания / блок | Holding Row → Ряд содержания; Block G → блок G |
| cell | камера | |
| handler | служитель | MV-series handler → служитель серии MV |
| clearance | допуск | |
| standard (EV-0114, OH-0092) | норматив | |
| accession | шифр хранения (шифр) | ORIG-ACC stays as the code |
| retention class | класс хранения | |
| tombstone (archive) | надгробие | Holm's "a stone with the number" → "камень с номером" |
| media fault | сбой носителя | |
| crew listing | список экипажа | |
| revision stamp / AMENDED | штамп редакции / ИЗМЕНЁН | |
| alarm / klaxon / lockdown | тревога / ревун / блокировка | Amber klaxon → жёлтый ревун |
| within (programme) tolerance | в норме / в пределах нормы программы | not "допуск", which is clearance |
| supervisor | начальник | Bay Supervisor Ilyan → начальник отсека Ilyan |
| archive keeper | смотритель архива | смотритель Holm |
| ending | финал | "ENDING — RUIN" → "ФИНАЛ — РАЗРУХА" |

## Voice

- The register of a Russian duty log (вахтенный журнал, рапорт): dry,
  procedural, a records officer's hand. Short sentences, passive and
  impersonal constructions where a log would use them ("Пломба наложена
  после…", "Ничто не указывает, кем"). No slang, no exclamation marks the
  English does not have.
- The player is addressed as "вы" (formal). The auditor's gender is never
  stated, and "вы" takes the plural past tense ("вы нашли"), which carries
  no gender.
- Spaced em dash ( — ) where the English has one; «ёлочки» for quoted words
  and speech; ё is always written where it belongs (ещё, всё, её, идёт).
- Keep every line that proves or refutes a conclusion exactly as strong as
  the English — no hedging added, no certainty added.

## Gender

- Mara Vale and Ester Holm are women: feminine agreement ("она вошла",
  "Holm вырезала сама", "я взяла").
- I. Ilyan is a man (his wife and children are on the receipt): masculine.
- Adeyemi's gender is not stated in English; Adeyemi's own lines are built
  without a gendered past tense ("меня перевели вместе с поголовьем").
- **Dr Sofi Rask uses they/them.** Russian past tense and short adjectives
  are gendered, and "они" for one person reads as plural, so every line
  about or by Rask is built so that no form agrees with Rask at all. Never
  give Rask masculine or feminine agreement. The techniques, in order of
  preference:
  1. **Present tense** (not gendered in Russian): "Rask не поднимает
     глаз", "говорит Rask", "Rask выбраковывает сильнейшую треть".
  2. **A noun carries the person**: "подпись Rask", "журнал выбраковки
     Rask", "по словам Rask", "просьба Rask".
  3. **Passive or impersonal**: "байпас установлен лично доктором Rask"
     (the noun "доктор" is a title, not agreement), "ущерб списан на
     заражение".
  4. **Another subject for the verb** in Rask's own speech: "эта линия у
     меня росла на оборотной воде" (the verb agrees with "линия"), "лоток,
     куда девять дней по моей забывчивости не шла вода" instead of "я
     забыл(а)".
  Avoid "сам/сама", "один/одна", "готов/готова", "уверен/уверена" for
  Rask; avoid "он/она"; repeat "Rask" or "доктор Rask" instead of a
  pronoun, as the Vietnamese does.
