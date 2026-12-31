extends Node
## Nichts Unsichtbares darf den Weg versperren: Zu jedem Hindernis oben auf dem Bauch muss etwas gehören, das man dort sieht.
## Schaut sich das Lager nach jeder Schicht an, eine Runde nach dem Großen Nieser und das Auftauchen der Pfefferkanone.
## godot --headless --fixed-fps 60 --path . res://tests/hindernissuche.tscn -- [platz=NN] [ab=0 bis=12]

const LUFT := 1.0                     # so weit darf ein Hindernis höchstens über das Ding hinausragen
const LAGEN := 13                     # 0 neues Spiel, 1 bis 9 danach je Schicht, 10 nach Brunos Finale, 11 alles gekauft, 12 dasselbe nach dem Nieser
const HOCH := 2.2                     # was darüber hängt, zählt nicht

var welt: Welt
var _lage := -1
var _bis := LAGEN - 1
var _platz := -1
var _bilder := 0
var _fehler := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("platz="): _platz = int(a.substr(6))
		if a.begins_with("ab="): _lage = int(a.substr(3)) - 1
		if a.begins_with("bis="): _bis = int(a.substr(4))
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
