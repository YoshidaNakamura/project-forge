# Project Forge - le script complet (français)

Produit par tools/export_script.py --locale fr à partir de content/*.json via la traduction localization/content/fr/ - ne pas modifier à la main.

Un jeu d'enquête en quart de nuit sur un vaisseau-arche, en trois quarts (environ quarante minutes). Le joueur est un auditeur des registres : marcher, lire et disposer les pièces sur un tableau d'enquête est gratuit ; valider une constatation consomme une action sur un nombre limité et fait avancer le quart. Chaque quart se termine quand le joueur dépose une conclusion ; aucun quart ne dit si elle était juste. Après le troisième, le jeu pose une dernière question à quatre réponses, et la fin dépend de la réponse et du nombre de conclusions justes parmi les trois déposées. Personnages : l'auditeur (le joueur, sans nom) ; Mara Vale (elle), ouvrière de fret à la Soute C ; I. Ilyan, le superviseur de la soute (entendu seulement sur un enregistrement) ; Dr Sofi Rask (pronom neutre en anglais), scientifique de l'anneau de culture ; Ester Holm (elle), gardienne des archives du bloc de détention ; Adeyemi, responsable des quarts suivants ; DV-4, un sujet détenu dans la rangée de détention ; le Commandement, l'autorité au-dessus de tous.


---

## Quart 1 - Soute C — Rupture du scellé

**La question de ce quart :** Qui a causé la rupture du scellé, et pourquoi les registres désignent-ils Mara Vale ?

**Budget :** 7 actions qui font avancer le temps.

### Consignes (Superviseur de soute Ilyan, enregistrement)

> Quart de nuit, Soute C. À partir de vingt-trois heures, je ne suis plus sur le pont, d'où ce message enregistré. Vérifiez le scellé C-17, rapprochez BIO-6 du manifeste, confirmez la Voie 2. Ce qui est déjà contresigné est déjà rapproché — ne le rouvrez pas. Ne consignez que ce que vous pouvez prouver. Le Commandement veut la soute dégagée avant le cycle de réveil.

### Déroulement du quart (page à part, après les consignes)

> La marche, la lecture et le tableau d'enquête ne coûtent rien. Tout ce qui est marqué VALIDER consomme une des 7 actions de cette nuit. Déposez votre rapport depuis le tableau d'enquête (B). Avant de déposer, il reste de la place pour une chose que personne ne vous a demandé de faire.

### Tâches affichées sur le HUD

- Vérifier le scellé C-17
- Rapprocher le conteneur BIO-6
- Confirmer la voie de transfert

### Ce que le joueur peut faire

Chaque entrée est un équipement ou une personne de la salle. Les entrées *valider* consomment une action et font avancer l'horloge du quart ; les entrées *lire* sont gratuites. Les conditions disent ce qui doit s'être produit avant.

#### seal_c17 (objet, valider - le temps avance)

*fermé une fois : seal_logged, report_only*

Invite : « Consigner l'état du scellé C-17 et du pont derrière lui ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Bande extérieure sur le marquage de danger, une seule coulée, sans coupure. Sur le pont : une trace de fusion droite du berceau 2-4 au sas de transfert, et une seule série d'empreintes de bottes, aller et retour par la cage. La bande a été posée après que le berceau s'est vidé. Rien ici ne dit par qui.

*Pièce versée :* **Scellé C-17, refait après coup** (source : Scellé C-17)

> La bande extérieure passe sur le marquage de danger intérieur au lieu de passer dessous, une seule coulée chaude d'un coin à l'autre, sans coupure ni décollement. À l'intérieur, une trace de fusion part du berceau 2-4 et rejoint le sas de transfert en une seule traînée droite, sans aucun virage et sans trace de roues de part et d'autre. Une seule série d'empreintes de bottes traverse cette trace depuis la cage extérieure, s'arrête au berceau vide et ressort par la cage.

#### cargo_terminal (terminal, valider - le temps avance)

*exige : seal_logged; fermé une fois : manifest_checked, report_only*

Invite : « Accepter la ligne de transfert de BIO-6 dans votre journal de quart ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> MANIFESTE BIO-6 · SOUS-LOT 6-C · ORIG-ACC VG-0031 | 23:10 ATTENTE | 23:12 TRANSFERT | CLASSE K-BLACK | OPÉRATEUR — | CONTRESEING I. ILYAN. Un sous-lot est une part d'un lot ; ORIG-ACC désigne la cote sous laquelle le lot a d'abord été classé. La ligne de transfert est imprimée par-dessus l'encre du contreseing, pas dessous. Le tampon est dans la corbeille ouverte, à côté d'un reçu de transfert de couchettes pour trois numéros cryo à son propre nom de famille. Sur sa fiche des classes de dérogation, K-BLACK est barré et jamais remplacé.

*Pièce versée :* **Contreseing sous la ligne** (source : Terminal de fret)

> BIO-6 passe en ATTENTE à 23:10 et en TRANSFERT à 23:12, classe K-BLACK. Le champ opérateur est vide, pas masqué — rien n'y a jamais été saisi. Le contreseing du superviseur, dessous, est un tampon en caoutchouc, et la ligne de transfert imprimée passe par-dessus l'encre : le nom de I. Ilyan était sur la page avant la ligne de transfert. Sur sa fiche des classes de dérogation, scotchée au-dessus, quatre classes portent un numéro de poste de sa main ; celui de K-BLACK est barré et jamais remplacé, donc aucune fiche de son bureau ne peut autoriser un transfert K-BLACK.

#### cargo_terminal (terminal, valider - le temps avance)

*exige : audit_recovered; fermé une fois : side_channel_spent, receipt_pulled, report_only*

Invite : « Retirer le reçu de transfert de couchettes de la corbeille d'Ilyan ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> TRANSFERT DE COUCHETTES 88-C · trois numéros cryo, nom ILYAN · pile générale vers niveau de réveil protégé · APPROUVÉ, chaîne du Commandement · aucun frais inscrit. Daté de la semaine même où le poste K-BLACK de sa fiche a été barré. Trois couchettes : sa femme et ses deux enfants. Rien n'y est irrégulier. Voilà le prix de son silence. Vous le remettez sous le même angle qu'avant.

*Pièce versée :* **Trois couchettes, surclassées, gratuites** (source : Terminal de fret)

> La femme d'Ilyan et ses deux enfants ont été transférés de la pile d'hibernation générale au niveau de réveil protégé, sur une approbation de la chaîne du Commandement sans aucun frais inscrit, datée de la semaine même où le poste K-BLACK de sa fiche a été barré. Rien sur le reçu n'est irrégulier. Voilà le prix de son silence.

#### mara (dialogue, valider - le temps avance)

*exige : manifest_checked; fermé une fois : mara_questioned, report_only*

Invite : « Interroger Mara sur les empreintes de bottes dans C-17 ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Elle est assise sur le pont, le dos contre le cadre de la cage, là où on vous met quand on veut qu'on vous voie. Elle est entrée à 23:18, dit-elle, alors que le berceau était déjà vide, et elle n'est pas ressortie les mains vides. Ce qu'elle a pris, elle ne le nommera pas : c'est tout ce que son équipe possède, et une fois écrit, cela leur appartient et cesse d'exister.

#### mara (dialogue, valider - le temps avance)

*exige : audit_recovered; fermé une fois : side_channel_spent, mara_lingered, report_only*

Invite : « Rester avec Mara pendant que la soute est fermée ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Elle parle au cadre de la cage plus qu'à vous. Quatre ordres d'arrêt signés depuis sa mutation — dont deux pour des quarts où son registre des couchettes la montre endormie, parce qu'une signature clôt un arrêt et qu'une audience réunit tout l'équipage dans une même salle avec le Commandement. Vous demandez pourquoi ils continuent de signer. Elle vous regarde comme on regarde quelqu'un qui demande pourquoi le pont est en métal.

*Pièce versée :* **Quatre signatures, deux alibis** (source : Mara Vale)

> Mara a signé quatre ordres d'arrêt depuis sa mutation. Pour deux d'entre eux, le registre des couchettes la montre en repos et endormie. Une signature clôt un arrêt le jour même ; une audience immobilise tout l'équipage pendant une rotation et met chaque badge modifié dans une même salle avec le Commandement. L'équipage signe. Cela coûte moins cher, et tout le monde sur la rangée sait compter.

#### surveillance_station (image, valider - le temps avance)

*exige : mara_questioned; fermé une fois : camera_checked, report_only*

Invite : « Archiver l'image fixe de 23:14, Voie 2 ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> IMAGE FIXE 23:14:02 · VOIE 2 · intégrité de l'image vérifiée. Berceau 2-4 vide, pinces ouvertes, verrou de voie fermé. Mara Vale dans l'allée au-delà de la ligne de démarcation avec un chariot à main, la cage entre elle et le berceau fermée.

*Pièce versée :* **Berceau 2-4, vide à 23:14** (source : Moniteur CCTV)

> Image fixe 23:14:02, Voie 2, intégrité de l'image vérifiée. Le berceau 2-4 est vide et ses pinces de retenue sont ouvertes ; le verrou de voie derrière lui est fermé. Mara Vale est dans l'allée, de l'autre côté de la ligne de démarcation, avec un chariot à main, et la cage extérieure entre elle et le berceau est fermée.

#### cargo_terminal (terminal, valider - le temps avance)

*exige : camera_checked; fermé une fois : audit_recovered, report_only*

Invite : « Récupérer le cache d'autorisation protégé ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> CACHE D'AUDIT · SOUTE C | 23:12 alimentation de voie, Voie 2, clé C0-ASH, classe K-BLACK | 23:14 transfert vérifié | 23:16 certificat du scellé C-17 réémis | 23:18 cage extérieure, badge MV-04 (VALE, M.) | 23:19 incident SB-17 ouvert contre MV-04. Le champ opérateur que votre manifeste laissait vide est rempli ici : une clé C0, celle du Commandement lui-même.

*Pièce versée :* **Champ opérateur, un niveau au-dessus** (source : Cache d'audit du terminal de fret)

> Le cache contient ce que le manifeste de travail a laissé vide : 23:12, alimentation de voie vers la Voie 2, clé C0-ASH, classe K-BLACK. Puis 23:14 transfert vérifié, 23:18 cage extérieure ouverte avec le badge MV-04, 23:19 incident SB-17 ouvert contre MV-04 pour perte d'intégrité du scellé C-17. Trois lignes au-dessus de l'incident, le certificat du scellé C-17 a été réémis à 23:16. C0 est la série de clés du Commandement lui-même ; aucun bureau de ce pont n'en détient.

#### seal_lamp (objet, gratuit)

Invite : « Lire le voyant vert près du scellé »

> Le voyant sur le cadre près du scellé C-17 est allumé en vert : SOUTE C · VOIE 2 · DÉGAGÉE. À une paume de là, le scellé dont il se porte garant a été coupé, puis refait en une seule bande fraîche.

#### report_panel (rapport, valider - le temps avance)

*exige : audit_recovered; fermé une fois : report_submitted*

Invite : « Verrouiller ce rapport et terminer le quart ? »

Confirmation : « DÉPOSER — LE TEMPS AVANCE — IRRÉVOCABLE »

> Le registre du quart est clos. La Soute C reste ouverte sous l'incident SB-17.

### Alarmes pendant le quart

**Après l'action 3 - ACTION 3 — Soute C en revue de scellé**

*Sous-titre :* [Klaxon ambre : revue de scellé déclarée sur la Soute C]

MARA:
> Voilà. Ce signal veut dire que la soute s'arrête et que quelqu'un signe pour l'arrêt, pour que personne n'ait à passer en audience. Celui-là, ils le voudront signé avant le cycle de réveil.

**Après l'action 6 - ACTION 6 — Soute C scellée pour enquête**

*Sous-titre :* [Verrouillage des cloisons : Soute C scellée pour enquête]

MARA:
> Ils nous ont enfermés avec. Ce que vous écrirez sera la seule version de cette nuit qui sortira de cette soute, et ce que j'ai sorti de C-17 n'y figurera pas. Écrivez ce qu'il y a sur le pont.

### Le tableau d'enquête

Cases que le joueur remplit avant de déposer :

- **Qui a causé la rupture consignée ?** - accepte Evidence
- **Dans quel ordre cela s'est-il passé ?** - accepte Time, Evidence
- **Pourquoi l'incident a-t-il été rédigé ainsi ?** - accepte Evidence

### Conclusions proposées dans le rapport (le joueur en dépose une)

1. Mara Vale est passée par la cage dans C-17, a fait sortir BIO-6 avec un tampon de contreseing laissé dans la corbeille du superviseur, et a refait le scellé derrière elle ; le Commandement a scellé la soute pour contenir la perte.
2. BIO-6 a quitté la Voie 2 sur l'alimentation de voie du Commandement à 23:12 et le scellé a été recertifié à 23:16. La rupture imputée au badge de Mara à 23:19 est venue après les deux : une couverture, pas une cause.
3. Le superviseur Ilyan a lui-même envoyé BIO-6 sur la Voie 2 à 23:12 sur son propre contreseing, contre les trois couchettes du reçu de sa corbeille, et a laissé la rupture retomber sur le badge de Mara.

### Après le dépôt - RAPPORT DÉPOSÉ — PREMIER QUART

> Votre rapport entre dans la chaîne du Commandement. La Soute C reste scellée ; C-17 garde la bande posée par un autre. BIO-6 est inscrit sur la ligne froide à 04:40 : sous-lot 6-C, classe K-BLACK, destination Anneau de culture B.

COMMANDEMENT :
> COMMANDEMENT : la Soute C est dans la tolérance du programme. L'incident SB-17 reste ouvert contre le badge MV-04 en attente d'examen ; votre rapport y est joint en appui.

> MARA : Ce que j'ai sorti de là n'est toujours écrit nulle part, et c'est seulement pour ça que ça existe encore. Ne venez pas le chercher.

### Carte de fin - FIN DU PREMIER QUART

> La Soute C est scellée et Mara Vale reste inscrite comme sujet de l'incident SB-17. Le voyant vert du scellé a affiché la même chose tout le quart : SOUTE C · VOIE 2 · DÉGAGÉE.


---

## Quart 2 - Anneau de culture B — Végétation secondaire

**La question de ce quart :** Le programme biologique doit-il nourrir la colonie, ou remplacer un écosystème ?

**Budget :** 7 actions qui font avancer le temps.

### Consignes (Adeyemi, supervision de l'anneau, enregistrement)

> Quart de nuit, Anneau de culture B, deux semaines après la remontée du lot de la Soute C. La Batterie A est de nouveau hors service et le comité des rations veut un chiffre avant le cycle de réveil. Contrôlez la boucle d'alimentation, inspectez les bacs de bordure, relevez les indices. Ne consignez que ce que vous pouvez prouver.

### Déroulement du quart (page à part, après les consignes)

> Comme avant : seul VALIDER consomme les 7 actions de cette nuit. Avant de déposer, il reste de la place pour une chose que personne ne vous a demandé de faire.

### Tâches affichées sur le HUD

- Contrôler la boucle d'alimentation
- Inspecter les bacs de bordure
- Relever les indices nutritifs

### Ce que le joueur peut faire

Chaque entrée est un équipement ou une personne de la salle. Les entrées *valider* consomment une action et font avancer l'horloge du quart ; les entrées *lire* sont gratuites. Les conditions disent ce qui doit s'être produit avant.

#### dosing_manifold (objet, valider - le temps avance)

*fermé une fois : supply_logged, report_only*

Invite : « Consigner le circuit d'alimentation des deux batteries ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Batterie A : dosée, teintée, dix-huit degrés. Batterie B : dérivation en amont de l'injecteur, eau recyclée brute, onze degrés. La peinture du collier est intacte. Personne n'a installé cela après coup.

*Pièce versée :* **Dérivation non dosée** (source : Station de dosage)

> L'injecteur de nutriments ne sert que la Batterie A. La Batterie B tire sur une dérivation piquée en amont de lui : eau recyclée brute, non teintée, onze degrés. Le collier porte le poinçon d'origine du fabricant et la peinture sur le joint est intacte.

#### dosing_manifold (objet, valider - le temps avance)

*exige : bay_opened; fermé une fois : side_channel_spent, return_traced, report_only*

Invite : « Suivre la ligne de retour froid jusqu'à sa prise ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> La ligne de retour court onze mètres au-delà de la jonction de recyclage indiquée sur son étiquette et se raccorde à une prise obturée — manomètre monté, vanne verrouillée depuis le côté opposé. Le Commandement prélève son eau en aval de la culture, une fois que l'anneau l'a nettoyée. Celui qui tient l'autre côté mesure ce que l'eau emporte.

*Pièce versée :* **Une prise au-delà de la jonction** (source : Station de dosage)

> Le retour froid se raccorde à une prise verrouillée au-delà de sa jonction étiquetée, avec un manomètre côté opposé. Une part de l'eau de l'Anneau B ne quitte la boucle qu'après avoir traversé la végétation secondaire — prélevée par quelqu'un qui détient des clés que l'anneau n'a pas, et qui mesure ce que l'eau emporte.

#### boundary_aisle (objet, valider - le temps avance)

*exige : supply_logged; fermé une fois : trays_logged, report_only*

Invite : « Consigner l'état des bacs de bordure ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Le front a avancé de deux rangs depuis le dernier quart. Rien n'a germé dans les mottes de replantation. Le tapis racinaire traverse le pont sec contre l'écoulement et contre l'air. Au-dessus, la reprise d'air du pont aspire directement sur le couvert.

*Pièce versée :* **Front de dépérissement en marche** (source : Allée de bordure)

> La Batterie A meurt le long d'une ligne droite qui a avancé de deux rangs de bacs depuis le dernier quart. Les tiges tiennent debout mais la moelle a disparu. Le tapis racinaire de la Batterie B court sans interruption sur quarante centimètres de pont sec — et l'écoulement descend dans l'autre sens, et l'air tire dans l'autre sens.

#### rask (personne, valider - le temps avance)

*exige : trays_logged; fermé une fois : rask_questioned, report_only*

Invite : « Demander à Rask ce que « végétation secondaire » veut dire dans le dossier d'essai ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Sans lever les yeux, Rask répond que « végétation secondaire » est un mot de forestier. Ce n'est pas ce que fait un champ qui se remet. C'est ce qui se dresse là une fois que la première chose a disparu.

*Pièce versée :* **Un mot de forestier** (source : Dr Sofi Rask)

> Selon Rask, « végétation secondaire » n'est pas un terme d'agronomie. Un champ qui se remet, c'est un rétablissement. La végétation secondaire, c'est ce qui se dresse sur un terrain une fois que ce qui l'occupait d'abord a disparu. Tout le dossier du protocole est écrit dans ce vocabulaire.

#### rask (dialogue, valider - le temps avance)

*exige : bay_opened; fermé une fois : side_channel_spent, rask_pressed, report_only*

Invite : « Rester pendant que Rask fait la coupe de la nuit ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Sous vos yeux, Rask tue le tiers le plus vigoureux de la Batterie B et le consigne comme dépérissement. Quatrième coupe ce cycle. Un succès plus lent, dit Rask, est le seul auquel cet anneau survive — et le taux de dépérissement de demain est écrit avant que celui de cette nuit soit compté. Le programme lit les pertes comme une sous-performance et plante davantage de la lignée. Rask ne vous demande pas de partir. Seulement de ne pas arrondir ses chiffres vers le haut.

*Pièce versée :* **Dépérissement prévu à l'avance** (source : Dr Sofi Rask)

> Le registre des coupes de Rask, rangé dans un classeur de maintenance : dates, poids frais, et un taux de dépérissement prévu écrit la veille de chaque échec enregistré. Depuis un cycle entier, Rask freine la végétation secondaire à la main et déclare les dégâts comme pertes par contamination. Le programme y lit une sous-performance, et répond en plantant davantage de la lignée.

#### index_terminal (terminal, valider - le temps avance)

*exige : rask_questioned; fermé une fois : index_logged, report_only*

Invite : « Accepter l'analyse SG-2 dans votre journal de quart ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Fraction comestible 4.1 pour cent. Protéines à l'état de traces. Le terminal recommande l'arrêt. Derrière l'affichage, la rampe nutritive est intacte et sous pression. Au-dessus d'ESSAI ÉCHOUÉ, l'en-tête de l'écran indique ANNEAU B · VÉGÉTATION SECONDAIRE · DANS LES DÉLAIS.

*Pièce versée :* **Analyse SG-2 : ESSAI ÉCHOUÉ** (source : Terminal des indices nutritifs)

> Fraction comestible 4.1 pour cent contre un minimum alimentaire de 60 pour cent. Protéines à l'état de traces. Fermeture du couvert en neuf jours, signalée excès végétatif. Viabilité de la banque de graines concurrente 3 pour cent, signalée lit stérile. Dispersion des stolons 2.4 m par cycle, signalée dépassement de confinement. Statut : ESSAI ÉCHOUÉ — ARRÊT RECOMMANDÉ.

#### sample_bay (objet, valider - le temps avance)

*exige : index_logged; fermé une fois : bay_opened, report_only*

Invite : « Ouvrir la réserve d'échantillons et consigner les étiquettes ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Lot de souche BIO-6, sous-lot 6-C. Classe d'admission K-BLACK, clé C0-ASH. Les étiquettes ont été imprimées douze jours avant l'arrivée de la souche, et aucun de leurs champs n'est prévu pour la nourriture.

*Pièce versée :* **Étiquettes imprimées avant l'arrivée** (source : Râtelier à étiquettes)

> Les étiquettes des bacs SG-2 sortent du lot d'impression 0447-S, daté de douze jours avant l'arrivée de la souche. Les champs imprimés sont FERMETURE ≤ 10 j, SUPPRESSION DES CONCURRENTS ≥ 95 pour cent, DISPERSION ≥ 2.0 m, SUBSTRAT non dosé ≤ 12 °C. Il n'y a aucun champ pour la masse comestible et aucun pour les protéines.

#### report_panel (rapport, valider - le temps avance)

*exige : bay_opened; fermé une fois : report_submitted*

Invite : « Verrouiller ce rapport et terminer le quart ? »

Confirmation : « DÉPOSER — LE TEMPS AVANCE — IRRÉVOCABLE »

> Le registre du quart est clos. L'Anneau de culture B reste ouvert sous l'incident HC-9.

### Alarmes pendant le quart

**Après l'action 3 - ACTION 3 — Anneau B en gel de culture**

*Sous-titre :* [Klaxon ambre : gel de culture déclaré sur l'Anneau B]

RASK:
> Écrivez contamination. La contamination a une procédure — stériliser, arracher, réensemencer, clore le dossier. Écrivez autre chose et le dossier reste ouvert, et la Batterie B continue de pousser.

**Après l'action 6 - ACTION 6 — Relevé de contamination déclaré**

*Sous-titre :* [Verrouillage des cloisons : Anneau B scellé pour relevé]

RASK:
> J'ai fait pousser cette lignée dans de l'eau recyclée, dans le froid, dans un substrat mort, dans un bac que j'avais oublié de raccorder pendant neuf jours. Elle n'a jamais échoué en rien. Ce qui ne peut pas échouer, on ne le testait pas.

### Le tableau d'enquête

Cases que le joueur remplit avant de déposer :

- **À quoi sert vraiment cette souche ?** - accepte Evidence
- **Comment prend-elle la Batterie A ?** - accepte Evidence
- **Qu'est-ce qui montre que c'était voulu ?** - accepte Evidence, Time

### Conclusions proposées dans le rapport (le joueur en dépose une)

1. SG-2 est une souche de remplacement d'écosystème lancée en conditions réelles contre les cultures vivrières, et son échec de rendement, c'est la conception qui atteint chaque objectif de déplacement imprimé.
2. SG-2 est une souche vivrière qui a échoué à son essai, 4.1 pour cent comestible contre un minimum de 60, et qui s'est échappée dans la Batterie A comme un contaminant à arracher et réensemencer.
3. Dr Sofi Rask a saboté un essai vivrier : c'est Rask qui a posé la dérivation non dosée de la Batterie B, pour que SG-2 échoue à son analyse et soit arrachée.

### Après le dépôt - RAPPORT DÉPOSÉ — DEUXIÈME QUART

> Votre rapport entre dans le dossier de l'Anneau. La Batterie A reste éteinte. L'ordre d'arrachage sort de suspension au cycle de réveil et l'équipe de la série MV est confirmée pour l'allée.

COMMANDEMENT :
> COMMANDEMENT : l'Anneau de culture B reste dans la tolérance du programme. Votre rapport sur la Soute C a été joint à l'incident HC-9 comme pièce à l'appui.

> RASK : Ils réensemenceront la Batterie A demain matin. Revenez dans neuf jours voir jusqu'où la lignée est arrivée.

### Carte de fin - FIN DU DEUXIÈME QUART

> Anneau B consigné et scellé. Au-dessus d'ESSAI ÉCHOUÉ, l'écran a dit la même chose tout le quart : ANNEAU B · VÉGÉTATION SECONDAIRE · DANS LES DÉLAIS.


---

## Quart 3 - Rangée de détention — Souche commune

**La question de ce quart :** L'équipage modifié et le cheptel en détention sont-ils deux programmes, ou un seul ?

**Budget :** 7 actions qui font avancer le temps.

### Consignes (Adeyemi, supervision du bloc, enregistrement)

> Encore Adeyemi — ma mutation a suivi celle du cheptel. Neuf jours après l'Anneau B, la végétation secondaire s'est refermée sur la Batterie A. Le Bloc G est déjà sous rétention de Classe 3 : vous travaillez donc la rangée sous rétention. Libérez le portoir de transfert, recoupez les habilitations des soigneurs de cette nuit, parcourez la rangée. L'équipe de la série MV pointe au cycle de réveil et je veux la rangée signée avant eux.

### Déroulement du quart (page à part, après les consignes)

> Comme avant : seul VALIDER consomme les 7 actions de cette nuit. Avant de déposer, il reste de la place pour une chose que personne ne vous a demandé de faire.

### Tâches affichées sur le HUD

- Libérer le portoir de transfert
- Recouper l'habilitation des soigneurs
- Parcourir la rangée de détention

### Ce que le joueur peut faire

Chaque entrée est un équipement ou une personne de la salle. Les entrées *valider* consomment une action et font avancer l'horloge du quart ; les entrées *lire* sont gratuites. Les conditions disent ce qui doit s'être produit avant.

#### row_board (objet, gratuit)

Invite : « Lire le panneau au-dessus du sas »

> BLOC G — RANGÉE DE DÉTENTION — DANS LA TOLÉRANCE. Il affiche cela depuis avant votre prise de quart, et le bloc est resté retenu tout ce temps. En dessous, le journal de la caméra de la rangée : quatre-vingt-dix secondes manquantes à 02:41, classées comme défaut de support.

#### locker_row (objet, gratuit)

Invite : « Lire les numéros des casiers »

> Huit casiers d'EPI, un par soigneur de la série MV : six plaqués 01 à 06, deux plaques vierges. La numérotation ne recommence pas côté enclos de la cloison. La première plaque de cellule indique 07.

#### ration_notice (objet, gratuit)

Invite : « Lire l'avis de la cambuse »

> LIGNE DE RATION 9 — SUPPLÉMENTÉE EN CYSTÉINE — CONTINUE — ARRÊT NON AUTORISÉ. En dessous, dans la même impression, le calendrier d'alimentation de la rangée. L'avis est épinglé dans la cambuse de l'équipage.

#### crew_listing (objet, gratuit)

Invite : « Parcourir la liste de l'équipage »

> OH-0031 / r3 — MV-04 — MODIFIÉ, SB-17 — R-4. Mara Vale n'est plus qu'un tampon de révision, et la classe de conservation dit ce qu'il advient du dossier quand elle s'arrête.

#### transfer_terminal (objet, valider - le temps avance)

*fermé une fois : rack_logged, report_only*

Invite : « Consigner les bandes du portoir et libérer 6-E vers la ligne froide ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Portoir BIO-6, sous-lot 6-E, libéré vers la ligne froide sous la classe d'admission K-BLACK, clé C0-ASH. Le retour SG-2 de HC-9 voyage avec lui. Le pied de page ORIG-ACC de chaque bande nomme la cote sous laquelle le dossier a d'abord été classé, dans un préfixe que cette série a cessé d'utiliser il y a des années. Sa classe de conservation dit combien de temps le dossier est gardé et comment il est clos.

*Pièce versée :* **ORIG-ACC sur la bande du portoir** (source : Terminal de transfert)

> Portoir BIO-6, sous-lot 6-E, voyageant avec le retour SG-2 sous HC-9. Chaque bande imprime les trois mêmes champs : MARQUEUR DE LIGNÉE EV-0143, CONSERVATION R-1, ORIG-ACC VG-0031. Mention type en pied de page, corps six : la cote sous laquelle ce dossier a d'abord été classé. Les cotes ne sont pas réattribuées.

#### clearance_console (terminal, valider - le temps avance)

*exige : rack_logged; fermé une fois : clearance_logged, report_only*

Invite : « Cocher le recoupement des habilitations des soigneurs de cette nuit ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Huit badges, huit correspondances. MV-06 : Classe 3, quarante heures, norme applicable OH-0092. Le contrôle passe : deux sujets, deux normes, aucun conflit. Votre propre carte s'arrête à quatre dixièmes de partie par million. La jauge de la galerie derrière vous indique deux dixièmes.

*Pièce versée :* **La norme applicable à MV-06** (source : Console d'habilitation)

> SOIGNEUR MV-06. Norme applicable OH-0092 (ORIG-ACC VG-0009 selon l'index). Marqueur d'éligibilité OH-0044, identification seulement, ORIG-ACC VG-0031. Habilité Classe 3, quarante heures par cycle, élimination selon la norme. Conservation R-4. Le cheptel de la même fiche relève d'EV-0114 en conservation R-1, et OH-0092 ne peut pas être ouverte depuis la liste de l'équipage.

#### cell_seven (objet, valider - le temps avance)

*exige : clearance_logged; fermé une fois : row_logged, report_only*

Invite : « Confirmer les relevés de la rangée de détention par rapport au panneau ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Dix cellules concordent avec le panneau. La cellule 14 est une silhouette sur verre dépoli et la cellule 11 un chiffre de masse et un bruit. La cellule 7 est en cycle d'entretien, la vitre dégagée, et l'animal à l'intérieur se toilette un avant-bras, sans hâte, comme le fait une créature quand rien ne va mal. Le volet tombe pendant que vous écrivez encore.

*Pièce versée :* **Cellule 7, clause 4** (source : Plaque de la cellule 7)

> Boulonnée à hauteur de poitrine à côté de la vitre : NORME EV-0114, ATMOSPHÈRE CLASSE 3, CLAUSE 4 — EXPOSITION CONTINUE NE DEVANT PAS DÉPASSER 40 h PAR CYCLE. Pied de page : ORIG-ACC VG-0009. Le tampon de révision indique r1. Elle n'a jamais été modifiée. Un spécimen ne fait pas de quarts.

#### cell_seven (objet, valider - le temps avance)

*exige : holm_questioned; fermé une fois : side_channel_spent, names_read, report_only*

Invite : « Lire ce qui est gravé à l'intérieur du cadre de la cellule 7 ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> En bas du cadre, là où la serpillière ne passe pas : des noms. Pas des cotes — des noms, de trois mains différentes, les plus anciens barrés et refaits dans le lettrage plus récent qu'utilise l'équipage. Derrière le volet tombé, quelque chose dans la cellule 7 déplace son poids pendant que vous les lisez. Cela ne fait aucun bruit.

*Pièce versée :* **Des noms, pas des numéros** (source : Cellule 7)

> À l'intérieur du cadre de la cellule 7, gravés bas et polis par le frottement : des noms de plusieurs mains, les plus anciens barrés et réécrits dans le lettrage plus récent de l'équipage. Quelqu'un qui travaille sur cette rangée donne des noms au cheptel, et quelqu'un d'autre tient ces noms à jour.

#### archive_index (terminal, valider - le temps avance)

*exige : row_logged; fermé une fois : index_resolved, report_only*

Invite : « Rapprocher le préfixe mort VG de la série actuelle ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> L'index est enregistré comme équipement et non comme archive : il répond donc à tout ce qu'on lui demande. Le VG-0009 de la plaque renvoie deux successeurs actifs : EV-0114 et OH-0092. Sous eux figure le certificat qui a clos la série VG en EV et OH, et il indique RÉSIDU 0 : aucune cote, dit-il, n'est passée dans les deux.

*Pièce versée :* **Migration M-3, résidu zéro** (source : Index des archives froides)

> CERTIFICAT DE CLÔTURE M-3. Série VG close, redistribuée 331 sur 331, EV 214, OH 117, RÉSIDU 0 — le résidu étant toute cote passée dans les deux séries. Requête VG-0009 : deux successeurs actifs, EV-0114 et OH-0092, tous deux ORIG-ACC VG-0009, tous deux renvoyant à une même caisse sur l'étagère C-Cold 4.

#### holm (personne, valider - le temps avance)

*exige : index_resolved; fermé une fois : holm_questioned, report_only*

Invite : « Demander à Holm quel genre d'absence est OH-0092 ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Elle ne touche pas au terminal. Un défaut reçoit un bon de travail, dit-elle. Une purge reçoit une stèle avec le numéro toujours dessus. Celle-ci a reçu un compte. C'est elle qui a coupé les quatre-vingt-dix secondes de la caméra de la rangée à 02:41 et les a classées comme défaut, parce qu'un défaut est le genre d'absence pour lequel personne ne convoque personne.

*Pièce versée :* **Un compte qui ne tombe pas juste** (source : Ester Holm)

> Holm trie l'absence pour gagner sa vie. Un défaut de support laisse la ligne présente et marquée illisible. Une purge de conservation laisse une stèle : le numéro gardé, le titre remplacé. Une couche d'autorisation ne laisse aucune ligne, et un compte d'en-tête qui ne tombe pas juste. L'en-tête de la série OH indique 117. La liste en affiche 116, et il n'y a de stèle nulle part dedans.

#### holm (dialogue, valider - le temps avance)

*exige : holm_questioned; fermé une fois : side_channel_spent, holm_pressed, report_only*

Invite : « Demander à Holm où vont les dossiers quand on ne peut pas les modifier ? »

Confirmation : « VALIDER — LE TEMPS AVANCE »

> Elle tapote deux fois l'armoire d'archives. Chaque écriture sur ce pont est copiée vers un dépôt où la chaîne du Commandement ne peut pas puiser — ses prédécesseurs l'ont construit, et l'habilitation pour l'effacer n'a jamais été créée. Elle le dit comme on énonce une consigne d'incendie. Puis elle retourne à son classement.

*Pièce versée :* **Le dépôt que personne ne peut modifier** (source : Ester Holm)

> Les archives de la rangée copient chaque écriture vers un dépôt scellé hors de portée de la chaîne du Commandement. Rien de ce qui y est classé ne peut être modifié, reclassé ou barré ; l'habilitation pour le faire n'existe pas sur ce vaisseau. Holm l'entretient comme ses prédécesseurs l'ont fait — discrètement, et comme condition pour que le pont fonctionne tout court.

#### report_panel (rapport, valider - le temps avance)

*exige : holm_questioned; fermé une fois : report_submitted*

Invite : « Verrouiller ce rapport et terminer le quart ? »

Confirmation : « DÉPOSER — LE TEMPS AVANCE — IRRÉVOCABLE »

> Le registre du quart est clos. Le Bloc G reste ouvert sous l'incident GC-6.

### Alarmes pendant le quart

**Après l'action 1 - ACTION 1 — Bloc G retenu, Classe 3**

*Sous-titre :* [Tonalité ambre continue : le Bloc G reste sous rétention de Classe 3]

HOLM:
> Vous êtes la quatrième personne cette nuit à lire ce portoir à voix haute. Les trois autres avaient des clés.

**Après l'action 6 - ACTION 6 — Accès aux archives signalé ; bloc scellé**

*Sous-titre :* [Verrouillage des cloisons : Bloc G scellé pour audit]

HOLM:
> Ils réémettront le certificat d'ici demain matin. Les certificats, c'est facile. Demandez-moi dans une semaine ce que dit l'étiquette de l'étagère.

### Le tableau d'enquête

Cases que le joueur remplit avant de déposer :

- **Où cela a-t-il d'abord été classé ?** - accepte Evidence, Time
- **Qui relève de quelle norme ?** - accepte Evidence
- **Qu'est-ce qui maintient la séparation ?** - accepte Evidence, Time
- **Qu'a-t-on décidé avant que quiconque soit là ?** - accepte Evidence

### Conclusions proposées dans le rapport (le joueur en dépose une)

1. Deux programmes, l'un empruntant à l'autre : la limite d'exposition du cheptel a été écrite après la scission des séries et recopiée pour l'équipage, si bien qu'un soigneur est habilité à une limite écrite pour un animal.
2. La norme de l'équipage a été purgée : OH-0092 est passée sous sa classe de conservation lors de la scission des séries, c'est pourquoi l'habilitation de MV-06 cite une norme qui ne s'ouvre pas.
3. L'équipage et le cheptel sont deux branches d'un seul programme : la norme qui fixe les heures d'un soigneur et celle boulonnée à la cellule 7 partagent une cote plus ancienne que chacune des deux séries.

### Après le dépôt - RAPPORT DÉPOSÉ — TROISIÈME QUART

> Votre rapport entre dans le dossier de Génétique. La cellule 7 garde son volet baissé. Le portoir que vous avez libéré atteint la ligne froide à 05:12 et MV-06 en signe la réception ; son habilitation est renouvelée au cycle de réveil sous OH-0092.

COMMANDEMENT :
> COMMANDEMENT : la structure des séries est une question administrative et ne constitue pas une preuve de la structure du programme. Vos rapports sur la Soute C et l'Anneau B ont été regroupés avec celui-ci sous l'incident GC-6.

> HOLM : Ne mettez pas mon nom dans le rapport. Mettez-y le numéro.

### Carte de fin - FIN DU TROISIÈME QUART

> La rangée de détention est consignée et close. Le panneau au-dessus du sas a affiché la même chose tout le quart : BLOC G — RANGÉE DE DÉTENTION — DANS LA TOLÉRANCE.


---

## La dernière question - CYCLE DE RÉVEIL DANS QUARANTE MINUTES

> Trois quarts sont rédigés à votre nom et aucun n'a reçu de réponse. Au cycle de réveil, le journal quitte vos mains. Ce qui lui arrive d'ici là est la dernière chose que vous décidez sur ce vaisseau.

- **Remettre le journal en l'état** - Il remonte la chaîne.
  Le faire remonter la chaîne, comme tout journal de quart. Il est complet, il est signé, et c'est au Commandement de le lire.
- **Contresigner les rapports d'incident** - Un second nom : le vôtre.
  SB-17 contre MV-04, et les deux qui suivent. Les papiers sont déjà rédigés ; il ne leur manque qu'un second nom sous le premier.
- **Tuer l'Anneau de culture B cette nuit** - Plus rien n'y vit.
  Couper la boucle de dosage et ouvrir l'anneau au vide. Ce qui pousse là-dedans cesse de pousser. Tout le reste aussi.
- **Le mettre là où on ne peut pas l'effacer** *(ouvert seulement si les trois conclusions déposées étaient justes)* - Hors d'atteinte.
  Les archives d'Ester Holm copient chaque écriture vers un dépôt où le Commandement ne peut pas puiser. Tout ce que vous avez est horodaté. Copié là-bas, ce n'est plus votre parole.

### FIN — OBÉISSANCE

> Votre journal monte à 05:12 et reçoit un accusé de réception à 05:19. Rien dans l'accusé ne contredit quoi que ce soit de ce que vous avez écrit. C'est à cela que vous penserez plus tard : il n'en avait pas besoin.

> La Soute C rouvre. L'Anneau de culture B déclare un rendement dans la tolérance du programme. Le Bloc G accomplit son cycle de réveil comme prévu et les badges MV pointent avec les autres.

> COMMANDEMENT : votre dossier est complet et vos conclusions sont notées. La survie exige que certaines informations ne circulent que dans un sens. Vous le comprendrez mieux à l'autre bout.

### FIN — BOUC ÉMISSAIRE

> Vous mettez votre nom sous les rapports d'incident. Cela prend quatre minutes. Trois noms disparaissent de la liste de l'équipage avant le cycle de réveil et ne sont pas remplacés, parce que la liste avait déjà été modifiée en prévision.

> MARA : Je croyais que vous lisiez le pont. C'était sur le pont depuis le début, et vous avez signé le papier à la place.

> Le programme ne perd rien. Il n'a jamais manqué de cheptel, et l'équipage en a toujours fait partie. Vous avez libéré la bande qui le disait.

### FIN — RUINE

> Vous coupez la boucle de dosage à 04:40 et videz l'Anneau B à 04:44. La végétation secondaire meurt en moins d'une minute. La Batterie A aussi, et le tapis racinaire dessous, et onze mille litres de l'eau qu'elles nettoyaient toutes deux.

> Les étiquettes disaient à quoi servait la souche. La reprise d'air au-dessus des bacs disait ce qu'elle faisait d'autre. L'anneau était l'arme et les poumons.

> Le vaisseau fait la traversée sur de l'air stocké et des rations réduites. Le programme est reconstruit à partir du cheptel en détention en moins d'un an, parce que le cheptel en détention n'a jamais été dans l'Anneau B.

### FIN — VERSÉ AU DOSSIER (la bonne fin)

> Ester Holm ne demande pas ce que c'est. Elle prend le journal, compare les horodatages aux siens, et le classe par numéro dans le dépôt où le Commandement n'a jamais pu puiser. Cela prend onze minutes.

> Au cycle de réveil, il est à quatre endroits. À la fin de la semaine, il est devant une audience, et l'audience est la première chose sur ce vaisseau depuis six ans à laquelle le Commandement doit répondre au lieu d'en accuser réception.

> MARA : Une audience. Chaque badge modifié dans une même salle avec le Commandement, et cette fois c'est le Commandement qui signe pour l'arrêt.

> Rien n'est défait. BIO-6 est toujours sur la ligne froide, l'Anneau B fait toujours pousser ce pour quoi il a été construit, et les badges MV pointent toujours à chaque cycle de réveil sous un dossier modifié.

> Mais la chaîne est écrite maintenant, avec des noms dessus, et ce n'est plus à vous seulement de la porter. Ce n'est pas un sauvetage. Sur ce vaisseau, à cette heure, c'est tout ce qu'un seul quart pouvait faire.


---

## Corrigé (à lire en dernier)

- Quart 1, conclusion 1 : fausse ; exige les indices seal_marks, manifest_override
- Quart 1, conclusion 2 : **JUSTE** (canonique) ; exige les indices camera_2314, command_access
- Quart 1, conclusion 3 : fausse ; exige les indices manifest_override, command_access
  - indice « Scellé C-17, refait après coup » étaye : moved_accessed, contradicts
  - indice « Contreseing sous la ligne » étaye : authorized, supports
  - indice « Berceau 2-4, vide à 23:14 » étaye : was_at, occurred_before_after, contradicts
  - indice « Champ opérateur, un niveau au-dessus » étaye : authorized, occurred_before_after, supports, contradicts
- Quart 2, conclusion 1 : **JUSTE** (canonique) ; exige les indices index_fail, closure_tags
- Quart 2, conclusion 2 : fausse ; exige les indices index_fail, growth_front
- Quart 2, conclusion 3 : fausse ; exige les indices dosing_bypass, index_fail
  - indice « Dérivation non dosée » étaye : supports, moved_accessed
  - indice « Front de dépérissement en marche » étaye : moved_accessed, contradicts, was_at
  - indice « Un mot de forestier » étaye : contradicts
  - indice « Analyse SG-2 : ESSAI ÉCHOUÉ » étaye : supports, occurred_before_after, contradicts
  - indice « Étiquettes imprimées avant l'arrivée » étaye : occurred_before_after, supports
- Quart 3, conclusion 1 : fausse ; exige les indices cell_placard, clearance_pair
- Quart 3, conclusion 2 : fausse ; exige les indices clearance_pair, holm_taxonomy
- Quart 3, conclusion 3 : **JUSTE** (canonique) ; exige les indices custody_strip, concordance_hit
  - indice « ORIG-ACC sur la bande du portoir » étaye : occurred_before_after, supports
  - indice « La norme applicable à MV-06 » étaye : authorized, contradicts
  - indice « Cellule 7, clause 4 » étaye : was_at, supports
  - indice « Migration M-3, résidu zéro » étaye : occurred_before_after, contradicts
  - indice « Un compte qui ne tombe pas juste » étaye : contradicts, supports

Fins selon le choix : accept_command -> obedience, blame_workers -> scapegoat, destroy_weapon -> ruin, redirect -> redirect
