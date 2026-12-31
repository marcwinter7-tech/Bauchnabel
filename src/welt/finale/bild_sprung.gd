class_name BildSprung
extends Finalebild
## Bild 8: Der Sprung. Rocko spielt, Bruno umarmt ihn, Bauch an Bauch. Alle auf die Arche, da kitzelt etwas in Brunos Nase.
## Der letzte und größte Nieser schießt sie durch den Hemdspalt hinüber. Dunkel, Haarspray, bumm, bumm, bumm.

const EINSTEIGEN_AB := 9.0
const EINSTEIGEN_BIS := 26.0
const HA := [1.4, 4.0, 7.6]
const STILLE := 11.6
const TSCHI := 12.9
const DRUEBEN := 16.6
const WORT := 19.6
const ENDE := 24.5

const VORN := [12, 11, 13, 9]          # die Spieler sitzen vor dem Segel, sonst sieht man Rocko nicht kommen
const HINTEN := [4, 5, 6, 0, 1, 2, 3, 14, 15, 7] # die Milben dahinter
var hemd := Hemd.new()
var klein := KleinerFussel.new()
var arche: Node3D
var milben: Array[Node3D] = []
var _ap: AnimationPlayer
var _ort := Vector3.ZERO
var _grund := Basis()
var _an_bord: Dictionary = {}         # Spieler -> Platz
var u := -1.0                         # Uhr ab dem Ablegen
var haelt := false
var _hub := Feder.new(12.0, 3.0)
var _bumm := 0.0
var _konfetti: GPUParticles3D

func beginnen() -> void:
	hemd.welt = welt
	add_child(hemd)
	hemd.dahinter("rocko_band")
	hemd.licht(1.0)
	if welt.volk.arche:
		welt.volk.arche.visible = false
		welt.volk.arche.process_mode = Node.PROCESS_MODE_DISABLED
	arche = Modelle.laden("milbenarche")
	add_child(arche)
	(arche.find_child("Fallschirm", true, false) as Node3D).visible = false
	_ap = arche.find_child("AnimationPlayer", true, false)
	_ap.get_animation("schaukeln").loop_mode = Animation.LOOP_LINEAR
	_ap.play("schaukeln")
	var g := welt.gelaende
	var o := Milbenarche.ORT
	_ort = Vector3(o.x, g.hoehe(o.x, o.y) + 0.35, o.y)
	_grund = Basis(Vector3.UP, PI * 0.42)
	welt.haarfeld.raeumen(_ort, 3.0)
	for k in 10:
		var m := Modelle.laden("milbe_mittel")
		add_child(m)
		milben.append(m)
		for was: String in ["Klammer", "Zunge"]:
			var teil := m.find_child(was, true, false) as Node3D
			if teil:
				teil.visible = false
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["nuss", "erbse", "zylinder"][k % 3])
	add_child(klein)
	klein.muetze_auf(true)
	klein.ruhe("stehen", 0.0)
	klein.position = _ort + Vector3(3.6, 0, 2.4)
	if welt.ich.ort.distance_to(_ort) > 24.0 or welt.ich.ort.y < -4.0:
		var p := Vector2(-4.0 + mein_platz() * 1.4, 35.0)
		hinsetzen(Vector3(p.x, g.hoehe(p.x, p.y), p.y), Hemd.SPALT)
	Klang.spiele_flach("rocko_gitarre")
	f.orchester = 0
	_konfetti = konfetti()
	add_child(_konfetti)

## leuchtet = im Dunkeln unter dem Hemd, sonst sähe es dort schwarz aus
static func konfetti(leuchtet := false) -> GPUParticles3D:
	var k := GPUParticles3D.new()
	k.amount = 260
	k.lifetime = 3.0
	k.emitting = false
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
	k.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.2)
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.roughness = 0.5
	if leuchtet:
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	k.draw_pass_1 = q
	k.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	return k

func schritt(dt: float) -> void:
	var t := f.t
	if jetzt(3.4):
		welt.hinweis.emit("Die Hochzeitsband. Der Sänger heißt Rocko, und er ist sehr laut.")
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
	if t > EINSTEIGEN_BIS and u < 0.0 and int(t * 2.0) != int(f.vorher * 2.0):
		if not _an_bord.has(welt.ich.id):
			f.sagen("an_bord")
	if u < 0.0 and Spiel.bin_gastgeber() and t > EINSTEIGEN_AB + 2.0 and welt.spieler.keys().all(func(id: int) -> bool: return _an_bord.has(id)):
		f.sagen("ablegen")
	welt.gelaende.luft = _hub.schritt(dt).y + _luft()
	_milben_rennen()
	_klein_an_bord(dt)
	if u >= 0.0:
		_ablegen(dt)
	arche.transform = _lage()
	welt.ich.ansicht.ruht = _an_bord.has(welt.ich.id) # beide Hände am Rand
	if _an_bord.has(welt.ich.id):
		_mitfahren(dt)

func _luft() -> float:
	if u < 0.0 or u > TSCHI:
		return 0.0
	var l := 0.0
	for k in 3:
		l = maxf(l, [0.6, 1.3, 2.8][k] * smoothstep(0.0, [1.2, 1.9, 3.6][k], u - HA[k]) * (1.0 if k == 2 else 1.0 - smoothstep(1.4, 2.2, u - HA[k])))
	return l

func _jetzt(wann: float, dt: float) -> bool:
	return u >= wann and u - dt < wann

func _ablegen(dt: float) -> void:
	u += dt
	for k in 3:
		if _jetzt(HA[k], dt):
			Klang.spiele_flach("bruno_ha%d" % (k + 1))
			if k < 2:
				f.blende.sprechen(["Ha …", "Haaa …"][k], 1.7, [60, 84][k])
	if _jetzt(0.5, dt):
		welt.hinweis.emit("Eine Freudenträne. Und eine Blume im Knopfloch, genau unter der Nase.")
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

func _platz(k: int) -> Vector3:
	return (arche.find_child("Platz_%02d" % k, true, false) as Node3D).position

func _mitfahren(_dt: float) -> void:
	var ich := welt.ich
	ich.sitzt = true
	ich.ort = arche.transform * (_platz(_an_bord[ich.id]) + Vector3(0, -0.35, 0)) - Vector3.UP * welt.gelaende.versatz(ich.ort.x, ich.ort.z)
	haelt = ich.steuerung.benutzen and u > HA[0]
	if u > TSCHI: # wer hält, dem bleibt der Blick ruhig, die anderen wirbelt es herum
		var wild := (0.10 if haelt else 0.45) * (1.0 if Einstellungen.hole("wackeln") else 0.2) * (1.0 - smoothstep(DRUEBEN - 0.6, DRUEBEN, u))
		var her := u - TSCHI
		ich.schieflage = Vector3(sin(her * 3.1) * wild * 0.6, 0, sin(her * 2.2) * wild)
		ich.gier = lerp_angle(ich.gier, 0.0, 0.06)
		ich.nick = lerpf(ich.nick, 0.0, 0.05)

func _milben_rennen() -> void:
	for k in milben.size():
		var m := milben[k]
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var ab := EINSTEIGEN_AB - 1.0 + k * 0.5
		var x := clampf((f.t - ab) / 3.4, 0.0, 1.0)
		m.visible = f.t > ab
		if not m.visible:
			continue
		var w := 0.6 + k * 0.45
		var von := _ort + Vector3(sin(w) * 11.0, 0, absf(cos(w)) * 9.0 + 2.0)
		var ziel := arche.transform * _platz(HINTEN[k])
		if x < 1.0:
			var p := von.lerp(ziel, x)
			p.y = lerpf(welt.gelaende.hoehe(p.x, p.z) + welt.gelaende.versatz(p.x, p.z), ziel.y, smoothstep(0.82, 1.0, x)) + sin(smoothstep(0.82, 1.0, x) * PI) * 1.2
			m.position = p
			m.rotation = Vector3(0, atan2(ziel.x - von.x, ziel.z - von.z), 0)
			if ap.current_animation != "rennen":
				Nachlauf.spiele(ap, "rennen", 0.1)
		else:
			m.transform = arche.transform * Transform3D(Basis(Vector3.UP, k * 1.7), _platz(HINTEN[k]))
			var a := "festhalten" if u > HA[1] else "winken" if k % 3 == 0 else "ruhe"
			if ap.current_animation != a:
				Nachlauf.spiele(ap, a, 0.15)

func _klein_an_bord(_dt: float) -> void:
	var x := smoothstep(0.0, 1.0, (f.t - EINSTEIGEN_AB) / 3.0)
	var ziel := arche.transform * _platz(18)
	var von := _ort + Vector3(3.6, 0, 2.4)
	von.y = welt.gelaende.hoehe(von.x, von.z) + welt.gelaende.versatz(von.x, von.z)
	klein.position = von.lerp(ziel, x) + Vector3.UP * sin(x * PI) * 1.4
	if x >= 1.0:
		klein.basis = arche.basis.orthonormalized()
		if klein._ruhe != "sitzen":
			klein.ruhe("sitzen")
	else:
		klein.rotation = Vector3(0, atan2(ziel.x - von.x, ziel.z - von.z), 0)
	if u >= 0.0 and jetzt(EINSTEIGEN_AB + 3.0):
		klein.tut("muetze_richten")

func _nah() -> bool:
	return f.t > EINSTEIGEN_AB and u < 0.0 and not _an_bord.has(welt.ich.id) and welt.ich.ort.distance_to(_ort) < 5.2

func aufforderung() -> String:
	if u < 0.0:
		return "E: Auf die Arche springen" if _nah() else ""
	if u > HA[0] and u < TSCHI:
		return "Gut festhalten …" if haelt else "E halten: FESTHALTEN!"
	return ""

func ziel() -> String:
	return "Zur Arche!" if u < 0.0 and f.t > EINSTEIGEN_AB and not _an_bord.has(welt.ich.id) else ""

func wohin() -> Variant:
	return _ort

func benutzen() -> bool:
	if _nah():
		f.sagen("an_bord")
		return true
	return u >= 0.0

func gesagt(wer: int, was: String, _wert: Variant) -> void:
	if was == "an_bord" and not _an_bord.has(wer):
		_an_bord[wer] = VORN[_an_bord.size() % 4]
		Klang.spiele("springen", _ort, 0.9)
		if wer == welt.ich.id:
			welt.ich.kopfstoss(Vector3(0, -1.6, 0))
			welt.ich.blicke_zu(Hemd.SPALT)
	elif was == "ablegen" and u < 0.0:
		u = 0.0

func packen() -> Dictionary:
	return {"bord": _an_bord, "u": u}

func auspacken(d: Dictionary) -> void:
	_an_bord = d["bord"]
	u = d["u"]

func enden() -> void:
	welt.ich.ansicht.ruht = false
	welt.ich.sitzt = false
	welt.ich.schieflage = Vector3.ZERO
	welt.gelaende.luft = 0.0
	Einstellungen.verstummen(0.0)
	Klang.schleife("rocko_bass", 0.0)
