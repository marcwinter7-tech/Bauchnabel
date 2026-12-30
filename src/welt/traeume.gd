class_name Traeume
extends Node
## Der dritte Riese träumt, und was er träumt, passiert: Schweben, Wind, Schnee aus Watte, Seifenblasen. Statt Takt und Finger.
## Der Gastgeber würfelt Art und Zeitpunkt, nie während eines anderen Ereignisses und nie im Durchbruch.

const KOMMT_S := 4.0                    # so lange kündigt er sich an
const FARBE := {"schwere": Color("ffb98a"), "schweben": Color("b9a8ff"), "wind": Color("9fd8d2"), "schnee": Color("dfeaff"), "seifenblasen": Color("ffc4dc"), "gewitter": Color("8fa6e8"), "watteschnee": Color("eef3ff"), "goldregen": Color("ffd98a")}
const TITEL := {"schwere": ["Er träumt vom Fallen", "Jeder Planet zieht doppelt so stark."], "schweben": ["Er träumt vom Fliegen", "Alles wiegt nur noch ein Drittel."], "wind": ["Er träumt vom Meer", "Ein Wind trägt alles Lose zum Trichter."], "schnee": ["Er träumt vom Winter", "Watte fällt. Alles Lose klumpt zusammen."], "seifenblasen": ["Er träumt von der Badewanne", "Alles Lose schwebt. Lauft einfach hindurch."], "gewitter": ["Er träumt vom Gewitter", "Überall springen kleine Blitze."], "watteschnee": ["Er träumt von Schnee aus Watte", "Loses klumpt groß zusammen."], "goldregen": ["Er träumt vom Goldregen", "Jede zwanzigste Flocke glänzt."]}
const KLANG := {"schwere": "traum_schweben", "schweben": "traum_schweben", "wind": "traum_wind", "schnee": "traum_schnee", "seifenblasen": "traum_blasen", "gewitter": "traum_wind", "watteschnee": "traum_schnee", "goldregen": "traum_schweben"}
const WIND_ALLE := 0.25
const WINDTEILE := 60

var welt: Welt
var art := ""                           # läuft gerade
var t := 0.0
var staerke := 0.0                      # 0 bis 1
var bis := 0.0                          # nur Gastgeber: Sekunden bis zum nächsten
var gesehen := 0
var _letzter := ""
var _uhr := 0.0
var _boee := 0.0
var _flocken: GPUParticles3D
var _da := false

func aufbauen() -> void:
	name = "Traeume"
	_da = Riese.bei_groesstem()
	bis = float(Schlafzimmer.traeume(Spiel.bal)["alle_s"]) * 0.6
	set_process(_da)

func laeuft() -> bool:
	return art != ""

func ist(id: String) -> bool:
	return art == id and t >= KOMMT_S

func _dauer() -> float:
	return KOMMT_S + 40.0 if art == "schwere" else KOMMT_S + float(Schlafzimmer.traeume(Spiel.bal)["dauer_s"])

func _verhindert() -> bool:
	var sw := welt.schichtwelt
	return welt.anfall.laeuft or welt.kitzel.lacht() or welt.nacht.laeuft() or Spiel.ist_bereit() or Spiel.stand.unten_offen() or not Spiel.stand.groesster.get("angekommen", false) or (sw != null and not sw.ruhig())

## Auch der Admin-Modus und die Prüfungen rufen einen Traum so.
func beginnen(id: String) -> void:
	_beginnt.rpc(id)

@rpc("authority", "call_local", "reliable")
func _beginnt(id: String) -> void:
	if not TITEL.has(id):
		return
	if id == "schweben" and welt.schichtwelt and welt.schichtwelt.sterne: # geschwebt wird hier ohnehin
		id = "schwere"
	art = id
	t = 0.0
	gesehen += 1
	Klang.spiele_flach("traum_kommt")

func _process(dt: float) -> void:
	_uhr += dt
	if Spiel.frei("taktmuehle"):
		Klang.schleife("metronom", 0.35 * float(not welt.ich.im_nabel()) * clampf(1.0 - welt.ich.ort.distance_to(welt.muehle.ruhe) / 16.0, 0.0, 1.0), float(Schlafzimmer.traeume(Spiel.bal)["metronom_bpm"]) / 100.0)
	if art == "":
		if Spiel.laeuft and Spiel.bin_gastgeber():
			bis = maxf(0.0, bis - dt)
			if bis <= 0.0 and not _verhindert():
				bis = float(Schlafzimmer.traeume(Spiel.bal)["alle_s"])
				var wetter := str(Spiel.stand.himmel.get("wetter", "")) if Spiel.frei("wetter") else ""
				_letzter = wetter if wetter != "" else Schlafzimmer.traum_ziehen(Spiel.bal, _letzter, randf()) # das Barometer entscheidet
				_beginnt.rpc(_letzter)
		return
	var vor := t
	t += dt
	var ende := _dauer()
	staerke = smoothstep(0.0, KOMMT_S, t) * (1.0 - smoothstep(ende - 2.5, ende, t))
	_faerben(staerke)
	Klang.schleife(KLANG[art], staerke * 0.7)
	if vor < KOMMT_S and t >= KOMMT_S:
		welt.einblendung.emit(TITEL[art][0], TITEL[art][1])
		if art == "schnee" or art in Wolken.WETTER:
			_klumpen_an()
	call("_" + art, dt)
	if t >= ende:
		_vorbei()

func _vorbei() -> void:
	var war := art
	art = ""
	staerke = 0.0
	_faerben(0.0)
	Klang.schleife(KLANG[war], 0.0)
	welt.fusselfeld.schweben(0.0, _uhr)
	if welt.schichtwelt and welt.schichtwelt.sterne:
		welt.schichtwelt.sterne.planeten.schwer = 1.0
	welt._nachwirkung_anwenden()
	if _flocken:
		_flocken.emitting = false

func _faerben(s: float) -> void:
	if welt.kulisse.stoff:
		welt.kulisse.stoff.traum(FARBE.get(art, Color.WHITE), s)
	Traumblick.stellen(welt, FARBE.get(art, Color.WHITE), s if Einstellungen.hole("wackeln") else s * 0.4)

# ---------- Die vier Träume ----------

func _schweben(_dt: float) -> void:
	welt._nachwirkung_anwenden()
	var s := lerpf(1.0, float(Schlafzimmer.traum(Spiel.bal, "schweben")["schwerkraft"]), staerke)
	Fusselfeld.SCHWERKRAFT *= s
	Spieler.FALL *= s
	welt.fusselfeld.schweben(0.35 * staerke, _uhr)

## Im All: Jeder Planet zieht doppelt so stark, Staub regnet auf ihn hinunter.
func _schwere(dt: float) -> void:
	if welt.schichtwelt == null or welt.schichtwelt.sterne == null:
		return
	var p := welt.schichtwelt.sterne.planeten
	p.schwer = 1.0 + staerke
	_boee -= dt
	if _boee > 0.0:
		return
	_boee = WIND_ALLE
	var feld := welt.fusselfeld
	var liste := feld.im_kegel(welt.ich.ort, Vector3.UP, 20.0, -1.0)
	for i: int in liste.slice(0, WINDTEILE):
		var o := feld.ort_von(i)
		var k := p.naechster(o)
		if k >= 0 and p.abstand(k, o) < 14.0 and p.abstand(k, o) > 1.0:
			feld.zupfen(i, (p.ort(k) - o).normalized() * 1.6 * staerke)

func _wind(dt: float) -> void:
	_boee -= dt
	if _boee <= 0.0:
		_boee = WIND_ALLE
		_wind_schritt()

## Loses wandert zum nächsten Trichter. Was dort ankommt, liegt nur näher, hineinschießen muss man es selbst.
func _wind_schritt() -> void:
	var feld := welt.fusselfeld
	var tempo := float(Schlafzimmer.traum(Spiel.bal, "wind")["zug_m_s"]) * staerke
	var n := 0
	for i: int in feld.im_kegel(welt.ich.ort, Vector3.UP, 16.0, -1.0):
		if n >= WINDTEILE:
			break
		n += 1
		var o := feld.ort_von(i)
		var ziel := feld.trichter[0]
		for k in feld.trichter:
			if k.distance_squared_to(o) < ziel.distance_squared_to(o):
				ziel = k
		var hin := (ziel - o) * (Vector3.ONE if welt.gelaende.im_all(o) else Vector3(1, 0, 1))
		if hin.length() > 3.0:
			feld.zupfen(i, hin.normalized() * maxf(0.0, tempo - feld.tempo_von(i).dot(hin.normalized())))

func _schnee(_dt: float) -> void:
	if _flocken == null:
		_flocken = _flocken_bauen()
		add_child(_flocken)
	_flocken.emitting = staerke > 0.2 and t < _dauer() - 3.0
	_flocken.global_position = welt.ich.ort + Vector3.UP * 11.0

func _watteschnee(dt: float) -> void:
	_schnee(dt)

func _goldregen(dt: float) -> void:
	if staerke > 0.4 and fmod(_uhr, 0.3) < dt:
		var a := randf() * TAU
		var o := welt.ich.ort + Vector3(sin(a), 0, cos(a)) * randf_range(3.0, 11.0) + Vector3.UP * randf_range(2.0, 6.0)
		welt.effekte.zeigen("glitzer", o)

## Kleine Blitze springen von Brocken zu Brocken. Sie zeigen nur, wovon er träumt, mehr Geld steckt in den Flocken.
func _gewitter(dt: float) -> void:
	_boee -= dt
	if _boee > 0.0 or staerke < 0.4 or not Spiel.bin_gastgeber():
		return
	_boee = randf_range(1.6, 3.2)
	_blitzt.rpc(welt.ich.ort, randi())

@rpc("authority", "call_local", "unreliable")
func _blitzt(o: Vector3, saat: int) -> void:
	if _blitz == null:
		_blitz = MeshInstance3D.new()
		_blitz.material_override = WolkenPlatzhalter.flugstoff(Color(0.60, 0.76, 1.0, 0.8))
		_blitz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_blitz)
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var a := z.randf() * TAU
	var von := o + Vector3(sin(a), 0, cos(a)) * z.randf_range(6.0, 12.0)
	von.y = welt.gelaende.hoehe(von.x, von.z) + 0.4 if o.y > Gelaende.LIPPE or Vector2(von.x, von.z).length() < Masse.rand else o.y
	var bis := von + Vector3(z.randf_range(-6, 6), z.randf_range(1, 4), z.randf_range(-6, 6))
	_blitz.mesh = WolkenPlatzhalter.wurzel(von, bis, saat, 0.12, 5)
	var s := _blitz.material_override as ShaderMaterial
	var t := create_tween()
	s.set_shader_parameter("glut", 1.0)
	s.set_shader_parameter("waechst", 0.0)
	t.tween_property(s, "shader_parameter/waechst", 1.1, 0.5)
	t.tween_property(s, "shader_parameter/glut", 0.0, 1.0)
	Klang.spiele("blitz_los", von, 1.4, 0.35)

var _blitz: MeshInstance3D

func _klumpen_an() -> void:
	if welt.schichtwelt:
		welt.schichtwelt.decke.klumpen()

func _seifenblasen(dt: float) -> void:
	welt.fusselfeld.schweben(float(Schlafzimmer.traum(Spiel.bal, "seifenblasen")["hebt_m"]) * 0.55 * staerke, _uhr)
	var ich := welt.ich
	if staerke > 0.6 and not ich.saugen.an and ich.werkzeug != "hand" and Vector2(ich.tempo.x, ich.tempo.z).length() > 1.5:
		ich.saugen.einholen(ich.auge(), 3.4, 0.5, dt)
	if fmod(_uhr, 0.35) < dt:
		var a := randf() * TAU
		var o := ich.ort + Vector3(sin(a), 0, cos(a)) * randf_range(2.0, 10.0)
		o.y = (welt.gelaende.hoehe(o.x, o.z) if not welt.gelaende.im_all(ich.ort) else ich.ort.y - 1.0) + randf_range(0.5, 3.0)
		welt.effekte.zeigen("seife", o)

static func _flocken_bauen() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 420
	p.lifetime = 7.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-24, -24, -24), Vector3(48, 36, 48))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(17, 1, 17)
	m.direction = Vector3.DOWN
	m.spread = 20.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.4
	m.gravity = Vector3(0, -0.25, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.scale_min = 0.6
	m.scale_max = 1.5
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.22
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	s.albedo_texture = Effekte._weich()
	s.albedo_color = Color(1, 1, 1, 0.9)
	q.material = s
	p.draw_pass_1 = q
	return p
