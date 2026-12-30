class_name Knoten
extends Node3D
## Der Große Knoten in der Mitte: das Ende der Schicht. Drei Fadenenden lösen, dann rollt er los und bricht durch.

const RADIUS := 4.4
const FERN := 45.0
const ZIEHEN_S := 4.0
const ROLLEN_S := 6.4
const ENDEN := [1.3, 2.9, 4.7]  # Winkel der drei Fadenenden
const ENDE_R := 9.5
const STOFFE := ["GarnRot", "GarnCreme", "GarnPetrol"]
const LEUCHTEN := [Color("ff7a4a"), Color("ffc24a"), Color("5fe0ea")]

var welt: Welt
var zieher: Dictionary = {}       # Ende -> [Spieler, Restzeit]
var zug: Array[float] = [0.0, 0.0, 0.0]
var geloest: Array[bool] = [false, false, false]
var _ball: Node3D
var _faeden: Array[Node3D] = []
var _lichter: Array[OmniLight3D] = []
var _straenge: Array[MeshInstance3D] = []
var _strang_uhr: Array[float] = [0.0, 0.3, 0.6]
var _y := 0.0
var _roll := -1.0
var _uhr := 0.0
var _stoss := false
var _bereit_vorher := false

func aufbauen(gesichert: Array) -> void:
	for k in mini(3, gesichert.size()):
		geloest[k] = bool(gesichert[k])
	_ball = Modelle.laden("grosser_knoten")
	for n in _ball.find_children("*", "MeshInstance3D", true, false): # weit weg genügt das einfache Netz
		if n.name == "KnotenFern":
			(n as MeshInstance3D).visibility_range_begin = FERN
		else:
			(n as MeshInstance3D).visibility_range_end = FERN
	add_child(_ball)
	for k in 3:
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = schlauch(_knaeuel(k), 0.13, 8)
		m.material_override = Look.stoff(STOFFE[k])
		var f := MeshInstance3D.new()
		f.material_override = m.material_override
		add_child(f)
		_straenge.append(f)
		var l := OmniLight3D.new()
		l.light_color = LEUCHTEN[k]
		l.omni_range = 9.0
		l.light_energy = 0.0
		l.position.y = 1.2
		n.add_child(m)
		n.add_child(l)
		add_child(n)
		_faeden.append(n)
		_lichter.append(l)
	_y = _soll()
	if Spiel.stand.unten_offen():
		visible = false
	set_process(visible)

## Das lose Ende: ein kleines aufgewickeltes Fadenknäuel, gut zu greifen.
func _knaeuel(k: int) -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in 150:
		var t := i / 149.0
		var a := t * TAU * 8.0
		var kipp := t * TAU * 1.7 + k
		p.append(Vector3(cos(a), sin(a) * cos(kipp), sin(a) * sin(kipp)) * (0.42 + 0.1 * sin(t * 31.0)) + Vector3.UP * 0.3)
	return p

## Der Faden vom Knoten über die Fusseln bis zu seinem Ende. Straff, sobald jemand zieht.
func _strang_legen(k: int, ende: Vector3, straff: float) -> void:
	var von: Vector3 = (_ball.find_child("Ende_%d" % (k + 1), true, false) as Node3D).global_position
	var p := PackedVector3Array()
	for i in 26:
		var t := i / 25.0
		var q := von.lerp(ende, t)
		var quer := (ende - von).cross(Vector3.UP).normalized()
		q += quer * sin(t * PI) * sin(t * 9.0 + k) * 1.1 * (1.0 - straff)
		var boden := welt.gelaende.hoehe(q.x, q.z) + welt.gelaende.versatz(q.x, q.z) + 0.45
		q.y = lerpf(maxf(boden, lerpf(q.y, boden, sin(t * PI))), q.y + sin(_uhr * 60.0 + t * 20.0) * 0.05 * sin(t * PI), straff)
		p.append(q)
	_straenge[k].mesh = schlauch(p, 0.17, 8)

## Ein runder Faden entlang von Punkten.
static func schlauch(p: PackedVector3Array, dick: float, seiten: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quer := Vector3.UP
	var lang := 0.0
	st.set_color(Color(1, 1, 0.5))
	for i in p.size():
		lang += p[i].distance_to(p[i - 1]) if i > 0 else 0.0
		var vorn := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		quer = (quer - vorn * quer.dot(vorn)).normalized()
		if quer.length_squared() < 0.5:
			quer = vorn.cross(Vector3.RIGHT).normalized()
		var hoch := vorn.cross(quer)
		for s in seiten + 1:
			var a := s * TAU / seiten
			var nrm := quer * cos(a) + hoch * sin(a)
			st.set_normal(nrm)
			st.set_uv(Vector2(lang, float(s) / seiten + lang * 0.7)) # Meter entlang, Umfang mit der Drehung
			st.add_vertex(p[i] + nrm * dick)
	for i in p.size() - 1:
		for s in seiten:
			var q := i * (seiten + 1) + s
			for e: int in [q, q + 1, q + seiten + 1, q + 1, q + seiten + 2, q + seiten + 1]:
				st.add_index(e)
	return st.commit()

func _soll() -> float:
	return welt.gelaende.hoehe(0, 0) + RADIUS * 0.72

func ende_ort(k: int) -> Vector3:
	var x := sin(ENDEN[k]) * ENDE_R
	var z := cos(ENDEN[k]) * ENDE_R
	return Vector3(x, welt.gelaende.hoehe(x, z) + 0.4, z)

## Welches Fadenende ist zum Greifen nah? -1 = keins
func ende_nah(ort: Vector3) -> int:
	if not Spiel.ist_bereit() or _roll >= 0.0:
		return -1
	for k in 3:
		var o := ende_ort(k) - ort # am Hang liegt das Ende oft höher als man selbst
		if not geloest[k] and Vector2(o.x, o.z).length() < 4.0 and absf(o.y) < 8.0:
			return k
	return -1

func los(k: int) -> void:
	geloest[k] = true
	Klang.spiele("faden_los", ende_ort(k))
	welt.effekte.zeigen("funken", ende_ort(k))
	welt.ich.wackeln(0.5)
	var offen := geloest.count(false)
	welt.hinweis.emit("Noch %d Fadenende%s!" % [offen, "n" if offen > 1 else ""] if offen > 0 else "Der Knoten bewegt sich. Weg da!")

func rollen() -> void:
	_roll = 0.0
	Klang.schleife("ziehen", 0.0)
	Klang.spiele_flach("knoten_rollt")

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if not visible or p.y > _y + RADIUS * 0.8:
		return p
	return welt._raus(p, _ball.position.x, _ball.position.z, RADIUS * 0.92 + r)

func _process(dt: float) -> void:
	_uhr += dt
	if _roll >= 0.0:
		_rollen(dt)
		return
	_y = lerpf(_y, _soll(), 1.0 - exp(-dt * 2.0))
	var bereit := Spiel.ist_bereit()
	if bereit and not _bereit_vorher:
		welt.hinweis.emit("Der Große Knoten ist locker! Zieht an den drei leuchtenden Fadenenden.")
	_bereit_vorher = bereit
	var ruck := 0.0
	for k in 3:
		var o := ende_ort(k)
		var da := bereit and not geloest[k]
		if zieher.has(k):
			zieher[k][1] -= dt
			var s: Spieler = welt.spieler.get(zieher[k][0])
			if zieher[k][1] <= 0.0 or s == null:
				zieher.erase(k)
			else:
				zug[k] += dt / ZIEHEN_S
				o = o.lerp(s.muendung()["ort"], 0.8)
				ruck = maxf(ruck, zug[k])
				if zug[k] >= 1.0 and not geloest[k] and Spiel.bin_gastgeber():
					welt.schichtwelt.faden_los.rpc(k)
					if geloest.count(false) == 0:
						welt.schichtwelt.knoten_rollt.rpc()
		else:
			zug[k] = maxf(0.0, zug[k] - dt * 0.25)
		_faeden[k].visible = not geloest[k]
		_faeden[k].position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
		var glimmen := (0.6 + 0.4 * sin(_uhr * 4.0 + k * 2.0)) if da else 0.0
		_straenge[k].visible = not geloest[k]
		_strang_uhr[k] -= dt
		if not geloest[k] and (zieher.has(k) or _strang_uhr[k] <= 0.0):
			_strang_uhr[k] = 1.0
			_strang_legen(k, _faeden[k].position, clampf(zug[k] * 5.0, 0.0, 1.0) if zieher.has(k) else 0.0)
		_lichter[k].light_energy = 3.5 * glimmen
	if _roll >= 0.0: # eben riss der letzte Faden
		return
	Klang.schleife("ziehen", ruck * 0.9, 0.6 + ruck * 0.8)
	_ball.position = Vector3(sin(_uhr * 55.0) * 0.05 * ruck, _y + welt.gelaende.versatz(0, 0), cos(_uhr * 49.0) * 0.05 * ruck)

## Erst langsam, dann immer schneller im Kreis, Knall gegen die Wand, Sprung in die Mitte, durch den Boden.
func _rollen(dt: float) -> void:
	var vorher := _roll
	_roll += dt
	var t := _roll
	var alt := _ball.position
	var p: Vector3
	var b := 0.0
	if t < 4.2:
		var r := 13.0 * smoothstep(0.4, 3.6, t)
		var w := 0.62 + pow(t, 2.3) * 0.42
		p = Vector3(sin(w) * r, 0, cos(w) * r)
		p.y = welt.gelaende.hoehe(p.x, p.z) + RADIUS * 0.8
		b = t / 4.2
		if randf() < dt * 14.0:
			welt.effekte.zeigen("flusen", p - Vector3.UP * 2.0)
			welt.effekte.zeigen("staub", p - Vector3.UP * 3.0)
		welt.schichtwelt.masse.lockern(p.x, p.z, 4.5, 0.4)
	else:
		if not _stoss:
			_stoss = true
			Klang.spiele_flach("knoten_wand")
			welt.ich.wackeln(1.2)
		var f := clampf((t - 4.2) / 1.5, 0.0, 1.0)
		var w := 0.62 + pow(4.2, 2.3) * 0.42
		var r := 13.0 * (1.0 - f)
		p = Vector3(sin(w) * r, 0, cos(w) * r)
		p.y = lerpf(welt.gelaende.hoehe(sin(w) * 13.0, cos(w) * 13.0) + RADIUS * 0.8, welt.gelaende.hoehe(0, 0), f) + sin(f * PI) * 11.0
		b = 1.0
		if vorher - 4.2 < 1.5 and t - 4.2 >= 1.5:
			_durchbrechen()
		if t > 5.7:
			p.y = welt.gelaende.haut(0, 0) - (t - 5.7) * 30.0
	var weg := p - alt
	_ball.position = p + Vector3.UP * welt.gelaende.versatz(p.x, p.z)
	if weg.length() > 0.001:
		var achse := Vector3(weg.z, 0, -weg.x)
		if achse.length() > 0.0001:
			_ball.rotate(achse.normalized(), weg.length() / RADIUS)
	welt.ich.wackeln(0.2 + 0.5 * b)
	if t > ROLLEN_S:
		visible = false
		set_process(false)

func _durchbrechen() -> void:
	Klang.spiele_flach("knoten_bricht")
	welt.ich.wackeln(1.8)
	var m := welt.schichtwelt.masse
	m.nehmen(0, 0, 900.0, 6.5)
	m.lockern(0, 0, 19.0, 5.0)
	for k in 6:
		welt.effekte.zeigen("staub", Vector3(randf_range(-6, 6), m.hoehe(0, 0) + 2.0, randf_range(-6, 6)))
	if Spiel.bin_gastgeber():
		welt.durchbruch()

func packen() -> Array:
	return geloest
