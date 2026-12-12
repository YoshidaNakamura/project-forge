# GB-BE1

Changed `scripts/ui/board_canvas.gd`: added `HOW_TO_GATHER`, static `empty_note_lines` (connections tab keeps `NO_LINKS_YET`; evidence tab is `NOTHING_YET` then `HOW_TO_GATHER`, via `TranslationServer.translate`), and `_draw_offers` draws those lines in `INK_FAINT` at step `ceil(font height) + LINE_SPACING`. Added the msgid to `localization/ui.pot` and the eight `ui.<lang>.po` files, using each file's existing COMMIT and shift-log words. Tests were not edited. `NOTHING_YET` and `NO_LINKS_YET` are unchanged.

English (64 characters): Evidence comes from a COMMIT. A free read goes to the shift log.

de: Beweise kommen von einem FESTLEGEN. Freies Lesen geht ins Schichtprotokoll.
es: La prueba sale de un CONFIRMAR. Una lectura libre va a la bitácora.
fr: Une pièce vient d'un VALIDER. Une lecture libre va au journal de quart.
ja: 証拠は確定から来る。無料の閲覧は当直日誌に残る。
pt_BR: A prova vem de um CONFIRMAR. Uma leitura livre vai ao diário.
ru: ФИКСАЦИЯ даёт улики. Свободное чтение идёт в журнал смены.
vi: Chứng cứ đến từ XÁC NHẬN. Đọc miễn phí vào nhật ký ca.
zh_CN: 证据来自执行。免费翻看记入值班日志。

Godot NOT RUN. No `godot` binary on this machine, so the suite was not run. This is not `TESTS PASSED`.

Checked without the engine: the line names COMMIT and shift log and is within 80 characters; each catalogue has that msgid and a one-line msgstr that is not the English sentence; those letters already appear in the catalogues. Unsure: whether a 120px wrap keeps "Nothing gathered yet." as the first line, and whether the line step matches the font on screen.
