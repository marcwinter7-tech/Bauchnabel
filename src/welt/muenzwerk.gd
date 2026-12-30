class_name Muenzwerk
extends Node3D
## Was neben Trichter und Mühle dazukommt: der Prägestempel der Münzkanone samt Geldregen und die Uhrfeder des Schwungspeichers.
## Der Geldregen ist nur Bild und Klang, das Geld dafür steckt schon im Preis. Jeder Rechner macht ihn selbst.

const AM_TRICHTER := {"muenzkanone": Vector2(-2.9, 1.2), "schwungspeicher": Vector2(-2.6, -1.9)}
const AN_DER_MUEHLE := {"muenzkanone": Vector2(3.1, 1.9), "schwungspeicher": Vector2(3.4, -0.6)}
const DATEI := {"muenzkanone": "muenzpraege", "schwungspeicher": "federspeicher"}
const FOLGE_S := 1.6                  # so viel Pause darf zwischen zwei Treffern liegen
const REGEN_PAUSE_S := 14.0
const REGEN_S := 2.6
const MUENZEN := 110

class Stueck:
	var id := ""
	var bild: Node3D
	var spieler: AnimationPlayer
	var ort := Vector3.ZERO
	var sprung := Feder.new(150.0, 9.0)

var welt: Welt
var _stuecke: Array[Stueck] = []
var _folge := 0
var _seit := 99.0
var _pause := 0.0
var _regen := -1.0
var _regen_ort := Vector3.ZERO
var _quelle := 0.0
var _mm := MultiMesh.new()
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _alter := PackedFloat32Array()    # unter 0 = liegt nicht in der Luft
var _achse := PackedVector3Array()
var _naechste := 0
var _tick := 0.0
var _praegt := 0.0
var _los := 0.0                       # Zeiger drehen durch, solange > 0

func _ready() -> void:
	Spiel.gekauft.connect(func(id: String, _s: int) -> void:
		if DATEI.has(id):
			_aufstellen(true))
	Spiel.gutgeschrieben.connect(_treffer)
	Spiel.feder_los.connect(_feder_los)
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = Look.netz("muenze", "Muenze")
	_mm.instance_count = MUENZEN
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Look.stoff("Gold")
	mi.custom_aabb = AABB(Vector3(-60, -120, -60), Vector3(120, 160, 120))
	add_child(mi)
	_p.resize(MUENZEN)
	_v.resize(MUENZEN)
	_achse.resize(MUENZEN)
	_alter.resize(MUENZEN)
	_alter.fill(-1.0)
	_aufstellen(false)

func _aufstellen(neu: bool) -> void:
	for id: String in DATEI:
		if not Spiel.stand.stufen.has(id) or _stuecke.any(func(s: Stueck) -> bool: return s.id == id):
			continue
		var t := welt.schichtwelt.trichter.liste[0] if welt.schichtwelt and not welt.schichtwelt.trichter.liste.is_empty() else null
		if t:
			_neues(id, Vector2(t.x, t.z), AM_TRICHTER[id], neu)
		_neues(id, Vector2(welt.muehle.ruhe.x, welt.muehle.ruhe.z), AN_DER_MUEHLE[id], neu)

## Steht auf dem tiefsten Punkt seines Fußes und schaut zu dem, der am Trichter steht.
func _neues(id: String, mitte: Vector2, neben: Vector2, neu: bool) -> void:
	var p := mitte + neben
	if mitte.length() < Gelaende.WAND:
		p = p.limit_length(Gelaende.WAND - 2.4)
	var s := Stueck.new()
	s.id = id
	s.bild = Modelle.laden(DATEI[id])
	s.spieler = s.bild.find_child("AnimationPlayer", true, false)
	s.ort = Vector3(p.x, _fuss(p), p.y)
	s.bild.rotation.y = atan2(neben.x, neben.y)
	add_child(s.bild)
	if neu:
		s.sprung.x = Vector3.ONE * -0.95
	if id == "schwungspeicher":
		s.spieler.play("spannen")
		s.spieler.pause()
	_stuecke.append(s)

func _fuss(p: Vector2) -> float:
	var y := INF
	for k in 6:
		var q := p + Vector2.from_angle(k * TAU / 6.0) * 0.6
		y = minf(y, welt.gelaende.hoehe(q.x, q.y))
	return y

func _treffer(_betrag: float, menge: float, _schwung: float) -> void:
	if menge <= 0.0 or not Spiel.frei("muenzkanone"):
		return
	_folge = _folge + 1 if _seit < FOLGE_S else 1
	_seit = 0.0
	if _praegt <= 0.0:
		_praegt = 0.32
		for s in _stuecke:
			if s.id == "muenzkanone":
				s.spieler.stop()
				s.spieler.play("praegen")
	if _folge >= int(Fundgrube.zahlen(Spiel.bal)["geldregen"]["ab_treffern_in_folge"]) and _pause <= 0.0:
		_folge = 0
		regnen()

## Der nächste Trichter spuckt Münzen, sie prasseln ringsum herunter.
func regnen() -> void:
	_pause = REGEN_PAUSE_S
	_regen = 0.0
	_regen_ort = welt.fusselfeld.trichter[0]
	for t in welt.fusselfeld.trichter:
		if t.distance_to(welt.ich.ort) < _regen_ort.distance_to(welt.ich.ort):
			_regen_ort = t
	Klang.spiele("geldregen", _regen_ort)

func _feder_los(betrag: float) -> void:
	_los = 1.4
	welt.hinweis.emit("Rrrrring! Die Uhrfeder gibt %s frei." % Zahlen.geld(betrag))
	Klang.spiele_flach("uhrfeder_los")
	for s in _stuecke:
		if s.id == "schwungspeicher":
			s.spieler.play("loslassen")
			s.sprung.stoss(Vector3.ONE * 2.6)
			welt.effekte.zeigen("muenzen", s.ort + Vector3.UP * 1.2)
			welt.effekte.zeigen("funken", s.ort + Vector3.UP)

func _process(dt: float) -> void:
	_seit += dt
	_pause -= dt
	_praegt -= dt
	_los -= dt
	var voll := clampf(Spiel.stand.feder_zeit / float(Fundgrube.zahlen(Spiel.bal)["schwungspeicher"]["voll_s"]), 0.0, 1.0) if Spiel.stand.feder > 0.0 else 0.0
	_tick -= dt
	for s in _stuecke:
		var soll := _fuss(Vector2(s.ort.x, s.ort.z))
		s.ort.y = lerpf(s.ort.y, soll, 1.0 - exp(-dt * 3.0))
		s.bild.position = s.ort + Vector3.UP * welt.gelaende.versatz(s.ort.x, s.ort.z)
		var g := maxf(0.02, 1.0 + s.sprung.schritt(dt).x)
		s.bild.scale = Vector3(g, g, g)
		if s.id == "schwungspeicher" and _los <= 0.0:
			if s.spieler.assigned_animation != "spannen":
				s.spieler.play("spannen")
				s.spieler.pause()
			s.spieler.seek(voll * 0.999, true)
			if voll > 0.0 and _tick <= 0.0 and s.ort.distance_to(welt.ich.ort) < 14.0:
				_tick = lerpf(1.0, 0.18, voll) # tickt immer schneller
				Klang.spiele("feder_tickt", s.ort + Vector3.UP, 0.9 + 0.4 * voll, 0.5)
	_muenzen(dt)

func _muenzen(dt: float) -> void:
	if _regen >= 0.0:
		_regen += dt
		_quelle += dt * MUENZEN / REGEN_S
		while _quelle >= 1.0:
			_quelle -= 1.0
			_wirf()
		if _regen > REGEN_S:
			_regen = -1.0
	var n := 0
	for i in MUENZEN:
		if _alter[i] < 0.0:
			continue
		_alter[i] += dt
		if _alter[i] > 4.2:
			_alter[i] = -1.0
			continue
		var v := _v[i]
		v.y -= Fusselfeld.SCHWERKRAFT * dt
		var p := _p[i] + v * dt
		# Helme: Wer darunter steht, bekommt es ab
		var kopf := welt.ich.auge() + Vector3.UP * 0.35
		if v.y < 0.0 and p.distance_squared_to(kopf) < 0.2 and welt.ich.lokal:
			v = Vector3(p.x - kopf.x, 0, p.z - kopf.z).normalized() * 2.5 + Vector3.UP * 3.0
			welt.ich.wackeln(0.03)
		var h := welt.gelaende.hoehe(p.x, p.z) + 0.12
		if p.y < h:
			p.y = h
			if absf(v.y) > 2.0 and randf() < 0.12:
				Klang.spiele("muenze", p, randf_range(1.1, 1.5), 0.3)
			v = Vector3(v.x * 0.55, absf(v.y) * 0.38, v.z * 0.55)
		_v[i] = v
		_p[i] = p
		var b := Basis(_achse[i], _alter[i] * 9.0 * clampf(v.length() * 0.3, 0.0, 1.0) + i).scaled(Vector3.ONE * 1.5 * (1.0 - smoothstep(3.7, 4.2, _alter[i])))
		_mm.set_instance_transform(n, Transform3D(b, p + Vector3.UP * welt.gelaende.versatz(p.x, p.z)))
		n += 1
	_mm.visible_instance_count = n

func _wirf() -> void:
	var a := randf() * TAU
	var weit := randf_range(1.2, 5.2)
	_p[_naechste] = _regen_ort + Vector3(cos(a), 0, sin(a)) * 0.6
	_v[_naechste] = Vector3(cos(a) * weit, randf_range(8.5, 13.0), sin(a) * weit)
	_achse[_naechste] = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.3).normalized()
	_alter[_naechste] = 0.0
	_naechste = (_naechste + 1) % MUENZEN
