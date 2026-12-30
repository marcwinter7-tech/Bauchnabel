class_name Schweissregen
extends Node3D
## Bruno rennt im Traum: Dicke Tropfen klatschen herunter, lösen den Schlamm an und machen alles rutschig.
## Am Helm klappt ein Papierschirmchen auf. Wer nass wird, dem laufen Tropfen am Rand des Visiers herunter.

const ALLE_S := 540.0
const DAUER_S := 25.0
const LOEST_S := 6.0                  # jede sichtbare Insel wird angelöst wie von so viel Schaum
const TROPFEN := 90
const FALLHOEHE := 13.0
const TEMPO := 15.0
const WEIT := 13.0
const TAKT_S := 1.0

var welt: Welt
var _t := -1.0
var _tropfen: MultiMesh
var _ort := PackedVector3Array()
var _uhr := PackedFloat32Array()
var _klatscht := 0.0
var _takt := 0.0
var _schirm: Node3D
var _ap: AnimationPlayer
var _anderer: Dictionary = {}         # Spieler -> Schirm auf seinem Helm

func laeuft() -> bool:
	return _t >= 0.0

func staerke() -> float:
	return smoothstep(0.0, 2.5, _t) * (1.0 - smoothstep(DAUER_S - 3.0, DAUER_S, _t)) if _t >= 0.0 else 0.0

func _ready() -> void:
	name = "Schweissregen"
	var form := SphereMesh.new()
	form.radius = 0.5
	form.height = 1.0
	form.radial_segments = 12
	form.rings = 8
	_tropfen = MultiMesh.new()
	_tropfen.transform_format = MultiMesh.TRANSFORM_3D
	_tropfen.mesh = form
	_tropfen.instance_count = TROPFEN
	_tropfen.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _tropfen
	mi.material_override = _nass()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -80, -40), Vector3(80, 80, 80))
	add_child(mi)
	_ort.resize(TROPFEN)
	_uhr.resize(TROPFEN)

func _nass() -> ShaderMaterial:
	var m := Look.stoff("Hatschi").duplicate() as ShaderMaterial
	for w: Array in [["tief", Color("#5b8794")], ["haut", Color("#cfe9ee")], ["herz", Color("#ffffff")]]:
		m.set_shader_parameter(w[0], w[1])
	return m

func starten() -> void:
	_t = 0.0
	for i in TROPFEN:
		_uhr[i] = -randf_range(0.0, 2.0)
	Klang.spiele_flach("schweiss_kommt")
	welt.hinweis.emit("Bruno rennt im Traum. Schirm auf, jetzt regnet es!")
	welt._knurr_soll = 0.25
	if _schirm == null:
		_schirm = _aufspannen(welt.ich.kamera, Vector3(0, -0.325, 0.1))
		_ap = _schirm.find_child("AnimationPlayer", true, false)
	_schirm.visible = true
	_ap.play("aufklappen")
	Klang.spiele_flach("schirm_auf")
	for id: int in welt.spieler:
		var s: Spieler = welt.spieler[id]
		if s.lokal or s.figur == null:
			continue
		var helm := s.figur.find_child("Helm", true, false) as Node3D
		if helm:
			_anderer[id] = _aufspannen(helm, Vector3(0, -0.1, 0))
			((_anderer[id] as Node).find_child("AnimationPlayer", true, false) as AnimationPlayer).play("aufklappen")

func _aufspannen(an: Node3D, wo: Vector3) -> Node3D:
	var n := Modelle.laden("papierschirm")
	n.position = wo
	an.add_child(n)
	return n

func _process(dt: float) -> void:
	if _t < 0.0:
		return
	_t += dt
	var s := staerke()
	Klang.schleife("schweiss_regen", s)
	_fallen(dt, s)
	_takt -= dt
	if _takt <= 0.0 and s > 0.4:
		_takt = TAKT_S
		_anloesen()
	if _t >= DAUER_S - 0.6 and _t - dt < DAUER_S - 0.6:
		_ap.play("zuklappen")
		welt._knurr_soll = 0.0
		for id: int in _anderer:
			if is_instance_valid(_anderer[id]):
				((_anderer[id] as Node).find_child("AnimationPlayer", true, false) as AnimationPlayer).play("zuklappen")
	if _t >= DAUER_S:
		_t = -1.0
		_schirm.visible = false
		_tropfen.visible_instance_count = 0
		Klang.schleife("schweiss_regen", 0.0)
		for id: int in _anderer:
			if is_instance_valid(_anderer[id]):
				(_anderer[id] as Node).queue_free()
		_anderer.clear()

## Tropfen fallen rund um einen herum, jeder klatscht dort auf, wo er ankommt.
func _fallen(dt: float, s: float) -> void:
	var g := welt.gelaende
	var mitte := welt.ich.ort
	var n := 0
	_klatscht -= dt
	for i in TROPFEN:
		_uhr[i] += dt
		if _uhr[i] < 0.0 or i > TROPFEN * s and _uhr[i] < dt * 2.0:
			continue
		if _uhr[i] < dt * 1.5 or _ort[i] == Vector3.ZERO:
			var a := randf() * TAU
			var r := WEIT * sqrt(randf())
			var p := Vector3(mitte.x + sin(a) * r, 0, mitte.z + cos(a) * r)
			p.y = g.hoehe(p.x, p.z)
			_ort[i] = p
			_uhr[i] = maxf(_uhr[i], 0.0)
		var h := FALLHOEHE - TEMPO * _uhr[i]
		if h <= 0.1:
			if n % 3 == 0:
				welt.effekte.zeigen("schweiss", _ort[i] + Vector3.UP * 0.1)
			if _klatscht <= 0.0:
				_klatscht = 0.07
				Klang.spiele("tropfen_klatscht", _ort[i])
			_uhr[i] = -randf_range(0.02, 0.5) if s > 0.05 else -99.0
			_ort[i] = Vector3.ZERO
			continue
		var gross := 0.2 + 0.16 * fmod(i * 0.618, 1.0)
		_tropfen.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(gross, gross * 1.9, gross)), _ort[i] + Vector3.UP * (h + g.versatz(_ort[i].x, _ort[i].z))))
		n += 1
	_tropfen.visible_instance_count = n

func _anloesen() -> void:
	var sw := welt.schichtwelt
	var alle := PackedInt32Array()
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	for k in sw.brocken.liste.size():
		if sw.brocken.liste[k].frei:
			alle.append(k)
			if Spiel.bin_gastgeber():
				sw.arbeit_melden(k, kraft * LOEST_S * TAKT_S / DAUER_S, kraft)
	for k in alle:
		sw.brocken.einschaeumen(k)
