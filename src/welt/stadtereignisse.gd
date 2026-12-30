class_name Stadtereignisse
extends Node3D
## Was in der Milbenstadt von selbst passiert: Bruno seufzt, die Feierabendglocke läutet, der Finger kommt ganz vorsichtig,
## Familien ziehen ins Lager, und je mehr Häuser leuchten, desto mehr Instrumente spielen. Nie zwei Ereignisse zugleich.

enum E {NICHTS, SEUFZER, GLOCKE, FINGER}

const WARNT_S := 5.0
const SEUFZT_S := 10.0
const TANZ_S := 20.0
const EINZUG := [10, 30, 50]
const FINGER_S := 21.0
const TIPPT := [8.6, 9.5, 10.2]      # so oft tippt er ganz vorsichtig aufs Dach
const STREICHT_AB := 11.4
const GEHT_AB := 15.0
const DENKMAL_AB := 18.4
const ANFANG := 45.0

var welt: Welt
var art := E.NICHTS
var uhr := 0.0
var wind_in := 260.0
var glocke_in := 420.0
var finger_vorbei := false
var denkmal := -1                     # an diesem Haus war er
var eingezogen := 0
var tanzt := false                    # ich tanze mit: drei Milben auf dem Kopf
var _haus := -1
var _finger: Hand
var _denkmal: Node3D
var _sonne := 1.0
var _band := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _huckepack: Array[Node3D] = []

func aufbauen(w: Welt, stadt: Stadt, d: Dictionary) -> void:
	welt = w
	name = "Stadtereignisse"
	wind_in = float(d.get("wind", wind_in))
	glocke_in = float(d.get("glocke", glocke_in))
	finger_vorbei = d.get("finger", false)
	denkmal = int(d.get("denkmal", -1))
	eingezogen = int(d.get("einzug", 0))
	if denkmal >= 0:
		_denkmal_stellen(false)
	stadt.haus_leuchtet.connect(func(_nr: int) -> void: _einzug_pruefen())

func packen() -> Dictionary:
	return {"wind": snappedf(wind_in, 1.0), "glocke": snappedf(glocke_in, 1.0), "finger": finger_vorbei, "denkmal": denkmal, "einzug": eingezogen}

func laeuft() -> bool:
	return art != E.NICHTS

func ruhig() -> bool:
	return not laeuft() and not welt.nacht.laeuft() and not welt.kitzel.lacht()

func _verhindert() -> bool:
	return laeuft() or welt.nacht.laeuft() or welt.kitzel.lacht() or welt.anfall.laeuft or Spiel.ist_bereit() or Spiel.stand.unten_offen() or not welt.schichtwelt.ruhig()

func _process(dt: float) -> void:
	_musik(dt)
	_mittanzen(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft:
		wind_in -= dt
		glocke_in -= dt
		if not _verhindert():
			var z := Milben.stadt(Spiel.bal)
			if not finger_vorbei and Spiel.stand.anteil(Spiel.bal) > float(z["finger_ab"]) and _haus_fuer_finger() >= 0:
				_starten.rpc(E.FINGER, _haus_fuer_finger())
			elif wind_in <= 0.0:
				wind_in = float(z["staubwind"]["alle_s"]) * randf_range(0.85, 1.15)
				_starten.rpc(E.SEUFZER, 0)
			elif glocke_in <= 0.0:
				glocke_in = float(z["glocke_alle_s"]) * randf_range(0.85, 1.15)
				_starten.rpc(E.GLOCKE, 0)
	if art == E.NICHTS:
		return
	var vor := uhr
	uhr += dt
	match art:
		E.SEUFZER: _seufzen(vor, dt)
		E.GLOCKE: _laeuten(vor)
		E.FINGER: _fingern(vor)

@rpc("authority", "call_local", "reliable")
func _starten(was: E, haus: int) -> void:
	art = was
	uhr = 0.0
	_haus = haus
	match was:
		E.SEUFZER:
			welt.hinweis.emit("Bruno holt tief Luft … die Milben suchen sich eine Laterne.")
		E.GLOCKE:
			Klang.spiele_flach("glocke")
			welt.hinweis.emit("Feierabend! Zwanzig Sekunden Tanz auf dem Markt. E: mittanzen")
			welt.volk.tanzen(TANZ_S)
		E.FINGER:
			finger_vorbei = true
			_sonne = welt.kulisse.sonne().light_energy
			Klang.spiele_flach("sirene")
			welt.hinweis.emit("Alarm! Alle in die Häuser! Der Finger kommt.")
			welt.volk.verstecken(true)

func _ab(vor: float, wann: float) -> bool:
	return vor < wann and uhr >= wann

# ---------- Bruno seufzt ----------

func _seufzen(vor: float, dt: float) -> void:
	if _ab(vor, WARNT_S - 1.0):
		welt.volk.festhalten(true)
		Klang.spiele_flach("seufzer")
	var kraft := smoothstep(WARNT_S - 0.4, WARNT_S + 1.0, uhr) * (1.0 - smoothstep(WARNT_S + SEUFZT_S - 2.0, WARNT_S + SEUFZT_S, uhr))
	Klang.schleife("flattern", kraft)
	if kraft > 0.05:
		var ich := welt.ich
		if ich.im_nabel() and ich.ort.y < -70.0:
			ich.wackeln(0.05 * kraft)
			ich.tempo += Vector3(sin(ich.ort.z * 0.2), 0, 1.0).normalized() * 7.0 * kraft * dt
		if randf() < dt * 9.0 * kraft:
			var p := ich.ort + Vector3(randf_range(-8, 8), randf_range(0.5, 3.0), randf_range(-8, 8))
			welt.effekte.zeigen("staub", p)
	if uhr > WARNT_S + SEUFZT_S:
		welt.volk.festhalten(false)
		Klang.schleife("flattern", 0.0)
		art = E.NICHTS
		if Spiel.bin_gastgeber(): # danach liegt frischer Staub in den Ecken
			var n := 45
			_frischer_staub.rpc(randi(), welt.fusselfeld.kennungen_holen(n), n)

@rpc("authority", "call_local", "reliable")
func _frischer_staub(saat: int, basis: int, n: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var flocke := Spiel.bal.flocke(7)
	var wert := float(Spiel.bal.schicht(7)["wert"])
	for k in n:
		var w := z.randf() * TAU
		var r := [9.0, 12.8, 16.4][k % 3] + z.randf_range(-0.6, 0.3) as float
		var p := Vector3(sin(w) * r, 0, cos(w) * r)
		p.y = welt.gelaende.hoehe(p.x, p.z) + 1.5 + z.randf()
		welt.fusselfeld.anlegen(p, Vector3(0, 0.5, 1.5), flocke, flocke * wert, welt.schichtwelt.thema.farbe(z), Tank.art_fuer(0, 7), basis + k)

# ---------- Feierabendglocke ----------

func _laeuten(vor: float) -> void:
	for t: float in [1.2, 2.4]:
		if _ab(vor, t):
			Klang.spiele_flach("glocke")
	if uhr > TANZ_S:
		art = E.NICHTS

func tanz_nah(ort: Vector3) -> bool:
	return art == E.GLOCKE and not tanzt and Vector2(ort.x, ort.z).length() < 9.5 and ort.y < -94.0

## Wer mittanzt, dem hüpfen drei Milben auf den Kopf. Sie bleiben, bis man springt.
func mittanzen() -> void:
	tanzt = true
	Klang.spiele("milbe_kichert", welt.ich.auge())
	for k in 3:
		var m := Modelle.laden("milbe")
		m.scale = Vector3.ONE * 0.42
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_party")
		for h: String in ["Koffer", "Klammer", "Zunge"]:
			(m.find_child(h, true, false) as Node3D).visible = false
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		ap.get_animation("tanzen").loop_mode = Animation.LOOP_LINEAR
		ap.play("tanzen")
		ap.seek(k * 0.3)
		add_child(m)
		_huckepack.append(m)

func _mittanzen(dt: float) -> void:
	if not tanzt:
		return
	var ich := welt.ich
	var kam := ich.kamera
	for k in _huckepack.size(): # sie sitzen auf dem Helm und schauen über den Rand ins Bild
		var m := _huckepack[k]
		var hopp := absf(sin(Time.get_ticks_msec() * 0.0065 + k)) * 0.025
		var ziel := kam.global_transform * Vector3((k - 1) * 0.24, 0.29 + hopp, -0.52)
		m.global_position = m.global_position.lerp(ziel, 1.0 - exp(-dt * 22.0)) if m.global_position.distance_to(ziel) < 2.0 else ziel
		m.global_basis = (kam.global_basis * Basis(Vector3.UP, (k - 1) * 0.35) * Basis(Vector3.RIGHT, 0.5)).scaled(Vector3.ONE * 0.42)
	if ich.steuerung.springen or not ich.im_nabel():
		tanzt = false
		Klang.spiele("milbe_kichert", ich.auge(), 1.2)
		for m in _huckepack:
			welt.effekte.zeigen("konfetti", m.global_position)
			m.queue_free()
		_huckepack.clear()

# ---------- Der Finger ----------

## Ein schon befreites Haus auf der ersten Stufe, nah beim Gastgeber, aber nicht direkt über ihm
func _haus_fuer_finger() -> int:
	var s := welt.schichtwelt.stadt
	var best := -1
	var weit := INF
	for nr in s.plan.size():
		var o: Vector3 = (s.plan[nr][0] as Transform3D).origin
		var d := o.distance_to(welt.ich.ort)
		if s.bauten[nr].licht > 0.9 and not s.plan[nr][3] and o.y > -95.0 and o.y < -88.0 and d > 5.0 and d < weit:
			weit = d
			best = nr
	return best

func _fingern(vor: float) -> void:
	var s := welt.schichtwelt.stadt
	var t: Transform3D = s.plan[_haus][0]
	var dach := t * Vector3(0, 2.75, 0)
	var dunkel := smoothstep(1.0, 5.0, uhr) * (1.0 - smoothstep(GEHT_AB + 1.0, GEHT_AB + 4.0, uhr))
	welt.kulisse.sonne().light_energy = _sonne * (1.0 - 0.5 * dunkel)
	if _finger == null:
		_finger = Hand.new()
		_finger.scale = Vector3.ONE * 0.62
		add_child(_finger)
	_finger.visible = uhr > 3.0
	if _ab(vor, 3.2):
		Klang.spiele_flach("finger_kommt")
	# Er kommt herunter, wartet einen Fingerbreit über dem Dach, tippt dreimal und streicht es glatt
	var hoch := 60.0 * pow(1.0 - clampf((uhr - 3.0) / 4.4, 0.0, 1.0), 2.0) + 0.9
	for k: float in TIPPT:
		hoch -= 0.92 * exp(-pow((uhr - k) / 0.13, 2.0))
	var seite := 0.0
	if uhr > STREICHT_AB:
		var f := clampf((uhr - STREICHT_AB) / 2.6, 0.0, 1.0)
		hoch = lerpf(hoch, 0.06, smoothstep(0.0, 0.15, f) * (1.0 - smoothstep(0.9, 1.0, f)))
		seite = sin(f * TAU) * 0.55
	if uhr > GEHT_AB:
		hoch += 60.0 * pow((uhr - GEHT_AB) / 4.0, 2.0)
	# Die Gelenke folgen: Vor jedem Tippen zieht er den Finger an, beim Streichen liegt er flacher
	var krumm := 0.38 + 0.05 * sin(uhr * 2.1)
	for k: float in TIPPT:
		krumm += 0.30 * exp(-pow((uhr - k + 0.24) / 0.12, 2.0)) - 0.16 * exp(-pow((uhr - k) / 0.13, 2.0))
	_finger.beuge = Vector3(krumm * 0.35, krumm, krumm * 0.4)
	_finger.druck = 0.5 * clampf(1.0 - hoch, 0.0, 1.0)
	var ort := dach + t.basis.x.normalized() * seite + Vector3.UP * (hoch + 0.3)
	_finger.greifen(ort, Vector2(dach.x, dach.z) * 0.55 + Vector2(seite * 0.2, 0.0), Finger.ARM)
	for k: float in TIPPT:
		if _ab(vor, k):
			Klang.spiele("kruste_klopf", dach, 0.8, 0.7)
			welt.effekte.zeigen("staub", dach)
			s.stupsen(_haus)
	if _ab(vor, STREICHT_AB):
		Klang.spiele("feder", dach, 0.6)
	if _ab(vor, GEHT_AB + 1.6):
		welt.volk.verstecken(false)
	if _ab(vor, GEHT_AB + 2.6): # erst eine Pause, dann der Jubel
		Klang.spiele_flach("chor_jubel")
		welt.volk.jubeln(4.0)
	if _ab(vor, DENKMAL_AB):
		denkmal = _haus
		_denkmal_stellen(true)
	if uhr > FINGER_S:
		art = E.NICHTS
		welt.kulisse.sonne().light_energy = _sonne
		_finger.queue_free()
		_finger = null

func _denkmal_stellen(neu: bool) -> void:
	if _denkmal:
		return
	var t: Transform3D = Look.stadtplan()[denkmal][0]
	_denkmal = MultiMeshInstance3D.new()
	var mm := MultiMesh.new() # wie alle Stadtteile: Farbe und Staub kommen aus den Zusatzwerten
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Look.netz("milbenstadt_teile", "Denkmal")
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	mm.set_instance_custom_data(0, Color(1, 0, 0, 0.4))
	(_denkmal as MultiMeshInstance3D).multimesh = mm
	(_denkmal as MultiMeshInstance3D).material_override = Look.material("milbenhaus")
	var o := t * Vector3(1.75, 0, 1.75)
	o.y = welt.gelaende.hoehe(o.x, o.z) - 0.02
	_denkmal.position = o
	_denkmal.rotation.y = t.basis.get_euler().y
	add_child(_denkmal)
	if neu:
		_denkmal.scale = Vector3(1, 0.02, 1)
		_denkmal.create_tween().tween_property(_denkmal, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		welt.effekte.zeigen("konfetti", o + Vector3.UP * 1.5)
		Klang.spiele("haus_tuer", o, 1.5)
		welt.hinweis.emit("Er wollte nur mal streicheln. Die Milben haben ihm ein Denkmal gebaut.")

# ---------- Einzug ins Lager ----------

func _einzug_pruefen() -> void:
	var n := Spiel.stand.haus_licht.size()
	while eingezogen < EINZUG.size() and n >= EINZUG[eingezogen]:
		eingezogen += 1
		welt.hinweis.emit("Eine Milbenfamilie zieht mit Koffern zu euch ins Lager!")
		Klang.spiele_flach("milbe_kichert")

# ---------- Milbenband ----------

## Alle acht Häuser kommt ein Instrument dazu. Beim Fest zählen die Gruppen der Polonaise.
func _musik(dt: float) -> void:
	var fest := welt.schichtwelt.fest
	var tief := clampf((-60.0 - welt.ich.ort.y) / 20.0, 0.0, 1.0) if welt.ich.im_nabel() else 0.0
	var n := 1 + welt.schichtwelt.stadt.befreite() / 8
	var laut := 0.5
	if fest and fest.laeuft():
		n = 8 if fest.phase > Strassenfest.P.TANZ else 1 + fest.anzahl()
		laut = 1.0 if fest.phase < Strassenfest.P.AUF else 0.0
	if art == E.GLOCKE:
		laut = 0.9
	elif art == E.FINGER:
		laut = 0.0 if uhr < GEHT_AB + 2.6 else 0.8
	for k in 8:
		_band[k] = move_toward(_band[k], laut * tief if k < n else 0.0, dt * 0.6)
		Klang.schleife("band_%d" % k, _band[k])

func _exit_tree() -> void:
	for k in 8:
		Klang.schleife("band_%d" % k, 0.0)
