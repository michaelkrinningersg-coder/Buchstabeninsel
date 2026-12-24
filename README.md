# Buchstabeninsel

Lernspiel für den Touch-Bildschirm: Laute, Buchstaben, Silben, später Schreiben und Rechnen.
Gebaut mit Godot 4.7.1, läuft als einzelne exe unter Windows, ohne Internet.

**Stand 0.5.0:** Pirateninsel mit zwei Lernspielen. Drache, Roboter und Piratenpinguin regen sich auch von selbst,
Truhe, Fass, Muschel, Krebs, Papagei, Schiff, Palmen, Meer und Wasserfall lassen sich antippen.

Das **Fernrohr** am Strand öffnet das erste Lernspiel: Buchstabe M, A oder O wählen, dann das Bild antippen, das mit diesem Laut
beginnt. Sechs Aufgaben je Runde. Bei Fehlern wird geholfen: Wort noch einmal hören, ein falsches Bild verblasst, zuletzt gemeinsam lösen.

Die **Silbenrutsche**: Das Kind zieht den Pinguin mit dem M die Rutsche hinunter, dabei klingt „mmm“, bis er an das A stößt: MA.
Antippen genügt auch, dann rutscht er allein. Danach wird die Silbe gesucht („Wo steht MA?“). Silben: MA, MO, AM, OM.

Der Lernstand liegt lokal in `user://stand.json`.

Die Laute mmm, aaa und ooo sind noch Platzhalter. Eigene Aufnahmen kommen als `laut_m.wav`, `laut_a.wav`, `laut_o.wav` (oder `.ogg`) in den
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
python3 werkzeuge/toene_erzeugen.py toene                    # Geräusche neu erzeugen
godot --headless --path . --import                           # nach neuen Bildern
godot --path . -- --probe=/pfad/ordner                       # Selbsttest mit Screenshots
godot --path . --write-movie film.avi --fixed-fps 30 -- --film
godot --path . -- --fernrohr                                 # Fernrohr-Spiel direkt starten
godot --path . -- --fernrohr --probe-fernrohr=/pfad/ordner   # spielt eine ganze Runde durch
godot --path . -- --rutsche                                  # Silbenrutsche, Selbsttest mit --probe-rutsche=/pfad/ordner
godot --path . -- --abc=langsam,schnell                     # ABC-Lied direkt abspielen
godot --headless --path . --export-release Windows ausgabe/Buchstabeninsel.exe
```
