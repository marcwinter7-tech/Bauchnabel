class_name Stadtnetz
extends RefCounted
## Netze der Kleinstadt aus abgerundeten Quadern: Platzhalter, bis es gestein_haus.glb, gestein_stadtkram.glb und rathaus.glb gibt.
## Häuser sind auf 1 m Breite gerechnet, Ursprung in der Mitte ihrer Höhe. UV2.x = Schub, mit dem ein Teil verschwindet
## (0 Dach, 1 oben, 2 unten, 3 Keller, 9 nie), UV2.y = 1 heißt Fensterglas. Farbe mit Alpha 0 ist Putz und bekommt je Haus einen Ton.

const FORMEN := 10
const KRAM := ["Ziegel", "Latte", "Topf", "Auto", "Baum"]
const HOEHE := 1.3                       # eines Hauses im Verhältnis zur Breite
const PUTZ := Color(1, 1, 1, 0.0)
const DACH := Color(0.62, 0.20, 0.12, 0.6)
const SCHIEFER := Color(0.20, 0.25, 0.34, 0.6)
const HOLZ := Color(0.42, 0.25, 0.14, 1.0)
const CREME := Color(0.84, 0.76, 0.62, 0.75)
const GLAS := Color(0.20, 0.26, 0.34, 0.25)
const STEIN := Color(0.50, 0.47, 0.44, 0.6)
const LAUB := Color(1, 1, 1, 0.45)
const KORALLE := Color(0.80, 0.24, 0.14, 0.75)
const PETROL := Color(0.05, 0.30, 0.33, 0.75)
const SENF := Color(0.85, 0.55, 0.14, 0.75)
const MESSING := Color(0.75, 0.52, 0.18, 0.25)

## Breite, Tiefe, Höhe des Erdgeschosses, Höhe des Obergeschosses, Dachform (0 Giebel, 1 Walm, 2 flach, 3 Spitze), Extra
const PLAN := [
	[0.78, 0.86, 0.40, 0.36, 0, ""], [0.72, 0.90, 0.42, 0.40, 0, "erker"], [0.82, 0.84, 0.38, 0.34, 1, ""], [0.76, 0.88, 0.40, 0.42, 0, "gaube"],
	[0.96, 0.90, 0.42, 0.34, 1, "laden"], [1.0, 0.72, 0.38, 0.38, 1, "schule"], [1.0, 0.76, 0.40, 0.26, 0, "bahnhof"], [0.96, 0.94, 0.50, 0.30, 2, "halle"],
	[0.60, 0.60, 0.46, 0.46, 3, ""], [0.90, 1.0, 0.44, 0.22, 0, "scheune"]]

static var _fertig: Dictionary = {}

## Merkt sich zu jeder Ecke, zu welchem Schub sie gehört.
class Stadtbau extends Moebelform.Bau:
	var uv2 := PackedVector2Array()
	func teil(schub: float, glas := 0.0) -> void: # gilt für alles seit dem letzten Aufruf
		while uv2.size() < v.size():
			uv2.append(Vector2(schub, glas))
	func dreieck(a: Vector3, b: Vector3, c: Vector3, farbe: Color) -> void:
		var nn := (c - a).cross(b - a).normalized()
		for p: Vector3 in [a, b, c]:
			idx.append(v.size())
			v.append(p); n.append(nn); f.append(farbe); uv.append(Vector2(p.y / hoch, hoch))
	func viereck(a: Vector3, b: Vector3, c: Vector3, d: Vector3, farbe: Color) -> void:
		dreieck(a, b, c, farbe)
		dreieck(a, c, d, farbe)
	func fertig(mitte := 0.0) -> ArrayMesh:
		teil(9.0)
		for i in v.size():
			v[i].y -= mitte
		for i in f.size(): # die Farben oben sind so aufgeschrieben, wie man sie sieht, der Shader rechnet mit Licht
			f[i] = Color(pow(f[i].r, 1.8), pow(f[i].g, 1.8), pow(f[i].b, 1.8), f[i].a)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = f
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

## Alle Netze der Stadt teilen sich diesen Stoff.
static func stoff() -> ShaderMaterial:
	if not Look._mat.has("stadthaus"):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/stadthaus.gdshader")
		m.set_shader_parameter("rausch", load(Look.T + "rausch3d.res"))
		for q: String in Look._licht_werte():
			m.set_shader_parameter(q, Look._licht_werte()[q])
		for q: String in Look._tiefe:
			m.set_shader_parameter(q, Look._tiefe[q])
		Look._mat["stadthaus"] = m # so folgen Licht und Tiefe wie bei allen anderen
		var k: ShaderMaterial = m.duplicate()
		k.set_shader_parameter("boden_folgen", true)
		Look._mat["stadtkram"] = k
	return Look._mat["stadthaus"]

## name = Haus0..9, HausFern0..9, Ziegel, Latte, Topf, Auto, Baum, je mit "Fern" dahinter
static func netz(name: String) -> ArrayMesh:
	if _fertig.has(name):
		return _fertig[name]
	var b := Stadtbau.new()
	b.fein = not name.contains("Fern")
	var kurz := name.replace("Fern", "")
	if kurz.begins_with("Haus"):
		_fertig[name] = _haus(b, int(kurz.trim_prefix("Haus")))
	else:
		_kram(b, kurz)
		_fertig[name] = b.fertig()
	return _fertig[name]

static func _haus(b: Stadtbau, nr: int) -> ArrayMesh:
	var p: Array = PLAN[nr]
	var w: float = p[0]
	var d: float = p[1]
	b.hoch = HOEHE
	var keller := 0.12
	var unten: float = p[2]
	var oben: float = p[3]
	var extra: String = p[5]
	# Keller: Sockel mit Weinregal
	b.kasten(Vector3(0, keller * 0.5, 0), Vector3(w + 0.04, keller, d + 0.04), STEIN, 0.02)
	b.kasten(Vector3(w * 0.2, keller + 0.03, 0), Vector3(0.3, 0.06, 0.12), HOLZ, 0.01)
	b.teil(3.0)
	_stock(b, w, d, keller, unten, true, extra)
	b.teil(2.0)
	_scheiben(b, w, d, keller, unten, true, extra)
	b.teil(2.0, 1.0)
	_stock(b, w * 0.98, d * 0.98, keller + unten, oben, false, extra)
	b.teil(1.0)
	_scheiben(b, w * 0.98, d * 0.98, keller + unten, oben, false, extra)
	b.teil(1.0, 1.0)
	_dach(b, w, d, keller + unten + oben, int(p[4]), extra, SCHIEFER if nr % 3 == 1 else DACH)
	b.teil(0.0)
	return b.fertig(HOEHE * 0.5)

## Vier Wände ohne Deckel, damit man die Tapete sieht, wenn oben schon alles weg ist
static func _stock(b: Stadtbau, w: float, d: float, y: float, h: float, unten: bool, extra: String) -> void:
	var dick := 0.035
	for s: float in [-1.0, 1.0]:
		b.kasten(Vector3(0, y + h * 0.5, s * (d * 0.5 - dick * 0.5)), Vector3(w, h, dick), PUTZ, 0.012)
		b.kasten(Vector3(s * (w * 0.5 - dick * 0.5), y + h * 0.5, 0), Vector3(dick, h, d - dick * 1.5), PUTZ, 0.012)
	b.kasten(Vector3(0, y + 0.012, 0), Vector3(w - 0.04, 0.024, d - 0.04), HOLZ, 0.008)
	b.kasten(Vector3(0, y + h - 0.015, d * 0.5), Vector3(w + 0.02, 0.03, 0.03), CREME, 0.008)
	if unten:
		var breit := 0.34 if extra == "scheune" else 0.15
		b.kasten(Vector3(0 if extra in ["scheune", "schule", "halle"] else -w * 0.22, y + 0.135 * (1.3 if extra == "scheune" else 1.0), d * 0.5 + 0.008), Vector3(breit, 0.27 * (1.3 if extra == "scheune" else 1.0), 0.03), [PETROL, KORALLE, HOLZ][extra.length() % 3], 0.01)
	if unten and extra == "laden": # Markise in Streifen
		for k in 7:
			b.kasten(Vector3(-0.36 + k * 0.12, y + h * 0.80, d * 0.5 + 0.07), Vector3(0.12, 0.02, 0.17), KORALLE if k % 2 else CREME, 0.006, Vector3(0.5, 0, 0))
	elif unten and extra == "bahnhof": # Vordach auf zwei Säulen
		b.kasten(Vector3(0, y + h * 0.85, d * 0.5 + 0.11), Vector3(w, 0.03, 0.24), PETROL, 0.01)
		for s: float in [-0.42, 0.42]:
			b.kasten(Vector3(s, y + h * 0.42, d * 0.5 + 0.20), Vector3(0.03, h * 0.84, 0.03), CREME, 0.01)
	elif unten and extra == "halle": # Plakat neben der Tür
		b.kasten(Vector3(0.30, y + 0.24, d * 0.5 + 0.01), Vector3(0.18, 0.26, 0.02), SENF, 0.006)
		b.kissen(Vector3(0.30, y + 0.26, d * 0.5 + 0.022), Vector3(0.09, 0.10, 0.02), KORALLE)
	elif not unten and extra == "erker":
		b.kasten(Vector3(w * 0.18, y + h * 0.5, d * 0.5 + 0.05), Vector3(0.28, h * 0.8, 0.12), PUTZ, 0.02)

static func _scheiben(b: Stadtbau, w: float, d: float, y: float, h: float, unten: bool, extra: String) -> void:
	if extra == "scheune" and unten:
		return
	var zahl := 4 if extra in ["schule", "bahnhof"] else 2
	for s: float in [-1.0, 1.0]:
		for k in zahl:
			var x := (k + 0.5) / zahl * w - w * 0.5
			if unten and s > 0.0 and absf(x + w * 0.22) < 0.14 and extra not in ["schule", "halle"]:
				continue
			var gross := Vector3(0.13, minf(0.18, h * 0.5), 0.02)
			b.kasten(Vector3(x, y + h * 0.56, s * (d * 0.5 + 0.004)), gross, GLAS, 0.006)
			b.kasten(Vector3(s * (w * 0.5 + 0.004), y + h * 0.56, (k + 0.5) / zahl * d - d * 0.5), Vector3(0.02, gross.y, 0.12), GLAS, 0.006)
	if extra == "erker" and not unten:
		b.kasten(Vector3(w * 0.18, y + h * 0.54, d * 0.5 + 0.112), Vector3(0.2, h * 0.42, 0.012), GLAS, 0.005)

static func _dach(b: Stadtbau, w: float, d: float, y: float, art: int, extra: String, farbe: Color) -> void:
	var h := HOEHE - y - 0.02
	var x := w * 0.5 + 0.05
	var z := d * 0.5 + 0.05
	if art == 2:
		b.kasten(Vector3(0, y + 0.03, 0), Vector3(w + 0.06, 0.06, d + 0.06), CREME, 0.02)
		b.kasten(Vector3(0, y + 0.08, 0), Vector3(w * 0.7, 0.09, d * 0.7), SCHIEFER, 0.03)
		b.kissen(Vector3(0, y + 0.16, 0), Vector3(w * 0.5, h * 0.8, d * 0.5), farbe)
		return
	var reihen := 5 if b.fein else 1
	if art == 0: # Giebel mit überlappenden Ziegelreihen
		for s: float in [-1.0, 1.0]:
			if b.fein: # glatte Haut darunter, damit man von unten nicht zwischen den Reihen hindurchsieht
				var u := [Vector3(s * x * 0.985, y - 0.004, -z * 0.995), Vector3(s * x * 0.985, y - 0.004, z * 0.995), Vector3(0, y + h - 0.012, z * 0.995), Vector3(0, y + h - 0.012, -z * 0.995)]
				if s > 0.0:
					u.reverse()
				b.viereck(u[0], u[1], u[2], u[3], Color(farbe * 0.7, farbe.a))
			for k in reihen:
				var a := float(k) / reihen
				var e := minf(1.0, (k + 1.35) / reihen) # greift unter die nächste Reihe
				var hoch_a := y + h * a + 0.02
				var p := [Vector3(s * x * (1.0 - a), hoch_a, -z), Vector3(s * x * (1.0 - a), hoch_a, z), Vector3(s * x * (1.0 - e), y + h * e, z), Vector3(s * x * (1.0 - e), y + h * e, -z)]
				if s > 0.0:
					p.reverse()
				b.viereck(p[0], p[1], p[2], p[3], Color(farbe * (0.92 + 0.16 * (k % 2)), farbe.a))
			b.dreieck(Vector3(-x * 0.92 * s, y, s * z * 0.93), Vector3(0, y + h * 0.95, s * z * 0.93), Vector3(x * 0.92 * s, y, s * z * 0.93), PUTZ)
		b.kasten(Vector3(0, y + h, 0), Vector3(0.05, 0.035, z * 2.0), Color(farbe * 0.8, farbe.a), 0.012)
	else:
		var first := 0.0 if art == 3 else maxf(0.0, z - x * 0.8)
		var g := [Vector3(-x, y, -z), Vector3(x, y, -z), Vector3(x, y, z), Vector3(-x, y, z)]
		var o1 := Vector3(0, y + h, -first)
		var o2 := Vector3(0, y + h, first + 0.001)
		b.dreieck(g[0], g[1], o1, farbe)
		b.dreieck(g[2], g[3], o2, farbe)
		b.viereck(g[1], g[2], o2, o1, Color(farbe * 1.08, farbe.a))
		b.viereck(g[3], g[0], o1, o2, Color(farbe * 0.92, farbe.a))
		if art == 3:
			b.kissen(Vector3(0, y + h, 0), Vector3.ONE * 0.07, MESSING)
	if extra in ["", "gaube", "laden", "erker"]: # Schornstein
		b.kasten(Vector3(w * 0.24, y + h * 0.72, -d * 0.18), Vector3(0.09, h * 0.62, 0.09), STEIN, 0.012)
		b.kasten(Vector3(w * 0.24, y + h * 1.03, -d * 0.18), Vector3(0.12, 0.03, 0.12), CREME, 0.01)
	if extra == "gaube":
		b.kasten(Vector3(-x * 0.52, y + h * 0.42, d * 0.12), Vector3(0.2, 0.2, 0.2), PUTZ, 0.02)
	elif extra == "schule":
		b.kasten(Vector3(0, y + h * 0.75, 0), Vector3(0.16, h, 0.16), CREME, 0.015)
		b.kissen(Vector3(0, y + h * 1.25, 0), Vector3(0.12, 0.12, 0.12), MESSING)

static func _kram(b: Stadtbau, name: String) -> void:
	match name:
		"Ziegel": # drei gestapelte Dachziegel
			for k in 3:
				b.kasten(Vector3(0.05 * k - 0.05, -0.12 + k * 0.11, 0), Vector3(0.62, 0.075, 0.86), Color(1.0, 0.92, 0.86, 0.6), 0.03, Vector3(0.03, k * 0.35, 0.06))
		"Latte":
			for k in 2:
				b.kasten(Vector3(-0.2 + 0.4 * k, 0, 0), Vector3(0.17, 0.09, 1.0), Color(1.25, 1.15, 0.95, 1.0), 0.02, Vector3(0, 0.1 - 0.2 * k, 0))
			for k in 2:
				b.kasten(Vector3(0, 0.08, -0.22 + 0.44 * k), Vector3(0.78, 0.07, 0.12), Color(1.1, 1.0, 0.85, 1.0), 0.02)
		"Topf":
			b.kasten(Vector3(0, -0.12, 0), Vector3(0.46, 0.36, 0.46), Color(0.95, 0.62, 0.45, 0.6), 0.12)
			b.kasten(Vector3(0, 0.08, 0), Vector3(0.56, 0.1, 0.56), Color(1.0, 0.68, 0.5, 0.6), 0.05)
			for k in 5:
				b.kissen(Vector3(sin(k * 1.26) * 0.15, 0.26 + 0.06 * (k % 2), cos(k * 1.26) * 0.15), Vector3(0.2, 0.2, 0.2), LAUB if k % 2 else Color(1.2, 0.9, 0.7, 0.5))
		"Auto":
			b.kasten(Vector3(0, -0.02, 0), Vector3(0.48, 0.22, 1.0), Color(0.75, 0.75, 0.75, 0.3), 0.09)
			b.kasten(Vector3(0, 0.16, -0.05), Vector3(0.42, 0.22, 0.52), Color(0.75, 0.75, 0.75, 0.3), 0.09)
			b.kasten(Vector3(0, 0.17, -0.05), Vector3(0.44, 0.13, 0.42), GLAS, 0.03)
			for k in 4:
				b.kissen(Vector3(-0.23 + 0.46 * (k % 2), -0.13, -0.30 + 0.60 * (k / 2)), Vector3(0.1, 0.2, 0.2), Color(0.08, 0.08, 0.09, 0.6))
			for s: float in [-0.15, 0.15]:
				b.kissen(Vector3(s, 0.0, 0.5), Vector3(0.09, 0.09, 0.05), Color(1.6, 1.4, 0.9, 0.25))
		"Baum":
			b.kasten(Vector3(0, -0.28, 0), Vector3(0.12, 0.4, 0.12), HOLZ, 0.04)
			for k in 4:
				b.kissen(Vector3(sin(k * 1.9) * 0.16 * minf(k, 1), 0.02 + 0.12 * k, cos(k * 1.9) * 0.16 * minf(k, 1)), Vector3.ONE * (0.6 - 0.09 * k), LAUB)
		"Beet": # bleibt auf dem leeren Platz
			b.kasten(Vector3(0, 0.03, 0), Vector3(1.0, 0.1, 1.0), Color(0.22, 0.13, 0.08, 0.5), 0.05)
			for k in 4:
				var a := k * PI * 0.5
				b.kasten(Vector3(sin(a) * 0.5, 0.05, cos(a) * 0.5), Vector3(1.04 if k % 2 == 0 else 0.07, 0.14, 0.07 if k % 2 == 0 else 1.04), CREME, 0.02)
			for k in 13:
				var a := k * 2.4
				var r := 0.11 * sqrt(k)
				var o := Vector3(sin(a) * r, 0.2 + 0.05 * (k % 3), cos(a) * r)
				b.kissen(o + Vector3.DOWN * 0.08, Vector3(0.12, 0.14, 0.12), LAUB)
				b.kissen(o, Vector3(0.12, 0.08, 0.12), [KORALLE, SENF, CREME, Color(0.55, 0.32, 0.75, 0.5)][k % 4])
		"Laterne":
			b.kasten(Vector3(0, 1.0, 0), Vector3(0.09, 2.0, 0.09), PETROL, 0.03)
			b.kasten(Vector3(0, 0.08, 0), Vector3(0.24, 0.16, 0.24), PETROL, 0.05)
			b.kasten(Vector3(0, 2.32, 0), Vector3(0.34, 0.06, 0.34), PETROL, 0.02)
			b.teil(9.0)
			b.kasten(Vector3(0, 2.14, 0), Vector3(0.24, 0.32, 0.24), Color(1.5, 1.1, 0.6, 0.25), 0.05)
			b.teil(9.0, 1.0)
		"Ballon": # Hülle und Korb, 1 m hoch
			b.kissen(Vector3(0, 0.18, 0), Vector3(0.62, 0.62, 0.62), Color(1, 1, 1, 0.5))
			b.kasten(Vector3(0, -0.2, 0), Vector3(0.2, 0.05, 0.2), Color(0.8, 0.8, 0.8, 0.5), 0.02)
			b.kasten(Vector3(0, -0.42, 0), Vector3(0.18, 0.14, 0.18), Color(0.6, 0.42, 0.22, 1.0), 0.03)
			for k in 4:
				b.kasten(Vector3(-0.08 + 0.16 * (k % 2), -0.28, -0.08 + 0.16 * (k / 2)), Vector3(0.012, 0.18, 0.012), HOLZ, 0.004)
			b.kissen(Vector3(0, -0.32, 0), Vector3(0.10, 0.10, 0.10), Color(0.1, 0.08, 0.1, 0.5))
			b.teil(9.0)
			b.kissen(Vector3(0.1, -0.33, 0.06), Vector3.ONE * 0.06, Color(1.8, 1.2, 0.5, 0.25))
			b.teil(9.0, 1.0)

## 14 m: Rathaus mit Kirchturm. Die Zeiger, Haken und das Kellerlicht sind eigene Knoten wie später im richtigen Modell.
static func rathaus() -> Node3D:
	if RockoPlatzhalter.gibt_es("rathaus"):
		return Modelle.laden("rathaus")
	var n := Node3D.new()
	n.name = "Rathaus"
	var b := Stadtbau.new()
	b.hoch = 14.0
	b.kasten(Vector3(0, 0.4, 0), Vector3(5.2, 1.2, 4.4), STEIN, 0.12)
	b.kasten(Vector3(0, 2.4, 0), Vector3(4.8, 3.0, 4.0), PUTZ, 0.08)
	b.kasten(Vector3(0, 4.0, 0), Vector3(5.0, 0.22, 4.2), CREME, 0.06)
	b.kasten(Vector3(0, 5.2, 0), Vector3(4.6, 2.3, 3.8), PUTZ, 0.08)
	b.kasten(Vector3(0, 6.4, 0), Vector3(5.0, 0.2, 4.2), CREME, 0.06)
	b.viereck(Vector3(-2.6, 6.5, 2.2), Vector3(2.6, 6.5, 2.2), Vector3(1.6, 8.3, 0), Vector3(-1.6, 8.3, 0), DACH)
	b.viereck(Vector3(2.6, 6.5, -2.2), Vector3(-2.6, 6.5, -2.2), Vector3(-1.6, 8.3, 0), Vector3(1.6, 8.3, 0), DACH)
	b.dreieck(Vector3(2.6, 6.5, 2.2), Vector3(2.6, 6.5, -2.2), Vector3(1.6, 8.3, 0), DACH * 0.9)
	b.dreieck(Vector3(-2.6, 6.5, -2.2), Vector3(-2.6, 6.5, 2.2), Vector3(-1.6, 8.3, 0), DACH * 0.9)
	b.kasten(Vector3(0, 8.6, 0.6), Vector3(1.9, 5.0, 1.9), PUTZ, 0.06)
	b.kasten(Vector3(0, 11.1, 0.6), Vector3(2.2, 0.22, 2.2), CREME, 0.05)
	var g := [Vector3(-1.2, 11.2, -0.6), Vector3(1.2, 11.2, -0.6), Vector3(1.2, 11.2, 1.8), Vector3(-1.2, 11.2, 1.8)]
	for k in 4:
		b.dreieck(g[k], g[(k + 1) % 4], Vector3(0, 13.7, 0.6), SCHIEFER * (0.9 + 0.1 * k))
	b.kissen(Vector3(0, 13.8, 0.6), Vector3.ONE * 0.35, MESSING)
	for k in 5: # Treppe
		b.kasten(Vector3(0, 0.1 + 0.2 * k, 3.5 - 0.26 * k), Vector3(2.2, 0.24, 0.5), STEIN * 1.2, 0.04)
	b.kasten(Vector3(0, 1.9, 2.02), Vector3(1.1, 1.8, 0.12), PETROL, 0.05)
	b.kasten(Vector3(0, 9.8, 1.56), Vector3(1.5, 1.5, 0.08), CREME, 0.3)
	b.teil(9.0)
	for y: float in [2.7, 5.2]:
		for k in 4:
			if y < 3.0 and k in [1, 2]:
				continue
			for s: float in [-1.0, 1.0]:
				b.kasten(Vector3(-1.8 + 1.2 * k, y, s * (2.0 if y < 3.0 else 1.9)), Vector3(0.6, 1.0, 0.1), GLAS, 0.04)
	b.teil(9.0, 1.0)
	var m := MeshInstance3D.new()
	m.mesh = b.fertig()
	m.material_override = stoff()
	n.add_child(m)
	var P := RockoPlatzhalter
	for z: Array in [["Stunde", 0.45, 0.09], ["Minute", 0.65, 0.06]]:
		var zeiger := Node3D.new()
		zeiger.name = z[0]
		zeiger.position = Vector3(0, 9.8, 1.64)
		n.add_child(zeiger)
		P.teil(zeiger, P.kasten(z[2], z[1], 0.04), "Kohle", Vector3(0, float(z[1]) * 0.5, 0))
	for k in 6:
		var h := Node3D.new()
		h.name = "Seil_%d" % (k + 1)
		h.position = Vector3([-2.6, 0.0, 2.6][k % 3], 6.4, 2.2 if k < 3 else -2.2)
		n.add_child(h)
		P.teil(h, P.reif(0.16, 0.04), "Messing", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	return n
