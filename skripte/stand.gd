extends Node
## Lernstand, nur lokal auf diesem Rechner (user://stand.json).

const DATEI := "user://stand.json"
var daten := {"laute": {}, "silben": {}, "trommeln": {}, "woerter": {}, "schreiben": {}, "zahlen": {}, "rechnen": {}, "teilen": {}, "schiff": {"teile": 0, "gebaut": 0},
	"album": {},                    # Wort -> 1 (neu) oder 2 (im Album schon gesehen)
	"stimme": "eigen"}              # Buchstabenlaute: "eigen" = eigene Aufnahmen, wo vorhanden; "drache" = immer der Drache
var weiter := ""                   # Spiel, zu dem es nach der Werft zurueckgeht


func _ready() -> void:
	if FileAccess.file_exists(DATEI):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
		if d is Dictionary and d.has("laute"):
			daten.merge(d, true)


func laut(z: String) -> Dictionary:
	return eintrag("laute", z)


func silbe(s: String) -> Dictionary:
	return eintrag("silben", s)


func eintrag(bereich: String, z: String) -> Dictionary:
	if not daten[bereich].has(z):
		daten[bereich][z] = {"allein": 0, "mit_hilfe": 0, "runden": 0}
	return daten[bereich][z]


func geloest(z: String, hilfen: int, bereich := "laute") -> void:
	eintrag(bereich, z)["allein" if hilfen == 0 else "mit_hilfe"] += 1
	_speichern()


func runde(z: String, bereich := "laute") -> void:
	eintrag(bereich, z).runden += 1
	_speichern()


## Ein geloestes Wort kommt als Bild ins Sammelalbum.
func sammeln(w: String) -> void:
	if not daten.album.has(w):
		daten.album[w] = 1
		_speichern()


func neue_bilder() -> Array:
	return daten.album.keys().filter(func(w: String) -> bool: return daten.album[w] == 1)


func angesehen(w: String) -> void:
	daten.album[w] = 2
	_speichern()


func eigene_laute() -> bool:
	return daten.stimme == "eigen"


func stimme_waehlen(welche: String) -> void:
	daten.stimme = welche
	_speichern()


func schiff() -> Dictionary:
	return daten.schiff


## Eine geschaffte Runde bringt ein Bauteil, solange das Schiff noch nicht fertig ist.
func teil_verdienen() -> bool:
	if daten.schiff.teile >= 12:
		return false
	daten.schiff.teile += 1
	_speichern()
	return true


func teil_angebaut() -> void:
	daten.schiff.gebaut = mini(daten.schiff.gebaut + 1, daten.schiff.teile)
	_speichern()


func _speichern() -> void:
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(daten, "\t"))
