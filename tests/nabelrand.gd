extends Node
## Sucht Löcher am Nabelrand: schickt aus dem Nabel Strahlen auf die Naht zwischen Haut und Wand. Trifft einer zuerst die Rückseite
## der Haut oder gar nichts, bevor er unter ihr hinaus ist, sieht man dort ins Freie. Wand und Haut bewegen sich im Shader gleich.
## godot --headless --path . res://tests/nabelrand.tscn

const RICHTUNGEN := 720
const HOEHEN := 40                    # Strahlen übereinander, von HOCH bis RUNTER
const HOCH := 4.0
const RUNTER := -9.0
const AUGEN := [Vector2(0, -4), Vector2(8, -4), Vector2(14, -3), Vector2(0, -14), Vector2(10, -14), Vector2(0, -30), Vector2(12, -30), Vector2(6, -45), Vector2(5, 3), Vector2(15, 2), Vector2(-12, -8)] # Abstand von der Mitte auf der Seite gegenüber, Höhe

var _bericht := {}
var _d := PackedVector3Array()
var _loch_m := 0.0                    # für die Gegenprobe: Haut und Wand sind hier so breit ausgeschnitten
var _doppelt := {}                    # Flächen, die es von beiden Seiten gibt: Mitte -> 1 (eine Seite) oder 2

func _ready() -> void:
	Spiel.speichern_erlaubt = false
	var fehler := 0
	for nr in [2, 3, 4, 5, 6, 7]:
		var n := _pruefen(nr)
		print("%s  Schicht %d: %d von %d Strahlen sehen ins Freie%s" % ["ok    " if n == 0 else "FEHLER", nr, n, RICHTUNGEN * HOEHEN * AUGEN.size(), "" if n == 0 else ", bei %s Grad" % [_bericht.keys()]])
		fehler += int(n > 0)
	fehler += await _im_spiel()
	for breite: float in [0.4, 0.08]: # Gegenprobe: ein ausgeschnittenes Loch muss die Prüfung finden
		_loch_m = breite
		var gefunden := _pruefen(3)
		print("%s  Gegenprobe mit einem Loch von %d cm: %d Strahlen sehen ins Freie" % ["ok    " if gefunden > 0 else "FEHLER", roundi(breite * 100.0), gefunden])
		fehler += int(gefunden == 0)
	print("NABELRAND %d Fehler" % fehler)
	get_tree().quit(int(fehler > 0))

static func _dreiecke(n: MeshInstance3D, lage: Transform3D, aus: PackedVector3Array) -> void:
	var f := n.mesh.get_faces()
	for i in range(0, f.size(), 3):
		var a := lage * f[i]
		var b := lage * f[i + 1]
		var c := lage * f[i + 2]
		if minf(a.y, minf(b.y, c.y)) < 6.0 and maxf(a.y, maxf(b.y, c.y)) > -20.0 and minf(Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length()) < 34.0:
			aus.append_array([a, b, c])

func _pruefen(nr: int) -> int:
	var k := Kulisse.new()
	add_child(k)
	k._landschaft = Look.landschaft_bauen(k, false)
	k.nabel_oeffnen(nr >= 3)
	var w := Nabelraum.new()
	add_child(w)
	if nr >= 3:
		w._nr = nr
		w._unten = Nabelraum.WAND_OBEN
		w.tiefer(-16.0)
		w.kragen(Gelaende.new())
	var n := _absuchen(nr, k._landschaft, w)
	w.queue_free()
	k.queue_free()
	return n

## Wie bei Marc: Schicht 2, der große Knoten geht auf, man fällt in Schicht 3. Danach noch einmal aus dem Spielstand geladen.
func _im_spiel() -> int:
	var fehler := 0
	Steuerung.tasten_anlegen()
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(2)
	for mal in 2:
		var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
		var welt: Welt = sz.get_node("Welt")
		add_child(sz)
		for i in 20:
			await get_tree().process_frame
		if mal == 0:
			welt.durchbruch()
			for i in 20:
				await get_tree().process_frame
		var n := _absuchen(3, welt.kulisse._landschaft, welt.schichtwelt.raum)
		print("%s  %s, Schicht %d: %d Strahlen sehen ins Freie" % ["ok    " if n == 0 else "FEHLER", ["nach dem Knoten", "neu geladen"][mal], Spiel.stand.schicht_nr, n])
		fehler += int(n > 0 or Spiel.stand.schicht_nr != 3)
		sz.queue_free()
		await get_tree().process_frame
	return fehler

func _absuchen(nr: int, landschaft: Node, raum: Node) -> int:
	_bericht.clear()
	var d := PackedVector3Array()
	for m: MeshInstance3D in landschaft.find_children("*", "MeshInstance3D", true, false):
		if m.material_override == Look.material("haut"):
			_dreiecke(m, m.global_transform, d)
	for m: MeshInstance3D in raum.find_children("*", "MeshInstance3D", true, false):
		if m.material_override == Look.material("wand"):
			_dreiecke(m, m.global_transform, d)
	if _loch_m > 0.0:
		d = _ausschneiden(d)
	var t := TriangleMesh.new()
	t.create_from_faces(d)
	_d = d
	_doppelt.clear()
	for i in range(0, d.size(), 3):
		for raster in 2:
			var mitte := [raster, _mitte(i, raster * 0.5)]
			_doppelt[mitte] = int(_doppelt.get(mitte, 0)) | (1 if (d[i + 2] - d[i]).cross(d[i + 1] - d[i]).y > 0.0 else 2)
	var n := 0
	for q: Vector2 in AUGEN:
		if nr < 3 and q.y < -14.0:
			continue
		for i in RICHTUNGEN:
			var a := TAU * i / RICHTUNGEN
			var hin := Vector3(sin(a), 0, cos(a))
			var auge := -hin * q.x + Vector3.UP * q.y
			for j in HOEHEN:
				var ziel := hin * 20.0 + Vector3.UP * lerpf(HOCH, RUNTER, j / (HOEHEN - 1.0))
				var quer := hin.cross(Vector3.UP) * 0.004 + Vector3.UP * 0.003 # genau auf einer Kante trifft ein Strahl manchmal keins der beiden Dreiecke
				if _offen(t, auge, (ziel - auge).normalized()) and _offen(t, auge, (ziel + quer - auge).normalized()):
					n += 1
					_bericht[roundi(rad_to_deg(a) / 10.0) * 10] = true
	return n

## Schneidet bei 33 Grad einen senkrechten Schlitz durch Haut und Wand.
func _ausschneiden(d: PackedVector3Array) -> PackedVector3Array:
	var hin := Vector3(sin(deg_to_rad(33.0)), 0, cos(deg_to_rad(33.0)))
	var quer := hin.cross(Vector3.UP)
	var aus := PackedVector3Array()
	for i in range(0, d.size(), 3):
		var a := d[i]
		if (d[i] + d[i + 1] + d[i + 2]).dot(hin) < 0.0:
			aus.append_array([a, d[i + 1], d[i + 2]])
			continue
		var ganz := PackedVector3Array([a, d[i + 1], d[i + 2]]) # an den Schlitzkanten teilen: Nur was dazwischen liegt, fällt weg
		var links := Geometry3D.clip_polygon(ganz, Plane(quer, -_loch_m * 0.5))
		var rechts := Geometry3D.clip_polygon(ganz, Plane(-quer, -_loch_m * 0.5))
		for teil: PackedVector3Array in [links, rechts]:
			for k in range(1, teil.size() - 1):
				aus.append_array([teil[0], teil[k], teil[k + 1]])
	return aus

func _mitte(i: int, versatz := 0.0) -> Vector3i: # zwei Raster, falls eine Mitte genau auf der Kante liegt
	return Vector3i(((_d[i] + _d[i + 1] + _d[i + 2]) * 300.0 + Vector3.ONE * versatz).round())

## Sieht dieser Strahl durch eine Lücke? Rückseiten zeichnet die Karte nicht, der Strahl geht hindurch.
func _offen(t: TriangleMesh, von: Vector3, r: Vector3) -> bool:
	var hinten := 0
	for versuch in 12:
		var e := t.intersect_ray(von, r)
		if e.is_empty():
			return hinten > 0
		var f := int(e["face_index"]) * 3 # die Normale aus der Antwort zeigt immer zum Auge
		if (_d[f + 2] - _d[f]).cross(_d[f + 1] - _d[f]).dot(r) < 0.0:
			return hinten > 0
		if _doppelt[[0, _mitte(f)]] == 3 or _doppelt[[1, _mitte(f, 0.5)]] == 3: # die flache Naht der Wand hat beide Seiten: Von jeder ist eine zu sehen
			return hinten > 0
		hinten += 1
		von = e["position"] + r * 0.002
	return true
