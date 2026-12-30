class_name Strassenfest
extends Node3D
## Das Ende der Milbenstadt: Alle Laternen an, die Königin erscheint, eine Polonaise sammelt acht Gruppen ein.
## Dann tragen die Milben den Brunnen beiseite, darunter liegt die Kellerluke. Schlüssel hinein, alle drehen. "Bitte lüften."

enum P {WARTET, TANZ, BALKON, SCHLUESSEL, DREHEN, AUF, VORBEI}

const GRUND := -98.0
const GRUPPEN := 8
const NAH_M := 2.4                    # so nah vorbeitanzen reicht
const BALKON := Vector3(0, GRUND, -5.4)
const BALKON_NAH := 5.6
const BRUNNEN_HIN := Vector3(-4.7, 0, -0.6) # dorthin tragen sie den Brunnen
const TRAGEN_S := 5.5
const DREHEN_S := 3.2
const AUF_AB := 1.7                   # Sekunden Stille zwischen dem letzten Knarzen und dem Knall
const LOCH := 2.1

var welt: Welt
var phase := P.WARTET
var uhr := 0.0
var maske := 0                        # welche Gruppen schon tanzen
var orte: Array[Vector3] = []
var dreh := 0.0                       # 0 bis 1
var von_selbst := false
var _dreher: Dictionary = {}
var _koenigin: Node3D
var _ap: AnimationPlayer
var _luke: Node3D
var _luke_ap: AnimationPlayer
var _schluessel: Node3D
var _spruch: Zettel
var _senden := 0.0
var _huete: MultiMesh
var _flug: Array = []
var _konfetti := 0.0
var _boe: GPUParticles3D

func aufbauen(w: Welt, gesichert: Dictionary) -> void:
	welt = w
	name = "Strassenfest"
	if Spiel.stand.unten_offen():
		_schon_offen.call_deferred()
	elif int(gesichert.get("phase", 0)) > P.WARTET:
		maske = int(gesichert.get("maske", 0))
		_wieder.call_deferred(mini(int(gesichert["phase"]), P.DREHEN))

func packen() -> Dictionary:
	return {"phase": phase, "maske": maske}

func laeuft() -> bool:
	return phase != P.WARTET

func stadt() -> Stadt:
	return welt.schichtwelt.stadt

## Nach dem Laden: Das Fest ist schon im Gang.
func _wieder(p: P) -> void:
	_beginnen()
	uhr = 9.0
	for k in GRUPPEN:
		if maske & (1 << k):
			welt.volk.gruppe_folgt(k, welt.ich.id)
	if p > P.TANZ:
		_phase(p)

## Nach dem Laden: Die Luke steht schon offen.
func _schon_offen() -> void:
	_beginnen()
	phase = P.VORBEI
	stadt().brunnen_setzen(BRUNNEN_HIN, 0.0)
	stadt().loch_auf(LOCH)
	_luke.visible = true
	_luke_ap.play("auffliegen")
	_luke_ap.seek(99.0, true)
	welt.volk.klammern = true
	welt.volk.huete_weg = true

func _process(dt: float) -> void:
	uhr += dt
	if phase == P.WARTET:
		if Spiel.ist_bereit() and welt.schichtwelt.ereignisse.ruhig():
			_beginnen()
		return
	position.y = welt.gelaende.versatz(0, 9)
	_spruch.folgen(_koenigin.global_position + Vector3.UP * 1.5, dt)
	_konfetti -= dt
	if _konfetti <= 0.0 and phase < P.DREHEN:
		_konfetti = 0.7
		var o := welt.ich.ort + Vector3(randf_range(-6, 6), randf_range(3, 5), randf_range(-6, 6))
		welt.effekte.zeigen("konfetti", o)
	match phase:
		P.TANZ: _tanzen()
		P.BALKON: _am_balkon()
		P.SCHLUESSEL: _tragen()
		P.DREHEN: _drehen(dt)
		P.AUF: _auffliegen(dt)
	_huete_fliegen(dt)
	if phase == P.VORBEI and Spiel.LETZTE_SCHICHT == 7:
		_hinausblasen()

# ---------- 1 und 2: Lichter an, die Königin erscheint ----------

func _beginnen() -> void:
	phase = P.TANZ
	uhr = 0.0
	_orte_suchen()
	stadt().fest_an()
	welt.volk.fest_beginnen(orte)
	Klang.spiele_flach("bereit")
	Klang.spiele("chor_jubel", Vector3(0, GRUND + 2.0, 0))
	welt.hinweis.emit("Straßenfest! Holt alle acht Gruppen in die Polonaise und tanzt zum Balkon der Königin.")
	_koenigin = Modelle.laden("koenigin")
	_koenigin.position = BALKON + Vector3(0, 2.22, 0.1)
	add_child(_koenigin)
	_ap = _koenigin.find_child("AnimationPlayer", true, false)
	_ap.get_animation("ruhe").loop_mode = Animation.LOOP_LINEAR
	_ap.get_animation("sprechen").loop_mode = Animation.LOOP_LINEAR
	_ap.play("erscheinen")
	_ap.queue("zeigen")
	_ap.queue("ruhe")
	_spruch = Zettel.new()
	add_child(_spruch)
	_luke = Modelle.laden("kellerluke")
	_luke.position = Vector3(0, GRUND + 0.04, 0)
	_luke.visible = false
	add_child(_luke)
	_luke_ap = _luke.find_child("AnimationPlayer", true, false)
	_schluessel = Modelle.laden("kellerschluessel")
	_schluessel.visible = false
	add_child(_schluessel)

## Acht freie Plätze: fünf am Rand des Markts, drei oben an den Treppen zur ersten Stufe.
func _orte_suchen() -> void:
	orte.clear()
	var sperren: Array = stadt().sperren.duplicate()
	for t in welt.schichtwelt.trichter.liste:
		sperren.append([Vector3(t.x, GRUND, t.z), 2.6, 3.0])
	for k in GRUPPEN:
		var oben := k % 3 == 1 # 1, 4, 7
		var r := 11.0 if oben else 7.0
		var mitte: float = Look.RAMPEN[k / 3][1] if oben else [0.75, 0.0, 1.75, 3.7, 0.0, 5.0, 5.75][k]
		var best := Vector3.ZERO
		var frei := -INF
		for j in 9:
			var w := mitte + (j - 4) * 0.08
			var p := Vector3(sin(w) * r, 0, cos(w) * r)
			var luft := 9.0
			for s: Array in sperren:
				luft = minf(luft, Vector2(p.x - s[0].x, p.z - s[0].z).length() - float(s[1]))
			luft -= absf(j - 4) * 0.02
			if luft > frei:
				frei = luft
				best = p
		best.y = welt.gelaende.hoehe(best.x, best.z)
		orte.append(best)

# ---------- 3: Polonaise ----------

func anzahl() -> int:
	var n := 0
	for k in GRUPPEN:
		n += 1 if maske & (1 << k) else 0
	return n

func _tanzen() -> void:
	if not Spiel.bin_gastgeber() or uhr < 3.0:
		return
	var z: Dictionary = Milben.stadt(Spiel.bal)["polonaise"]
	for k in GRUPPEN:
		if maske & (1 << k):
			continue
		for s: Spieler in welt.spieler.values():
			if s.ort.distance_to(orte[k]) < NAH_M or uhr > float(z["hoechstens_s"]) + k * 0.8:
				_gruppe.rpc(k, s.id)
				break
	if anzahl() == GRUPPEN:
		_phase.rpc(P.BALKON)

@rpc("authority", "call_local", "reliable")
func _gruppe(k: int, wer: int) -> void:
	maske |= 1 << k
	welt.volk.gruppe_folgt(k, wer)
	Klang.spiele("chor_jubel", orte[k], 1.0 + 0.04 * anzahl())
	welt.effekte.zeigen("konfetti", orte[k] + Vector3.UP * 1.5)
	if anzahl() == GRUPPEN:
		welt.hinweis.emit("Alle dabei! Jetzt zum Balkon.")

@rpc("authority", "call_local", "reliable")
func _phase(p: P) -> void:
	phase = p
	uhr = 0.0
	if p == P.SCHLUESSEL:
		_ap.play("nicken")
		_ap.queue("ruhe")
		_luke.visible = true
		_schluessel.visible = true
		welt.volk.tragen_beginnen(24)
		Klang.spiele_flach("hauruck")
		welt.hinweis.emit("Hau ruck! Unter dem Brunnen ist eine Luke.")
	elif p == P.DREHEN:
		_luke.visible = true
		_luke.position.y = GRUND + 0.04
		_schluessel.visible = true
		stadt().brunnen_setzen(BRUNNEN_HIN, 0.0)
		_schluessel.transform = _steckt()
		_spruch.sagen("Bitte lüften.")
		_ap.play("sprechen")
		Klang.spiele("koenigin_spricht", _koenigin.global_position)
		if welt.volk._traeger.is_empty():
			welt.volk.tragen_beginnen(24)
	elif p == P.AUF:
		_dreher.clear()
		welt.volk.klammern = true
		welt.volk.traeger_frei()
		Klang.alle_schleifen_aus()

func _am_balkon() -> void:
	if not Spiel.bin_gastgeber():
		return
	for s: Spieler in welt.spieler.values():
		if Vector2(s.ort.x - BALKON.x, s.ort.z - BALKON.z).length() < BALKON_NAH and s.ort.y < GRUND + 5.0:
			_phase.rpc(P.SCHLUESSEL)
			return

# ---------- 4: Brunnen weg, Schlüssel her ----------

static func _steckt() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, GRUND + 0.12, 0))

func _tragen() -> void:
	var f := clampf(uhr / TRAGEN_S, 0.0, 1.0)
	var weg := smoothstep(0.12, 0.62, f)
	var hoch := smoothstep(0.0, 0.1, f) * (1.0 - smoothstep(0.62, 0.7, f)) * (0.42 + 0.05 * sin(uhr * 13.0))
	stadt().brunnen_setzen(BRUNNEN_HIN * weg, hoch)
	_luke.position.y = GRUND + lerpf(-0.6, 0.04, smoothstep(0.08, 0.4, f)) # steigt aus dem Pflaster
	if fmod(uhr, 0.25) < get_process_delta_time() and f < 0.45:
		welt.effekte.zeigen("staub", Vector3(randf_range(-2.4, 2.4), GRUND + 0.2, randf_range(-2.4, 2.4)))
	# Der Schlüssel kommt von der Bühne, liegt quer auf vielen Köpfen und richtet sich über dem Schloss auf
	var von := Vector3(4.0, GRUND + 0.75, 2.2)
	var nach := Vector3(0, GRUND + 0.75, 0)
	var g := smoothstep(0.45, 0.86, f)
	var steht := smoothstep(0.86, 1.0, f)
	var ort := von.lerp(nach, g) + Vector3.UP * 0.04 * sin(uhr * 13.0)
	var liegt := Basis(Vector3.UP, atan2(von.x, von.z)) * Basis(Vector3.RIGHT, PI * 0.5)
	_schluessel.transform = Transform3D(Basis(liegt.get_rotation_quaternion().slerp(Quaternion.IDENTITY, steht)), ort.lerp(_steckt().origin, steht))
	welt.volk.traeger_stellen(BRUNNEN_HIN * weg + Vector3(0, GRUND, 0), 1.9, von.lerp(nach, g), (nach - von).normalized())
	if f >= 1.0 and Spiel.bin_gastgeber():
		_phase.rpc(P.DREHEN)

# ---------- 5: Alle zusammen drehen ----------

func nah(ort: Vector3) -> bool:
	return phase == P.DREHEN and dreh < 1.0 and Vector2(ort.x, ort.z).length() < 3.6 and absf(ort.y - GRUND) < 2.5

func aufforderung() -> String:
	return "E halten: Schlüssel drehen" if dreh < 0.02 else "Es knarzt …  %d %%" % int(dreh * 100.0)

@rpc("any_peer", "call_local", "unreliable_ordered")
func dreht() -> void:
	_dreher[welt._absender()] = 0.3

@rpc("authority", "call_remote", "unreliable_ordered")
func _dreh_stand(d: float) -> void:
	dreh = d

func _drehen(dt: float) -> void:
	for id: int in _dreher.keys():
		_dreher[id] -= dt
		if _dreher[id] <= 0.0:
			_dreher.erase(id)
	var n := 1 if von_selbst else _dreher.size()
	if n > 0:
		dreh = minf(1.0, dreh + dt / DREHEN_S * (1.0 + 0.35 * (n - 1)))
		if welt.ich.ort.distance_to(Vector3(0, GRUND, 0)) < 8.0:
			welt.ich.wackeln(0.08)
	Klang.schleife("schluessel_dreht", 0.9 if n > 0 else 0.0, 0.9 + 0.2 * dreh)
	var ruck := dreh + (0.012 * sin(uhr * 40.0) if n > 0 else 0.0)
	_schluessel.rotation.y = -ruck * PI * 1.5
	_luke_ap.play("drehen")
	_luke_ap.seek(dreh * _luke_ap.get_animation("drehen").length * 0.99, true)
	_luke_ap.pause()
	welt.volk.kreis_drehen(Vector3(0, GRUND, 0), 3.0, dreh * PI * 1.5)
	if Spiel.bin_gastgeber():
		_senden -= dt
		if _senden <= 0.0 and Netz.verbunden:
			_senden = 0.1
			_dreh_stand.rpc(dreh)
		if dreh >= 1.0:
			_phase.rpc(P.AUF)

# ---------- 6: Die Luke fliegt auf ----------

func _auffliegen(dt: float) -> void:
	var vor := uhr - dt
	if vor < AUF_AB and uhr >= AUF_AB:
		_luke_ap.play("auffliegen")
		_schluessel.visible = false
		stadt().loch_auf(LOCH)
		Klang.spiele_flach("luke_auf")
		welt.ich.wackeln(1.6)
		_boe_an()
		_huete_los()
		welt.volk.huete_weg = true
		if Vector2(welt.ich.ort.x, welt.ich.ort.z).length() < 6.0:
			welt.ich.schleudern(Vector3(0, 9.0, 0))
		stadt().unruhig = true
	if uhr > AUF_AB and uhr < AUF_AB + 4.0: # die Bö trägt, dann zieht es alle zur Öffnung
		var ich := welt.ich
		var zu := Vector3(-ich.ort.x, 0, -ich.ort.z)
		if ich.im_nabel() and uhr > AUF_AB + 1.0 and zu.length() > 0.4 and zu.length() < 9.0:
			ich.tempo += zu.normalized() * 16.0 * dt
	if vor < AUF_AB + 2.6 and uhr >= AUF_AB + 2.6 and Spiel.bin_gastgeber():
		welt.durchbruch()
		phase = P.VORBEI
	elif uhr > AUF_AB + 5.0:
		phase = P.VORBEI

## Weiter hinunter geht es noch nicht: Der Wind aus dem Keller pustet jeden wieder heraus.
func _hinausblasen() -> void:
	var ich := welt.ich
	if ich.im_nabel() and Vector2(ich.ort.x, ich.ort.z).length() < LOCH + 0.5 and ich.ort.y < GRUND - 3.0 and ich.tempo.y < 5.0:
		ich.schleudern(Vector3(randf_range(-2, 2), 15.0, 7.0))
		Klang.spiele("milbe_kichert", ich.auge())

func _boe_an() -> void:
	_boe = GPUParticles3D.new()
	_boe.amount = 90
	_boe.lifetime = 2.2
	_boe.position = Vector3(0, GRUND + 0.4, 0)
	_boe.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 30, 16))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 1.5
	m.direction = Vector3.UP
	m.spread = 12.0
	m.initial_velocity_min = 9.0
	m.initial_velocity_max = 15.0
	m.gravity = Vector3(0, -2.0, 0)
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.scale_min = 1.2
	m.scale_max = 2.8
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.78, 0.25, 0.0))
	g.add_point(0.1, Color(0.62, 0.82, 0.30, 0.42))
	g.set_color(g.get_point_count() - 1, Color(0.75, 0.80, 0.45, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	_boe.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = Effekte._weich()
	q.material = s
	_boe.draw_pass_1 = q
	add_child(_boe)

## Dreihundert Hüte steigen in die Luft und segeln langsam herunter.
func _huete_los() -> void:
	var quelle := Modelle.laden("milbe")
	var hut := quelle.find_child("Hut_party", true, false) as MeshInstance3D
	_huete = MultiMesh.new()
	_huete.transform_format = MultiMesh.TRANSFORM_3D
	_huete.mesh = hut.mesh
	for i in hut.mesh.get_surface_count():
		_huete.mesh.surface_set_material(i, hut.get_surface_override_material(i))
	quelle.free()
	_huete.instance_count = 300
	var bild := MultiMeshInstance3D.new()
	bild.multimesh = _huete
	bild.custom_aabb = AABB(Vector3(-22, -100, -22), Vector3(44, 60, 44))
	add_child(bild)
	var z := RandomNumberGenerator.new()
	z.seed = 300
	for k in 300:
		var w := z.randf() * TAU
		var r := 9.0 * sqrt(z.randf())
		_flug.append([Vector3(sin(w) * r, GRUND + 0.6, cos(w) * r), Vector3(sin(w) * z.randf_range(0.2, 2.5), z.randf_range(9.0, 19.0), cos(w) * z.randf_range(0.2, 2.5)), Vector3(z.randf() - 0.5, z.randf() - 0.5, z.randf() - 0.5).normalized(), z.randf_range(2.0, 7.0)])

func _huete_fliegen(dt: float) -> void:
	if _huete == null:
		return
	for k in _flug.size():
		var q: Array = _flug[k]
		q[1].y = maxf(q[1].y - 11.0 * dt, -2.2)
		q[0] += q[1] * dt
		_huete.set_instance_transform(k, Transform3D(Basis(q[2], q[3] * uhr), q[0]))
