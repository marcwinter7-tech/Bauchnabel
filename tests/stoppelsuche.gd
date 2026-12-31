extends Node
## Durch keine Fußplatte, Decke oder Stufe am Lager darf eine Stoppel stechen. Legt alles, was dicht über der Haut liegt, auf ein feines
## Raster und fragt jedes Büschel, das es dort noch gibt: Käme es, einmal gemäht, durch die Fläche?
## godot --headless --fixed-fps 60 --path . res://tests/stoppelsuche.tscn -- [ab=0 bis=11] [liste=1 jede Stelle einzeln]
## Jede Lage zweimal: neu geladen und so, als wäre alles mitten im Spiel dazugekommen.

const FEIN := 20.0                    # Rasterfelder je Meter
const HOCH := 0.2                     # so hoch kommt keine Stoppel
const FELL := ["Haarfeld", "Fusselfeld", "Milbenvolk", "Schrubbi", "Reitmilbe", "Haarpfropf", "Kulisse", "Schichtwelt", "Kitzelrausch"]
const LAGEN := 12                     # 0 neues Spiel, 1 bis 9 danach je Schicht, 10 nach Brunos Finale, 11 alles gekauft

var welt: Welt
var _lage := -1
var _bis := LAGEN - 1
var _bilder := 0
var _fehler := 0
var _liste := false
var _gewachsen := false
var _uhr := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="): _lage = int(a.substr(3)) - 1
		if a.begins_with("bis="): _bis = int(a.substr(4))
		if a == "liste=1": _liste = true
	Steuerung.tasten_anlegen()
	_naechste()

func _naechste() -> void:
	if _gewachsen or _lage < 1:
		_lage += 1
		_gewachsen = false
	else:
		_gewachsen = true
	if welt:
		welt.get_parent().queue_free()
		welt = null
		await get_tree().process_frame
		await get_tree().process_frame
	if _lage > _bis:
		print("STOPPELSUCHE fertig, %d Fehler" % _fehler)
		get_tree().quit(mini(_fehler, 1))
		return
	Spiel.neues_spiel(97)
	if not _gewachsen:
		_stand()
	Spiel.speichern_erlaubt = false
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)
	_bilder = 0

func _stand() -> void:
	if _lage > 0:
		Ausgangsstand.setzen(mini(_lage + 1, 10))
	if _lage >= 10:
		Spiel.stand.geschafft = 10
		Spiel.stand.bruno_fertig = true
	if _lage >= 11:
		for id: String in Spiel.bal.nach_id:
			if int(Spiel.bal.nach_id[id]["schicht"]) <= 10:
				Spiel.stand.stufen[id] = maxi(1, int(Spiel.stand.stufen.get(id, 0)))

func _process(_dt: float) -> void:
	if not welt:
		return
	_bilder += 1
	if _bilder == 20 and _gewachsen: # die Welt steht noch wie am ersten Tag, jetzt kommt alles auf einmal
		_stand()
		Spiel._werte_puffer.clear()
		Spiel.werte_geaendert.emit()
		welt.lager_wachsen()
		welt.kanone._erscheinen()
	if _bilder == (260 if _gewachsen else 60):
		_pruefen()
		_naechste()

func _pruefen() -> void:
	var raster := {} # Feld -> [Höhe über der Haut, wessen]
	for n in welt.get_children():
		if n is Node3D and (n as Node3D).visible and not n.name in FELL and n != welt.flaum and n != welt.gelaende and n != welt.kulisse and n != welt.ich and n != welt.nester and n != welt.haarfeld and n != welt.pfropf:
			for d in ([n] if n != welt.lager else n.get_children() + welt.lager.zuwachs.get_children()):
				if d != welt.lager.zuwachs:
					_auflegen(d, raster)
	var treffer := {} # wessen -> [Zahl, Orte]
	var halme := {} # Art -> je Halm Lage x, z und Länge
	for art: String in Flaum.STOPPEL:
		var c0: PackedFloat32Array = Look.bueschel(art).surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
		halme[Flaum.STOPPEL[art]] = {}
		for k in range(0, c0.size(), 4):
			halme[Flaum.STOPPEL[art]][Vector3(c0[k], c0[k + 1], c0[k + 2])] = true
	for zelle: Array in welt.flaum._wurzeln.values():
		for b: Array in zelle:
			var kurz: float = b[5]
			var t: Transform3D = b[6]
			var g := t.basis.y.length()
			for h: Vector3 in halme[kurz]:
				var o := t.origin + t.basis.x.normalized() * h.x + t.basis.z.normalized() * h.y
				var feld: Array = raster.get(Vector2i(floori(o.x * FEIN), floori(o.z * FEIN)), [])
				if feld.is_empty() or feld[0] > g * h.z * kurz - 0.02:
					continue
				if not treffer.has(feld[1]):
					treffer[feld[1]] = [0, []]
				treffer[feld[1]][0] += 1
				treffer[feld[1]][1].append(Vector2(o.x, o.z).snapped(Vector2.ONE * 0.1))
	var wie := "Lage %d %s" % [_lage, "mitten im Spiel" if _gewachsen else "neu geladen"]
	if treffer.is_empty():
		print("ok      %s: nichts sticht durch (%d Rasterfelder belegt)" % [wie, raster.size()])
	for w: String in treffer:
		_fehler += 1
		print("FEHLER  %s: %d Stoppeln stechen durch %s%s" % [wie, treffer[w][0], w, " " + str(treffer[w][1]) if _liste else ""])

func _auflegen(wurzel: Node, raster: Dictionary) -> void:
	var netze := wurzel.find_children("*", "MeshInstance3D", true, false)
	if wurzel is MeshInstance3D:
		netze.append(wurzel)
	for m: MeshInstance3D in netze:
		if not m.is_visible_in_tree() or not m.mesh or m.name == "Kontakt" or "laufsauger_fern" in str(m.get_path()): # Kontakt ist nur der Schatten am Boden, der Laufsauger läuft weiter
			continue
		var t := m.global_transform
		var kasten := t * m.get_aabb()
		var mitte := kasten.get_center()
		if kasten.position.y - welt.gelaende.hoehe(mitte.x, mitte.z) > 1.5 + kasten.size.length() * 0.5 or Vector2(mitte.x, mitte.z).length() > 60.0:
			continue
		var wer := "/".join(Array(str(welt.get_path_to(m)).split("/")).map(func(x: String) -> String: return x.trim_prefix("@") if x.begins_with("@") else x))
		var e := t * m.mesh.get_faces()
		var hoch := PackedFloat32Array()
		hoch.resize(e.size())
		for i in e.size():
			hoch[i] = e[i].y - welt.gelaende.hoehe(e[i].x, e[i].z) - welt.gelaende.versatz(e[i].x, e[i].z)
		for i in range(0, e.size(), 3):
			if minf(hoch[i], minf(hoch[i + 1], hoch[i + 2])) > HOCH or maxf(hoch[i], maxf(hoch[i + 1], hoch[i + 2])) < 0.0:
				continue
			_dreieck(e, hoch, i, wer, raster)

func _dreieck(e: PackedVector3Array, hoch: PackedFloat32Array, i: int, wer: String, raster: Dictionary) -> void:
	var a := Vector2(e[i].x, e[i].z) * FEIN
	var b := Vector2(e[i + 1].x, e[i + 1].z) * FEIN
	var c := Vector2(e[i + 2].x, e[i + 2].z) * FEIN
	var det := (b - a).cross(c - a)
	if absf(det) < 0.0001: # steht senkrecht
		return
	var von := a.min(b).min(c).floor()
	var bis := a.max(b).max(c).floor()
	if (bis - von).x > 400.0 or (bis - von).y > 400.0:
		return
	for x in range(int(von.x), int(bis.x) + 1):
		for z in range(int(von.y), int(bis.y) + 1):
			var p := Vector2(x + 0.5, z + 0.5) - a
			var v := p.cross(c - a) / det
			var w := (b - a).cross(p) / det
			if v < 0.0 or w < 0.0 or v + w > 1.0:
				continue
			var h := hoch[i] + (hoch[i + 1] - hoch[i]) * v + (hoch[i + 2] - hoch[i]) * w
			if h < 0.0 or h > HOCH:
				continue
			var feld := Vector2i(x, z)
			if not raster.has(feld) or raster[feld][0] < h:
				raster[feld] = [h, wer]
