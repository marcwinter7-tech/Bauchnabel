class_name Rotzrakete
extends Node3D
## Das klebrige Seil vom Großen Nieser: Q halten spannt es zum Zielpunkt, Loslassen schießt einen dorthin.

const WEITE := 48.0
const MINDESTENS := 7.0
const SPANN_S := 0.7
const PAUSE_S := 0.9
const KLEBT_S := 0.16                  # so lange fliegt das Seil bis zum Ziel

var welt: Welt
var _uhr := -1.0                       # läuft, solange gespannt wird
var _pause := 0.0
var _anker := Vector3.ZERO             # Ruhehöhe
var _seile: Dictionary = {}            # Spieler -> [MeshInstance3D, Anker, Uhr, Zustand 0 gespannt, 1 schnellt zurück]
var _klecks: Dictionary = {}

func _ready() -> void:
	name = "Rotzrakete"

func spannt() -> bool:
	return _uhr >= 0.0

func spannung() -> float:
	return clampf(_uhr / SPANN_S, 0.0, 1.0)

func _process(dt: float) -> void:
	_pause = maxf(0.0, _pause - dt)
	var ich := welt.ich
	var st := ich.steuerung
	if Spiel.frei("rotzrakete"):
		if not spannt() and st.seil and _pause <= 0.0 and not ich.gebunden and not welt.anfall.laeuft:
			_anker = _zielpunkt()
			if _anker == Vector3.INF:
				_pause = 0.4
				welt.hinweis.emit("Dort hält das Seil nicht. Etwas weiter weg zielen.")
				Klang.spiele_flach("ui_nein")
			else:
				_uhr = 0.0
				Klang.spiele_flach("rakete_spannt")
				_seil_melden.rpc(_anker, true)
		elif spannt():
			var vorher := _uhr
			_uhr += dt
			if vorher < KLEBT_S and _uhr >= KLEBT_S:
				Klang.spiele("rakete_klebt", _anker)
				welt.effekte.zeigen("staub", _anker)
			# man wird ein Stück zurückgezogen, je mehr Spannung
			ich.tempo.x *= 0.8
			ich.tempo.z *= 0.8
			ich.wackeln(0.12 + 0.25 * spannung())
			if ich.gebunden or welt.anfall.laeuft:
				_loesen()
			elif not st.seil:
				_schuss()
	_seile_zeichnen(dt)

## Wo der Blick auf Haut, Fusseln oder Fels trifft. INF = nichts in Reichweite.
func _zielpunkt() -> Vector3:
	var s := welt.ich
	var p := s.auge()
	var b := s.blick()
	for k in int(WEITE / 0.5):
		p += b * 0.5
		if p.y <= welt.standhoehe(p.x, p.z) + 0.1:
			break
	# In den Himmel gezielt: das Seil fällt in Blickrichtung herunter
	if p.y > welt.standhoehe(p.x, p.z) + 0.6:
		var flach := Vector3(b.x, 0, b.z)
		if flach.length() < 0.05:
			return Vector3.INF
		p = s.ort + flach.normalized() * WEITE * 0.75
	p = welt.gelaende.begrenzen(p, 1.2)
	p = welt.hindernisse_weg(p, 0.9)
	p.y = welt.standhoehe(p.x, p.z)
	return p if p.distance_to(s.ort) >= MINDESTENS else Vector3.INF

func _schuss() -> void:
	var s := welt.ich
	var k := clampf(_uhr / SPANN_S, 0.35, 1.0)
	var weg := (_anker - s.ort) * Vector3(1, 0, 1)
	var hoehe := _anker.y - s.ort.y
	weg *= k                            # halb gespannt fliegt man nur halb so weit
	hoehe *= k
	var t := clampf(0.55 + weg.length() * 0.030 + maxf(0.0, hoehe) * 0.028, 0.7, 2.6)
	s.am_boden = false
	s.schleudern(weg / t + Vector3.UP * (Spieler.FALL * t * 0.5 + hoehe / t))
	s.kopfstoss(Vector3(0, -2.6, 0))
	s.ansicht.rueckstoss(Vector3(0, -0.6, 1.6), Vector3(1.2, 0, 0))
	s.wackeln(0.8)
	Klang.spiele_flach("rakete_flitscht")
	welt.effekte.zeigen("staub", s.ort)
	_loesen()

func _loesen() -> void:
	_uhr = -1.0
	_pause = PAUSE_S
	_seil_melden.rpc(_anker, false)

@rpc("any_peer", "call_local", "reliable")
func _seil_melden(anker: Vector3, an: bool) -> void:
	var wer := welt._absender()
	if an:
		if not _seile.has(wer):
			var m := MeshInstance3D.new()
			m.material_override = Look.stoff("Hatschi")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			var kl := MeshInstance3D.new()
			var ku := SphereMesh.new()
			ku.radius = 0.42; ku.height = 0.42; ku.radial_segments = 20; ku.rings = 10
			kl.mesh = ku
			kl.material_override = m.material_override
			m.add_child(kl)
			_seile[wer] = [m, anker, 0.0, 0]
			_klecks[wer] = kl
		_seile[wer][1] = anker
		_seile[wer][2] = 0.0
		_seile[wer][3] = 0
	elif _seile.has(wer):
		_seile[wer][2] = 0.0
		_seile[wer][3] = 1

func _seile_zeichnen(dt: float) -> void:
	for wer: int in _seile:
		var s: Array = _seile[wer]
		var m: MeshInstance3D = s[0]
		s[2] += dt
		var sp: Spieler = welt.spieler.get(wer)
		m.visible = sp != null and (s[3] == 0 or s[2] < 0.3)
		if not m.visible:
			continue
		var g := welt.gelaende
		var hier: Vector3
		if sp.lokal:
			hier = sp.kamera.global_position - sp.kamera.global_basis.z * 0.55 - sp.kamera.global_basis.x * 0.5 - sp.kamera.global_basis.y * 0.62
		else:
			hier = sp.auge() - Vector3.UP * 0.6 + Vector3.UP * g.versatz(sp.ort.x, sp.ort.z)
		var dort: Vector3 = s[1] + Vector3.UP * (g.versatz(s[1].x, s[1].z) + 0.12)
		var t := clampf(s[2] / KLEBT_S, 0.0, 1.0) if s[3] == 0 else 1.0 - clampf(s[2] / 0.3, 0.0, 1.0)
		var spitze := hier.lerp(dort, t)
		var straff := clampf(s[2] / SPANN_S, 0.0, 1.0) if s[3] == 0 else 0.0
		var lang := hier.distance_to(spitze)
		var p := PackedVector3Array()
		for i in 15:
			var u := i / 14.0
			var q := hier.lerp(spitze, u)
			q.y -= sin(u * PI) * lang * 0.10 * (1.0 - straff)
			q += Vector3(sin(s[2] * 34.0 + u * 9.0), cos(s[2] * 29.0 + u * 7.0), 0) * 0.05 * straff * sin(u * PI)
			p.append(q)
		if lang > 0.3:
			m.mesh = Knoten.schlauch(p, lerpf(0.13, 0.055, straff), 14)
		var kl: MeshInstance3D = _klecks[wer]
		kl.global_position = spitze
		kl.visible = t > 0.6
		kl.scale = Vector3(1.0, 0.55, 1.0) * (1.0 + 0.12 * sin(s[2] * 20.0) * exp(-s[2] * 5.0))
