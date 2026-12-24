# Buchstabeninsel

Lernspiel für den Touch-Bildschirm: Laute, Buchstaben, Silben, später Schreiben und Rechnen.
Gebaut mit Godot 4.7.1, läuft als einzelne exe unter Windows, ohne Internet.

**Stand 0.2.0:** bewegte Testszene der Pirateninsel. Drache, Roboter und Piratenpinguin regen sich auch von selbst,
Truhe, Fass, Muschel, Krebs, Papagei, Schiff, Palmen, Meer und Wasserfall lassen sich antippen.

## Bedienung

Antippen mit Finger, Stift oder Maus. `Esc` beendet, `F11` wechselt zwischen Vollbild und Fenster.

## Aufbau

| Ordner | Inhalt |
| --- | --- |
| `szenen/`, `skripte/` | Spiel. `strand.gd` ist die Szene, `figur.gd` die Gliederpuppe für alle Figuren |
| `shader/` | Meer, Wasserfall, Palmen und das Bewegen der Figuren |
| `rohbilder/` | gemalte Vorlagen (KI-Bilder, freigestellt) |
| `bilder/` | daraus erzeugt, nicht von Hand ändern |
| `toene/` | selbst erzeugte Geräusche |
| `werkzeuge/` | Bilder und Töne erzeugen, Selbsttest, Filmaufnahme |

## Befehle

```bash
python3 werkzeuge/bilder_vorbereiten.py rohbilder bilder     # Bilder neu erzeugen
python3 werkzeuge/toene_erzeugen.py toene                    # Geräusche neu erzeugen
godot --headless --path . --import                           # nach neuen Bildern
godot --path . -- --probe=/pfad/ordner                       # Selbsttest mit Screenshots
godot --path . --write-movie film.avi --fixed-fps 30 -- --film
godot --headless --path . --export-release Windows ausgabe/Buchstabeninsel.exe
```
