class_name Kristalle
extends Brocken
## Die Salzkristalle der Schicht 9. Nur Licht schneidet sie: Eine helle Linie wandert hindurch, dann rutscht das obere Viertel
## als ganzes Stück lautlos schräg ab, kippt, berührt den Boden und zerspringt in seinem Ton. Vier Stücke von oben nach unten.

const GLEITET_S := 0.85               # so lange rutscht ein Stück auf dem Schnitt, bevor es fällt
const KIPPT := 1.5                    # Bogenmaß je Sekunde im Quadrat
const HEBT := 9.0                     # Fallbeschleunigung der Stücke, etwas sanfter als sonst
const NAH_M := 12.0
const FERN_M := 24.0
const RINGE := 10
const ECKEN := [3, 4, 5, 6, 8, 12, 48]  # der Ring jeder Farbe hat eine eigene Form, für alle, die Farben schlecht unterscheiden

signal zersprungen(k: int, ort: Vector3)

class Stueck:                         # ein fallendes Viertel
	var k := 0
	var viertel := 3
	var uhr := 0.0
	var bild: Node3D
	var ruhe: Transform3D
	var mitte := Vector3.ZERO         # Schwerpunkt in der Ruhelage
	var hin := Vector3.ZERO           # dorthin rutscht es
	var achse := Vector3.RIGHT
	var ort := Vector3.ZERO           # Versatz bis jetzt
	var tempo := Vector3.ZERO
	var kipp := 0.0
	var kipp_v := 0.0
	var teile := 0
	var basis_nr := 0
	var flocken := 0.0
	var letzter := false

var plan: Array = []
var raum: Salzkristalle.Raum
var licht := PackedFloat32Array()     # gezeigte Helligkeit
var licht_soll := PackedFloat32Array()
var weiss := PackedByteArray()        # hier kreuzen sich zwei Pointer
var gefallen := 0                     # Stücke, für die Tests
var _stuecke: Array[Stueck] = []
var _raum_alt := true
var _karte_uhr := 0.0
var _karte_alt := true
var _gezeigt := PackedInt32Array()
var _ringe: Array = []                # [Bild, Alter, Größe]
var _ring_nr := 0
var _ring_stoff: ShaderMaterial

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	plan = Look.salzplan(anzahl)
	licht.resize(plan.size())
	licht_soll.resize(plan.size())
	weiss.resize(plan.size())
	_gezeigt.resize(plan.size())
	_gezeigt.fill(-1)
	for k in plan.size():
		var e: Dictionary = plan[k]
		var b := Berg.new()
		b.sorte = t.grosse[e["form"]]
		var o: Vector3 = (e["t"] as Transform3D).origin
		b.x = o.x
		b.z = o.z
		b.y = o.y
		b.y0 = o.y
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.frei = b.rest > 0.0
		b.bild = _netz_bauen(e)
		add_child(b.bild)
		liste.append(b)
		_stellen(b)
	_raum_bauen()
	_ringe_bauen()

func _netz_bauen(e: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.transform = e["t"]
	var form: int = e["form"]
	for stufe in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Look.netz("gestein_salz", ["SalzNah%d", "SalzMittel%d", "SalzFern%d"][stufe] % form)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_custom_data(0, Look.salz_wert(0, 0, e["farbe"], e["zufall"]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("salz" if stufe == 0 else "salz_fern")
		mi.visibility_range_begin = [0.0, NAH_M, FERN_M][stufe]
		mi.visibility_range_end = [NAH_M, FERN_M, 0.0][stufe]
		n.add_child(mi)
	return n

static func farbe_von(f: int) -> Color:
	return Color(Look.SALZ_TOENE[f])

# ---------- Der Raum für die Strahlen ----------

func steht(k: int) -> float:
	return float(_viertel(liste[k])) / Salzkristalle.SCHUEBE

## So viele Viertel stehen noch
func _viertel(b: Berg) -> int:
	return clampi(ceili(b.rest / voll * Salzkristalle.SCHUEBE - 0.01), 0, Salzkristalle.SCHUEBE)

func _raum_bauen() -> void:
	var rest := PackedFloat32Array()
	for k in liste.size():
		rest.append(steht(k))
	var war: Array[Salzkristalle.Spiegel] = raum.spiegel if raum else ([] as Array[Salzkristalle.Spiegel])
	raum = Salzkristalle.raum(plan, rest)
	raum.spiegel = war
	_raum_alt = false

## Immer den aktuellen Raum: Fällt ein Stück, wird er vor dem nächsten Strahl neu gebaut.
func strahlraum() -> Salzkristalle.Raum:
	if _raum_alt:
		_raum_bauen()
	return raum

func hoehe_von(k: int) -> float:
	return raum.hoch[k]

func farbe_nr(k: int) -> int:
	return int(plan[k]["farbe"])

func offene() -> int:
	var n := 0
	for b in liste:
		n += int(b.rest > 0.0)
	return n

# ---------- Bild ----------

func _stellen(b: Berg) -> void:
	var k := b.bild.get_index()
	b.bild.visible = b.rest > 0.0
	if not b.bild.visible:
		return
	var ab := Salzkristalle.SCHUEBE - _viertel(b)
	# die helle Linie wandert in jedem Viertel von oben bis zum nächsten Schnitt
	var linie := 0.0
	if b.arbeit > 0.0:
		linie = clampf((1.02 - (1.0 - b.arbeit)) , 0.02, 0.98)
	var st := roundi(linie * 160.0) * 1000 + roundi(licht[k] * 40.0) * 10 + ab + 5 * weiss[k]
	if st == _gezeigt[k]:
		return
	_gezeigt[k] = st
	var wert := Look.salz_wert(linie, licht[k], 6 if weiss[k] else farbe_nr(k), plan[k]["zufall"], 0, ab)
	for mi: MultiMeshInstance3D in b.bild.get_children():
		mi.multimesh.set_instance_custom_data(0, wert)

func _process(dt: float) -> void:
	_uhr += dt
	for k in liste.size():
		var b := liste[k]
		var ruht := is_equal_approx(licht[k], licht_soll[k])
		if not ruht:
			licht[k] = move_toward(licht[k], licht_soll[k], dt * (3.0 if licht_soll[k] > licht[k] else 1.1))
		b.glut = maxf(0.0, b.glut - dt)
		if b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001: # nachzittern
			b.neig.schritt(dt)
			var t: Transform3D = plan[k]["t"]
			b.bild.transform = Transform3D(Basis(Quaternion.from_euler(b.neig.x * 0.02)) * t.basis, t.origin)
		if not ruht:
			_stellen(b)
	var i := 0
	while i < _stuecke.size():
		if _fallen(_stuecke[i], dt):
			i += 1
		else:
			_stuecke.remove_at(i)
	_ringe_schritt(dt)
	_karte_uhr -= dt
	if _karte_alt and _karte_uhr <= 0.0:
		_karte_uhr = 1.2
		_karte_alt = false
		var rest := []
		for k in liste.size():
			rest.append(steht(k))
		Look.salz_karte_setzen(plan, rest)

# ---------- Ein Stück fällt, immer als Ganzes ----------

func _los(k: int, viertel: int, flocken: float, letzter: bool, basis: int, teile: int) -> void:
	var e: Dictionary = plan[k]
	var s := Stueck.new()
	s.k = k
	s.viertel = viertel
	s.flocken = flocken
	s.letzter = letzter
	s.basis_nr = basis
	s.teile = teile
	s.ruhe = e["t"]
	s.bild = _netz_bauen(e)
	add_child(s.bild)
	for mi: MultiMeshInstance3D in s.bild.get_children():
		mi.multimesh.set_instance_custom_data(0, Look.salz_wert(0, 0.55, e["farbe"], e["zufall"], viertel, Salzkristalle.SCHUEBE - 1 - viertel))
	s.mitte = s.ruhe * Vector3(0, (viertel + 0.5) / Salzkristalle.SCHUEBE, 0)
	# Der Schnitt liegt schräg, genau wie im Shader: Dorthin rutscht es
	var w := float(e["zufall"]) * 6.28
	var x := s.ruhe.basis.x.normalized()
	var z := s.ruhe.basis.z.normalized()
	s.hin = (x * cos(w) + z * sin(w) - s.ruhe.basis.y.normalized() * 0.42).normalized()
	s.achse = Vector3.UP.cross(s.hin * Vector3(1, 0, 1)).normalized()
	_stuecke.append(s)
	Klang.spiele("salz_rutscht", s.mitte, randf_range(0.92, 1.08))

## false = liegt am Boden und ist zersprungen
func _fallen(s: Stueck, dt: float) -> bool:
	s.uhr += dt
	var frei := s.uhr > GLEITET_S or s.viertel == 0
	if not frei:
		var f := s.uhr / GLEITET_S
		s.ort = s.hin * (0.9 * f * f + 0.05 * f) * minf(1.0, s.ruhe.basis.x.length() * 0.22)
		s.tempo = s.hin * 1.9 * f * minf(1.0, s.ruhe.basis.x.length() * 0.22)
	else:
		s.tempo += Vector3.DOWN * HEBT * dt
		s.kipp_v += KIPPT * dt
		s.kipp += s.kipp_v * dt
		s.ort += s.tempo * dt
	var dreh := Basis(s.achse, s.kipp)
	var o := s.mitte + s.ort
	s.bild.transform = Transform3D(dreh, o) * Transform3D(Basis.IDENTITY, -s.mitte) * s.ruhe
	# Der tiefste Punkt des Stücks: halbe Höhe und halbe Breite, gedreht
	var hoch := s.ruhe.basis.y.length() * 0.5 / Salzkristalle.SCHUEBE
	var breit := s.ruhe.basis.x.length() * float([0.17, 0.42, 0.46, 0.1, 0.38][plan[s.k]["form"]])
	var tief := absf(cos(s.kipp)) * hoch + absf(sin(s.kipp)) * breit
	var boden := welt.gelaende.hoehe(o.x, o.z)
	if o.y - tief > boden + 0.02 and s.uhr < 6.0:
		return true
	s.bild.queue_free()
	_zerspringen(s, Vector3(o.x, maxf(o.y, boden + 0.3), o.z), boden)
	return false

func _zerspringen(s: Stueck, o: Vector3, boden: float) -> void:
	gefallen += 1
	var k := s.k
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + s.viertel
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var breit := s.ruhe.basis.x.length() * 0.3
	var menge := s.flocken / maxi(s.teile, 1) * flocke
	for q in s.teile:
		var a := z.randf() * TAU
		var p := o + Vector3(sin(a), 0, cos(a)) * breit * sqrt(z.randf()) + s.achse * z.randf_range(-0.6, 0.6)
		p.y = boden + 0.3 + z.randf() * 0.9
		welt.fusselfeld.anlegen(p, Vector3(sin(a), 0, cos(a)) * z.randf_range(1.0, 4.2) + Vector3.UP * z.randf_range(1.0, 3.6), menge, menge * wert, farbe_von(farbe_nr(k)), Tank.art_fuer(0, thema.nr), s.basis_nr + q)
	Klang.spiele("salz_zerspringt", o, randf_range(0.94, 1.06), 0.9)
	klingen(k, 1.0)
	zersprungen.emit(k, o)
	welt.effekte.zeigen("eisstaub", o)
	welt.effekte.zeigen("eisstaub", o + s.achse)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 18.0, 0.0, 1.0)
	welt.ich.wackeln((0.4 if s.letzter else 0.2) * nah)

## Was gerade noch fällt, liegt beim Speichern schon am Boden: [x, y, z, Menge, Wert, Art, Farbe] wie in Schichtwelt.packen
func fallendes() -> Array:
	var l := []
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for s in _stuecke:
		var o := s.mitte + s.ort
		var menge := s.flocken * Spiel.bal.flocke(thema.nr) / maxi(s.teile, 1)
		for q in s.teile:
			l.append([snappedf(o.x + sin(q * 2.4) * 0.8, 0.1), snappedf(welt.gelaende.hoehe(o.x, o.z) + 0.3, 0.1), snappedf(o.z + cos(q * 2.4) * 0.8, 0.1), menge, menge * wert, Tank.art_fuer(0, thema.nr), farbe_von(farbe_nr(s.k)).to_html(false)])
	return l

func faellt() -> int:
	return _stuecke.size()

# ---------- Töne ----------

func ort_oben(k: int) -> Vector3:
	return raum.mitte[k] + Vector3.UP * raum.hoch[k] * 0.6

func klingen(k: int, staerke: float, tonhoehe := 1.0) -> void:
	Klang.spiele("salz_ton_%d" % farbe_nr(k), ort_oben(k), tonhoehe, staerke)
	liste[k].neig.stoss(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.0 * staerke)
	ring(k)

## Ein Ring läuft über den Boden: Form und Farbe gehören zum Ton, so sieht man ihn auch, ohne ihn zu hören.
func ring(k: int) -> void:
	var r: Array = _ringe[_ring_nr]
	_ring_nr = (_ring_nr + 1) % RINGE
	var mi: MeshInstance3D = r[0]
	var o := raum.mitte[k]
	mi.mesh = _ring_netz(ECKEN[farbe_nr(k)])
	mi.position = Vector3(o.x, welt.gelaende.hoehe(o.x, o.z) + 0.12, o.z)
	mi.visible = true
	mi.set_instance_shader_parameter("ton", farbe_von(farbe_nr(k)))
	r[1] = 0.0
	r[2] = raum.dick[k]

static var _ring_netze: Dictionary = {}

static func _ring_netz(ecken: int) -> Mesh:
	if not _ring_netze.has(ecken):
		var v := PackedVector3Array()
		for i in ecken:
			var a := TAU * i / ecken
			var b := TAU * (i + 1) / ecken
			var q := [Vector3(sin(a), 0, cos(a)), Vector3(sin(b), 0, cos(b)), Vector3(sin(a), 0, cos(a)) * 0.95, Vector3(sin(b), 0, cos(b)) * 0.95]
			v.append_array([q[0], q[2], q[1], q[1], q[2], q[3]])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_ring_netze[ecken] = m
	return _ring_netze[ecken]

func _ringe_bauen() -> void:
	_ring_stoff = ShaderMaterial.new()
	_ring_stoff.shader = preload("res://src/welt/tonring.gdshader")
	for i in RINGE:
		var mi := MeshInstance3D.new()
		mi.material_override = _ring_stoff
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_ringe.append([mi, 9.0, 1.0])

func _ringe_schritt(dt: float) -> void:
	for r: Array in _ringe:
		var mi: MeshInstance3D = r[0]
		if not mi.visible:
			continue
		r[1] += dt
		var f: float = r[1] / 1.3
		mi.visible = f < 1.0
		mi.scale = Vector3.ONE * (float(r[2]) * 1.4 + 1.9 * (1.0 - pow(1.0 - minf(f, 1.0), 2.5)))
		mi.set_instance_shader_parameter("kraft", 1.0 - f)

# ---------- Im Weg und darauf ----------

func groesse(b: Berg) -> float:
	var k := b.bild.get_index()
	return raum.dick[k] if raum else 1.0

func ort(k: int) -> Vector3:
	var h := raum.hoch[k]
	return raum.mitte[k] + Vector3.UP * minf(1.6, h * 0.5)

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for i in raum.wessen.size():
		var j := i * 5
		if p.y < raum.rollen[j + 4] - 0.4 and p.y + 1.8 > raum.rollen[j + 3]:
			p = welt._raus(p, raum.rollen[j], raum.rollen[j + 1], raum.rollen[j + 2] * 0.95 + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for i in raum.wessen.size():
		var j := i * 5
		if p.y < raum.rollen[j + 4] - 0.4 and p.y + 1.8 > raum.rollen[j + 3] and Vector2(p.x - raum.rollen[j], p.z - raum.rollen[j + 1]).length() < raum.rollen[j + 2] * 0.95 + r:
			return true
	return false

## Wer von oben kommt, landet auf einem Kristall. Von unten steht man nie auf einmal obendrauf.
func standhoehe(x: float, z: float, h: float) -> float:
	var fuss := welt.ich.ort.y if welt.ich else 0.0
	for i in raum.wessen.size():
		var j := i * 5
		var oben := raum.rollen[j + 4]
		if oben > h and fuss > oben - 0.7:
			var dx := x - raum.rollen[j]
			var dz := z - raum.rollen[j + 1]
			var r := raum.rollen[j + 2] * 0.9
			if dx * dx + dz * dz < r * r:
				h = oben
	return h

func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var t := Salzkristalle.trifft(raum, auge, blick, weite)
	if int(t[1]) >= 0:
		return t[1]
	var best := -1
	var note := weite
	for k in liste.size():
		if raum.hoch[k] > 0.05:
			var d := raum.mitte[k] - auge
			d.y = 0.0
			var l := d.length() - raum.dick[k]
			if l < note and d.normalized().dot((blick * Vector3(1, 0, 1)).normalized()) > 0.8:
				note = l
				best = k
	return best

func schluckbar(k: int) -> bool:
	return liste[k].rest > 0.0 and (Ueberraschung.hat("maul") or liste[k].arbeit >= SCHLUCK_AB and Spiel.wert("schluckgroesse") >= 5.0)

func verschlucken(k: int, wer: int, kennung: int) -> void:
	var b := liste[k]
	var o := ort(k)
	var menge := b.rest * Spiel.bal.flocke(thema.nr)
	b.rest = 0.0
	b.arbeit = 1.0
	b.frei = false
	_gezaehlt()
	_raum_alt = true
	_karte_alt = true
	_stellen(b)
	var i := welt.fusselfeld.anlegen(o, Vector3.ZERO, menge, menge * float(Spiel.bal.schicht(thema.nr)["wert"]), farbe_von(farbe_nr(k)), Tank.art_fuer(5, thema.nr), kennung)
	if i >= 0:
		welt.fusselfeld._groesse[i] = 3.4
		welt.fusselfeld.ansaugen(kennung, wer, 0.8)
	Klang.spiele("schlund", o)
	klingen(k, 0.7, 0.5)
	welt.effekte.zeigen("eisstaub", o)

# ---------- Lösen ----------

func noetig() -> float:
	return voll * Spiel.bal.flocke(thema.nr) * haerte

## Hammer und Harke: Der Kristall ist viermal so zäh. Vor dem Laserpointer fehlt dessen vierfache Kraft ohnehin.
func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	belichten(k, geleistet / (Salzkristalle.OHNE_LICHT if Spiel.frei("laser") else 1.0), von)

## Nur beim Gastgeber: Licht arbeitet im Kristall.
func belichten(k: int, arbeit: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or arbeit <= 0.0:
		return
	var alt := int(b.arbeit * 40.0)
	b.arbeit = minf(1.0, b.arbeit + arbeit / noetig())
	if int(b.arbeit * 40.0) != alt:
		_stellen(b)
		if Netz.verbunden:
			welt.schichtwelt.riss_melden.rpc(k, b.arbeit)
	var soll := 0.0 if b.arbeit > 0.9999 else voll * (1.0 - floorf(b.arbeit * Salzkristalle.SCHUEBE + 0.0001) / Salzkristalle.SCHUEBE)
	if b.rest - soll > 0.5 or (soll == 0.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, soll == 0.0, von)

func zieht_an(k: int, _von: Vector3) -> void:
	liste[k].zug_uhr = 0.25

func schub(k: int, flocken: float, letzter: bool, _von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	var oben := _viertel(b)
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	var unten := _viertel(b)
	if letzter:
		b.frei = false
		_gezaehlt()
	_raum_alt = true
	_karte_alt = true
	_stellen(b)
	# Meistens ist es genau ein Viertel. Kommen mehrere zugleich, fallen sie als einzelne Stücke.
	var n := maxi(1, oben - unten)
	for i in n:
		var ab := teile * i / n
		_los(k, clampi(oben - 1 - i, 0, 3), flocken / n, letzter and i == n - 1, basis + ab, teile * (i + 1) / n - ab)
	liste[k].neig.stoss(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 3.0)

## Kristalltank: Jeder gefallene oder verschluckte Kristall macht ihn größer, und er klingt jedes Mal höher.
func _gezaehlt() -> void:
	if Spiel.frei("kristalltank"):
		var n := int(Spiel.stand.salz.get("kristalle", 0)) + 1
		Spiel.stand.salz["kristalle"] = n
		Spiel.werte_neu()
		Klang.spiele_flach("salz_ton_%d" % (n % 7), 1.0 + minf(1.0, n / 40.0), 0.35)

func an_den_rand(_r: float, _dauer: float) -> void:
	pass

func abstuerzen() -> void:
	pass
