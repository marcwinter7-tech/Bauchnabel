class_name Milbenbahn
extends Node3D
## Seilbahn der Milben: vom Marktplatz in anderthalb Runden den Schacht hinauf bis neben die Mühle im Lager.
## Alle sechs Sekunden ein Korb voller Fusseln, hinunter fahren sie leer. Mit E fährt man mit.
## Die Körbe hängen nur an einer Uhr, die der Gastgeber ab und zu ansagt. Geld verdient die Bahn über die Formel in milben.gd.

const UNTEN := Vector2(-4.8, -0.6)    # Mast auf dem Marktplatz
const OBEN := Vector2(4.2, 24.2)      # Mast im Lager
const MAST_SEIL := 5.94               # so hoch tragen die Masten im Modell das Seil
const MAST_TIEF := 2.3               # so weit stecken sie im Boden, damit man einsteigen kann
const HALB := 1.15                    # Abstand der beiden Seile von der Mitte
const BAHN_R := 12.4                  # Abstand von der Schachtmitte
const NAH := 3.4
const STUETZE_ALLE := 15.0
const ANSAGE_S := 4.0
const BAUT_S := 7.0                   # so lange zieht sich das Seil nach dem Kauf hinauf
const SITZHOEHE := 0.86

class Korb:
	var bild: Node3D
	var fuellung: Node3D
	var milbe: Node3D
	var ap: AnimationPlayer
	var voll := -1.0
	var vor := 0.0
	var gier := INF                   # dreht am Mast weich herum
	var schwung := Vector2.ZERO       # Pendeln: Ausschlag zur Seite und sein Tempo

var welt: Welt
var steht := false
var faehrt := -1                      # in diesem Korb sitze ich
var wartet := false                   # der nächste Korb nimmt mich mit

var _mitte := Curve3D.new()
var _hoch := Curve3D.new()            # Seil hinauf
var _runter := Curve3D.new()          # Seil hinunter
var _l1 := 0.0
var _l2 := 0.0
var _bogen := PI * HALB
var _umlauf := 1.0
var _weg := 0.0                       # so weit ist der erste Korb
var _koerbe: Array[Korb] = []
var _rollen: Array[Node3D] = []
var _seile: Array[MeshInstance3D] = []
var _baut := 0.0
var _ansage := 0.0
var _platz := 0
var _gier_alt := 0.0
var _boden := 0.0
var _seit := 0.0

func _ready() -> void:
	_seit = Spiel.stand.spielzeit # nach dem Laden steht sie schon

func zahlen() -> Dictionary:
	return Milben.stadt(Spiel.bal)["bahn"]

func passt() -> bool:
	return Spiel.frei("milbenbahn") and welt.schichtwelt != null and welt.schichtwelt.thema.milben

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if not steht:
		if passt():
			_bauen()
		return
	if not passt(): # die nächste Schicht ist offen, die Milben bauen sie wieder ab
		_abbauen()
		return
	_baut = minf(1.0, _baut + dt / BAUT_S)
	_weg = fposmod(_weg + float(zahlen()["tempo_m_s"]) * dt, _umlauf)
	_ansage -= dt
	if Netz.verbunden and Spiel.bin_gastgeber() and _ansage <= 0.0:
		_ansage = ANSAGE_S
		_uhr.rpc(_weg)
	for k in _koerbe.size():
		_korb_zeigen(k, dt)
	for r in _rollen:
		r.rotate_object_local(Vector3.RIGHT, -float(zahlen()["tempo_m_s"]) * dt / 0.3)
	_mitfahren(dt)
	_klingen()

@rpc("authority", "call_remote", "unreliable")
func _uhr(weg: float) -> void:
	if not is_finite(weg):
		return
	var d := fposmod(weg - _weg + _umlauf * 0.5, _umlauf) - _umlauf * 0.5
	_weg = weg if absf(d) > 4.0 else _weg + d * 0.3

# ---------- Aufbau ----------

## Mittellinie: vom Markt aus der Stadt heraus, anderthalb Runden an der Wand hinauf, dann flach über den Rand.
func _linie() -> PackedVector3Array:
	var g := welt.gelaende
	_boden = StadtMasse.grund(UNTEN.x, UNTEN.y)
	var y0 := _boden + MAST_SEIL - MAST_TIEF
	var y1 := g.haut(OBEN.x, OBEN.y) + MAST_SEIL - MAST_TIEF + 0.4
	var a0 := atan2(UNTEN.x, UNTEN.y)
	var a1 := atan2(OBEN.x, OBEN.y) + 0.06 - TAU * 2.0
	while a0 - a1 > TAU * 1.9:
		a1 += TAU
	var p := PackedVector3Array()
	for k in 97:
		var t := k / 96.0
		var a := lerpf(a0, a1, t)
		var y := lerpf(y0, y1 + 2.6, minf(1.0, t * 1.06))
		var r := lerpf(UNTEN.length(), BAHN_R, smoothstep(y0 + 7.0, y0 + 30.0, y))
		p.append(Vector3(sin(a) * r, y, cos(a) * r))
	var am_rand := p[p.size() - 1]
	var ziel := Vector3(OBEN.x, y1, OBEN.y)
	for k in range(1, 9):
		var t := k / 8.0
		p.append(am_rand.lerp(ziel, t) - Vector3.UP * sin(t * PI) * 0.25)
	return p

func _bauen() -> void:
	steht = true
	_baut = 0.0 if Spiel.stand.spielzeit - _seit > 5.0 else 1.0
	var p := _linie()
	_mitte = _kurve(p)
	var hoch := PackedVector3Array()
	var runter := PackedVector3Array()
	var l := _mitte.get_baked_length()
	var n := ceili(l / 1.5)
	for k in n + 1:
		var s := l * k / n
		var o := _mitte.sample_baked(s)
		var q := _quer(s)
		hoch.append(o + q * HALB)
		runter.append(o - q * HALB)
	runter.reverse()
	_hoch = _kurve(hoch)
	_runter = _kurve(runter)
	_l1 = _hoch.get_baked_length()
	_l2 = _runter.get_baked_length()
	_umlauf = _l1 + _l2 + 2.0 * _bogen
	for q: PackedVector3Array in [hoch, runter]:
		var m := MeshInstance3D.new()
		m.mesh = Knoten.schlauch(q, 0.055, 5)
		m.material_override = Look.stoff("Seil")
		add_child(m)
		_seile.append(m)
	var vorlage := Modelle.laden("milbenbahn")
	_mast(vorlage, _mitte.sample_baked(0.0), _quer(0.0))
	_mast(vorlage, _mitte.sample_baked(l), _quer(l))
	_stuetzen(vorlage, l)
	var zahl := maxi(4, roundi(_umlauf / (float(zahlen()["tempo_m_s"]) * float(zahlen()["korb_alle_s"]))))
	for k in zahl:
		_korb_bauen(vorlage, k)
	vorlage.queue_free()
	welt.hindernis_dazu(Vector3(OBEN.x, 0.55, OBEN.y))
	welt.schichtwelt.stadt.sperren.append([Vector3(UNTEN.x, _boden, UNTEN.y), 0.6, 1.0])
	Klang.spiele("bereit", _mitte.sample_baked(0.0))
	if Spiel.stand.spielzeit - _seit > 5.0:
		welt.hinweis.emit("Die Milben spannen ihre Seilbahn, vom Markt bis hinauf ins Lager!")

static func _kurve(p: PackedVector3Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.4
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) / 6.0
		c.add_point(p[i], -t, t)
	return c

## Quer zur Fahrt und waagerecht: So hängen die Körbe hinauf und hinunter nebeneinander.
func _quer(s: float) -> Vector3:
	var l := _mitte.get_baked_length()
	var v := _mitte.sample_baked(minf(s + 0.6, l)) - _mitte.sample_baked(maxf(s - 0.6, 0.0))
	v.y = 0.0
	return v.normalized().cross(Vector3.UP)

func _teil(vorlage: Node3D, name: String) -> Node3D:
	var n := (vorlage.find_child(name, true, false) as Node3D).duplicate() as Node3D
	n.transform = Transform3D.IDENTITY
	add_child(n)
	return n

func _mast(vorlage: Node3D, o: Vector3, quer: Vector3) -> void:
	var m := _teil(vorlage, "Mast")
	m.transform = Transform3D(Basis(quer, Vector3.UP, quer.cross(Vector3.UP)), o - Vector3.UP * MAST_SEIL)
	for s: float in [-1.0, 1.0]:
		_rolle(vorlage, o + quer * s * HALB, quer)

func _rolle(vorlage: Node3D, o: Vector3, quer: Vector3) -> void:
	var r := _teil(vorlage, "Rolle")
	r.transform = Transform3D(Basis(quer, Vector3.UP, quer.cross(Vector3.UP)), o + Vector3.UP * 0.24)
	_rollen.append(r)

## Streichhölzer, die in der Schachtwand stecken, tragen das Seil.
func _stuetzen(vorlage: Node3D, l: float) -> void:
	var holz := BoxMesh.new()
	var kopf := SphereMesh.new()
	kopf.radius = 0.2
	kopf.height = 0.46
	kopf.radial_segments = 12
	kopf.rings = 8
	var s := STUETZE_ALLE * 1.6
	while s < l - 14.0:
		var o := _mitte.sample_baked(s)
		var r := Vector2(o.x, o.z).length()
		if o.y > Gelaende.LIPPE - 2.0:
			break
		if r > BAHN_R - 1.0:
			var hinaus := Vector3(o.x, 0, o.z).normalized()
			var wand := welt.gelaende.wand(o.y) + 0.7
			var innen := r - HALB - 0.7
			holz.size = Vector3(0.24, 0.24, 1.0)
			var b := MeshInstance3D.new()
			b.mesh = holz
			b.material_override = Look.stoff("HolzHell")
			b.transform = Transform3D(Basis.looking_at(hinaus, Vector3.UP).scaled_local(Vector3(1, 1, wand - innen)), hinaus * ((wand + innen) * 0.5) + Vector3.UP * (o.y + 0.62))
			add_child(b)
			var k := MeshInstance3D.new()
			k.mesh = kopf
			k.material_override = Look.stoff("Koralle")
			k.transform = Transform3D(Basis.looking_at(hinaus, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), hinaus * innen + Vector3.UP * (o.y + 0.62))
			add_child(k)
			for h: float in [-1.0, 1.0]:
				_rolle(vorlage, o + hinaus * h * HALB, hinaus)
		s += STUETZE_ALLE

func _korb_bauen(vorlage: Node3D, nr: int) -> void:
	var k := Korb.new()
	k.bild = _teil(vorlage, "Korb")
	k.vor = _umlauf * nr
	var ort := k.bild.find_child("Fuellung", true, false) as Node3D
	k.fuellung = Node3D.new()
	ort.add_child(k.fuellung)
	var z := RandomNumberGenerator.new()
	z.seed = 70 + nr
	for i in 9:
		var f := MeshInstance3D.new()
		f.mesh = Look.netz("staubfluse", "FluseMittel%d" % (i % 2)) if i < 7 else Look.netz("staubfluse", "FluseMittel0")
		f.material_override = Look.material("fluse")
		var w := i * 2.4
		var r := 0.0 if i == 0 else 0.42 if i < 6 else 0.2
		f.transform = Transform3D(Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU).scaled(Vector3.ONE * z.randf_range(0.75, 1.1)), Vector3(cos(w) * r, 0.1 + (0.0 if i < 6 else 0.34), sin(w) * r))
		k.fuellung.add_child(f)
	if nr % 3 == 1: # in jedem dritten Korb winkt jemand
		k.milbe = Modelle.laden("milbe")
		for h: Node3D in k.milbe.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name == "Hut_" + ["nuss", "erbse", "zylinder"][nr / 3 % 3]
		for h: Node3D in k.milbe.find_children("Klammer*", "Node3D", true, false) + k.milbe.find_children("Koffer*", "Node3D", true, false):
			h.visible = false
		ort.add_child(k.milbe)
		k.milbe.position = Vector3(0.0, 0.42, 0.25)
		k.ap = k.milbe.find_child("AnimationPlayer", true, false)
		k.ap.get_animation("winken").loop_mode = Animation.LOOP_LINEAR
		k.ap.play("winken")
		k.ap.seek(z.randf() * 1.0)
	_koerbe.append(k)

func _abbauen() -> void:
	if faehrt >= 0:
		aussteigen()
	wartet = false
	steht = false
	for n in get_children():
		n.queue_free()
	_koerbe.clear()
	_rollen.clear()
	_seile.clear()
	Klang.schleife("bahn_laeuft", 0.0)

# ---------- Körbe ----------

## Ort und Fahrtrichtung auf dem Umlauf: hinauf, um den Mast, hinunter, um den Mast.
func _bei(weg: float) -> Array:
	var s := fposmod(weg, _umlauf)
	if s < _l1:
		return [_hoch.sample_baked(s), _hoch.sample_baked(minf(s + 0.4, _l1)) - _hoch.sample_baked(maxf(s - 0.4, 0.0)), true]
	s -= _l1
	if s < _bogen:
		return _um_den_mast(_mitte.sample_baked(_mitte.get_baked_length()), _quer(_mitte.get_baked_length()), s / _bogen, false)
	s -= _bogen
	if s < _l2:
		return [_runter.sample_baked(s), _runter.sample_baked(minf(s + 0.4, _l2)) - _runter.sample_baked(maxf(s - 0.4, 0.0)), false]
	s -= _l2
	return _um_den_mast(_mitte.sample_baked(0.0), -_quer(0.0), s / _bogen, true)

func _um_den_mast(o: Vector3, seite: Vector3, t: float, voll: bool) -> Array:
	var vorn := Vector3.UP.cross(seite)
	var a := t * PI
	return [o + (seite * cos(a) + vorn * sin(a)) * HALB, -seite * sin(a) + vorn * cos(a), voll]

func weg_von(k: int) -> float:
	return _weg + _umlauf * k / _koerbe.size()

func _korb_zeigen(nr: int, dt: float) -> void:
	var k := _koerbe[nr]
	var w := weg_von(nr)
	var b := _bei(w)
	var o: Vector3 = b[0]
	var v: Vector3 = b[1]
	v.y = 0.0
	v = v.normalized() if v.length() > 0.001 else Vector3.BACK
	var soll_gier := atan2(v.x, v.z)
	if not is_finite(k.gier):
		k.gier = soll_gier
	var dreht := clampf(angle_difference(k.gier, soll_gier) * (1.0 - exp(-dt * 3.5)), -2.2 * dt, 2.2 * dt)
	k.gier = wrapf(k.gier + dreht, -PI, PI)
	v = Vector3(sin(k.gier), 0, cos(k.gier))
	# In der Kurve schwingt der Korb nach außen und pendelt danach aus
	k.schwung.y += (dreht / maxf(dt, 0.001) * 0.16 - k.schwung.x) * 5.5 * minf(dt, 0.05) - k.schwung.y * 0.9 * minf(dt, 0.05)
	k.schwung.x += k.schwung.y * minf(dt, 0.05)
	var u := Time.get_ticks_msec() * 0.001
	var schaukelt := Basis(v, 0.045 * sin(u * 1.7 + nr * 2.1) + clampf(k.schwung.x, -0.2, 0.2)) * Basis(v.cross(Vector3.UP), 0.03 * sin(u * 1.3 + nr))
	k.bild.transform = Transform3D(schaukelt * Basis(v.cross(Vector3.UP), Vector3.UP, -v), o + Vector3.UP * welt.gelaende.versatz(o.x, o.z) * smoothstep(-40.0, 0.0, o.y))
	k.bild.visible = _baut >= 1.0 or fposmod(w, _umlauf) < _l1 * _baut
	var soll := 1.0 if b[2] else 0.0
	if k.voll < 0.0:
		k.voll = soll
	elif k.voll > 0.5 and soll == 0.0 and k.bild.visible: # oben: ausgekippt, unten: neu beladen
		k.voll = 0.49
		var kippt := k.bild.global_transform * Vector3(0, -2.4, 0)
		welt.effekte.zeigen("flusen", kippt)
		welt.effekte.zeigen("muenzen", kippt)
		if welt.ich.ort.distance_to(kippt) < 24.0:
			Klang.spiele("staubsalve", kippt, 1.3, 0.35)
	k.voll = move_toward(k.voll, soll, dt * (1.6 if soll == 0.0 else 0.9))
	k.fuellung.visible = k.voll > 0.02
	var platz := 0.5 if nr == faehrt else 1.0 # wer mitfährt, soll über die Fusseln hinausschauen
	k.fuellung.scale = Vector3(1.0, platz, 1.0) * maxf(0.05, smoothstep(0.0, 1.0, k.voll) * lerpf(platz, 1.0, 0.5))
	k.fuellung.position.y = -0.5 * (1.0 - k.voll) - 0.35 * (1.0 - platz)

# ---------- Mitfahren ----------

func _masten() -> Array[Vector3]:
	return [Vector3(UNTEN.x, _boden, UNTEN.y), Vector3(OBEN.x, welt.gelaende.haut(OBEN.x, OBEN.y), OBEN.y)]

func nah(p: Vector3, plus := 0.0) -> bool:
	return steht and _baut >= 1.0 and faehrt < 0 and _masten().any(func(m: Vector3) -> bool: return m.distance_to(p) < NAH + plus)

## Der Mast, der am nächsten steht
func mast(p: Vector3) -> Vector3:
	return _masten().reduce(func(a: Vector3, m: Vector3) -> Vector3: return m if m.distance_to(p) < a.distance_to(p) else a)

func _frei_fuer_mich() -> bool:
	return welt.blickwahl.ist("bahn")

func aufforderung() -> String:
	if not _frei_fuer_mich():
		return ""
	return "Der nächste Korb nimmt dich mit …" if wartet else "E: Mit der Milbenbahn fahren"

func benutzen() -> bool:
	if not _frei_fuer_mich():
		return false
	wartet = not wartet
	return true

func _mitfahren(_dt: float) -> void:
	var ich := welt.ich
	if wartet and faehrt < 0:
		if not nah(ich.ort, 1.6) or ich.gebunden or ich.sitzt:
			wartet = false
			return
		for k in _koerbe.size():
			var o: Vector3 = _bei(weg_von(k))[0]
			if Vector2(o.x - ich.ort.x, o.z - ich.ort.z).length() < NAH + 2.2 and absf(o.y - ich.ort.y) < 6.0 and _am_mast(k):
				_einsteigen(k)
				return
		return
	if faehrt < 0:
		return
	var k := _koerbe[faehrt]
	var oben := fposmod(weg_von(faehrt), _umlauf)
	ich.sitzt = true
	ich.tempo = Vector3.ZERO
	ich.am_boden = true
	var sitz := k.bild.global_transform * Vector3(0, -1.99, 0.47 if _platz == 0 else -0.47)
	ich.ort = sitz - Vector3.UP * (SITZHOEHE + welt.gelaende.versatz(sitz.x, sitz.z))
	var gier := atan2(k.bild.global_basis.z.x, k.bild.global_basis.z.z)
	ich.gier = wrapf(ich.gier + angle_difference(_gier_alt, gier), -PI, PI)
	_gier_alt = gier
	var am_ziel := (_hinauf and oben > _l1 + _bogen * 0.4 and oben < _l1 + _bogen) or (not _hinauf and (oben > _umlauf - _bogen * 0.6 or oben < 2.0))
	if am_ziel or ich.gebunden or ich.steuerung.benutzen_neu or ich.steuerung.springen:
		aussteigen()

var _hinauf := true

## Ist dieser Korb gerade am unteren oder oberen Mast, so dass man hineinkommt?
func _am_mast(k: int) -> bool:
	var w := fposmod(weg_von(k), _umlauf)
	return w < 1.5 or w > _umlauf - 0.8 or (w > _l1 + _bogen * 0.8 and w < _l1 + _bogen + 2.0)

func _einsteigen(k: int) -> void:
	var ich := welt.ich
	wartet = false
	faehrt = k
	_platz = 0 if Netz.mitspieler.find(ich.id) % 2 <= 0 else 1
	var w := fposmod(weg_von(k), _umlauf)
	_hinauf = w < 1.5 or w > _umlauf - 0.8
	_gier_alt = atan2(_koerbe[k].bild.global_basis.z.x, _koerbe[k].bild.global_basis.z.z)
	ich.sitzt = true
	ich.kopfstoss(Vector3(0, -1.2, 0))
	Klang.spiele("landen", ich.ort)
	welt.hinweis.emit("Bitte festhalten! Umschauen, saugen, pfeifen. E oder Leertaste: abspringen")

func aussteigen() -> void:
	var ich := welt.ich
	var b := _bei(weg_von(faehrt))
	faehrt = -1
	if ich.gebunden:
		return
	ich.sitzt = false
	var v: Vector3 = b[1]
	v.y = 0.0
	var am_mast := _masten().any(func(m: Vector3) -> bool: return Vector2(m.x - ich.ort.x, m.z - ich.ort.z).length() < 4.0)
	var ab := v.normalized() * 2.0
	if am_mast: # weg vom Mast, damit einen der nächste Korb nicht streift
		var m := _masten()[1 if ich.ort.y > -20.0 else 0]
		ab = Vector3(ich.ort.x - m.x, 0, ich.ort.z - m.z).normalized() * 3.4
	ich.ort += Vector3.UP * 0.5
	ich.schleudern(ab + Vector3.UP * 3.6)

# ---------- Klang ----------

func _klingen() -> void:
	var p := welt.ich.ort
	var weit := INF
	if faehrt >= 0:
		weit = 0.0
	else:
		var s := _mitte.get_closest_point(p + Vector3.UP * 3.0)
		weit = s.distance_to(p + Vector3.UP * 3.0)
	Klang.schleife("bahn_laeuft", 0.7 * clampf(1.0 - weit / 16.0, 0.0, 1.0))

func _exit_tree() -> void:
	Klang.schleife("bahn_laeuft", 0.0)
