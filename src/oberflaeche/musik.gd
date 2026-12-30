class_name Musik
extends Node
## Zwei gleich lange Spuren laufen immer gleichzeitig: die ruhige trägt, die zweite kommt mit dem Mühlenschwung dazu.

const SPUREN := ["musik_ruhig", "musik_schwung"]

var _spieler: Array[AudioStreamPlayer] = []
var _soll := [0.0, 0.0]
var _ist := [0.0, 0.0]
var _platz := 1.0               # macht einem großen Moment Platz und kommt danach langsam wieder
var _platz_soll := 1.0
var _platz_uhr := 0.0

func _ready() -> void:
	for name: String in SPUREN:
		var p := AudioStreamPlayer.new()
		var pfad := "res://assets/klaenge/%s.ogg" % name
		if ResourceLoader.exists(pfad):
			var s := load(pfad) as AudioStreamOggVorbis
			s.loop = true
			p.stream = s
		p.bus = &"Musik"
		p.volume_db = -80.0
		add_child(p)
		_spieler.append(p)

## ruhig und schwung jeweils 0 bis 1. Wird jeden Frame gerufen, die Lautstärke gleitet von selbst.
func stimmung(ruhig: float, schwung: float) -> void:
	_soll = [ruhig, schwung]

## Drückt die Musik für ein paar Sekunden auf anteil (0 bis 1), damit ein besonderer Klang allein dasteht.
func leiser(anteil: float, sekunden: float) -> void:
	_platz_soll = minf(anteil, _platz_soll) if _platz_uhr > 0.0 else anteil
	_platz_uhr = maxf(_platz_uhr, sekunden)

## Wie viel von der Musik gerade übrig ist, 0 bis 1. Rockos Takt hört auch darauf.
func platz() -> float:
	return _platz

func _process(dt: float) -> void:
	if _soll[0] > 0.0 and not _spieler[0].playing and _spieler[0].stream:
		for p in _spieler: # immer zusammen starten, damit sie im Takt bleiben
			p.play()
	_platz_uhr -= dt
	_platz = move_toward(_platz, _platz_soll if _platz_uhr > 0.0 else 1.0, dt * (6.0 if _platz_uhr > 0.0 else 0.6))
	for k in 2:
		_ist[k] = move_toward(_ist[k], _soll[k], dt * (0.5 if _soll[k] > _ist[k] else 0.25))
		_spieler[k].volume_db = linear_to_db(maxf(0.0001, _ist[k] * _platz))
	if _soll[0] <= 0.0 and _ist[0] <= 0.0 and _spieler[0].playing:
		for p in _spieler:
			p.stop()
