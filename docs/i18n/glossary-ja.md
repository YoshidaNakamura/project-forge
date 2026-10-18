# 日本語 — 用語集と文体

The translator follows this table so the same thing has the same Japanese
name everywhere. A native reader among the testers reviews it; edit freely.

## Never translated

Codes and identifiers stay exactly as written: BIO-6, C-17, K-BLACK, C0-ASH,
VG-0009, VG-0031, OH-0092, EV-0114, MV-04, MV-06, SB-17, HC-9, GC-6, SG-2,
M-3, R-1, R-4, Lane 2, Bank A, Bank B, Cell 7 (as a number: "7番房"), all
times (23:12), numbers and units. Names stay: Mara Vale, Dr Sofi Rask, Ester
Holm, I. Ilyan, Adeyemi, DV-4. Key names on screen (B, E, L, ENTER, ESC)
stay as keys.

In Japanese this means:

- The letter or number of a place stays Latin and unchanged, after the
  Japanese noun, with no space: Lane 2 → レーン2, Bank A → バンクA, Bay C →
  区画C, Ring B → リングB, Block G → ブロックG, Cell 7 → 7番房. Codes and
  digits are half-width ASCII (C-17, 23:12, 4.1), never the full-width forms
  (Ｃ－１７, ２３：１２): the gate compares them character by character, and
  Forge Pixel draws the ASCII ones.
- Names stay in Latin script exactly as in English, because they are
  printed on the art and on the signatures: never katakana (no マーラ, no
  ラスク). A particle or title follows the name directly, with no space:
  "Maraは", "Rask博士", "Holmの記録庫", "Ilyan主任", "Adeyemiだ". The
  speakers in capitals (MARA, RASK, HOLM) stay as they are; COMMAND is a
  speaker that is not a name and becomes 司令部. A speaker at the start of
  a closing line takes the full-width colon: "MARA：", "司令部：".
- Key names in the interface stay Latin and keep a space between the key and
  the Japanese words after it ("ENTER 続ける", "ESC~ 戻る"): the key-hint
  parser splits on spaces.
- Readouts printed by a machine (the manifest line, the audit cache, the
  lamp, the row board) are translated in the same capitals-and-separators
  layout, codes untouched: "区画C · レーン2 · 異常なし".

## Typography

- Japanese punctuation: 、 and 。; 「」 for speech and quoted words, 『』 for a
  quote inside a quote; ？ only where the English is a question that the
  sentence cannot end in か.
- Dash: "――" (U+2015 twice), never U+2014 (Forge Pixel draws U+2014 as a
  narrow Latin dash). In titles and tags it stands with a space on each side
  ("確定 ―― 時間が進む", "エンディング ―― 服従"); in running prose it is
  set solid ("――そして排水は逆に流れている").
- Common characters only: the cut face holds kana and JIS X 0208's
  first-level kanji. tests/test_cjk_coverage.gd fails on any character it
  lacks; write such a word in kana or choose another (琥珀 → 黄色, 檻 →
  ケージ).
- No ellipsis character, no full-width Latin letters or digits.

## Terms

| English | 日本語 | Note |
|---|---|---|
| shift (the play unit) | 当直 | "Shift one" → "第一当直"; "END OF SHIFT ONE" → "第一当直 終了" |
| night shift | 夜間当直 | |
| case board | 証拠ボード | |
| evidence (card) | 証拠（証拠カード） | |
| clue | 証拠 | the game's clues are its evidence cards |
| conclusion / file a conclusion | 結論 / 結論を提出する | |
| report | 報告書 | "File the report" → "報告書を提出" |
| the record | 記録 | "The shift record closes" → "当直記録を閉じる" |
| on the record (the good ending) | 記録に残す | "ENDING — ON THE RECORD" → "エンディング ―― 記録に残す" |
| shift log | 当直日誌 | |
| COMMIT — TIME ADVANCES | 確定 ―― 時間が進む | the amber tag; "COMMIT" alone → 確定 |
| SUBMIT — … — CANNOT REVISE | 提出 ―― … ―― 修正不可 | |
| READ — FREE | 閲覧 ―― 無料 | |
| action(s) (budget) | 行動 | "one of tonight's 7 actions" → "今夜の行動7回のうち1回" |
| free (costs nothing) | 無料 / 時間はかからない | |
| duty | 任務 | the HUD checklist |
| Command | 司令部 | the ship's authority; "the Command chain", "up the chain", "the chain" → always "司令部系統", never bare 系統 (that is the plant stock) |
| ark ship | 方舟船 | |
| wake cycle | 覚醒サイクル | "before wake cycle" → "覚醒サイクルまでに" |
| cargo bay | 貨物区画 | Cargo Bay C → 貨物区画C; Bay C → 区画C |
| seal / seal breach | 封印 / 封印破り | "the seal was laid again" → "封印は貼り直された" |
| stripe (of a seal) | 封印テープ（テープ） | |
| hazard mark | 危険標示 | |
| seal certificate / recertified | 封印証明書 / 証明書を再発行 | never 再認証 | |
| manifest | 積荷目録 | |
| countersign | 副署 | "COUNTERSIGN I. ILYAN" → "副署 I. ILYAN"; the rubber block → 副署印 |
| lane / lane lock / lane power | レーン / レーンロック / レーン電源 | Lane 2 → レーン2; the transfer lock → 移送ロック |
| cradle | 架台 | cradle 2-4 → 架台2-4 |
| cage (the outer cage) | ケージ（外側ケージ） | |
| badge / badge in | バッジ / バッジで入る | |
| incident | インシデント | |
| stop / stop-order | 停止 / 停止届 | "somebody signs for the stop" → "誰かが停止届に署名する"; "closes a stop" → "停止は片がつく" |
| hearing | 審問 | "sit a hearing" → "審問に出る" |
| berth / wake-tier / hibernation stack | 寝台 / 覚醒優先層 / 冬眠区画 | "general stack" → "一般冬眠区画" |
| growth ring | 育成リング | Growth Ring B → 育成リングB; Ring B → リングB |
| tray / bank | トレイ / バンク | Bank A → バンクA |
| supply loop / dosing loop | 供給ループ / 投与ループ | |
| reclaim (water) | 再生水 | |
| bypass spool / offtake | バイパス管 / 取水口 | |
| die-off / cull | 枯死 / 間引き | |
| second growth | 二次林 | a forestry word ("林業の言葉"): what stands after the first forest is gone |
| stock (shift 2, the plant line) | 系統 | "food stock" → "食用系統"; "the line" → "この系統" |
| stock (shift 3, the held animals; "the crew were always stock") | 家畜 | the same word for the animals and, at the end, for the crew; "holding stock" → "収容家畜" |
| lot / sublot | ロット / サブロット | |
| intake class | 受入区分 | |
| cold line | 低温ライン | |
| holding row / block | 収容列 / ブロック | Holding Row → 収容列; Block G → ブロックG |
| cell | 房 | Cell 7 → 7番房 |
| handler | 飼育係 | MV-series handler → MV系列の飼育係 |
| clearance | 作業許可（許可） | |
| standard (EV-0114, OH-0092) | 基準 | |
| accession | 登録番号 | ORIG-ACC stays as the code |
| retention class | 保存区分 | |
| tombstone (archive) | 墓標 | Holm's "a stone with the number" → "番号を刻んだ石" |
| media fault | 媒体障害 | |
| crew listing | 乗員名簿 | |
| revision stamp / AMENDED | 改訂印 / 改訂済 | |
| alarm / klaxon / lockdown | 警報 / 警笛 / 封鎖 | Amber klaxon → 黄色警笛 |
| within (programme) tolerance | 許容範囲内 / 計画の許容範囲内 | |
| supervisor | 主任 | Bay Supervisor Ilyan → 区画主任Ilyan; "Supervisor Ilyan" → "Ilyan主任" |
| archive keeper | 記録保管係 | |
| ending | エンディング | "ENDING — RUIN" → "エンディング ―― 破滅" |

## Voice

- A dry, procedural duty log: narration and evidence in the plain form
  (だ・である), short sentences, the nouns a records officer would use
  (〜を確認、〜と記録). No slang, no exclamation marks the English does not
  have. No 翻訳調: drop the English's "it is … that" and its strings of
  possessives; let the verb close the sentence.
- The player rarely needs a pronoun. Japanese leaves the subject out; where
  English has "you", the line is built without one ("見つけたときの角度に
  戻す"). The rare unavoidable "you" in a character's mouth is あなた; the
  auditor's gender is never stated.
- Interface lines are terse: imperatives in the dictionary form or nouns
  ("報告書を提出", "戻る"); the conclusions and choices read as a filed
  finding, plain form. The one exception is a commit's question, which asks
  in the ます form, as a game's confirmation does ("記録しますか？"); the free
  reads stay plain ("緑のランプを読む").
- The prompt's verb comes before the fitting's name ("%s %s"), so the verbs
  are written as labels: 調査, 使用, 確認, 会話 ("調査 封印C-17").
- Dialogue natural to each speaker:
  - Ilyan (recorded briefing): a supervisor's clipped orders, plain form
    ("〜を確認しろ", "再確認はするな").
  - Mara: blunt, tired, plain speech ("〜だ", "〜するな"), first person 私.
  - Rask: quiet, exact, a scientist's plain form; first person 私; no
    sentence-final particle that marks a gender (no わ, no ぜ / ぞ).
  - Holm: an older archivist's dry plain form, first person 私.
  - Adeyemi: plain, a little weary; first person 私; no gendered particle
    (Adeyemi's gender is not stated).
  - Command: stiff officialese in である調 ("〜である", "〜とする").
- Keep every line that proves or refutes a conclusion exactly as strong as
  the English: no hedging added (no 〜かもしれない where English states), no
  certainty added.

## Gender

- Mara Vale and Ester Holm are women. Japanese rarely needs to say so; where
  a pronoun is unavoidable, 彼女 is right for them, but the name is usually
  better ("Maraは", "Holmは").
- I. Ilyan is a man (his wife and children are on the receipt): "Ilyan自身の
  姓", "Ilyanの妻と二人の子ども".
- Adeyemi's gender is not stated in English; Adeyemi's own lines carry no
  gendered particle.
- **Dr Sofi Rask uses they/them.** NEVER 彼 or 彼女 for Rask (and not 彼ら,
  which reads as plural). Japanese does not need a pronoun, so every line
  about or by Rask is built without one. The techniques, in order of
  preference:
  1. **Drop the subject** where the sentence already has it: "Raskは顔を上げ
     ない。二次林は林業の言葉だ、と言う。" (the second sentence's speaker is
     carried over).
  2. **Repeat the name**, with or without the title: "とRaskは言う", "Rask博士
     は〜", "Raskは出ていけとは言わない".
  3. **A noun carries the person**: "Raskの間引き台帳", "Raskの数字",
     "Rask博士の署名".
  4. **Restructure** "they ask you not to round their numbers up" → "ただ、
     数字を切り上げないでくれと頼む" (no pronoun, no possessive).
  The same holds in Rask's own speech: first person 私, no わ / ぜ / ぞ.
