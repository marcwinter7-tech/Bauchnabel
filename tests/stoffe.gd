class_name Stoffpruefung
extends RefCounted
## Sucht grellrosa Notstoffe: Jeder Stoffname in den Modellen und jeder im Programm verlangte Name muss in look.gd stehen.

const NOT := Color("#ff00ff")

## Diese Modelle bekommen ihren Stoff vom Look-Code, nicht über den Namen im Modell.
const UMGEBUNG: Array[String] = ["lametta.glb", "rostbogen.glb", "piercingring.glb", "tolle.glb", "badeente.glb", "bauch.glb", "haar.glb", "kette.glb", "metallstachel.glb", "tal.glb", "urfussel.glb", "wand.glb", "schlammbatzen.glb", "schlamminsel.glb", "milbenhaus.glb", "milbenkruste.glb", "milbenstadt_teile.glb", "schaumdecke.glb",
	"amboss.glb", "wolkenbank.glb"] # die Wolken kleidet WolkenPlatzhalter ein

static func fehlt(name: String) -> bool:
	for w: bool in [false, true]:
		var m := Look.stoff(name, w) as ShaderMaterial
		if m and m.get_shader_parameter("farbe") is Color and (m.get_shader_parameter("farbe") as Color).is_equal_approx(NOT):
			return true
	return false

## Modell -> fehlende Namen
static func modelle() -> Dictionary:
	var aus := {}
	for d in ResourceLoader.list_directory("res://assets/modelle"):
		if not d.ends_with(".glb") or not _benutzt(d.get_basename()):
			continue
		var t := (load("res://assets/modelle/" + d) as PackedScene).instantiate()
		for n in Look.netze(t):
			for i in n.mesh.get_surface_count():
				var m: Material = n.mesh.surface_get_material(i)
				var na := m.resource_name if m else "Creme"
				if fehlt(na) and not (aus.has(d) and na in aus[d]):
					aus[d] = aus.get(d, []) + [na]
		t.free()
	return aus

## Jeder Text in Anführungszeichen, der in einer Zeile mit Look.stoff( steht
static func programm() -> Array[String]:
	var aus: Array[String] = []
	var worte := RegEx.create_from_string("\"([A-Z][A-Za-z]+)\"(?!, true, false)")
	for ordner: String in ["res://src/welt", "res://src/oberflaeche"]:
		for d in DirAccess.get_files_at(ordner):
			if d.ends_with(".gd"):
				for zeile in FileAccess.get_file_as_string(ordner + "/" + d).split("\n"):
					if "Look.stoff(" in zeile:
						for w in worte.search_all(zeile):
							if fehlt(w.get_string(1)):
								aus.append(d + ": " + w.get_string(1))
	return aus

## Alles, was gerade im Bild hängt: Netze ganz ohne Stoff oder mit dem Notstoff
static func szene(k: Node, aus: Array[String] = []) -> Array[String]:
	var n := k as GeometryInstance3D
	if n and n.is_visible_in_tree() and (n is MeshInstance3D or n is MultiMeshInstance3D) and n.material_override == null:
		var netz: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if (n as MultiMeshInstance3D).multimesh else null)
		if netz:
			for i in netz.get_surface_count():
				var m := (n as MeshInstance3D).get_active_material(i) if n is MeshInstance3D else netz.surface_get_material(i)
				if m == null or _rosa(m) or (m is StandardMaterial3D and m.resource_path == "" and m.resource_name.contains("_") and m.resource_name.ends_with("_1")):
					aus.append(str(n.get_path()) + " " + (m.resource_name if m else "OHNE"))
	elif n and n.is_visible_in_tree() and _rosa(n.material_override):
		aus.append(str(n.get_path()))
	for c in k.get_children():
		szene(c, aus)
	return aus

static func _rosa(m: Material) -> bool:
	return m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("farbe") is Color and ((m as ShaderMaterial).get_shader_parameter("farbe") as Color).is_equal_approx(NOT)

static var _quelltext := ""

## Modelle für spätere Schichten liegen schon bereit, ihre Stoffe folgen. Geprüft wird, was das Spiel schon lädt.
static func _benutzt(name: String) -> bool:
	if _quelltext == "":
		for ordner: String in ["res://src/welt", "res://src/oberflaeche", "res://src/logik"]:
			for d in DirAccess.get_files_at(ordner):
				if d.ends_with(".gd"):
					_quelltext += FileAccess.get_file_as_string(ordner + "/" + d)
	if name.begins_with("funde_"):
		return int(name.trim_prefix("funde_")) <= Spiel.LETZTE_SCHICHT
	return "\"" + name.trim_suffix("_fern").trim_suffix("_welt") + "\"" in _quelltext or name.begins_with("gestein_")
