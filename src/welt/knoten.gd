class_name Knoten
extends Node3D
## Der Große Knoten in der Mitte: das Ende der Schicht. Drei Fadenenden lösen, dann rollt er los und bricht durch.

const RADIUS := 4.4
const ZIEHEN_S := 4.0
const ROLLEN_S := 6.4
const ENDEN := [0.62, 2.72, 4.7]  # Winkel der drei Fadenenden
const ENDE_R := 12.0
const STOFFE := ["Overall", "Senf", "OverallPetrol"]
const LEUCHTEN := [Color("ff7a4a"), Color("ffc24a"), Color("5fe0ea")]

var welt: Welt
var zieher: Dictionary = {}       # Ende -> [Spieler, Restzeit]
var zug: Array[float] = [0.0, 0.0, 0.0]
var geloest: Array[bool] = [false, false, false]
var _ball: Node3D
var _faeden: Array[Node3D] = []
var _lichter: Array[OmniLight3D] = []
var _knubbel: Array[MeshInstance3D] = []
var _y := 0.0
var _roll := -1.0
var _uhr := 0.0
var _stoss := false
var _bereit_vorher := false

func aufbauen(gesichert: Array) -> void:
	for k in mini(3, gesichert.size()):
		geloest[k] = bool(gesichert[k])
	_ball = Modelle.laden("grosser_knoten")
	if _ball == null:
		_ball = Node3D.new()
		for k in 3:
			var mi := MeshInstance3D.new()
			mi.mesh = _wicklung(k)
			mi.material_override = Look.stoff(STOFFE[k])
			_ball.add_child(mi)
	add_child(_ball)
	for k in 3:
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.55; s.height = 1.1
		m.mesh = s
		var g := StandardMaterial3D.new()
		g.albedo_color = LEUCHTEN[k]
		g.emission_enabled = true
		g.emission = LEUCHTEN[k]
		g.emission_energy_multiplier = 0.0
		g.roughness = 0.9
		m.material_override = g
		_knubbel.append(m)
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

## Ein dicker Faden, mehrmals um die Kugel gewickelt.
func _wicklung(k: int) -> ArrayMesh:
	var z := RandomNumberGenerator.new()
	z.seed = 11 + k * 5
	var p := PackedVector3Array()
	var achse := Basis.from_euler(Vector3(k * 1.1, k * 2.0, 0.4))
	var n := 420
	for i in n:
		var t := float(i) / (n - 1)
		var a := t * TAU * 9.0
		var kipp := t * TAU * 1.0 + k
		var d := Vector3(cos(a), sin(a) * cos(kipp * 1.7), sin(a) * sin(kipp * 1.7))
		p.append(achse * d.normalized() * (RADIUS - 0.55 + 0.32 * sin(t * 37.0 + k * 2.0)))
	return schlauch(p, 0.46, 10)

## Ein runder Faden entlang von Punkten.
static func schlauch(p: PackedVector3Array, dick: float, seiten: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quer := Vector3.UP
	for i in p.size():
		var vorn := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		quer = (quer - vorn * quer.dot(vorn)).normalized()
		if quer.length_squared() < 0.5:
			quer = vorn.cross(Vector3.RIGHT).normalized()
		var hoch := vorn.cross(quer)
		for s in seiten + 1:
			var a := s * TAU / seiten
			var nrm := quer * cos(a) + hoch * sin(a)
			st.set_normal(nrm)
			st.set_uv(Vector2(float(s) / seiten, i * 0.2))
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
		if not geloest[k] and ort.distance_to(ende_ort(k)) < 4.5:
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
		(_knubbel[k].material_override as StandardMaterial3D).emission_energy_multiplier = 2.6 * glimmen
		_lichter[k].light_energy = 3.5 * glimmen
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
