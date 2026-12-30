class_name Grabenereignisse
extends Node3D
## Was im Boxengraben von selbst passiert. Immer wieder: Limodusche und Rockos Handtuch. Je einmal: das Mikrofon, der Stromausfall
## und Rockos Finger. Nie zwei zugleich, der Gastgeber entscheidet. Dazu die Ankunft mit der Milbe in der Warnweste.

enum E {NICHTS, ANKUNFT, LIMO, HANDTUCH, MIKROFON, STROM, FINGER}

const ANFANG_S := [150.0, 300.0]      # erste Limo, erstes Handtuch
const SCHUETTELT_S := 3.2
const KLUMPT_ALLE_S := 0.7
const KLUMPEN_M := 1.3
const DOSE := Vector3(-9.4, 0, 4.6)
const TUCH_M := Vector2(14.0, 14.0)
const TUCH_FAELLT_S := 1.5
const TUCH_ZUG_S := 2.6               # so lange zieht ein Einzelner
const TUCH_HILFE_S := 9.0
const TUCH_WEG_S := 1.8
const KISTEN := [Vector3(-12.6, 10.3, 2.2), Vector3(-12.4, -10.8, 2.0), Vector3(-13.6, -7.9, 1.6), Vector3(-8.9, -14.4, 1.4), Vector3(-8.9, 14.4, 1.8)] # Ort x, z und Halbmesser: Transportkisten und die Füße der Traverse
const MIKRO := Vector3(-7.9, 0, 0.4)
const MIKRO_NAH := 2.4
const STILLE_S := 2.2                 # so lange halten alle den Atem an, bevor etwas zählt
const STILLE_HOECHSTENS_S := 8.0
const STECKER := Vector3(10.4, 0, -10.6)
const STECKER_WEG := 2.3
const STECKER_S := 7.0
const STECKER_HILFE_S := 40.0
const SOLO := 16

var welt: Welt
var graben: Graben
var art := E.NICHTS
var uhr := 0.0
var limo_in: float = ANFANG_S[0]
var tuch_in: float = ANFANG_S[1]
var mikro := 0                        # 0 noch nicht, 1 steht da, 2 vorbei
var strom_war := false
var finger_war := false
var angekommen := false
var gezaehlt: Dictionary = {}         # nur zum Messen: Ereignis -> wie oft
var _dose: Node3D
var _schuettler: Node3D
var _tropfen: GPUParticles3D
var _klumpt := 0.0
var _tuch: MeshInstance3D
var _dunkel: OmniLight3D
var _vorn := 1.0                      # Hälfte des Grabens: +1 oder -1 entlang z
var _zug := 0.0
var _weg := -1.0
var _mikro_bild: Node3D
var _mikro_licht: SpotLight3D
var _spricht := -1.0
var _stecker: Node3D
var _schiebt := 0.0
var _helfer: Array[Node3D] = []
var _finger: Hand
var _finger_ziel := Vector3.INF
var _krumm := Feder.new(170.0, 11.0)   # bei jedem Schlag federt der Finger nach
var _solo := PackedInt32Array()
var _start := 0
var _gehauen := 0
var _weste: Node3D
var _schritt := 0

func aufbauen(w: Welt, g: Graben, d: Dictionary) -> void:
	welt = w
	graben = g
	name = "Ereignisse"
	limo_in = float(d.get("limo", limo_in))
	tuch_in = float(d.get("tuch", tuch_in))
	var kennt: bool = Spiel.stand.rocko.get("auf_elf", false) # in späteren Runden ist das alles schon gewesen
	mikro = int(d.get("mikro", 2 if kennt else 0))
	strom_war = d.get("strom", kennt)
	finger_war = d.get("finger", kennt)
	angekommen = d.get("angekommen", kennt)
	if strom_war:
		graben.buehne.fans_setzen(Grabenbuehne.FANS[1])
		_stecker_stellen(0.0)
	if mikro == 1:
		_mikro_stellen()

func packen() -> Dictionary: # mitten im Stromausfall gespeichert: Er kommt noch einmal
	return {"limo": snappedf(limo_in, 1.0), "tuch": snappedf(tuch_in, 1.0), "mikro": mikro, "strom": strom_war and art != E.STROM, "finger": finger_war, "angekommen": angekommen}

func auspacken(d: Dictionary) -> void:
	mikro = int(d["mikro"])
	if mikro == 1:
		_mikro_stellen()
	finger_war = d["finger"]
	angekommen = d["angekommen"]
	if d["strom"] and not strom_war:
		strom_war = true
		graben.buehne.fans_setzen(Grabenbuehne.FANS[1])
		_stecker_stellen(0.0)

func laeuft() -> bool:
	return art != E.NICHTS

## Kein Ton und kein Hüpfen
func dunkel() -> bool:
	return art == E.STROM or _spricht > 0.0

func _z() -> Dictionary:
	return Graben.zahlen()

## Hier steht gleich etwas oder schon, da wird keine Box hingestellt.
static func reserviert(p: Vector2) -> bool:
	for q: Vector3 in KISTEN:
		if p.distance_to(Vector2(q.x, q.y)) < q.z:
			return true
	return p.distance_to(Vector2(MIKRO.x, MIKRO.z)) < 1.6 or p.distance_to(Vector2(STECKER.x, STECKER.z)) < 3.4

# ---------- Was als Nächstes kommt ----------

func _process(dt: float) -> void:
	_mikro_schritt(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen():
		limo_in -= dt
		tuch_in -= dt
		if welt.schichtwelt.ruhig() and not welt.kitzel.lacht() and not welt.anfall.laeuft and not Spiel.ist_bereit() and Klang.takt.laeuft():
			_auswaehlen()
	if art == E.NICHTS:
		return
	uhr += dt
	match art:
		E.ANKUNFT: _ankommen(dt)
		E.LIMO: _limo(dt)
		E.HANDTUCH: _tuch_schritt(dt)
		E.STROM: _strom(dt)
		E.FINGER: _trommeln(dt)

func _unten() -> bool:
	return welt.ich.im_nabel() and welt.ich.am_boden and welt.ich.ort.y < -60.0

func _auswaehlen() -> void:
	var z := _z()
	var da := graben.anteil() * float(Spiel.bal.schicht(14)["durchbruch_anteil"])
	if not angekommen:
		for s: Spieler in welt.spieler.values():
			if s.im_nabel() and s.ort.y < -64.0:
				_starten.rpc(E.ANKUNFT, 0, PackedInt32Array())
				return
	elif mikro == 0 and da >= float(z["mikrofon_ab"]):
		_starten.rpc(E.MIKROFON, 0, PackedInt32Array())
	elif not strom_war and da >= float(z["stromausfall_ab"]):
		_starten.rpc(E.STROM, 0, PackedInt32Array())
	elif not finger_war and da >= float(z["finger_ab"]):
		_starten.rpc(E.FINGER, ceili((Klang.takt.schlag() + 7.0) / 4.0) * 4, _solo_suchen())
	elif limo_in <= 0.0:
		limo_in = float(z["limodusche"]["alle_s"])
		_starten.rpc(E.LIMO, 0, PackedInt32Array())
	elif tuch_in <= 0.0:
		tuch_in = float(z["handtuch"]["alle_s"])
		_starten.rpc(E.HANDTUCH, 1 if randf() < 0.5 else -1, PackedInt32Array())

@rpc("authority", "call_local", "reliable")
func _starten(was: E, start: int, folge: PackedInt32Array) -> void:
	uhr = 0.0
	art = was
	_start = start
	gezaehlt[was] = int(gezaehlt.get(was, 0)) + 1
	match was:
		E.ANKUNFT:
			angekommen = true
		E.LIMO:
			_dose_stellen()
			welt.hinweis.emit("Auf der Bühne schüttelt eine Milbe eine Dose. Oh nein.")
			Klang.spiele("dose_schuettelt", _dose.position)
		E.HANDTUCH:
			_vorn = float(start)
			_tuch_bauen()
			_zug = 0.0
			_weg = -1.0
			welt.hinweis.emit("Rocko wirft im Schlaf sein Handtuch in die Menge!")
			get_tree().create_timer(TUCH_FAELLT_S * 0.7, false).timeout.connect(func() -> void: Klang.spiele_flach("handtuch_faellt"))
		E.MIKROFON:
			art = E.NICHTS
			mikro = 1
			_mikro_stellen()
			Klang.spiele("lampe_an", _mikro_bild.position)
			welt.hinweis.emit("Auf der Bühnenkante steht ein Mikrofon im Licht.")
		E.STROM:
			strom_war = true
			_schiebt = 0.0
			Klang.spiele_flach("strom_aus")
			graben.buehne.strom(false)
			welt.nacht.verdunkeln(0.72)
			_stecker_stellen(1.0)
			welt.einblendung.emit("Bzzt.", "Der Stecker ist herausgerutscht. Schiebt ihn wieder hinein!")
		E.FINGER:
			finger_war = true
			_solo = folge
			_gehauen = 0
			welt.hinweis.emit("Rocko trommelt im Schlaf. Köpfe einziehen, Schlagzeugsolo!")
			Klang.spiele_flach("finger_kommt", 1.0, 0.7)
			if _finger == null:
				_finger = Hand.new(true)
				add_child(_finger)

# ---------- Ankunft ----------

## Jubel, dann verzieht sich der Nebel: Es sind nur vierzig. Eine hustet. Eine Milbe in Warnweste sucht euer Bändchen.
func _ankommen(dt: float) -> void:
	var vor := uhr - dt
	if _jetzt(vor, 0.3):
		Klang.spiele_flach("jubel_40")
		graben.buehne.jubeln(3.0)
	if _jetzt(vor, 4.6):
		Klang.spiele_flach("husten_einzeln")
	if _jetzt(vor, 6.4):
		Klang.spiele_flach("box_pfropfen", 0.45, 0.8)
		for k in 3:
			welt.effekte.zeigen("staub", Vector3(-6.0, welt.gelaende.hoehe(-6.0, k * 4.0 - 4.0) + 3.0, k * 4.0 - 4.0))
		welt.hinweis.emit("Die Anlage macht „Pfff“. Sie ist völlig zugestaubt.")
	if _jetzt(vor, 8.0) and _unten():
		_weste = Moorereignisse.tanzmilbe(false)
		var b := GrabenPlatzhalter.teil(_weste, RockoPlatzhalter.rolle(0.27, 0.31, 0.30, 18), "Gelb", Vector3(0, 0.36, 0))
		b.scale = Vector3(1.0, 1.0, 0.92)
		add_child(_weste)
	if _weste:
		var ich := welt.ich
		var t := uhr - 8.0
		var ab := Vector3(sin(ich.gier + 0.25), 0, cos(ich.gier + 0.25)) * -1.0
		var weit := lerpf(9.0, 1.7, smoothstep(0.0, 2.4, t)) + 9.0 * smoothstep(8.4, 10.4, t)
		var p := ich.ort + ab * weit
		p.y = welt.standhoehe(p.x, p.z) + (0.12 * absf(sin(t * 14.0)) if t < 2.4 or t > 8.4 else 0.0)
		_weste.position = p + Vector3.UP * welt.gelaende.versatz(p.x, p.z)
		_weste.scale = Vector3.ONE * 1.6
		_weste.rotation = Vector3(0.0, atan2(-ab.x, -ab.z) + (PI if t > 8.4 else 0.0), 0.22 * smoothstep(4.0, 4.6, t) * (1.0 - smoothstep(6.0, 6.4, t))) # sieht euch lange an
		var ap: AnimationPlayer = _weste.find_child("AnimationPlayer", true, false)
		var tut := "laufen" if t < 2.4 or t > 8.4 else "winken" if t < 4.0 else "ruhe"
		if ap.current_animation != tut:
			ap.get_animation(tut).loop_mode = Animation.LOOP_LINEAR
			ap.play(tut, 0.15)
	if _jetzt(vor, 10.6) and _weste:
		welt.hinweis.emit("Kein Bändchen am Handgelenk. Die Milbe sieht euch sehr lange an.")
	if _jetzt(vor, 14.4) and _weste:
		welt.hinweis.emit("Dann bekommt ihr vier Warnwesten. Ihr gehört jetzt zum Aufbau.")
		Klang.spiele("milben_hey", _weste.position, 1.1, 0.6)
	if uhr > 18.6:
		if _weste:
			_weste.queue_free()
			_weste = null
		art = E.NICHTS

func _jetzt(vor: float, wann: float) -> bool:
	return vor < wann and uhr >= wann

# ---------- Limodusche ----------

func _dose_stellen() -> void:
	if _dose == null:
		_dose = Node3D.new()
		add_child(_dose)
		GrabenPlatzhalter.teil(_dose, RockoPlatzhalter.rolle(0.62, 0.62, 1.9, 32), "Koralle", Vector3(0, 0, 0))
		GrabenPlatzhalter.teil(_dose, RockoPlatzhalter.rolle(0.635, 0.635, 0.5, 32), "Gelb", Vector3(0, 0.1, 0))
		for y: float in [-0.97, 0.97]:
			GrabenPlatzhalter.teil(_dose, RockoPlatzhalter.rolle(0.55, 0.6, 0.08, 32), "Stahl", Vector3(0, y, 0), Vector3(PI if y < 0.0 else 0.0, 0, 0))
		GrabenPlatzhalter.teil(_dose, RockoPlatzhalter.reif(0.14, 0.03), "Messing", Vector3(0.1, 1.03, 0))
		_schuettler = Moorereignisse.tanzmilbe(true)
		_schuettler.scale = Vector3.ONE * 1.9
		add_child(_schuettler)
	if _tropfen == null:
		_tropfen = GPUParticles3D.new()
		_tropfen.amount = 900
		_tropfen.lifetime = 1.5
		_tropfen.visibility_aabb = AABB(Vector3(-12, -20, -18), Vector3(24, 30, 36))
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(7.5, 1.0, 15.0)
		m.direction = Vector3(0.15, -1, 0)
		m.spread = 6.0
		m.initial_velocity_min = 7.0
		m.initial_velocity_max = 10.0
		m.gravity = Vector3(0, -6.0, 0)
		m.scale_min = 0.6
		m.scale_max = 1.5
		_tropfen.process_material = m
		var q := QuadMesh.new()
		q.size = Vector2(0.035, 0.30)
		var s := StandardMaterial3D.new()
		s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.albedo_color = Color(1.0, 0.68, 0.16, 0.62)
		s.roughness = 0.15
		q.material = s
		_tropfen.draw_pass_1 = q
		_tropfen.position = Vector3(0, -62.0, 0)
		_tropfen.emitting = false
		add_child(_tropfen)
	_dose.visible = true
	_schuettler.visible = true
	_dose.position = Vector3(DOSE.x, Boxengraben.BUEHNE + 2.6, DOSE.z)

func _limo(dt: float) -> void:
	var dauer := float(_z()["limodusche"]["dauer_s"])
	var o := Vector3(DOSE.x, Boxengraben.BUEHNE, DOSE.z)
	_schuettler.position = o
	_schuettler.rotation.y = PI * 0.5
	var spritzt := uhr > SCHUETTELT_S
	_dose.position = o + Vector3.UP * (2.55 + (0.0 if spritzt else 0.32 * sin(uhr * 27.0)))
	_dose.rotation = Vector3(0, uhr * 0.5, -0.55 if spritzt else 0.3 * sin(uhr * 21.0))
	if not spritzt:
		return
	if uhr - dt <= SCHUETTELT_S:
		_tropfen.emitting = true
		welt.effekte.zeigen("schlammspritzer", _dose.position + Vector3.UP, Color("ffb028"))
		welt.hinweis.emit("Limodusche! Loser Kram klebt zu Klumpen zusammen.")
	Klang.schleife("limo", 0.8 if _unten() and uhr <= SCHUETTELT_S + dauer else 0.0)
	_klumpt -= dt
	if _klumpt <= 0.0 and Spiel.bin_gastgeber():
		_klumpt = KLUMPT_ALLE_S
		_verklumpen()
	if uhr > SCHUETTELT_S + dauer:
		_tropfen.emitting = false
		_dose.visible = false
		_schuettler.visible = false
		art = E.NICHTS

## Immer ein paar Teile, die nah beieinander liegen, werden eines. Was sie wert sind, bleibt gleich, man muss sich nur seltener bücken.
func _verklumpen() -> void:
	var ff := welt.fusselfeld
	var gruppen := []
	var weg := {}
	var klein := Spiel.bal.flocke(14) * 3.0 # Kabelsalat ist schon groß genug
	var los := randi() % Fusselfeld.MAX
	for q in Fusselfeld.MAX:
		if gruppen.size() >= 24:
			break
		var i := (los + q) % Fusselfeld.MAX
		if ff._z[i] != Fusselfeld.Z.LIEGT or weg.has(i) or ff._bogen.has(i) or Tank.stufe_von(ff._art[i]) > 0 or ff._menge[i] > klein:
			continue
		var g := PackedInt64Array([ff.kennung(i)])
		for k in ff.im_kegel(ff._ort[i], Vector3.UP, KLUMPEN_M, -1.0):
			if k != i and g.size() < 5 and ff._z[k] == Fusselfeld.Z.LIEGT and not weg.has(k) and not ff._bogen.has(k) and ff._art[k] == ff._art[i] and ff._menge[k] <= klein:
				g.append(ff.kennung(k))
				weg[k] = true
		if g.size() > 1:
			weg[i] = true
			gruppen.append(g)
	if not gruppen.is_empty():
		_geklumpt.rpc(gruppen)

@rpc("authority", "call_local", "reliable")
func _geklumpt(gruppen: Array) -> void:
	var ff := welt.fusselfeld
	for g: PackedInt64Array in gruppen:
		var o := ff.ort_zu(g[0])
		if not ff.ist_lose(g[0]):
			continue
		for k in range(1, g.size()):
			ff.werfen(g[k], o, 0.35, 0.3)
		get_tree().create_timer(0.3, false).timeout.connect(func() -> void:
			ff.verschmelzen(g))

# ---------- Das Handtuch ----------

## Das Tuch hängt wie ein Zelt über Türmen und Boden: überall hoch genug zum Darunterlaufen, am Rand liegt es auf.
func _tuch_bauen() -> void:
	if _tuch == null:
		_tuch = MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/handtuch.gdshader")
		m.set_shader_parameter("mass", TUCH_M)
		_tuch.material_override = m
		_tuch.custom_aabb = AABB(Vector3(-20, -90, -20), Vector3(60, 60, 40))
		add_child(_tuch)
		_dunkel = OmniLight3D.new() # nimmt Licht weg, statt welches zu geben
		_dunkel.light_negative = true
		_dunkel.light_color = Color(1.0, 0.95, 0.85)
		_dunkel.omni_range = 11.0
		_dunkel.omni_attenuation = 0.6
		_dunkel.light_energy = 0.0
		add_child(_dunkel)
	const N := 30
	var h := PackedFloat32Array()
	h.resize((N + 1) * (N + 1))
	var mitte := Vector2(0.0, _vorn * 7.6)
	for j in N + 1:
		for i in N + 1:
			var p := mitte + (Vector2(i, j) / N - Vector2.ONE * 0.5) * TUCH_M
			var rand := minf(minf(i, N - i), minf(j, N - j)) / 4.0
			h[j * (N + 1) + i] = maxf(welt.standhoehe(p.x, p.y) + 0.25, welt.gelaende.hoehe(p.x, p.y) + 0.15 + 2.7 * smoothstep(0.0, 1.0, rand))
	for runde in 12: # Stoff spannt sich zwischen den Spitzen, darunter fällt er nie
		var neu := h.duplicate()
		for j in range(1, N):
			for i in range(1, N):
				var k := j * (N + 1) + i
				neu[k] = maxf(h[k], (h[k - 1] + h[k + 1] + h[k - N - 1] + h[k + N + 1]) * 0.25 - 0.05)
		h = neu
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in N + 1:
		for i in N + 1:
			st.set_uv(Vector2(i, j) / N)
			st.add_vertex(Vector3(mitte.x + (float(i) / N - 0.5) * TUCH_M.x, h[j * (N + 1) + i], mitte.y + (float(j) / N - 0.5) * TUCH_M.y))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			for k: int in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(k)
	st.generate_normals()
	_tuch.mesh = st.commit()
	_tuch.visible = true

func _unter_tuch(p: Vector3) -> bool:
	return art == E.HANDTUCH and _weg < 0.0 and absf(p.x) < TUCH_M.x * 0.5 + 1.2 and absf(p.z - _vorn * 7.6) < TUCH_M.y * 0.5 + 1.2 and p.y < -60.0

## Alle fassen am Rand an, wo sie gerade stehen. Gezogen wird immer zum Trichter.
func tuch_nah(p: Vector3) -> bool:
	return _unter_tuch(p) and uhr > TUCH_FAELLT_S

@rpc("any_peer", "call_local", "unreliable")
func _ziehen(dt: float) -> void:
	if art == E.HANDTUCH and _weg < 0.0:
		_zug += clampf(dt, 0.0, 0.1) / TUCH_ZUG_S

func _tuch_schritt(dt: float) -> void:
	var stoff := _tuch.material_override as ShaderMaterial
	stoff.set_shader_parameter("fall", clampf(uhr / TUCH_FAELLT_S, 0.0, 1.0))
	var liegt := uhr > TUCH_FAELLT_S and _weg < 0.0
	_dunkel.position = welt.ich.ort + Vector3.UP * 2.0
	_dunkel.light_energy = move_toward(_dunkel.light_energy, 0.55 if liegt and _unter_tuch(welt.ich.ort) else 0.0, dt * 1.5)
	if liegt:
		if uhr > TUCH_HILFE_S:
			_zug += dt / TUCH_ZUG_S * 0.35 # die Fans fassen mit an
		if uhr > float(_z()["handtuch"]["dauer_s"]):
			_zug = 1.0
		stoff.set_shader_parameter("zug", 0.10 * _zug + 0.012 * sin(uhr * 9.0) * float(_zug > 0.0))
		if _zug >= 1.0 and Spiel.bin_gastgeber():
			_weggezogen.rpc()
	elif _weg >= 0.0:
		_weg += dt
		stoff.set_shader_parameter("zug", lerpf(0.1, 1.0, smoothstep(0.0, 1.0, _weg / TUCH_WEG_S)))
		if _weg > TUCH_WEG_S:
			_tuch.visible = false
			_dunkel.light_energy = 0.0
			art = E.NICHTS

@rpc("authority", "call_local", "reliable")
func _weggezogen() -> void:
	if art != E.HANDTUCH or _weg >= 0.0:
		return
	_weg = 0.0
	Klang.spiele_flach("handtuch_zieht")
	Klang.spiele_flach("jubel_300" if strom_war else "jubel_40")
	graben.buehne.jubeln(5.0)
	welt.hinweis.emit("Weg damit! Es nimmt allen losen Kram mit zum Trichter.")
	if Spiel.bin_gastgeber():
		_mitnehmen()

## Alles Lose darunter landet rund um den Trichter, nie darin.
func _mitnehmen() -> void:
	var ff := welt.fusselfeld
	var orte := graben.trichter_orte()
	if orte.is_empty():
		return
	var ids := PackedInt64Array()
	var ziele := PackedVector2Array()
	for i in Fusselfeld.MAX:
		if ids.size() >= Boxengraben.WELLE_HOECHSTENS:
			break
		if not ff._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT] or not _im_tuch(ff._ort[i]) or ff._bogen.has(i):
			continue
		var t := orte[0]
		var ziel := Vector2.ZERO
		for versuch in 6:
			var a := randf() * TAU
			ziel = t + Vector2(sin(a), cos(a)) * (ff.trichter_radius + Boxengraben.FREI_VOR_TRICHTER + randf() * 2.6)
			ziel = Vector2(clampf(ziel.x, -6.4, 6.4), clampf(ziel.y, -14.6, 14.6))
			if not graben.tuerme.im_weg(Vector3(ziel.x, ff._ort[i].y, ziel.y), 0.2):
				break
		ziele.append(Boxengraben.neben_trichter(ziel, orte, ff.trichter_radius))
		ids.append(ff.kennung(i))
	if not ids.is_empty():
		welt.schichtwelt.druck._fliegen.rpc(ids, ziele, true)

func _im_tuch(p: Vector3) -> bool:
	return absf(p.x) < TUCH_M.x * 0.5 and absf(p.z - _vorn * 7.6) < TUCH_M.y * 0.5

# ---------- Das Mikrofon ----------

func _mikro_stellen() -> void:
	if _mikro_bild:
		return
	_mikro_bild = RockoPlatzhalter.modell("mikrofonstaender")
	_mikro_bild.position = Vector3(MIKRO.x, Boxengraben.BUEHNE, MIKRO.z)
	_mikro_bild.rotation.y = -PI * 0.5
	add_child(_mikro_bild)
	_mikro_licht = SpotLight3D.new()
	_mikro_licht.light_color = Color("fff0cf")
	_mikro_licht.spot_range = 14.0
	_mikro_licht.spot_angle = 13.0
	_mikro_licht.light_energy = 14.0
	_mikro_licht.position = _mikro_bild.position + Vector3(0, 10.0, 0)
	_mikro_licht.rotation.x = -PI * 0.5
	add_child(_mikro_licht)
	if not welt.ich.schritt_getan.is_connected(_hallt):
		welt.ich.schritt_getan.connect(_hallt)

func _am_mikro(p: Vector3) -> bool:
	return Vector2(p.x - MIKRO.x, p.z - MIKRO.z).length() < MIKRO_NAH and absf(p.y - Boxengraben.BUEHNE) < 1.5

## Je näher am Mikrofon, desto riesiger die eigenen Schritte
func _hallt(o: Vector3) -> void:
	var weit := Vector2(o.x - MIKRO.x, o.z - MIKRO.z).length()
	if mikro == 1 and weit < 7.0 and absf(o.y - Boxengraben.BUEHNE) < 2.0:
		_schritt += 1
		Klang.spiele_flach("mikro_schritt_%d" % (_schritt % 4), 1.0, lerpf(1.0, 0.35, weit / 7.0))

func _mikro_schritt(dt: float) -> void:
	if mikro != 1:
		return
	if _spricht < 0.0:
		if art == E.NICHTS and _am_mikro(welt.ich.ort) and welt.schichtwelt.ruhig():
			_raeuspern.rpc()
		return
	_spricht += dt
	if _spricht < STILLE_S + 1.4:
		return
	var st := welt.ich.steuerung
	if Spiel.bin_gastgeber() and _spricht > STILLE_HOECHSTENS_S or _am_mikro(welt.ich.ort) and (st.springen or st.saugen or st.schiessen or st.benutzen_neu or st.kitzeln_neu or st.laufen.length() > 0.5):
		_ausrasten.rpc()

@rpc("any_peer", "call_local", "reliable")
func _raeuspern() -> void:
	if mikro != 1 or _spricht >= 0.0:
		return
	_spricht = 0.01
	Klang.spiele_flach("mikro_raeuspern")
	get_tree().create_timer(1.4, false).timeout.connect(func() -> void: welt.hinweis.emit("Stille. Vierzig Milben halten den Atem an."))

@rpc("any_peer", "call_local", "reliable")
func _ausrasten() -> void:
	if mikro != 1 or _spricht < 0.0:
		return
	mikro = 2
	_spricht = -1.0
	Klang.spiele_flach("jubel_40")
	graben.buehne.jubeln(7.0)
	welt.effekte.zeigen("konfetti", _mikro_bild.position + Vector3.UP * 2.0)
	welt.hinweis.emit("SIE RASTEN AUS! Was für ein Auftritt.")
	welt.ich.wackeln(0.5)
	var t := create_tween()
	t.tween_property(_mikro_licht, "light_energy", 0.0, 6.0)
	t.tween_property(_mikro_bild, "scale", Vector3.ONE * 0.01, 0.5)
	t.tween_callback(_mikro_bild.set_visible.bind(false))
	if Spiel.bin_gastgeber():
		Spiel.rocko_merken("mikrofon", true)

# ---------- Stromausfall ----------

func _stecker_stellen(draussen: float) -> void:
	if _stecker == null:
		_stecker = RockoPlatzhalter.modell("riesenstecker")
		_stecker.position = Vector3(STECKER.x, Boxengraben.TRIBUENE, STECKER.z)
		add_child(_stecker)
	(_stecker.find_child("Stecker", true, false) as Node3D).position.z = -STECKER_WEG * draussen

func _griff(p: Vector3) -> Vector3:
	if art != E.STROM or _stecker == null:
		return Vector3.INF
	var bester := Vector3.INF
	for k in 4:
		var o := (_stecker.find_child("Schieben_%d" % (k + 1), true, false) as Node3D).global_position
		if o.distance_to(p) < 2.9 and (bester == Vector3.INF or o.distance_to(p) < bester.distance_to(p)):
			bester = o
	return bester

@rpc("any_peer", "call_local", "unreliable")
func _schieben(dt: float) -> void:
	if art == E.STROM:
		_schiebt += clampf(dt, 0.0, 0.1) / STECKER_S

func _strom(dt: float) -> void:
	Klang.schleife("klatschen_im_takt", 0.8 * smoothstep(1.2, 3.0, uhr), 1.0, Klang.takt.seit_s())
	graben.tuerme.lautlos = 1.0
	if uhr > STECKER_HILFE_S:
		_schiebt += dt / STECKER_S * 0.5
		while _helfer.size() < 3:
			var m := Moorereignisse.tanzmilbe(false)
			m.scale = Vector3.ONE * 1.5
			add_child(m)
			_helfer.append(m)
			if _helfer.size() == 1:
				welt.hinweis.emit("Die Milben schieben mit!")
		for k in 3:
			var o := (_stecker.find_child("Schieben_%d" % (k + 1), true, false) as Node3D).global_position
			_helfer[k].position = o + Vector3(0, 0.1 * absf(sin(uhr * 11.0 + k)), 0)
	var rest := clampf(1.0 - _schiebt, 0.0, 1.0)
	_stecker_stellen(0.12 + 0.88 * rest)
	if _schiebt >= 1.0 and Spiel.bin_gastgeber():
		_strom_da.rpc()

@rpc("authority", "call_local", "reliable")
func _strom_da() -> void:
	if art != E.STROM:
		return
	art = E.NICHTS
	_stecker_stellen(0.0)
	for m in _helfer:
		m.queue_free()
	_helfer.clear()
	Klang.schleife("klatschen_im_takt", 0.0)
	Klang.spiele_flach("strom_an")
	Klang.spiele_flach("jubel_300")
	graben.tuerme.lautlos = 0.0
	welt.nacht.verdunkeln(0.0)
	graben.buehne.strom(true)
	graben.buehne.fans_setzen(Grabenbuehne.FANS[1])
	graben.buehne.jubeln(8.0)
	welt.effekte.zeigen("funken", _stecker.position + Vector3(0, 1.6, -0.3))
	welt.einblendung.emit("Der Strom ist wieder da!", "Und plötzlich stehen dreihundert Fans am Gitter.")

# ---------- Rockos Finger ----------

## Sechzehn Türme, quer über den Graben, abwechselnd für beide Finger. Sind es weniger, kommt mancher zweimal dran.
func _solo_suchen() -> PackedInt32Array:
	var da: Array[int] = []
	for k in graben.tuerme.liste.size():
		var t := graben.tuerme.liste[k]
		if t.frei and not welt.spieler.values().any(func(s: Spieler) -> bool: return s.im_nabel() and Vector2(s.ort.x - t.x, s.ort.z - t.z).length() < 6.0): # niemandem auf den Kopf
			da.append(k)
	da.sort_custom(func(a: int, b: int) -> bool: return graben.tuerme.liste[a].z < graben.tuerme.liste[b].z)
	var aus := PackedInt32Array()
	for k in SOLO:
		if da.is_empty():
			aus.append(-1)
		else:
			aus.append(da[mini(k * da.size() / SOLO, da.size() - 1)]) # von der Bühne nach hinten, wie ein Lauf über die Trommeln
	return aus

func _ziel_von(k: int) -> Vector3:
	var t := _solo[k] if k < _solo.size() else -1
	if t < 0:
		return Vector3(3.0 * sin(k * 2.1), welt.gelaende.hoehe(0, 0) + 1.0, k * 1.5 - 12.0)
	return Vector3(graben.tuerme.liste[t].x, graben.tuerme.oben(t), graben.tuerme.liste[t].z)

func _trommeln(dt: float) -> void:
	var seit := Klang.takt.schlag() - _start
	if seit < 0.0 and _gehauen == 0 and Klang.takt.schlag() >= _start - 0.05:
		seit = 0.0
	if _gehauen < SOLO and seit >= _gehauen:
		_hieb(_gehauen)
		_krumm.stoss(Vector3(2.6, 5.5, 3.0))
		_gehauen += 1
	var weg := smoothstep(SOLO + 1.0, SOLO + 5.0, seit)
	var da := smoothstep(-6.0, -1.0, seit)
	graben.tuerme.bebt = 0.6 * exp(-fposmod(seit, 1.0) * 5.0) if seit > 0.0 and seit < SOLO else 0.0
	# Der Zeigefinger tippt sich von Turm zu Turm, die anderen Finger trommeln auf dem Schlag dazwischen in der Luft mit
	var n := clampi(int(floorf(seit)), 0, SOLO - 1)
	var fort := clampf(seit - n, 0.0, 1.0)
	var spielt := seit >= 0.0 and seit < SOLO
	var o := _ziel_von(n).lerp(_ziel_von(mini(n + 1, SOLO - 1)), smoothstep(0.15, 0.95, fort)) if seit >= 0.0 else _ziel_von(0)
	_finger_ziel = o if _finger_ziel == Vector3.INF else _finger_ziel.lerp(o, 1.0 - exp(-dt * 25.0))
	var hoch := 3.0 * sin(fort * PI) if spielt else 3.4 * clampf(-seit, 0.0, 1.0)
	_krumm.ziel = Vector3(0.16, 0.50, 0.20) if spielt else Vector3(0.10, 0.36, 0.14)
	_finger.visible = true
	_finger.beuge = _krumm.schritt(dt)
	_finger.faust = 0.05 + 0.13 * absf(sin(seit * PI)) * float(spielt)
	_finger.daumen = -0.15 * (_finger.beuge.y - 0.4)
	var spitze := _finger_ziel + Vector3.UP * (hoch + 60.0 * pow(1.0 - da, 2.0) + 70.0 * weg * weg)
	_finger.greifen(spitze, Vector2(spitze.x, spitze.z) * 0.35 + Finger.ARM * maxf(0.0, spitze.y - Boxengraben.TRIBUENE) * 0.4, Finger.ARM)
	_finger.arm_zur(Vector3(Finger.ARM.x * 75.0, 42.0, Finger.ARM.y * 75.0), dt)
	if weg >= 1.0:
		graben.tuerme.bebt = 0.0
		_finger.visible = false
		_finger_ziel = Vector3.INF
		art = E.NICHTS

func _hieb(k: int) -> void:
	if k == 0:
		Klang.spiele_flach("finger_solo")
	var o := _ziel_von(k)
	welt.effekte.zeigen("staubrolle", o)
	welt.ich.wackeln(0.3 + (0.5 if k == SOLO - 1 else 0.0))
	if k < _solo.size() and _solo[k] >= 0:
		var tu := graben.tuerme
		tu.tuerme[_solo[k]].wackelt = 1.0
		tu.tuerme[_solo[k]].beult = 1.0
		if Spiel.bin_gastgeber(): # genau ein Schub
			tu.arbeiten(_solo[k], tu.noetig() * 1.0001 / Boxengraben.SCHUEBE, 0.0, o)
	if k == SOLO - 1:
		graben.buehne.jubeln(4.0)
		Klang.spiele_flach("jubel_300" if strom_war else "jubel_40", 1.0, 0.8)

# ---------- E ----------

func aufforderung(ich: Spieler) -> String:
	if not ich.im_nabel() or ich.sitzt:
		return ""
	if tuch_nah(ich.ort):
		return "E halten: Am Handtuch ziehen" if _zug < 0.02 else "Zieht!  %d %%" % int(minf(1.0, _zug) * 100.0)
	if _griff(ich.ort) != Vector3.INF:
		return "E halten: Den Stecker hineinschieben" if _schiebt < 0.02 else "Schiebt!  %d %%" % int(minf(1.0, _schiebt) * 100.0)
	return ""

func benutzen(st: Steuerung) -> bool:
	var ich := welt.ich
	if not st.benutzen:
		return false
	if tuch_nah(ich.ort):
		_ziehen.rpc(get_process_delta_time())
		if fmod(uhr, 0.6) < get_process_delta_time():
			ich.kopfstoss(Vector3(0, -0.5, 0.4))
		return true
	if _griff(ich.ort) != Vector3.INF:
		_schieben.rpc(get_process_delta_time())
		if fmod(uhr, 0.7) < get_process_delta_time():
			ich.kopfstoss(Vector3(0, -0.4, -0.5))
			Klang.spiele("stampfer", _stecker.position, 1.3, 0.3)
		return true
	return false

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if _stecker and absf(p.y - Boxengraben.TRIBUENE) < 3.2:
		var st := (_stecker.find_child("Stecker", true, false) as Node3D).position.z
		p = welt._raus(p, STECKER.x - 0.9, STECKER.z + 0.35, 0.95 + r)
		p = welt._raus(p, STECKER.x + 0.9, STECKER.z + 0.35, 0.95 + r)
		p = welt._raus(p, STECKER.x, STECKER.z + st - 1.9, 1.15 + r)
	if mikro == 1 and absf(p.y - Boxengraben.BUEHNE) < 1.7:
		p = welt._raus(p, MIKRO.x, MIKRO.z, 0.35 + r)
	return p

func _exit_tree() -> void:
	for n: String in ["klatschen_im_takt", "limo"]:
		Klang.schleife(n, 0.0)
	if art == E.STROM:
		welt.nacht.verdunkeln(0.0)
