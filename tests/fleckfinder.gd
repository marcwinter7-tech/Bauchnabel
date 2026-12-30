class_name Fleckfinder
extends RefCounted
## Sucht im fertigen Bild schwarze Punkte mit hellem Hof (ungültiger Wert aus einem Shader) und findet den Schuldigen:
## Blendet der Reihe nach alles aus, was an der Stelle im Bild liegt, bis der Punkt weg ist.

static func punkte(b: Image) -> Array[Vector2i]:
	var l: Array[Vector2i] = []
	for y in range(12, b.get_height() - 12, 2):
		for x in range(12, b.get_width() - 12, 2):
			if b.get_pixel(x, y).get_luminance() > 0.002:
				continue
			var hell := 0
			for w in 8:
				var q := Vector2i(x, y) + Vector2i(Vector2.from_angle(w * TAU / 8.0) * 10.0)
				if b.get_pixelv(q).get_luminance() > 0.88: hell += 1
			if hell >= 7 and not l.any(func(p: Vector2i) -> bool: return p.distance_squared_to(Vector2i(x, y)) < 400):
				l.append(Vector2i(x, y))
	return l

static func suchen(wurzel: Node, bild: Image) -> void:
	var stellen := punkte(bild)
	print("FLECK Stellen: ", stellen)
	if stellen.is_empty():
		return
	var port := wurzel.get_viewport()
	var k := port.get_camera_3d()
	var alle: Array[GeometryInstance3D] = []
	for n: GeometryInstance3D in wurzel.find_children("*", "GeometryInstance3D", true, false):
		if n.is_visible_in_tree():
			alle.append(n)
	print("FLECK ", alle.size(), " Netze")
	var p := Vector2(stellen[0]) * port.get_visible_rect().size / Vector2(bild.get_size())
	var von := k.project_ray_origin(p)
	var hin := k.project_ray_normal(p)
	alle = alle.filter(func(n: GeometryInstance3D) -> bool:
		var box := n.global_transform * n.get_aabb()
		return box.grow(0.3).intersects_ray(von, hin) != null)
	print("FLECK ", alle.size(), " Netze an der Stelle")
	while alle.size() > 1: # halbieren
		var halb := alle.slice(0, alle.size() / 2)
		for n in halb: n.visible = false
		for q in 2: await RenderingServer.frame_post_draw
		var weg := punkte(port.get_texture().get_image()).filter(func(x: Vector2i) -> bool: return x.distance_to(stellen[0]) < 12.0).is_empty()
		for n in halb: n.visible = true
		alle = halb if weg else alle.slice(alle.size() / 2)
	for n in alle:
		var m := n.material_override
		print("FLECK kommt von ", n.get_path(), " Stoff ", m.shader.resource_path if m is ShaderMaterial else str(m))
