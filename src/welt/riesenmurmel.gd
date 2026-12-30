class_name Riesenmurmel
extends Node3D
## Das Ende der Fundgrube: 7 m Glas müssen in den Messingring in der Mitte. Schieben (dagegenlaufen oder E), alle zusammen
## sind schneller. Sie pflügt eine Furche, schaukelt an zwei Münzkämmen zurück und rastet dann ein: Klick, klick, klick.
## Eine Sekunde Stille, dann geht der Boden auf wie ein Tresor.

const GRUND := -84.0
const RADIUS := 3.5
const SITZT := 1.42                   # Höhe der Kugelmitte über dem Boden, wenn sie im Ring liegt (Loch mit Radius 3,2)
const KAEMME := [9.2, 5.0]            # Abstand zur Mitte, dort liegt ein Kamm quer
const KAMM_BREIT := 1.7
const KAMM_HOCH := 0.8
const KLICKS := [1.0, 1.9, 2.7]
const STILLE := 4.1                   # Sekunden nach dem Einrasten: ganz still, die Stadt erscheint
const AUF := 5.4
const TIEFER := -97.0
const MUENZEN := 420

var welt: Welt
var weg := 13.0                       # Abstand der Kugel von der Mitte
var tempo := 0.0                      # Meter je Sekunde zur Mitte hin
var richtung := Vector2.RIGHT         # von der Mitte zum Startplatz
var von_selbst := false
var _start := 13.0
var _da := false
var _schieber: Dictionary = {}        # Spieler -> Restzeit
var _ende := -1.0                     # Sekunden seit dem Einrasten
var _kugel: Node3D
var _boden: Node3D
var _boden_ap: AnimationPlayer
var _hoch := RADIUS
var _abgleich := 0.0
var _gepfluegt := 99.0
var _schaukelt := false
var _regen: MultiMesh
var _tropfen: Array = []              # je Münze [Ort, Tempo, Achse, Winkel]
var _licht: OmniLight3D

func aufbauen(w: Welt, gesichert: float) -> void:
	welt = w
	name = "Riesenmurmel"
	_start = float(Fundgrube.zahlen(Spiel.bal)["murmel"]["weg_m"])
	weg = gesichert if gesichert > 0.0 else _start
	_kugel = Modelle.laden("riesenmurmel")
	_boden = Modelle.laden("muenzboden")
	_boden_ap = _boden.find_child("AnimationPlayer", true, false)
	_boden.position.y = GRUND
	_boden_zeigen(true)
	for n: Node3D in [_kugel, _boden]:
		n.visible = false
		add_child(n)

func _boden_zeigen(heil: bool) -> void:
	for n: MeshInstance3D in _boden.find_children("*", "MeshInstance3D", true, false):
		n.visible = (n.name == "Heil") == heil

func offen() -> bool:
	return _da and _ende < 0.0 and Spiel.ist_bereit()

func mitte() -> Vector3:
	return Vector3(richtung.x * weg, GRUND + _hoch, richtung.y * weg)

## Steigt es hier an (1) oder ab (-1), wenn man sie zur Mitte rollt?
static func steigung(s: float) -> float:
	for c: float in KAEMME:
		var u: float = (s - c) / KAMM_BREIT
		if absf(u) < 1.0:
			return sin(PI * u)
	return 0.0

static func kamm(s: float) -> float:
	for c: float in KAEMME:
		var u: float = (s - c) / KAMM_BREIT
		if absf(u) < 1.0:
			return KAMM_HOCH * 0.5 * (1.0 + cos(PI * u))
	return 0.0

## Ein Schritt der Kugel. kraft = 1 für einen Schieber, mehr für mehrere. Liefert [Abstand, Tempo].
static func rollen(s: float, v: float, kraft: float, start: float, zeit_s: float, dt: float) -> Array:
	var k := steigung(s)
	var ziel := -0.55 * k
	if kraft > 0.0:
		ziel = kraft * start / zeit_s * 1.05 * (1.0 - 0.5 * k)
	if s < 1.6: # der Ring zieht sie hinein
		ziel = maxf(ziel, 1.1)
	v = lerpf(v, ziel, 1.0 - exp(-dt * 1.1))
	s -= v * dt
	if s > start:
		return [start, 0.0]
	return [maxf(0.0, s), v]

## Steht jemand richtig zum Schieben? Also auf der Außenseite und nah genug.
func nah(ort: Vector3) -> bool:
	if not offen():
		return false
	var d := Vector2(ort.x, ort.z) - richtung * weg
	return d.length() < RADIUS + 1.6 and d.dot(richtung) > -0.4

func am_schieben(ort: Vector3, wunsch: Vector3) -> bool:
	var d := Vector2(ort.x, ort.z) - richtung * weg
	return nah(ort) and d.length() < RADIUS + 0.9 and wunsch.length_squared() > 0.2 and Vector2(wunsch.x, wunsch.z).normalized().dot(-d.normalized()) > 0.4

func aufforderung() -> String:
	if _schieber.is_empty():
		return "Gegen die Murmel laufen oder E halten: Schieben"
	return "%s  noch %d m" % ["Hau ruck!" if tempo > 0.3 else "Uff …", ceili(weg)]

func geschoben(wer: int) -> void:
	_schieber[wer] = 0.3

func stand_setzen(s: float, v: float) -> void:
	tempo = v
	weg = lerpf(weg, s, 0.35) if absf(weg - s) < 1.5 else s

## Niemand läuft durch das Glas.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if not _da or _ende > AUF:
		return p
	var m := mitte()
	var d := p + Vector3.UP * 0.8 - m
	var raus := RADIUS + r - d.length()
	if raus <= 0.0:
		return p
	var quer := Vector3(d.x, 0, d.z)
	if quer.length() < 0.05:
		quer = Vector3(richtung.x, 0, richtung.y)
	if d.y > RADIUS * 0.6: # oben drauf: rutscht seitlich herunter
		return p + d.normalized() * raus + quer.normalized() * 0.05
	var breit := sqrt(maxf(0.0, pow(RADIUS + r, 2.0) - d.y * d.y))
	var neu := quer.normalized() * breit
	return Vector3(m.x + neu.x, p.y, m.z + neu.z)

func _process(dt: float) -> void:
	if _ende >= 0.0:
		_ablauf(dt)
		return
	if not _da:
		if Spiel.ist_bereit():
			_freilegen()
		return
	position.y = welt.gelaende.versatz(0, 0) - welt.gelaende.luft
	for id: int in _schieber.keys():
		_schieber[id] -= dt
		if _schieber[id] <= 0.0 or not welt.spieler.has(id):
			_schieber.erase(id)
	var z: Dictionary = Fundgrube.zahlen(Spiel.bal)["murmel"]
	var kraft := 0.0
	if not _schieber.is_empty():
		var mal: Array = z["mehr_schieber_mal"]
		kraft = float(mal[mini(_schieber.size(), mal.size()) - 1])
	if von_selbst:
		kraft = 5.0
	var vorher := weg
	var neu := rollen(weg, tempo, kraft, _start, float(z["schieben_s"]), dt)
	weg = neu[0]
	tempo = neu[1]
	_drehen(vorher - weg)
	_pfluegen()
	var lauf := clampf(absf(tempo) / 0.9, 0.0, 1.0)
	Klang.schleife("murmel_rollt", lauf, 0.75 + 0.5 * lauf)
	if tempo < -0.12 and not _schaukelt:
		Klang.spiele("murmel_schaukelt", mitte())
	_schaukelt = tempo < -0.12
	if absf(tempo) > 0.2 and mitte().distance_to(welt.ich.ort) < 9.0:
		welt.ich.wackeln(0.05 * lauf)
	if Spiel.bin_gastgeber():
		_abgleich -= dt
		if _abgleich <= 0.0 and Netz.verbunden:
			_abgleich = 0.1
			welt.schichtwelt.murmel_stand.rpc(weg, tempo)
		if weg <= 0.02:
			welt.schichtwelt.murmel_rastet.rpc()

func _drehen(ds: float) -> void:
	var soll := RADIUS + kamm(weg) + 0.12
	soll = lerpf(SITZT, soll, smoothstep(0.0, 2.2, weg))
	_hoch = lerpf(_hoch, soll, 0.25)
	var achse := Vector3(richtung.y, 0, -richtung.x) # quer zur Rollrichtung
	_kugel.basis = Basis(achse, -ds / RADIUS) * _kugel.basis.orthonormalized()
	_kugel.position = Vector3(richtung.x * weg, GRUND + _hoch, richtung.y * weg)

## Vor ihr türmt sich eine Welle aus Münzen, hinter ihr bleibt eine Furche.
func _pfluegen() -> void:
	if weg > _gepfluegt - 0.3 or weg < 1.0:
		return
	_gepfluegt = weg
	var m := welt.schichtwelt.masse
	var p := richtung * weg
	var n := m.nehmen(p.x, p.y, 60.0, 2.4)
	var quer := Vector2(-richtung.y, richtung.x)
	for s: float in [-1.0, 1.0]:
		var q := p + quer * s * 4.0 - richtung * 1.4
		if weg > 5.5:
			m.schuetten(q.x, q.y, n * 0.5, 1.8)
	welt.effekte.zeigen("muenzen", Vector3(p.x - richtung.x * 3.2, GRUND + 0.8, p.y - richtung.y * 3.2))
	Klang.spiele("muenzlawine_klein", mitte(), randf_range(0.85, 1.1), 0.5)

## Die letzte Düne rutscht weg: da liegt sie, und in der Mitte glänzt der Ring.
func _freilegen() -> void:
	_da = true
	_gepfluegt = weg
	var sw := welt.schichtwelt
	richtung = _freie_richtung(sw)
	welt.hinweis.emit("Eine Riesenmurmel! Sie passt genau in den Ring. Rollt sie hinein!")
	Klang.spiele_flach("bereit")
	Klang.spiele("muenzlawine", Vector3(richtung.x * weg, GRUND, richtung.y * weg))
	welt.ich.wackeln(1.0)
	sw.masse.mulde(4.4, GRUND - 0.25)
	sw.decke.ausduennen(4.6)
	welt.fusselfeld.hinaustreiben(4.4, 6.0)
	for k in 14:
		var s := lerpf(4.0, minf(weg + 1.0, 14.0), k / 13.0)
		var n := sw.masse.nehmen(richtung.x * s, richtung.y * s, 400.0, 3.4)
		var quer := Vector2(-richtung.y, richtung.x) * (5.2 if k % 2 == 0 else -5.2)
		sw.masse.schuetten(richtung.x * s + quer.x, richtung.y * s + quer.y, n, 2.2)
	_haufen_weg(sw.brocken)
	_kugel.visible = true
	_boden.visible = true
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffd9a0")
	_licht.light_energy = 2.2
	_licht.omni_range = 9.0
	_licht.position = Vector3(0, GRUND + 3.0, 0)
	add_child(_licht)
	welt.effekte.zeigen("funken", mitte() + Vector3.UP * 3.0)
	_drehen(0.0)

## Der Weg führt dort entlang, wo kein Trichter steht. Bei allen Mitspielern stehen sie gleich.
func _freie_richtung(sw: Schichtwelt) -> Vector2:
	var best := -1.0
	var r := Vector2.RIGHT
	for k in 16:
		var d := Vector2.from_angle(k * TAU / 16.0 + 0.4)
		var frei := 99.0
		for t: Variant in sw.trichter.liste:
			var p := Vector2(t.x, t.z)
			frei = minf(frei, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, d * _start)))
		if frei > best + 0.01:
			best = frei
			r = d
	return r

func _haufen_weg(br: Brocken) -> void:
	for b in br.liste:
		var p := Vector2(b.x, b.z)
		if b.rest <= 0.0 or b.wo == Geruempel.WAND:
			continue
		var am := Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, richtung * (_start + 1.0))
		var platz := RADIUS + 1.2 + br.groesse(b) * 0.6
		if p.distance_to(am) >= platz:
			continue
		var raus := (p - am).normalized() if p.distance_to(am) > 0.2 else Vector2(-richtung.y, richtung.x)
		if absf(raus.dot(richtung)) > 0.95 and am.length() > 0.5:
			raus = Vector2(-richtung.y, richtung.x)
		b.ziel = (am + raus * platz).limit_length(15.5)

func rasten() -> void:
	if _ende >= 0.0:
		return
	_ende = 0.0
	weg = 0.0
	_schieber.clear()
	Klang.schleife("murmel_rollt", 0.0)
	Klang.spiele_flach("murmel_passt")
	welt.ich.wackeln(1.2)
	_boden_zeigen(false)
	_boden_ap.play("drehen")

func _vorbei(vorher: float, t: float) -> bool:
	return vorher < t and _ende >= t

func _ablauf(dt: float) -> void:
	var vorher := _ende
	_ende += dt
	if _ende < AUF:
		_hoch = lerpf(_hoch, SITZT, 1.0 - exp(-dt * 7.0))
		# zwischen zwei Rasten dreht sie sich mit dem Kranz
		var schwung := 0.0
		for k: float in KLICKS:
			schwung += exp(-pow((_ende - k) / 0.16, 2.0))
		_kugel.basis = Basis(Vector3.UP, dt * 2.4 * schwung) * _kugel.basis.orthonormalized()
		_kugel.position = Vector3(0, GRUND + _hoch, 0)
	for k in 3:
		if _vorbei(vorher, KLICKS[k]):
			Klang.spiele_flach("schloss_klick", 1.0 - 0.16 * k)
			welt.ich.wackeln(0.4 + 0.2 * k)
			welt.effekte.zeigen("funken", Vector3(0, GRUND + 0.6, 0) + Vector3(sin(k * 2.1), 0, cos(k * 2.1)) * 3.6)
	var glas := Look.stoff("Riesenglas") as ShaderMaterial
	if _vorbei(vorher, STILLE):
		Klang.alle_schleifen_aus()
		glas.set_shader_parameter("stadt", load("res://assets/texturen/murmel_stadt.webp"))
	if _ende > STILLE - 0.6:
		var an := smoothstep(STILLE - 0.6, STILLE + 0.3, _ende)
		glas.set_shader_parameter("stadt_sicht", an)
		glas.set_shader_parameter("lichter", an)
	if _vorbei(vorher, AUF):
		_aufgehen()
	if _ende >= AUF:
		_fallen(dt)
	if _vorbei(vorher, AUF + 2.6) and Spiel.bin_gastgeber():
		welt.durchbruch()
	if _ende > AUF + 8.0:
		set_process(false)
		visible = false

## Die zwölf Riegel fahren zurück, und alles Kleingeld der Welt fällt mit.
func _aufgehen() -> void:
	_boden_ap.play("aufgehen")
	Klang.spiele_flach("riegel_faehrt")
	Klang.spiele_flach("muenzlawine")
	Klang.spiele_flach("hauptgewinn")
	welt.ich.wackeln(2.0)
	var sw := welt.schichtwelt
	sw.brocken.abstuerzen()
	sw.decke.leeren()
	sw.masse.mulde(17.5, TIEFER)
	sw.raum.tiefer(TIEFER - 4.0)
	sw.bild.alles_neu()
	_lichter_unten()
	var m := (Modelle.laden("muenze").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D)
	_regen = MultiMesh.new()
	_regen.transform_format = MultiMesh.TRANSFORM_3D
	_regen.mesh = m.mesh
	_regen.instance_count = MUENZEN
	var bild := MultiMeshInstance3D.new()
	bild.multimesh = _regen
	bild.material_override = m.get_active_material(0)
	bild.custom_aabb = AABB(Vector3(-20, -110, -20), Vector3(40, 60, 40))
	add_child(bild)
	var z := RandomNumberGenerator.new()
	z.seed = 66
	for k in MUENZEN:
		var w := z.randf() * TAU
		var r := sqrt(z.randf()) * 14.0
		_tropfen.append([Vector3(sin(w) * r, GRUND + z.randf_range(-1.0, 9.0), cos(w) * r), Vector3(z.randf_range(-1, 1), z.randf_range(-2.0, 5.0), z.randf_range(-1, 1)), Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1)).normalized(), z.randf_range(4.0, 14.0)])

func _fallen(dt: float) -> void:
	var t := _ende - AUF
	_hoch -= 11.0 * t * dt
	_kugel.position.y = GRUND + _hoch
	for k in _tropfen.size():
		var q: Array = _tropfen[k]
		q[1].y -= 12.0 * dt
		q[0] += q[1] * dt
		_regen.set_instance_transform(k, Transform3D(Basis(q[2], q[3] * t).scaled(Vector3.ONE * 0.55), q[0]))

## Tief unten leuchten schon die Fenster der Milbenstadt.
func _lichter_unten() -> void:
	var l := OmniLight3D.new()
	l.light_color = Color("ffb766")
	l.light_energy = 6.0
	l.omni_range = 20.0
	l.position.y = TIEFER + 5.0
	add_child(l)
	var fenster := MultiMesh.new()
	fenster.transform_format = MultiMesh.TRANSFORM_3D
	var kugel := SphereMesh.new()
	kugel.radius = 0.11
	kugel.height = 0.22
	kugel.radial_segments = 8
	kugel.rings = 4
	fenster.mesh = kugel
	fenster.instance_count = 160
	var z := RandomNumberGenerator.new()
	z.seed = 7
	for k in fenster.instance_count:
		var w := z.randf() * TAU
		var r := sqrt(z.randf()) * 16.0
		fenster.set_instance_transform(k, Transform3D(Basis(), Vector3(sin(w) * r, TIEFER + z.randf_range(0.2, 2.6), cos(w) * r)))
	var bild := MultiMeshInstance3D.new()
	bild.multimesh = fenster
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.albedo_color = Color("ffcf8a") * 2.0
	bild.material_override = stoff
	add_child(bild)

func packen() -> float:
	return snappedf(weg, 0.01)
