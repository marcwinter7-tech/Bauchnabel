class_name Lagerausbau
extends Node3D
## Das Lager wächst mit: Nach jeder geschafften Schicht steht etwas Neues da. Wird von lager.gd angelegt.

## Name: [Ort, haarfreier Umkreis, ab so vielen geschafften Schichten, Radius zum Drumherumgehen]
const TEILE := {
	"garage": [Vector2(18.8, 33.0), 6.0, 4, 3.4],
	"hundehuette": [Vector2(15.4, 37.4), 2.6, 4, 1.5],
	"badeteich": [Vector2(8.0, 41.5), 5.6, 4, 3.6],
}

var welt: Welt
var _da: Dictionary = {}               # Name -> [Node3D, Ruheort, Feder]

static func freie_stellen(geschafft: int) -> Array[Vector3]: # x, Radius, z
	var l: Array[Vector3] = []
	for name: String in TEILE:
		if geschafft >= int(TEILE[name][2]):
			l.append(Vector3(TEILE[name][0].x, TEILE[name][1], TEILE[name][0].y))
	return l

func hindernisse() -> Array[Vector3]:
	var l: Array[Vector3] = []
	for name: String in _da:
		l.append(Vector3(TEILE[name][0].x, TEILE[name][3], TEILE[name][0].y))
	return l

func aufbauen() -> void:
	for name: String in TEILE:
		if Spiel.stand.geschafft >= int(TEILE[name][2]):
			_stellen(name)

## Mitten im Spiel: Neues ploppt auf, Haare an der Stelle machen Platz.
func wachsen() -> bool:
	var neu := false
	for name: String in TEILE:
		if not _da.has(name) and Spiel.stand.geschafft >= int(TEILE[name][2]):
			neu = true
			var o: Vector2 = TEILE[name][0]
			welt.haarfeld.raeumen(Vector3(o.x, 0, o.y), TEILE[name][1])
			welt.flaum.maehen(Vector3(o.x, welt.gelaende.hoehe(o.x, o.y), o.y), TEILE[name][1])
			_stellen(name)
			(_da[name][2] as Feder).x = Vector3.ONE * -1.0
	return neu

func _stellen(name: String) -> void:
	var o: Vector2 = TEILE[name][0]
	var g := welt.gelaende
	var n: Node3D = load(Look.M + name + ".glb").instantiate()
	Look.einkleiden(n)
	Look.lampen(n)
	add_child(n)
	# Der Bauch ist rund: nach der Neigung über die ganze Breite kippen, sonst versinkt eine Seite
	var neigung := Vector3(g.hoehe(o.x - 3.0, o.y) - g.hoehe(o.x + 3.0, o.y), 6.0, g.hoehe(o.x, o.y - 3.0) - g.hoehe(o.x, o.y + 3.0)).normalized()
	n.basis = Basis(Quaternion(Vector3.UP, neigung)) * Basis(Vector3.UP, atan2(Gelaende.START.x - o.x, Gelaende.START.y - o.y))
	_da[name] = [n, Vector3(o.x, g.hoehe(o.x, o.y) - Lager.SENKEN, o.y), Feder.new(150.0, 9.0), n.basis]
	match name:
		"garage":
			if Kaeufe.stufe(Spiel.stand, "saugmobil") > 0 and Spiel.stand.schicht_nr != 4:
				_bewohner(n, "Stellplatz", "saugmobil", 1.0)
		"badeteich":
			_bewohner(n, "Ente", "badeente", 0.0)

## mass = 1 lässt die Größe, 0 passt das Modell auf 1,5 m ein
func _bewohner(haus: Node3D, marker: String, datei: String, mass: float) -> void:
	var m := haus.find_child(marker, true, false) as Node3D
	var n := Modelle.laden(datei)
	if m == null or n == null:
		return
	if mass == 0.0:
		var lang := 0.1
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			lang = maxf(lang, mi.get_aabb().get_longest_axis_size())
		mass = 1.5 / lang
	for mi: Node3D in n.find_children("Kollision*", "", true, false): # nur zum Rechnen da
		mi.visible = false
	n.scale = Vector3.ONE * mass
	m.add_child(n)

func _process(dt: float) -> void:
	for name: String in _da:
		var d: Array = _da[name]
		var o: Vector2 = TEILE[name][0]
		var n := d[0] as Node3D
		n.position = (d[1] as Vector3) + Vector3.UP * welt.gelaende.versatz(o.x, o.y)
		var f := d[2] as Feder
		if f.x != Vector3.ZERO:
			n.basis = (d[3] as Basis).scaled(Vector3.ONE * maxf(0.02, 1.0 + f.schritt(dt).x))
			if f.x.length() + f.v.length() < 0.002:
				f.x = Vector3.ZERO
				n.basis = d[3]
