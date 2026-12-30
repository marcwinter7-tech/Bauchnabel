class_name Moebelform
extends RefCounted
## Netze für Brunos Möbel und Hausrat aus abgerundeten Quadern: Platzhalter, bis es gestein_moebel.glb und gestein_hausrat.glb
## gibt. Maße in Metern, der Ursprung liegt am Boden. Alpha der Farbe ist das Material: 1 Holz, 0.75 Lack, 0.5 Stoff, 0.25 Keramik.

const HOLZ := Color(0.40, 0.23, 0.12, 1.0)
const HELL := Color(0.62, 0.42, 0.24, 1.0)
const DUNKEL := Color(0.20, 0.11, 0.07, 1.0)
const CREME := Color(0.80, 0.70, 0.54, 0.75)
const PETROL := Color(0.05, 0.22, 0.24, 0.75)
const KORALLE := Color(0.70, 0.16, 0.08, 0.75)
const MESSING := Color(0.62, 0.40, 0.12, 0.25)
const WEISS := Color(0.82, 0.80, 0.75, 0.25)
const STAHL := Color(0.38, 0.41, 0.43, 0.25)
const LAKEN := Color(0.80, 0.74, 0.64, 0.5)
const DECKE := Color(0.07, 0.27, 0.30, 0.5)
const KISSEN := Color(0.86, 0.80, 0.70, 0.5)
const HEMD := Color(0.72, 0.18, 0.10, 0.5)

## Name -> Breite, Höhe, Tiefe
const MASS := {
	"schrank": Vector3(4.4, 7.2, 2.0), "kommode": Vector3(3.6, 2.7, 1.8), "bettteil": Vector3(6.0, 2.1, 3.0), "kopfteil": Vector3(6.2, 4.6, 0.7), "matratze": Vector3(5.6, 1.1, 2.9),
	"stuhl": Vector3(1.9, 3.9, 1.9), "tisch": Vector3(4.6, 2.7, 2.6), "regal": Vector3(3.4, 6.2, 1.3), "waschbecken": Vector3(2.6, 3.1, 2.0), "herd": Vector3(2.8, 3.1, 2.5), "wandstueck": Vector3(4.0, 5.4, 0.55),
	"nachttisch": Vector3(2.1, 2.2, 1.9), "kissen": Vector3(2.4, 0.8, 1.5),
}
const HAUSRAT := ["socke", "buch", "loeffel", "schublade", "flocke"]

static var _fertig: Dictionary = {}

class Bau:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var f := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var hoch := 1.0
	var fein := true

	## Quader mit runden Kanten. r = Rundung, reihen = Unterteilung in der Höhe, damit er sich falten kann
	func kasten(mitte: Vector3, mass: Vector3, farbe: Color, r := 0.06, dreh := Vector3.ZERO) -> void:
		var h := mass * 0.5
		r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.95)
		var b := Basis.from_euler(dreh)
		for achse in 3:
			for s: float in [-1.0, 1.0]:
				var u := (achse + 1) % 3
				var w := (achse + 2) % 3
				var us := _stellen(h[u], r, u == 1)
				var ws := _stellen(h[w], r, w == 1)
				var ab := v.size()
				for i in us.size():
					for j in ws.size():
						var p := Vector3.ZERO
						p[achse] = h[achse] * s
						p[u] = us[i]
						p[w] = ws[j]
						var q := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
						var nn := (p - q).normalized() if fein else Vector3.ZERO
						if not fein:
							nn[achse] = s
						var ort := b * (q + nn * r if fein else p) + mitte
						v.append(ort)
						n.append(b * nn)
						f.append(farbe)
						uv.append(Vector2(ort.y / hoch, hoch))
				for i in us.size() - 1:
					for j in ws.size() - 1:
						var a := ab + i * ws.size() + j
						var e := [a, a + ws.size(), a + 1, a + 1, a + ws.size(), a + ws.size() + 1]
						if s > 0.0: # Godot zeichnet Vorderseiten im Uhrzeigersinn
							e = [a, a + 1, a + ws.size(), a + 1, a + ws.size() + 1, a + ws.size()]
						idx.append_array(PackedInt32Array(e))

	func _stellen(h: float, r: float, hochkant: bool) -> PackedFloat32Array:
		var l := PackedFloat32Array([-h])
		if fein:
			l.append(-h + r * 0.45)
			l.append(-h + r)
		var n_ := maxi(1, ceili((h - r) * 2.0 / 0.45)) if hochkant else 1
		for k in range(1, n_):
			l.append(lerpf(-h + r, h - r, float(k) / n_))
		if fein:
			l.append(h - r)
			l.append(h - r * 0.45)
		l.append(h)
		return l

	## Kugel oder Kissen: ein stark gerundeter Quader
	func kissen(mitte: Vector3, mass: Vector3, farbe: Color, dreh := Vector3.ZERO) -> void:
		var ab := v.size()
		var b := Basis.from_euler(dreh)
		var ringe := 9 if fein else 5
		var teile := 16 if fein else 8
		for i in ringe + 1:
			var th := PI * i / ringe
			for j in teile + 1:
				var ph := TAU * j / teile
				var e := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				var p := Vector3(signf(e.x) * pow(absf(e.x), 0.55), signf(e.y) * pow(absf(e.y), 0.9), signf(e.z) * pow(absf(e.z), 0.55))
				var ort := b * (p * mass * 0.5) + mitte
				v.append(ort)
				n.append((b * (e / mass)).normalized())
				f.append(farbe)
				uv.append(Vector2(ort.y / hoch, hoch))
		for i in ringe:
			for j in teile:
				var a := ab + i * (teile + 1) + j
				idx.append_array(PackedInt32Array([a, a + 1, a + teile + 1, a + 1, a + teile + 2, a + teile + 1]))

	func netz() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = f
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

static func gibt_es(form: String) -> bool:
	return MASS.has(form) or form in HAUSRAT

static func netz(form: String, fein := true, spielart := 0) -> ArrayMesh:
	var k := "%s%d%s" % [form, spielart, fein]
	if not _fertig.has(k):
		var b := Bau.new()
		b.fein = fein
		b.hoch = MASS[form].y if MASS.has(form) else 1.0
		(new() as Moebelform).call("_" + form, b, spielart)
		_fertig[k] = b.netz()
	return _fertig[k]

func _schrank(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["schrank"]
	var holz: Color = [HOLZ, PETROL, CREME][s % 3]
	b.kasten(Vector3(0, 0.25, 0), Vector3(m.x - 0.3, 0.5, m.z - 0.3), DUNKEL)
	b.kasten(Vector3(0, m.y * 0.5, -0.08), Vector3(m.x, m.y - 0.7, m.z - 0.2), holz, 0.08)
	b.kasten(Vector3(0, m.y - 0.25, 0), Vector3(m.x + 0.3, 0.3, m.z + 0.25), holz, 0.12)
	for q: float in [-1.0, 1.0]:
		b.kasten(Vector3(q * m.x * 0.245, m.y * 0.5, m.z * 0.5 - 0.12), Vector3(m.x * 0.46, m.y - 1.3, 0.16), holz * Color(1.12, 1.12, 1.12, 1), 0.06)
		for e: float in [0.29, 0.7]:
			b.kasten(Vector3(q * m.x * 0.245, m.y * e, m.z * 0.5 - 0.02), Vector3(m.x * 0.33, m.y * 0.31, 0.10), holz * Color(0.86, 0.86, 0.86, 1), 0.05)
		b.kissen(Vector3(q * 0.24, m.y * 0.5, m.z * 0.5 + 0.12), Vector3(0.24, 0.24, 0.24), MESSING)

func _kommode(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["kommode"]
	var holz: Color = [HELL, HOLZ, CREME][s % 3]
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.kasten(Vector3(x * (m.x * 0.5 - 0.25), 0.22, z * (m.z * 0.5 - 0.25)), Vector3(0.26, 0.45, 0.26), DUNKEL, 0.05)
	b.kasten(Vector3(0, m.y * 0.5 + 0.12, -0.04), Vector3(m.x, m.y - 0.6, m.z - 0.12), holz, 0.07)
	b.kasten(Vector3(0, m.y - 0.09, 0), Vector3(m.x + 0.24, 0.18, m.z + 0.16), holz * Color(0.8, 0.8, 0.8, 1), 0.07)
	for r in 3:
		var y := 0.75 + r * 0.66
		b.kasten(Vector3(0, y, m.z * 0.5 - 0.06 + 0.10 * int(r == s % 3)), Vector3(m.x - 0.36, 0.56, 0.16), holz * Color(1.14, 1.14, 1.14, 1), 0.05)
		for x: float in [-1.0, 1.0]:
			b.kissen(Vector3(x * 0.85, y, m.z * 0.5 + 0.10 + 0.10 * int(r == s % 3)), Vector3(0.2, 0.2, 0.2), MESSING)

func _nachttisch(b: Bau, _s: int) -> void:
	var m: Vector3 = MASS["nachttisch"]
	b.kasten(Vector3(0, m.y * 0.5, 0), Vector3(m.x, m.y - 0.2, m.z), HOLZ, 0.08)
	b.kasten(Vector3(0, m.y - 0.08, 0), Vector3(m.x + 0.2, 0.16, m.z + 0.2), HELL, 0.06)
	b.kasten(Vector3(0, 1.5, m.z * 0.5), Vector3(m.x - 0.4, 0.62, 0.14), HELL, 0.05)
	b.kissen(Vector3(0, 1.5, m.z * 0.5 + 0.14), Vector3(0.2, 0.2, 0.2), MESSING)

func _bettteil(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["bettteil"]
	for x: float in [-1.0, 1.0]:
		b.kasten(Vector3(x * (m.x * 0.5 - 0.12), 1.2, 0), Vector3(0.26, 1.0, m.z), HOLZ, 0.07)
		if s % 3 != 1:
			b.kasten(Vector3(x * (m.x * 0.5 - 0.25), 0.55, (1.0 if s % 3 == 2 else -1.0) * (m.z * 0.5 - 0.3)), Vector3(0.5, 1.1, 0.5), DUNKEL, 0.12)
	for k in 4: # Lattenrost
		b.kasten(Vector3(0, 1.55, -m.z * 0.5 + 0.4 + k * 0.72), Vector3(m.x - 0.5, 0.14, 0.42), HELL, 0.04)
	b.kasten(Vector3(0, 1.1, 0), Vector3(0.3, 0.35, m.z), DUNKEL, 0.05)

func _kopfteil(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["kopfteil"]
	var h := m.y if s % 2 == 0 else 2.9
	b.kasten(Vector3(0, h * 0.5 + 0.2, 0), Vector3(m.x - 0.6, h - 0.7, 0.32), HOLZ, 0.1)
	b.kasten(Vector3(0, h - 0.1, 0), Vector3(m.x - 0.2, 0.36, 0.55), HELL, 0.15)
	for x: float in [-1.0, 1.0]:
		b.kasten(Vector3(x * (m.x * 0.5 - 0.22), h * 0.5, 0), Vector3(0.46, h, 0.6), DUNKEL, 0.12)
		b.kissen(Vector3(x * (m.x * 0.5 - 0.22), h + 0.18, 0), Vector3(0.62, 0.55, 0.62), DUNKEL)

func _matratze(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["matratze"]
	b.kasten(Vector3(0, 0.42, 0), Vector3(m.x, 0.8, m.z), LAKEN, 0.24)
	if s % 3 == 0:
		for x: float in [-1.0, 1.0]:
			b.kissen(Vector3(x * 1.4, 1.05, -0.3), Vector3(2.5, 0.8, 1.7), KISSEN, Vector3(-0.18, 0.08 * x, 0))
	else: # die Bettdecke, am Rand umgeschlagen
		b.kasten(Vector3(0, 0.86, 0.02), Vector3(m.x + 0.4, 0.34, m.z + 0.06), DECKE, 0.16)
		for x: float in [-1.0, 1.0]:
			b.kasten(Vector3(x * (m.x * 0.5 + 0.12), 0.45, 0.02), Vector3(0.24, 0.9, m.z + 0.04), DECKE, 0.11)
		if s % 3 == 1:
			b.kasten(Vector3(0, 1.02, -m.z * 0.5 + 0.5), Vector3(m.x + 0.42, 0.22, 0.95), LAKEN, 0.11)

func _stuhl(b: Bau, s: int) -> void:
	var holz: Color = [HELL, HOLZ, KORALLE][s % 3]
	for x: float in [-1.0, 1.0]:
		b.kasten(Vector3(x * 0.76, 0.9, 0.74), Vector3(0.2, 1.8, 0.2), holz, 0.05)
		b.kasten(Vector3(x * 0.76, 1.95, -0.76), Vector3(0.2, 3.9, 0.2), holz, 0.05)
		b.kasten(Vector3(x * 0.76, 0.7, 0), Vector3(0.11, 0.13, 1.4), holz, 0.03)
	b.kasten(Vector3(0, 1.88, 0), Vector3(1.85, 0.2, 1.85), holz, 0.08)
	for y: float in [2.7, 3.2, 3.68]:
		b.kasten(Vector3(0, y, -0.78), Vector3(1.4, 0.3, 0.13), holz, 0.05)
	if s % 4 == 3: # Brunos Hemd über der Lehne
		b.kasten(Vector3(0, 2.85, -0.62), Vector3(1.75, 2.0, 0.22), HEMD, 0.1)
		b.kasten(Vector3(0, 3.92, -0.78), Vector3(1.8, 0.24, 0.5), HEMD, 0.11)
		for x: float in [-1.0, 1.0]:
			b.kasten(Vector3(x * 1.02, 2.6, -0.72), Vector3(0.36, 2.3, 0.3), HEMD, 0.12, Vector3(0, 0, 0.1 * x))

func _tisch(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["tisch"]
	var holz: Color = [HOLZ, HELL, CREME][s % 3]
	b.kasten(Vector3(0, m.y - 0.14, 0), Vector3(m.x, 0.26, m.z), holz, 0.09)
	b.kasten(Vector3(0, m.y - 0.44, 0), Vector3(m.x - 0.7, 0.36, m.z - 0.6), holz * Color(0.8, 0.8, 0.8, 1), 0.05)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.kasten(Vector3(x * (m.x * 0.5 - 0.3), (m.y - 0.3) * 0.5, z * (m.z * 0.5 - 0.3)), Vector3(0.28, m.y - 0.3, 0.28), holz, 0.07)

func _regal(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["regal"]
	var z := RandomNumberGenerator.new()
	z.seed = 70 + s
	for x: float in [-1.0, 1.0]:
		b.kasten(Vector3(x * (m.x * 0.5 - 0.09), m.y * 0.5, 0), Vector3(0.18, m.y, m.z), HOLZ, 0.05)
	b.kasten(Vector3(0, m.y * 0.5, -m.z * 0.5 + 0.06), Vector3(m.x - 0.2, m.y - 0.2, 0.08), DUNKEL, 0.03)
	for r in 5:
		var y := 0.2 + r * (m.y - 0.35) / 4.0
		b.kasten(Vector3(0, y, 0), Vector3(m.x - 0.2, 0.16, m.z), HOLZ, 0.04)
		var x := -m.x * 0.5 + 0.3
		while r < 4 and x < m.x * 0.5 - 0.5:
			var d := z.randf_range(0.14, 0.3)
			var h := z.randf_range(0.75, 1.2)
			if z.randf() < 0.86:
				b.kasten(Vector3(x + d * 0.5, y + 0.08 + h * 0.5, z.randf_range(0.0, 0.14)), Vector3(d, h, 0.82), [PETROL, KORALLE, CREME, HELL, Color(0.14, 0.2, 0.34, 0.75), Color(0.45, 0.33, 0.08, 0.75)][z.randi() % 6], 0.03, Vector3(0, 0, -0.18 if z.randf() < 0.1 else 0.0))
			x += d + 0.02

func _waschbecken(b: Bau, _s: int) -> void:
	b.kasten(Vector3(0, 1.1, -0.2), Vector3(0.8, 2.2, 0.8), WEISS, 0.3)
	b.kasten(Vector3(0, 2.5, 0), Vector3(2.6, 0.75, 1.9), WEISS, 0.3)
	b.kissen(Vector3(0, 2.84, 0.1), Vector3(1.9, 0.12, 1.2), Color(0.45, 0.5, 0.52, 0.25))
	b.kasten(Vector3(0, 3.2, -0.7), Vector3(0.2, 0.7, 0.2), STAHL, 0.08)
	b.kasten(Vector3(0, 3.5, -0.4), Vector3(0.18, 0.18, 0.75), STAHL, 0.07)
	for x: float in [-1.0, 1.0]:
		b.kissen(Vector3(x * 0.5, 3.05, -0.7), Vector3(0.32, 0.26, 0.32), KORALLE if x > 0 else PETROL)

func _herd(b: Bau, _s: int) -> void:
	var m: Vector3 = MASS["herd"]
	b.kasten(Vector3(0, m.y * 0.5, 0), Vector3(m.x, m.y - 0.1, m.z), CREME, 0.12)
	b.kasten(Vector3(0, 1.25, m.z * 0.5), Vector3(m.x - 0.5, 1.5, 0.16), Color(0.06, 0.06, 0.07, 0.25), 0.07)
	b.kasten(Vector3(0, 2.2, m.z * 0.5 + 0.16), Vector3(m.x - 0.6, 0.13, 0.13), STAHL, 0.05)
	for k in 4:
		b.kissen(Vector3(-0.9 + 0.6 * k, 2.6, m.z * 0.5 + 0.06), Vector3(0.3, 0.3, 0.2), KORALLE)
		b.kasten(Vector3(-0.62 + 1.24 * (k % 2), m.y, -0.55 + 1.1 * (k / 2)), Vector3(0.95, 0.12, 0.95), Color(0.07, 0.07, 0.08, 0.25), 0.05)

func _wandstueck(b: Bau, s: int) -> void:
	var m: Vector3 = MASS["wandstueck"]
	if s % 3 == 2: # Badfliesen
		b.kasten(Vector3(0, m.y * 0.5, -0.1), Vector3(m.x, m.y, 0.3), CREME, 0.05)
		for y in 5:
			for x in 4:
				b.kasten(Vector3(-1.5 + x, 0.55 + y * 1.06, 0.1), Vector3(0.94, 1.0, 0.14), WEISS if (x + y) % 3 else PETROL, 0.05)
		return
	var f: Color = PETROL if s % 3 == 0 else KORALLE.lerp(CREME, 0.5)
	b.kasten(Vector3(0, m.y * 0.5, 0), Vector3(m.x, m.y, 0.36), Color(f, 0.75), 0.05)
	b.kasten(Vector3(0, 0.45, 0.06), Vector3(m.x, 0.9, 0.4), CREME, 0.05)
	b.kasten(Vector3(0, 0.95, 0.1), Vector3(m.x, 0.14, 0.46), CREME, 0.05)
	for x in 3: # Bretter, wo der Putz fehlt
		b.kasten(Vector3(-1.2 + x * 1.2, m.y * 0.5, -0.2), Vector3(0.9, m.y - 0.1, 0.12), HELL, 0.03)
	if s % 2:
		b.kasten(Vector3(0.2, 3.4, 0.24), Vector3(1.5, 1.9, 0.12), MESSING, 0.05)
		b.kasten(Vector3(0.2, 3.4, 0.29), Vector3(1.2, 1.6, 0.1), LAKEN, 0.03)

func _kissen(b: Bau, _s: int) -> void:
	b.kissen(Vector3(0, 0.4, 0), MASS["kissen"], KISSEN)

# ---------- Hausrat, auf 1 m gerechnet, Ursprung in der Mitte ----------

func _socke(b: Bau, _s: int) -> void:
	b.kasten(Vector3(-0.12, 0.12, 0), Vector3(0.30, 0.62, 0.17), Color(0.85, 0.85, 0.85, 0.5), 0.085)
	b.kasten(Vector3(0.12, -0.2, 0), Vector3(0.66, 0.26, 0.18), Color(0.85, 0.85, 0.85, 0.5), 0.09)
	b.kasten(Vector3(-0.12, 0.40, 0), Vector3(0.34, 0.16, 0.20), Color(1.5, 1.4, 1.2, 0.5), 0.07)

func _buch(b: Bau, _s: int) -> void:
	b.kasten(Vector3.ZERO, Vector3(0.74, 0.17, 0.92), Color(1.3, 1.25, 1.1, 0.75), 0.02)
	for y: float in [-1.0, 1.0]:
		b.kasten(Vector3(0.01, y * 0.10, 0), Vector3(0.82, 0.045, 1.0), Color(0.8, 0.8, 0.8, 0.75), 0.02)
	b.kasten(Vector3(-0.39, 0, 0), Vector3(0.06, 0.22, 1.0), Color(0.7, 0.7, 0.7, 0.75), 0.025)

func _loeffel(b: Bau, _s: int) -> void:
	b.kissen(Vector3(0.32, 0, 0), Vector3(0.44, 0.13, 0.32), Color(0.9, 0.9, 0.9, 0.25))
	b.kasten(Vector3(-0.18, 0.02, 0), Vector3(0.68, 0.06, 0.08), Color(0.9, 0.9, 0.9, 0.25), 0.028)
	b.kissen(Vector3(-0.5, 0.02, 0), Vector3(0.18, 0.07, 0.14), Color(0.9, 0.9, 0.9, 0.25))

func _schublade(b: Bau, _s: int) -> void:
	var h := Color(1.0, 0.9, 0.8, 1.0)
	b.kasten(Vector3(0, -0.2, 0), Vector3(0.9, 0.06, 0.7), h, 0.02)
	for q: float in [-1.0, 1.0]:
		b.kasten(Vector3(q * 0.44, -0.02, 0), Vector3(0.06, 0.4, 0.72), h, 0.02)
		b.kasten(Vector3(0, -0.02, q * 0.34), Vector3(0.96 if q > 0 else 0.86, 0.42, 0.06), h, 0.02)
	b.kissen(Vector3(0, 0, 0.41), Vector3(0.14, 0.14, 0.12), MESSING * 1.6)

func _flocke(b: Bau, _s: int) -> void:
	for k in 5:
		var w := k * 2.4
		b.kissen(Vector3(cos(w) * 0.24, 0.05 * sin(k * 5.0), sin(w) * 0.24), Vector3(0.52, 0.34, 0.5), Color(0.62, 0.6, 0.63, 0.5), Vector3(k, w, 0))
