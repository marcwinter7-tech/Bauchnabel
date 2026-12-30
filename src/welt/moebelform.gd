class_name Moebelform
extends RefCounted
## Netze für Brunos Möbel und Hausrat aus gestein_moebel.glb und gestein_hausrat.glb (Knoten <form>_<spielart>_nah und _fern,
## gebaut von schicht_17_moebel.py). Der Ursprung liegt am Boden, Hausrat ist auf 1 m gerechnet mit dem Ursprung in der Mitte.
## Alpha der Eckpunktfarbe ist das Material: 1 Holz, 0.75 Lack, 0.5 Stoff, 0.25 Keramik.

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

static var _netze: Dictionary = {}

static func gibt_es(form: String) -> bool:
	return MASS.has(form) or form in HAUSRAT

static func netz(form: String, fein := true, spielart := 0) -> Mesh:
	if _netze.is_empty():
		for datei: String in ["gestein_moebel", "gestein_hausrat"]:
			var n: Node = (load("res://assets/modelle/%s.glb" % datei) as PackedScene).instantiate()
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				_netze[String(m.name)] = m.mesh
			n.free()
	var arten := 0
	while _netze.has("%s_%d_nah" % [form, arten]):
		arten += 1
	return _netze["%s_%d_%s" % [form, spielart % arten, "nah" if fein else "fern"]]

## Netze aus dem Programm in denselben Farben, für alles, wofür es noch kein Modell gibt (Kleinstadt)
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
