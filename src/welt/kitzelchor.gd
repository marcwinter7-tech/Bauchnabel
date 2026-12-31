class_name Kitzelchor
extends Node3D
## Der Kitzelchor: Dreißig Milben sitzen auf drei Garnseilen an der Nabelwand, singen und kitzeln Bruno im Kanon.
## Die Anzeige des Kitzelrauschs füllt sich davon langsam von selbst, das rechnet der Gastgeber in kitzelrausch.gd.

const REIHEN := 3
const JE_REIHE := 10
const BOGEN := 0.62                   # so breit sitzen sie, im Winkel gemessen
const REIHE_M := 1.15
const UEBER_BODEN := 5.2
const EINSATZ_S := 0.72               # so viel später setzt die nächste Reihe ein
const LIED_S := 7.5
const GROSS := 1.75                  # sie sitzen weit oben, von unten sähe man sie sonst kaum

var welt: Welt
var _mm: MultiMesh
var _federn: MultiMesh
var _seile: Array[MeshInstance3D] = []
var _uhr := 0.0
var _winkel := 0.0
var _boden := INF
var _welt_von: Node
var _kichert := 24.0
var _einsatz := REIHEN
var _huepf := 0.0
var _lichter: Array[OmniLight3D] = []

func _ready() -> void:
	name = "Kitzelchor"
	visible = false

func singt() -> bool:
	return Spiel.frei("kitzelchor") and Spiel.stand.milben > 0.0

## So viel gibt er je Sekunde zur Kitzelanzeige dazu
func fuellt() -> float:
	return float(Milben.stadt(Spiel.bal)["kitzelchor"]["fuellt_je_s"]) if singt() else 0.0

func _bauen() -> void:
	_mm = _vielfach(Look.netz("milbe_fern", "Fern_nuss"), Look.material("milbe"))
	_federn = _vielfach(Milbenvolk.bunt(Look.netz("kitzelfeder", "Feder_3")), null)
	for r in REIHEN:
		var s := MeshInstance3D.new()
		s.material_override = Look.stoff(["GarnRot", "GarnCreme", "GarnPetrol"][r])
		add_child(s)
		_seile.append(s)

## Warmes Licht wie auf einer Bühne, sonst verschwinden sie im Schatten der Falten
func _anleuchten() -> void:
	for k in 2:
		var l := OmniLight3D.new()
		l.light_color = Color("ffcf94")
		l.light_energy = 2.2
		l.omni_range = 7.5
		l.shadow_enabled = false
		var o := _sitz(1, 0.25 + 0.5 * k)
		l.position = o * Vector3(0.78, 1, 0.78) + Vector3.UP * 0.8
		add_child(l)
		_lichter.append(l)

func _vielfach(netz: Mesh, stoff: Material) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = netz
	m.instance_count = REIHEN * JE_REIHE
	var i := MultiMeshInstance3D.new()
	i.multimesh = m
	i.material_override = stoff
	i.custom_aabb = AABB(Vector3(-21, -8, -21), Vector3(42, 16, 42))
	add_child(i)
	for k in m.instance_count:
		m.set_instance_color(k, Color.WHITE)
	if stoff:
		welt.volk.naehe.menge(i, "nuss")
	return m

## Wo sie sitzen: neben Treppen, Leitern und Trichtern
func _platz_suchen() -> void:
	_welt_von = welt.schichtwelt
	_winkel = 2.3
	if welt.gelaende.stadt:
		for k in 40:
			var w := 2.3 + k * 0.17
			var gut := true
			for q in 5:
				gut = gut and welt.schichtwelt.stadt.wand_frei(w + (q - 2) * BOGEN * 0.25)
			if gut:
				_winkel = w
				break
	_boden = _hoehe()

func _hoehe() -> float:
	return welt.gelaende.hoehe(sin(_winkel) * 16.0, cos(_winkel) * 16.0) + UEBER_BODEN

## Die Seile hängen zwischen den Sitzen leicht durch, hier ist der Ort einer Milbe darauf.
func _sitz(r: int, t: float) -> Vector3:
	var w := _winkel + (t - 0.5) * BOGEN
	var y := r * REIHE_M - 0.45 * sin(t * PI)
	var weit := welt.gelaende.wand(_boden + y) - 0.75
	return Vector3(sin(w) * weit, y, cos(w) * weit)

func _seile_spannen() -> void:
	for r in REIHEN:
		var a := _sitz(r, -0.06)
		var b := _sitz(r, 1.06)
		var tief := _sitz(r, 0.5)
		_seile[r].mesh = Look.faden_netz(a + a.normalized() * 0.5, tief, 0.09, 0.08, 0.5, r)
		var zwei := MeshInstance3D.new() if _seile[r].get_child_count() == 0 else _seile[r].get_child(0) as MeshInstance3D
		if zwei.get_parent() == null:
			zwei.material_override = _seile[r].material_override
			_seile[r].add_child(zwei)
		zwei.mesh = Look.faden_netz(tief, b + b.normalized() * 0.5, 0.09, 0.08, 0.5, r + 5)

func _process(dt: float) -> void:
	visible = singt() and welt.schichtwelt != null and welt.ich.im_nabel()
	if not visible:
		return
	_uhr += dt
	if _mm == null:
		_bauen()
	if _welt_von != welt.schichtwelt:
		_platz_suchen()
		_seile_spannen()
		for l in _lichter:
			l.queue_free()
		_lichter.clear()
		_anleuchten()
	var soll := _hoehe()
	if absf(soll - _boden) > 0.4: # der Boden sinkt, sie lassen sich an den Seilen nach
		var neu := move_toward(_boden, soll, dt * 0.8)
		if absf(welt.gelaende.wand(neu) - welt.gelaende.wand(_boden)) > 0.02:
			_seile_spannen()
		_boden = neu
	position.y = _boden + welt.gelaende.versatz(0, 0)
	_huepf = maxf(0.0, _huepf - dt)
	_singen(dt)
	if welt.ich.ort.distance_to(global_position + _sitz(1, 0.5)) > 60.0:
		return
	for r in REIHEN:
		for k in JE_REIHE:
			var nr := r * JE_REIHE + k
			var t := (k + 0.5) / JE_REIHE
			var o := _sitz(r, t)
			var takt := _uhr * TAU / (EINSATZ_S * 2.0) - r * PI * 0.5 - k * 0.12
			var innen := atan2(-o.x, -o.z)
			var b := Basis(Vector3.UP, innen) * Basis(Vector3.BACK, 0.16 * sin(takt))
			var g := GROSS + 0.18 * fmod(nr * 0.618, 1.0)
			_mm.set_instance_transform(nr, Transform3D(b.scaled_local(Vector3.ONE * g), o + Vector3.UP * (0.05 + 0.07 * maxf(0.0, sin(takt)))))
			_mm.set_instance_custom_data(nr, Color(3.0 if _huepf > 0.0 else 0.0, 0.001, fmod(nr * 0.618034, 1.0), fmod(nr * 0.381966, 1.0)))
			# Die Feder streicht hinter ihnen über die Haut
			var f := Basis(Vector3.UP, innen + PI) * Basis(Vector3.UP, 0.75 * sin(takt * 2.0)) * Basis(Vector3.RIGHT, 0.5)
			_federn.set_instance_transform(nr, Transform3D(f.scaled_local(Vector3.ONE * 1.3 * GROSS), o + b * Vector3(0.22, 0.3, -0.1) * GROSS))
			_federn.set_instance_custom_data(nr, Color(0, 0, 0, 0))

## Drei Reihen, drei Einsätze: eine Quinte höher, dann eine Oktave
func _singen(dt: float) -> void:
	var vorher := fmod(_uhr - dt, LIED_S)
	var jetzt := fmod(_uhr, LIED_S)
	var ort := global_position + _sitz(1, 0.5)
	for r in REIHEN:
		var wann := 0.2 + r * EINSATZ_S
		if vorher < wann and jetzt >= wann or jetzt < vorher and jetzt >= wann:
			Klang.spiele("chor_antwort", ort + Vector3.UP * r, [0.84, 1.0, 1.26][r], 0.5)
	_kichert -= dt
	if _kichert <= 0.0 and not welt.kitzel.lacht():
		_kichert = randf_range(28.0, 46.0)
		_huepf = 1.2
		Klang.spiele("bruno_kichert", ort, 0.95, 0.6)
