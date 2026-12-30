class_name Abrissbirne
extends Node3D
## Greifstrahl: Der Magnet hält ein Riesending am unsichtbaren Seil. Es schwingt der Blickrichtung hinterher und kracht
## in die Haufen. Jeder Treffer gibt ab, was sich in den letzten 2,5 s an Arbeit angestaut hat.
## Das Pendel rechnet jeder für sich, die anderen sehen nur, wo es ist.

const DINGE := ["schluessel", "medaille", "wuerfel", "anker", "zinnsoldat"]
const GROSS := 2.5
const RADIUS := 1.1
const SEIL_M := 4.6
const SCHWUNG_S := 0.95               # im Stand holt es von selbst in diesem Takt aus
const MIN_TEMPO := 4.0                # langsamer angestupst zählt nicht

class Ding:
	var bild: Node3D
	var art := ""
	var ort := Vector3.ZERO
	var soll := Vector3.ZERO
	var tempo := Vector3.ZERO
	var dreh := Vector3.ZERO
	var uhr := 0.0                    # seit der letzten Meldung

var welt: Welt
var _dinge: Dictionary = {}           # Spieler -> Ding
var _arbeit := 0.0
var _uhr := 0.0
var _pause := 0.0
var _abgleich := 0.0
var _naechstes := 0
var _haelt := false

## Vom eigenen Magneten, jedes Bild. ziel = Haufen im Blick oder -1
func schwingen(dt: float, an: bool, ziel: int, kraft: float) -> void:
	var s := welt.ich
	if not an:
		if _haelt:
			_haelt = false
			_los.rpc()
		return
	var d: Ding = _dinge.get(s.id)
	if not _haelt or d == null:
		_haelt = true
		_arbeit = 0.0
		_uhr = 0.0
		_naechstes = (_naechstes + 1) % DINGE.size()
		var o := s.ort + s.blick() * Vector3(3.5, 0, 3.5)
		_greift.rpc(_naechstes, Vector3(o.x, welt.gelaende.hoehe(o.x, o.z) + 0.6, o.z))
		return
	d.uhr = 0.0
	_uhr += dt
	_pause -= dt
	_arbeit = minf(_arbeit + kraft * dt, kraft * float(Fundgrube.zahlen(Spiel.bal)["greifstrahl"]["arbeit_speicher_s"]))
	# Wohin es will: ans Seilende in Blickrichtung. Ohne Mausschwung holt es von selbst aus und schlägt zu
	var weit := SEIL_M
	if ziel >= 0:
		var h := welt.schichtwelt.brocken.ort(ziel)
		weit = clampf(s.auge().distance_to(h), 3.0, float(Fundgrube.zahlen(Spiel.bal)["greifstrahl"]["reichweite_m"]))
	var takt := fposmod(_uhr / SCHWUNG_S, 1.0)
	var vor := sin((takt - 0.55) / 0.45 * PI * 0.5) if takt > 0.55 else 0.0
	var quer := Vector3(cos(s.gier), 0, -sin(s.gier)) * (1.0 if int(_uhr / SCHWUNG_S) % 2 == 0 else -1.0)
	var wunsch := s.auge() + s.blick() * (weit * lerpf(0.5, 1.12, vor)) + (quer * 2.2 + Vector3.UP * 1.2) * (1.0 - vor)
	d.tempo += ((wunsch - d.ort) * 95.0 - d.tempo * 11.0) * dt
	d.tempo = d.tempo.limit_length(30.0)
	d.ort += d.tempo * dt
	var boden := welt.gelaende.hoehe(d.ort.x, d.ort.z) + RADIUS * 0.7
	if d.ort.y < boden:
		d.ort.y = boden
		if d.tempo.y < -5.0:
			welt.effekte.zeigen("muenzen", d.ort)
		d.tempo.y = absf(d.tempo.y) * 0.3
	_treffer(d)
	s.wackeln(0.03)
	_abgleich -= dt
	if Netz.verbunden and _abgleich <= 0.0:
		_abgleich = 0.08
		_lage.rpc(d.ort)

func _treffer(d: Ding) -> void:
	if _pause > 0.0 or d.tempo.length() < MIN_TEMPO:
		return
	var br := welt.schichtwelt.brocken
	for k in br.liste.size():
		if not br.liste[k].frei:
			continue
		var weg := d.ort - br.ort(k)
		if weg.length() > br.groesse(br.liste[k]) * 0.85 + RADIUS or weg.dot(d.tempo) > 0.0:
			continue
		var n := weg.normalized()
		d.tempo = d.tempo.bounce(n) * 0.55 + Vector3.UP * 3.0
		_pause = 0.3
		welt.schichtwelt.arbeit_melden(k, _arbeit, _arbeit / 0.4)
		_kracht.rpc(d.ort - n * RADIUS, clampf(_arbeit / 1.0, 0.4, 1.0))
		_arbeit = 0.0
		welt.ich.wackeln(0.5)
		welt.ich.ansicht.rueckstoss(Vector3(0, 0.3, 1.6), Vector3(0.7, 0, 0))
		return

@rpc("any_peer", "call_local", "unreliable")
func _kracht(o: Vector3, wucht: float) -> void:
	if o.is_finite():
		Klang.spiele("hammer_schlag", o, 0.6, clampf(wucht, 0.0, 1.0))
		Klang.spiele("muenzlawine_klein", o, 0.85)
		welt.effekte.zeigen("funken", o)
		welt.effekte.zeigen("muenzen", o)
		welt.fusselfeld.stossen(o, 3.0, Vector3.UP * 9.0)

@rpc("any_peer", "call_local", "reliable")
func _greift(art: int, o: Vector3) -> void:
	if not o.is_finite():
		return
	var wer := welt._absender()
	_weg(wer)
	var d := Ding.new()
	d.art = DINGE[posmod(art, DINGE.size())]
	d.bild = Fundstuecke.modell(d.art)
	d.bild.scale = Vector3.ONE * GROSS
	d.ort = o
	d.soll = o
	add_child(d.bild)
	_dinge[wer] = d
	Klang.spiele("schwarm_wurf", o, 0.7)
	welt.effekte.zeigen("staub", o)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _lage(o: Vector3) -> void:
	var d: Ding = _dinge.get(welt._absender())
	if d and o.is_finite():
		d.soll = o
		d.uhr = 0.0

@rpc("any_peer", "call_local", "reliable")
func _los() -> void:
	var wer := welt._absender()
	if _dinge.has(wer):
		var d: Ding = _dinge[wer]
		welt.effekte.zeigen("staub", d.ort)
		Klang.spiele("muenzlawine_klein", d.ort, 0.8, 0.7)
	_weg(wer)

func _weg(wer: int) -> void:
	if _dinge.has(wer):
		(_dinge[wer].bild as Node3D).queue_free()
		_dinge.erase(wer)

func _process(dt: float) -> void:
	for wer: int in _dinge.keys():
		var d: Ding = _dinge[wer]
		d.uhr += dt
		if not welt.spieler.has(wer) or d.uhr > 3.0:
			_weg(wer)
			continue
		if wer != welt.ich.id:
			var alt := d.ort
			d.ort = d.ort.lerp(d.soll, 1.0 - exp(-dt * 14.0))
			d.tempo = (d.ort - alt) / maxf(dt, 0.001)
		var achse := d.tempo.cross(Vector3.UP)
		if achse.length() > 0.2:
			d.bild.rotate(achse.normalized(), -d.tempo.length() * dt * 0.25)
		d.bild.position = d.ort + Vector3.UP * welt.gelaende.versatz(d.ort.x, d.ort.z)
