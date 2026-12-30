class_name Faeden
extends Node3D
## Die Fäden der Kaugummihöhle. Wer mit wem verbunden ist, folgt aus dem Zufallswert der Schicht, sonst nur aus den Klumpen:
## Ein Faden ist weg, wenn einer seiner Klumpen weg ist, und gefroren, wenn beide Glas sind. So muss nichts übers Netz.

const DECKE := -56.6
const NAH := 6.0
const DICK := 0.45                    # so breit trägt ein Faden einen Spieler

class Faden:
	var a := 0
	var b := -1                       # -1 = hängt an der Decke
	var fest := Vector3.ZERO          # Punkt an der Decke
	var hang := 0.5
	var dick := 0.3
	var mitte := 0.25
	var da := true
	var frost := 0.0
	var schwing := 0.0
	var druck := 0.0                  # so tief hängt er gerade unter einem Spieler durch
	var von := Vector3.ZERO           # gezeichnete Enden
	var nach := Vector3.ZERO
	var mi: MeshInstance3D

var welt: Welt
var klumpen: Klumpen
var liste: Array[Faden] = []
var nachbarn: Dictionary = {}         # Klumpen -> Array seiner Nachbarn
var _dran: Dictionary = {}            # Klumpen -> Fäden
var _runde := 0
var _uhr := 0.0

func legen(z: RandomNumberGenerator) -> void:
	var l := klumpen.liste
	var orte: Array[Vector3] = []
	for b in l:
		orte.append(Vector3(b.x, b.y0 if b.y0 < 0.0 else -68.0, b.z))
	var paare: Dictionary = {}
	for i in l.size():
		var nah := []
		for j in l.size():
			var d := orte[i].distance_to(orte[j])
			if j != i and d > 2.4 and d < 10.0:
				nah.append([d, j])
		nah.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		for e: Array in nah.slice(0, 2 if l[i].wo == Klumpen.BODEN else 3):
			var j: int = e[1]
			var s := mini(i, j) * 1000 + maxi(i, j)
			if not paare.has(s):
				paare[s] = true
				_faden(i, j, Vector3.ZERO, z)
	for i in l.size(): # was hängt, braucht jemanden, der hält
		if l[i].wo == Klumpen.HAENGT:
			_faden(i, -1, Vector3(orte[i].x + z.randf_range(-1.0, 1.0), DECKE, orte[i].z + z.randf_range(-1.0, 1.0)), z)
	for i in l.size():
		if l[i].rest <= 0.0:
			klumpen_weg(i, true)

func _faden(a: int, b: int, fest: Vector3, z: RandomNumberGenerator) -> void:
	var f := Faden.new()
	f.a = a
	f.b = b
	f.fest = fest
	f.hang = z.randf_range(0.2, 1.1) if b >= 0 else 0.0
	f.dick = z.randf_range(0.22, 0.40)
	f.mitte = z.randf_range(0.16, 0.34)
	for paar: Array in [[a, b], [b, a]]:
		if paar[0] >= 0:
			if not _dran.has(paar[0]):
				_dran[paar[0]] = []
				nachbarn[paar[0]] = []
			_dran[paar[0]].append(f)
			if paar[1] >= 0:
				nachbarn[paar[0]].append(paar[1])
	f.mi = MeshInstance3D.new()
	f.mi.material_override = Look.material("kaugummi_faden")
	f.mi.visibility_range_end = 45.0
	add_child(f.mi)
	liste.append(f)
	_zeichnen(f)

func _enden(f: Faden) -> void:
	f.von = klumpen.ort(f.a)
	f.nach = klumpen.ort(f.b) if f.b >= 0 else f.fest

func _zeichnen(f: Faden) -> void:
	_enden(f)
	if f.von.y > 0.0 or f.nach.y > 0.0: # Bodenklumpen haben ihren Platz noch nicht
		return
	f.mi.mesh = Look.faden_netz(f.von, f.nach, f.dick, f.hang, f.mitte, f.a)
	f.mi.set_instance_shader_parameter("ton", Color(1, 1, 1))

func gefroren(f: Faden) -> bool:
	return klumpen.gefroren(f.a) and (f.b < 0 or klumpen.gefroren(f.b))

## Ein Klumpen ist weg: seine Fäden reißen, und was nur noch daran hing, fällt.
func klumpen_weg(k: int, leise := false) -> void:
	for f: Faden in _dran.get(k, []):
		if f.da:
			f.da = false
			f.mi.visible = false
			if not leise:
				welt.effekte.zeigen("kaugummi" if f.frost < 0.5 else "frost", punkt(f, 0.5))
	for n: int in nachbarn.get(k, []):
		(nachbarn[n] as Array).erase(k)
		_haelt_noch(n)
	nachbarn[k] = []

func _haelt_noch(k: int) -> void:
	for f: Faden in _dran.get(k, []):
		if f.da:
			return
	klumpen.fallen(k)

func alle_weg() -> void:
	for f in liste:
		f.da = false
		f.mi.visible = false
	nachbarn.clear()

func punkt(f: Faden, t: float) -> Vector3:
	return f.von.lerp(f.nach, t) - Vector3(0, (f.hang + f.druck) * 4.0 * t * (1.0 - t), 0)

func dicke(f: Faden, t: float) -> float:
	return f.dick * (f.mitte + (1.0 - f.mitte) * pow(absf(2.0 * t - 1.0), 2.4))

## Der nächste Punkt auf einem Faden: [Faden, Stelle 0 bis 1, Ort, Abstand]. Leer, wenn keiner so nah ist.
func naechster(p: Vector3, weite: float) -> Array:
	var best := weite
	var aus := []
	for f in liste:
		if not f.da:
			continue
		var m := (f.von + f.nach) * 0.5
		if m.distance_squared_to(p) > pow(f.von.distance_to(f.nach) * 0.5 + weite + 1.2, 2.0):
			continue
		var alt := punkt(f, 0.0)
		for k in range(1, 11):
			var neu := punkt(f, k / 10.0)
			var q := Geometry3D.get_closest_point_to_segment(p, alt, neu)
			var d := q.distance_to(p)
			if d < best:
				best = d
				aus = [f, (k - 1 + alt.distance_to(q) / maxf(alt.distance_to(neu), 0.001)) / 10.0, q, d]
			alt = neu
	return aus

## Worauf man treten kann, wenn man von oben kommt: [Faden, Stelle, Höhe]
func unter(fuss: Vector3, tief := 0.6) -> Array:
	var aus := []
	var best := -INF
	for f in liste:
		if not f.da:
			continue
		var a := Vector2(f.von.x, f.von.z)
		var b := Vector2(f.nach.x, f.nach.z)
		var ab := b - a
		if ab.length() < 0.8: # fast senkrecht, da klettert man
			continue
		var p := Vector2(fuss.x, fuss.z)
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if a.lerp(b, t).distance_to(p) > DICK + dicke(f, t):
			continue
		var y := punkt(f, t).y + dicke(f, t)
		if y < fuss.y + 0.35 and y > fuss.y - tief and y > best:
			best = y
			aus = [f, t, y]
	return aus

func zupfen(f: Faden, wucht: float) -> void:
	f.schwing = clampf(f.schwing + wucht, 0.0, 1.0)

func _process(dt: float) -> void:
	_uhr += dt
	for f in liste:
		if not f.da:
			continue
		var fa := klumpen.liste[f.a].frost
		var fb := klumpen.liste[f.b].frost if f.b >= 0 else fa
		var frost := minf(fa, fb) if f.b >= 0 else fa * 0.8
		if absf(frost - f.frost) > 0.02:
			f.frost = frost
			f.mi.set_instance_shader_parameter("frost", frost)
		if f.schwing > 0.0:
			f.schwing = maxf(0.0, f.schwing - dt)
			f.mi.set_instance_shader_parameter("schwingen", f.schwing * (1.0 - f.frost))
	# Wer am Boden hängt, sinkt mit. Je Bild wird höchstens ein Faden neu gelegt.
	for versuch in 12:
		_runde = (_runde + 1) % maxi(liste.size(), 1)
		var f := liste[_runde]
		if f.da and (klumpen.ort(f.a).distance_to(f.von) > 0.12 or (f.b >= 0 and klumpen.ort(f.b).distance_to(f.nach) > 0.12) or f.mi.mesh == null):
			_zeichnen(f)
			break
