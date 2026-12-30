class_name Discokugeln
extends Node3D
## Alle Discokugeln, die im Moor hängen oder als Discolaser über einem Kopf schweben, und die Wolken der Glitzerbomben.
## Die Lichtpunkte rechnet jeder selbst aus Ort und Drehung. Die Arbeit bucht der Gastgeber: Kraft geteilt durch die Klumpen im Licht.

const TICK_S := 0.2                   # so oft bucht der Gastgeber
const TROCKNET_S := 0.1
const FLECK_M := 1.3
const FLECK_MENGE := 0.012            # so viel trockener wird der Boden je Treffer
const LICHT_HAELT_S := 0.4            # so lange gilt eine Meldung "ich leuchte sie an"
const DREHT_JE_S := 0.55
const UMHAENGEN_S := 60.0             # so lange ohne Klumpen im Licht, dann rückt sie weiter
const FLUG_S := 0.55
const ZEIGT_WEITER := 2.3             # so viel weiter sieht man die Lichtpunkte, als sie trocknen
const HELL := 2.4                     # Leuchtkraft eines Lichtpunkts
const FLECK_BREIT := 1.5
const FLECKEN := 72                   # höchstens so viele werden gezeichnet
const BUNT := [Color(1.0, 0.45, 0.8), Color(0.5, 0.85, 1.0), Color(1.0, 0.85, 0.45), Color(0.75, 0.6, 1.0), Color(0.6, 1.0, 0.8)]
const OESE_HOCH := 1.53                # so weit liegt die Öse über der Mitte der Kugel, dort ist der Ursprung des Modells
const WOLKE_BLUEHT_S := 1.1
const PLATZT_S := 0.6
const LASER_HOCH := 3.1               # so weit schwebt der Discolaser über den Füßen
const LASER_NEBENHER := 0.5           # wer dabei etwas anderes in der Hand hält, behält die halbe Kraft

class Kugel:
	var wer := 1
	var laser := false
	var ort := Vector3.ZERO           # Mitte, in Ruhe
	var von := Vector3.ZERO
	var haken: Array[Vector3] = []
	var dreht := 0.0                  # Restsekunden
	var licht := 0.0                  # Restzeit "angestrahlt"
	var mal := 1.0                    # Zuschlag, wenn sie im Takt angestrahlt wurde
	var winkel := 0.0
	var alter := 0.0
	var leer := 0.0                   # so lange war kein Klumpen in ihrem Licht
	var hell := 0.0
	var trocknet := 0.0
	var bild: Node3D
	var lampe: OmniLight3D
	var seile: Array[Seil] = []

class Wolke:
	var ort := Vector3.ZERO
	var tempo := Vector3.ZERO
	var rest := -1.0                  # unter 0 = fliegt noch
	var bild: Node3D
	var nebel: MeshInstance3D
	var alter := 0.0

var welt: Welt
var karte: Trockenkarte
var liste: Dictionary = {}            # Spieler -> Kugel
var wolken: Array[Wolke] = []
var gedreht_s := 0.0                  # nur zum Messen: Sekunden mit und ohne Drehung
var gestanden_s := 0.0
var _tick := 0.0
var _flecken: Array[Decal] = []
var _nr := 0
var _nr_alt := 0
var _strahlen := PackedVector4Array()  # was die nächste Kugel gerade trifft, für die Lichtstrahlen in den Wolken
var _strahl_kugel: Kugel
var _strahlt := false

func aufbauen(w: Welt, t: Trockenkarte) -> void:
	welt = w
	karte = t
	name = "Discokugeln"
	for k in FLECKEN:
		var d := fleck(FLECK_BREIT)
		add_child(d)
		_flecken.append(d)

## Ein Lichtpunkt: ein Aufkleber aus Licht, der sich an Boden, Klumpen und Wand schmiegt
static func fleck(breit: float) -> Decal:
	var d := Decal.new()
	d.texture_emission = fleckbild()
	d.albedo_mix = 0.0
	d.size = Vector3(breit, 3.0, breit)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.visible = false
	return d

static func fleck_legen(f: Decal, o: Vector3, n: Vector3, d: Vector3, breit: float, nr: int, hell: float) -> void:
	var seite := n.cross(d).normalized() if absf(n.dot(d)) < 0.99 else Vector3.RIGHT
	f.transform = Transform3D(Basis(seite, n, seite.cross(n)), o)
	f.size.x = breit
	f.size.z = breit * clampf(1.0 / maxf(0.35, absf(n.dot(d))), 1.0, 2.2)
	f.modulate = BUNT[nr % BUNT.size()]
	f.emission_energy = hell
	f.visible = true

static var _fleckbild: GradientTexture2D

## Weicher runder Lichtpunkt auf Schwarz. Ein Aufkleber aus Licht schmiegt sich an Boden, Klumpen und Wand.
static func fleckbild() -> GradientTexture2D:
	if _fleckbild == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 0.85, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(0.75, 0.75, 0.75), Color(0.12, 0.12, 0.12), Color.BLACK])
		_fleckbild = GradientTexture2D.new()
		_fleckbild.gradient = g
		_fleckbild.width = 128
		_fleckbild.height = 128
		_fleckbild.fill = GradientTexture2D.FILL_RADIAL
		_fleckbild.fill_from = Vector2(0.5, 0.5)
		_fleckbild.fill_to = Vector2(1.0, 0.5)
	return _fleckbild

static var _fleck: StandardMaterial3D

static func fleckstoff() -> StandardMaterial3D:
	if _fleck == null:
		_fleck = StandardMaterial3D.new()
		_fleck.albedo_texture = Effekte._weich()
		_fleck.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fleck.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fleck.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_fleck.vertex_color_use_as_albedo = true
		_fleck.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _fleck

func zahlen() -> Dictionary:
	return Glitzermoor.zahlen(Spiel.bal)["kugel"]

# ---------- Aufhängen, holen, anstoßen ----------

func haengen(wer: int, von: Vector3, ort: Vector3, sofort := false) -> void:
	var k: Kugel = liste.get(wer)
	if k == null or k.laser:
		wegnehmen(wer)
		k = _neu(wer, false)
	k.von = von
	k.ort = ort
	k.alter = FLUG_S if sofort else 0.0
	k.leer = 0.0
	k.haken = haken_suchen(ort)
	if k.seile.is_empty():
		for q in 2:
			var s := Seil.new()
			k.seile.append(s)
			add_child(s)
	for q in 2:
		k.seile[q].visible = false
	if not sofort:
		Klang.spiele("kugel_wurf", von)

## Sie hängt an einem Seil quer durch den Nabel, an zwei alten Bühnenhaken in den Falten.
static func haken_zu(ort: Vector3) -> Array[Vector3]:
	var d := Vector3(ort.x, 0, ort.z).normalized() if Vector2(ort.x, ort.z).length() > 0.5 else Vector3.RIGHT
	var aus: Array[Vector3] = []
	for s: float in [1.0, -1.0]:
		var p := d * s * 17.0 + Vector3.UP * (ort.y + 3.6)
		aus.append(d * s * minf(17.8, Look.wandradius(p)) + Vector3.UP * p.y)
	return aus

## Zwei der alten Haken in der Wand, die sich ungefähr gegenüberliegen und über der Kugel hängen
func haken_suchen(ort: Vector3) -> Array[Vector3]:
	var best := INF
	var aus := haken_zu(ort)
	var alle: Array[Vector3] = []
	for h: Node3D in welt.schichtwelt.raum.find_children("Haken_*", "Node3D", true, false):
		var o := h.find_child("Oese", true, false) as Node3D
		if o and h.is_inside_tree() and o.global_position.y > ort.y + 1.5 and o.global_position.y < ort.y + 16.0:
			alle.append(o.global_position)
	for a in alle:
		for b in alle:
			if a.x < b.x and Vector2(a.x, a.z).normalized().dot(Vector2(b.x, b.z).normalized()) < -0.55:
				var weit := a.distance_to(ort) + b.distance_to(ort) + absf(a.y - b.y)
				if weit < best:
					best = weit
					aus = [a, b]
	return aus

func _neu(wer: int, laser: bool) -> Kugel:
	var k := Kugel.new()
	k.wer = wer
	k.laser = laser
	k.bild = Modelle.laden("discolaser_welt" if laser else "discokugel_welt")
	add_child(k.bild)
	k.lampe = OmniLight3D.new()
	k.lampe.light_color = Color("ffd9f2")
	k.lampe.omni_range = 13.0
	k.lampe.omni_attenuation = 1.2
	k.lampe.light_energy = 0.0
	k.lampe.light_specular = 0.6
	k.bild.add_child(k.lampe)
	k.lampe.position.y = 0.0 if laser else -OESE_HOCH
	if laser:
		_spielen(k.bild, "an", "ruhe")
	liste[wer] = k
	return k

static func _spielen(bild: Node3D, was: String, danach := "") -> void:
	var ap := bild.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(was):
		ap.play(was)
		if danach != "" and ap.has_animation(danach):
			ap.get_animation(danach).loop_mode = Animation.LOOP_LINEAR
			ap.queue(danach)

func wegnehmen(wer: int) -> void:
	if not liste.has(wer):
		return
	var k: Kugel = liste[wer]
	k.bild.queue_free()
	for s in k.seile:
		s.queue_free()
	liste.erase(wer)

func anstossen(wer: int) -> void:
	if liste.has(wer):
		var k: Kugel = liste[wer]
		if k.dreht < float(zahlen()["dreht_s"]) - 2.0:
			Klang.spiele("kugel_ding", k.ort, 1.4, 0.6)
		k.dreht = float(zahlen()["dreht_s"])

func anleuchten(wer: int, mal: float) -> void:
	if liste.has(wer):
		var k: Kugel = liste[wer]
		k.licht = LICHT_HAELT_S
		k.mal = mal
		k.dreht = float(zahlen()["dreht_s"])

## Welche Kugel steht im Blick, höchstens so weit weg? 0 = keine
func im_blick(auge: Vector3, blick: Vector3, weite := 40.0) -> int:
	var best := 0.16
	var aus := 0
	for wer: int in liste:
		var k: Kugel = liste[wer]
		var d := k.ort - auge
		if k.laser or k.alter < FLUG_S or d.length() > weite:
			continue
		var daneben := d.angle_to(blick) - atan(1.2 / maxf(1.0, d.length()))
		if daneben < best:
			best = daneben
			aus = wer
	return aus

## Fliegt ein Schuss an einer Kugel vorbei? Dann dreht sie sich.
func schuss(von: Vector3, tempo: Vector3) -> int:
	for wer: int in liste:
		var k: Kugel = liste[wer]
		var d := k.ort - von
		if not k.laser and d.dot(tempo) > 0.0 and (d - tempo.normalized() * d.dot(tempo.normalized())).length() < 2.2:
			return wer
	return 0

# ---------- Glitzerbombe ----------

func bombe(von: Vector3, tempo: Vector3) -> void:
	var w := Wolke.new()
	w.ort = von
	w.tempo = tempo
	w.bild = Modelle.laden("glitzerbombe")
	add_child(w.bild)
	wolken.append(w)
	Klang.spiele("werfen", von)

func _bomben(dt: float) -> void:
	for w: Wolke in wolken.duplicate():
		if w.rest < 0.0:
			w.tempo.y -= 14.0 * dt
			w.ort = welt.gelaende.wand_weg(w.ort + w.tempo * dt, 0.3)
			w.bild.position = w.ort
			w.bild.rotate_x(dt * 7.0)
			if w.ort.y <= welt.standhoehe(w.ort.x, w.ort.z) + 0.2 or welt.schichtwelt.brocken.im_weg(w.ort, 0.2):
				_platzen(w)
			continue
		w.rest -= dt
		w.alter += dt
		if w.bild and w.alter > PLATZT_S:
			w.bild.queue_free()
			w.bild = null
		w.nebel.position = w.ort + Vector3.UP * welt.gelaende.luft
		w.nebel.set_instance_shader_parameter("wuchs", ease(minf(1.0, w.alter / WOLKE_BLUEHT_S), 0.35))
		w.nebel.set_instance_shader_parameter("dicht", smoothstep(0.0, 2.5, w.rest))
		if w.rest <= 0.0:
			w.nebel.queue_free()
			if w.bild:
				w.bild.queue_free()
			wolken.erase(w)

func _platzen(w: Wolke) -> void:
	w.rest = float(Glitzermoor.zahlen(Spiel.bal)["bombe"]["lebt_s"])
	_spielen(w.bild, "platzen")
	Klang.spiele("bombe_platzt", w.ort)
	welt.effekte.zeigen("glitzer", w.ort + Vector3.UP)
	welt.fusselfeld.stossen(w.ort, 4.0, Vector3.UP * 7.0)
	w.ort.y += 3.0
	w.nebel = Look.glitzerwolke_bauen(self, w.ort, Vector3.ONE * float(Glitzermoor.zahlen(Spiel.bal)["bombe"]["wolke_m"]) * 0.85, 1.0, 0.0)

## Schwebender Glitzer für den Bühnennebel
static func wolkenbild(radius: float, anzahl := 160) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = anzahl
	p.lifetime = 2.4
	p.preprocess = 0.4
	p.visibility_aabb = AABB(Vector3.ONE * -radius * 2.0, Vector3.ONE * radius * 4.0)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = radius
	m.gravity = Vector3(0, -0.25, 0)
	m.initial_velocity_max = 0.5
	m.spread = 180.0
	m.scale_min = 0.5
	m.scale_max = 1.4
	m.color_initial_ramp = Effekte._bunt()
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.12
	var s := StandardMaterial3D.new()
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.vertex_color_use_as_albedo = true
	s.albedo_color = Color(1.6, 1.5, 1.8)
	q.material = s
	p.draw_pass_1 = q
	return p

func in_wolke(o: Vector3, weit: float) -> bool:
	for w in wolken:
		if w.rest > 0.0 and w.ort.distance_to(o) < weit + float(Glitzermoor.zahlen(Spiel.bal)["bombe"]["wolke_m"]) * 0.5:
			return true
	return false

# ---------- Jedes Bild ----------

func reichweite(k: Kugel) -> float:
	return Glitzermoor.reichweite(Spiel.bal, in_wolke(k.ort, float(zahlen()["reichweite_m"])))

## Anteil der Kraft, mit dem diese Kugel gerade arbeitet
func anteil(k: Kugel) -> float:
	if k.alter < FLUG_S:
		return 0.0
	if k.laser:
		var s: Spieler = welt.spieler.get(k.wer)
		return Glitzermoor.laser_kraft(Spiel.bal) * (1.0 if s and s.werkzeug == "discolaser" else LASER_NEBENHER)
	return Glitzermoor.kugel_kraft(Spiel.bal, k.dreht, k.licht > 0.0) * (k.mal if k.licht > 0.0 else 1.0)

func _process(dt: float) -> void:
	_laser_pruefen()
	_bomben(dt)
	_nr = 0
	_strahlen.clear()
	_strahl_kugel = _naechste_kugel()
	for wer: int in liste.keys():
		if not welt.spieler.has(wer):
			wegnehmen(wer)
			continue
		_bewegen(liste[wer], dt)
	for i in range(_nr, _nr_alt):
		_flecken[i].visible = false
	_nr_alt = _nr
	if _strahlen.size() > 0 or _strahlt:
		_strahlt = _strahlen.size() > 0
		Look.glitzerstrahlen(_strahl_kugel.ort if _strahl_kugel else Vector3.ZERO, _strahlen)
	_tick += dt
	if _tick >= TICK_S:
		if Spiel.bin_gastgeber():
			for k: Kugel in liste.values():
				_arbeiten(k, _tick)
		_tick = 0.0

## Nur in Wolken und im Glitzerregen sieht man die Strahlen selbst, und nur die der nächsten Kugel.
func _naechste_kugel() -> Kugel:
	var best := INF
	var aus: Kugel = null
	if wolken.any(func(w: Wolke) -> bool: return w.rest > 0.0) or welt.schichtwelt.moor and welt.schichtwelt.moor.ereignisse.glitzert():
		for k: Kugel in liste.values():
			if k.hell > 0.02 and k.ort.distance_squared_to(welt.ich.ort) < best:
				best = k.ort.distance_squared_to(welt.ich.ort)
				aus = k
	return aus

## Wer den Discolaser zur Hand nimmt, trägt die Kugel ab jetzt über dem Kopf.
func _laser_pruefen() -> void:
	for wer: int in welt.spieler:
		var s: Spieler = welt.spieler[wer]
		var k: Kugel = liste.get(wer)
		if s.werkzeug == "discolaser" and s.im_nabel() and (k == null or not k.laser):
			wegnehmen(wer)
			k = _neu(wer, true)
			k.alter = FLUG_S
			k.ort = s.ort + Vector3.UP * LASER_HOCH
		elif k and k.laser and not s.im_nabel():
			wegnehmen(wer)

func _bewegen(k: Kugel, dt: float) -> void:
	var war := k.alter
	k.alter += dt
	k.licht = maxf(0.0, k.licht - dt)
	var an := anteil(k)
	if an > 0.0:
		k.winkel += DREHT_JE_S * dt * (1.6 if k.laser else 1.0)
		k.dreht = maxf(0.0, k.dreht - dt)
	if k.wer == welt.ich.id:
		gedreht_s += dt if an > 0.0 else 0.0
		gestanden_s += dt if an <= 0.0 else 0.0
	k.hell = move_toward(k.hell, minf(an, 1.4), dt * 2.5)
	if k.laser:
		var s: Spieler = welt.spieler[k.wer]
		k.ort = k.ort.lerp(s.ort + Vector3.UP * (LASER_HOCH + 0.12 * sin(k.alter * 1.9)), minf(1.0, dt * 9.0))
	var o := k.ort
	if k.alter < FLUG_S:
		var f := k.alter / FLUG_S
		o = k.von.lerp(k.ort, f) + Vector3.UP * 1.6 * sin(f * PI)
		k.bild.scale = Vector3.ONE * lerpf(0.25, 0.5, f)
	elif war < FLUG_S:
		Klang.spiele("kugel_haengt", k.ort)
		Klang.spiele("kugel_klappt", k.ort)
		_spielen(k.bild, "aufklappen")
		for q in k.seile.size():
			k.seile[q].visible = true
	else:
		k.bild.scale = Vector3.ONE * (0.42 if k.laser else lerpf(0.5, 1.0, smoothstep(0.0, 0.4, k.alter - FLUG_S)))
	k.bild.position = o + Vector3.UP * (welt.gelaende.luft + (0.0 if k.laser else OESE_HOCH * k.bild.scale.y))
	k.bild.rotation = Vector3(0, k.winkel, 0)
	k.lampe.light_energy = (1.0 if k.laser else 2.6) * k.hell # der Laser schwebt gleich über den Handschuhen
	for q in k.seile.size():
		if k.seile[q].visible:
			k.seile[q].spannen(k.haken[q], o + Vector3.UP * OESE_HOCH * k.bild.scale.y, 0.45, dt)
	if k.hell > 0.02:
		_leuchten(k, dt)

## Die Lichtpunkte wandern über Boden, Klumpen und Wand. Wo sie den Boden treffen, trocknet er.
func _leuchten(k: Kugel, dt: float) -> void:
	var anzahl := int(Glitzermoor.zahlen(Spiel.bal)["umbau"]["strahlen"] if k.laser else zahlen()["strahlen"])
	var malen := mini(anzahl * 2, FLECKEN / maxi(1, liste.size())) # doppelt so viele Lichtpunkte wie Strahlen, sonst sieht man zu wenige
	k.trocknet += dt
	var jetzt := k.trocknet >= TROCKNET_S
	var weit := reichweite(k)
	var klumpen := (welt.schichtwelt.brocken as Moorklumpen).im_kreis(k.ort, weit * ZEIGT_WEITER) if malen > 0 else PackedInt32Array()
	for i in malen:
		var d := Glitzermoor.strahl(i, malen, k.winkel)
		var t := _treffer(k.ort, d, weit * ZEIGT_WEITER, klumpen)
		if t.is_empty():
			continue
		var o: Vector3 = t[0]
		if jetzt and t[2] and o.distance_to(k.ort) < weit:
			karte.trocknen(o.x, o.z, FLECK_M, FLECK_MENGE * minf(1.0, k.hell) * k.trocknet / TROCKNET_S * 24.0 / malen)
		if k == _strahl_kugel and _strahlen.size() < 24 and i % maxi(1, malen / 24) == 0:
			_strahlen.append(Vector4(o.x, o.y, o.z, minf(1.0, k.hell)))
		if _nr < FLECKEN:
			fleck_legen(_flecken[_nr], o + Vector3.UP * welt.gelaende.versatz(o.x, o.z), t[1], d, clampf(o.distance_to(k.ort) * 0.17, 0.4, FLECK_BREIT), i, HELL * minf(1.2, k.hell))
			_nr += 1
	if jetzt:
		k.trocknet = 0.0

## [Ort, Normale, Boden?] oder leer, wenn der Strahl nichts erreicht
func _treffer(von: Vector3, d: Vector3, weit: float, klumpen: PackedInt32Array) -> Array:
	var s := weit
	var aus := []
	var br := welt.schichtwelt.brocken as Moorklumpen
	for k in klumpen:
		var w := br.getroffen(k, von, d)
		if w < s:
			s = w
			aus = [von + d * s, br.aussen(k, von + d * s), false]
	if d.y < -0.05: # Boden: erst grob bis zur mittleren Höhe, dann zweimal nachgemessen
		var m := welt.schichtwelt.masse
		var q := (von.y + welt.schichtwelt.thema.tiefe - 4.0) / -d.y
		for n in 2:
			var p := von + d * minf(q, weit)
			q = (von.y - m.hoehe(clampf(p.x, -19, 19), clampf(p.z, -19, 19))) / -d.y
		var p := von + d * q
		if q < s and Masse.liegt_drin(p.x, p.z):
			return [p, Vector3.UP, true]
	if aus.is_empty(): # Wand
		var a := d.x * d.x + d.z * d.z
		var b := von.x * d.x + von.z * d.z
		var c := von.x * von.x + von.z * von.z - 17.3 * 17.3
		var w := (-b + sqrt(maxf(0.0, b * b - a * c))) / maxf(a, 0.0001)
		if w < s:
			var p := von + d * w
			return [p, Vector3(-p.x, 0, -p.z).normalized(), false]
	return aus

## Nur beim Gastgeber
func _arbeiten(k: Kugel, zeit: float) -> void:
	var an := anteil(k)
	if an <= 0.0 or Spiel.stand.unten_offen():
		return
	var br := welt.schichtwelt.brocken as Moorklumpen
	var im_licht := br.im_licht(k.ort, reichweite(k))
	var kraft := kraft_von(k.wer)
	var teile := Glitzermoor.licht_teilen(kraft * an * zeit, im_licht, br.naechster(k.ort))
	for q: int in teile:
		br.arbeiten(q, teile[q], kraft, k.ort)
	k.leer = k.leer + zeit if im_licht.is_empty() else 0.0
	if k.leer > UMHAENGEN_S and not k.laser:
		var n := br.naechster(k.ort)
		if n >= 0:
			k.leer = 0.0
			var o := br.ort(n)
			welt.schichtwelt.moor.umhaengen(k.wer, platz(o + Vector3.UP * 7.0))

func kraft_von(wer: int) -> float:
	return float(Spiel.werte(Spiel.profil_von(wer))["loesekraft"]) * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

## Wo eine Kugel hängen darf: nicht zu nah an der Wand, hoch genug zum Leuchten, tief genug zum Anschauen
func platz(o: Vector3) -> Vector3:
	var flach := Vector2(o.x, o.z).limit_length(13.5)
	var h := welt.gelaende.hoehe(flach.x, flach.y)
	return Vector3(flach.x, clampf(o.y, h + 5.0, h + 9.5), flach.y)

func packen() -> Array:
	var aus := []
	for wer: int in liste:
		var k: Kugel = liste[wer]
		if not k.laser:
			aus.append([Spiel.profil_von(wer), snappedf(k.ort.x, 0.01), snappedf(k.ort.y, 0.01), snappedf(k.ort.z, 0.01)])
	return aus
