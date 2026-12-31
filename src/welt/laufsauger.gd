class_name Laufsauger
extends Fahrzeug
## Laufsauger: ein Haus auf vier Kugelschreiberbeinen. Man sitzt im Kopf, er läuft dorthin, wohin der Fahrer schaut.
## Die Füße stehen fest auf dem Boden, bis sie den nächsten Schritt machen. Der Körper federt nach.

const ZEIGER_ACHSE := Vector3(0, 0.58168, -0.81342) # Blickrichtung des Zifferblatts im Modell
const ZEIGER_WEG := deg_to_rad(250.0) # von leer bis voll
const SITZT_TIEF := 1.32              # Füße so weit unter dem Sitz, dass man mitten durchs Kopfglas schaut
const L1 := 2.55                      # Hüfte bis Knie
const L2 := 6.12                      # Knie bis Knöchel
const KNOECHEL := 0.55
const BEINE := ["VL", "HR", "VR", "HL"]
const HEIM := [Vector3(2.75, 0, -2.65), Vector3(-2.75, 0, 2.65), Vector3(-2.75, 0, -2.65), Vector3(2.75, 0, 2.65)] # im Fahrzeug, vorn = -Z
const AUF_SCHLOT_S := 6.0
const SCHLOT_PAUSE := 14.0
const DREHT := 1.9
const RUFEN_AB := 9.0

const FUSS_WEIT := Gelaende.WAND - 1.4

enum H {STEHT, KOMMT, SITZT, SCHLAEFT, SCHLOT, GEPUSTET}

class Bein:
	var ort := Vector3.ZERO           # Sohle, Ruhehöhe
	var von := Vector3.ZERO
	var nach := Vector3.ZERO
	var t := 1.0                      # 1 = steht
	var dauer := 0.4
	var huefte: Node3D
	var ober: Node3D
	var unter: Node3D
	var fuss: Node3D
	var a0 := Vector3.ZERO
	var b0 := Vector3.ZERO

var haltung := H.STEHT
var _uhr := 0.0
var _beine: Array[Bein] = []
var _koerper := Feder.new(70.0, 7.5)
var _neigt := Vector2.ZERO
var _hoch_weich := 0.0
var _auf := -1                        # auf diesem Schlot sitzt er
var _drueckt := 0.0
var _schlot_pause := 0.0
var _springt := 0.0
var _fuellung: Array[Node3D] = []
var _zeigt := -1
var _ruessel: Array[Node3D] = []
var _muendung: Array[Node3D] = []
var _kopf: Node3D
var _tankzeiger: Node3D
var _tankstand := 0.0                  # was der Zeiger am Lenkrad gerade anzeigt
var _tankschwung := 0.0
var _flamme: GPUParticles3D
var _brenner: Node3D
var _ik := 0.0
var _gehupt := false
var _ruft := Vector3.INF
var schritte := 0

func kauf() -> String: return "laufsauger"
func modell() -> String: return "laufsauger"
func anrede() -> String: return "E: In den Laufsauger klettern"
func plaetze() -> int: return 4
func breite() -> float: return 3.0
func abstand() -> float: return 1.8
func erklaerung() -> String: return "Er läuft, wohin du schaust. Linke Maustaste: der große Rüssel. Auf einem Schlot macht er Pause. E steigt aus."

func zahlen() -> Dictionary:
	return Pupsschlote.zahlen(Spiel.bal)["laufsauger"]

func _gebaut() -> void:
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for a: String in ["ruhe", "saugen", "schlafen", "gehen", "rennen"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for k in 4:
		var b := Bein.new()
		b.huefte = bild.find_child("Huefte_" + BEINE[k], true, false)
		b.ober = bild.find_child("Bein_" + BEINE[k], true, false)
		b.unter = bild.find_child("Unterbein_" + BEINE[k], true, false)
		b.fuss = bild.find_child("Fuss_" + BEINE[k], true, false)
		b.a0 = b.unter.position
		b.b0 = b.fuss.position
		_beine.append(b)
	for i in 24:
		_fuellung.append(bild.find_child("Fuellung_%02d" % i, true, false))
	for k in 4:
		_muendung.append(bild.find_child("Muendung_%d" % (k + 1), true, false))
	for n: String in ["Ruessel_1", "Ruessel_2", "Ruessel_3"]:
		_ruessel.append(bild.find_child(n, true, false))
	_kopf = bild.find_child("Kopf", true, false)
	_tankzeiger = bild.find_child("Tankzeiger", true, false)
	_brenner = bild.find_child("kauf_nachbrenner", true, false)
	var l := SpotLight3D.new()
	l.light_color = Color("ffe2ad")
	l.light_energy = 3.5
	l.spot_range = 26.0
	l.spot_angle = 38.0
	l.rotation = Vector3(-0.5, PI, 0)
	l.position = Vector3(0, 0.5, 1.7)
	_kopf.add_child(l)
	_flamme = _flamme_bauen()
	(bild.find_child("Nachbrenner", true, false) as Node3D).add_child(_flamme)

static func _flamme_bauen() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 0.55
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-4, -4, -8), Vector3(8, 8, 10))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0.05, -1)
	m.spread = 9.0
	m.initial_velocity_min = 5.0
	m.initial_velocity_max = 8.5
	m.gravity = Vector3(0, 1.5, 0)
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.45
	m.scale_min = 0.7
	m.scale_max = 1.3
	var c := Curve.new()
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(0.2, 1.0))
	c.add_point(Vector2(1, 0.05))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 1.0, 0.72, 0.9))
	g.set_color(1, Color(0.25, 0.75, 0.2, 0.0))
	g.add_point(0.35, Color(0.55, 0.95, 0.35, 0.65))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	p.draw_pass_1 = q
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = Effekte._weich()
	p.material_override = s
	return p

# ---------- Aufstellen, rufen ----------

func _aufstellen(extra := 0.0) -> void:
	var neu := gesichert.is_empty()
	super(extra)
	_hoch_weich = ort.y
	for k in 4:
		_beine[k].ort = _heim_ort(k, 0.0)
		_beine[k].t = 1.0
	_haltung(H.KOMMT if neu else H.SCHLAEFT)

## E am Trichter ruft ihn: Er taucht dort aus dem Boden auf, schüttelt sich und verbeugt sich.
func rufbar(trichter: Vector3) -> bool:
	return da and not besetzt() and haltung in [H.SITZT, H.SCHLAEFT, H.STEHT] and Vector2(ort.x - trichter.x, ort.z - trichter.z).length() > RUFEN_AB

func rufen() -> void:
	_rufen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _rufen() -> void:
	if Spiel.bin_gastgeber() and da and not besetzt():
		_heim.rpc(randf_range(-0.2, 0.2))

func _haltung(h: H) -> void:
	haltung = h
	_uhr = 0.0
	match h:
		H.KOMMT:
			ap.play("erscheinen")
			ap.queue("verbeugen")
			ap.queue("ruhe")
			Klang.spiele("laeufer_huch", ort + Vector3.UP * 4.0, 0.8)
		H.SITZT: Nachlauf.spiele(ap, "sitzen", 0.35)
		H.SCHLAEFT: Nachlauf.spiele(ap, "schlafen", 0.6)
		H.SCHLOT:
			Nachlauf.spiele(ap, "sitzen", 0.25)
			Klang.spiele("laeufer_huch", ort + Vector3.UP * 5.0)
		H.GEPUSTET:
			Nachlauf.spiele(ap, "aufgeblasen", 0.1)
		_: Nachlauf.spiele(ap, "ruhe", 0.35)

@rpc("any_peer", "call_local", "reliable")
func _haltung_setzen(h: H, schlot: int) -> void:
	_auf = schlot
	if da and h != haltung:
		_haltung(h)

func _melden(h: H, schlot := -1) -> void:
	_haltung_setzen.rpc(h, schlot)

# ---------- Laufen ----------

func _fahren(dt: float) -> void:
	var s := welt.ich
	var st := s.steuerung
	_uhr += dt
	_schlot_pause = maxf(0.0, _schlot_pause - dt)
	if haltung in [H.KOMMT]:
		tempo = Vector3.ZERO
		if _uhr > 2.5:
			_melden(H.STEHT)
		return
	if haltung == H.SCHLOT:
		_auf_dem_schlot(dt)
		return
	if haltung == H.GEPUSTET:
		tempo.y -= 13.0 * dt
		ort += tempo * dt
		ort = _im_kessel(ort)
		var boden := _hoehe(ort)
		if ort.y <= boden:
			ort.y = boden
			tempo = Vector3(tempo.x, 0, tempo.z) * 0.4
			_stoss.rpc(ort, 9.0)
			_melden(H.STEHT)
		return
	if haltung != H.STEHT:
		_melden(H.STEHT)
	gier = lerp_angle(gier, s.gier, 1.0 - exp(-dt * DREHT)) if st.laufen.length() > 0.1 else gier
	var vorn := Vector3(-sin(s.gier), 0, -cos(s.gier))
	var rechts := Vector3(-vorn.z, 0, vorn.x)
	var wunsch := (vorn * st.laufen.y + rechts * st.laufen.x).limit_length(1.0) * float(zahlen()["tempo_m_s"])
	var flach := Vector3(tempo.x, 0, tempo.z).lerp(wunsch, 1.0 - exp(-dt * 2.6)) # schwer: braucht einen Moment
	var neu := _im_kessel(ort + flach * dt)
	# Schlote: Er steigt über alles, nur daran bleibt er stehen und setzt sich nach kurzem Drücken darauf
	var schlote := welt.schichtwelt.schlote
	var drueckt := -1
	for k in 5:
		var m := schlote.muendung[k]
		var d := Vector3(neu.x - m.x, 0, neu.z - m.z)
		if d.length() < 4.2:
			var n := d.normalized() if d.length() > 0.01 else Vector3.RIGHT
			neu = Vector3(m.x, neu.y, m.z) + n * 4.2
			if wunsch.length() > 3.0 and wunsch.normalized().dot(-n) > 0.75:
				drueckt = k
			flach -= n * minf(0.0, flach.dot(n))
	_drueckt = _drueckt + dt if drueckt >= 0 else 0.0
	if _drueckt > 0.35 and _schlot_pause <= 0.0 and schlote.korken & (1 << drueckt) == 0:
		_drueckt = 0.0
		_springt = 0.0
		_von = ort
		_melden(H.SCHLOT, drueckt)
		return
	tempo = Vector3(flach.x, 0, flach.z)
	neu.y = _hoehe(neu)
	ort = neu

var _von := Vector3.ZERO

func _im_kessel(p: Vector3) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	var weit := Gelaende.WAND - 3.6
	return p if r <= weit else Vector3(p.x / r * weit, p.y, p.z / r * weit)

## Hinsetzen, vollgepustet werden, überrascht schauen, abheben. Festsetzen kann er sich nicht.
func _auf_dem_schlot(dt: float) -> void:
	var schlote := welt.schichtwelt.schlote
	var m := schlote.muendung[_auf]
	_springt = minf(1.0, _springt + dt / 0.7)
	var ziel := m - Vector3.UP * 2.6
	ort = _von.lerp(ziel, smoothstep(0.0, 1.0, _springt)) + Vector3.UP * sin(_springt * PI) * 1.6
	tempo = Vector3.ZERO
	if _springt < 1.0:
		return
	if _uhr > 1.6 and schlote.seit_puff(_auf) < 2.0 or _uhr > AUF_SCHLOT_S:
		_schlot_pause = SCHLOT_PAUSE
		var hin := Vector3(-sin(welt.ich.gier), 0, -cos(welt.ich.gier))
		if hin.dot(-m) < 0.0 and Vector2(m.x, m.z).length() > 7.0: # nicht gegen die Wand
			hin = Vector3(-m.x, 0, -m.z).normalized()
		tempo = hin * 7.0 + Vector3.UP * 5.5
		_gepustet.rpc(_auf)
		_melden(H.GEPUSTET)

@rpc("any_peer", "call_local", "reliable")
func _gepustet(k: int) -> void:
	if k < 0 or k > 4:
		return
	Klang.spiele("laeufer_huch", ort + Vector3.UP * 5.0, 1.15)
	Klang.spiele("surf_hoch", welt.schichtwelt.schlote.muendung[k], 0.7)
	welt.effekte.zeigen("russ", welt.schichtwelt.schlote.muendung[k])
	welt.effekte.zeigen("staub", welt.schichtwelt.schlote.muendung[k])
	if mein_platz() >= 0:
		welt.ich.wackeln(0.8)

func _treiben(dt: float) -> void:
	_uhr += dt
	if haltung == H.KOMMT and _uhr > 2.5 + 1.2:
		_haltung(H.STEHT)
	elif haltung in [H.SCHLOT, H.GEPUSTET]: # der Fahrer ist mittendrin ausgestiegen
		tempo.y -= 13.0 * dt
		ort = _im_kessel(ort + tempo * dt)
		if ort.y <= _hoehe(ort):
			_haltung(H.STEHT)
	elif haltung == H.STEHT and _uhr > 2.2:
		_haltung(H.SITZT)
	elif haltung == H.SITZT and _uhr > 4.0:
		_haltung(H.SCHLAEFT)
	if not haltung in [H.SCHLOT, H.GEPUSTET]:
		super(dt)

func _frei(p: Vector3, luft := 0.4) -> bool:
	if Vector2(p.x, p.z).length() > Gelaende.WAND - 4.0:
		return false
	for m in welt.schichtwelt.schlote.muendung:
		if Vector2(p.x - m.x, p.z - m.z).length() < 4.6 + luft:
			return false
	for t in welt.schichtwelt.trichter.liste:
		if Vector2(p.x - t.x, p.z - t.z).length() < 5.1 + luft:
			return false
	return super(p, luft)

func _eingestiegen(platz: int) -> void:
	super(platz)
	Klang.spiele("laeufer_huch", ort + Vector3.UP * 6.0, 1.0, 0.7)
	if platz == 0:
		if haltung in [H.SITZT, H.SCHLAEFT]:
			_haltung(H.STEHT)
		if mein_platz() == 0:
			welt.ich.werkzeug_waehlen(1)

func nah(p: Vector3) -> bool:
	return da and mein_platz() < 0 and haltung != H.KOMMT and Vector2(p.x - ort.x, p.z - ort.z).length() < NAH + 1.2 and p.y < ort.y + 9.0 and sitze.has(0) and _strudel <= 0.0

# ---------- Beine ----------

func _heim_ort(k: int, voraus: float) -> Vector3:
	var p: Vector3 = ort + Basis(Vector3.UP, gier) * HEIM[k] + Vector3(tempo.x, 0, tempo.z) * voraus
	var r := Vector2(p.x, p.z).length()
	if r > FUSS_WEIT: # vor der Wand zieht er die Beine an, sonst stünde ein Fuß hoch oben in den Falten
		p = Vector3(p.x / r * FUSS_WEIT, p.y, p.z / r * FUSS_WEIT)
	p.y = _hoehe(p)
	return p

func _bewegt(dt: float) -> void:
	var flott := Vector2(tempo.x, tempo.z).length()
	var laeuft := haltung == H.STEHT
	if laeuft:
		var weit := (float(zahlen()["schritt_m"]) * 0.5 + flott * 0.13)
		var in_der_luft := 0
		for b in _beine:
			in_der_luft += int(b.t < 1.0)
		# welches Bein ist am weitesten zurück? Es hebt ab, sein Gegenüber darf mit
		var best := -1
		var am_weitesten := weit
		for k in 4:
			var b := _beine[k]
			if b.t >= 1.0:
				var d := Vector2(b.ort.x - _heim_ort(k, 0.0).x, b.ort.z - _heim_ort(k, 0.0).z).length()
				if d > am_weitesten:
					am_weitesten = d
					best = k
		if best >= 0 and (in_der_luft == 0 or in_der_luft == 1 and _beine[best ^ 1].t < 0.75 or am_weitesten > weit * 1.9):
			var b := _beine[best]
			b.t = 0.0
			b.dauer = clampf(0.62 - flott * 0.045, 0.24, 0.62)
			b.von = b.ort
	var h := 0.0
	for k in 4:
		var b := _beine[k]
		if not laeuft:
			b.ort = _heim_ort(k, 0.0)
			b.t = 1.0
		elif b.t < 1.0:
			var war := b.t
			b.t = minf(1.0, b.t + dt / b.dauer)
			b.nach = _heim_ort(k, 0.22 * b.dauer + 0.16)
			var f := smoothstep(0.0, 1.0, b.t)
			b.ort = b.von.lerp(b.nach, f) + Vector3.UP * sin(PI * pow(b.t, 0.8)) * (0.9 + 0.06 * flott)
			if war < 1.0 and b.t >= 1.0:
				_aufgesetzt(k, flott)
		h += b.ort.y if b.t >= 1.0 else lerpf(b.von.y, b.nach.y, b.t)
	h /= 4.0
	_hoch_weich = lerpf(_hoch_weich, h if laeuft else ort.y, 1.0 - exp(-dt * (7.0 if laeuft else 20.0)))
	var quer := Vector3(cos(gier), 0, -sin(gier))
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	var steigung := (_beine[0].ort.y + _beine[2].ort.y - _beine[1].ort.y - _beine[3].ort.y) * 0.5 / 5.3
	var seite := (_beine[1].ort.y + _beine[2].ort.y - _beine[0].ort.y - _beine[3].ort.y) * 0.5 / 5.5
	_neigt = _neigt.lerp(Vector2(clampf(steigung, -0.2, 0.2), clampf(seite, -0.2, 0.2)) * 0.5 if laeuft else Vector2.ZERO, 1.0 - exp(-dt * 4.0))
	neigung = Basis(quer, _neigt.x - tempo.dot(vorn) * 0.006) * Basis(vorn, _neigt.y) * Basis(Vector3.UP, gier)
	var weg := welt.ich.ort.distance_to(ort)
	Klang.schleife("laeufer_motor", (0.45 + 0.4 * clampf(flott / 8.0, 0.0, 1.0)) * clampf(1.0 - weg / 30.0, 0.0, 1.0) if besetzt() else 0.0, 0.85 + flott * 0.03)
	var fahrer: Spieler = welt.spieler.get(sitze[0])
	var saugt := fahrer != null and (fahrer.saugen.an if fahrer.lokal else fahrer.figur.arbeitet)
	if haltung == H.STEHT and ap.current_animation in ["ruhe", "saugen", ""]:
		var soll := "saugen" if saugt else "ruhe"
		if ap.current_animation != soll:
			Nachlauf.spiele(ap, soll, 0.4)
	_brenner.visible = Spiel.frei("nachbrenner")
	_flamme.emitting = saugt and _brenner.visible and (not fahrer.lokal or fahrer.saugen.brennt())
	if fahrer and fahrer.lokal:
		var voll := ceili(fahrer.saugen.fuellung() * _fuellung.size() - 0.01)
		if voll != _zeigt:
			_zeigt = voll
			for i in _fuellung.size():
				_fuellung[i].visible = i < voll
		_zeiger_stellen(fahrer.saugen.fuellung(), dt)
	if haltung == H.SCHLAEFT and randf() < dt * 0.12 and weg < 16.0:
		Klang.spiele("laeufer_huch", ort + Vector3.UP * 3.0, 0.45, 0.25) # schnarcht

func _aufgesetzt(k: int, flott: float) -> void:
	var o := _beine[k].ort
	schritte += 1
	_koerper.stoss(Vector3(0, -1.5 - flott * 0.12, 0))
	Klang.spiele("laeufer_schritt", o, randf_range(0.94, 1.06), 0.55 + flott * 0.05)
	welt.effekte.zeigen("russ", o + Vector3.UP * 0.1)
	(welt.schichtwelt.brocken as Platten).stampfen(o, float(zahlen()["stampf_radius_m"]))
	welt.fusselfeld.stossen(o, float(zahlen()["stampf_radius_m"]), Vector3.UP * 3.2)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 14.0, 0.0, 1.0)
	welt.ich.wackeln(0.1 if mein_platz() >= 0 else 0.4 * nah)

func _zeigen(platz: int, dt: float) -> void:
	var v := welt.gelaende.versatz(ort.x, ort.z)
	var f := _koerper.schritt(dt)
	Nachlauf.weiter(ap, dt)
	var hoehe := _hoch_weich if haltung == H.STEHT else ort.y
	bild.transform = Transform3D(neigung * Basis(Vector3.UP, PI), Vector3(ort.x, hoehe + v + f.y * 0.12, ort.z))
	_ik = move_toward(_ik, 1.0 if haltung == H.STEHT else 0.0, dt * 4.0)
	if _ik > 0.0:
		for k in 4:
			_bein_stellen(_beine[k], v)
	_ruessel_lenken()
	if platz >= 0:
		var ich := welt.ich
		ich.sitzt = true
		ich.tempo = Vector3.ZERO
		ich.am_boden = true
		ich.ort = _sitzorte[platz].global_position - Vector3.UP * (v + SITZT_TIEF)
		ich.ansicht.visible = platz > 0 or ich.werkzeug != "sauger"
	_gier_alt = gier

## Zwei Glieder: Knie nach außen und oben, der Fuß bleibt genau auf seinem Fleck.
func _bein_stellen(b: Bein, v: float) -> void:
	var h := b.huefte.global_position
	var z := b.ort + Vector3.UP * (v + KNOECHEL)
	var d := z - h
	var l := clampf(d.length(), L2 - L1 + 0.05, L1 + L2 - 0.05)
	var dn := d.normalized()
	var aussen := (b.huefte.global_basis * Vector3(b.a0.x, 0.6, b.a0.z)).normalized()
	aussen = (aussen - dn * aussen.dot(dn)).normalized()
	var x := (L1 * L1 - L2 * L2 + l * l) / (2.0 * l)
	var knie := h + dn * x + aussen * sqrt(maxf(0.0, L1 * L1 - x * x))
	var ruhe := b.huefte.global_basis.orthonormalized()
	var o := Basis(Quaternion((ruhe * b.a0).normalized(), (knie - h).normalized())) * ruhe
	var u := Basis(Quaternion((o * b.b0).normalized(), (z - knie).normalized())) * o
	var alt_o := b.ober.global_basis.orthonormalized()
	var alt_u := b.unter.global_basis.orthonormalized()
	b.ober.global_basis = alt_o.slerp(o.orthonormalized(), _ik)
	b.unter.global_basis = alt_u.slerp(u.orthonormalized(), _ik)
	b.fuss.global_basis = b.fuss.global_basis.orthonormalized().slerp(Basis(Vector3.UP, gier + PI), _ik)

## Der Zeiger am Lenkrad folgt dem Tank und federt dabei ein wenig nach.
func _zeiger_stellen(fuellung: float, dt: float) -> void:
	var rest := minf(dt, 0.1)
	while rest > 0.0: # in kleinen Schritten, damit er auch bei wenigen Bildern ruhig bleibt
		var h := minf(rest, 0.01)
		_tankschwung += ((clampf(fuellung, 0.0, 1.0) - _tankstand) * 90.0 - _tankschwung * 9.0) * h
		_tankstand += _tankschwung * h
		rest -= h
	_tankzeiger.basis = Basis(ZEIGER_ACHSE, -ZEIGER_WEG * clampf(_tankstand, -0.03, 1.04))

## Der große Rüssel zeigt dorthin, wo der Fahrer hinschaut.
func _ruessel_lenken() -> void:
	var s: Spieler = welt.spieler.get(sitze[0])
	if s == null:
		return
	var seite := clampf(angle_difference(gier, s.gier), -0.9, 0.9)
	var hoch := clampf(s.nick + 0.55, -0.5, 0.7)
	_ruessel[0].rotation.y += seite * 0.55
	_ruessel[1].rotation.y += seite * 0.3
	_ruessel[2].rotation.x -= hoch * 0.6
	_kopf.rotation.y += seite * 0.35

## Woher der Sog dieses Fahrgasts kommt, in Ruhehöhe
func quelle(id: int) -> Dictionary:
	var k := sitze.find(id)
	var s: Spieler = welt.spieler.get(id)
	var o := _muendung[k].global_position - Vector3.UP * welt.gelaende.versatz(ort.x, ort.z)
	var hin := Vector3.DOWN
	if s: # dorthin, wo sein Blick den Boden trifft
		var b := s.blick()
		var h := s.auge().y - welt.gelaende.hoehe(ort.x, ort.z)
		var ziel := s.auge() + b * (h / maxf(-b.y, 0.25))
		hin = (ziel - o).normalized()
	return {"ort": o, "richtung": hin, "weite": Spiel.wert("saug_reichweite") * (1.25 if k == 0 else 1.0), "cos": cos(deg_to_rad(60.0 if k == 0 else 42.0))}

func auswurf() -> Vector3:
	return (bild.find_child("Auswurf", true, false) as Node3D).global_position - Vector3.UP * welt.gelaende.versatz(ort.x, ort.z)

func raus(wer: int) -> void:
	var dabei := sitze.has(wer)
	super(wer)
	if dabei:
		_uhr = 0.0
		_koerper.stoss(Vector3(0, 2.0, 0)) # wackelt, dann setzt er sich
		if wer == welt.ich.id:
			welt.ich.schleudern(Vector3(cos(gier) * 4.0, 2.0, -sin(gier) * 4.0))

func _exit_tree() -> void:
	Klang.schleife("laeufer_motor", 0.0)
