extends Node
## Zählt ohne Grafikkarte, wie viele Dreiecke jeder Teil der Welt an ein paar Standorten braucht: im Bild und als Schattenwerfer.
## godot --headless --path . res://tests/dreiecke.tscn -- [grafik=2] [schicht=8]

const ORTE := [["Start", 1, Vector3(-1.0, 0, 37.5), Vector3(0, 0, 25)], ["Haarwald", 1, Vector3(14, 0, 35), Vector3(22, 1, 32)], ["Tal vom Rand", 2, Vector3(1, 0, 21.5), Vector3(0, -8, 2)], ["Tal unten", 2, Vector3(5, 0, 12.5), Vector3(-6, -8, -6)], ["Krümelbruch", 3, Vector3(5, 0, 12.5), Vector3(-6, -26, -6)], ["Schlammsee", 4, Vector3(4, 0, 14.5), Vector3(-6, -39, -5)],
	["Kaugummi", 5, Vector3(4, 0, 13), Vector3(-6, -52, -5)], ["Fundgrube", 6, Vector3(4, 0, 13), Vector3(-6, -66, -5)], ["Milbenstadt", 7, Vector3(4, 0, 13), Vector3(-6, -92, -5)], ["Schlote", 8, Vector3(4, 0, 13), Vector3(-6, -106, -5)], ["Salz", 9, Vector3(4, 0, 13), Vector3(-6, -118, -5)], ["Urnest", 10, Vector3(4, 0, 13), Vector3(-6, -134, -5)]]

var _netz_zahl := {}

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("grafik="): Einstellungen.werte["qualitaet"] = int(a.trim_prefix("grafik="))
	var schicht := 0
	var nur := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("schicht="): nur = int(a.trim_prefix("schicht="))
	var szene: Node
	for o: Array in ORTE:
		if nur > 0 and o[1] != nur: continue
		if o[1] != schicht:
			schicht = o[1]
			if szene: szene.free()
			Spiel.neues_spiel(97)
			if schicht > 1: Ausgangsstand.setzen(schicht)
			szene = load("res://src/oberflaeche/spielszene.tscn").instantiate()
			szene.get_node("Welt").autospieler = self
			add_child(szene)
		var w: Welt = szene.get_node("Welt")
		w.ich.ort = Vector3(o[2].x, w.gelaende.hoehe(o[2].x, o[2].z), o[2].z)
		w.ich.set("_hoehe_weich", w.ich.ort.y)
		w.ich.blicke_zu(o[3])
		for i in 25: await get_tree().process_frame
		_zaehlen(o[0], w)
	get_tree().quit()

func _dreiecke(m: Mesh) -> int:
	if m == null: return 0
	if not _netz_zahl.has(m):
		var n := 0
		for f in m.get_surface_count():
			var a := m.surface_get_arrays(f)
			n += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		_netz_zahl[m] = n
	return _netz_zahl[m]

func _zaehlen(name: String, w: Welt) -> void:
	var kamera := get_viewport().get_camera_3d()
	var ebenen := kamera.get_frustum()
	var bild := {}
	var schatten := {}
	var b_summe := 0.0
	var s_summe := 0.0
	for n: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var zahl := 0
		if n is MultiMeshInstance3D and n.multimesh:
			var mm: MultiMesh = n.multimesh
			zahl = _dreiecke(mm.mesh) * (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count)
		elif n is MeshInstance3D: zahl = _dreiecke(n.mesh)
		if zahl == 0: continue
		var kasten := n.global_transform * (n.custom_aabb if n.custom_aabb.has_volume() else n.get_aabb())
		var d := kamera.global_position.distance_to(n.global_position + n.custom_aabb.get_center() if n.custom_aabb.has_volume() else kasten.get_center())
		if n.visibility_range_end > 0.0 and d > n.visibility_range_end: continue
		if n.visibility_range_begin > 0.0 and d < n.visibility_range_begin: continue
		var teil := n.get_path().get_concatenated_names().trim_prefix(w.get_path().get_concatenated_names()).split("/")[1 if n.get_parent() != w else 0]
		var eltern: Node = n
		while eltern.get_parent() != w: eltern = eltern.get_parent()
		teil = (eltern.get_script() as Script).resource_path.get_file().get_basename() if eltern.get_script() else str(eltern.name)
		if n.get_parent() is Schichtwelt or eltern is Schichtwelt:
			var p: Node = n
			while p.get_parent() != eltern: p = p.get_parent()
			teil = "schicht/" + ((p.get_script() as Script).resource_path.get_file().get_basename() if p.get_script() else str(p.name))
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and n.layers != Kulisse.TIEF: # tief unten fällt kein Sonnenschatten hin
			schatten[teil] = schatten.get(teil, 0.0) + zahl / 1e6
			s_summe += zahl / 1e6
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			var drin := true
			for e in ebenen:
				var weit := 0
				for k in 8: if e.is_point_over(kasten.get_endpoint(k)): weit += 1
				if weit == 8: drin = false
			if drin:
				bild[teil] = bild.get(teil, 0.0) + zahl / 1e6
				b_summe += zahl / 1e6
	print("%-13s Bild %.2f Mio.  Schattenwerfer %.2f Mio." % [name, b_summe, s_summe])
	for paar: Array in [["  Bild    ", bild], ["  Schatten", schatten]]:
		var d: Dictionary = paar[1]
		var k := d.keys(); k.sort_custom(func(a: String, b: String) -> bool: return d[a] > d[b])
		print(paar[0], "  ", ", ".join(k.slice(0, 9).map(func(x: String) -> String: return "%s %.3f" % [x, d[x]])))
