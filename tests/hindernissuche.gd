extends Node
## Nichts Unsichtbares darf den Weg versperren: Zu jedem Hindernis oben auf dem Bauch muss etwas gehören, das man dort sieht.
## Schaut sich das Lager nach jeder Schicht an, eine Runde nach dem Großen Nieser und das Auftauchen der Pfefferkanone.
## godot --headless --fixed-fps 60 --path . res://tests/hindernissuche.tscn -- [platz=NN] [ab=0 bis=12] [innen=1 tief im Nabel, wo die Klumpen schon weg sind]

const LUFT := 1.0                     # so weit darf ein Hindernis höchstens über das Ding hinausragen
const LAGEN := 13                     # 0 neues Spiel, 1 bis 9 danach je Schicht, 10 nach Brunos Finale, 11 alles gekauft, 12 dasselbe nach dem Nieser
const HOCH := 2.2                     # was darüber hängt, zählt nicht

var welt: Welt
var _lage := -1
var _bis := LAGEN - 1
var _platz := -1
var _bilder := 0
var _fehler := 0
var _innen := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("platz="): _platz = int(a.substr(6))
		if a.begins_with("ab="): _lage = int(a.substr(3)) - 1
		if a.begins_with("bis="): _bis = int(a.substr(4))
		if a == "innen=1": _innen = true
	Steuerung.tasten_anlegen()
	_naechste()

func _naechste() -> void:
	_lage += 1
	if welt:
		welt.get_parent().queue_free()
		welt = null
		await get_tree().process_frame
		await get_tree().process_frame
	if _lage > (0 if _platz >= 0 else _bis):
		print("HINDERNISSUCHE fertig, %d Fehler" % _fehler)
		get_tree().quit(mini(_fehler, 1))
		return
	if _platz >= 0:
		assert(Spiel.spiel_laden(_platz))
	else:
		Spiel.neues_spiel(97)
		if _lage > 0:
			Ausgangsstand.setzen(mini(_lage + 1, 10))
		if _lage >= 10:
			Spiel.stand.geschafft = 10
			Spiel.stand.bruno_fertig = true
		if _lage >= 11:
			for id: String in Spiel.bal.nach_id:
				if int(Spiel.bal.nach_id[id]["schicht"]) <= 10:
					Spiel.stand.stufen[id] = maxi(1, int(Spiel.stand.stufen.get(id, 0)))
		if _lage == 12:
			Nieser.neue_runde(Spiel.bal, Spiel.stand)
	Spiel.speichern_erlaubt = false
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)
	_bilder = 0

func _process(_dt: float) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	_bilder += 1
	if _bilder == 200: # was mit einem Sprung erscheint, ist dann ausgewachsen
		if _innen:
			_innen_pruefen("Lage %d" % _lage)
			_naechste()
			return
		_pruefen("Lage %d" % _lage)
		if not welt.kanone.visible:
			_kanone()
		_naechste()

func _wahr(gut: bool, was: String) -> void:
	print("%s  %s" % ["ok    " if gut else "FEHLER", was])
	if not gut: _fehler += 1

## Die Kanone kommt mitten im Spiel, jemand steht gerade an ihrem Platz
func _kanone() -> void:
	var ich := welt.ich
	var o := Vector3(Pfefferkanone.ORT.x + 0.5, 0, Pfefferkanone.ORT.y)
	_wahr(welt.hindernisse_weg(o, 0.4).distance_to(o) < 0.01, "ohne Kanone ist ihr Platz frei")
	_wahr(welt._plan_hart.any(func(h: Vector3) -> bool: return h.distance_to(welt.kanone.hindernis()) < 0.01), "ihr Platz bleibt reserviert")
	Spiel._kauf_gebucht("pfefferkanone", 1, Spiel.stand.geld)
	_wahr(welt.kanone.visible, "Kanone ist da")
	var weitester := 0.0
	var p := o
	for k in 240:
		var neu := welt.hindernisse_weg(p, 0.4, false, p, Spieler.SCHUB / 60.0)
		weitester = maxf(weitester, neu.distance_to(p))
		p = neu
	_wahr(weitester < 0.2 and welt.hindernisse_weg(p, 0.4).distance_to(p) < 0.01, "wer dort steht, wird sanft hinausgeschoben (höchstens %.2f m je Bild)" % weitester)
	ich.ort = p

func _pruefen(lage: String) -> void:
	var punkte := PackedVector3Array()
	for ast in welt.get_children():
		if ast in [welt.haarfeld, welt.flaum, welt.kulisse, welt.gelaende, welt.schichtwelt, welt.fusselfeld, welt.effekte] or ast is Spieler:
			continue
		for m: MeshInstance3D in ast.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree():
				continue
			var t := m.global_transform
			for f in m.mesh.get_surface_count():
				for v: Vector3 in m.mesh.surface_get_arrays(f)[Mesh.ARRAY_VERTEX]:
					var q := t * v
					if q.z > 15.0 and q.y > -4.0 and q.y < welt.gelaende.hoehe(q.x, q.z) + HOCH:
						punkte.append(q)
	var schlecht: Array[String] = []
	for h in welt._hindernisse:
		var weit := 0.0
		var nah := 0
		for q in punkte:
			var d := Vector2(q.x - h.x, q.z - h.z).length()
			if d < h.y + 0.3:
				nah += 1
				weit = maxf(weit, d)
		if nah < 20 or h.y - weit > LUFT:
			schlecht.append("(%.1f, %.1f) Radius %.1f: %d Punkte, bis %.1f m" % [h.x, h.z, h.y, nah, weit])
	_wahr(schlecht.is_empty(), "%s: %d Hindernisse, unsichtbar: %s" % [lage, welt._hindernisse.size(), schlecht])
	for h in welt.haarfeld.dicke:
		if h.zustand == Haarfeld.Z.STEHT and h.p[Haarfeld.PUNKTE - 1].distance_to(h.wurzel) < 1.0:
			_wahr(false, "%s: dickes Haar ohne Länge bei %s" % [lage, h.wurzel])

## Tief im Nabel: Wo es nicht weitergeht, muss auf Körperhöhe etwas zu sehen sein. Klumpen prüft schwebesuche, die Schlote messen sich an ihrem eigenen Netz.
func _innen_pruefen(lage: String) -> void:
	var sw := welt.schichtwelt
	if sw == null:
		return
	var netze: Array[MeshInstance3D] = []
	for m: MeshInstance3D in sw.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree() and not sw.brocken.is_ancestor_of(m): netze.append(m)
	var hart := {}
	var wer := {} # wem die harten Stellen gehören
	for o: Variant in [sw.trichter, sw.trommel, sw.nest, sw.muehlen, sw.schnitt, sw.bohnen, sw.murmel, sw.gross, sw.tasche, sw.stand, sw.knoten, sw.see.ente if sw.see else null]:
		if o == null: continue
		var name: String = (o.get_script() as Script).get_global_name()
		for x in range(-32, 33):
			for z in range(-32, 33):
				var p := Vector3(x * 0.6, 0, z * 0.6)
				if Vector2(p.x, p.z).length() > Masse.rand - 1.0: continue
				p.y = welt.gelaende.hoehe(p.x, p.z)
				if ((o.hindernis_weg(p, 0.0) if name != "Badeente" else o.hindernis_weg(p)) as Vector3).distance_to(p) > 0.1:
					hart[Vector2i(x, z)] = p
					wer[name] = int(wer.get(name, 0)) + 1
	var frei := {} # nur der Rand zählt, mitten in einem dicken Schlot muss nichts sein
	for o: Vector2i in hart:
		if [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return not hart.has(o + d)): frei[o] = hart[o]
	for m in netze:
		var t := m.global_transform
		for f in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(f)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var i: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			for k in range(0, i.size() - 2, 3): # Kante für Kante, auch lange dünne Dreiecke
				var e := [t * v[i[k]], t * v[i[k + 1]], t * v[i[k + 2]]]
				for n in 10:
					var q: Vector3 = [e[0], e[1], e[2], (e[0] + e[1]) * 0.5, (e[1] + e[2]) * 0.5, (e[2] + e[0]) * 0.5, (e[0] + e[1] + e[2]) / 3.0, (e[0] * 2.0 + e[1] + e[2]) * 0.25, (e[1] * 2.0 + e[0] + e[2]) * 0.25, (e[2] * 2.0 + e[1] + e[0]) * 0.25][n]
					var ort := Vector2i(roundi(q.x / 0.6), roundi(q.z / 0.6))
					for dx in range(-2, 3):
						for dz in range(-2, 3):
							var o := ort + Vector2i(dx, dz)
							if frei.has(o) and q.y > (frei[o] as Vector3).y + 0.35 and q.y < (frei[o] as Vector3).y + 3.0: frei.erase(o)
	_wahr(frei.is_empty(), "%s innen: %d harte Stellen %s, unsichtbar %d: %s" % [lage, hart.size(), wer, frei.size(), frei.values().map(func(p: Vector3) -> Vector3: return p.snappedf(0.1)).slice(0, 12)])
