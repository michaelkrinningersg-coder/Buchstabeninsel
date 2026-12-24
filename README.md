# Buchstabeninsel

Lernspiel für den Touch-Bildschirm: Laute, Buchstaben, Silben, später Schreiben und Rechnen.
Gebaut mit Godot 4.7.1, läuft als einzelne exe unter Windows, ohne Internet.

**Stand 0.3.0:** bewegte Testszene der Pirateninsel. Drache, Roboter und Piratenpinguin regen sich auch von selbst,
Truhe, Fass, Muschel, Krebs, Papagei, Schiff, Palmen, Meer und Wasserfall lassen sich antippen.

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
godot --path . -- --abc=langsam,schnell                     # ABC-Lied direkt abspielen
godot --headless --path . --export-release Windows ausgabe/Buchstabeninsel.exe
```
