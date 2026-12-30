class_name Modelle
extends RefCounted
## Lädt Blender-Modelle und zieht ihnen die Oberflächen aus look.gd an.

const ORDNER := "res://assets/modelle/"

static func da(name: String) -> bool:
	return ResourceLoader.exists(ORDNER + name + ".glb")

static func laden(name: String, werkzeug := false) -> Node3D:
	if not da(name):
		return null
	var n: Node3D = (load(ORDNER + name + ".glb") as PackedScene).instantiate()
	Look.einkleiden(n, werkzeug)
	return n

## Zieht einer Figur ein Kleidungsstück an: Was im Modell unter "Koerper", "Arm_L" und so weiter hängt, kommt an den gleichnamigen Knoten der Figur.
static func anziehen(figur: Node3D, name: String, werkzeug := false) -> void:
	var n := laden(name, werkzeug)
	if n == null:
		return
	for von: Node in n.get_children():
		var ziel := figur.find_child(von.name, true, false)
		if ziel:
			for teil: Node in von.get_children():
				teil.owner = null
				teil.reparent(ziel, false)
	n.free()
