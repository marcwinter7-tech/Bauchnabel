class_name Sternenraum
extends Node3D
## Schicht 20: der Kugelraum. Hält Himmel, Sonne, Rasenstück, Planeten, Seile und Ereignisse zusammen. Alles, was über das Netz geht,
## läuft über diesen Knoten. Im Schacht des Nabels liegt eine Pfütze voller Sterne: Wer hineinfällt, taucht hier mitten im All auf.

const MITTE := Gelaende.ALL_MITTE
const ANKUNFT := Vector3(4, 13, 30)
const SONNE := Vector3(0.62, 0.30, -0.72)
const SCHLITZ := Vector3(-0.55, 0.42, 0.72)
const RASEN_R := 7.6
const FERN := 175.0                   # so weit zeichnet die Kamera hier
const WELLEN := 5

var welt: Welt
var planeten: Planeten
var staub: Staubdecke
var parade := Parade.new()
var ereignisse := Sternereignisse.new()
var nova := Supernova.new()
var bahn := Sternenbahn.new()
var horizont := Ereignishorizont.new()
var himmel: ShaderMaterial
var sterne: ShaderMaterial
var drin := false                     # der eigene Spieler ist im All
var verdeckt := 0.0                   # Finsternis
var faden := 0.0
var schaukelt := 0.12
var stoff := 0.0                      # 0 All, 1 Tuch
var _kugel: MeshInstance3D
var _sternbild: MeshInstance3D
var _pfuetze: MeshInstance3D
var _licht_war := {}
var _seile: Dictionary = {}           # Spieler -> [Seil, Schlinge, ...] je Planet
var _wuerfe: Dictionary = {}          # Spieler -> [Planet, Zeit, Dauer]
var _kreise: Dictionary = {}          # Spieler -> kreisendes Lasso
var _wellen: Array = []               # Druckwellen: [Bild, Alter, Ort, Stärke]
var _tropfen: Array = []
var _vorhang: ColorRect
var _blende := 0.0
var _uhr := 0.0
var _om := []                         # [Zeit bis zum Ton, Ort, Stärke]
var _flut := 0.0
var _reihen: Array[Node3D] = []
var _melden := 0.0
var _war_wirbel := {}

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Sternenraum"
	planeten = w.schichtwelt.brocken as Planeten
	staub = w.schichtwelt.decke as Staubdecke
	w.fusselfeld.planeten = planeten
	himmel = SternPlatzhalter.himmelsstoff()
	sterne = SternPlatzhalter.sternenstoff()
	_kugel = MeshInstance3D.new()
	_kugel.mesh = SternPlatzhalter.kugelnetz(4)
	_kugel.material_override = himmel
	_kugel.scale = Vector3.ONE * 80.0
	_kugel.position = MITTE
	_kugel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_kugel)
	_sternbild = MeshInstance3D.new()
	_sternbild.mesh = SternPlatzhalter.sternennetz(300)
	_sternbild.material_override = sterne
	_sternbild.custom_aabb = AABB(Vector3.ONE * -90.0, Vector3.ONE * 180.0)
	_sternbild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sternbild.position = MITTE
	add_child(_sternbild)
	for m: ShaderMaterial in [himmel, sterne]:
		m.set_shader_parameter("schlitz", SCHLITZ.normalized())
		m.set_shader_parameter("falte", -1.0)
	himmel.set_shader_parameter("sonne", SONNE.normalized())
	himmel.set_shader_parameter("eng", 0.0)
	sterne.set_shader_parameter("eng", 0.0)
	sterne.set_shader_parameter("da", 1.0)
	sterne.set_shader_parameter("verkehrt", 1.0 if bool(Spiel.stand.sterne.get("falsch", false)) else 0.0)
	_rasen_bauen()
	_pfuetze_bauen()
	var ebene := CanvasLayer.new()
	ebene.layer = 1
	add_child(ebene)
	_vorhang = ColorRect.new()
	_vorhang.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vorhang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vorhang.visible = false
	ebene.add_child(_vorhang)
	for k in WELLEN:
		var m := MeshInstance3D.new()
		m.mesh = SternPlatzhalter.kugelnetz(3)
		var s := ShaderMaterial.new()
		s.shader = load("res://src/welt/druckwelle.gdshader")
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_wellen.append([m, 9.0, 1.0, s])
	parade.aufbauen(w, self, d.get("parade", {}))
	add_child(parade)
	ereignisse.aufbauen(w, self, d.get("ereignisse", {}))
	add_child(ereignisse)
	nova.aufbauen(w, self)
	add_child(nova)
	bahn.aufbauen(w, self)
	add_child(bahn)
	horizont.aufbauen(w, self)
	add_child(horizont)
	planeten.zerfallen.connect(bahn.planet_weg)

func packen() -> Dictionary:
	return {"parade": parade.packen(), "ereignisse": ereignisse.packen(), "staub": staub.text()}

func welt_packen() -> Dictionary:
	var h := []
	for b: Planeten.Planet in planeten.liste:
		h.append(Array(b.halter) + [b.platz])
	var e := ereignisse.packen()
	return {"planeten": planeten.packen(), "halter": h, "ereignisse": e, "parade": parade.packen(), "komet_in": e.get("komet_in", 60.0)}

## Für Mitspieler, die dazukommen: Es steht alles, wo es beim Gastgeber gerade ist.
func welt_auspacken(d: Dictionary) -> void:
	planeten.auspacken(d["planeten"], d["halter"])
	ereignisse.auspacken(d["ereignisse"])
	parade.auspacken(d["parade"])

func laeuft() -> bool:
	return ereignisse.laeuft() or parade.laeuft()

# ---------- Rasen und Pfütze ----------

func _rasen_bauen() -> void:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	const RUND := 48
	const LAGEN := 9
	var z := RandomNumberGenerator.new()
	z.seed = 77
	var masse := welt.schichtwelt.masse
	for i in LAGEN + 1:
		for q in RUND + 1:
			var a := TAU * (q % RUND) / RUND
			var t := float(i) / LAGEN
			var r := (RASEN_R + 0.10 * sin(a * 7.0)) * pow(1.0 - t, 0.55) * (1.0 + 0.10 * sin(a * 5.0 + t * 6.0) * t + 0.06 * sin(a * 11.0 + t * 9.0))
			var y := masse.hoehe(sin(a) * 7.0, cos(a) * 7.0) - MITTE.y - 0.22 - 4.6 * pow(t, 1.3) + 0.35 * sin(a * 6.0) * t
			v.append(Vector3(sin(a) * r, y, cos(a) * r))
	for i in LAGEN:
		for q in RUND:
			var a := i * (RUND + 1) + q
			ix.append_array([a, a + 1, a + RUND + 1, a + 1, a + RUND + 2, a + RUND + 1])
	var klumpen := MeshInstance3D.new()
	klumpen.mesh = SternPlatzhalter._glatt(v, ix)
	klumpen.material_override = SternPlatzhalter.rasenstoff("rasenklumpen")
	klumpen.position = MITTE
	add_child(klumpen)
	# Büschel am Rand und auf der Fläche, Wurzeln darunter
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a := k * 2.4
		var o := Vector3(sin(a), 0, cos(a)) * 0.05 * (k % 4)
		var weg := Vector3(sin(a * 1.7), 0, cos(a * 1.7))
		var quer := weg.cross(Vector3.UP) * 0.018
		var h := 0.24 + 0.10 * sin(k * 3.0)
		var spitze := o + Vector3.UP * h + weg * 0.12
		for e: Array in [[o - quer, 0.0], [spitze, 1.0], [o + quer, 0.0], [o + quer, 0.0], [spitze, 1.0], [o - quer, 0.0]]:
			st.set_normal((Vector3.UP + weg * 0.3).normalized())
			st.set_color(Color(0, e[1], 0))
			st.add_vertex(e[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 900
	for k in mm.instance_count:
		var a := z.randf() * TAU
		var r := RASEN_R * sqrt(z.randf())
		if Vector2(sin(a) * r, cos(a) * r).distance_to(Vector2(0, -1.5)) < 2.0:
			r = RASEN_R - 0.3
		var o := Vector3(sin(a) * r, 0, cos(a) * r)
		o.y = masse.hoehe(o.x, o.z) - 0.02
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, z.randf() * TAU).scaled(Vector3.ONE * z.randf_range(0.7, 1.5)), o))
	var gras := MultiMeshInstance3D.new()
	gras.multimesh = mm
	gras.material_override = SternPlatzhalter.rasenstoff("rasenhalm")
	gras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gras)
	# der alte Gartenzaun, halb herum, und eine Laterne
	for k in 15:
		var a := -2.2 + k * 0.21
		var o := Vector3(sin(a), 0, cos(a)) * (RASEN_R - 0.55)
		o.y = masse.hoehe(o.x, o.z)
		var latte := Node3D.new()
		add_child(latte)
		latte.position = o
		latte.rotation = Vector3(0.05 * sin(k * 3.0), a, 0.07 * sin(k * 5.0))
		SternPlatzhalter.teil(latte, SternPlatzhalter.kasten(0.16, 1.05, 0.04), "Holz", Vector3(0, 0.5, 0))
		SternPlatzhalter.teil(latte, SternPlatzhalter.rolle(0.09, 0.0, 0.16, 4), "Holz", Vector3(0, 1.10, 0), Vector3(0, PI * 0.25, 0), Vector3(1, 1, 0.3))
		if k < 14:
			var quer := SternPlatzhalter.teil(latte, SternPlatzhalter.kasten(1.5, 0.08, 0.03), "Holz", Vector3(0.73, 0.62, -0.10), Vector3(0, 0.105, 0))
			quer.name = "Quer"
	var lampe := Node3D.new()
	add_child(lampe)
	lampe.position = Vector3(3.9, masse.hoehe(3.9, 2.6), 2.6)
	SternPlatzhalter.teil(lampe, SternPlatzhalter.rolle(0.10, 0.07, 3.0, 12), "Messing", Vector3(0, 1.5, 0))
	SternPlatzhalter.teil(lampe, SternPlatzhalter.rolle(0.34, 0.12, 0.26, 12), "Messing", Vector3(0, 3.32, 0))
	var birne := MeshInstance3D.new()
	birne.mesh = SternPlatzhalter.kugel(0.21)
	birne.material_override = SternPlatzhalter.leuchtstoff(Color("ffce85"), 1.4)
	birne.position = Vector3(0, 3.1, 0)
	lampe.add_child(birne)
	var licht := OmniLight3D.new()
	licht.light_color = Color("ffc074")
	licht.light_energy = 1.6
	licht.omni_range = 13.0
	licht.position = Vector3(0, 3.0, 0)
	lampe.add_child(licht)

func _pfuetze_bauen() -> void:
	_pfuetze = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * 40.0
	_pfuetze.mesh = p
	_pfuetze.material_override = SternPlatzhalter.pfuetzenstoff()
	_pfuetze.position.y = Gelaende.PFUETZE + 1.2
	_pfuetze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pfuetze)
	SternPlatzhalter.pfuetzenstoff().set_shader_parameter("da", 1.0)
	SternPlatzhalter.pfuetzenstoff().set_shader_parameter("sterne", 1.0)
	SternPlatzhalter.wetter(1.0, 1.0)

# ---------- Ankommen und gehen ----------

func eintauchen(erstes_mal := false) -> void:
	var ich := welt.ich
	ich.sitzt = false
	ich.gebunden = false
	var a := float(ich.id % 7) * 0.5
	ich.ort = MITTE + ANKUNFT.rotated(Vector3.UP, a * 0.12) + Vector3(sin(a * 9.0), 0, 0) * 1.5
	ich.tempo = Vector3(0, 1.6, -1.2)
	ich.am_boden = false
	ich.oben = Basis.IDENTITY
	ich.tritt._alt = INF
	ich.blicke_zu(MITTE + Vector3(0, 3, 0))
	_blende = 1.0
	_vorhang.color = Color("0a1026")
	Klang.spiele_flach("schlamm_eintauchen", 1.5, 0.5)
	Klang.spiele_flach("all_still")
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void: Klang.spiele_flach("helm_zzip"))
	_tropfen_los()
	if erstes_mal:
		ich.nick = -0.1

## Ein paar Wassertropfen kommen mit und schweben als Kugeln davon.
func _tropfen_los() -> void:
	for k in 9:
		var m := MeshInstance3D.new()
		m.mesh = SternPlatzhalter.kugelnetz(2)
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(0.55, 0.75, 1.0, 0.45)
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.roughness = 0.03
		s.metallic_specular = 1.0
		s.rim_enabled = true
		s.emission_enabled = true
		s.emission = Color(0.10, 0.17, 0.30)
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var a := k * 2.4
		m.position = welt.ich.auge() + welt.ich.blick() * (1.4 + 0.3 * (k % 3)) + Vector3(sin(a) * 0.9, -0.3 + 0.18 * (k % 4), cos(a) * 0.5)
		_tropfen.append([m, Vector3(sin(a), 0.5 + 0.2 * (k % 3), cos(a)) * 0.45, 0.0, 0.05 + 0.03 * (k % 4)])

func _tropfen_schweben(dt: float) -> void:
	for t: Array in _tropfen.duplicate():
		t[2] += dt
		var m: MeshInstance3D = t[0]
		m.position += t[1] * dt
		var w: float = t[2]
		m.scale = Vector3(1.0 + 0.16 * sin(w * 5.0), 1.0 - 0.16 * sin(w * 5.0), 1.0) * t[3] * (1.0 - smoothstep(7.0, 9.0, w))
		if w > 9.0:
			m.queue_free()
			_tropfen.erase(t)

## Der Halm führt nicht durchs All: Am Trichter wird man angesaugt und kommt oben am Lager wieder heraus.
func hinauf(sp: Spieler) -> void:
	if sp != welt.ich:
		return
	sp.ort = Vector3(1.6, 6.9, 25.6)
	if sp == welt.ich:
		sp.oben = Basis.IDENTITY
		_blende = 1.0
		_licht(false)

func _licht(an: bool) -> void:
	if drin == an:
		return
	drin = an
	var u := welt.kulisse.umgebung()
	var s := welt.kulisse.sonne()
	if an:
		_licht_war = {"tiefe": Look._tiefe.duplicate(), "sonne": s.transform, "farbe": s.light_color, "kraft": s.light_energy, "umlicht": u.ambient_light_energy, "nebel": u.fog_enabled, "dunst": u.volumetric_fog_enabled, "fern": welt.ich.kamera.far, "schein": u.glow_enabled}
		s.look_at_from_position(Vector3.ZERO, -SONNE.normalized())
		s.light_color = Color("ffe2b8")
		s.light_energy = 1.9
		u.ambient_light_energy = 0.16
		u.fog_enabled = false
		u.volumetric_fog_enabled = false
		welt.ich.kamera.far = FERN
		_ton_setzen({"nabel_boden": -27.0, "nabel_glut": Vector3.ZERO, "nabel_rest": 1.0, "nabel_ton": Vector3.ONE, "nabel_wand": Vector3.ONE, "licht_oben": Vector3(0.13, 0.14, 0.22), "licht_unten": Vector3(0.05, 0.055, 0.10)})
	else:
		s.transform = _licht_war["sonne"]
		s.light_color = _licht_war["farbe"]
		s.light_energy = _licht_war["kraft"]
		u.ambient_light_energy = _licht_war["umlicht"]
		u.fog_enabled = _licht_war["nebel"]
		u.volumetric_fog_enabled = _licht_war["dunst"]
		welt.ich.kamera.far = _licht_war["fern"]
		_ton_setzen(_licht_war["tiefe"])
	welt.kulisse.landschaft_zeigen(not an)

func _ton_setzen(werte: Dictionary) -> void:
	Look._tiefe.merge(werte, true)
	for m: Material in Look._mat.values():
		if m is ShaderMaterial:
			for q: String in ["nabel_boden", "nabel_glut", "nabel_rest", "nabel_ton", "licht_oben", "licht_unten"]:
				if werte.has(q):
					(m as ShaderMaterial).set_shader_parameter(q, werte[q])

func _exit_tree() -> void:
	if welt and is_instance_valid(welt.kulisse) and drin:
		_licht(false)
	if welt and is_instance_valid(welt.fusselfeld):
		welt.fusselfeld.planeten = null
	if welt and is_instance_valid(welt.ich):
		welt.ich.oben = Basis.IDENTITY

func _process(dt: float) -> void:
	_uhr += dt
	var ich := welt.ich
	if ich == null:
		return
	if ich.im_nabel() and ich.ort.y < Gelaende.PFUETZE and ich.ort.y > Gelaende.ALL_AB and not welt.schichtwelt.trichter.faehrt(ich.id):
		eintauchen()
	var g := welt.gelaende
	var schauend := get_viewport().get_camera_3d()
	_licht((g.im_all(ich.ort) or nova.niest()) and (schauend == null or schauend.global_position.y < Gelaende.ALL_AB))
	_flut_taste(dt)
	_heimweg_zeigen(dt)
	_gezogen(dt)
	_blende = maxf(0.0, _blende - dt * 1.1)
	var dunkel := maxf(_blende, ich.mond.blende)
	if nova.nieser_weiss() > 0.0:
		_vorhang.color = Color(1.0, 0.985, 0.95)
		dunkel = nova.nieser_weiss()
	elif _blende <= 0.0:
		_vorhang.color = Color("060914")
	_vorhang.visible = dunkel > 0.003
	_vorhang.color.a = dunkel
	_tropfen_schweben(dt)
	_himmel_stellen(dt, schauend)
	_seile_zeigen(dt)
	_wellen_laufen(dt)
	_fluten(dt)
	_klingen()
	for q: Array in _om.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			_om.erase(q)
			Klang.spiele("druckwelle_om", q[1], 1.0, clampf(0.5 + q[2] * 0.05, 0.4, 1.0))
	for m in welt.schichtwelt.trichter.liste:
		m.halm.visible = false

func _himmel_stellen(_dt: float, k: Camera3D) -> void:
	_kugel.visible = drin
	_sternbild.visible = drin
	if not drin:
		return
	var echt := smoothstep(0.0, 1.0, stoff)
	_sternbild.position = MITTE if k == null else k.global_position.lerp(MITTE, echt)
	for q: Array in [["echt", echt], ["stoff", stoff], ["verdeckt", verdeckt]]:
		himmel.set_shader_parameter(q[0], q[1])
	sterne.set_shader_parameter("faden", faden)
	sterne.set_shader_parameter("schaukelt", schaukelt)
	var traum := welt.traeume.staerke if welt.traeume.laeuft() else 0.0
	himmel.set_shader_parameter("traeumt", traum)
	himmel.set_shader_parameter("traum", Traeume.FARBE.get(welt.traeume.art, Color.WHITE))
	welt.kulisse.sonne().light_energy = 1.9 * (1.0 - 0.94 * verdeckt)

func _klingen() -> void:
	var da := drin and not nova.niest()
	var still := maxf(parade.still(), ereignisse.still())
	Klang.schleife("helm_atem", 0.5 if da else 0.0, 1.0)
	Klang.schleife("all_still", 0.35 * (1.0 - 0.5 * still) if da else 0.0)
	if Klang.takt.laeuft():
		Klang.takt.klar(1.0 if da else 0.35)
		var a := Spiel.stand.anteil(Spiel.bal)
		var laut := (1.0 - still) * (1.0 if da else 0.4)
		Klang.takt.spuren([laut, laut * (0.4 + 0.6 * float(not planeten.gehalten_von(welt.ich.id).is_empty())), laut * smoothstep(0.15, 0.4, a), laut * smoothstep(0.35, 0.6, a)])

## Ankunft durch den Durchbruch von oben
func ankommen() -> void:
	if welt.ich.im_nabel() or welt.ich.ort.y < Gelaende.LIPPE:
		eintauchen(true)

# ---------- Der Weg zurück ----------

const HEIMWEG_S := 5.0
var _heim := -1.0
var _heim_licht: Array[MeshInstance3D] = []

## T: Kleine Lichter laufen von einem selbst zum Rasenstück.
func heimweg() -> void:
	if _heim_licht.is_empty():
		var stoffe := SternPlatzhalter.leuchtstoff(Color(1.0, 0.86, 0.55), 1.6)
		for k in 14:
			var m := MeshInstance3D.new()
			m.mesh = SternPlatzhalter.kugelnetz(2)
			m.material_override = stoffe
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_heim_licht.append(m)
	_heim = 0.0
	Klang.spiele_flach("sternbild_2", 1.0, 0.6)

func _heimweg_zeigen(dt: float) -> void:
	if _heim < 0.0:
		return
	_heim += dt
	var an := _heim < HEIMWEG_S and drin
	var von := welt.ich.auge() + welt.ich.blick() * 1.5 - welt.ich.oben.y * 0.7
	var nach := MITTE + Vector3(0, 3.0, 0)
	for k in _heim_licht.size():
		var t := fmod(float(k) / _heim_licht.size() + _heim * 0.16, 1.0)
		var o := planeten.schieben(von.lerp(nach, t), 0.6)
		_heim_licht[k].visible = an
		_heim_licht[k].position = o + Vector3(sin(t * 21.0 + _heim), cos(t * 17.0), 0) * 0.12
		_heim_licht[k].scale = Vector3.ONE * (0.03 + 0.075 * smoothstep(0.0, 0.25, t)) * smoothstep(0.0, 0.5, _heim) * smoothstep(HEIMWEG_S, HEIMWEG_S - 1.0, _heim)
	if not an:
		_heim = -1.0

# ---------- Lasso um einen Mitspieler ----------

const FREUND_S := 7.0
var _freunde: Dictionary = {}         # wer gezogen wird -> [wer zieht, Restzeit, Seil, Schlinge]

func freund_fangen(id: int) -> void:
	_freund.rpc(id, true)

@rpc("any_peer", "call_local", "reliable")
func _freund(id: int, an: bool) -> void:
	var wer := welt._absender()
	if not an:
		if id == wer or _freunde.has(id) and _freunde[id][0] == wer:
			_freund_weg(id)
		return
	if id == wer or not welt.spieler.has(id) or not welt.spieler.has(wer) or parade.laeuft():
		return
	_freund_weg(id)
	var seil := SternPlatzhalter.seil()
	var schlinge := SternPlatzhalter.seil()
	add_child(seil)
	add_child(schlinge)
	_freunde[id] = [wer, FREUND_S, seil, schlinge]
	Klang.spiele("lasso_legt_sich", (welt.spieler[id] as Spieler).ort)
	if id == welt.ich.id:
		welt.hinweis.emit("Jemand hat dich am Haargummi. Leertaste: raus")

func _freund_weg(id: int) -> void:
	if _freunde.has(id):
		(_freunde[id][2] as Node3D).queue_free()
		(_freunde[id][3] as Node3D).queue_free()
		_freunde.erase(id)

func _gezogen(dt: float) -> void:
	for id: int in _freunde.keys():
		var f: Array = _freunde[id]
		f[1] -= dt
		var s: Spieler = welt.spieler.get(id)
		var von: Spieler = welt.spieler.get(f[0])
		if f[1] <= 0.0 or s == null or von == null or not drin:
			_freund_weg(id)
			continue
		var hand := _hand(von)
		var mitte := s.ort + s.oben.y * 1.0
		var zu := (hand - mitte).normalized()
		_strecke(f[2], hand, mitte + zu * 0.5, Vector3.DOWN * clampf(1.0 - hand.distance_to(mitte) / 9.0, 0.0, 1.0) * 1.6, 0.04, 0.2)
		_schlinge(f[3], mitte, Vector3.UP, 0.55)
		if s == welt.ich and s.flug.an and not s.mond.aktiv():
			s.tempo += Sternstaub.seilzug(mitte, s.tempo, hand, von.tempo, 5.0) * 1.6 * dt
			if s.steuerung.springen:
				_freund.rpc(id, false)

# ---------- Lasso über das Netz ----------

func fangen(k: int) -> void:
	if Spiel.bin_gastgeber():
		_fangen_pruefen(k, welt.ich.id, welt.ich.lasso.wahl() == "umlaufbahn")
	else:
		_fangen_anfragen.rpc_id(1, k, welt.ich.lasso.wahl() == "umlaufbahn")

@rpc("any_peer", "call_remote", "reliable")
func _fangen_anfragen(k: int, umlauf: bool) -> void:
	if Spiel.bin_gastgeber():
		_fangen_pruefen(k, multiplayer.get_remote_sender_id(), umlauf)

func _fangen_pruefen(k: int, wer: int, umlauf: bool) -> void:
	var s: Spieler = welt.spieler.get(wer)
	if s == null or k < 0 or k >= planeten.liste.size() or not planeten.liste[k].frei or parade.laeuft():
		return
	if planeten.abstand(k, s.ort) > 60.0 or planeten.gehalten_von(wer).size() >= Sternstaub.hoechstens(Spiel.bal, umlauf):
		return
	_gefangen.rpc(k, wer, umlauf)

@rpc("authority", "call_local", "reliable")
func _gefangen(k: int, wer: int, umlauf: bool) -> void:
	if k < 0 or k >= planeten.liste.size():
		return
	planeten.festhalten(k, wer, umlauf)
	var b := planeten.planet(k)
	b.neig.stoss(Vector3(randf_range(-1, 1), 0.6, randf_range(-1, 1)))
	Klang.spiele("lasso_legt_sich", planeten.ort(k))
	Klang.spiele("planet_klingt_%d" % b.sorte_nr, planeten.ort(k), 1.0, 0.8)
	if wer == welt.ich.id:
		Klang.spiele_flach("gummi_dehnt", 1.0, 0.6)
		welt.ich.wackeln(0.2)

func loslassen(k: int, wurf: Vector3) -> void:
	_los.rpc(k, wurf)

@rpc("any_peer", "call_local", "reliable")
func _los(k: int, wurf: Vector3) -> void:
	if k < 0 or k >= planeten.liste.size() or not wurf.is_finite():
		return
	planeten.loslassen(k, welt._absender(), wurf.limit_length(Planeten.SCHNELL))

func wirbeln(k: int, schwung: float) -> void:
	planeten.planet(k).wirbelt = schwung
	_melden -= get_process_delta_time()
	if Netz.verbunden and not Spiel.bin_gastgeber() and _melden <= 0.0:
		_melden = 0.1
		_wirbel.rpc_id(1, k, schwung)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _wirbel(k: int, schwung: float) -> void:
	if Spiel.bin_gastgeber() and k >= 0 and k < planeten.liste.size() and multiplayer.get_remote_sender_id() in planeten.planet(k).halter:
		planeten.planet(k).wirbelt = clampf(schwung, 0.0, 1.0)

func wurf_zeigen(k: int, dauer: float) -> void:
	_wurf.rpc(k, dauer)

@rpc("any_peer", "call_local", "unreliable")
func _wurf(k: int, dauer: float) -> void:
	if k >= 0 and k < planeten.liste.size() and dauer > 0.0:
		_wuerfe[welt._absender()] = [k, 0.0, minf(dauer, 2.0)]

func stampfen(k: int) -> void:
	_stampft.rpc(k)

@rpc("any_peer", "call_local", "unreliable")
func _stampft(k: int) -> void:
	if k >= 0 and k < planeten.liste.size():
		planeten.planet(k).stampft = minf(planeten.planet(k).stampft + 0.12, 0.9)

@rpc("authority", "call_remote", "unreliable_ordered")
func lagen_setzen(a: PackedFloat32Array) -> void:
	planeten.lagen_setzen(a)

func oben_melden(b: Basis) -> void:
	_oben.rpc(b.get_rotation_quaternion())

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _oben(q: Quaternion) -> void:
	var s: Spieler = welt.spieler.get(welt._absender())
	if s and q.is_normalized():
		s.oben = Basis(q)

# ---------- Stöße ----------

func stoss_melden(a: int, b: int, o: Vector3, wucht: float, werfer: int) -> void:
	_stoss.rpc(a, b, o, wucht, werfer)

@rpc("authority", "call_local", "reliable")
func _stoss(a: int, b: int, o: Vector3, wucht: float, werfer: int) -> void:
	planeten.gestossen.emit(a, b, o, wucht, werfer)
	for k: int in [a, b]:
		planeten.planet(k).glut = 1.0
		planeten.planet(k).neig.stoss((planeten.ort(k) - o).normalized() * minf(wucht * 0.35, 5.0))
	welt.effekte.zeigen("staub", o)
	welt.effekte.zeigen("funken", o)
	Klang.spiele("planet_klingt_%d" % planeten.planet(a).sorte_nr, o, 0.8, clampf(wucht / 12.0, 0.3, 1.0))
	Klang.spiele("planet_klingt_%d" % planeten.planet(b).sorte_nr, o, 0.7, clampf(wucht / 12.0, 0.3, 1.0))
	if werfer != 0 or wucht > 7.0: # der Treffer selbst ist lautlos, einen Atemzug später kommt die Welle
		druckwelle(o, wucht)
	var s: Spieler = welt.spieler.get(werfer if werfer != 0 else (planeten.planet(a).halter[0] if not planeten.planet(a).halter.is_empty() else 0))
	if s and Spiel.stand.umbauten.has("urknall") and Umbau.getragen(Spiel.stand, Spiel.profil_von(s.id)) == "urknall":
		nova.knallen(o)

func druckwelle(o: Vector3, wucht: float) -> void:
	var frei: Array = _wellen[0]
	for q: Array in _wellen:
		if q[1] > frei[1]:
			frei = q
	frei[1] = -0.55
	frei[2] = clampf(wucht / 14.0, 0.35, 1.2)
	(frei[0] as MeshInstance3D).position = o
	_om.append([1.1, o, wucht])

func _wellen_laufen(dt: float) -> void:
	for q: Array in _wellen:
		var m: MeshInstance3D = q[0]
		var war: float = q[1]
		q[1] += dt / 2.4
		m.visible = q[1] > 0.0 and q[1] < 1.0
		if m.visible:
			var t: float = q[1]
			m.scale = Vector3.ONE * lerpf(1.0, 30.0 * q[2], 1.0 - pow(1.0 - t, 2.0))
			(q[3] as ShaderMaterial).set_shader_parameter("kraft", q[2] * (1.0 - t) * smoothstep(0.0, 0.08, t))
			if war <= 0.0 and welt.ich.ort.distance_to(m.position) < 30.0 * q[2]:
				welt.ich.wackeln(0.35 * q[2])

## Prallt etwas an den Rand des Raums, schimmert dort kurz der Himmel.
func schimmern(o: Vector3, wucht: float) -> void:
	if wucht > 1.5:
		_schimmert.rpc(o)

@rpc("authority", "call_local", "unreliable")
func _schimmert(o: Vector3) -> void:
	druckwelle(o, 3.0)
	schaukelt = maxf(schaukelt, 0.5)

# ---------- Seile ----------

func _seile_zeigen(dt: float) -> void:
	schaukelt = move_toward(schaukelt, 0.12 + 0.35 * stoff, dt * 0.25)
	for id: int in welt.spieler:
		var s: Spieler = welt.spieler[id]
		var dran := planeten.gehalten_von(id)
		var l: Array = _seile.get(id, [])
		while l.size() < dran.size():
			var seil := SternPlatzhalter.seil()
			var schlinge := SternPlatzhalter.seil()
			add_child(seil)
			add_child(schlinge)
			l.append([seil, schlinge])
		_seile[id] = l
		var hand := _hand(s)
		for k in l.size():
			var an := k < dran.size() and drin
			(l[k][0] as Node3D).visible = an
			(l[k][1] as Node3D).visible = an
			if not an:
				continue
			var b := planeten.planet(dran[k])
			var o := Planeten.ort_von(b)
			var g := planeten.groesse(b)
			var zu := (hand - o).normalized()
			var lang := hand.distance_to(o) - g
			var schlaff := clampf(1.0 - lang / 13.0, 0.0, 1.0)
			_strecke(l[k][0], hand, o + zu * g * 1.02, Vector3(0, -1, 0).lerp(zu.cross(Vector3.UP), 0.3) * schlaff * 2.4, 0.045 + 0.02 * schlaff, 0.0 if schlaff > 0.0 else 0.35)
			_schlinge(l[k][1], o, zu, g * 1.03)
		_wurf_fliegt(id, s, hand, dt)

func _hand(s: Spieler) -> Vector3:
	if s == welt.ich and s.lasso.in_der_hand():
		return s.muendung()["ort"]
	return s.ort + s.oben * Vector3(0.25, 0.95, 0.1)

static func _strecke(m: MeshInstance3D, a: Vector3, b: Vector3, hang: Vector3, dick: float, zittert: float) -> void:
	var s := m.material_override as ShaderMaterial
	s.set_shader_parameter("von", a)
	s.set_shader_parameter("nach", b)
	s.set_shader_parameter("hang", hang)
	s.set_shader_parameter("dick", dick)
	s.set_shader_parameter("zittert", zittert)
	s.set_shader_parameter("kreis", 0.0)

static func _schlinge(m: MeshInstance3D, o: Vector3, zu: Vector3, r: float) -> void:
	var s := m.material_override as ShaderMaterial
	s.set_shader_parameter("mitte", o)
	s.set_shader_parameter("kreis", r)
	s.set_shader_parameter("achse", zu.cross(Vector3(0.3, 0.8, 0.5)).normalized())
	s.set_shader_parameter("dick", 0.06)

## Das Lasso in der Luft: kreist über dem Kopf oder fliegt als offene Schlinge zum Planeten.
func _wurf_fliegt(id: int, s: Spieler, hand: Vector3, dt: float) -> void:
	if not _kreise.has(id):
		var a := SternPlatzhalter.seil()
		var b := SternPlatzhalter.seil()
		add_child(a)
		add_child(b)
		_kreise[id] = [a, b]
	var seil: MeshInstance3D = _kreise[id][0]
	var schlinge: MeshInstance3D = _kreise[id][1]
	var w: Array = _wuerfe.get(id, [])
	seil.visible = false
	schlinge.visible = false
	if not w.is_empty():
		w[1] += dt
		var t := clampf(w[1] / w[2], 0.0, 1.0)
		var b := planeten.planet(w[0])
		var o := Planeten.ort_von(b)
		var p := hand.lerp(o, t) + Vector3.UP * sin(t * PI) * 1.2
		var g := lerpf(0.5, planeten.groesse(b) * 1.15, smoothstep(0.0, 0.8, t))
		seil.visible = drin
		schlinge.visible = drin
		_strecke(seil, hand, p + (hand - p).normalized() * g, Vector3.DOWN * 0.8 * sin(t * PI), 0.04, 0.4)
		_schlinge(schlinge, p, (hand - o).normalized().cross(Vector3.UP), g)
		if t >= 1.0:
			_wuerfe.erase(id)
	elif s == welt.ich and drin and s.lasso.schwung > 0.02 and s.lasso.am_seil().is_empty():
		var r := lerpf(0.35, 1.5, s.lasso.schwung)
		var mitte := s.auge() + s.oben.y * 0.95 + s.blick() * 1.0
		var a := s.lasso.kreiswinkel()
		var aussen := mitte + s.oben * Vector3(sin(a), 0.12 * sin(a), cos(a)) * r
		schlinge.visible = true
		seil.visible = true
		_strecke(seil, hand, aussen, s.oben.y * 0.25, 0.022, 0.0)
		var m := schlinge.material_override as ShaderMaterial
		m.set_shader_parameter("mitte", aussen + s.oben * Vector3(cos(a), 0, -sin(a)) * 0.4)
		m.set_shader_parameter("kreis", 0.42)
		m.set_shader_parameter("achse", s.oben * Vector3(0.2 * sin(a), 1, 0.2 * cos(a)))
		m.set_shader_parameter("dick", 0.026)

# ---------- Gezeiten ----------

func gezeiten() -> void:
	_gezeiten.rpc()

@rpc("any_peer", "call_local", "reliable")
func _gezeiten() -> void:
	if _flut <= 0.0:
		_flut = float(Sternstaub.zahlen(Spiel.bal)["gezeiten"]["dauer_s"])
		Klang.spiele_flach("flut")
		welt.einblendung.emit("Gezeiten", "Ein Mond kommt näher. Aller Staub fließt zur Mitte.")

var _c_haelt := 0.0
var _flut_war := false

## C gedrückt halten, während er lacht: einmal je Rausch
func _flut_taste(dt: float) -> void:
	if not welt.kitzel.lacht():
		_flut_war = false
		_c_haelt = 0.0
		return
	_c_haelt = _c_haelt + dt if welt.ich.steuerung.blasen else 0.0
	if _c_haelt > 0.5 and not _flut_war and drin and Spiel.frei("gezeiten"):
		_flut_war = true
		gezeiten()

func flut_laeuft() -> bool:
	return _flut > 0.0

func _fluten(dt: float) -> void:
	if _flut <= 0.0:
		staub.flut = move_toward(staub.flut, 0.0, dt * 0.15)
		return
	_flut -= dt
	var ganz := float(Sternstaub.zahlen(Spiel.bal)["gezeiten"]["dauer_s"])
	var t := 1.0 - _flut / ganz
	staub.flut_zu = MITTE + Vector3(0, 11, 0)
	staub.flut = move_toward(staub.flut, smoothstep(0.0, 0.35, t), dt * 0.5)
	var feld := welt.fusselfeld # auch das Lose fließt mit
	for i in feld.im_kegel(welt.ich.ort, Vector3.UP, 22.0, -1.0).slice(0, 50):
		var hin := staub.flut_zu - feld.ort_von(i)
		if hin.length() > 6.0:
			feld.zupfen(i, hin.normalized() * 14.0 * dt)
	welt.ich.wackeln(0.18 * sin(t * PI))

# ---------- E und Texte ----------

func benutzen() -> bool:
	if parade.benutzen():
		return true
	if ereignisse.benutzen():
		return true
	if nova.benutzen():
		return true
	return parade.kino()

func aufforderung(s: Spieler) -> String:
	if parade.laeuft():
		return parade.aufforderung(s)
	if drin and welt.kitzel.lacht() and Spiel.frei("gezeiten") and not _flut_war:
		return "C halten: Gezeiten"
	for t: String in [ereignisse.aufforderung(s), nova.aufforderung(s), s.lasso.aufforderung()]:
		if t != "":
			return t
	return ""
