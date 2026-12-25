extends Node
## Spricht Ansagen, Woerter und Laute nacheinander. Aufruf: await Sprecher.sage(["p_frage", "laut_m"])
## Zahlen in der Liste sind Pausen in Sekunden. Eine neue Ansage unterbricht die alte;
## die alte liefert dann false zurueck.
## Eigene Aufnahmen: Liegt user://laute/laut_m.wav (oder .ogg) vor, wird sie statt der Drachenstimme gespielt,
## ausser auf der Aufnahmeseite ist „Drache“ gewaehlt (Stand.daten.stimme).

signal faengt_an(teil: String)

const ORDNER := "res://toene/sprache/"
var _spieler: AudioStreamPlayer
var _nr := 0
var _bus := 0


func _ready() -> void:
	_bus = AudioServer.bus_count
	AudioServer.add_bus(_bus)
	AudioServer.set_bus_name(_bus, "Stimme")
	_spieler = AudioStreamPlayer.new()
	_spieler.bus = "Stimme"
	add_child(_spieler)


func sage(teile: Array) -> bool:
	_nr += 1
	var nr := _nr
	_spieler.stop()
	for t in teile:
		if t is String:
			var strom := _laden(t)
			if strom == null:
				push_warning("Ton fehlt: " + t)
				continue
			_spieler.stream = strom
			_spieler.play()
			faengt_an.emit(t)
			# nicht auf "finished" warten: das kaeme bei einer Unterbrechung nie
			var ende := Time.get_ticks_msec() + 200 + int(strom.get_length() * 1000.0)
			while nr == _nr and _spieler.playing and Time.get_ticks_msec() < ende + 4000:
				await get_tree().process_frame
		else:
			await get_tree().create_timer(float(t)).timeout
		if nr != _nr:
			return false
	return true


func still() -> void:
	_nr += 1
	_spieler.stop()


func spricht() -> bool:
	return _spieler.playing


## Mundoeffnung 0..1 aus der gerade hoerbaren Lautstaerke.
func mund() -> float:
	if not _spieler.playing:
		return 0.0
	return smoothstep(-34.0, -14.0, AudioServer.get_bus_peak_volume_left_db(_bus, 0))


func _laden(teil: String) -> AudioStream:
	for endung in ["wav", "ogg"] if Stand.eigene_laute() else []:
		var eigen := "user://laute/%s.%s" % [teil, endung]
		if FileAccess.file_exists(eigen):
			return AudioStreamWAV.load_from_file(eigen) if endung == "wav" else AudioStreamOggVorbis.load_from_file(eigen)
	var datei := ORDNER + teil + ".ogg"
	return load(datei) if ResourceLoader.exists(datei) else null
