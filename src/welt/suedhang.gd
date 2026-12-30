class_name Suedhang
extends Node3D
## Die neue Kleinstadt oben am Südhang: winzig, frisch gestrichen, mit denselben Straßen wie unten. Was unten fehlt, steht hier.
## Steht im Spielstand für immer, auch wenn die Schicht längst wieder zu ist. Ein Fenster brennt immer.
## Dazu der Bahnhof der Achterbahn: Von hier fährt man ohne Halt bis zur tiefsten offenen Schicht.

const WINKEL := [-124.0, -55.0]         # Grad links und rechts der Blickrichtung
const R := [26.0, 46.5]
const GROSS := 0.47                    # halbe Breite eines Hauses
const TUER := 1.2                      # so weit vor dem Haus läuft die Straße
const BREIT := 0.5
const KASTEN := AABB(Vector3(-60, -20, -45), Vector3(80, 50, 100))
const WAECHST_S := 1.4
const BAHNHOF := Vector2(-9.0, 33.0)
const NAH := 3.0
const FAHRT_M_S := 24.0

var welt: Welt
var _haeuser: Array[MultiMesh] = []
var _sockel: MultiMesh                  # unter jedem Haus ein Steinsockel bis in die Haut
var _platz: Array = []                 # je Haus [Form, Nummer im Netz, Ort, Drehung, Straße, Reihenfolge]
var _da := PackedFloat32Array()        # je Haus gezeigte Größe
var _soll := PackedFloat32Array()
var _strassen: Array[MeshInstance3D] = []   # je Straße das Pflaster, sichtbar ab dem ersten Haus
var _licht: OmniLight3D
var _uhr := 0.0
var _plan := 0
var _bahnhof: Node3D
var _fahrt := -1.0
var _weg: Curve3D
var _nacht := -1.0

func aufbauen() -> void:
	name = "Suedhang"
	_neu()

static func platz_von(x: float, z: float) -> Vector2:
	var a := deg_to_rad(lerpf(WINKEL[0], WINKEL[1], clampf((x + 16.0) / 32.0, 0.0, 1.0)))
	var r := lerpf(R[0], R[1], clampf((z + 16.0) / 32.0, 0.0, 1.0))
	return Vector2(sin(a) * r, cos(a) * r)

func _neu() -> void:
	var plan: Array = Spiel.stand.groesster.get("suedhang_plan", [])
	if plan.is_empty() or plan.size() == _plan:
		return
	_plan = plan.size()
	for m in get_children():
		m.queue_free()
	_haeuser.clear()
	_platz.clear()
	_strassen.clear()
	var je := {}
	for k in plan.size():
		je[k % Stadtnetz.FORMEN] = int(je.get(k % Stadtnetz.FORMEN, 0)) + 1
	for f in Stadtnetz.FORMEN:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Stadtnetz.netz("HausFern%d" % f)
		mm.instance_count = int(je.get(f, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Stadtnetz.stoff()
		mi.custom_aabb = KASTEN
		add_child(mi)
		_haeuser.append(mm)
	_sockel = MultiMesh.new()
	_sockel.transform_format = MultiMesh.TRANSFORM_3D
	_sockel.use_colors = true
	_sockel.use_custom_data = true
	_sockel.mesh = _sockelnetz()
	_sockel.instance_count = plan.size()
	var so := MultiMeshInstance3D.new()
	so.multimesh = _sockel
	so.material_override = Stadtnetz.stoff()
	so.custom_aabb = KASTEN
	add_child(so)
	var nummer := {}
	_da.resize(plan.size())
	_soll.resize(plan.size())
	for k in plan.size():
		var f := k % Stadtnetz.FORMEN
		var nr := int(nummer.get(f, 0))
		nummer[f] = nr + 1
		var p := platz_von(plan[k][0], plan[k][1])
		var str := int(plan[k][3])
		var reihe := _platz.filter(func(q: Array) -> bool: return q[4] == str).size()
		var dreh := float(plan[k][2]) + atan2(p.x, p.y)
		var ecken := _ecken(p, dreh)
		_platz.append([f, nr, Vector3(p.x, ecken.y, p.y), dreh, str, reihe, ecken.x])
		_da[k] = 0.0
	_pflastern()
	_ziele()
	for k in _da.size(): # beim Laden steht schon alles
		_da[k] = _soll[k]
		_setzen(k)
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffc070")
	_licht.omni_range = 6.0
	add_child(_licht)

## Tiefste und höchste Stelle der Haut unter dem Haus, an seinen wirklichen Ecken: Es steht eben auf der hohen, der Sockel reicht bis unter die tiefe.
func _ecken(p: Vector2, dreh: float) -> Vector2:
	var tief := INF
	var hoch := -INF
	for x in 3:
		for z in 3:
			var e := Vector2(x - 1, z - 1).rotated(-dreh) * GROSS * 1.05
			var y := welt.gelaende.haut(p.x + e.x, p.y + e.y)
			tief = minf(tief, y)
			hoch = maxf(hoch, y)
	return Vector2(tief - 0.12, hoch + 0.02)

static func _sockelnetz() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(RockoPlatzhalter.kasten(1.0, 1.0, 1.0), 0, Transform3D.IDENTITY)
	var a := st.commit().surface_get_arrays(0)
	var farben := PackedColorArray()
	var uv := PackedVector2Array()
	for k in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		farben.append(Color(0.34, 0.29, 0.25, 0.6)) # Stein
		uv.append(Vector2.ZERO)
	a[Mesh.ARRAY_COLOR] = farben
	a[Mesh.ARRAY_TEX_UV2] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Dieselben Straßen wie unten, von Haustür zu Haustür
func _pflastern() -> void:
	var tueren := {}
	for q: Array in _platz:
		if not tueren.has(q[4]):
			var leer: Array[Vector2] = []
			tueren[q[4]] = leer
		(tueren[q[4]] as Array[Vector2]).append(Vector2(q[2].x, q[2].z) + Vector2(sin(q[3]), cos(q[3])) * TUER)
	for nr in tueren.size():
		var mi := MeshInstance3D.new()
		add_child(mi)
		_strassen.append(mi)
		if not tueren.has(nr):
			continue
		var reihe := Stadtstrassen.ordnen(tueren[nr])
		var bahn := Curve3D.new()
		for i in reihe.size():
			var hin := (reihe[mini(reihe.size() - 1, i + 1)] - reihe[maxi(0, i - 1)]) * 0.2
			bahn.add_point(Vector3(reihe[i].x, 0, reihe[i].y), -Vector3(hin.x, 0, hin.y), Vector3(hin.x, 0, hin.y))
		bahn.bake_interval = 0.3
		var lang := bahn.get_baked_length()
		var n := ceili(lang / 0.35)
		if n < 1:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n + 1:
			var p := bahn.sample_baked(lang * i / n)
			var hin := bahn.sample_baked(minf(lang, lang * i / n + 0.3)) - bahn.sample_baked(maxf(0.0, lang * i / n - 0.3))
			var quer := Vector3(hin.z, 0, -hin.x).normalized() * BREIT
			for j in 4: # Bordstein, Pflaster, Bordstein
				var o := p + quer * float([-1.0, -0.8, 0.8, 1.0][j])
				o.y = welt.gelaende.haut(o.x, o.z) + (0.06 if j in [0, 3] else 0.09)
				st.set_color(Color(0.62, 0.52, 0.38) if j in [0, 3] else Color(0.10, 0.13, 0.16))
				st.set_normal(Vector3.UP)
				st.add_vertex(o)
			if i > 0:
				for j in 3:
					var a := i * 4 - 4 + j
					for x: int in [a, a + 4, a + 1, a + 1, a + 4, a + 5]:
						st.add_index(x)
		mi.mesh = st.commit()
		mi.material_override = Stadtstrassen.asphalt()

func _ziele() -> void:
	var gebaut: Array = Spiel.stand.groesster.get("suedhang", [])
	var zahl := {}
	for q: Array in _platz:
		zahl[q[4]] = int(zahl.get(q[4], 0)) + 1
	for nr in _strassen.size():
		_strassen[nr].visible = nr < gebaut.size() and float(gebaut[nr]) > 0.0
	for k in _platz.size():
		var q: Array = _platz[k]
		var g := float(gebaut[q[4]]) if q[4] < gebaut.size() else 0.0
		_soll[k] = clampf(g * int(zahl[q[4]]) - q[5], 0.0, 1.0) # Haus für Haus die Straße entlang

func _setzen(k: int) -> void:
	var q: Array = _platz[k]
	var g := maxf(0.001, _da[k])
	var feder := 1.0 + 0.18 * sin(g * PI)
	var mm := _haeuser[q[0]]
	var h := GROSS * Stadtnetz.HOEHE
	mm.set_instance_transform(q[1], Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3(GROSS * 2.0 * feder, GROSS * 2.0 * g, GROSS * 2.0 * feder) if g > 0.01 else Vector3.ONE * 0.001), q[2] + Vector3.UP * (h * g - 0.05)))
	mm.set_instance_color(q[1], Color.WHITE)
	var steht: float = q[2].y
	var tief: float = q[6]
	_sockel.set_instance_transform(k, Transform3D(Basis(Vector3.UP, q[3]) * Basis.from_scale(Vector3(GROSS * 2.1, steht - tief, GROSS * 2.1) * (1.0 if g > 0.01 else 0.001)), Vector3(q[2].x, (steht + tief) * 0.5, q[2].z)))
	_sockel.set_instance_color(k, Color.WHITE)
	_sockel.set_instance_custom_data(k, Color(0, 0, 0, 0.5))
	mm.set_instance_custom_data(q[1], Color(0, 0, 1.0 if g > 0.95 and (k * 7) % 5 < 3 else 0.0, fmod(k * 0.618, 1.0)))

func gebaut() -> int:
	var n := 0
	for s in _soll:
		n += int(s >= 0.99)
	return n

func _process(dt: float) -> void:
	_uhr += dt
	if _uhr > 1.0:
		_uhr = 0.0
		_neu()
		if not _platz.is_empty():
			_ziele()
	if _platz.is_empty():
		return
	for k in _da.size():
		if absf(_da[k] - _soll[k]) > 0.001:
			_da[k] = move_toward(_da[k], _soll[k], dt / WAECHST_S)
			_setzen(k)
	# Das Fenster der Strickmilbe brennt immer
	_licht.visible = Spiel.stand.groesster.get("strickmilbe", false)
	if _licht.visible and not _platz.is_empty():
		_licht.position = (_platz[0][2] as Vector3) + Vector3(0, 1.0, 0) - Vector3(_platz[0][2].x, 0, _platz[0][2].z).normalized() * 1.2
		_licht.light_energy = 1.6 + 0.1 * sin(Time.get_ticks_msec() * 0.004)
	_bahnhof_schritt(dt)

# ---------- Bahnhof ----------

func _bahn() -> Achterbahn:
	var sw := welt.schichtwelt
	return sw.kleinstadt.bahn if sw and sw.kleinstadt and sw.kleinstadt.bahn._lang > Achterbahn.MIN_M else null

func nah(p: Vector3) -> bool:
	return _bahnhof != null and _bahnhof.visible and _fahrt < 0.0 and Vector2(p.x, p.z).distance_to(BAHNHOF) < NAH

func faehrt() -> bool:
	return _fahrt >= 0.0

func einsteigen() -> void:
	var o := Vector3(BAHNHOF.x, welt.gelaende.hoehe(BAHNHOF.x, BAHNHOF.y) + 1.0, BAHNHOF.y)
	var unten := welt.gelaende.hoehe(0.0, 9.0) + 6.0
	_weg = Curve3D.new()
	_weg.add_point(o, Vector3.ZERO, Vector3(1.0, 3.0, -4.0))
	_weg.add_point(Vector3(-5.0, o.y + 3.0, 21.0), Vector3(-1.0, 1.0, 4.0), Vector3(1.0, -1.0, -4.0))
	_weg.add_point(Vector3(-4.0, lerpf(o.y, unten, 0.35), 12.0), Vector3(-2.0, 5.0, 3.0), Vector3(2.0, -6.0, -2.0))
	_weg.add_point(Vector3(5.0, lerpf(o.y, unten, 0.75), 10.5), Vector3(-3.0, 5.0, 2.0), Vector3(2.0, -4.0, -2.0))
	_weg.add_point(Vector3(2.0, unten, 6.0), Vector3(3.0, 3.0, 2.0), Vector3.ZERO)
	_fahrt = 0.0
	welt.ich.gebunden = true
	Klang.spiele_flach("bahn_juhu")

func _bahnhof_schritt(dt: float) -> void:
	var da := _bahn() != null or _fahrt >= 0.0
	if _bahnhof == null:
		if not da:
			return
		_bahnhof = Node3D.new()
		add_child(_bahnhof)
		_bahnhof.position = Vector3(BAHNHOF.x, welt.gelaende.hoehe(BAHNHOF.x, BAHNHOF.y), BAHNHOF.y)
		var P := RockoPlatzhalter
		P.teil(_bahnhof, P.kasten(3.0, 0.3, 2.0), "Creme", Vector3(0, 0.1, 0))
		for s: float in [-1.3, 1.3]:
			P.teil(_bahnhof, P.rolle(0.07, 0.07, 2.4), "Petrol", Vector3(s, 1.4, 0.7))
		P.teil(_bahnhof, P.kasten(3.3, 0.14, 2.2), "Koralle", Vector3(0, 2.6, 0.1), Vector3(0.12, 0, 0))
		var w := Achterbahn.wagen()
		w.position = Vector3(0, 0.25, -1.5)
		w.rotation.y = PI * 0.5
		_bahnhof.add_child(w)
	_bahnhof.visible = da
	if _fahrt < 0.0:
		return
	_fahrt += dt * FAHRT_M_S * smoothstep(-6.0, 10.0, _fahrt)
	var ich := welt.ich
	ich.ort = _weg.sample_baked(_fahrt)
	Klang.schleife("bahn_faehrt", 1.0)
	if _fahrt >= _weg.get_baked_length():
		_fahrt = -1.0
		ich.gebunden = false
		ich.schleudern(Vector3(0, 1.0, -4.0))
