class_name Abschiedstour
extends AudioStreamPlayer3D
## Abschiedstour (Nieserknopf nach Rockos Finale): Rockos Milben ziehen mit um, samt Instrumenten. Wo sie arbeiten, läuft Musik.
## Die Mehrleistung steht in balancing.json, hier klingt es nur.

const STUECK := "musik_16_band"
const HOERT_M := 26.0
const ALLE_S := 0.5                   # so oft wird nachgesehen, wo gearbeitet wird

var welt: Welt
var _uhr := 0.0
var _laut := 0.0
var _ziel := Vector3.ZERO
var _da := false

func _ready() -> void:
	name = "Abschiedstour"
	bus = &"Musik"
	unit_size = 5.0
	max_distance = HOERT_M
	volume_db = -80.0

func _process(dt: float) -> void:
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = ALLE_S
		_da = Spiel.frei("abschiedstour") and not Riese.bei_rocko() and not welt.finale.laeuft() and _suchen()
	_laut = move_toward(_laut, 1.0 if _da else 0.0, dt * 0.7)
	if _laut <= 0.0:
		if playing:
			stop()
		return
	if stream == null:
		var s := load("res://assets/klaenge/%s.ogg" % STUECK) as AudioStreamOggVorbis
		s.loop = true
		stream = s
	if not playing:
		global_position = _ziel
		play()
	volume_db = linear_to_db(_laut * 0.55)
	global_position = global_position.lerp(_ziel, 1.0 - exp(-1.5 * dt))

## Die Mitte der Milben, die in Hörweite gerade arbeiten
func _suchen() -> bool:
	var summe := Vector3.ZERO
	var n := 0
	for m in welt.volk.liste:
		if m.tat == Milbenvolk.T.ARBEITET and m.ort.distance_squared_to(welt.ich.ort) < HOERT_M * HOERT_M:
			summe += m.ort
			n += 1
	if n > 0:
		_ziel = summe / n
	return n > 0
