class_name Riesenblase
extends Node3D
## Das Ende der Kaugummihöhle: In der Mitte reißt der Boden auf, darunter eine letzte rosa Haut mit Ventil.
## Zusammen pusten, bis die Blase alle bis unter das Abflussloch hebt. Dann: PATSCH.

const GRUND := -69.7
const RADIUS := Vector2(3.4, 12.2)    # am Anfang und am Ende
const HOCH := Vector2(0.35, 11.2)
const NAH := 3.6
const ZITTERN_S := 2.6
const STILLE_S := 1.0
const TIEFER := -73.8                 # hier glitzert die Fundgrube
const LOCH := 9.5

var welt: Welt
var stand := 0.0                      # 0 bis 1, so weit aufgepustet
var von_selbst := false
var _offen := false
var _zieher: Dictionary = {}          # Spieler -> Restzeit
var _zitter := -1.0
var _platz := -1.0
var _haut := MeshInstance3D.new()
var _ventil: Node3D
var _pumpe: Node3D
var _ventil_ap: AnimationPlayer
var _pumpe_ap: AnimationPlayer
var _hub_uhr := 0.0
var _abgleich := 0.0
var _uhr := 0.0
var _gold: MeshInstance3D
var _gezeigt := 0.0

func aufbauen(w: Welt, gesichert: float) -> void:
	welt = w
	stand = gesichert
	_gezeigt = gesichert
	name = "Riesenblase"
	var k := SphereMesh.new()
	k.radius = 1.0
	k.height = 2.0
	k.radial_segments = 96
	k.rings = 48
	_haut.mesh = k
	_haut.material_override = Look.material("kaugummi_blase")
	_haut.visible = false
	add_child(_haut)
	_ventil = Modelle.laden("ventil")
	_ventil_ap = _ventil.find_child("AnimationPlayer", true, false)
	_pumpe = Modelle.laden("handpumpe")
	_pumpe_ap = _pumpe.find_child("AnimationPlayer", true, false)
	for n: Node3D in [_ventil, _pumpe]:
		n.visible = false
		add_child(n)
	_pumpe.rotation.y = 0.6

func offen() -> bool:
	return Spiel.ist_bereit() and _zitter < 0.0 and _platz < 0.0 and not Spiel.stand.unten_offen()

func _mass() -> Vector2: # Radius und Höhe
	var e := pow(_gezeigt, 0.8)
	return Vector2(lerpf(RADIUS.x, RADIUS.y, e), lerpf(HOCH.x, HOCH.y, e))

func da() -> bool:
	return _offen and _platz < 0.0

## Die Kuppel, auf der alle stehen.
func standhoehe(x: float, z: float, h: float) -> float:
	if not da():
		return h
	var m := _mass()
	var q := (x * x + z * z) / (m.x * m.x)
	return h if q >= 1.0 else maxf(h, GRUND + m.y * sqrt(1.0 - q))

func gipfel() -> Vector3:
	return Vector3(0, GRUND + _mass().y, 0)

func nah(ort: Vector3) -> bool:
	return offen() and Vector2(ort.x, ort.z).length() < NAH and absf(ort.y - gipfel().y) < 3.0

func aufforderung() -> String:
	if _zieher.is_empty():
		return "E halten: Aufpusten"
	return "%s  %d %%" % [["Pfff …", "Pffffff …", "PFFFFFFF …"][mini(2, int(stand * 3.0))], int(stand * 100.0)]

func pustet(wer: int) -> void:
	_zieher[wer] = 0.3

func stand_setzen(s: float) -> void:
	stand = maxf(stand, s)

func _process(dt: float) -> void:
	_uhr += dt
	if _platz >= 0.0:
		_geplatzt(dt)
		return
	if not _offen:
		if Spiel.ist_bereit():
			_aufreissen()
		return
	position.y = welt.gelaende.versatz(0, 0) - welt.gelaende.luft
	for id: int in _zieher.keys():
		_zieher[id] -= dt
		if _zieher[id] <= 0.0 or not welt.spieler.has(id):
			_zieher.erase(id)
	var z: Dictionary = Kaugummi.zahlen(Spiel.bal)["riesenblase"]
	var pumpt := (not _zieher.is_empty() or von_selbst) and _zitter < 0.0
	if pumpt:
		stand = minf(1.0, stand + dt / (float(z["pumpen_s"]) if not von_selbst else 4.0))
		_hub_uhr -= dt
		if _hub_uhr <= 0.0:
			_hub_uhr = float(z["pumpen_s"]) / float(z["handpumpe_huebe"])
			_pumpe_ap.stop()
			_pumpe_ap.play("hub", -1, 0.7 / _hub_uhr * 1.3)
			_ventil_ap.play("pusten")
			Klang.spiele("blase_hub", gipfel(), (0.8 + 0.7 * stand) * (1.0 + 0.12 * (_zieher.size() - 1)))
			welt.ich.wackeln(0.1 + 0.15 * stand)
	Klang.schleife("blase_waechst", 0.9 if pumpt else 0.0, 0.7 + 0.9 * stand)
	_gezeigt = lerpf(_gezeigt, stand, 1.0 - exp(-dt * 5.0))
	if Spiel.bin_gastgeber():
		_abgleich -= dt
		if _abgleich <= 0.0 and Netz.verbunden:
			_abgleich = 1.0
			welt.schichtwelt.blase_stand.rpc(stand)
		if stand >= 1.0 and _zitter < 0.0:
			welt.schichtwelt.blase_zittert.rpc()
	if _zitter >= 0.0:
		_zitter += dt
		if _zitter >= ZITTERN_S:
			_patsch()
			return
	_zeigen()
	_platz_machen()

## In der Mitte reißt der Boden auf. Was dort lag, kullert zur Seite.
func _aufreissen() -> void:
	_offen = true
	welt.hinweis.emit("Der Boden reißt auf! Darunter spannt sich eine letzte Haut. Pustet sie auf!")
	Klang.spiele_flach("bereit")
	Klang.spiele("faden_reisst", Vector3(0, GRUND, 0), 0.6)
	welt.ich.wackeln(0.8)
	var sw := welt.schichtwelt
	sw.decke.ausduennen(RADIUS.x + 0.6)
	sw.masse.mulde(RADIUS.x + 1.4, 0.0)
	welt.fusselfeld.hinaustreiben(RADIUS.x, 6.0)
	for n: Node3D in [_haut, _ventil, _pumpe]:
		n.visible = true
	_ventil_ap.play("ruhe")

func _zeigen() -> void:
	var m := _mass()
	var beben := clampf(_zitter / ZITTERN_S, 0.0, 1.0) if _zitter >= 0.0 else 0.0
	var pumps := 0.02 * sin(_uhr * 6.0) * (1.0 if not _zieher.is_empty() else 0.2) + 0.012 * sin(_uhr * 61.0) * beben
	_haut.position.y = GRUND
	_haut.scale = Vector3(m.x * (1.0 - pumps * 0.4), m.y * (1.0 + pumps), m.x * (1.0 - pumps * 0.4))
	Look.blase_stellen(clampf(_gezeigt * 1.05, 0.0, 1.0), beben)
	_ventil.position = gipfel() + Vector3(0, m.y * pumps - 0.05, 0)
	_pumpe.position = Vector3(1.7, 0, 0.9)
	_pumpe.position.y = standhoehe(1.7, 0.9, -99.0) + m.y * pumps

## Was der Blase im Weg hängt, reißt und bleibt an ihr kleben.
func _platz_machen() -> void:
	var kl := welt.schichtwelt.brocken as Klumpen
	if kl == null: # gerade durchgebrochen, die Schicht räumt sich ab
		return
	var m := _mass()
	for k in kl.liste.size():
		var b := kl.liste[k]
		if b.rest <= 0.0:
			continue
		var r := Vector2(b.x, b.z).length()
		var g := kl.groesse(b)
		if pow(maxf(0.0, r - g * 0.6) / m.x, 2.0) + pow(maxf(0.0, b.y - g * 0.6 - GRUND) / m.y, 2.0) < 1.0:
			b.rest = 0.0
			b.frei = false
			b.bild.visible = false
			kl.faeden.klumpen_weg(k)
			welt.effekte.zeigen("kaugummi", kl.ort(k))
			Klang.spiele("faden_reisst", kl.ort(k), randf_range(0.8, 1.3), 0.6)

func zittern() -> void:
	if _zitter >= 0.0:
		return
	_zitter = 0.0
	_zieher.clear()
	Klang.schleife("blase_waechst", 0.0)
	Klang.spiele_flach("blase_zittert")
	welt.hinweis.emit("Nnnnnnnn …")

func _patsch() -> void:
	_platz = 0.0
	Klang.alle_schleifen_aus()
	Klang.spiele_flach("riesenblase_platzt")
	for n: Node3D in [_haut, _ventil, _pumpe]:
		n.visible = false
	welt.geplatzt.emit()
	welt.ich.wackeln(1.6)
	for k in 6:
		var a := k * TAU / 6.0
		welt.effekte.zeigen("kaugummi", Vector3(sin(a) * 5.0, GRUND + 8.0, cos(a) * 5.0))
	var sw := welt.schichtwelt
	sw.brocken.abstuerzen()
	sw.decke.ausduennen(LOCH + 1.0)
	sw.masse.mulde(LOCH, TIEFER)
	_gold_zeigen()

## Unter der Haut glitzert schon die Fundgrube.
func _gold_zeigen() -> void:
	_gold = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * (LOCH * 2.0 + 3.0)
	p.subdivide_width = 40
	p.subdivide_depth = 40
	_gold.mesh = p
	_gold.material_override = Look.stoff("Gold")
	_gold.position.y = TIEFER + 0.12
	add_child(_gold)
	var l := OmniLight3D.new()
	l.light_color = Color("ffc860")
	l.light_energy = 5.0
	l.omni_range = 16.0
	l.position.y = TIEFER + 4.0
	add_child(l)

func _geplatzt(dt: float) -> void:
	var vorher := _platz
	_platz += dt
	if vorher < STILLE_S and _platz >= STILLE_S and Spiel.bin_gastgeber():
		welt.durchbruch()
