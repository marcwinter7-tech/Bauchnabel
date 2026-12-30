class_name Nabelraum
extends Node3D
## Der Raum einer Schicht im Nabel: Licht der Tiefe, Strahl von oben, Laternen an der Wand. Aussehen: assets/look.gd.

const STRAHL_WIEGEN := deg_to_rad(1.4) # so weit wandert der Strahl mit dem Atem

const STRAHL_KRAFT := 0.35               # oben scheint die Sonne noch mit herein, sonst wird der helle Boden weiß

const WAND_OBEN := -2.0                  # hinter der Hautlippe fangen die Falten an

var welt: Welt
var _nr := 2
var _unten := 0.0
var _licht: Dictionary
const UFER_KRAFT := 2.1               # Schicht 4: sonst versinken Ufer und Wand im Schwarz
var _strahl_ruhe: Basis
var _laternen_ruhe: Array[float] = []

func aufbauen(w: Welt, t: Thema) -> void:
	welt = w
	_nr = t.nr
	Look.tiefe_setzen(t.nr)
	w.gelaende.tief = t.nr >= 3
	w.kulisse.nabel_oeffnen(t.nr >= 3)
	if t.nr >= 3:
		_unten = WAND_OBEN
		tiefer(-t.tiefe)
	_licht = Look.nabel_licht(self, t.nr)
	_licht["strahl"].light_energy *= STRAHL_KRAFT if t.nr == 2 else 1.0
	_strahl_ruhe = _licht["strahl"].basis
	for l: OmniLight3D in _licht["laternen"]:
		l.light_energy *= UFER_KRAFT if t.nr == 4 else 1.0
		_laternen_ruhe.append(l.position.y)

func _process(_dt: float) -> void:
	var g := welt.gelaende
	position.y = g.luft # sonst klafft beim Niesen ein Spalt unter der Hautlippe
	var a := g.atem_phase - 0.6
	_licht["strahl"].basis = Basis(Vector3.RIGHT, sin(a) * STRAHL_WIEGEN) * Basis(Vector3.BACK, cos(a * 0.7) * STRAHL_WIEGEN) * _strahl_ruhe
	for i in _laternen_ruhe.size():
		var l: OmniLight3D = _licht["laternen"][i]
		l.position.y = _laternen_ruhe[i] + g.versatz(l.position.x, l.position.z) - g.luft

## Baut die Wand nach unten weiter, bis sie den Boden erreicht.
func tiefer(bis: float) -> void:
	while _unten > bis:
		var wand := Look.wand_bauen(self, _unten, _unten - 14.0, _nr, 3 + roundi(-_unten))
		for n: GeometryInstance3D in wand.find_children("*", "GeometryInstance3D", true, false): # auf den Boden kommt nur Licht, das an der Wand schon vorbei ist
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_unten -= 14.0
	if bis < -60.0:
		var see := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(40, 40)
		p.subdivide_width = 40
		p.subdivide_depth = 40
		# Die Eckpunktfarbe ist das Licht, das der Schlamm von selbst abgibt: hier unten fast keins
		var a := p.get_mesh_arrays()
		var licht := PackedColorArray()
		licht.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		licht.fill(Color(0.3, 0.26, 0.24))
		a[Mesh.ARRAY_COLOR] = licht
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		see.mesh = m
		see.material_override = Look.material("schlamm")
		see.position.y = Chipboden.SEE
		add_child(see)
