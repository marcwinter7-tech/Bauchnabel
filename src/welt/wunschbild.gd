class_name Wunschbild
extends Node3D
## Was eine Sternschnuppe an einer Figur für immer verändert. Es sieht nur schön aus und bringt nichts.

const SPUREN := 14

var sp: Spieler
var _l: Array = []
var _uhr := 0.0
var _spuren: Array = []               # [Bild, Stoff, Alter]
var _weg := 0.0
var _letzter := Vector3.INF
var _schweif: MeshInstance3D
var _punkte := PackedVector3Array()
var _bogen: MeshInstance3D
var _wuermer: Array[MeshInstance3D] = []
var _wolke: MeshInstance3D
var _war_oben := false

func zeigen(l: Array, dt: float) -> void:
	_l = l
	_uhr += dt
	var hoch := Vector3.UP * sp.welt.gelaende.versatz(sp.ort.x, sp.ort.z)
	var o := sp.ort + hoch
	if _hat("fussspuren"):
		_fussspuren(o, dt)
	if _hat("schweif"):
		_band(o)
	if _hat("singender_sauger") and sp == sp.welt.ich and sp.saugen.an:
		if fmod(_uhr, 0.42) < dt: # die Mühlenmelodie, einen Ton nach dem anderen
			Klang.spiele_flach("wunsch_%d" % [0, 2, 4, 5, 4, 2, 1, 3][int(_uhr / 0.42) % 8], 1.0, 0.18)
	if _hat("heiligenschein") and not sp.lokal:
		_regenbogen(o)
	if _hat("konfetti"):
		var oben := not sp.am_boden if sp.lokal else absf(sp.ort.y - sp.welt.gelaende.hoehe(sp.ort.x, sp.ort.z)) > 1.2
		if _war_oben and not oben:
			sp.welt.effekte.zeigen("konfetti", sp.ort + Vector3.UP * 0.5)
		_war_oben = oben
	if _hat("gluehwuermchen"):
		_leuchten(o)
	if _hat("eigene_wolke"):
		if _wolke == null:
			_wolke = WolkenPlatzhalter.woelkchen("WatteNah1")
			_wolke.scale = Vector3.ONE * 0.7
			add_child(_wolke)
			_wolke.position = o
		var a := sp.gier + 0.7
		_wolke.position = _wolke.position.lerp(o + Vector3(-sin(a) * 2.6, 2.7 + 0.1 * sin(_uhr), -cos(a) * 2.6), 1.0 - exp(-dt * 2.0))
	if _hat("glitzerschuss") and sp.saugen.schiesst and fmod(_uhr, 0.08) < dt:
		sp.welt.effekte.zeigen("glitzer", sp.muendung()["ort"] + sp.blick() * 1.4)

func _hat(id: String) -> bool:
	return id in _l

func _fussspuren(o: Vector3, dt: float) -> void:
	for q: Array in _spuren:
		q[2] += dt
		(q[0] as MeshInstance3D).visible = q[2] < 6.0
		(q[1] as StandardMaterial3D).albedo_color.a = 0.75 * smoothstep(6.0, 1.0, q[2])
	if _letzter == Vector3.INF:
		_letzter = o
	var auf := absf(sp.ort.y - sp.welt.standhoehe(sp.ort.x, sp.ort.z)) < 0.3 if sp.lokal else true
	if o.distance_to(_letzter) < 0.9 or not auf:
		return
	_letzter = o
	_weg += 1.0
	var q: Array
	if _spuren.size() < SPUREN:
		var m := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(0.24, 0.5)
		m.mesh = p
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.albedo_texture = Effekte._weich()
		s.albedo_color = Color("ffe9a0")
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		q = [m, s, 0.0]
	else:
		q = _spuren.pop_front()
	q[2] = 0.0
	_spuren.append(q)
	var seite := 0.16 if int(_weg) % 2 else -0.16
	(q[0] as Node3D).position = o + Vector3(cos(sp.gier) * seite, 0.05, -sin(sp.gier) * seite)
	(q[0] as Node3D).rotation.y = sp.gier

func _band(o: Vector3) -> void:
	var fliegt := sp.flug.an if sp.lokal else sp.figur.fliegt
	if fliegt:
		_punkte.insert(0, o + Vector3.UP * 0.7)
		if _punkte.size() > 34:
			_punkte.resize(34)
	elif not _punkte.is_empty():
		_punkte.remove_at(_punkte.size() - 1)
	if _schweif == null:
		_schweif = MeshInstance3D.new()
		_schweif.material_override = WolkenPlatzhalter.flugstoff(Color(0.86, 0.88, 1.0, 0.5))
		_schweif.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_schweif)
	_schweif.visible = _punkte.size() > 4
	if _schweif.visible:
		_schweif.mesh = WolkenPlatzhalter.band(_punkte.slice(2) if sp.lokal else _punkte, 0.5)

func _regenbogen(o: Vector3) -> void:
	if _bogen == null:
		_bogen = MeshInstance3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in 7:
			for i in 16:
				var e := []
				for q in 4:
					var a := PI * (i + q % 2) / 16.0
					e.append(Vector3(cos(a), sin(a), 0) * (0.30 + 0.025 * (f + q / 2)))
				for k: int in [0, 1, 2, 1, 3, 2]:
					st.set_color(Himmelsereignisse.FARBEN[6 - f])
					st.add_vertex(e[k])
		_bogen.mesh = st.commit()
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = true
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		_bogen.material_override = s
		_bogen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bogen)
	_bogen.position = o + Vector3.UP * 1.72
	_bogen.rotation.y = sp.gier

func _leuchten(o: Vector3) -> void:
	while _wuermer.size() < 3:
		var m := MeshInstance3D.new()
		m.mesh = RockoPlatzhalter.kugel(0.035)
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.albedo_color = Color("dcff8a")
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_wuermer.append(m)
	for k in 3:
		var a := _uhr * (0.7 + 0.2 * k) + k * 2.1
		_wuermer[k].position = o + Vector3(sin(a) * 1.6, 1.6 + 0.4 * sin(a * 1.7 + k), cos(a) * 1.6)
