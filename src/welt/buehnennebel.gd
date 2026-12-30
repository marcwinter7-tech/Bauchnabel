class_name Buehnennebel
extends Node3D
## Niesnebel (Knopf nach dem sechsten Nieser): Alle vier Minuten zieht er durch die Falten. Alles, was noch festsitzt, leuchtet darin,
## auch durch andere Klumpen und Wände hindurch. Wann er kommt, sagt die gemeinsame Spielzeit, darum braucht er kein Netz.

const PUNKTE := 60
const SCHWADEN := 5

var welt: Welt
var staerke := 0.0
var _schein := MultiMesh.new()
var _bild: MultiMeshInstance3D
var _stoff: StandardMaterial3D
var _nebel: Array[GPUParticles3D] = []
var _uhr := 0.0

func _bauen() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_schein.transform_format = MultiMesh.TRANSFORM_3D
	_schein.mesh = q
	_schein.instance_count = PUNKTE
	_schein.visible_instance_count = 0
	_stoff = StandardMaterial3D.new()
	_stoff.albedo_texture = Effekte._weich()
	_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_stoff.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_stoff.billboard_keep_scale = true
	_stoff.no_depth_test = true
	_bild = MultiMeshInstance3D.new()
	_bild.multimesh = _schein
	_bild.material_override = _stoff
	_bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bild.custom_aabb = AABB(Vector3(-25, -400, -25), Vector3(50, 420, 50))
	add_child(_bild)
	for k in SCHWADEN:
		var p := Discokugeln.wolkenbild(6.0, 46)
		p.emitting = false
		add_child(p)
		_nebel.append(p)

func _process(dt: float) -> void:
	var da := Spiel.frei("buehnennebel") and not Spiel.stand.unten_offen() and Glitzermoor.nebel_da(Spiel.bal, Spiel.stand.spielzeit)
	if da and _bild == null:
		_bauen()
	if _bild == null:
		return
	if da and staerke <= 0.0:
		Klang.spiele_flach("alles_trocknet", 0.7, 0.35)
		welt.hinweis.emit("Bühnennebel! Alles, was noch festsitzt, leuchtet.")
	staerke = move_toward(staerke, 1.0 if da else 0.0, dt * 0.5)
	_bild.visible = staerke > 0.0
	_uhr += dt
	for k in _nebel.size():
		_nebel[k].emitting = da
		var a := k * TAU / SCHWADEN + _uhr * 0.12
		var o := Vector3(sin(a), 0, cos(a)) * 10.0
		_nebel[k].position = Vector3(o.x, welt.gelaende.hoehe(o.x, o.z) + 2.5, o.z)
	if staerke <= 0.0:
		return
	var br := welt.schichtwelt.brocken
	var n := 0
	for k in br.liste.size():
		if n < PUNKTE and br.liste[k].rest > 0.0:
			var g := br.groesse(br.liste[k])
			_schein.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * g * 3.4), br.ort(k) + Vector3.UP * (g * 0.4 + welt.gelaende.versatz(br.liste[k].x, br.liste[k].z))))
			n += 1
	_schein.visible_instance_count = n
	var viel := 0.16 if br is Moebel else 1.0 # hundert Möbel dicht an dicht: Sonst addiert sich der Schein zu Weiß
	_stoff.albedo_color = Color(1.0, 0.62, 0.95, (0.34 + 0.08 * sin(_uhr * 2.4)) * staerke * viel)
