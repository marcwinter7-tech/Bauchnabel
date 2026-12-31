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
	var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		Nachlauf.an(ap, 0.06)
	return n
