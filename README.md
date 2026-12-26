# Buchstabeninsel

Lernspiel für den Touch-Bildschirm: Laute, Buchstaben, Silben, später Schreiben und Rechnen.
Gebaut mit Godot 4.7.1, läuft als einzelne exe unter Windows, ohne Internet.

**Stand 0.16.0:** Pirateninsel mit acht Lernspielen, dem ganzen Alphabet samt SCH, EI und AU, Schiff, Sammelalbum und Aufnahmeseite für eigene Laute. Drache, Roboter und Piratenpinguin regen sich auch von selbst,
Truhe, Fass, Muschel, Krebs, Papagei, Schiff, Palmen, Meer und Wasserfall lassen sich antippen.

Das **Fernrohr** am Strand öffnet das erste Lernspiel: Buchstabe wählen (M, A, O, L, I, S und E, N, T, R, F, P), dann das Bild antippen, das mit diesem Laut
beginnt. Sechs Aufgaben je Runde. Bei Fehlern wird geholfen: Wort noch einmal hören, ein falsches Bild verblasst, zuletzt gemeinsam lösen.

Die **Silbenrutsche**: Das Kind zieht den Pinguin mit dem M die Rutsche hinunter, dabei klingt „mmm“, bis er an das A stößt: MA.
Antippen genügt auch, dann rutscht er allein. Danach wird die Silbe gesucht („Wo steht MA?“). Silben: MA, MO, AM, OM, LA, LO, LI, SA, SO, IM, danach NA, RO, FA, FE, EN.
Jede Runde bringt zuerst die Silben, die noch am wenigsten geübt sind.

Die **Schatzhöhle** (Truhe am Strand antippen): Auf dem Schild steht eine Zahl bis 10, so viele Münzen kommen auf das Tablett mit zwei Fünferreihen. Danach zählt der Drache mit.
Im zweiten Spiel wirft der Pinguin Münzen in die Truhe oder nimmt welche heraus: **Wie viele sind jetzt drin?** Zur Lösung kommen die Münzen heraus und die Rechnung (3 + 2 = 5) erscheint.
Im dritten Spiel wird ein **Schatz auf zwei Kisten verteilt**: möglichst viele Wege finden, dann die fehlende Zahl nennen.

Die **Fasstrommel**: Wörter in Silben trommeln, bei jedem Schlag hüpft der Pinguin einen Stein weiter. Erst gemeinsam, dann allein
(„Wie oft musst du trommeln?“). Stimmt die Zahl nicht, wird das Wort in Silben vorgesprochen, und jede Silbe bekommt ihren Bogen.
Unter dem Bild stehen die Silben in Blau und Rot (BA NA NE).

Die **Flaschenpost** (Flasche im Meer) ist das erste Lesespiel: Im Brief liegen Silben, das Kind schiebt sie zusammen (LI + MO) und hört sie dabei.
Danach wird das Wort einmal ganz gesprochen, und das Kind sucht das passende Bild unter ähnlichen Wörtern. In der zweiten Hälfte der Runde liest es dieselben Wörter allein.
Wörter: MAMA, LAMA, OMA, LIMO, SOFA, LILA, dann LOLLI, LASSO, SALAMI, SALAT, dann PAPA, OPA, NASE, ENTE, TASSE, PIRAT, TOMATE, dann HASE, HOSE, DINO, DOSE, UHU, WOLKE, KRONE, GABEL, dann AUTO, JOJO, EIMER, SEIFE, LEITER, ZEBRA
und zuletzt BANANE, MELONE, ANANAS, AMEISE, PIZZA. Eine neue Stufe öffnet sich, wenn aus der vorigen alles einmal gelesen ist.

**Schreiben im Sand** (Spirale mit Stock): alle 26 Buchstaben und die Ziffern 0 bis 9 (drei Klötze rechts antippen) mit Finger oder Stift schreiben. Der Krebs läuft den Weg vor, dann drei Stufen:
Rinne mit Pfeilen, nur Punkte, frei zwischen zwei Linien. Verlässt der Finger den Weg, bleibt die Spur stehen und eine Muschel zeigt, wo es weitergeht.
Ein aufgelegter Handballen stört nicht. Eine Welle wischt den Sand für den nächsten Buchstaben frei.

Das **Schiff** ist die Belohnung: Jede geschaffte Runde bringt eines von zwölf Bauteilen. Das Kind zieht es an den leuchtenden Platz.
Das Schiff am Strand wächst mit, und wenn alles angebaut ist, läuft es aus.

Das **Sammelalbum** (Buch am Strand): Jedes gelöste Wort klebt als Bild auf der Seite seines Anlauts, 78 Bilder insgesamt.
Antippen spricht Laut und Wort, noch fehlende Bilder sind graue Schatten.

Der Lernstand liegt lokal in `user://stand.json`.

Oben auf der Aufnahmeseite steht der Umschalter **Drache / Meine Stimme**: Er bestimmt, wessen Laute im Spiel zu hören sind. Aufnahmen bleiben dabei immer gespeichert.

Die einzelnen Laute sind noch Platzhalter. Eigene Aufnahmen: am Strand das **Mikrofon oben rechts eineinhalb Sekunden gedrückt halten**, Laut wählen,
aufnehmen, anhören, behalten. Stille wird abgeschnitten, Brummen entfernt, die Lautstärke angeglichen. Die Dateien liegen nur auf dem Rechner in
`user://laute` (Windows: `%APPDATA%\Godot\app_userdata\Buchstabeninsel\laute`) und haben Vorrang. Die Rutsche nutzt weiter eigene Silbenaufnahmen.

Der Notenknopf führt zum **ABC-Lied**: langsam (Schildkröte) oder schnell (Hase), der gesungene Buchstabe steht groß auf der Tafel.

## Bedienung

Antippen mit Finger, Stift oder Maus. `Esc` beendet, `F11` wechselt zwischen Vollbild und Fenster.

## Aufbau

| Ordner | Inhalt |
| --- | --- |
| `szenen/`, `skripte/` | Spiel. `strand.gd` ist die Szene, `figur.gd` die Gliederpuppe für alle Figuren |
| `shader/` | Meer, Wasserfall, Palmen und das Bewegen der Figuren |
| `rohbilder/` | gemalte Vorlagen (KI-Bilder, freigestellt) |
| `bilder/` | daraus erzeugt, nicht von Hand ändern |
| `toene/`, `daten/` | selbst erzeugte Geräusche, ABC-Lied mit Zeiten und Mundbewegung |
| `schrift/` | Andika (Schrift für Leseanfänger, freie OFL-Lizenz) |
| `werkzeuge/` | Bilder und Töne erzeugen, Selbsttest, Filmaufnahme |

## Befehle

```bash
python3 werkzeuge/bilder_vorbereiten.py rohbilder bilder     # Bilder neu erzeugen
python3 werkzeuge/schiff_teile.py rohbilder .                # Schiff in Bauteile zerlegen
python3 werkzeuge/knoepfe.py bilder                          # runde Knöpfe mit neuen Zeichen
python3 werkzeuge/toene_erzeugen.py toene                    # Geräusche neu erzeugen
godot --headless --path . --import                           # nach neuen Bildern
godot --path . -- --probe=/pfad/ordner                       # Selbsttest mit Screenshots
godot --path . --write-movie film.avi --fixed-fps 30 -- --film
godot --path . -- --fernrohr                                 # Fernrohr-Spiel direkt starten
godot --path . -- --fernrohr --probe-fernrohr=/pfad/ordner   # spielt eine ganze Runde durch
godot --path . -- --schatz                                   # Schatzhöhle, Selbsttest mit --probe-schatz=/pfad/ordner
godot --path . -- --trommel                                  # Fasstrommel, Selbsttest mit --probe-trommel=/pfad/ordner
godot --path . -- --rutsche                                  # Silbenrutsche, Selbsttest mit --probe-rutsche=/pfad/ordner
godot --path . -- --lesen                                    # Flaschenpost, Selbsttest: godot --path . -- --lesen --probe-lesen=/pfad
godot --path . -- --schreiben                                # Schreiben im Sand, Selbsttest mit --probe-schreiben=/pfad (--kurz: nur M, --ziffern: alle Ziffern)
godot --path . -- --aufnahme                                 # Laute einsprechen; Selbsttest siehe werkzeuge/probe_aufnahme.gd
godot --path . -- --album                                    # Sammelalbum, Selbsttest mit --probe-album=/pfad
godot --path . -- --werft                                    # Schiff bauen, Selbsttest mit --probe-werft=/pfad
godot --path . -- --probe-kette=/pfad                        # Weg Spiel -> Werft -> Spiel -> Auslaufen
godot --path . -- --abc=langsam,schnell                     # ABC-Lied direkt abspielen
godot --headless --path . --export-release Windows ausgabe/Buchstabeninsel.exe
```
