class_name Achterbahn
extends Node3D
## Eingesaugte Straßen wieder ausspucken: Mit der rechten Taste legt der Juckstreuer Schienen in die Luft, höchstens 160 m.
## Die Bahn führt der Gastgeber, gefahren wird auf dem eigenen Rechner.

const VOR_M := 3.6                     # so weit vor der Nase entsteht die nächste Schiene
const NAH := 3.2
const BREIT := 0.55
const MIN_M := 8.0
const MILBEN := 3                      # Fahrgäste, wenn gerade niemand fährt

var welt: Welt
var punkte := PackedVector3Array()
var gefahren := 0                      # nur zum Messen
var _kurve := Curve3D.new()
var _lang := 0.0
var _bild: MeshInstance3D
var _wagen: Node3D
var _stuetzen: MultiMesh
var _faehrt := -1.0                    # Meter auf der Bahn, unter 0 = zu Fuß
var _leer := 0.0                       # Fahrt der Milben
var _tempo := 0.0

func aufbauen(w: Welt, d: Array) -> void:
	welt = w
	name = "Achterbahn"
	_bild = MeshInstance3D.new()
	_bild.material_override = Stadtstrassen.asphalt()
	_bild.custom_aabb = AABB(Vector3(-20, -70, -20), Vector3(40, 60, 40))
	add_child(_bild)
	var mi := MultiMeshInstance3D.new()
	_stuetzen = MultiMesh.new()
	_stuetzen.transform_format = MultiMesh.TRANSFORM_3D
	_stuetzen.mesh = RockoPlatzhalter.rolle(0.09, 0.09, 1.0, 10)
	mi.multimesh = _stuetzen
	mi.material_override = Look.stoff("Petrol")
	mi.custom_aabb = _bild.custom_aabb
	add_child(mi)
	_wagen = wagen()
	add_child(_wagen)
	_wagen.visible = false
	for a: Array in d:
		punkte.append(Vector3(a[0], a[1], a[2]))
	_neu()

func packen() -> Array:
	return Array(punkte).map(func(p: Vector3) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])

## Zwei Sitze aus einer Seifenschale
static func wagen() -> Node3D:
	var P := RockoPlatzhalter
	if P.gibt_es("achterbahnwagen"):
		return Modelle.laden("achterbahnwagen")
	var n := Node3D.new()
	P.teil(n, P.kugel(1.0), "Koralle", Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(0.62, 0.30, 1.05))
	P.teil(n, P.kugel(1.0), "Creme", Vector3(0, 0.44, 0), Vector3.ZERO, Vector3(0.52, 0.22, 0.92))
	for z: float in [-0.35, 0.4]:
		P.teil(n, P.kasten(0.7, 0.5, 0.12), "Petrol", Vector3(0, 0.72, z + 0.2), Vector3(0.15, 0, 0))
	for k in 4:
		P.teil(n, P.rolle(0.16, 0.16, 0.12), "Messing", Vector3(-0.52 + 1.04 * (k % 2), 0.12, -0.6 + 1.2 * (k / 2)), Vector3(0, 0, PI * 0.5))
	return n

# ---------- Legen ----------

func legen(sp: Spieler) -> void:
	if faehrt() or sp.steuerung.rutschen:
		return
	var p := sp.auge() + sp.blick() * VOR_M
	p.y = maxf(p.y, welt.gelaende.hoehe(p.x, p.z) + 0.7)
	_wunsch.rpc_id(1, p)

@rpc("any_peer", "call_local", "reliable")
func _wunsch(p: Vector3) -> void:
	if not Spiel.bin_gastgeber() or not Spiel.frei("achterbahn") or not p.is_finite():
		return
	p = welt.gelaende.wand_weg(p, 1.2)
	var tr := []
	for t in welt.schichtwelt.trichter.liste:
		tr.append(Vector2(t.x, t.z))
	if Kleinstadt.schiene(Spiel.bal, punkte, p, tr):
		_schiene.rpc(punkte.size() - 1, punkte[-1])

@rpc("authority", "call_local", "reliable")
func _schiene(nr: int, p: Vector3) -> void:
	if nr >= punkte.size():
		punkte.append(p)
	Klang.spiele("laterne_plopp_%d" % (nr % 8), p)
	welt.effekte.zeigen("staub", p)
	_neu()

@rpc("any_peer", "call_local", "reliable")
func _abbauen() -> void:
	if faehrt():
		aussteigen()
	punkte.clear()
	_neu()
	Klang.spiele_flach("strasse_schluerf", 1.3, 0.6)

func _neu() -> void:
	_kurve.clear_points()
	for i in punkte.size():
		var hin := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(0, i - 1)]) * 0.18
		_kurve.add_point(punkte[i], -hin, hin)
	_kurve.bake_interval = 0.3
	_lang = _kurve.get_baked_length() if punkte.size() > 1 else 0.0
	_bild.visible = _lang > 0.5
	_stuetzen.instance_count = 0
	if _lang <= 0.5:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(2, ceili(_lang / 0.4))
	var e := 0
	for i in n + 1:
		var t := transform_bei(_lang * i / n)
		for q: Array in [[-BREIT, 0.0, Color(0.10, 0.105, 0.13)], [-0.07, 0.03, Color(0.9, 0.86, 0.72) if i % 5 < 3 else Color(0.10, 0.105, 0.13)], [0.07, 0.03, Color(0.9, 0.86, 0.72) if i % 5 < 3 else Color(0.10, 0.105, 0.13)], [BREIT, 0.0, Color(0.10, 0.105, 0.13)],
				[-BREIT - 0.05, 0.16, Color(0.62, 0.2, 0.12)], [-BREIT + 0.09, 0.16, Color(0.62, 0.2, 0.12)], [BREIT - 0.09, 0.16, Color(0.62, 0.2, 0.12)], [BREIT + 0.05, 0.16, Color(0.62, 0.2, 0.12)]]:
			st.set_color(q[2])
			st.set_normal(t.basis.y)
			st.add_vertex(t * Vector3(q[0], q[1], 0))
		if i > 0:
			for j: int in [0, 1, 2, 4, 6]:
				var a := e - 8 + j
				for x: int in [a, a + 1, a + 8, a + 1, a + 9, a + 8]:
					st.add_index(x)
		e += 8
	_bild.mesh = st.commit()
	var m := floori(_lang / 5.0) + 1
	_stuetzen.instance_count = m
	for k in m:
		var p := _kurve.sample_baked(minf(k * 5.0, _lang))
		var grund := -welt.schichtwelt.thema.tiefe
		var h := maxf(0.1, p.y - grund)
		_stuetzen.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(1, h, 1)), Vector3(p.x, grund + h * 0.5 - 0.1, p.z)))

func transform_bei(weg: float) -> Transform3D:
	var p := _kurve.sample_baked(clampf(weg, 0.0, _lang))
	var hin := _kurve.sample_baked(minf(weg + 0.3, _lang)) - _kurve.sample_baked(maxf(minf(weg, _lang) - 0.3, 0.0))
	hin = hin.normalized() if hin.length() > 0.01 else Vector3.FORWARD
	var oben := Vector3.UP if absf(hin.y) < 0.97 else Vector3.BACK
	return Transform3D(Basis.looking_at(hin, oben), p)

# ---------- Fahren ----------

func faehrt() -> bool:
	return _faehrt >= 0.0

func _am_start() -> bool:
	return _lang > MIN_M and welt.ich.ort.distance_to(punkte[0]) < NAH

func aufforderung() -> String:
	if faehrt():
		return "E: Aussteigen"
	if _am_start():
		return "E: Einsteigen  (mit Umschalt: Bahn abbauen)"
	if welt.ich.werkzeug in ["juckstreuer", "fingerfarben"] and welt.ich.steuerung.schiessen and Spiel.frei("achterbahn"):
		var rest := float(Kleinstadt.zahlen(Spiel.bal)["achterbahn"]["schienen_m"]) - Kleinstadt.bahn_lang(punkte)
		return "Noch %d m Schienen" % int(rest) if rest > 3.0 else "Die Bahn ist fertig. Einsteigen am Anfang!"
	return ""

func benutzen(neu: bool) -> bool:
	if not neu:
		return false
	if faehrt():
		aussteigen()
		return true
	if not _am_start() or welt.ich.gebunden or welt.ich.sitzt:
		return false
	if welt.ich.steuerung.rutschen:
		_abbauen.rpc()
	else:
		einsteigen()
	return true

func einsteigen() -> void:
	_faehrt = 0.0
	_tempo = 3.0
	welt.ich.gebunden = true
	gefahren += 1
	Klang.spiele_flach("bahn_juhu")

func aussteigen() -> void:
	var t := transform_bei(_faehrt)
	_faehrt = -1.0
	welt.ich.gebunden = false
	welt.ich.schleudern(-t.basis.z * minf(_tempo, 12.0) + Vector3.UP * 4.0)

func _process(dt: float) -> void:
	var soll := float(Kleinstadt.zahlen(Spiel.bal)["achterbahn"]["tempo_m_s"])
	if faehrt():
		_tempo = move_toward(_tempo, soll, dt * 14.0)
		_faehrt += _tempo * dt
		var t := transform_bei(_faehrt)
		var ich := welt.ich
		ich.ort = t.origin + t.basis.y * 0.35 - Vector3.UP * Spieler.AUGE * 0.35
		_wagen.visible = true
		_wagen.transform = t
		var vorn := -t.basis.z
		if ich.steuerung.dreh.length() < 0.002: # wer nicht selbst schaut, schaut nach vorn
			ich.gier = lerp_angle(ich.gier, atan2(-vorn.x, -vorn.z), 1.0 - exp(-dt * 4.0))
			ich.nick = lerpf(ich.nick, asin(clampf(vorn.y, -1.0, 1.0)) * 0.7, 1.0 - exp(-dt * 4.0))
		if _faehrt >= _lang:
			aussteigen()
	elif _lang > MIN_M: # die Milben haben Fahrkarten
		_leer = fmod(_leer + dt * soll * 0.35, _lang + 14.0)
		_wagen.visible = _leer < _lang
		_wagen.transform = transform_bei(_leer)
	else:
		_wagen.visible = false
	var nah := clampf(1.0 - welt.ich.ort.distance_to(_wagen.position) / 22.0, 0.0, 1.0) if _wagen.visible else 0.0
	Klang.schleife("bahn_faehrt", (1.0 if faehrt() else 0.45) * nah, 0.7 + 0.5 * _tempo / soll if faehrt() else 0.8)

func _exit_tree() -> void:
	if faehrt():
		welt.ich.gebunden = false
		_faehrt = -1.0
	Klang.schleife("bahn_faehrt", 0.0)
