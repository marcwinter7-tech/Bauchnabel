class_name Stoepsel
extends Node3D
## Das Ende des Schlammsees: ein roter Badewannenstöpsel mit Kugelkette. Drei Züge, PLOPP, Stille, Strudel, Rülpser.

const GRUND := -50.5
const KETTE := 14
const GLIED := 0.5
const NAH := 6.2
const STILLE_S := 1.0
const STRUDEL_S := 4.6
const RUFE := ["Hau …", "Ruck …", "HAU RUCK!"]

var welt: Welt
var see: Schlammsee
var arbeit := 0.0                     # fertige Züge, 0 bis 3
var _frei := false
var _zieher: Dictionary = {}          # Spieler -> Restzeit
var _ap: AnimationPlayer
var _modell: Node3D
var _glieder: Array[Node3D] = []
var _orte: Array[Vector3] = []
var _vorher: Array[Vector3] = []
var _los := -1.0                      # Sekunden seit dem Plopp
var _uhr := 0.0
var _licht := OmniLight3D.new()

func aufbauen(w: Welt, s: Schlammsee, gesichert: float) -> void:
	welt = w
	see = s
	arbeit = gesichert
	name = "Stoepsel"
	position = Vector3(0, GRUND, 0)
	_modell = Modelle.laden("stoepsel")
	add_child(_modell)
	_ap = _modell.find_child("AnimationPlayer", true, false)
	for k in KETTE:
		var g := Modelle.laden("kettenglied")
		g.top_level = true
		add_child(g)
		_glieder.append(g)
		var a := k * 0.35
		_orte.append(Vector3(0.7 + 0.32 * k, GRUND + 1.5 - 0.09 * k, sin(a) * 0.5))
	_vorher = _orte.duplicate()
	_licht.light_color = Color("ff6a50")
	_licht.omni_range = 9.0
	_licht.position.y = 3.0
	_licht.light_energy = 0.0
	add_child(_licht)

func offen() -> bool:
	return Spiel.ist_bereit() and _los < 0.0 and not Spiel.stand.unten_offen()

func griff() -> Vector3:
	return _orte[KETTE - 1]

func nah(ort: Vector3) -> bool:
	return offen() and Vector2(ort.x, ort.z).length() < NAH and absf(ort.y - GRUND) < 5.0

func aufforderung() -> String:
	if _zieher.is_empty():
		return "E halten: An der Kette ziehen"
	return "%s  %d %%" % [RUFE[mini(2, int(arbeit))], int(fmod(arbeit, 1.0) * 100.0)]

## Der Stöpsel ist raus und der See dreht sich.
func strudelt() -> bool:
	return _los >= STILLE_S

func zieht(wer: int) -> void:
	_zieher[wer] = 0.3

func _process(dt: float) -> void:
	_uhr += dt
	position.y = GRUND + welt.gelaende.versatz(0, 0) - welt.gelaende.luft
	if _los >= 0.0:
		_abfluss(dt)
		return
	if not _frei and Spiel.ist_bereit():
		_frei = true
		welt.hinweis.emit("Ganz unten steckt ein Stöpsel. Zieht an der Kette!")
		Klang.spiele_flach("bereit")
	_licht.light_energy = (1.8 + 0.9 * sin(_uhr * 4.0)) if offen() else 0.0
	for id: int in _zieher.keys():
		_zieher[id] -= dt
		if _zieher[id] <= 0.0 or not welt.spieler.has(id):
			_zieher.erase(id)
	var zug := not _zieher.is_empty() and offen()
	if zug:
		var vor := arbeit
		arbeit = minf(3.0, arbeit + dt / float(Schlamm.zahlen(Spiel.bal)["stoepsel"]["zug_s"]))
		if not _ap.is_playing():
			_ap.play("wackeln")
			_ap.seek(fmod(arbeit, 1.0) * 5.0)
		if int(vor * 2.0) != int(arbeit * 2.0) or vor == 0.0:
			Klang.spiele("stoepsel_ruck", position, 0.9 + 0.12 * arbeit)
		if int(vor) != int(arbeit) and arbeit < 3.0:
			welt.hinweis.emit(RUFE[int(arbeit)])
			welt.effekte.zeigen("schlammspritzer", Vector3(0, GRUND + 0.5, 0))
			see.anstossen(Vector3(1, 0, 0.4) * arbeit)
		welt.ich.wackeln(0.12 + 0.14 * arbeit)
		if arbeit >= 3.0 and Spiel.bin_gastgeber():
			welt.schichtwelt.stoepsel_los.rpc()
	else:
		if _ap.is_playing():
			_ap.pause()
		arbeit = maxf(floorf(arbeit + 0.0001), arbeit - dt * 0.25)
	_kette(dt)

## Kugelkette: Punkte mit festem Abstand, vorn am Stöpsel, hinten in der Hand oder am Boden.
func _kette(dt: float) -> void:
	var hand := Vector3.INF
	for id: int in _zieher:
		var s: Spieler = welt.spieler.get(id)
		if s:
			hand = s.auge() + s.blick() * 1.1 - Vector3.UP * 0.55
			break
	_orte[0] = Vector3(0, GRUND + 1.3, 0)
	for k in range(1, KETTE):
		var v := (_orte[k] - _vorher[k]) * 0.94
		_vorher[k] = _orte[k]
		_orte[k] += v + Vector3.DOWN * 12.0 * dt * dt
	for runde in 6:
		if hand != Vector3.INF:
			var weg := hand - _orte[0]
			_orte[KETTE - 1] = _orte[0] + weg.limit_length(GLIED * (KETTE - 1))
		for k in KETTE - 1:
			var d := _orte[k + 1] - _orte[k]
			var fehl := (d.length() - GLIED) / maxf(d.length(), 0.001)
			if k > 0:
				_orte[k] += d * fehl * 0.5
				_orte[k + 1] -= d * fehl * 0.5
			else:
				_orte[k + 1] -= d * fehl
		for k in range(1, KETTE):
			_orte[k].y = maxf(_orte[k].y, (GRUND + 1.25 if Vector2(_orte[k].x, _orte[k].z).length() < 2.0 else see.masse.grund(_orte[k].x, _orte[k].z)) + 0.2)
	var v2 := welt.gelaende.versatz(0, 0)
	for k in KETTE:
		_glieder[k].position = _orte[k] + Vector3.UP * v2
		var hin := (_orte[mini(k + 1, KETTE - 1)] - _orte[maxi(k - 1, 0)])
		if hin.length() > 0.01:
			var b := _glieder[k].basis.orthonormalized() # von der letzten Lage aus weiterdrehen, sonst schlägt ein hängendes Glied um
			_glieder[k].basis = Basis(Quaternion().slerp(Quaternion(b.y, hin.normalized()), 1.0 - exp(-dt * 16.0))) * b

func ziehen_fertig() -> void:
	if _los >= 0.0:
		return
	_los = 0.0
	_zieher.clear()
	Klang.alle_schleifen_aus()
	Klang.spiele_flach("stoepsel_plopp")
	_ap.stop()
	_ap.play("plopp")
	welt.ich.wackeln(1.6)
	welt.ich.kopfstoss(Vector3(0, 2.4, 1.5))
	for k in 3:
		welt.effekte.zeigen("schlammspritzer", Vector3(randf_range(-1, 1), GRUND + 0.6, randf_range(-1, 1)))

## Eine Sekunde ist es still. Dann dreht sich alles hinein.
func _abfluss(dt: float) -> void:
	var vorher := _los
	_los += dt
	for g in _glieder:
		g.position.y += dt * 9.0 * exp(-_los * 2.0)
		g.visible = _los < 0.7
		g.scale = Vector3.ONE * maxf(0.02, 1.0 - smoothstep(0.4, 0.7, _los))
	if _los < STILLE_S:
		return
	if vorher < STILLE_S:
		_modell.visible = false
		Klang.spiele_flach("strudel")
		see.ente.hinunter(Vector3(0, GRUND - 6.0, 0))
		welt.schichtwelt.decke.ausduennen(20.0)
		welt.schichtwelt.brocken.abstuerzen()
	var t := clampf((_los - STILLE_S) / STRUDEL_S, 0.0, 1.0)
	see.strudel = smoothstep(0.0, 0.35, t)
	see.abfluss = 5.0 * t * t
	welt.ich.wackeln(0.25 + 0.6 * t)
	var ich := welt.ich
	if ich.im_nabel() and ich.ort.y < Gelaende.LIPPE:
		ich.gebunden = true
		var p := Vector2(ich.ort.x, ich.ort.z)
		var r := p.length() * exp(-dt * (0.25 + 1.6 * t))
		p = p.rotated(dt * (0.4 + 3.6 * t)).normalized() * maxf(r, 0.4)
		ich.gier -= dt * (0.4 + 2.6 * t)
		ich.ort = Vector3(p.x, lerpf(ich.ort.y, GRUND + 0.8 * (1.0 - t) + r * 0.25 - 2.0 * t, 1.0 - exp(-dt * 2.0)), p.y)
	if vorher < STILLE_S + STRUDEL_S and _los >= STILLE_S + STRUDEL_S:
		Klang.spiele_flach("abfluss_ruelps")
		ich.gebunden = false
		if Spiel.bin_gastgeber():
			welt.durchbruch()
