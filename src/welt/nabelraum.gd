class_name Nabelraum
extends Node3D
## Der Raum einer Schicht im Nabel: Licht der Tiefe, Strahl von oben, Laternen an der Wand. Aussehen: assets/look.gd.

const STRAHL_WIEGEN := deg_to_rad(1.4) # so weit wandert der Strahl mit dem Atem

const STRAHL_KRAFT := 0.35               # oben scheint die Sonne noch mit herein, sonst wird der helle Boden weiß

const WAND_OBEN := -2.0                  # hinter der Hautlippe fangen die Falten an
const KRAGEN := 19.5                     # wie die Rückwand in Look.wand_bauen

var welt: Welt
var hinauf := 0.0                    # Regenbogenschnitt: Die Scheibe sinkt, im Bild steigt der Raum
var kram: Wandkram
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
	Look.schlammrand(-999.0, -999.0) # sonst nimmt man den Schlamm aus Schicht 4 in jede tiefere mit. Der See setzt ihn neu
	Look.wand_fundgrube(t.fundgrube)
	w.kulisse.sonne().light_energy = w.kulisse.sonnenkraft() # vielleicht kratzte sich Bruno noch, als die Schicht durchbrach
	w.gelaende.tief = t.nr >= 3
	w.gelaende.stadt = t.milben
	w.gelaende.himmel = t.himmel
	w.kulisse.nabel_oeffnen(t.nr >= 3)
	if t.nr >= 3:
		kram = Wandkram.new()
		kram.aufbauen(w, t)
		add_child(kram)
		_unten = WAND_OBEN
		tiefer(-t.tiefe if not t.himmel else Gelaende.DECKE + 2.0)
		kragen(w.gelaende)
	_licht = Look.nabel_licht(self, t.nr)
	if t.himmel: # draußen scheint die Sonne, siehe himmelsblick.gd
		_licht["strahl"].visible = false
		for l: OmniLight3D in _licht["laternen"]:
			l.visible = false
	_licht["strahl"].light_energy *= STRAHL_KRAFT if t.nr == 2 else 1.0
	_strahl_ruhe = _licht["strahl"].basis
	for l: OmniLight3D in _licht["laternen"]:
		l.light_energy *= UFER_KRAFT if t.nr == 4 else 1.0
		_laternen_ruhe.append(l.position.y)

func lichter() -> Dictionary:
	return _licht

func _process(_dt: float) -> void:
	var g := welt.gelaende
	position.y = g.luft + hinauf # sonst klafft beim Niesen ein Spalt unter der Hautlippe
	var a := g.atem_phase - 0.6
	_licht["strahl"].basis = Basis(Vector3.RIGHT, sin(a) * STRAHL_WIEGEN) * Basis(Vector3.BACK, cos(a * 0.7) * STRAHL_WIEGEN) * _strahl_ruhe
	for i in _laternen_ruhe.size():
		var l: OmniLight3D = _licht["laternen"][i]
		l.position.y = _laternen_ruhe[i] + g.versatz(l.position.x, l.position.z) - g.luft

## Wo der Hautrand flach ausläuft, sieht man steil von unten zwischen Haut und Wand hindurch. Dort steht hinter der Naht noch ein
## Streifen Wand, überall knapp unter der Haut, damit er von oben nie hervorschaut.
func kragen(g: Gelaende) -> void:
	const TEILE := 180
	var punkte := PackedVector3Array()
	var normalen := PackedVector3Array()
	for i in TEILE:
		var ecken: Array[Vector3] = []
		for q in 2:
			var hin := Vector3(sin(TAU * (i + q) / TEILE), 0, cos(TAU * (i + q) / TEILE)) * KRAGEN
			var oben := g.haut(hin.x, hin.z) - 0.12
			ecken.append(hin + Vector3.UP * (WAND_OBEN - 0.5))
			ecken.append(hin + Vector3.UP * maxf(oben, WAND_OBEN - 0.5))
		if maxf(ecken[1].y, ecken[3].y) <= WAND_OBEN - 0.45:
			continue
		for e: int in [0, 3, 1, 0, 2, 3]:
			punkte.append(ecken[e])
			normalen.append(-(ecken[e] * Vector3(1, 0, 1)).normalized())
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = punkte
	a[Mesh.ARRAY_NORMAL] = normalen
	var m := MeshInstance3D.new()
	m.name = "Kragen"
	m.mesh = ArrayMesh.new()
	(m.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.material_override = Look.material("wand")
	add_child(m)

## Baut die Wand nach unten weiter, bis sie den Boden erreicht.
func tiefer(bis: float) -> void:
	while _unten > bis:
		var wand := Look.wand_bauen(self, _unten, _unten - 14.0, _nr, 3 + roundi(-_unten))
		if kram: # die Randprüfung baut nur die nackte Wand
			kram.dazu(wand)
		_unten -= 14.0
	if bis < -60.0 and _nr == 3:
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
