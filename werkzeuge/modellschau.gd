extends Node3D
## Zeigt Modelle einzeln auf einer Bühne, ohne das Spiel: werkzeuge/modellschau.sh was=wecker,telefon [kam=0,2,6 ziel=0,1,0 fov=45 abstand=3]
## Möbel: moebel=schrank:0,stuhl:3 [falten=0.4] [fern=1]. Animation: anim=klingeln bei=0.3. Bild: /tmp/bilder/<name>.png

var a: Dictionary = {}

func v(k: String, sonst: Vector3) -> Vector3:
	if not a.has(k):
		return sonst
	var x := String(a[k]).split_floats(",")
	return Vector3(x[0], x[1], x[2])

func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var t := s.split("=", true, 1)
		a[t[0]] = t[1] if t.size() > 1 else "1"
	var licht: Dictionary = Look.licht_aufbauen(self)
	(licht.sonne as DirectionalLight3D).light_energy *= float(a.get("sonne", "0.75"))
	var boden := MeshInstance3D.new()
	var e := PlaneMesh.new()
	e.size = Vector2(200, 200)
	boden.mesh = e
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.30, 0.26, 0.25)
	sm.roughness = 0.95
	boden.material_override = sm
	add_child(boden)
	var abstand := float(a.get("abstand", "5"))
	var liste: PackedStringArray = String(a.get("moebel", a.get("was", ""))).split(",", false)
	var je := int(a.get("je", "99"))
	for k in liste.size():
		var n: Node3D
		if a.has("moebel"):
			var t := liste[k].split(":")
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = Moebelform.netz(t[0], not a.has("fern"), int(t[1]) if t.size() > 1 else 0)
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D())
			mm.set_instance_color(0, Color(a.get("farbe", "ffffff")))
			mm.set_instance_custom_data(0, Color(float(a.get("falten", "0")), float(a.get("sauber", "0")), 0, 0.3 + 0.1 * k))
			var i := MultiMeshInstance3D.new()
			i.multimesh = mm
			i.material_override = Look.material("moebel" if Moebelform.MASS.has(t[0]) else "hausrat")
			n = i
		else:
			n = (load("res://assets/modelle/%s.glb" % liste[k]) as PackedScene).instantiate()
			Look.einkleiden(n)
			Look.lampen(n)
			for q in String(a.get("weg", "")).split(",", false):
				for w in n.find_children(q, "", true, false):
					(w as Node3D).visible = false
			for w: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				for f in w.mesh.get_blend_shape_count() if w.mesh is ArrayMesh else 0:
					w.set_blend_shape_value(f, float(a.get("form", "1")))
			var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap != null and a.has("anim"):
				ap.play(a.anim)
				ap.seek(float(a.get("bei", "0")), true)
				ap.pause()
		if a.has("auslegen"): # Teile einer Datei nebeneinander: auslegen=1.6
			var q := 0
			for w: Node3D in n.get_children():
				if w is MeshInstance3D:
					w.position = Vector3((q - (n.get_child_count() - 1) * 0.5) * float(a.auslegen), 0.7, 0)
					q += 1
		if n.find_child("Glied0", true, false):
			Zimmerblume.stellen(n, float(a.get("form", "1")), float(a.get("form", "1")))
		add_child(n)
		var reihe := k / je
		var hier := mini(je, liste.size() - reihe * je)
		n.position = Vector3((k % je - (hier - 1) * 0.5) * abstand, 0, -reihe * float(a.get("tiefe", "6"))) + v("ort", Vector3.ZERO)
		n.rotation = Vector3(float(a.get("kippen", "0")), float(a.get("dreh", "0.35")), 0)
		n.scale = Vector3.ONE * float(a.get("gross", "1"))
	var kam := Camera3D.new()
	add_child(kam)
	kam.fov = float(a.get("fov", "45"))
	kam.near = 0.05
	kam.position = v("kam", Vector3(0, 5, 14))
	kam.look_at(v("ziel", Vector3(0, 2, 0)))
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/tmp/bilder")
	var ziel := "/tmp/bilder/%s.png" % a.get("name", "schau")
	get_viewport().get_texture().get_image().save_png(ziel)
	print("Bild: ", ziel)
	get_tree().quit()
