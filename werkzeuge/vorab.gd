extends Node
## Sammelt vor dem Bauen jede Oberfläche des Spiels in einer Szene (assets/vorab.scn, nicht im Repository).
## Grund: Godot übersetzt beim Export nur Shader, die in einer gespeicherten Szene stecken. Unsere entstehen fast alle erst im Spiel.
## Das Spiel selbst lädt die Szene nie. Aufruf über werkzeuge/bauen.sh.

var _funde := {}

func _ready() -> void:
	Einstellungen.werte["qualitaet"] = 2
	Spiel.speichern_erlaubt = false
	DirAccess.remove_absolute(Aufwaermen.VORAB)
	for m in Aufwaermen.liste():
		_nehmen(m)
	for d in DirAccess.get_files_at("res://src/oberflaeche"): # Blenden und Wellen, die nur kurz zu sehen sind
		if d.ends_with(".gdshader"):
			var m := ShaderMaterial.new()
			m.shader = load("res://src/oberflaeche/" + d)
			_nehmen(m)
	print("Vorab: %d aus der Liste" % _funde.size())
	add_child(load("res://src/oberflaeche/start.tscn").instantiate())
	await _schauen("Menü")
	for nr in range(1, Spiel.LETZTE_SCHICHT + 1):
		Spiel.neues_spiel(97)
		if nr > 1:
			Ausgangsstand.setzen(nr, 0.0)
		add_child(load("res://src/oberflaeche/spielszene.tscn").instantiate())
		await _schauen("Schicht %d" % nr)
	var szene := Node.new()
	for m: Material in _funde.values():
		var n: Node
		if m is ShaderMaterial and m.shader.get_mode() == Shader.MODE_CANVAS_ITEM or m is CanvasItemMaterial:
			n = Node2D.new()
			n.material = m
		elif m is ShaderMaterial and m.shader.get_mode() == Shader.MODE_PARTICLES or m is ParticleProcessMaterial:
			n = GPUParticles3D.new()
			n.emitting = false
			n.process_material = m
		elif m is ShaderMaterial and m.shader.get_mode() == Shader.MODE_SKY or m is PanoramaSkyMaterial or m is ProceduralSkyMaterial or m is PhysicalSkyMaterial:
			n = WorldEnvironment.new()
			n.environment = Environment.new()
			n.environment.sky = Sky.new()
			n.environment.sky.sky_material = m
		else:
			n = MeshInstance3D.new()
			n.material_override = m
		szene.add_child(n)
		n.owner = szene
	var gepackt := PackedScene.new()
	gepackt.pack(szene)
	print("Vorab: %d Oberflächen, gespeichert: %s" % [_funde.size(), error_string(ResourceSaver.save(gepackt, Aufwaermen.VORAB))])
	szene.free()
	get_tree().quit()

func _schauen(name_: String) -> void:
	for i in 5:
		await get_tree().process_frame
	_gehen(get_tree().root)
	print("Vorab: %d nach %s" % [_funde.size(), name_])
	get_child(0).free()

func _gehen(n: Node) -> void:
	_objekt(n, 0)
	for k in n.get_children(true):
		_gehen(k)

## Jede Eigenschaft durchgehen, in der eine Oberfläche stecken kann (auch in Netzen, Umgebung und Partikeln)
func _objekt(o: Object, tief: int) -> void:
	if o is Material:
		_nehmen(o)
	if o is Mesh:
		for i in o.get_surface_count():
			if o.surface_get_material(i):
				_nehmen(o.surface_get_material(i))
		return
	if tief > 3:
		return
	for p in o.get_property_list():
		if p["type"] == TYPE_OBJECT and p["usage"] & PROPERTY_USAGE_STORAGE:
			var w: Variant = o.get(p["name"])
			if w is Material or w is Mesh or w is MultiMesh or w is Environment or w is Sky:
				_objekt(w, tief + 1)

## Behalten wird nur, was den Shader bestimmt, ohne die Bilder darin. Gleiches zählt einmal.
func _nehmen(m: Material) -> void:
	if m.next_pass:
		_nehmen(m.next_pass)
	var k := Aufwaermen.kennung(m)
	if k == "" or _funde.has(k):
		return
	var neu: Material
	if m is ShaderMaterial:
		neu = ShaderMaterial.new()
		neu.shader = m.shader
	else:
		neu = m.duplicate()
		if neu is BaseMaterial3D:
			for p in neu.get_property_list():
				if p["type"] == TYPE_OBJECT and p["usage"] & PROPERTY_USAGE_STORAGE and neu.get(p["name"]):
					neu.set(p["name"], null)
	_funde[k] = neu
