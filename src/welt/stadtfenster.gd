class_name Stadtfenster
extends Node3D
## Zwölf Fenster sind blind vor Staub. Wer eines putzt, sieht dahinter eine kleine Szene, wie es dort einmal war, als Schattentheater.
## Hinter manchen liegt der nächste fällige Fund.

const PUTZT_S := 2.2
const NAH := 3.4
const SZENE_S := 14.0
const TEXTE := ["Bruno kniet mit einem Ring vor einer Frau mit Sonnenhut.", "Ein Junge übt Blockflöte. Die Nachbarn halten sich die Ohren zu.",
	"Eine Mutter hängt eine goldene Schallplatte auf.", "Ein leeres Zimmer mit vier Helmen an der Wand.",
	"Zwei Brüder streiten um das letzte Stück Kuchen. Der Hund frisst es.", "Jemand misst ein Kind am Türrahmen. Es steht auf den Zehenspitzen.",
	"Eine Oma tanzt mit dem Staubsauger.", "Ein Kater schläft auf der Zeitung, die gerade jemand liest.",
	"Ein Vater baut ein Regal. Es bleiben elf Schrauben übrig.", "Drei Kinder unter einer Decke mit einer Taschenlampe.",
	"Jemand gießt eine Pflanze aus Plastik.", "Ein Bett mit einem sehr großen Pyjama. Der Knopf fehlt schon damals."]

var welt: Welt
var geputzt := PackedByteArray()
var _uhr := 0.0
var _wisch := 0.0
var _nr := -1
var _bilder: Array[Node3D] = []
var _haus := PackedInt32Array()
var _szene := -1
var _szene_uhr := 0.0

func aufbauen(w: Welt, d: Array) -> void:
	welt = w
	name = "Fenster"
	geputzt.resize(TEXTE.size())
	_haus.resize(TEXTE.size())
	for k in TEXTE.size():
		geputzt[k] = int(d[k]) if k < d.size() else 0
		_haus[k] = -1
		_bilder.append(null)

func packen() -> Array:
	return Array(geputzt)

## Welches Haus zeigt dieses Fenster? Verschwindet es ungeputzt, wandert die Szene zum nächsten.
func _haus_suchen(nr: int) -> int:
	var br := welt.schichtwelt.brocken as Haeuser
	var n := br.liste.size()
	for q in n:
		var k := (nr * 11 + q) % n
		if br.liste[k].frei and br.stufen_weg(br.liste[k]) < 2 and k not in _haus:
			return k
	return -1

func _process(dt: float) -> void:
	if _szene >= 0:
		_szene_uhr += dt
		_spielen()
	_uhr += dt
	if _uhr < 0.5 or not Spiel.frei("fensterputzer"):
		return
	_uhr = 0.0
	var br := welt.schichtwelt.brocken as Haeuser
	for nr in _haus.size():
		var k := _haus[nr]
		if k >= 0 and (not br.liste[k].frei or br.stufen_weg(br.liste[k]) >= 2):
			_haus[nr] = -1
			if _bilder[nr]:
				_bilder[nr].visible = false
		if _haus[nr] < 0 and geputzt[nr] == 0:
			_haus[nr] = _haus_suchen(nr)
		if _haus[nr] >= 0:
			if _bilder[nr] == null:
				_bilder[nr] = _bauen(nr)
			_hinhaengen(nr)

func _hinhaengen(nr: int) -> void:
	var br := welt.schichtwelt.brocken as Haeuser
	var b := br.liste[_haus[nr]]
	var g := br.gier[_haus[nr]]
	var vorn := Vector3(sin(g), 0, cos(g))
	var y := maxf(b.y + 0.1, welt.gelaende.hoehe(b.x + vorn.x * b.radius, b.z + vorn.z * b.radius) + 0.8)
	_bilder[nr].visible = y < br.oben(b) - 0.2
	_bilder[nr].position = Vector3(b.x, y, b.z) + vorn * (b.radius * 0.94 + 0.05)
	_bilder[nr].rotation.y = g

func _bauen(nr: int) -> Node3D:
	var P := RockoPlatzhalter
	var n := Node3D.new()
	for s: Array in [[Vector3(0, 0.62, 0), Vector3(1.5, 0.1, 0.12)], [Vector3(0, -0.62, 0.05), Vector3(1.6, 0.1, 0.22)], [Vector3(-0.72, 0, 0), Vector3(0.1, 1.3, 0.12)], [Vector3(0.72, 0, 0), Vector3(0.1, 1.3, 0.12)]]:
		P.teil(n, P.kasten(s[1].x, s[1].y, s[1].z), "Creme", s[0])
	var hinten := StandardMaterial3D.new()
	hinten.albedo_color = Color("c98a42")
	hinten.emission_enabled = true
	hinten.emission = Color("ffb45a")
	hinten.emission_energy_multiplier = 0.9
	P.eigen(n, P.kasten(1.4, 1.2, 0.02), hinten, Vector3(0, 0, -0.03), Vector3.ZERO, Vector3.ONE, "Licht")
	var theater := Node3D.new()
	theater.name = "Theater"
	n.add_child(theater)
	_szene_bauen(theater, nr)
	var staub := StandardMaterial3D.new()
	staub.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	staub.albedo_color = Color(0.50, 0.46, 0.42, 0.96)
	staub.roughness = 1.0
	P.eigen(n, P.kasten(1.4, 1.2, 0.02), staub, Vector3(0, 0, 0.05), Vector3.ZERO, Vector3.ONE, "Staub")
	if geputzt[nr]:
		staub.albedo_color.a = 0.0
	add_child(n)
	return n

## Schattenrisse aus einfachen Formen: links und rechts eine Figur, dazu ein Ding. Reicht, bis es die gemalten Bilder gibt.
func _szene_bauen(n: Node3D, nr: int) -> void:
	var schwarz := StandardMaterial3D.new()
	schwarz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	schwarz.albedo_color = Color("2a1622")
	var P := RockoPlatzhalter
	for k in 2:
		var f := Node3D.new()
		f.name = "Figur%d" % k
		var klein: float = [[0.62, 1.0], [0.6, 1.0], [1.0, 0.4], [0.0, 0.0], [0.7, 0.72], [1.0, 0.55], [1.0, 0.5], [1.0, 0.45], [1.0, 0.5], [0.55, 0.6], [1.0, 0.4], [0.0, 1.2]][nr][k]
		f.position = Vector3(-0.32 + 0.64 * k, -0.6, 0)
		n.add_child(f)
		if klein <= 0.0:
			continue
		P.eigen(f, P.kugel(0.13), schwarz, Vector3(0, 0.78 * klein, 0), Vector3.ZERO, Vector3(1, 1.05, 0.1))
		P.eigen(f, P.rolle(0.2, 0.1, 0.62 * klein), schwarz, Vector3(0, 0.33 * klein, 0), Vector3.ZERO, Vector3(1, 1, 0.1))
		P.eigen(f, P.kasten(0.3, 0.06, 0.02), schwarz, Vector3(0.15 - 0.3 * k, 0.5 * klein, 0), Vector3(0, 0, 0.4 - 0.8 * k), Vector3.ONE, "Arm")
	var ding := Node3D.new()
	ding.name = "Ding"
	n.add_child(ding)
	match nr:
		0: P.eigen(ding, P.reif(0.05, 0.015), schwarz, Vector3(0, -0.05, 0), Vector3(PI * 0.5, 0, 0))
		2: P.eigen(ding, P.rolle(0.17, 0.17, 0.02, 24), schwarz, Vector3(0.05, 0.32, 0), Vector3(PI * 0.5, 0, 0))
		3:
			for k in 4:
				P.eigen(ding, P.kugel(0.13), schwarz, Vector3(-0.48 + 0.32 * k, 0.15, 0), Vector3.ZERO, Vector3(1, 0.9, 0.1))
		8: P.eigen(ding, P.kasten(0.3, 0.9, 0.02), schwarz, Vector3(0.05, -0.15, 0), Vector3(0, 0, 0.12))
		_: P.eigen(ding, P.kugel(0.09), schwarz, Vector3(0, -0.38, 0), Vector3.ZERO, Vector3(1.4, 0.8, 0.1))

func nah(p: Vector3) -> int:
	if not Spiel.frei("fensterputzer"):
		return -1
	for nr in _haus.size():
		if geputzt[nr] == 0 and _haus[nr] >= 0 and _bilder[nr] and _bilder[nr].visible and p.distance_to(_bilder[nr].position) < NAH:
			return nr
	return -1

func aufforderung() -> String:
	if nah(welt.ich.ort) < 0:
		return ""
	return "E halten: Fenster putzen" if _wisch <= 0.0 else "Quietsch …  %d %%" % int(_wisch / PUTZT_S * 100.0)

func benutzen() -> bool:
	var nr := nah(welt.ich.ort)
	if nr < 0 or not welt.ich.steuerung.benutzen:
		_wisch = 0.0
		return false
	if nr != _nr:
		_wisch = 0.0
	_nr = nr
	if fmod(_wisch, 0.7) < get_process_delta_time():
		Klang.spiele("fenster_quietscht", _bilder[nr].position, randf_range(0.9, 1.15), 0.7)
	_wisch += get_process_delta_time()
	(_bilder[nr].get_node("Staub") as MeshInstance3D).material_override.albedo_color.a = 0.96 * (1.0 - _wisch / PUTZT_S)
	if _wisch >= PUTZT_S:
		_wisch = 0.0
		_putzen.rpc(nr)
	return true

@rpc("any_peer", "call_local", "reliable")
func _putzen(nr: int) -> void:
	if nr < 0 or nr >= geputzt.size() or geputzt[nr] or not Spiel.frei("fensterputzer"):
		return
	geputzt[nr] = 1
	var da := _bilder[nr] != null and _bilder[nr].visible
	var o := _bilder[nr].position if da else welt.ich.ort
	if da:
		(_bilder[nr].get_node("Staub") as MeshInstance3D).visible = false
		_szene = nr
		_szene_uhr = 0.0
		Klang.spiele("szene_%d" % nr, o)
	if welt.ich.ort.distance_to(o) < 14.0:
		welt.hinweis.emit(TEXTE[nr])
	if Spiel.bin_gastgeber():
		var vor := o + Vector3(sin(_bilder[nr].rotation.y), 0, cos(_bilder[nr].rotation.y)) * 1.6 if da else o
		welt.schichtwelt.funde.vorziehen(vor.x, vor.z)

func _spielen() -> void:
	var b := _bilder[_szene]
	if _szene_uhr > SZENE_S or b == null:
		_szene = -1
		return
	var th := b.get_node("Theater") as Node3D
	for k in 2:
		var f := th.get_node("Figur%d" % k) as Node3D
		f.rotation.z = 0.06 * sin(_szene_uhr * (2.2 + k * 0.7) + k)
		f.position.y = -0.6 + 0.03 * absf(sin(_szene_uhr * (3.0 + k)))
		var arm := f.get_node_or_null("Arm") as Node3D
		if arm:
			arm.rotation.z = (0.4 + 0.35 * sin(_szene_uhr * 2.6 + k * 2.0)) * (1 - 2 * k)
	(th.get_node("Ding") as Node3D).position.y = 0.03 * sin(_szene_uhr * 2.0)
