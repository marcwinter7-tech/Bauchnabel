class_name Stadtstrassen
extends Node3D
## Straßen der Kleinstadt. Steht an einer kein Haus mehr, löst sich ihr Asphalt an einem Ende. Wer den Sauger daran hält,
## schlürft sie ein wie Spaghetti, Laterne für Laterne. Nur zu sehen, das Geld steckt schon in den Häusern.

enum Z {BEWOHNT, FREI, SCHLUERF, WEG}

const BREIT := 0.85                    # halbe Breite
const TEIL_M := 0.55
const LATERNE_M := 4.0
const NAH := 4.0
const WEIT := 9.0                      # mit Straßenspaghetti
const TEMPO := [5.0, 26.0]             # so schnell flutscht sie, erst zäh, dann immer schneller
const VON_SELBST_S := 60.0
const PEITSCHE_S := 0.35

class Strasse:
	var z := Z.BEWOHNT
	var bahn := Curve3D.new()
	var lang := 0.0
	var weg := 0.0                     # so viel ist schon eingesaugt
	var vorn := true                   # an welchem Ende gezogen wird
	var wer := 0
	var uhr := 0.0
	var bild: MeshInstance3D
	var netz := ArrayMesh.new()
	var laternen: Array[Node3D] = []
	var plopp := 0

var welt: Welt
var liste: Array[Strasse] = []
var geschluckt := 0                    # nur zum Messen
var _uhr := 0.0
var _gemeldet := -1.0
static var _asphalt: StandardMaterial3D

func aufbauen(w: Welt, d: Array) -> void:
	welt = w
	name = "Strassen"
	var br := w.schichtwelt.brocken as Haeuser
	for nr in br.strassen_zahl():
		var s := Strasse.new()
		liste.append(s)
		_legen(s, br, nr)
		if nr < d.size() and int(d[nr]) >= Z.WEG or br.leer(nr) and nr >= d.size():
			s.z = Z.WEG

func packen() -> Array:
	return liste.map(func(s: Strasse) -> int: return Z.WEG if s.z == Z.SCHLUERF else s.z)

static func asphalt() -> StandardMaterial3D:
	if _asphalt == null:
		_asphalt = StandardMaterial3D.new()
		_asphalt.vertex_color_use_as_albedo = true
		_asphalt.roughness = 0.85
		_asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _asphalt

## Von einem Ende zum anderen, immer zur nächsten Haustür
static func ordnen(orte: Array[Vector2]) -> Array[Vector2]:
	var mitte := Vector2.ZERO
	for p in orte:
		mitte += p / orte.size()
	orte.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(mitte) > b.distance_squared_to(mitte))
	var reihe: Array[Vector2] = [orte.pop_front()]
	while not orte.is_empty():
		var best := 0
		for i in orte.size():
			if orte[i].distance_squared_to(reihe[-1]) < orte[best].distance_squared_to(reihe[-1]):
				best = i
		reihe.append(orte.pop_at(best))
	return reihe

## Die Straße läuft an den Haustüren entlang.
func _legen(s: Strasse, br: Haeuser, nr: int) -> void:
	var orte: Array[Vector2] = []
	for k in br.liste.size():
		if br.strasse[k] == nr:
			var b := br.liste[k]
			var p := Vector2(b.x, b.z) + Vector2(sin(br.gier[k]), cos(br.gier[k])) * (b.radius + 1.0)
			orte.append(p.limit_length(welt.schichtwelt.thema.rand - 1.2))
	var reihe := ordnen(orte)
	for i in reihe.size():
		var vor := reihe[maxi(0, i - 1)]
		var nach := reihe[mini(reihe.size() - 1, i + 1)]
		var hin := (nach - vor) * 0.2
		s.bahn.add_point(Vector3(reihe[i].x, 0, reihe[i].y), -Vector3(hin.x, 0, hin.y), Vector3(hin.x, 0, hin.y))
	s.bahn.bake_interval = 0.4
	s.lang = s.bahn.get_baked_length()

func _punkt(s: Strasse, weg: float) -> Vector3:
	var p := s.bahn.sample_baked(clampf(weg if s.vorn else s.lang - weg, 0.0, s.lang))
	p.y = welt.gelaende.hoehe(p.x, p.z) + 0.10
	return p

func ende(s: Strasse, vorn: bool) -> Vector3:
	var p := s.bahn.sample_baked(0.0 if vorn else s.lang)
	p.y = welt.gelaende.hoehe(p.x, p.z) + 0.3
	return p

@rpc("authority", "call_local", "reliable")
func _frei(nr: int) -> void:
	var s := liste[nr]
	if s.z != Z.BEWOHNT:
		return
	s.z = Z.FREI
	s.uhr = 0.0
	Klang.spiele("rieseln", ende(s, true))
	if welt.ich.ort.distance_to(ende(s, true)) < 25.0:
		welt.hinweis.emit("Hier wohnt niemand mehr. Die Straße löst sich: Halt den Sauger an ein Ende!")

@rpc("any_peer", "call_local", "reliable")
func _schluerfen(nr: int, vorn: bool, selbst: bool) -> void:
	var wer := welt._absender()
	if nr < 0 or nr >= liste.size() or liste[nr].z != Z.FREI or selbst and wer != 1:
		return
	var s := liste[nr]
	s.z = Z.SCHLUERF
	s.vorn = vorn
	s.wer = 0 if selbst else wer
	s.weg = 0.0
	s.uhr = 0.0
	s.plopp = 0
	Klang.spiele("strasse_schluerf", ende(s, vorn))
	if selbst:
		welt.hinweis.emit("Die Milben rollen eine vergessene Straße auf.")

func zieht(wer: int) -> int:
	var n := 0
	for s in liste:
		if s.z == Z.SCHLUERF and s.wer == wer:
			n += 1
	return n

func _process(dt: float) -> void:
	_uhr += dt
	var br := welt.schichtwelt.brocken as Haeuser
	var pruefen := _uhr > 0.4
	if pruefen:
		_uhr = 0.0
	for nr in liste.size():
		var s := liste[nr]
		match s.z:
			Z.BEWOHNT:
				if pruefen and Spiel.bin_gastgeber() and Spiel.laeuft and br.leer(nr):
					_frei.rpc(nr)
			Z.FREI:
				s.uhr += dt
				if s.bild == null:
					_bauen(s)
				if pruefen or s.uhr < 1.5:
					_zeigen(s)
				if pruefen and Spiel.bin_gastgeber() and s.uhr > VON_SELBST_S:
					_schluerfen.rpc(nr, true, true)
			Z.SCHLUERF: _schluerf_schritt(s, dt)
	if pruefen:
		_suchen()

## Hält jemand seinen Sauger an ein loses Ende?
func _suchen() -> void:
	var ich := welt.ich
	if not ich.im_nabel() or ich.gebunden or not ich.saugen.an:
		return
	var viel := Spiel.frei("strassenspaghetti")
	if zieht(ich.id) >= (2 if viel else 1):
		return
	for nr in liste.size():
		if liste[nr].z != Z.FREI:
			continue
		for vorn: bool in [true, false]:
			var weg := ende(liste[nr], vorn) - ich.auge()
			if weg.length() < (WEIT if viel else NAH) and (weg.length() < 2.5 or ich.blick().angle_to(weg) < 0.6):
				_schluerfen.rpc(nr, vorn, false)
				return

func _schluerf_schritt(s: Strasse, dt: float) -> void:
	s.uhr += dt
	if s.bild == null:
		_bauen(s)
	var t := clampf(s.weg / s.lang, 0.0, 1.0)
	s.weg += lerpf(TEMPO[0], TEMPO[1], smoothstep(0.0, 0.7, t)) * dt * (0.35 if s.wer == 0 else 1.0)
	var sp: Spieler = welt.spieler.get(s.wer)
	var ziel: Vector3 = sp.muendung()["ort"] if sp else _punkt(s, 0.0) + Vector3.UP * 1.2
	while s.plopp < s.laternen.size() and s.plopp * LATERNE_M + 1.0 < s.weg:
		var l := s.laternen[s.plopp if s.vorn else s.laternen.size() - 1 - s.plopp]
		l.visible = false
		Klang.spiele("laterne_plopp_%d" % (s.plopp % 8), ziel)
		if sp and sp.lokal:
			sp.ansicht.rueckstoss(Vector3(0, 0.05, 0.4))
		s.plopp += 1
	if s.weg >= s.lang + 1.5: # das Ende peitscht
		s.z = Z.WEG
		s.bild.visible = false
		for l in s.laternen:
			l.visible = false
		geschluckt += 1
		Klang.spiele("peitsche_knall", ziel, 0.8, 0.7)
		welt.effekte.zeigen("staub", ziel)
		if sp and sp.lokal:
			sp.kopfstoss(Vector3(0, 1.4, 0))
			sp.ansicht.rueckstoss(Vector3(0.2, 0.2, 1.2), Vector3(0.6, 0, 0.3))
		return
	_zeigen(s, ziel, s.lang - s.weg < 5.0)

func _bauen(s: Strasse) -> void:
	s.bild = MeshInstance3D.new()
	s.bild.mesh = s.netz
	s.bild.material_override = asphalt()
	s.bild.custom_aabb = AABB(Vector3(-20, -70, -20), Vector3(40, 60, 40))
	add_child(s.bild)
	for k in floori(s.lang / LATERNE_M):
		var l := MeshInstance3D.new()
		l.mesh = Stadtnetz.netz("Laterne")
		Stadtnetz.stoff()
		l.material_override = Look._mat["stadtkram"]
		s.laternen.append(l)
		add_child(l)

## Ein Band aus Asphalt mit Mittelstreifen. Beim Einsaugen hebt sich der Anfang und verjüngt sich zur Düse hin.
func _zeigen(s: Strasse, duese := Vector3.INF, peitscht := false) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var ab := clampf(s.weg, 0.0, s.lang)
	var auf := smoothstep(0.0, 1.2, s.uhr) if s.z == Z.FREI else 1.0
	var schritte := maxi(2, ceili((s.lang - ab) / TEIL_M))
	var zieht_m := 6.0
	var punkte := PackedVector3Array()
	var breit := PackedFloat32Array()
	if duese != Vector3.INF:
		var erster := _punkt(s, minf(ab + zieht_m * 0.5, s.lang))
		for i in 8: # im Bogen von der Düse zum Boden
			var t := i / 8.0
			punkte.append(duese.lerp(erster, t * t * 0.4 + t * 0.6) + Vector3.UP * (sin(t * PI) * 0.5 + (0.5 * sin(t * 9.0 + s.uhr * 22.0) * t if peitscht else 0.0)))
			breit.append(lerpf(0.10, 0.75, t))
		ab = minf(ab + zieht_m * 0.5, s.lang)
	for i in schritte + 1:
		var weg := lerpf(ab, s.lang, float(i) / schritte)
		var p := _punkt(s, weg)
		if s.z == Z.FREI: # beide Enden heben sich ein wenig
			p.y += 0.7 * auf * (pow(maxf(0.0, 1.0 - weg / 1.8), 2.0) + pow(maxf(0.0, 1.0 - (s.lang - weg) / 1.8), 2.0))
		elif duese != Vector3.INF:
			p.y += 0.10 * sin(weg * 3.0 - s.uhr * 26.0) * exp(-(weg - ab) * 0.35)
		punkte.append(p)
		breit.append(BREIT * lerpf(0.9, 1.0, minf(1.0, weg - ab)))
	for i in punkte.size():
		var hin := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(0, i - 1)])
		var quer := hin.cross(Vector3.UP)
		quer = (quer if quer.length() > 0.01 else Vector3.RIGHT).normalized()
		var hoch := quer.cross(hin).normalized()
		var strich := i % 4 < 2
		for j: float in [-1.0, -0.82, -0.07, -0.07, 0.07, 0.07, 0.82, 1.0]:
			v.append(punkte[i] + quer * breit[i] * j - hoch * (0.06 if absf(j) == 1.0 else 0.0))
			n.append(hoch)
		for f: Color in [Color(0.55, 0.53, 0.5), Color(0.55, 0.53, 0.5), Color(0.10, 0.105, 0.13), Color(0.9, 0.86, 0.72) if strich else Color(0.10, 0.105, 0.13), Color(0.9, 0.86, 0.72) if strich else Color(0.10, 0.105, 0.13), Color(0.10, 0.105, 0.13), Color(0.55, 0.53, 0.5), Color(0.55, 0.53, 0.5)]:
			c.append(f)
		if i > 0:
			for j: int in [0, 1, 3, 5, 6]:
				var a := (i - 1) * 8 + j
				var b := a + 1
				idx.append_array(PackedInt32Array([a, b, a + 8, b, b + 8, a + 8]))
	s.netz.clear_surfaces()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	s.netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	for k in s.laternen.size():
		var weg := k * LATERNE_M + 1.0
		var p := s.bahn.sample_baked(weg)
		p.y = welt.gelaende.hoehe(p.x, p.z)
		var q := s.bahn.sample_baked(minf(weg + 0.3, s.lang)) - p
		var quer := Vector3(q.z, 0, -q.x).normalized()
		s.laternen[k].position = p + quer * (BREIT + 0.15)
		s.laternen[k].rotation.y = atan2(-quer.x, -quer.z)
		s.laternen[k].scale = Vector3.ONE * 2.0 * auf
