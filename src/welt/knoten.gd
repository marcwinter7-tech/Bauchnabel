class_name Knoten
extends Node3D
## Der Große Knoten in der Mitte: das Ende der Schicht. An drei Fadenenden ziehen: Er neigt sich, dehnt sich und wickelt sich ein Stück ab.
## Dann nimmt er Schwung, rollt die Wand entlang, prallt ab, springt in die Mitte und bricht durch.

const RADIUS := 4.4
const FERN := 45.0
const ZIEHEN_S := 4.0
const RUCKE := 4                # so oft setzt man beim Ziehen neu an
const ENDEN := [1.3, 2.9, 4.7]  # Winkel der drei Fadenenden
const ENDE_R := 9.5
const STOFFE := ["GarnRot", "GarnCreme", "GarnPetrol"]
const LEUCHTEN := [Color("ff7a4a"), Color("ffc24a"), Color("5fe0ea")]
const WICKEL_S := 1.35          # so lange wickelt sich ein gelöster Faden ab
const WICKEL_BIS := 0.8        # so viel von ihm bleibt auf dem Knäuel
const SCHNAPPT_S := 0.4         # danach peitscht das lose Ende zur Hand
# Ablauf des Rollens in Sekunden
const HOLT_AUS := 0.75
const PRALLT := 4.2
const KLEBT := 0.16             # so lange drückt er sich an der Wand platt
const LANDET := 5.5
const BRICHT := 5.75
const HOCH := 9.5

var welt: Welt
var zieher: Dictionary = {}       # Ende -> [Spieler, Restzeit]
var zug: Array[float] = [0.0, 0.0, 0.0]
var geloest: Array[bool] = [false, false, false]
var _ball: Node3D
var _griffe: Array[Node3D] = []
var _griff_ort: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _lichter: Array[OmniLight3D] = []
var _seile: Array[Wollseil] = []
var _wickler: Array[Wickler] = []
var _wickelt: Array[float] = [-1.0, -1.0, -1.0]
var _hand: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _y := 0.0
var _roll := -1.0
var _wartet := 0.0
var _uhr := 0.0
var _ruhe_uhr := 0.0
var _bereit_vorher := false
var _netze_nah: Array[MeshInstance3D] = []
# Bewegung des Knäuels: jede Größe hängt an einer Feder, darum schwingt alles nach
var _rot := Basis()
var _lage := Feder.new(95.0, 7.0)
var _dehnung := Feder.new(150.0, 8.0)   # Richtung und Stärke, in die er sich streckt
var _kippen := Feder.new(80.0, 6.5)     # Drehachse mal Winkel
var _druck := Feder.new(260.0, 11.0)    # x = wie platt
var _druckachse := Vector3.UP
var _hub := Feder.new(170.0, 12.0)      # Höhe beim Rollen

## Ein Faden auf dem Knäuel, der sich von seinem Ende her abwickeln lässt.
class Wickler:
	var netz: MeshInstance3D
	var voll := 0.0                 # Meter
	var steht := 0.0
	var _arrays: Array
	var _stoff: Material
	var _dreiecke := PackedInt32Array()
	var _bis := PackedFloat32Array()  # je Dreieck: bei welchem Meter es liegt
	var _wo := PackedFloat32Array()
	var _mitten := PackedVector3Array()

	func _init(mi: MeshInstance3D) -> void:
		netz = mi
		_arrays = mi.mesh.surface_get_arrays(0)
		_stoff = mi.get_active_material(0)
		var uv: PackedVector2Array = _arrays[Mesh.ARRAY_TEX_UV]
		var v: PackedVector3Array = _arrays[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = _arrays[Mesh.ARRAY_INDEX]
		var ringe: Dictionary = {}
		for i in v.size():
			var m := roundi(uv[i].x * 50.0)
			var r: Array = ringe.get_or_add(m, [Vector3.ZERO, 0])
			r[0] += v[i]
			r[1] += 1
		var ms := ringe.keys()
		ms.sort()
		for m: int in ms:
			if ringe[m][1] >= 6: # die Deckel zählen nicht
				_wo.append(m / 50.0)
				_mitten.append(ringe[m][0] / ringe[m][1])
		var reihe: Array = []
		for d in ix.size() / 3:
			reihe.append([maxf(uv[ix[d * 3]].x, maxf(uv[ix[d * 3 + 1]].x, uv[ix[d * 3 + 2]].x)), d])
		reihe.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for e: Array in reihe:
			_bis.append(e[0])
			for q in 3:
				_dreiecke.append(ix[int(e[1]) * 3 + q])
		voll = _wo[-1] - 2.6 # das abstehende Ende mit der Kappe gehört zum losen Faden
		kuerzen(voll)

	func kuerzen(meter: float) -> void:
		steht = meter
		var n := _bis.bsearch(meter)
		var a := _arrays.duplicate()
		a[Mesh.ARRAY_INDEX] = _dreiecke.slice(0, maxi(1, n) * 3)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, _stoff)
		netz.mesh = m
		netz.set_surface_override_material(0, _stoff)

	func ort(meter: float) -> Vector3:
		var i := clampi(_wo.bsearch(meter), 1, _wo.size() - 1)
		return _mitten[i - 1].lerp(_mitten[i], clampf(inverse_lerp(_wo[i - 1], _wo[i], meter), 0.0, 1.0))

func aufbauen(gesichert: Array) -> void:
	for k in mini(3, gesichert.size()):
		geloest[k] = bool(gesichert[k])
	_ball = Modelle.laden("grosser_knoten")
	for n in _ball.find_children("*", "MeshInstance3D", true, false): # weit weg genügt das einfache Netz
		if n.name == "KnotenFern":
			(n as MeshInstance3D).visibility_range_begin = FERN
		else:
			(n as MeshInstance3D).visibility_range_end = FERN
			_netze_nah.append(n)
	var innen := Node3D.new() # eine zweite Lage Garn: Beim Abwickeln schaut Wolle durch, kein glatter Kern
	innen.name = "Innen"
	for k in 3:
		var f := _ball.find_child("Faden_%d" % (k + 1), true, false) as MeshInstance3D
		var m := MeshInstance3D.new()
		var garn := ArrayMesh.new() # nur der Faden, ohne Quaste
		garn.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f.mesh.surface_get_arrays(0))
		m.mesh = garn
		m.transform = f.transform
		m.visibility_range_end = FERN
		m.material_override = f.get_surface_override_material(0)
		innen.add_child(m)
	innen.scale = Vector3.ONE * 0.9
	innen.rotation = Vector3(1.9, 0.8, 0.4)
	_ball.add_child(innen)
	add_child(_ball)
	_y = _soll()
	_ball_setzen(Vector3(0, _y, 0))
	for k in 3:
		_wickler.append(Wickler.new(_ball.find_child("Faden_%d" % (k + 1), true, false)))
		if geloest[k]:
			_wickler[k].kuerzen(_wickler[k].voll * WICKEL_BIS)
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = schlauch(_knaeuel(k), 0.13, 8)
		m.material_override = Look.stoff(STOFFE[k])
		var f := Wollseil.new()
		f.material_override = m.material_override
		add_child(f)
		_griff_ort[k] = ende_ort(k)
		f.anlegen(welt.gelaende, _austritt(k, _griff_ort[k]), _griff_ort[k], 24, 0.9)
		_seile.append(f)
		if not geloest[k]:
			for i in 40:
				f.schritt(1.0 / 60.0, _austritt(k, _griff_ort[k]), _griff_ort[k], _locker(k), 0.9)
			f.zeichnen()
		var l := OmniLight3D.new()
		l.light_color = LEUCHTEN[k]
		l.omni_range = 9.0
		l.light_energy = 0.0
		l.position.y = 1.2
		n.add_child(m)
		n.add_child(l)
		add_child(n)
		_griffe.append(n)
		_lichter.append(l)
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

## Hier kommt der Faden zwischen den Windungen heraus: auf der Seite, zu der er zeigt, etwas über der Mitte.
func _austritt(_k: int, wohin: Vector3) -> Vector3:
	return _ball.transform * (_ball.transform.basis.inverse() * _richtung(wohin) * (RADIUS * 0.9))

func _richtung(wohin: Vector3) -> Vector3:
	var d := wohin - _ball.position
	return Vector3(d.x, 0.0, d.z).normalized().slerp(Vector3.UP, 0.12)

func _locker(k: int) -> float:
	return (_griff_ort[k] - _austritt(k, _griff_ort[k])).length() * 1.16

## Ein runder Faden entlang von Punkten.
static func schlauch(p: PackedVector3Array, dick: float, seiten: int, lauf := 0.0) -> ArrayMesh:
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
			st.set_uv(Vector2(lang + lauf, float(s) / seiten + lang * 0.7)) # Meter entlang, Umfang mit der Drehung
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

## Der Faden ist frei: Der Knoten schnellt zurück und wickelt sich zur Hand hin ab.
func los(k: int) -> void:
	geloest[k] = true
	_wickelt[k] = 0.0
	var hin := _richtung(_griff_ort[k])
	_dehnung.stoss(hin * 3.4)
	_kippen.stoss(-Vector3.UP.cross(hin) * 2.2)
	Klang.spiele("faden_los", ende_ort(k))
	welt.effekte.zeigen("funken", ende_ort(k))
	welt.effekte.zeigen("flusen", _ball.position + hin * RADIUS)
	welt.ich.wackeln(0.5)
	var offen := geloest.count(false)
	welt.hinweis.emit("Noch %d Fadenende%s!" % [offen, "n" if offen > 1 else ""] if offen > 0 else "Der Knoten bewegt sich. Weg da!")

func rollen() -> void:
	if _roll >= 0.0:
		return
	_roll = 0.0
	_wartet = WICKEL_S * 0.8 if _wickelt.any(func(w: float) -> bool: return w >= 0.0) else 0.0
	Klang.schleife("ziehen", 0.0)
	for k in 3:
		_lichter[k].light_energy = 0.0
		_griffe[k].visible = false
		if _wickelt[k] < 0.0:
			_seile[k].visible = false
			_wickler[k].kuerzen(_wickler[k].voll * WICKEL_BIS)
	if _wartet <= 0.0:
		_anrollen()

func _anrollen() -> void:
	Klang.spiele_flach("knoten_rollt")
	_hub.x = _ball.position - Vector3.UP * welt.gelaende.versatz(_ball.position.x, _ball.position.z)
	_hub.v = Vector3.ZERO
	for k in 3: # die Stummel flattern beim Rollen hinterher
		var o := _ball.transform * (_wickler[k].ort(_wickler[k].steht))
		_seile[k].anlegen(welt.gelaende, o, o + (o - _ball.position).normalized() * 3.0, 10)
		_seile[k].visible = true
		_seile[k].lauf = 0.0
		_wickelt[k] = -1.0

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if not visible or p.y > _y + RADIUS * 0.8:
		return p
	return welt._raus(p, _ball.position.x, _ball.position.z, RADIUS * 0.92 + r)

## Streckt in Richtung v um dessen Länge, quer dazu wird es dünner: Das Volumen bleibt gleich.
static func strecken(v: Vector3) -> Basis:
	var s := v.length()
	return entlang(v / s, 1.0 + s) if s > 0.001 else Basis()

static func entlang(u: Vector3, a: float) -> Basis:
	var q := 1.0 / sqrt(maxf(a, 0.2))
	return Basis(Vector3.RIGHT * q + u * u.x * (a - q), Vector3.UP * q + u * u.y * (a - q), Vector3.BACK * q + u * u.z * (a - q))

func _ball_setzen(ort: Vector3) -> void:
	var kipp := _kippen.x
	var b := entlang(_druckachse, clampf(1.0 - _druck.x.x, 0.5, 1.4)) * strecken(_dehnung.x.limit_length(0.6))
	if kipp.length() > 0.0005:
		b = b * Basis(kipp.normalized(), kipp.length())
	var klein := 1.0
	for k in 3:
		if k < _wickler.size():
			klein -= 0.025 * inverse_lerp(1.0, WICKEL_BIS, _wickler[k].steht / _wickler[k].voll)
	_ball.transform = Transform3D(b * _rot.scaled(Vector3.ONE * klein), ort)

## Wie fest gerade gezogen wird: ansetzen, reißen, kurz nachgeben, wieder ansetzen
static func ruck(z: float) -> float:
	var f := fposmod(z * RUCKE, 1.0)
	return smoothstep(0.0, 0.3, f) * (1.0 - 0.6 * smoothstep(0.45, 1.0, f)) * (0.45 + 0.55 * z)

func _process(dt: float) -> void:
	_uhr += dt
	if _roll >= 0.0 and _wartet <= 0.0:
		_rollen(dt)
		return
	if _roll >= 0.0:
		_wartet -= dt
		if _wartet <= 0.0:
			_anrollen()
	_y = lerpf(_y, _soll(), 1.0 - exp(-dt * 2.0))
	var bereit := Spiel.ist_bereit()
	var alle_los := geloest.count(false) == 0
	if bereit and not _bereit_vorher:
		welt.hinweis.emit("Der Knoten bewegt sich. Weg da!" if alle_los else "Der Große Knoten ist locker! Zieht an den drei leuchtenden Fadenenden.")
	_bereit_vorher = bereit
	if bereit and alle_los and _roll < 0.0 and _uhr > 1.5 and Spiel.bin_gastgeber(): # gespeichert, als er schon losrollte
		welt.schichtwelt.knoten_rollt.rpc()
		return
	var fest := 0.0
	var hin := Vector3.ZERO
	var achse := Vector3.ZERO
	_ruhe_uhr -= dt
	var setzen := _ruhe_uhr <= 0.0
	if setzen:
		_ruhe_uhr = 0.3
	for k in 3:
		if _wickelt[k] >= 0.0:
			_abwickeln(k, dt)
			continue
		if geloest[k]:
			_griffe[k].visible = false
			_seile[k].visible = false
			continue
		var ziel := ende_ort(k)
		var zieht := false
		if zieher.has(k):
			zieher[k][1] -= dt
			var s: Spieler = welt.spieler.get(zieher[k][0])
			if zieher[k][1] <= 0.0 or s == null:
				zieher.erase(k)
			else:
				zieht = true
				var vorher := zug[k]
				zug[k] += dt / ZIEHEN_S
				var m := s.muendung()
				_hand[k] = m["ort"]
				ziel = (m["ort"] as Vector3) + (m["richtung"] as Vector3) * 0.35 - Vector3.UP * 0.2
				var r := ruck(zug[k])
				fest = maxf(fest, r)
				var d := _richtung(ziel)
				hin += d * r
				achse += Vector3.UP.cross(d).normalized() * r
				if int(vorher * RUCKE) != int(zug[k] * RUCKE) or vorher == 0.0: # neu angesetzt
					_seile[k].zupfen(Vector3(randf_range(-1, 1), 1.4, randf_range(-1, 1)) * 0.06)
					_dehnung.stoss(d * 1.2)
					s.wackeln(0.35 + 0.4 * zug[k])
				if zug[k] >= 1.0 and Spiel.bin_gastgeber():
					welt.schichtwelt.faden_los.rpc(k)
					if geloest.count(false) == 0:
						welt.schichtwelt.knoten_rollt.rpc()
						return
					continue
		else:
			zug[k] = maxf(0.0, zug[k] - dt * 0.25)
		# der Griff fliegt zur Hand und fällt wieder hin, wenn man loslässt
		_griff_ort[k] = _griff_ort[k].lerp(ziel, 1.0 - exp(-dt * (16.0 if zieht else 7.0)))
		_griffe[k].scale = Vector3.ONE * lerpf(_griffe[k].scale.x, 0.55 if zieht else 1.0, 1.0 - exp(-dt * 10.0))
		var unruhig := zieht or _griff_ort[k].distance_to(ziel) > 0.05 or _lage.v.length() > 0.05
		if unruhig or setzen:
			var von := _austritt(k, _griff_ort[k]) - Vector3.UP * welt.gelaende.versatz(0, 0)
			var gerade := von.distance_to(_griff_ort[k])
			_seile[k].schritt(dt if unruhig else 0.05, von, _griff_ort[k], lerpf(gerade * 1.16, gerade * 0.98, minf(1.0, ruck(zug[k]) * 2.2)) if zieht else gerade * 1.16, 0.985 if unruhig else 0.9)
			_seile[k].zeichnen()
		_seile[k].atmen()
		var o := _griff_ort[k]
		_griffe[k].position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
		_lichter[k].light_energy = 3.5 * (0.6 + 0.4 * sin(_uhr * 4.0 + k * 2.0)) * (0.3 if zieht else 1.0) if bereit else 0.0
	_lage.ziel = hin * 1.25
	_dehnung.ziel = hin * 0.2
	_kippen.ziel = achse * 0.2
	_lage.schritt(dt)
	_dehnung.schritt(dt)
	_kippen.schritt(dt)
	_druck.schritt(dt)
	if _roll < 0.0:
		Klang.schleife("ziehen", fest * 0.9, 0.6 + fest * 0.8)
	_ball_setzen(_lage.x + Vector3.UP * (_y + welt.gelaende.versatz(0, 0)))

## Der Faden läuft zur Hand, und der Knoten dreht sich genau so, dass die Stelle, an der er abläuft, zum Spieler zeigt.
func _abwickeln(k: int, dt: float) -> void:
	_wickelt[k] += dt
	var w := _wickler[k]
	var t := _wickelt[k] / WICKEL_S
	var hand := _hand[k]
	for s: Spieler in welt.spieler.values(): # die Hand bewegt sich weiter
		if s.muendung()["ort"].distance_to(hand) < 3.0:
			hand = s.muendung()["ort"]
	_hand[k] = hand
	_griffe[k].visible = t < 0.3
	_griffe[k].scale = Vector3.ONE * maxf(0.02, 0.55 * (1.0 - t / 0.3)) # verschwindet im Sauger
	_griffe[k].position = hand + Vector3.UP * welt.gelaende.versatz(hand.x, hand.z)
	_lichter[k].light_energy = 0.0
	var seil := _seile[k]
	if t < 1.0:
		var soll := w.voll * lerpf(1.0, WICKEL_BIS, t * t * (3.0 - 2.0 * t))
		seil.lauf += w.steht - soll
		w.kuerzen(soll)
		var jetzt := (_rot * w.ort(soll)).normalized()
		var hin := _richtung(hand)
		var weit := jetzt.angle_to(hin)
		var ax := jetzt.cross(hin)
		if ax.length() > 0.001:
			_rot = (Basis(ax.normalized(), weit * (1.0 - exp(-dt * lerpf(6.0, 40.0, minf(1.0, t * 4.0))))) * _rot).orthonormalized()
		var von := _ball.transform * w.ort(soll) - Vector3.UP * welt.gelaende.versatz(0, 0)
		seil.schritt(dt, von, hand, von.distance_to(hand) * (1.0 + 0.05 * sin(t * PI)))
		if randf() < dt * 22.0:
			seil.zupfen(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.05)
		if randf() < dt * 9.0:
			welt.effekte.zeigen("flusen", von)
		welt.ich.wackeln(0.18)
	else: # das Ende reißt ab und peitscht zur Hand
		var u := (_wickelt[k] - WICKEL_S) / SCHNAPPT_S
		if u >= 1.0:
			_wickelt[k] = -1.0
			seil.visible = false
			return
		seil.lauf += dt * 40.0
		seil.schritt(dt, Vector3.INF, hand, maxf(0.3, 9.0 * pow(1.0 - u, 1.5)), 0.97)
		seil.dick = 0.17 * (1.0 - 0.5 * u)
	seil.zeichnen()
	seil.atmen()

# ---------- Rollen ----------

## Ort auf der Bahn: ausholen, dann im Bogen nach außen und immer schneller an der Wand entlang
func _bahn(t: float) -> Vector3:
	var u := maxf(0.0, t - HOLT_AUS) / (PRALLT - HOLT_AUS)
	var r := _rand() * smoothstep(0.0, 0.72, u) + 0.7 * smoothstep(0.85, 1.0, u)
	r -= 1.5 * sin(minf(1.0, t / HOLT_AUS) * PI) * (1.0 if t < HOLT_AUS else 0.0)
	var w := 0.62 + 5.0 * pow(u, 1.9)
	return Vector3(sin(w) * r, 0, cos(w) * r)

func _rand() -> float:
	return welt.gelaende.wand(_y) - RADIUS - 1.2

func _hoch(p: Vector3) -> float:
	return welt.gelaende.hoehe(p.x, p.z) + RADIUS * 0.82

func _rollen(dt: float) -> void:
	var vorher := _roll
	_roll += dt
	var t := _roll
	var alt := _ball.position
	var p: Vector3
	var schwung := 0.0
	var g := welt.gelaende
	if t < PRALLT:
		p = _bahn(t)
		_hub.ziel = Vector3(0, _hoch(p), 0)
		var u := maxf(0.0, t - HOLT_AUS) / (PRALLT - HOLT_AUS)
		_hub.haerte = 60.0 if u > 0.0 else 170.0
		p.y = maxf(_hub.schritt(dt).y, _hoch(p) - 0.7)
		schwung = u
		# holt aus: duckt sich, zittert, dann los
		_druckachse = Vector3.UP
		_druck.ziel.x = 0.24 * sin(clampf(t / HOLT_AUS, 0.0, 1.0) * PI) if t < HOLT_AUS else 0.0
		_furche(p, (p - alt) * Vector3(1, 0, 1))
		if randf() < dt * (3.0 + 9.0 * u):
			welt.effekte.zeigen("flusen", p - Vector3.UP * 2.0)
		if randf() < dt * 5.0 * u:
			welt.effekte.zeigen("staub", p - Vector3.UP * 3.0)
	elif t < LANDET:
		var wand := _bahn(PRALLT)
		wand.y = _hoch(wand)
		if vorher < PRALLT:
			Klang.spiele_flach("knoten_wand")
			welt.ich.wackeln(1.2)
			_druckachse = (wand * Vector3(1, 0, 1)).normalized()
			_druck.stoss(Vector3(9.0, 0, 0))
			for k in 3:
				welt.effekte.zeigen("staub", wand + _druckachse * RADIUS + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)))
				welt.effekte.zeigen("flusen", wand + _druckachse * 2.0 + Vector3.UP * randf_range(0, 3))
		_druck.ziel.x = 0.38 if t < PRALLT + KLEBT else 0.0
		var f := clampf((t - PRALLT - KLEBT) / (LANDET - PRALLT - KLEBT), 0.0, 1.0)
		p = wand.lerp(Vector3.ZERO, f) + _druckachse * 0.9 * sin(clampf((t - PRALLT) / KLEBT, 0.0, 1.0) * PI) # drückt sich in die weiche Wand
		# hoch hinaus, oben ein Moment in der Schwebe, dann mit Wucht hinunter
		var bogen := 1.0 - pow(absf(2.0 * pow(f, 0.8) - 1.0), 2.3)
		p.y = lerpf(wand.y, _hoch(Vector3.ZERO), f) + HOCH * bogen
		schwung = 0.35
	else:
		p = Vector3.ZERO
		if vorher < LANDET:
			_aufschlag()
		_druckachse = Vector3.UP
		_druck.ziel.x = 0.42
		p.y = _hoch(p) - 1.6 * smoothstep(LANDET, BRICHT, t)
		if vorher < BRICHT and t >= BRICHT:
			_durchbrechen()
			return
	var weg := p + Vector3.UP * g.versatz(p.x, p.z) - alt
	var flach := Vector3(weg.x, 0, weg.z)
	if flach.length() > 0.001:
		_rot = (Basis(Vector3.UP.cross(flach.normalized()), flach.length() / RADIUS) * _rot).orthonormalized()
	_kippen.ziel = Vector3.ZERO
	_kippen.schritt(dt)
	# in Fahrtrichtung lang gezogen, je schneller, desto mehr
	_dehnung.ziel = (weg / maxf(dt, 0.001) * 0.0055).limit_length(0.22) if t < LANDET and (t < PRALLT or t > PRALLT + KLEBT) else Vector3.ZERO
	_dehnung.schritt(dt)
	_druck.schritt(dt)
	_ball_setzen(alt + weg)
	for k in 3:
		_seile[k].schritt(dt, _ball.transform * _wickler[k].ort(_wickler[k].steht - 0.4), Vector3.INF, 3.4, 0.97)
		_seile[k].zeichnen()
	var nah := clampf(1.4 - welt.ich.ort.distance_to(p) / 24.0, 0.25, 1.0)
	welt.ich.wackeln((0.12 + 0.5 * schwung) * nah)

## Er pflügt durch die Wolle und wirft sie zu beiden Seiten auf.
func _furche(p: Vector3, weg: Vector3) -> void:
	var m := welt.schichtwelt.masse
	m.lockern(p.x, p.z, 4.5, 0.4)
	if weg.length() < 0.02 or Engine.get_process_frames() % 2 != 0:
		return
	var menge := m.nehmen(p.x, p.z, 26.0, 3.0)
	var quer := Vector3.UP.cross(weg.normalized()) * 4.6
	for s: float in [-1.0, 1.0]:
		if Masse.liegt_drin(p.x + quer.x * s, p.z + quer.z * s):
			m.schuetten(p.x + quer.x * s, p.z + quer.z * s, menge * 0.5, 1.8)

func _aufschlag() -> void:
	Klang.spiele_flach("knoten_bricht")
	welt.ich.wackeln(1.8)
	_druck.stoss(Vector3(8.0, 0, 0))
	var m := welt.schichtwelt.masse
	m.nehmen(0, 0, 900.0, 6.5)
	m.lockern(0, 0, 19.0, 5.0)
	for k in 6:
		var a := k * TAU / 6.0
		welt.effekte.zeigen("staub", Vector3(sin(a) * 5.0, m.hoehe(0, 0) + 1.5, cos(a) * 5.0))
		welt.effekte.zeigen("flusen", Vector3(sin(a) * 4.0, m.hoehe(0, 0) + 2.0, cos(a) * 4.0))

func _durchbrechen() -> void:
	set_process(false)
	for s in _seile:
		s.visible = false
	# Das Knäuel gehört ab jetzt der Welt: Diese Schicht wird gleich abgebaut, es fällt aber noch in die nächste
	remove_child(_ball)
	var fall := Knotenfall.new()
	welt.add_child(fall)
	fall.starten(welt, _ball, _rot)
	visible = false
	if Spiel.bin_gastgeber():
		welt.durchbruch()

func packen() -> Array:
	return geloest
