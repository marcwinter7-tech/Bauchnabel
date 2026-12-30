class_name Fundstuecke
extends Node3D
## Etwa alle zwei Minuten taucht auf der Masse ein Fundstück auf. Drüberlaufen oder ansaugen: Geld, mal wenig, mal sehr viel.

const ARTEN := {
	2: [["sockenfaden", "Sockenfaden"], ["hemdknopf", "Hemdknopf"], ["pflasterrest", "Pflasterrest"], ["baustein", "Bunter Baustein"], ["wattestaebchen", "Wattestäbchen"]],
	3: [["muenze_alt", "Alte Münze"], ["zahnstocher", "Zahnstocher"], ["sonnenblumenkern", "Sonnenblumenkern"], ["perle", "Verlorene Perle"], ["reisskorn", "Reiskorn"]],
}

var welt: Welt
var liegt := ""                   # Kennung des Fundstücks, das gerade daliegt
var ort := Vector3.ZERO
var _uhr := 0.0
var _zeit := 0.0
var _bild: Node3D
var _licht: OmniLight3D
var _schein: MeshInstance3D

func _ready() -> void:
	_uhr = float(Spiel.bal.roh["funde"]["alle_s"]) * 0.6
	Spiel.fund_gemacht.connect(_gemacht)

static func name_von(id: String) -> String:
	for nr: int in ARTEN:
		for a: Array in ARTEN[nr]:
			if a[0] == id:
				return a[1]
	return id

func _process(dt: float) -> void:
	_zeit += dt
	if liegt == "":
		if Spiel.bin_gastgeber() and not Spiel.stand.unten_offen():
			_uhr -= dt
			if _uhr <= 0.0:
				_uhr = float(Spiel.bal.roh["funde"]["alle_s"])
				var a := randf() * TAU
				var r := randf_range(7.0, 15.0)
				var arten: Array = ARTEN.get(welt.schichtwelt.thema.nr, ARTEN[2])
				welt.schichtwelt.fund_legen.rpc(arten[randi() % arten.size()][0], sin(a) * r, cos(a) * r)
		return
	# Steckt halb im Haufen und dreht sich langsam heraus
	ort.y = welt.gelaende.hoehe(ort.x, ort.z) + 0.75
	_bild.position = ort + Vector3.UP * (welt.gelaende.versatz(ort.x, ort.z) + 0.12 * sin(_zeit * 2.2))
	_bild.rotation.y += dt * 1.1
	_schein.visible = Spiel.frei("spuernase")
	_licht.light_energy = 1.4 + 0.5 * sin(_zeit * 3.0)
	if welt.ich.ort.distance_to(ort) < 2.4 or (welt.ich.saugen.an and welt.ich.auge().distance_to(ort) < 5.0 and welt.ich.blick().dot((ort - welt.ich.auge()).normalized()) > 0.9):
		var id := liegt
		liegt = "" # nicht doppelt melden
		_bild.visible = false
		if id != "":
			_genommen = id
			welt.schichtwelt.fund_nehmen.rpc()

var _genommen := ""

func legen(id: String, x: float, z: float) -> void:
	liegt = id
	_genommen = ""
	ort = Vector3(x, 0, z)
	if _bild:
		_bild.queue_free()
	_bild = Modelle.laden(id)
	if _bild == null:
		_bild = _formen(id)
	add_child(_bild)
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffe08a")
	_licht.omni_range = 4.5
	_licht.position.y = 0.6
	_bild.add_child(_licht)
	_schein = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.2, 3.2)
	_schein.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.albedo_texture = Effekte._weich()
	m.albedo_color = Color(1.0, 0.8, 0.35, 0.55)
	_schein.material_override = m
	_bild.add_child(_schein)
	Klang.spiele("fund", Vector3(x, welt.gelaende.hoehe(x, z), z))

func nehmen() -> void:
	var id := liegt if liegt != "" else _genommen
	if id == "":
		return
	liegt = ""
	_genommen = ""
	_bild.visible = false
	welt.effekte.zeigen("funken", ort)
	if Spiel.bin_gastgeber():
		Spiel.bonus_geben(wert(), id)

## 18 s x Fundbonus x Einnahmen je Sekunde x Zufall, nie leer
static func wert() -> float:
	var f: Dictionary = Spiel.bal.roh["funde"]
	var x := randf()
	var mal := 1.0
	for v: Array in f["verteilung"]:
		x -= float(v[0])
		if x <= 0.0:
			mal = float(v[1])
			break
	return maxf(10.0, float(f["basis_s_je_funde_bonus"]) * Spiel.wert("funde_bonus") * Spiel.euro_pro_minute() / 60.0 * mal)

func _gemacht(id: String, betrag: float) -> void:
	Klang.spiele_flach("fund_nehmen")
	welt.hinweis.emit("%s gefunden: %s" % [name_von(id), Zahlen.geld(betrag)])

## Einfache, aber sauber bekleidete Formen, bis die Blender-Fundstücke da sind.
func _formen(id: String) -> Node3D:
	var n := Node3D.new()
	var teil := func(netz: Mesh, stoff: String, o := Vector3.ZERO, d := Vector3.ZERO) -> void:
		Platzhalter.teil(n, netz, Look.stoff(stoff), o, d)
	match id:
		"sockenfaden":
			var p := PackedVector3Array()
			for i in 60:
				var t := i / 59.0
				p.append(Vector3(cos(t * 14.0) * (0.75 - 0.3 * t), t * 0.7 - 0.2, sin(t * 14.0) * (0.75 - 0.3 * t)))
			teil.call(Knoten.schlauch(p, 0.09, 8), "StoffRot")
		"hemdknopf", "perle", "muenze_alt":
			var t := TorusMesh.new()
			t.inner_radius = 0.5; t.outer_radius = 0.78
			teil.call(t, "Weiss" if id == "hemdknopf" else "Messing", Vector3.ZERO, Vector3(PI / 2, 0, 0))
			teil.call(Platzhalter.zylinder(0.6, 0.6, 0.12, 28), "Creme" if id == "hemdknopf" else "Gold", Vector3.ZERO, Vector3(PI / 2, 0, 0))
			if id == "hemdknopf":
				for q in 4:
					teil.call(Platzhalter.zylinder(0.09, 0.09, 0.16, 12), "Kohle", Vector3(0.2 * (1 if q & 1 else -1), 0.2 * (1 if q & 2 else -1), 0), Vector3(PI / 2, 0, 0))
		"pflasterrest":
			teil.call(Platzhalter.kiste(1.9, 0.09, 0.7), "Pflaster", Vector3.ZERO, Vector3(0.5, 0, 0.2))
			teil.call(Platzhalter.kiste(0.65, 0.14, 0.6), "Mull", Vector3.ZERO, Vector3(0.5, 0, 0.2))
		"baustein":
			teil.call(Platzhalter.kiste(1.3, 0.5, 0.75), "Rosa", Vector3.ZERO, Vector3(0.3, 0, 0.2))
			for q in 4:
				teil.call(Platzhalter.zylinder(0.13, 0.13, 0.66, 16), "Rosa", Vector3(-0.48 + 0.32 * q, 0.02, 0), Vector3(0.3, 0, 0.2))
		_:
			teil.call(Platzhalter.zylinder(0.07, 0.07, 1.9, 12), "HolzHell", Vector3.ZERO, Vector3(0, 0, 1.0))
			for s: float in [-1.0, 1.0]:
				var k := CapsuleMesh.new()
				k.radius = 0.2; k.height = 0.62
				teil.call(k, "Mull", Vector3(sin(1.0) * -0.95 * s, cos(1.0) * 0.95 * s, 0), Vector3(0, 0, 1.0))
	return n
