class_name BildSprung
extends Archenbild
## Bild 8: Der Sprung. Rocko spielt, Bruno umarmt ihn, Bauch an Bauch. Alle auf die Arche, da kitzelt etwas in Brunos Nase.
## Der letzte und größte Nieser schießt sie durch den Hemdspalt hinüber. Dunkel, Haarspray, bumm, bumm, bumm.

const DRUEBEN := 16.6
const WORT := 19.6
const ENDE := 24.5

var hemd := Hemd.new()
var _bumm := 0.0
var _konfetti := GPUParticles3D.new()

func beginnen() -> void:
	hemd.welt = welt
	add_child(hemd)
	hemd.dahinter("rocko_band")
	hemd.licht(1.0)
	_arche_holen()
	ruhig_ab = DRUEBEN
	if welt.ich.ort.distance_to(_ort) > 24.0 or welt.ich.ort.y < -4.0:
		var p := Vector2(-4.0 + mein_platz() * 1.4, 35.0)
		hinsetzen(Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y), Hemd.SPALT)
	Klang.spiele_flach("rocko_gitarre")
	f.orchester = 0
	_konfetti.amount = 260
	_konfetti.lifetime = 3.0
	_konfetti.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26, 18, 26)
	pm.gravity = Vector3(0, -2.5, 0)
	pm.angular_velocity_min = -300.0
	pm.angular_velocity_max = 300.0
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	pm.hue_variation_min = -1.0
	pm.hue_variation_max = 1.0
	pm.color = Color("e8563a")
	_konfetti.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.2)
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.roughness = 0.5
	q.material = sm
	_konfetti.draw_pass_1 = q
	_konfetti.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	add_child(_konfetti)

func schritt(dt: float) -> void:
	var t := f.t
	if jetzt(3.4):
		f.hinweis("Die Hochzeitsband. Der Sänger heißt Rocko, und er ist sehr laut.")
	Klang.schleife("rocko_bass", smoothstep(1.0, 4.0, t) * (0.0 if u > STILLE - 0.4 and u < DRUEBEN + 0.4 else 0.9))
	if jetzt(6.4): # die Umarmung: Bauch an Bauch
		Klang.spiele_flach("rums", 0.55)
		Klang.spiele_flach("bruno_lacht", 0.95, 0.8)
		welt.ich.wackeln(2.2)
		_hub.v.y = 9.0
		hemd.licht(0.45)
	if jetzt(EINSTEIGEN_AB - 0.8):
		welt.einblendung.emit("Alle auf die Arche!", "Zwei Bäuche, zwei Nabel. Es geht hinüber.")
		Klang.spiele("chor_antwort", _ort, 1.1)
		Klang.spiele("sirene" if Klang.kennt("sirene") else "glocke", _ort, 1.2, 0.5)
	_einsteigen()
	welt.gelaende.luft = _hub.schritt(dt).y + _luft()
	_milben_rennen()
	_klein_an_bord(dt)
	if u >= 0.0:
		_ablegen(dt)
	arche.transform = _lage()
	if _an_bord.has(welt.ich.id):
		_mitfahren(dt)

func _ablegen(dt: float) -> void:
	u += dt
	for k in 3:
		if _jetzt(HA[k], dt):
			Klang.spiele_flach("bruno_ha%d" % (k + 1))
			if k < 2:
				f.blende.sprechen(["Ha …", "Haaa …"][k], 1.7, [60, 84][k])
	if _jetzt(0.5, dt):
		f.hinweis("Eine Freudenträne. Und eine Blume im Knopfloch, genau unter der Nase.")
		Klang.spiele_flach("nase_schnieft")
	Einstellungen.verstummen(smoothstep(HA[2], STILLE, u) if u < TSCHI else 1.0 - smoothstep(TSCHI, TSCHI + 0.3, u))
	if _jetzt(TSCHI, dt):
		Klang.spiele_flach("tschi")
		f.blende.sprechen("TSCHIIIIII!", 1.6, 150, Color("fff6e6"))
		welt.ich.wackeln(3.4)
		_hub.v.y = -18.0
		f.blende.farbe(Color("fff6e6"), 0.55, 0.05)
		welt.fusselfeld.stossen(welt.ich.ort, 45.0, Vector3(0, 30, -80))
	if _jetzt(TSCHI + 0.12, dt):
		f.blende.farbe(Color("fff6e6"), 0.0, 0.7)
	if _jetzt(TSCHI + 1.15, dt): # hinaus: ein Herzschlag über dem Abgrund aus Licht
		_konfetti.global_position = Hemd.SPALT + Vector3(0, 4, -34)
		_konfetti.emitting = true
		Klang.spiele_flach("menge_jubel_gross", 1.0, 0.9)
		Klang.schleife("wind", 0.0)
	if _jetzt(DRUEBEN - 0.35, dt):
		f.blende.farbe(Color("0a0709"), 1.0, 0.32)
	if _jetzt(DRUEBEN, dt):
		Klang.spiele_flach("rums", 0.6)
		Klang.spiele_flach("plopp_gross", 0.6)
		welt.ich.wackeln(3.0)
	if _jetzt(DRUEBEN + 1.4, dt):
		f.blende.sprechen("Es riecht nach Haarspray.", 1.9, 46)
	if u > DRUEBEN + 0.8: # bumm. bumm. bumm.
		_bumm += dt
		if _bumm > 0.96:
			_bumm = 0.0
			Klang.spiele_flach("trommel_fell", 0.6, 0.8)
			welt.ich.kopfstoss(Vector3(0, -0.7, 0))
	if _jetzt(WORT, dt):
		f.blende.sprechen("Riese 2: Rocko.", 4.4, 104, Color("ffc9e4"))
	if u >= ENDE and Spiel.bin_gastgeber():
		f.weiter()

## Lage der Arche: am Lager, dann durch den Spalt, dann hinüber
func _lage() -> Transform3D:
	var v := welt.gelaende.versatz(_ort.x, _ort.z)
	if u < TSCHI:
		var neig := 0.16 * smoothstep(HA[2], STILLE, u)
		return Transform3D(_grund * Basis(Vector3.RIGHT, -neig + 0.03 * sin(f.t * 3.0)), _ort + Vector3.UP * v)
	var her := u - TSCHI
	var a := _ort
	var b := Hemd.SPALT
	var c := b + Vector3(0, 7.0, -26.0)
	var d := b + Vector3(0, -4.0, -56.0)
	var p: Vector3
	var x := clampf(her / 1.1, 0.0, 1.0)
	if her < 1.1:
		p = a.lerp(b, x) + Vector3.UP * sin(x * PI) * 5.0
	else:
		var y := clampf((her - 1.1) / (DRUEBEN - TSCHI - 1.1), 0.0, 1.0)
		p = b.lerp(c, y).lerp(c.lerp(d, y), y)
	var hin := Vector3(0, 0.25 * cos(her * 1.6), -1)
	var bug := Basis.looking_at(hin.normalized()) * Basis(Vector3.BACK, sin(her * 2.3) * 0.35)
	return Transform3D(_grund.slerp(bug, smoothstep(0.0, 0.5, her)), p)

func enden() -> void:
	super()
	Klang.schleife("rocko_bass", 0.0)
