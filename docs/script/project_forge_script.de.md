# Project Forge - das vollständige Skript (Deutsch)

Erzeugt von tools/export_script.py --locale de aus content/*.json über die Übersetzung localization/content/de/ - nicht von Hand bearbeiten.

Ein Detektivspiel in der Nachtschicht auf einem Archenschiff, in drei Schichten (etwa vierzig Minuten). Die Spielfigur prüft Akten: Gehen, Lesen und das Ordnen von Beweisen auf einer Falltafel kosten nichts; das Festlegen eines Befunds verbraucht eine von wenigen Aktionen und bringt die Schicht voran. Jede Schicht endet, wenn ein Befund eingereicht wird; keine Schicht sagt, ob er richtig war. Nach der dritten stellt das Spiel eine letzte Frage mit vier Antworten, und das Ende hängt von der Antwort ab und davon, wie viele der drei eingereichten Befunde richtig waren. Figuren: die Prüfperson (die Spielfigur, ohne Namen); Mara Vale (sie), Frachtarbeiterin in Laderaum C; I. Ilyan, der Laderaumleiter (nur als Aufzeichnung zu hören); Dr Sofi Rask (im Englischen they/them), die wissenschaftliche Kraft des Anbaurings; Ester Holm (sie), die Archivarin im Verwahrblock; Adeyemi, Leitung der späteren Schichten; DV-4, ein verwahrtes Subjekt im Verwahrtrakt; das Kommando, die Autorität über allen.


---

## Schicht 1 - Laderaum C — Siegelbruch

**Die Frage dieser Schicht:** Wer hat den Siegelbruch verursacht, und warum zeigen die Akten auf Mara Vale?

**Aktionen:** 7 Aktionen, die Zeit vergehen lassen.

### Einweisung (Laderaumleiter Ilyan, Aufzeichnung)

> Nachtschicht, Laderaum C. Ab dreiundzwanzig Uhr bin ich nicht mehr auf dem Deck, also bekommen Sie das als Aufzeichnung: Siegel C-17 prüfen, BIO-6 mit dem Manifest abgleichen, Bahn 2 bestätigen. Was schon gegengezeichnet ist, ist schon abgeglichen — nicht neu aufrollen. Protokollieren Sie nur, was Sie beweisen können. Das Kommando will den Laderaum vor dem Weckzyklus frei haben.

### So läuft die Schicht (eigene Seite, nach der Einweisung)

> Gehen, Lesen und die Falltafel kosten nichts. Alles, was mit FESTLEGEN markiert ist, verbraucht eine der 7 Aktionen dieser Nacht. Reichen Sie Ihren Bericht über die Falltafel (B) ein. Bevor Sie einreichen, bleibt Raum für eine Sache, um die Sie niemand gebeten hat.

### Aufgaben im HUD

- Siegel C-17 prüfen
- Container BIO-6 abgleichen
- Transferbahn bestätigen

### Was die Spielfigur tun kann

Jeder Eintrag ist eine Einrichtung oder eine Person im Raum. *Festlegen*-Einträge verbrauchen eine Aktion und bringen die Schichtuhr voran; *Lesen*-Einträge kosten nichts. Bedingungen sagen, was zuvor geschehen sein muss.

#### seal_c17 (Objekt, festlegen - Zeit vergeht)

*geschlossen nach: seal_logged, report_only*

Frage: „Den Zustand von Siegel C-17 und des Decks dahinter protokollieren?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Äußerer Streifen über der Gefahrenmarkierung, ein Zug, kein Schnitt. Auf dem Deck: eine gerade Schmelzspur von Halterung 2-4 zur Transferschleuse und eine Reihe Stiefelabdrücke, hinein und hinaus durch den Käfig. Der Streifen wurde gelegt, nachdem die Halterung leer war. Nichts hier sagt, von wem.

*Beweisstück abgelegt:* **Siegel C-17, nachträglich erneuert** (von Siegel C-17)

> Der äußere Streifen läuft über die innere Gefahrenmarkierung statt darunter, ein warmer Zug von Ecke zu Ecke, ohne Schnitt und ohne Ablösung. Innen führt eine Schmelzspur von Halterung 2-4 in einem einzigen geraden Zug zur Transferschleuse, nirgends eine Biegung und zu beiden Seiten keine Radspuren. Eine einzige Reihe Stiefelabdrücke kreuzt diese Spur vom äußeren Käfig her, endet an der leeren Halterung und führt durch den Käfig wieder hinaus.

#### cargo_terminal (Terminal, festlegen - Zeit vergeht)

*braucht: seal_logged; geschlossen nach: manifest_checked, report_only*

Frage: „Die Transferzeile von BIO-6 in Ihr Schichtprotokoll übernehmen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> MANIFEST BIO-6 · TEILLOS 6-C · ORIG-ACC VG-0031 | 23:10 HALTEN | 23:12 TRANSFER | KLASSE K-BLACK | BEDIENER — | GEGENZEICHNUNG I. ILYAN. Ein Teillos ist ein Anteil eines Loses; ORIG-ACC nennt die Signatur, unter der das Los zuerst abgelegt wurde. Die Transferzeile ist über die Tinte der Gegenzeichnung gedruckt, nicht darunter. Der Stempel liegt im offenen Fach neben einem Beleg über einen Kojentransfer für drei Kryonummern unter seinem eigenen Nachnamen. Auf seiner Karte der Ausnahmeklassen ist K-BLACK durchgestrichen und nie ersetzt.

*Beweisstück abgelegt:* **Gegenzeichnung, überdruckt** (von Frachtterminal)

> BIO-6 steht ab 23:10 auf HALTEN und ab 23:12 auf TRANSFER, Klasse K-BLACK. Das Bedienerfeld ist leer, nicht maskiert — dort wurde nie etwas eingetippt. Die Gegenzeichnung des Leiters darunter ist ein Gummistempel, und die gedruckte Transferzeile läuft über die Tinte: I. Ilyans Name stand also auf dem Blatt, bevor der Transfer dort stand. Auf seiner Karte der Ausnahmeklassen, darüber angeklebt, tragen vier Klassen eine Durchwahl in seiner Handschrift; die von K-BLACK ist durchgestrichen und nie ersetzt, also kann keine Karte an seinem Schreibtisch einen K-BLACK-Transfer autorisieren.

#### cargo_terminal (Terminal, festlegen - Zeit vergeht)

*braucht: audit_recovered; geschlossen nach: side_channel_spent, receipt_pulled, report_only*

Frage: „Den Beleg über den Kojentransfer aus Ilyans Fach ziehen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> KOJENTRANSFER 88-C · drei Kryonummern, Nachname ILYAN · allgemeiner Stapel zu geschützter Weckstufe · GENEHMIGT, Kommandokette · keine Gebühr verbucht. Datiert auf dieselbe Woche, in der die K-BLACK-Durchwahl auf seiner Karte durchgestrichen wurde. Drei Kojen: seine Frau und seine zwei Kinder. Nichts daran ist unregelmäßig. Das war der Preis seines Schweigens. Sie legen den Beleg im selben Winkel zurück, in dem Sie ihn gefunden haben.

*Beweisstück abgelegt:* **Drei Kojen, hochgestuft, kostenlos** (von Frachtterminal)

> Ilyans Frau und seine zwei Kinder wurden vom allgemeinen Kälteschlafstapel in die geschützte Weckstufe verlegt, auf eine Genehmigung der Kommandokette ohne verbuchte Gebühr, datiert auf dieselbe Woche, in der die K-BLACK-Durchwahl auf seiner Karte durchgestrichen wurde. Nichts auf dem Beleg ist unregelmäßig. Das war der Preis seines Schweigens.

#### mara (Dialog, festlegen - Zeit vergeht)

*braucht: manifest_checked; geschlossen nach: mara_questioned, report_only*

Frage: „Mara nach den Stiefelabdrücken in C-17 fragen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Sie sitzt auf dem Deck, den Rücken am Käfigrahmen, wo man einen hinsetzt, wenn man einen sichtbar haben will. Sie sei um 23:18 hineingegangen, sagt sie, als die Halterung schon leer gewesen sei, und nicht mit leeren Händen herausgekommen. Was sie genommen hat, nennt sie nicht: Es ist alles, was ihre Crew hat, und sobald es aufgeschrieben ist, gehört es denen und hört auf zu existieren.

#### mara (Dialog, festlegen - Zeit vergeht)

*braucht: audit_recovered; geschlossen nach: side_channel_spent, mara_lingered, report_only*

Frage: „Bei Mara bleiben, solange der Laderaum geschlossen ist?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Sie spricht mehr mit dem Käfigrahmen als mit Ihnen. Vier Stopp-Anordnungen seit ihrer Versetzung unterschrieben — zwei davon für Schichten, die sie laut Kojenprotokoll verschlafen hat, weil eine Unterschrift einen Stopp schließt und eine Anhörung die ganze Crew mit dem Kommando in einen Raum stellt. Sie fragen, warum die Crew weiter unterschreibt. Mara sieht Sie an, wie man jemanden ansieht, der fragt, warum das Deck aus Metall ist.

*Beweisstück abgelegt:* **Vier Unterschriften, zwei Alibis** (von Mara Vale)

> Mara hat seit ihrer Versetzung vier Stopp-Anordnungen unterschrieben. Für zwei davon führt das Kojenprotokoll sie als dienstfrei und schlafend. Eine Unterschrift schließt einen Stopp noch am selben Tag; eine Anhörung stellt die ganze Crew für eine Rotation still und setzt jeden modifizierten Ausweis mit dem Kommando in einen Raum. Die Crew unterschreibt. Es ist billiger, und jeder in der Reihe kann rechnen.

#### surveillance_station (Bild, festlegen - Zeit vergeht)

*braucht: mara_questioned; geschlossen nach: camera_checked, report_only*

Frage: „Das Standbild von 23:14, Bahn 2, archivieren?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> STANDBILD 23:14:02 · BAHN 2 · Bildintegrität bestätigt. Halterung 2-4 leer, Klemmen offen, Bahnsperre zu. Mara Vale mit einem Handwagen im Gang jenseits der Grenzlinie, der Käfig zwischen ihr und der Halterung geschlossen.

*Beweisstück abgelegt:* **Halterung 2-4, leer um 23:14** (von CCTV-Monitor)

> Standbild 23:14:02, Bahn 2, Bildintegrität bestätigt. Halterung 2-4 ist leer, ihre Rückhalteklemmen stehen offen; die Bahnsperre dahinter ist zu. Mara Vale steht mit einem Handwagen im Gang jenseits der Grenzlinie, und der äußere Käfig zwischen ihr und der Halterung ist geschlossen.

#### cargo_terminal (Terminal, festlegen - Zeit vergeht)

*braucht: camera_checked; geschlossen nach: audit_recovered, report_only*

Frage: „Den geschützten Autorisierungs-Cache wiederherstellen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> AUDIT-CACHE · LADERAUM C | 23:12 Bahnstrom, Bahn 2, Schlüssel C0-ASH, Klasse K-BLACK | 23:14 Transfer bestätigt | 23:16 Zertifikat Siegel C-17 neu ausgestellt | 23:18 äußerer Käfig, Ausweis MV-04 (VALE, M.) | 23:19 Vorfall SB-17 gegen MV-04 eröffnet. Das Bedienerfeld, das Ihr Manifest leer ließ, ist hier ausgefüllt: ein C0-Schlüssel, also einer des Kommandos.

*Beweisstück abgelegt:* **Das Bedienerfeld, eine Ebene höher** (von Audit-Cache des Frachtterminals)

> Der Cache enthält, was das Arbeitsmanifest leer ließ: 23:12, Bahnstrom auf Bahn 2, Schlüssel C0-ASH, Klasse K-BLACK. Dann 23:14 Transfer bestätigt, 23:18 äußerer Käfig geöffnet mit Ausweis MV-04, 23:19 Vorfall SB-17 gegen MV-04 eröffnet wegen Verlust der Siegelintegrität an C-17. Drei Zeilen über dem Vorfall: das Siegelzertifikat von C-17, um 23:16 neu ausgestellt. C0-Schlüssel gehören dem Kommando; kein Schreibtisch auf diesem Deck hat einen.

#### seal_lamp (Objekt, kostenlos)

Frage: „Die grüne Lampe am Siegel ablesen“

> Die Lampe am Rahmen neben Siegel C-17 leuchtet grün: LADERAUM C · BAHN 2 · FREI. Eine Handbreit daneben wurde das Siegel, für das sie bürgt, aufgeschnitten und in einem einzigen frischen Streifen neu gelegt.

#### report_panel (Bericht, festlegen - Zeit vergeht)

*braucht: audit_recovered; geschlossen nach: report_submitted*

Frage: „Diesen Bericht sperren und die Schicht beenden?“

Bestätigung: „EINREICHEN — ZEIT VERGEHT — ENDGÜLTIG“

> Das Schichtprotokoll wird geschlossen. Laderaum C bleibt unter Vorfall SB-17 offen.

### Alarme während der Schicht

**Nach Aktion 3 - AKTION 3 — Laderaum C in Siegelprüfung**

*Untertitel:* [Gelbes Signalhorn: Siegelprüfung für Laderaum C ausgerufen]

MARA:
> Da ist es. Dieser Ton heißt, der Laderaum steht still und jemand unterschreibt für den Stillstand, damit niemand vor eine Anhörung muss. Den hier wollen sie vor dem Weckzyklus unterschrieben haben.

**Nach Aktion 6 - AKTION 6 — Laderaum C zur Untersuchung versiegelt**

*Untertitel:* [Schottverriegelung: Laderaum C zur Untersuchung versiegelt]

MARA:
> Sie haben uns damit eingeschlossen. Was Sie schreiben, ist die einzige Fassung dieser Nacht, die diesen Laderaum verlässt, und was ich aus C-17 geholt habe, kommt nicht hinein. Schreiben Sie, was auf dem Deck liegt.

### Die Falltafel

Felder, die vor dem Einreichen gefüllt werden:

- **Wer hat den protokollierten Bruch verursacht?** - nimmt Evidence
- **In welcher Reihenfolge geschah es?** - nimmt Time, Evidence
- **Warum wurde der Vorfall so erfasst?** - nimmt Evidence

### Befunde im Bericht (einer wird eingereicht)

1. Mara Vale ging durch den Käfig in C-17, schob BIO-6 mit einem Gegenzeichnungsstempel hinaus, der im Fach des Leiters lag, und erneuerte das Siegel hinter sich; das Kommando versiegelte den Laderaum, um den Verlust einzudämmen.
2. BIO-6 verließ Bahn 2 um 23:12 mit Bahnstrom des Kommandos, und das Siegel wurde um 23:16 neu zertifiziert. Der Bruch, der um 23:19 auf Maras Ausweis gebucht wurde, kam nach beidem: eine Vertuschung, keine Ursache.
3. Leiter Ilyan schickte BIO-6 um 23:12 selbst über Bahn 2, mit seiner eigenen Gegenzeichnung, bezahlt mit den drei Kojen auf dem Beleg in seinem Fach, und ließ den Bruch auf Maras Ausweis fallen.

### Nach dem Einreichen - BERICHT EINGEREICHT — ERSTE SCHICHT

> Ihr Bericht geht in die Kommandokette. Laderaum C bleibt versiegelt; C-17 behält den Streifen, den jemand anders gelegt hat. BIO-6 wird um 04:40 auf der Kühllinie verbucht: Teillos 6-C, Klasse K-BLACK, Ziel Anbauring B.

KOMMANDO:
> KOMMANDO: Laderaum C liegt innerhalb der Programmtoleranz. Vorfall SB-17 bleibt bis zur Prüfung gegen Ausweis MV-04 bestehen; Ihr Bericht ist ihm als Anlage beigefügt.

> MARA: Was ich da rausgetragen habe, steht immer noch nirgends, und nur deshalb gibt es das noch. Suchen Sie nicht danach.

### Schlusskarte - ENDE DER ERSTEN SCHICHT

> Laderaum C ist versiegelt, Mara Vale weiter unter Vorfall SB-17 geführt. Die grüne Lampe am Siegel zeigte die ganze Schicht dasselbe: LADERAUM C · BAHN 2 · FREI.


---

## Schicht 2 - Anbauring B — Sekundärwuchs

**Die Frage dieser Schicht:** Soll das Bioprogramm die Kolonie ernähren oder ein Ökosystem ersetzen?

**Aktionen:** 7 Aktionen, die Zeit vergehen lassen.

### Einweisung (Adeyemi, Leitung Ring, Aufzeichnung)

> Nachtschicht, Anbauring B, zwei Wochen nachdem das Los aus Laderaum C heraufkam. Bank A ist wieder ausgefallen, und der Rationsrat will bis zum Weckzyklus eine Zahl. Prüfen Sie den Versorgungskreislauf, gehen Sie die Grenzschalen ab, lesen Sie die Indizes ab. Protokollieren Sie nur, was Sie beweisen können.

### So läuft die Schicht (eigene Seite, nach der Einweisung)

> Wie zuvor: Nur FESTLEGEN verbraucht die 7 Aktionen dieser Nacht. Bevor Sie einreichen, bleibt Raum für eine Sache, um die Sie niemand gebeten hat.

### Aufgaben im HUD

- Versorgungskreislauf prüfen
- Grenzschalen inspizieren
- Nährstoffindizes ablesen

### Was die Spielfigur tun kann

Jeder Eintrag ist eine Einrichtung oder eine Person im Raum. *Festlegen*-Einträge verbrauchen eine Aktion und bringen die Schichtuhr voran; *Lesen*-Einträge kosten nichts. Bedingungen sagen, was zuvor geschehen sein muss.

#### dosing_manifold (Objekt, festlegen - Zeit vergeht)

*geschlossen nach: supply_logged, report_only*

Frage: „Die Versorgung beider Bänke protokollieren?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Bank A: dosiert, gefärbt, achtzehn Grad. Bank B: Bypass vor dem Injektor, rohes Recyclingwasser, elf Grad. Die Farbe an der Manschette ist unversehrt. Das hat niemand nachgerüstet.

*Beweisstück abgelegt:* **Undosierter Bypass** (von Dosierstation)

> Der Nährstoffinjektor versorgt nur Bank A. Bank B zieht aus einem Bypass, der vor ihm abgezweigt ist: rohes Recyclingwasser, ungefärbt, elf Grad. Die Manschette trägt den Originalstempel des Herstellers, und die Farbe über der Fuge ist unversehrt.

#### dosing_manifold (Objekt, festlegen - Zeit vergeht)

*braucht: bay_opened; geschlossen nach: side_channel_spent, return_traced, report_only*

Frage: „Die kalte Rücklaufleitung bis zu ihrem Abzweig verfolgen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Die Rücklaufleitung läuft elf Meter über die Recyclingverbindung hinaus, für die sie beschriftet ist, und mündet in einen verschlossenen Abzweig — Messgerät montiert, Ventil von der anderen Seite gesperrt. Das Kommando zieht sein Wasser stromab vom Wuchs, nachdem der Ring es gereinigt hat. Wer die andere Seite hält, misst, was das Wasser hinausträgt.

*Beweisstück abgelegt:* **Ein Abzweig hinter der Verbindung** (von Dosierstation)

> Der kalte Rücklauf mündet hinter seiner beschrifteten Verbindung in einen verschlossenen Abzweig, mit Messgerät auf der anderen Seite. Ein Teil des Wassers von Ring B verlässt den Kreislauf erst, nachdem es durch den Sekundärwuchs gelaufen ist — abgezogen von jemandem mit Schlüsseln, die der Ring nicht hat, der misst, was das Wasser hinausträgt.

#### boundary_aisle (Objekt, festlegen - Zeit vergeht)

*braucht: supply_logged; geschlossen nach: trays_logged, report_only*

Frage: „Den Zustand der Grenzschalen festhalten?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Die Front ist seit der letzten Schicht zwei Reihen vorgerückt. In den Nachpflanzstopfen ist nichts gekeimt. Die Wurzelmatte überquert trockenes Deck gegen den Abfluss und gegen die Luft. Darüber saugt die Luftrückführung des Decks direkt über dem Blätterdach ab.

*Beweisstück abgelegt:* **Vorrückende Absterbefront** (von Grenzgang)

> Bank A stirbt entlang einer geraden Kante, die seit der letzten Schicht zwei Schalenreihen vorgerückt ist. Die Stängel stehen, aber das Mark ist weg. Die Wurzelmatte von Bank B läuft ohne Unterbrechung über vierzig Zentimeter trockenes Deck — und der Abfluss fällt in die andere Richtung, und die Luft zieht in die andere Richtung.

#### rask (Person, festlegen - Zeit vergeht)

*braucht: trays_logged; geschlossen nach: rask_questioned, report_only*

Frage: „Rask fragen, was „Sekundärwuchs“ in der Versuchsakte bedeutet?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Rask sieht nicht auf. Sekundärwuchs sei ein Wort aus der Forstwirtschaft, sagt Rask. Es ist nicht, was ein Feld tut, wenn es sich erholt. Es ist, was dort steht, nachdem das Erste verschwunden ist.

*Beweisstück abgelegt:* **Ein Wort der Förster** (von Dr Sofi Rask)

> Rask sagt, Sekundärwuchs sei kein Begriff der Agronomie. Ein Feld, das sich erholt, ist eine Erholung. Sekundärwuchs ist, was auf einem Boden steht, nachdem das Erste darauf verschwunden ist. Die ganze Protokollakte ist in diesem Vokabular geschrieben.

#### rask (Dialog, festlegen - Zeit vergeht)

*braucht: bay_opened; geschlossen nach: side_channel_spent, rask_pressed, report_only*

Frage: „Bleiben, während Rask den nächtlichen Rückschnitt macht?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Rask tötet vor Ihren Augen das stärkste Drittel von Bank B und verbucht es als Absterben. Vierter Rückschnitt in diesem Zyklus. Ein langsamerer Erfolg, sagt Rask, sei der einzige, den dieser Ring überlebt — und Rask schreibt die Absterberate von morgen auf, bevor die von heute gezählt ist. Das Programm liest die Verluste als Minderleistung und pflanzt mehr von der Linie. Rask bittet Sie nicht zu gehen. Nur darum, die Zahlen nicht aufzurunden.

*Beweisstück abgelegt:* **Absterben, im Voraus geplant** (von Dr Sofi Rask)

> Rasks Rückschnittbuch, in einem Wartungsordner verwahrt: Daten, Frischgewichte und eine prognostizierte Absterberate, jeweils einen Tag vor jedem verbuchten Ausfall notiert. Rask bremst den Sekundärwuchs seit einem vollen Zyklus von Hand und verbucht den Schaden als Kontaminationsverluste. Das Programm liest das als Minderleistung und antwortet, indem es mehr von der Linie pflanzt.

#### index_terminal (Terminal, festlegen - Zeit vergeht)

*braucht: rask_questioned; geschlossen nach: index_logged, report_only*

Frage: „Die Analyse von SG-2 in Ihr Schichtprotokoll übernehmen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Essbarer Anteil 4.1 Prozent. Protein in Spuren. Das Terminal empfiehlt Abbruch. Hinter der Anzeige ist die Nährstoffschiene intakt und unter Druck. Über VERSUCH GESCHEITERT steht im Kopf des Bildschirms RING B · SEKUNDÄRWUCHS · PLANMÄSSIG.

*Beweisstück abgelegt:* **SG-2: VERSUCH GESCHEITERT** (von Nährstoffindex-Terminal)

> Essbarer Anteil 4.1 Prozent gegenüber einem Nahrungsminimum von 60 Prozent. Protein in Spuren. Kronenschluss in neun Tagen, markiert als übermäßig vegetativ. Keimfähigkeit der konkurrierenden Samenbank 3 Prozent, markiert als Beet steril. Ausbreitung der Ausläufer 2.4 m pro Zyklus, markiert als Überschreitung der Eindämmung. Status: VERSUCH GESCHEITERT — ABBRUCH EMPFOHLEN.

#### sample_bay (Objekt, festlegen - Zeit vergeht)

*braucht: index_logged; geschlossen nach: bay_opened, report_only*

Frage: „Die Probenkammer öffnen und die Etiketten protokollieren?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Los BIO-6, Teillos 6-C. Aufnahmeklasse K-BLACK, Schlüssel C0-ASH. Die Etiketten wurden zwölf Tage vor Ankunft des Stamms gedruckt, und kein Feld darauf ist für Nahrung.

*Beweisstück abgelegt:* **Etiketten vorab gedruckt** (von Etikettenständer)

> Die Schalenetiketten für SG-2 stammen aus Drucklos 0447-S, datiert zwölf Tage vor Ankunft des Stamms. Die gedruckten Felder sind KRONENSCHLUSS ≤ 10 d, UNTERDRÜCKUNG DER KONKURRENZ ≥ 95 Prozent, AUSBREITUNG ≥ 2.0 m, SUBSTRAT undosiert ≤ 12 °C. Es gibt kein Feld für essbare Masse und keines für Protein.

#### report_panel (Bericht, festlegen - Zeit vergeht)

*braucht: bay_opened; geschlossen nach: report_submitted*

Frage: „Diesen Bericht sperren und die Schicht beenden?“

Bestätigung: „EINREICHEN — ZEIT VERGEHT — ENDGÜLTIG“

> Das Schichtprotokoll wird geschlossen. Anbauring B bleibt unter Vorfall HC-9 offen.

### Alarme während der Schicht

**Nach Aktion 3 - AKTION 3 — Ring B im Wachstumsstopp**

*Untertitel:* [Gelbes Signalhorn: Wachstumsstopp für Ring B ausgerufen]

RASK:
> Schreiben Sie Kontamination. Für Kontamination gibt es ein Verfahren — sterilisieren, abräumen, neu aussäen, Akte schließen. Schreiben Sie etwas anderes, und die Akte bleibt offen, und Bank B wächst weiter.

**Nach Aktion 6 - AKTION 6 — Kontaminationserhebung ausgerufen**

*Untertitel:* [Schottverriegelung: Ring B zur Erhebung versiegelt]

RASK:
> Ich habe diese Linie in Recyclingwasser gezogen, in der Kälte, in totem Substrat, in einer Schale, die ich neun Tage lang anzuschließen vergessen hatte. Sie hat noch nie bei irgendetwas versagt. Was nicht versagen kann, wurde nicht getestet.

### Die Falltafel

Felder, die vor dem Einreichen gefüllt werden:

- **Wofür ist dieser Stamm wirklich da?** - nimmt Evidence
- **Wie nimmt er Bank A ein?** - nimmt Evidence
- **Was zeigt, dass es so gewollt war?** - nimmt Evidence, Time

### Befunde im Bericht (einer wird eingereicht)

1. SG-2 ist ein Stamm, der ein Ökosystem ersetzen soll, scharf gegen die Nahrungsbeete eingesetzt, und sein Ertragsversagen ist das Design, das jedes gedruckte Verdrängungsziel erreicht.
2. SG-2 ist ein Nahrungsstamm, der seinen Versuch nicht bestanden hat, 4.1 Prozent essbar gegen ein Minimum von 60, und als Kontaminant in Bank A entkommen ist, der abgeräumt und neu ausgesät werden muss.
3. Dr Sofi Rask hat einen Nahrungsversuch sabotiert: Rask hat den undosierten Bypass von Bank B selbst eingebaut, damit SG-2 bei der Analyse durchfällt und entfernt wird.

### Nach dem Einreichen - BERICHT EINGEREICHT — ZWEITE SCHICHT

> Ihr Bericht geht in die Akte des Rings. Bank A bleibt dunkel. Der Abräumbefehl wird zum Weckzyklus freigegeben, und die MV-Crew ist für den Gang bestätigt.

KOMMANDO:
> KOMMANDO: Anbauring B bleibt innerhalb der Programmtoleranz. Ihr Bericht zu Laderaum C ist Vorfall HC-9 als Anlage beigefügt.

> RASK: Morgen früh säen sie Bank A neu aus. Kommen Sie in neun Tagen wieder und sehen Sie, wo die Linie steht.

### Schlusskarte - ENDE DER ZWEITEN SCHICHT

> Ring B ist protokolliert und versiegelt. Über VERSUCH GESCHEITERT zeigte der Bildschirmkopf die ganze Schicht dasselbe: RING B · SEKUNDÄRWUCHS · PLANMÄSSIG.


---

## Schicht 3 - Verwahrtrakt — Gemeinsamer Stamm

**Die Frage dieser Schicht:** Sind die modifizierte Crew und der verwahrte Bestand zwei Programme oder eines?

**Aktionen:** 7 Aktionen, die Zeit vergehen lassen.

### Einweisung (Adeyemi, Leitung Block, Aufzeichnung)

> Wieder Adeyemi — man hat mich mit dem Bestand versetzt. Neun Tage nach Ring B hat sich der Sekundärwuchs über Bank A geschlossen. Block G steht bereits unter Sperre der Klasse 3, also arbeiten Sie den Trakt unter der Sperre: das Transfergestell freigeben, die Freigaben der Pfleger dieser Nacht gegenprüfen, den Trakt abgehen. Die MV-Crew stempelt zum Weckzyklus ein, und ich will den Trakt vorher unterschrieben haben.

### So läuft die Schicht (eigene Seite, nach der Einweisung)

> Wie zuvor: Nur FESTLEGEN verbraucht die 7 Aktionen dieser Nacht. Bevor Sie einreichen, bleibt Raum für eine Sache, um die Sie niemand gebeten hat.

### Aufgaben im HUD

- Transfergestell freigeben
- Pfleger-Freigaben gegenprüfen
- Verwahrtrakt abgehen

### Was die Spielfigur tun kann

Jeder Eintrag ist eine Einrichtung oder eine Person im Raum. *Festlegen*-Einträge verbrauchen eine Aktion und bringen die Schichtuhr voran; *Lesen*-Einträge kosten nichts. Bedingungen sagen, was zuvor geschehen sein muss.

#### row_board (Objekt, kostenlos)

Frage: „Die Tafel über der Schleuse lesen“

> BLOCK G — VERWAHRTRAKT — INNERHALB DER TOLERANZ. Das steht dort seit vor Ihrem Schichtbeginn, und der Block war die ganze Zeit gesperrt. Darunter das Protokoll der Traktkamera: neunzig Sekunden fehlen um 02:41, abgelegt als Datenträgerfehler.

#### locker_row (Objekt, kostenlos)

Frage: „Die Spindnummern lesen“

> Acht Spinde für Schutzausrüstung, einer pro Pfleger der MV-Serie: sechs mit 01 bis 06 beschildert, zwei Schilder leer. Die Nummerierung fängt auf der Gehegeseite der Trennwand nicht neu an. Das erste Zellenschild lautet 07.

#### ration_notice (Objekt, kostenlos)

Frage: „Den Aushang der Kombüse lesen“

> RATIONSLINIE 9 — MIT CYSTEIN ERGÄNZT — DAUERHAFT — ABSETZEN NICHT GENEHMIGT. Darunter, im selben Druck, der Fütterungsplan des Trakts. Der Aushang hängt in der Kombüse der Crew.

#### crew_listing (Objekt, kostenlos)

Frage: „Die Crewliste durchgehen“

> OH-0031 / r3 — MV-04 — GEÄNDERT, SB-17 — R-4. Mara Vale ist jetzt ein Revisionsstempel, und die Aufbewahrungsklasse sagt, was mit der Akte geschieht, wenn sie aufhört.

#### transfer_terminal (Objekt, festlegen - Zeit vergeht)

*geschlossen nach: rack_logged, report_only*

Frage: „Die Gestellstreifen protokollieren und 6-E an die Kühllinie freigeben?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Gestell BIO-6, Teillos 6-E, an die Kühllinie freigegeben unter Aufnahmeklasse K-BLACK, Schlüssel C0-ASH. Die Rückführung von SG-2 aus HC-9 fährt mit. Die ORIG-ACC-Fußzeile jedes Streifens nennt die Signatur, unter der die Akte zuerst abgelegt wurde, mit einem Präfix, das diese Serie seit Jahren nicht mehr verwendet. Ihre Aufbewahrungsklasse sagt, wie lange die Akte aufbewahrt und wie sie geschlossen wird.

*Beweisstück abgelegt:* **ORIG-ACC auf dem Gestellstreifen** (von Transferterminal)

> Gestell BIO-6, Teillos 6-E, unterwegs mit der Rückführung von SG-2 unter HC-9. Jeder Streifen druckt dieselben drei Felder: ABSTAMMUNGSMARKER EV-0143, AUFBEWAHRUNG R-1, ORIG-ACC VG-0031. Standardtext in der Fußzeile, sechs Punkt: die Signatur, unter der diese Akte zuerst abgelegt wurde. Signaturen werden nicht neu vergeben.

#### clearance_console (Terminal, festlegen - Zeit vergeht)

*braucht: rack_logged; geschlossen nach: clearance_logged, report_only*

Frage: „Die Gegenprüfung der Freigaben für die Pfleger dieser Nacht abhaken?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Acht Ausweise, acht Treffer. MV-06: Klasse 3, vierzig Stunden, maßgeblich OH-0092. Die Prüfung besteht: zwei Subjekte, zwei Standards, kein Konflikt. Ihre eigene Karte endet bei vier Zehnteln ppm. Das Messgerät der Galerie hinter Ihnen zeigt zwei Zehntel.

*Beweisstück abgelegt:* **Der maßgebliche Standard für MV-06** (von Freigabekonsole)

> PFLEGER MV-06. Maßgeblich OH-0092 (ORIG-ACC VG-0009 laut Index). Berechtigungsmarker OH-0044, nur zur Identifikation, ORIG-ACC VG-0031. Freigegeben für Klasse 3, vierzig Stunden pro Zyklus, Entsorgung nach Standard. Aufbewahrung R-4. Der Bestand auf demselben Blatt unterliegt EV-0114 mit Aufbewahrung R-1, und OH-0092 lässt sich über die Crewliste nicht öffnen.

#### cell_seven (Objekt, festlegen - Zeit vergeht)

*braucht: clearance_logged; geschlossen nach: row_logged, report_only*

Frage: „Die Werte des Verwahrtrakts mit der Tafel abgleichen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Zehn Zellen stimmen mit der Tafel überein. Zelle 14 ist eine Silhouette auf Milchglas und Zelle 11 eine Massenangabe und ein Geräusch. Zelle 7 läuft im Wartungszyklus mit klarem Fenster, und das Tier darin putzt sich einen Unterarm, ohne Eile, wie es etwas tut, wenn nichts falsch ist. Die Blende fällt, während Sie noch schreiben.

*Beweisstück abgelegt:* **Zelle 7, Klausel 4** (von Schild an Zelle 7)

> In Brusthöhe neben dem Fenster angeschraubt: STANDARD EV-0114, ATMOSPHÄRE KLASSE 3, KLAUSEL 4 — DAUERNDE EXPOSITION HÖCHSTENS 40 h PRO ZYKLUS. Fußzeile: ORIG-ACC VG-0009. Der Revisionsstempel lautet r1. Das Schild wurde nie ein einziges Mal geändert. Ein Exemplar arbeitet keine Schichten.

#### cell_seven (Objekt, festlegen - Zeit vergeht)

*braucht: holm_questioned; geschlossen nach: side_channel_spent, names_read, report_only*

Frage: „Lesen, was innen in den Rahmen von Zelle 7 geritzt ist?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Tief am Rahmen, wo der Mopp nicht hinkommt: Namen. Keine Signaturen — Namen, in drei verschiedenen Handschriften, die älteren durchgestrichen und in der neueren Schrift der Crew neu geschrieben. Hinter der gefallenen Blende verlagert etwas in Zelle 7 sein Gewicht, während Sie sie lesen. Es macht kein Geräusch.

*Beweisstück abgelegt:* **Namen, keine Nummern** (von Zelle 7)

> Innen im Rahmen von Zelle 7, tief eingeritzt und glatt gerieben: Namen in mehreren Handschriften, die älteren durchgestrichen und in der neueren Schrift der Crew neu geschrieben. Jemand, der in diesem Trakt arbeitet, gibt dem Bestand Namen, und jemand anderes hält die Namen aktuell.

#### archive_index (Terminal, festlegen - Zeit vergeht)

*braucht: row_logged; geschlossen nach: index_resolved, report_only*

Frage: „Das tote VG-Präfix gegen die aktuelle Serie auflösen?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Der Index ist als Ausrüstung abgelegt, nicht als Akte, also beantwortet er alles, was man ihn fragt. Das VG-0009 des Schilds liefert zwei aktive Nachfolger: EV-0114 und OH-0092. Darunter liegt das Zertifikat, das die VG-Serie geschlossen und in EV und OH überführt hat, und es lautet REST 0: keine Signatur, sagt es, ging in beide.

*Beweisstück abgelegt:* **Migration M-3, Rest null** (von Kaltarchiv-Index)

> ABSCHLUSSZERTIFIKAT M-3. Serie VG geschlossen, umverteilt 331 von 331, EV 214, OH 117, REST 0 — Rest ist jede Signatur, die in beide Serien ging. Abfrage VG-0009: zwei aktive Nachfolger, EV-0114 und OH-0092, beide ORIG-ACC VG-0009, beide verweisen auf eine Kiste in Regal C-Cold 4.

#### holm (Person, festlegen - Zeit vergeht)

*braucht: index_resolved; geschlossen nach: holm_questioned, report_only*

Frage: „Holm fragen, welche Art von Fehlen OH-0092 ist?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Sie rührt das Terminal nicht an. Ein Fehler bekommt einen Arbeitsauftrag, sagt sie. Eine Löschung bekommt einen Stein, auf dem die Nummer noch steht. Das hier bekam eine Zählung. Die neunzig Sekunden der Traktkamera um 02:41 hat sie selbst herausgeschnitten und als Fehler abgelegt, weil ein Fehler die Art von Fehlen ist, wegen der niemand eine Sitzung einberuft.

*Beweisstück abgelegt:* **Eine Zählung, die nicht stimmt** (von Ester Holm)

> Holm sortiert Abwesenheit von Berufs wegen. Ein Datenträgerfehler lässt die Zeile stehen, als unlesbar markiert. Eine Löschung nach Aufbewahrungsfrist hinterlässt einen Grabstein: Nummer behalten, Titel ersetzt. Eine Berechtigungsschicht hinterlässt gar keine Zeile und eine Kopfzählung, die nicht aufgeht. Der Kopf der OH-Serie lautet 117. Die Liste zeigt 116, und nirgends darin steht ein Grabstein.

#### holm (Dialog, festlegen - Zeit vergeht)

*braucht: holm_questioned; geschlossen nach: side_channel_spent, holm_pressed, report_only*

Frage: „Holm fragen, wohin Akten gehen, wenn sie nicht geändert werden können?“

Bestätigung: „FESTLEGEN — ZEIT VERGEHT“

> Sie klopft zweimal auf den Archivschrank. Jeder Schreibvorgang auf diesem Deck wird in einen Speicher gespiegelt, in den die Kommandokette nicht hineingreifen kann — ihre Vorgänger haben ihn gebaut, und die Freigabe, ihn zu löschen, wurde nie geschaffen. Sie sagt es, wie man eine Brandschutzvorschrift aufsagt. Dann legt sie weiter ab.

*Beweisstück abgelegt:* **Der Speicher, den niemand ändern kann** (von Ester Holm)

> Das Archiv des Trakts spiegelt jeden Schreibvorgang in einen versiegelten Speicher außerhalb der Reichweite der Kommandokette. Nichts, was dort abgelegt ist, kann bearbeitet, umklassifiziert oder durchgestrichen werden; die Freigabe dafür existiert auf diesem Schiff nicht. Holm pflegt ihn wie ihre Vorgänger — still, und als Bedingung dafür, dass das Deck überhaupt funktioniert.

#### report_panel (Bericht, festlegen - Zeit vergeht)

*braucht: holm_questioned; geschlossen nach: report_submitted*

Frage: „Diesen Bericht sperren und die Schicht beenden?“

Bestätigung: „EINREICHEN — ZEIT VERGEHT — ENDGÜLTIG“

> Das Schichtprotokoll wird geschlossen. Block G bleibt unter Vorfall GC-6 offen.

### Alarme während der Schicht

**Nach Aktion 1 - AKTION 1 — Block G gesperrt, Klasse 3**

*Untertitel:* [Gelber Dauerton: Block G bleibt unter Sperre der Klasse 3]

HOLM:
> Sie sind heute Nacht die vierte Person, die dieses Gestell laut vorliest. Die anderen drei hatten Schlüssel.

**Nach Aktion 6 - AKTION 6 — Archivzugriff gemeldet; Block versiegelt**

*Untertitel:* [Schottverriegelung: Block G zur Prüfung versiegelt]

HOLM:
> Bis morgen früh stellen sie das Zertifikat neu aus. Zertifikate sind leicht. Fragen Sie mich in einer Woche, was auf dem Regaletikett steht.

### Die Falltafel

Felder, die vor dem Einreichen gefüllt werden:

- **Wo wurde das zuerst abgelegt?** - nimmt Evidence, Time
- **Wer unterliegt welchem Standard?** - nimmt Evidence
- **Was hält die Trennung aufrecht?** - nimmt Evidence, Time
- **Was wurde entschieden, bevor jemand hier war?** - nimmt Evidence

### Befunde im Bericht (einer wird eingereicht)

1. Zwei Programme, eines borgt beim anderen: Das Expositionslimit des Bestands wurde nach der Serientrennung geschrieben und für die Crew übernommen, also ist ein Pfleger für ein Limit freigegeben, das für ein Tier geschrieben wurde.
2. Der Standard der Crew wurde gelöscht: OH-0092 fiel bei der Serientrennung unter seine Aufbewahrungsklasse, deshalb nennt die Freigabe von MV-06 einen Standard, der sich nicht öffnen lässt.
3. Crew und Bestand sind zwei Zweige eines Programms: Der Standard, der die Stunden eines Pflegers festlegt, und der an Zelle 7 geschraubte teilen eine Signatur, die älter ist als beide Serien.

### Nach dem Einreichen - BERICHT EINGEREICHT — DRITTE SCHICHT

> Ihr Bericht geht in die Genetik-Akte. Zelle 7 bleibt zu. Ihr Gestell erreicht die Kühllinie um 05:12, quittiert von MV-06; dessen Freigabe wird zum Weckzyklus unter OH-0092 erneuert.

KOMMANDO:
> KOMMANDO: Serienstruktur ist Verwaltungssache, kein Beleg für Programmstruktur. Ihre Berichte zu Laderaum C und Ring B laufen mit diesem unter Vorfall GC-6.

> HOLM: Schreiben Sie meinen Namen nicht in den Bericht. Schreiben Sie die Nummer hinein.

### Schlusskarte - ENDE DER DRITTEN SCHICHT

> Der Verwahrtrakt ist protokolliert und geschlossen. Die Tafel über der Schleuse zeigte die ganze Schicht dasselbe: BLOCK G — VERWAHRTRAKT — INNERHALB DER TOLERANZ.


---

## Die letzte Frage - WECKZYKLUS IN VIERZIG MINUTEN

> Drei Schichten sind unter Ihrem Namen geschrieben, und auf keine kam eine Antwort. Zum Weckzyklus verlässt das Protokoll Ihre Hände. Was bis dahin damit geschieht, ist das Letzte, was Sie auf diesem Schiff entscheiden.

- **Das Protokoll einreichen, wie es ist** - Es geht die Kette hinauf.
  Schicken Sie es die Kette hinauf, wie jedes Schichtprotokoll. Es ist vollständig, es ist unterschrieben, und es ist Sache des Kommandos, es zu lesen.
- **Die Vorfallberichte gegenzeichnen** - Ein zweiter Name: Ihrer.
  SB-17 gegen MV-04, und die zwei dahinter. Die Berichte sind schon geschrieben; es fehlt nur ein zweiter Name unter dem ersten.
- **Anbauring B heute Nacht töten** - Darin lebt nichts mehr.
  Den Dosierkreislauf kappen und den Ring zum Vakuum öffnen. Was dort wächst, hört auf zu wachsen. Alles andere darin auch.
- **Es ablegen, wo es nicht gelöscht werden kann** *(nur offen, wenn alle drei eingereichten Befunde richtig waren)* - Außer Reichweite.
  Ester Holms Archiv kopiert jeden Schreibvorgang in einen Speicher, in den das Kommando nicht hineingreifen kann. Alles, was Sie haben, trägt Zeitstempel. Dort kopiert, ist es nicht länger bloß Ihr Wort.

### ENDE — GEHORSAM

> Ihr Protokoll geht um 05:12 hinauf und wird um 05:19 bestätigt. Nichts in der Bestätigung widerspricht etwas, das Sie geschrieben haben. Daran werden Sie später denken: Sie musste es nicht.

> Laderaum C öffnet wieder. Anbauring B meldet Ertrag innerhalb der Programmtoleranz. Block G fährt seinen Weckzyklus planmäßig, und die MV-Serie stempelt mit allen anderen ein.

> KOMMANDO: Ihre Akte ist vollständig, Ihre Befunde sind vermerkt. Überleben verlangt, dass manche Information nur in eine Richtung läuft. Am anderen Ende werden Sie das besser verstehen.

### ENDE — SÜNDENBOCK

> Sie setzen Ihren Namen unter die Vorfallberichte. Es dauert vier Minuten. Drei Namen verschwinden vor dem Weckzyklus von der Crewliste und werden nicht ersetzt, weil die Liste schon dafür geändert worden war.

> MARA: Ich dachte, Sie lesen das Deck. Es lag die ganze Zeit auf dem Deck, und Sie haben stattdessen das Papier unterschrieben.

> Das Programm verliert nichts. Es hatte nie zu wenig Bestand, und die Crew war immer Bestand. Sie haben den Streifen freigegeben, auf dem das stand.

### ENDE — RUIN

> Sie kappen den Dosierkreislauf um 04:40 und dekomprimieren Ring B um 04:44. Der Sekundärwuchs stirbt in weniger als einer Minute. Bank A auch, und die Wurzelmatte darunter, und elftausend Liter des Wassers, das beide gereinigt haben.

> Die Etiketten sagten, wofür der Stamm da war. Die Luftrückführung über den Schalen sagte, was er sonst noch tat. Der Ring war die Waffe und die Lunge.

> Das Schiff schafft die Überfahrt mit gespeicherter Luft und gekürzten Rationen. Das Programm wird binnen eines Jahres aus dem verwahrten Bestand neu aufgebaut, weil der verwahrte Bestand nie in Ring B war.

### ENDE — AKTENKUNDIG (das gute Ende)

> Ester Holm fragt nicht, was es ist. Sie nimmt das Protokoll, prüft die Zeitstempel gegen ihre eigenen und legt es nach Nummer in den Speicher, in den das Kommando nie hineingreifen konnte. Es dauert elf Minuten.

> Zum Weckzyklus liegt es an vier Orten. Zum Ende der Woche liegt es einer Anhörung vor, und die Anhörung ist das Erste auf diesem Schiff seit sechs Jahren, worauf das Kommando antworten muss, statt es nur zu bestätigen.

> MARA: Eine Anhörung. Jeder modifizierte Ausweis mit dem Kommando in einem Raum, und diesmal unterschreibt das Kommando für den Stillstand.

> Nichts ist rückgängig gemacht. BIO-6 ist noch auf der Kühllinie, in Ring B wächst weiter, wofür er gebaut wurde, und die MV-Serie stempelt weiter zu jedem Weckzyklus unter einer geänderten Akte ein.

> Aber die Kette ist jetzt aufgeschrieben, mit Namen darauf, und Sie tragen sie nicht mehr allein. Das ist keine Rettung. Auf diesem Schiff, zu dieser Stunde, ist es alles, was eine einzige Schicht tun konnte.


---

## Lösung (zuletzt lesen)

- Schicht 1, Befund 1: falsch; braucht Indizien seal_marks, manifest_override
- Schicht 1, Befund 2: **RICHTIG** (kanonisch); braucht Indizien camera_2314, command_access
- Schicht 1, Befund 3: falsch; braucht Indizien manifest_override, command_access
  - Indiz „Siegel C-17, nachträglich erneuert“ stützt: moved_accessed, contradicts
  - Indiz „Gegenzeichnung, überdruckt“ stützt: authorized, supports
  - Indiz „Halterung 2-4, leer um 23:14“ stützt: was_at, occurred_before_after, contradicts
  - Indiz „Das Bedienerfeld, eine Ebene höher“ stützt: authorized, occurred_before_after, supports, contradicts
- Schicht 2, Befund 1: **RICHTIG** (kanonisch); braucht Indizien index_fail, closure_tags
- Schicht 2, Befund 2: falsch; braucht Indizien index_fail, growth_front
- Schicht 2, Befund 3: falsch; braucht Indizien dosing_bypass, index_fail
  - Indiz „Undosierter Bypass“ stützt: supports, moved_accessed
  - Indiz „Vorrückende Absterbefront“ stützt: moved_accessed, contradicts, was_at
  - Indiz „Ein Wort der Förster“ stützt: contradicts
  - Indiz „SG-2: VERSUCH GESCHEITERT“ stützt: supports, occurred_before_after, contradicts
  - Indiz „Etiketten vorab gedruckt“ stützt: occurred_before_after, supports
- Schicht 3, Befund 1: falsch; braucht Indizien cell_placard, clearance_pair
- Schicht 3, Befund 2: falsch; braucht Indizien clearance_pair, holm_taxonomy
- Schicht 3, Befund 3: **RICHTIG** (kanonisch); braucht Indizien custody_strip, concordance_hit
  - Indiz „ORIG-ACC auf dem Gestellstreifen“ stützt: occurred_before_after, supports
  - Indiz „Der maßgebliche Standard für MV-06“ stützt: authorized, contradicts
  - Indiz „Zelle 7, Klausel 4“ stützt: was_at, supports
  - Indiz „Migration M-3, Rest null“ stützt: occurred_before_after, contradicts
  - Indiz „Eine Zählung, die nicht stimmt“ stützt: contradicts, supports

Enden nach Wahl: accept_command -> obedience, blame_workers -> scapegoat, destroy_weapon -> ruin, redirect -> redirect
