# Buchstabeninsel: Arbeitsregeln

Konzept mit allen Entscheidungen: https://claude.ai/artifact/CpZmPU1AH664VoGHJuxiv2

## Zusammenarbeit
- Deutsch. Kleine Schritte: eine Änderung, Screenshots oder kurzer Film, dann Rückfrage.
- Fragen immer als Auswahl zum Anklicken stellen. Michael entscheidet, nichts Großes ohne Freigabe.

## Spielregeln
- Alles wird gesprochen, nichts muss gelesen werden. Laute statt Buchstabennamen („mmm“, nicht „Em“).
- Erst Großbuchstaben, bis ganze Wörter gelesen werden, danach Kleinbuchstaben.
- Fehler lösen Hilfe aus: kein Buzzer, keine Leben, kein Zeitdruck, kein Punktabzug.
- Keine Zufriedenheits- oder Moralmechanik. Figuren werden nicht traurig, nichts geht verloren.
- Animationen erklären den Lerninhalt.

## Bild und Technik
- Stil: gemaltes Bilderbuch (Aquarell/Gouache). Keine Emojis.
- Figuren: Bild plus drei Gewichtskarten, bewegt über bis zu 8 Knochen (`figur.gd`, `figur.gdshader`).
  Gelenke und Flächen stehen in `werkzeuge/bilder_vorbereiten.py` (Koordinaten 0–1000).
  Weiche Figuren verformen sich; der Roboter hat eigene Armlagen, sonst zieht der Spalt zum Rumpf Fäden.
- In Canvas-Shadern enthält `COLOR` im Fragment schon die Textur: Tönung über `varying` weiterreichen,
  sonst wird das Bild doppelt multipliziert und zu dunkel.
- Eingabe nur über `InputEventScreenTouch`; Mausklicks werden in Touch umgewandelt.
- Vor jedem Commit den Selbsttest laufen lassen und die Bilder ansehen.
- Keine Namen, Fotos oder Kinderstimmen ins Repo. Spielstände und Aufnahmen bleiben lokal (`user://`).

## Stimme und Lied
- Drachenstimme: „quirlig und weich“ = Stimme B aus `werkzeuge/stimme_erzeugen.py`, danach 14 % höher (asetrate).
- Qwen3-TTS wurde am 24.12. verglichen und abgelehnt (englischer Akzent). Es bleibt bei Stimme B (Chatterbox).
- Einzelne Laute (mmm, aaa) spricht Michael selbst ein, nicht die KI.
- ABC-Lied: `werkzeuge/abc_singen.py` zieht gesprochene Buchstaben mit PSOLA (Praat) auf Tonhöhe, in A-Dur (tiefer klingt weniger künstlich, am 24.12. freigegeben). Jeder Buchstabe hat eine eigene Note,
  L-M-N-O-P wird nicht zusammengedrängt. Das Lied nutzt Buchstabennamen und gehört deshalb nicht in die Lautspiele.
- Sprachausgaben immer mit einer Phonemerkennung gegenprüfen (wav2vec2-lv-60-espeak-cv-ft), Whisper allein reicht bei Buchstaben nicht.
- Einzelne Wörter nicht allein sprechen lassen (werden undeutlich), sondern im Satz „Das Wort heißt: Mond. Noch einmal: Mond.“
  (`werkzeuge/woerter_sprechen.py`), dann an der Pause ausschneiden und mit Whisper und Phonemerkennung prüfen.
- Laute im Spiel: `Sprecher` nimmt zuerst `user://laute/laut_m.wav` bzw. `.ogg`, sonst den Drachen aus `toene/sprache/`.
  Umschalter „Drache / Meine Stimme“ oben auf der Aufnahmeseite (`Stand.daten.stimme`, Wunsch 25.12.); Aufnahmen bleiben bei „Drache“ gespeichert.
- Stimmenvergleich 25.12. (gleiche Sätze, 32 Wörter, Whisper small): Stimme B 25, Kerstin (Piper) 26, Thorsten (Piper) 28 verstanden.
  Piper mit Lautschrift `[[ maː ]]` macht einzelne Silben und Laute nicht sauber. GCompris hat nur Buchstabennamen und GPL.
  KI-Stimmumwandlung (`chatterbox.vc`) taugt für Sätze, zerstört aber gehaltene Laute (aus „mmm“ wird Gebrabbel). Für Laute nur Tonhöhe und
  Klangfarbe anheben (Praat „Change gender“, Formanten 1,22, Ton 257 Hz), dann bleibt der Laut erhalten.

## Lernspiele
- Aufbau wie `fernrohr.gd`: Phasen, drei Hilfestufen, sechs Aufgaben je Runde, Lernstand über `Stand` (`user://stand.json`).
- Wortbilder eindeutig wählen: kein Bild, das ein Kind anders nennen könnte und das dann mit dem gesuchten Laut beginnt.
- Silben: nie zwei einzeln gesprochene Laute aneinanderhängen, der Übergang fehlt dann. `werkzeuge/silben_bauen.py` dehnt eine echte
  Silbe; der gehaltene Laut (`halt_m`) hat dieselbe Tonhöhe wie der Anfang von `zug_ma`, damit der Anschluss nicht zu hören ist.
- Silbenwörter für die Trommel: `werkzeuge/trommel_silben.py` richtet das Wort an seiner Lautfolge aus und schneidet dort. Neue Wörter in die Liste `W`.
- Einen Buchstaben ergänzen: Wörter in `fernrohr.gd` (`ZIELE`, unklare in `NICHT`), Silben in `rutsche.gd` (`WORT`), dazu `laut_`, `halt_`,
  `silbe_`, `langsam_`, `zug_`, `z_`, `f_` aus `silben_bauen.py`. „Schmetterling“ ist kein S-Wort, er klingt „sch“.
- Wörter und Silbentrennung stehen nur in `wortschatz.gd` (auch die Album-Seiten). Neues Wort: Bild `w_`, Ton `wort_`, `takt_` je Silbe, Eintrag dort.
- Gelöstes Wort -> `Stand.sammeln(wort)` (Album). Rundenende -> `Stand.teil_verdienen()`, dann zur Werft und über `Stand.weiter` zurück ins Spiel.
- Schiff: `werkzeuge/schiff_teile.py` zerlegt das fertige Bild in zwölf Teile, `schiff.gdshader` blendet sie über eine Karte ein.
  Werft, Strand und Auslaufen nutzen dieselbe Klasse `Schiff`.
- Flaschenpost: Nach dem Zusammenschieben wird das ganze Wort einmal gesprochen (Wunsch 25.12.). Beim Alleinlesen erst nach einem Fehler oder am Ende.
- Schreiben: Wege der Buchstaben in `spur.gd` (`STRICHE`, Kasten 0–1, Reihenfolge und Richtung wie in der Schule). Neuer Buchstabe: dort, in `BREIT`
  und in `REIHE` (`schreiben.gd`). Beginnen zwei Striche am selben Punkt (A, M), entscheidet die Fingerspur, welcher gemeint ist.
- Aufnahmeseite `aufnahme.gd`: Neuer Laut kommt in die Liste `LAUTE`. Test mit virtuellem Mikrofon (PulseAudio null-sink als Standardeingang).
- Einfarbige gezeichnete Flächen (Rinne, Welle) bekommen `korn.gdshader`, sonst fallen sie aus dem Aquarellstil.
- Wörter mit noch unbekannten Buchstaben erst nach den leichten (`LANG` in `lesen.gd`).
- Silbenfarben überall gleich: `Boegen.FARBEN` (blau, rot).
- Zweite Gruppe E, N, T, R, F, P: Laute aus `laute_gruppe2.py`, Silben aus `silben_schnitt_gruppe2.txt`. T und P werden nicht gerutscht (nicht haltbar).
  Das R am Wortanfang spricht die KI-Stimme zu schwach, deutlich ist es nur mitten im Satz („mein Roboter“). RA gibt es deshalb nicht.
- Ausgeschnittene Wörter mit `wort_saeubern.py` von Resten des Trägersatzes befreien. Undeutliche Wörter anders schreiben („Pallme“) oder in einen
  natürlichen Satz setzen. Silben nacheinander mit Whisper gegenhören; was nicht verstanden wird, kommt nicht in Trommel oder Flaschenpost.
- Freigegeben: Fernrohr (24.12.), ABC-Lied gesungen (24.12.), Silbenrutsche, Buchstaben L, I, S, Trommel mit Silben, Schiff,
  Sammelalbum (große Bilder), Flaschenpost (mit gesprochenem Wort), Schreiben im Sand, Aufnahmeseite (alle 25.12.).
- Buchstaben E, N, T, R, F, P freigegeben, alle Buchstaben sofort wählbar (25.12.).
- Dritte Gruppe U, D, H, K, W, B, G (0.10.0): Laute aus `laute_gruppe3.py`, Silben WA, WO, MU, UN aus `silben_schnitt_gruppe3.txt`. In allen Spielen, freigegeben samt der 32 Wörter (25.12.).
  In die Trommel und Flaschenpost kamen nur Wörter mit deutlichen Silben (geprüft: ufo unterhose delfin drache daumen koffer kamel wuerfel biene giraffe gurke sind zu undeutlich).
- Entscheidung 25.12.: Buchstabenlaute spricht Michael einmal ein (Aufnahme im Chat), sie werden geschnitten und heller gemacht und ersetzen dann den Drachen.
  Die Rohaufnahme kommt nicht ins Repo. Wörter und Sätze bleiben beim Drachen (Stimme B), undeutliche werden neu aufgenommen. Umschalter freigegeben.
- Ziffern 0 bis 9 im Sand (0.13.0, freigegeben 25.12. samt Schreibwegen: 4 und 5 zwei Striche, 7 mit Querstrich): Wege in `spur.gd`, Reihenfolge `ZIFFERN` in
  `schreiben.gd`. Die drei Klötze rechts (`WECHSEL`) führen von den Buchstaben zu den Ziffern und zurück. Zur Ziffer zeigt die Linse die Menge in Münzen.
- Rechnen in der Schatzhöhle (`schatz.gd`, vom Strand über die Truhe): drei Stufen, Reihenfolge am 25.12. gewählt: 1. Truhe füllen (0.11.0, Zahlen gleich
  bis 10, freigegeben 25.12.), 2. Wie viele sind in der Truhe? (`truhe.gd`,
  Plus und Minus bis 10, zweite Zahl höchstens 5, 0.12.0, freigegeben 25.12.), 3. Schatz aufteilen
  (`teilen.gd`, 0.14.0, freigegeben 26.12.; je Runde eine Zahl von 3 bis 10, erst bis zu vier Wege finden, dann die fehlende Zahl). Aussehen von Höhle, Tablett, Münzen freigegeben.
  Das Tablett ist ein Zehnerfeld (2 x 5); Münzen rollen immer in die nächste freie Mulde, damit man die Fünf auf einen Blick sieht.
  Zahlwörter `zahl_1` bis `zahl_10` stammen aus einer gesprochenen Zählreihe („Wir zählen: eins ... zwei ...“), einzeln gesprochen wurden sie undeutlich.
  Eingang mit Auswahl ist `hoehle.gd`. In den Ansagen „Schatzkiste“ sagen, „Truhe“ verschluckt die Stimme („Tour“); „Münzen“ möglichst meiden.
  Münzen verschwinden hinter `truhe_rand.png` (Vorderwand von `truhe_leer.png`, gleicher Ausschnitt). Blauer Ring: zuerst da oder bleibt übrig, roter Ring: kommt dazu oder geht weg.
- Vierte Gruppe (0.15.0, freigegeben 26.12. samt der 31 Wörter und der Sternseite): J, Z, SCH, EI, AU im Fernrohr, auf der Aufnahmeseite und im Album; J, V, Z, X, Y, C, Q zusätzlich im Sand,
  damit ist das Alphabet zum Schreiben vollständig. V, X, Y, C, Q (`Wortschatz.SELTEN`) klingen wie andere
  Buchstaben: nicht ins Fernrohr, ihre Wörter gewinnt man beim Schreiben, im Album liegen sie gemeinsam auf der Sternseite. `Wortschatz.laut(z, wort)` liefert den Laut
  (V in Vogel mit F, in Vase und Vulkan mit W). „Aubergine“ beginnt mit O und taugt nicht für AU. Ähnliche Laute stehen in `FERN` (`fernrohr.gd`) nie nebeneinander.
  CH und Umlaute fehlen: Am Wortanfang kommen sie kaum vor, dafür bräuchte es ein Spiel „Wo steckt der Laut?“. Vorläufige Laute aus `laute_gruppe4.py`.
- Vierte Gruppe in den übrigen Spielen (0.16.0, freigegeben 26.12. samt Silben und breiten Klötzen): Rutsche JA, JO, SCHA, SCHU, MAU, SEI, LEI (Schnitte in `silben_schnitt_gruppe4.txt`),
  Trommel mit 19 neuen Wörtern, Flaschenpost mit AUTO, JOJO, EIMER, SEIFE, LEITER, ZEBRA. Z rutscht nicht (nicht haltbar, wie T und P).
  SCH, EI und AU stehen als ein breiter Klotz (`Klotz.neu(z, kante, true)`, `Silbe.laute()`), weil sie zusammen einen Laut ergeben. Das gilt auch in alten Wörtern (AMEISE).
  Undeutliche Silben eines Worts: einzeln als „Zusammen heißt das: Au!“ sprechen lassen und in `AUS_SILBE` (`trommel_silben.py`) zusammensetzen, das ist viel klarer als Schneiden im Wort.
  Wechselklänge (AU, EI): Aufnahme mit vollem Gleiten bis zum Schluss wählen (Formanten messen), sonst klingt MAU wie „ma“.
