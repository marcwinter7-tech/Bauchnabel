class_name Aufwaermen
extends RefCounted
## Übersetzt alle Oberflächen einmal, BEVOR die Welt entsteht.
## Grund: Wird in Godot 4.8 eine neue Oberfläche übersetzt, während schon Netze in der Warteschlange stehen,
## sperren sich die Rechenfäden gegenseitig und das Spiel bleibt beim ersten Bild stehen.

static var fertig := false
static var _halten: Array[Resource] = []

static func alles(baum: SceneTree) -> void:
	if DisplayServer.get_name() == "headless":
		fertig = true
	if fertig:
		return
	if not _halten.is_empty(): # läuft schon, nur mitwarten
		while not fertig:
			await baum.process_frame
		return
	_halten.append(Look.material("haut"))
	# Eine winzige Probewelt mit eigenem Bild: gleiches Licht, von jeder Oberfläche ein Würfel, einer pro Bild
	var bild := SubViewport.new()
	bild.size = Vector2i(64, 64)
	bild.own_world_3d = true
	bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await baum.process_frame
	baum.root.add_child(bild)
	var kamera := Camera3D.new()
	kamera.position = Vector3(0, 0, 4)
	bild.add_child(kamera)
	Look.licht_aufbauen(bild)
	await baum.process_frame
	var stoffe: Array[Material] = [Formen.mat(Color.WHITE)]
	for name: String in ["haut", "tal", "fussel", "nest", "haar", "haar_dick", "flaum", "schlamm", "honig", "kruemel", "fell", "unterwolle", "wand", "fussel_boden", "keks_boden", "lichtstrahl",
			"keks", "zwieback", "chips", "kristall", "keks_fern", "zwieback_fern", "chips_fern", "kristall_fern",
			"insel", "insel_fern", "batzen", "batzen_fern", "ente", "ente_fern", "schlamm_boden", "schlamm_see", "schlamm_bach", "schaum_fleck", "dampf",
			"klumpen", "klumpen_fern", "kugel", "kugel_fern", "kaugummi_boden", "kaugummi_decke", "kaugummi_faden", "kaugummi_blase", "eissplitter",
			"geruempel", "geruempel_fern", "metallstachel", "kleinkram", "kleinkram_fern", "fundgrube_boden", "roentgen_inhalt", "kette",
			"milben_boden", "milbenhaus", "milbenkruste", "fluse", "milbe"]:
		stoffe.append(Look.material(name))
	for d in ResourceLoader.list_directory("res://src/welt/"):
		if d.ends_with(".gdshader"):
			var m := ShaderMaterial.new()
			m.shader = load("res://src/welt/" + d)
			stoffe.append(m)
	for name: String in Look.STOFFE.keys() + ["Glas", "Lampe", "Flamme", "Hatschi", "HatschiKern", "Seifenblase", "Teich"]:
		stoffe.append(Look.stoff(name))
		stoffe.append(Look.stoff(name, true))
	stoffe.append(Fusselfeld.kugel_stoff())
	_halten.append(load("res://assets/texturen/nase_auf.webp"))
	_halten.append_array(stoffe)
	for m in stoffe:
		var w := MeshInstance3D.new()
		w.mesh = BoxMesh.new()
		w.material_override = m
		bild.add_child(w)
		await baum.process_frame
	bild.add_child(Nieserwetter.new())
	var welle := ColorRect.new()
	welle.size = Vector2(64, 64)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://src/oberflaeche/druckwelle.gdshader")
	welle.material = wm
	bild.add_child(welle)
	var schlamm := Schlammblende.new()
	schlamm.set_process(false)
	bild.add_child(schlamm)
	stoffe.append(Schaumstrahl.stoff())
	stoffe.append(Froststrahl.stoff())
	var gummi := Kaugummiblende.new()
	gummi.set_process(false)
	bild.add_child(gummi)
	var zettel := Zettel.new()
	bild.add_child(zettel)
	zettel.sagen("Hallo")
	zettel.scale = Vector3.ONE
	bild.add_child(Effekte.new()) # Staub und Funken bringen eigene Oberflächen mit
	for i in 3:
		await baum.process_frame
	bild.queue_free()
	fertig = true
