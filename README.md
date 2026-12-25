# Buchstabeninsel

Lernspiel für den Touch-Bildschirm: Laute, Buchstaben, Silben, später Schreiben und Rechnen.
Gebaut mit Godot 4.7.1, läuft als einzelne exe unter Windows, ohne Internet.

**Stand 0.7.0:** Pirateninsel mit vier Lernspielen, Schiff und Sammelalbum. Drache, Roboter und Piratenpinguin regen sich auch von selbst,
Truhe, Fass, Muschel, Krebs, Papagei, Schiff, Palmen, Meer und Wasserfall lassen sich antippen.

Das **Fernrohr** am Strand öffnet das erste Lernspiel: Buchstabe M, A, O, L, I oder S wählen, dann das Bild antippen, das mit diesem Laut
beginnt. Sechs Aufgaben je Runde. Bei Fehlern wird geholfen: Wort noch einmal hören, ein falsches Bild verblasst, zuletzt gemeinsam lösen.

Die **Silbenrutsche**: Das Kind zieht den Pinguin mit dem M die Rutsche hinunter, dabei klingt „mmm“, bis er an das A stößt: MA.
Antippen genügt auch, dann rutscht er allein. Danach wird die Silbe gesucht („Wo steht MA?“). Silben: MA, MO, AM, OM, LA, LO, LI, SA, SO, IM.
Jede Runde bringt zuerst die Silben, die noch am wenigsten geübt sind.

Die **Fasstrommel**: Wörter in Silben trommeln, bei jedem Schlag hüpft der Pinguin einen Stein weiter. Erst gemeinsam, dann allein
(„Wie oft musst du trommeln?“). Stimmt die Zahl nicht, wird das Wort in Silben vorgesprochen, und jede Silbe bekommt ihren Bogen.
Unter dem Bild stehen die Silben in Blau und Rot (BA NA NE).

Die **Flaschenpost** (Flasche im Meer) ist das erste Lesespiel: Im Brief liegen Silben, das Kind schiebt sie zusammen (LI + MO) und hört sie dabei.
Danach sucht es das passende Bild unter ähnlichen Wörtern. In der zweiten Hälfte der Runde liest es dieselben Wörter allein.
Wörter: MAMA, LAMA, OMA, LIMO, SOFA, LILA, später LOLLI, LASSO, SALAMI.

Das **Schiff** ist die Belohnung: Jede geschaffte Runde bringt eines von zwölf Bauteilen. Das Kind zieht es an den leuchtenden Platz.
Das Schiff am Strand wächst mit, und wenn alles angebaut ist, läuft es aus.

Das **Sammelalbum** (Buch am Strand): Jedes gelöste Wort klebt als Bild auf der Seite seines Anlauts, 48 Bilder insgesamt.
Antippen spricht Laut und Wort, noch fehlende Bilder sind graue Schatten.

Der Lernstand liegt lokal in `user://stand.json`.

Die einzelnen Laute sind noch Platzhalter. Eigene Aufnahmen kommen als `laut_m.wav`, `laut_a.wav` und so weiter (oder `.ogg`) in den
Ordner `user://laute` (Windows: `%APPDATA%\Godot\app_userdata\Buchstabeninsel\laute`) und haben Vorrang.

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
python3 werkzeuge/toene_erzeugen.py toene                    # Geräusche neu erzeugen
godot --headless --path . --import                           # nach neuen Bildern
godot --path . -- --probe=/pfad/ordner                       # Selbsttest mit Screenshots
godot --path . --write-movie film.avi --fixed-fps 30 -- --film
godot --path . -- --fernrohr                                 # Fernrohr-Spiel direkt starten
godot --path . -- --fernrohr --probe-fernrohr=/pfad/ordner   # spielt eine ganze Runde durch
godot --path . -- --trommel                                  # Fasstrommel, Selbsttest mit --probe-trommel=/pfad/ordner
godot --path . -- --rutsche                                  # Silbenrutsche, Selbsttest mit --probe-rutsche=/pfad/ordner
godot --path . -- --lesen                                    # Flaschenpost, Selbsttest: godot --path . -- --lesen --probe-lesen=/pfad
godot --path . -- --album                                    # Sammelalbum, Selbsttest mit --probe-album=/pfad
godot --path . -- --werft                                    # Schiff bauen, Selbsttest mit --probe-werft=/pfad
godot --path . -- --probe-kette=/pfad                        # Weg Spiel -> Werft -> Spiel -> Auslaufen
godot --path . -- --abc=langsam,schnell                     # ABC-Lied direkt abspielen
godot --headless --path . --export-release Windows ausgabe/Buchstabeninsel.exe
```
