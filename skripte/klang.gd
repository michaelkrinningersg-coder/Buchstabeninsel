extends Node
## Spielt kurze Geraeusche ab. Aufruf: Klang.spiele("plopp")

const ORDNER := "res://toene/"
var _spieler: Array[AudioStreamPlayer] = []
var _naechster := 0
var _cache := {}
var _schleifen := {}


func _ready() -> void:
	for i in 10:
		var s := AudioStreamPlayer.new()
		add_child(s)
		_spieler.append(s)


func spiele(ton: String, lautstaerke_db := 0.0, tonhoehe := 1.0) -> void:
	if not _cache.has(ton):
		_cache[ton] = load(ORDNER + ton + ".ogg")
	var s := _spieler[_naechster]
	_naechster = (_naechster + 1) % _spieler.size()
	s.stream = _cache[ton]
	s.volume_db = lautstaerke_db
	s.pitch_scale = tonhoehe
	s.play()


func dauerschleife(ton: String, lautstaerke_db := 0.0) -> void:
	if _schleifen.has(ton):
		_schleifen[ton].volume_db = lautstaerke_db
		return
	var s := AudioStreamPlayer.new()
	var strom: AudioStreamOggVorbis = load(ORDNER + ton + ".ogg")
	strom.loop = true
	s.stream = strom
	s.volume_db = lautstaerke_db
	add_child(s)
	s.play()
	_schleifen[ton] = s
