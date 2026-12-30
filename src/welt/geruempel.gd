class_name Geruempel
extends Brocken
## Die Haufen der Fundgrube: Münzen, Schrauben und Spielzeug, mit altem Bonbon verklebt. Der Magnet richtet ihr Metall auf.
## In jedem steckt etwas (siehe fundgrube.gd), einige hängen an Ketten an der Wand und fallen, wenn man daran zieht.

const WAND := 1
const GEFALLEN := 3
const AN_DER_WAND := 0.15             # Anteil an Ketten
const REISST_AB := 0.45               # so weit gelöst reißt die Kette
const AUFSTEHEN_S := 0.45
const INHALT_BILD := {"krempel": "krempel", "metallkern": "metall", "fund": "fund", "springfeder": "feder"}

signal geoeffnet(k: int, was: String)

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, adern_gesichert: Array = []) -> void:
	super(w, m, t, anzahl, gesichert, adern_gesichert)
	var z := RandomNumberGenerator.new()
	z.seed = 606
	for k in liste.size():
		var b := liste[k]
		b.inhalt = Fundgrube.inhalt(Spiel.bal, k)
		_inhalt_zeigen(b)
		var hing := fmod((k + 0.5) * 0.7548776662, 1.0) < AN_DER_WAND
		var schon_unten: bool = k < gesichert.size() and gesichert[k].size() > 3 and int(gesichert[k][3]) == GEFALLEN
		if hing and not schon_unten and b.rest > 0.0:
			_aufhaengen(b, z)
		elif hing:
			b.wo = GEFALLEN
			b.y0 = INF
		b.y = _soll(b)
		_stellen(b)

## Sucht einen Platz an der Wand und hängt den Haufen an zwei Ketten.
func _aufhaengen(b: Berg, z: RandomNumberGenerator) -> void:
	b.wo = WAND
	b.radius = z.randf_range(1.2, 1.6)
	for versuch in 40:
		var a := z.randf() * TAU
		var p := Vector3(cos(a) * 17.0, -thema.tiefe + z.randf_range(8.5, 14.0), sin(a) * 17.0)
		var r := Look.wandradius(p) - 0.75 * b.radius
		b.x = cos(a) * r
		b.z = sin(a) * r
		b.y0 = p.y
		var eng := false
		for c in liste:
			eng = eng or (c != b and c.wo == WAND and Vector3(c.x - b.x, c.y0 - b.y0, c.z - b.z).length() < 4.5)
		if not eng:
			break
	b.kette = Look.haufen_kette(self, Vector3(b.x, b.y0, b.z), b.radius)

func _soll(b: Berg) -> float:
	return b.y0 if b.wo == WAND else super(b)

func _haerte(b: Berg) -> float:
	return haerte * Fundgrube.arbeit_mal(Spiel.bal, b.inhalt)

func _bild_bauen(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := super(k, z)
	n.rotation = Vector3(z.randf_range(-0.35, 0.35), z.randf() * TAU, z.randf_range(-0.35, 0.35))
	# Das aufgestellte Metall und das Zeichen für die Röntgenbrille liegen genau auf dem Haufen
	var stachel := _dazu(Thema._netz("metallstachel", "Metall%d" % (k % 4), 2.0), "metallstachel", n)
	stachel.name = "Stachel"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	_dazu(q, "roentgen_inhalt", n).name = "Zeichen"
	return n

func _dazu(netz: Mesh, stoff: String, n: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = netz
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	mm.set_instance_color(0, Color.WHITE)
	mm.set_instance_custom_data(0, (n.get_child(0) as MultiMeshInstance3D).multimesh.get_instance_custom_data(0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Look.material(stoff)
	mi.visible = false
	n.add_child(mi)
	return mi

func _inhalt_zeigen(b: Berg) -> void:
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		c.b = Look.INHALT[INHALT_BILD[b.inhalt]]
		mi.multimesh.set_instance_custom_data(0, c)

## r = Lücken, g = Metall steht auf. Beides wandert weich, neu gesetzt wird nur bei sichtbarer Änderung.
## Was an der Kette hängt, trägt nur, wer von oben kommt.
func standhoehe(x: float, z: float, h: float) -> float:
	var fuss := welt.ich.ort.y if welt.ich else -INF
	for b in liste:
		if b.frei and (b.wo != WAND or b.y < fuss + 0.75):
			var g := groesse(b) * 0.92
			var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
			if d2 < g * g:
				h = maxf(h, b.y + sqrt(g * g - d2) * b.sorte.dicke)
	return h

func _risse_zeigen(b: Berg) -> void:
	var st := roundi(b.weich * 40.0) * 100 + roundi(b.auf * 20.0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(b.weich, b.auf, c.b, c.a))
	(b.bild.get_node("Stachel") as Node3D).visible = b.auf > 0.02

func roentgen(an: bool) -> void:
	_durchleuchtet = an
	for b in liste:
		(b.bild.get_node("Zeichen") as Node3D).visible = an

var _durchleuchtet := false

## Aus der Nähe kleiner, sonst verdecken die Zeichen alles
func _zeichen_messen() -> void:
	var auge := welt.ich.auge()
	for b in liste:
		if b.frei:
			(b.bild.get_node("Zeichen") as Node3D).scale = Vector3.ONE * clampf(b.bild.global_position.distance_to(auge) / 15.0, 0.12, 0.8)

func _process(dt: float) -> void:
	if _durchleuchtet:
		_zeichen_messen()
	for b in liste:
		b.auf = move_toward(b.auf, 1.0 if b.zug_uhr > 0.0 else 0.0, dt / AUFSTEHEN_S)
		if b.wo == WAND and b.arbeit >= REISST_AB:
			_kette_reisst(b)
	super(dt)

func _kette_reisst(b: Berg) -> void:
	b.wo = GEFALLEN
	b.y0 = INF
	b.fall = 0.0
	# etwas von der Wand weg, damit er frei liegt
	b.ziel = Vector2(b.x, b.z) * 0.84
	if b.kette:
		b.kette.queue_free()
		b.kette = null
	Klang.spiele("kette_reisst", Vector3(b.x, b.y, b.z))
	welt.effekte.zeigen("funken", Vector3(b.x, b.y + 1.5, b.z))

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	super(k, flocken, letzter, von, basis, teile)
	if letzter:
		geoeffnet.emit(k, liste[k].inhalt)

## Ganze Haufen nimmt nur das Walfischmaul.
func schluckbar(k: int) -> bool:
	return liste[k].frei and (Ueberraschung.hat("maul") or (liste[k].arbeit >= Fundgrube.schluckt_ab(Spiel.bal) and Spiel.wert("schluckgroesse") >= 4.0))

func verschlucken(k: int, wer: int, kennung: int) -> void:
	var b := liste[k]
	if b.kette:
		_kette_reisst(b)
	super(k, wer, kennung)
	geoeffnet.emit(k, b.inhalt)
	if wer == welt.ich.id:
		welt.ich.ansicht.maul_schluckt()

func abstuerzen() -> void:
	for b in liste:
		if b.wo == WAND:
			_kette_reisst(b)
	super()

func packen() -> Array:
	var a := super()
	for k in a.size():
		a[k].append(liste[k].wo)
	return a
