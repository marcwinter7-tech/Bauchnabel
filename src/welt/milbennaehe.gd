class_name Milbennaehe
extends Node3D
## Die nächsten Milben jeder Menge bekommen die schöne Fassung mit Augen, Fell und Ringelsocken, die einfachen kommen erst mit Abstand.
## Alle zusammen sind ein Sammelnetz (milbe_nah.gdshader), das kostet einen Aufruf und keine Rechenzeit für Knochen.
## Milbenvolk ruft zeigen() je Bild selbst auf, weil dort die Plätze wechseln. Mengen mit festen Plätzen meldet man mit menge() an.

const PLAETZE := 80
const VIELE := 40                     # so viele schöne Milben aus angemeldeten Mengen
const WEIT_M := 13.0
const BLENDET_S := 0.35
const SUCHT_S := 0.2
const TEILE := ["", "nuss", "erbse", "zylinder", "party", "gasmaske", "klammer"] # Reihenfolge wie Milbenvolk.HUETE

static var _netze: Dictionary = {}

var welt: Welt
var klammern := false                 # alle tragen Wäscheklammern
var _mm: Array[MultiMesh] = []
var _n := PackedInt32Array()
var _mengen: Array = []               # [MultiMeshInstance3D, Hut]
var _nah: Dictionary = {}             # Menge -> {Platz: Überblendung}
var _soll: Dictionary = {}            # Menge -> {Platz: true}
var _uhr := 0.0

func _ready() -> void:
	process_priority = 100             # erst, wenn alle Mengen gestellt sind
	_n.resize(TEILE.size())
	for t: String in TEILE:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.use_colors = true
		m.mesh = netz(t)
		m.instance_count = PLAETZE
		for k in PLAETZE:
			m.set_instance_color(k, Color.WHITE)
		m.visible_instance_count = 0
		var i := MultiMeshInstance3D.new()
		i.multimesh = m
		i.material_override = Look.material("milbe_nah")
		i.custom_aabb = AABB(Vector3(-25, -140, -25), Vector3(90, 160, 90))
		add_child(i)
		_mm.append(m)

## Eine Milbe in diesem Bild schön zeichnen. da = 0 bis 1, wie weit sie schon eingeblendet ist
func zeigen(hut: int, t: Transform3D, zusatz: Color, da: float) -> void:
	if _n[0] >= PLAETZE:
		return
	zusatz.r += 8.0 * ceilf(clampf(da, 0.0, 1.0) * 64.0)
	_setzen(0, t, zusatz)
	if hut > 0:
		_setzen(hut, t, zusatz)
	if klammern:
		_setzen(6, t, zusatz)

func _setzen(teil: int, t: Transform3D, zusatz: Color) -> void:
	_mm[teil].set_instance_transform(_n[teil], t)
	_mm[teil].set_instance_custom_data(_n[teil], zusatz)
	_n[teil] += 1

## Eine Menge aus einfachen Milben, in der jede ihren festen Platz hat
func menge(bild: MultiMeshInstance3D, hut: String) -> void:
	_mengen.append([bild, TEILE.find(hut)])
	for k in bild.multimesh.instance_count:
		bild.multimesh.set_instance_color(k, Color.WHITE)

func _process(dt: float) -> void:
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = SUCHT_S
		_suchen()
	for q: Array in _mengen:
		if not is_instance_valid(q[0]):
			continue
		var b: MultiMeshInstance3D = q[0]
		var nah: Dictionary = _nah.get(b, {})
		var soll: Dictionary = _soll.get(b, {})
		for k: int in soll:
			if not nah.has(k):
				nah[k] = 0.0
		for k: int in nah.keys():
			var da: float = move_toward(nah[k], 1.0 if soll.has(k) else 0.0, dt / BLENDET_S)
			nah[k] = da
			b.multimesh.set_instance_color(k, Color(1, 1, 1, deckung(da)))
			if da <= 0.0:
				nah.erase(k)
			else:
				zeigen(q[1], b.global_transform * b.multimesh.get_instance_transform(k), b.multimesh.get_instance_custom_data(k), da)
		if not nah.is_empty() or _nah.has(b):
			_nah[b] = nah
	for t in _mm.size():
		_mm[t].visible_instance_count = _n[t]
		_n[t] = 0

## Was die einfache Fassung als Farbwert a bekommt, solange die schöne da ist: 1 = allein, -1 = darunter etwas schmaler, 0 = weg
static func deckung(da: float) -> float:
	return 1.0 if da <= 0.0 else 0.0 if da >= 1.0 else -1.0

func _suchen() -> void:
	_soll.clear()
	for q: Array in _mengen.duplicate():
		if not is_instance_valid(q[0]):
			_mengen.erase(q)
	for b: Variant in _nah.keys():
		if not is_instance_valid(b):
			_nah.erase(b)
	if _mengen.is_empty() or welt.ich == null:
		return
	var auge := welt.ich.auge()
	var liste := PackedInt64Array()     # Abstand in mm, Menge und Platz in einer Zahl, das sortiert schnell
	for i in _mengen.size():
		var b: MultiMeshInstance3D = _mengen[i][0]
		if not b.is_visible_in_tree():
			continue
		var mm := b.multimesh
		var hier := b.global_transform.affine_inverse() * auge
		var da: Dictionary = _nah.get(b, {})
		for k in mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count:
			var t := mm.get_instance_transform(k)
			var d := t.origin.distance_squared_to(hier)
			if d < WEIT_M * WEIT_M and t.basis.y.length_squared() > 0.06: # versunkene zählen nicht
				liste.append(int((sqrt(d) - (1.0 if da.has(k) else 0.0) + 1.0) * 1000.0) * 1000000 + i * 10000 + k)
	liste.sort()
	for z in liste.slice(0, VIELE):
		var b: MultiMeshInstance3D = _mengen[z % 1000000 / 10000][0]
		if not _soll.has(b):
			_soll[b] = {}
		_soll[b][z % 10000] = true

# ---------- Das Netz ----------

## Der Körper ("") oder ein einzelner Hut, aus der mittleren Fassung der großen Figur zusammengesetzt
static func netz(was: String) -> Mesh:
	if _netze.is_empty():
		_bauen()
	return _netze[was]

static func _bauen() -> void:
	var fig: Node3D = (load("res://assets/modelle/milbe_mittel.glb") as PackedScene).instantiate()
	var ap: AnimationPlayer = fig.find_child("AnimationPlayer", true, false)
	ap.play("ruhe")
	ap.seek(0.0, true)
	var sammel := {}
	for t: String in TEILE:
		sammel[t] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array(), PackedFloat32Array(), PackedInt32Array()]
	for n: MeshInstance3D in fig.find_children("*", "MeshInstance3D", true, false):
		var name := String(n.name)
		var ziel := name.trim_prefix("Hut_").to_lower() if name.begins_with("Hut_") or name == "Klammer" else ""
		if name in ["Koffer", "Zunge", "Hut_schirm"]:
			continue
		var t := n.transform
		var p := n.get_parent()
		while p != fig:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		for s in n.mesh.get_surface_count():
			_dazu(sammel[ziel], n.mesh, s, t, name)
	fig.free()
	for t: String in TEILE:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = sammel[t][0]
		a[Mesh.ARRAY_NORMAL] = sammel[t][1]
		a[Mesh.ARRAY_COLOR] = sammel[t][2]
		a[Mesh.ARRAY_CUSTOM0] = sammel[t][3]
		a[Mesh.ARRAY_CUSTOM1] = sammel[t][4]
		a[Mesh.ARRAY_INDEX] = sammel[t][5]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		_netze[t] = m

static func _dazu(z: Array, quelle: Mesh, flaeche: int, t: Transform3D, name: String) -> void:
	var a := quelle.surface_get_arrays(flaeche)
	var stoff := quelle.surface_get_material(flaeche).resource_name.trim_prefix("X_")
	var feld: float = {"Pelz": 0.0, "Strick": 1.0, "Kullerauge": 2.0}.get(stoff, 3.0)
	var arm := name.begins_with("Arm")
	var werte: Array = Look.STOFFE.get(stoff, ["#fff2d0", 0.3])
	var farbe := Color(werte[0]).srgb_to_linear()
	var bein := (name.get_slice("_", 1).to_int() + 1) * 0.1 if name.begins_with("Bein") else 0.0
	var ab: int = z[0].size()
	var norm := t.basis.inverse().transposed()
	for i in a[Mesh.ARRAY_VERTEX].size():
		var v: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		var p := t * v
		z[0].append(p)
		z[1].append((norm * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
		z[2].append(a[Mesh.ARRAY_COLOR][i])
		var kopf := 0.0 if bein > 0.0 or arm else 1.0 if name != "Koerper" else smoothstep(0.16, 0.34, p.y)
		z[3].append_array([feld, bein, kopf, werte[1]])
		var teil := p - t.origin if arm else v if feld == 2.0 else Vector3(farbe.r, farbe.g, farbe.b)
		z[4].append_array([teil.x, teil.y, teil.z, 1.0 if arm else 0.0])
	for i: int in a[Mesh.ARRAY_INDEX]:
		z[5].append(ab + i)
