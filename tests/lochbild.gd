extends Node3D
## Bilder vom Nabelrand vor grellem Hintergrund: Was dort pink ist, ist ein Loch. bild=/tmp/x bilder=augex,y,z,zielx,y,z;... fov= loch=1 (Gegenprobe mit ausgeschnittenem Stück).
## Danach werkzeuge/lochbild.py /tmp/x: zählt pinke Flecken, die nicht zum Himmel gehören.
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	Spiel.speichern_erlaubt = false
	var li: Variant = Look.licht_aufbauen(self)
	var k := Kulisse.new()
	add_child(k)
	k._landschaft = Look.landschaft_bauen(k, false)
	k.nabel_oeffnen(true)
	var w := Nabelraum.new()
	add_child(w)
	w._nr = int(a.get("nr", "3"))
	w._unten = Nabelraum.WAND_OBEN
	w.tiefer(-16.0)
	w.kragen(Gelaende.new())
	if a.has("loch"): # Gegenprobe: ein Stück Wand und Haut fehlt
		for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			if m.material_override == Look.material("wand") or m.material_override == Look.material("haut"):
				_loch(m)
	for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if a.has("ohne") and m.name.begins_with(a["ohne"]):
			m.visible = false
	for m: MeshInstance3D in k.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is MultiMeshInstance3D or n is MeshInstance3D and n.material_override != Look.material("haut")).filter(func(n: Node) -> bool: return n is MeshInstance3D):
		m.visible = false
	for m: Node in k.find_children("*", "MultiMeshInstance3D", true, false):
		(m as Node3D).visible = false
	li.umgebung.background_mode = Environment.BG_COLOR
	li.umgebung.background_color = Color(1, 0, 1)
	li.umgebung.fog_enabled = false
	li.umgebung.glow_enabled = false
	li.umgebung.adjustment_enabled = false
	li.umgebung.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	li.umgebung.background_energy_multiplier = 1.0
	w.set_process(false)
	var c := Camera3D.new()
	add_child(c)
	c.near = 0.03
	c.fov = float(a.get("fov", "40"))
	var bilder: PackedStringArray = a["bilder"].split(";", false)
	for i in bilder.size():
		var z := bilder[i].split_floats(",")
		c.position = Vector3(z[0], z[1], z[2])
		c.look_at(Vector3(z[3], z[4], z[5]), Vector3.UP)
		for q in 4:
			await RenderingServer.frame_post_draw
		var b := get_viewport().get_texture().get_image()
		b.save_png("%s_%d.png" % [a["bild"], i])
	get_tree().quit()

func _loch(m: MeshInstance3D) -> void:
	var neu := ArrayMesh.new()
	for f in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(f)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var bleibt := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var p := m.global_transform * ((v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0)
			if absf(rad_to_deg(atan2(p.x, p.z)) - 5.0) > 1.2 or p.y > 1.0 or p.y < -4.0:
				bleibt.append_array([ix[t], ix[t + 1], ix[t + 2]])
		a[Mesh.ARRAY_INDEX] = bleibt
		if not bleibt.is_empty():
			neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = neu
