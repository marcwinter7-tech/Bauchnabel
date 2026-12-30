class_name Festivalereignisse
extends Node3D
## Was auf dem Milben-Festival von selbst passiert: Mottenraubzug, Festivalregen, das verlorene Kind, der Finger surft, die Ballade.
## Nie zwei zugleich, der Gastgeber entscheidet. Nichts davon nimmt je etwas weg.

enum E {NICHTS, RAUB, REGEN, KIND, FINGER, BALLADE}
enum K {NEIN, WARTET, GETRAGEN, DAHEIM}

const ANFANG_S := [240.0, 400.0]      # erster Raubzug, erster Regen
const RAUB_TEILE := 36
const RAUB_M := 3.4
const HEBEN_S := 1.6
const VERSTECK_M := 3.4
const KIND_ORTE := [Vector2(8.8, 1.6), Vector2(4.6, 6.8), Vector2(-7.4, -4.6), Vector2(-5.4, 7.6)] # es steht da, wo kein Fahrzeug und kein Trichter im Weg ist
const DAHEIM_M := 3.6
const KIND_ZEIGT_S := 6.0
const FINGER_S := 15.0
const FINGER_AB_S := 2.6
const FINGER_BIS_S := 12.6
const FINGER_NESTER := 6

var welt: Welt
var art := E.NICHTS
var uhr := 0.0
var raub_in: float = ANFANG_S[0]
var regen_in: float = ANFANG_S[1]
var kind := K.NEIN
var kind_ort: Vector2 = KIND_ORTE[0]
var gesurft := false
var ballade := false
var versteck := Vector3.INF           # hier liegt die letzte Beute, bis jemand nachsieht
var gefunden := 0                     # nur zum Messen
var _von := Vector3.ZERO
var _traeger := 0
var _kindbild: Node3D
var _familie: Array[Node3D] = []
var _zeigt := 0.0
var _regen: GPUParticles3D
var _finger: Node3D
var _nester := PackedInt32Array()
var _gestreift := 0
var _spot: SpotLight3D
var _leise := 0.0
var _musik := false

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Festivalereignisse"
	raub_in = float(d.get("raub", raub_in))
	regen_in = float(d.get("regen", regen_in))
	gesurft = d.get("finger", false)
	ballade = d.get("ballade", false)
	kind = int(d.get("kind", K.NEIN)) as K
	if d.has("kind_ort"):
		kind_ort = Vector2(d["kind_ort"][0], d["kind_ort"][1])
	if d.has("versteck"):
		versteck = Vector3(d["versteck"][0], d["versteck"][1], d["versteck"][2])
	if kind == K.NEIN and Spiel.stand.rocko.get("kind", false): # es wohnt längst bei seiner Familie und winkt
		kind = K.DAHEIM
	if kind != K.NEIN:
		_kind_stellen()
	if kind == K.DAHEIM:
		_familie_stellen()

func packen() -> Dictionary:
	var d := {"raub": snappedf(raub_in, 1.0), "regen": snappedf(regen_in, 1.0), "finger": gesurft, "ballade": ballade, "kind": K.WARTET if kind == K.GETRAGEN else kind, "kind_ort": [kind_ort.x, kind_ort.y]}
	if versteck.is_finite():
		d["versteck"] = [snappedf(versteck.x, 0.1), snappedf(versteck.y, 0.1), snappedf(versteck.z, 0.1)]
	return d

func _zahlen() -> Dictionary:
	return Festival.zahlen(Spiel.bal)

func laeuft() -> bool:
	return art != E.NICHTS

## Bei der Ballade wird alles leise: 0 bis 1
func leise() -> float:
	return _leise

func platz() -> Festplatz:
	return welt.schichtwelt.festplatz

func _process(dt: float) -> void:
	_kind_schritt(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen():
		raub_in -= dt
		regen_in -= dt
		if versteck.is_finite() and art != E.RAUB:
			for s: Spieler in welt.spieler.values():
				if s.im_nabel() and Vector2(s.ort.x - versteck.x, s.ort.z - versteck.z).length() < VERSTECK_M:
					_versteck_gefunden.rpc()
					break
		if welt.schichtwelt.ruhig() and not welt.kitzel.lacht() and not welt.anfall.laeuft and not Spiel.ist_bereit():
			_auswaehlen()
	(welt.schichtwelt.brocken as Mottennester).nass = 1.0 if art == E.REGEN else 0.0
	_leise = move_toward(_leise, 1.0 if art == E.BALLADE and uhr < float(_zahlen()["ballade_s"]) - 2.0 else 0.0, dt / 2.0)
	if art == E.NICHTS:
		return
	uhr += dt
	match art:
		E.RAUB: _rauben()
		E.REGEN: _regnen()
		E.KIND:
			if uhr > 5.0:
				art = E.NICHTS
		E.FINGER: _surfen(dt)
		E.BALLADE: _spielen()

func _auswaehlen() -> void:
	var z := _zahlen()
	var da := Festival.geraeumt(Spiel.bal, Spiel.stand.anteil(Spiel.bal))
	if kind == K.NEIN and da >= float(z["verlorenes_kind_ab"]):
		var o := _kind_platz()
		_starten.rpc(E.KIND, PackedInt64Array(), Vector3(o.x, 0, o.y), Vector3.ZERO)
	elif not gesurft and da >= float(z["finger_ab"]):
		_starten.rpc(E.FINGER, _nester_suchen(), Vector3.ZERO, Vector3.ZERO)
	elif not ballade and da >= float(z["ballade_ab"]):
		_starten.rpc(E.BALLADE, PackedInt64Array(), Vector3.ZERO, Vector3.ZERO)
	elif raub_in <= 0.0:
		var b := _beute_suchen()
		if b.is_empty():
			raub_in = 40.0
			return
		raub_in = float(z["raubzug"]["alle_s"])
		_starten.rpc(E.RAUB, b[0], b[1], b[2])
	elif regen_in <= 0.0:
		regen_in = float(z["festivalregen"]["alle_s"])
		_starten.rpc(E.REGEN, PackedInt64Array(), Vector3.ZERO, Vector3.ZERO)

@rpc("authority", "call_local", "reliable")
func _starten(was: E, nummern: PackedInt64Array, von: Vector3, bis: Vector3) -> void:
	art = was
	uhr = 0.0
	match was:
		E.RAUB:
			_von = von
			versteck = bis
			var zug := platz().zug
			zug.punkt[Mottenzug.DIEBE] = von + Vector3.UP * 2.0
			zug._dazu(nummern, Mottenzug.DIEBE)
			Klang.spiele("schwarm", von, 1.1)
			Klang.spiele("motte_huch", von, 1.2)
			welt.hinweis.emit("Mottenraubzug! Sie schleppen einen Haufen weg. Wer hinterherläuft, findet ihr Versteck.")
		E.REGEN:
			welt.hinweis.emit("Rocko schwitzt. Warmer Regen, alle tanzen barfuß! Die nassen Nester sinken tiefer.")
			if _regen == null:
				_regen = _tropfen()
				add_child(_regen)
			_regen.emitting = true
			platz().jubeln(float(_zahlen()["festivalregen"]["dauer_s"]))
			Klang.spiele_flach("menge_ooh")
		E.KIND:
			kind = K.WARTET
			kind_ort = Vector2(von.x, von.z) if von != Vector3.ZERO else KIND_ORTE[0]
			_kind_stellen()
			Klang.spiele("kind_kopfhoerer", _kindbild.position)
			welt.hinweis.emit("Da steht eine winzige Milbe mit Kopfhörern und hält einen Schuh. Sie hat ihre Familie verloren.")
		E.FINGER:
			gesurft = true
			_nester = PackedInt32Array(Array(nummern))
			_gestreift = 0
			if _finger == null:
				_finger = Modelle.laden("finger")
				add_child(_finger)
			_finger.visible = true
			welt.hinweis.emit("Rockos Finger tastet sich herein. Er verliert den Halt …")
			Klang.spiele_flach("finger_kommt", 1.0, 0.7)
		E.BALLADE:
			ballade = true
			_musik = false
			if _spot == null:
				_spot = SpotLight3D.new()
				_spot.light_color = Color(1.0, 0.93, 0.8)
				_spot.spot_range = 30.0
				_spot.spot_angle = 9.0
				add_child(_spot)
			welt.hinweis.emit("Die Bühne wird leise. Alle nehmen ihre Lichter heraus.")

# ---------- Mottenraubzug ----------

## [Kennungen, Ort des Haufens, Versteck]: Dort, wo gerade am meisten beieinanderliegt, aber nicht vor den Füßen
func _beute_suchen() -> Array:
	var f := welt.fusselfeld
	var bester := 0
	var wo := Vector3.ZERO
	for versuch in 14:
		var a := randf() * TAU
		var r := 13.0 * sqrt(randf())
		var o := Vector3(sin(a) * r, 0, cos(a) * r)
		o.y = welt.gelaende.hoehe(o.x, o.z)
		var n := _lose_bei(o).size()
		if n > bester:
			bester = n
			wo = o
	if bester < 8:
		return []
	var l := PackedInt64Array()
	for i in _lose_bei(wo).slice(0, mini(RAUB_TEILE, Festival.platz(platz().zug.fliegen()))):
		l.append(f.kennung(i))
	var hin := -Vector2(wo.x, wo.z).normalized().rotated(randf_range(-0.6, 0.6)) * 11.0
	for versuch in 20:
		if not Festplatz.freier_platz(hin.x, hin.y) and hin.distance_to(welt.schichtwelt.thema.trichter) > 4.0 and not welt.schichtwelt.brocken.im_weg(Vector3(hin.x, welt.gelaende.hoehe(hin.x, hin.y), hin.y), 1.0):
			break
		hin = Vector2.from_angle(randf() * TAU) * randf_range(7.0, 13.0)
	return [l, wo, Vector3(hin.x, welt.gelaende.hoehe(hin.x, hin.y), hin.y)]

func _lose_bei(o: Vector3) -> PackedInt32Array:
	var aus := PackedInt32Array()
	for i in welt.fusselfeld.im_kegel(o, Vector3.UP, RAUB_M, -1.0):
		if welt.fusselfeld._z[i] == Fusselfeld.Z.LIEGT and Tank.form_von(welt.fusselfeld._art[i]) != 5:
			aus.append(i)
	return aus

func _rauben() -> void:
	var zug := platz().zug
	var dauer := float(_zahlen()["raubzug"]["dauer_s"])
	var t := clampf((uhr - HEBEN_S) / (dauer - HEBEN_S - 2.0), 0.0, 1.0)
	var o := _von.lerp(versteck, smoothstep(0.0, 1.0, t))
	var quer := Vector3(-(versteck - _von).z, 0, (versteck - _von).x).normalized()
	o += quer * sin(t * PI * 3.0) * 2.6 # in weiten Bögen, damit man hinterherkommt
	o.y = welt.gelaende.hoehe(o.x, o.z) + 2.2 + 2.4 * sin(minf(1.0, t * 1.2) * PI)
	zug.punkt[Mottenzug.DIEBE] = o
	if uhr > dauer:
		zug.ablegen(Mottenzug.DIEBE, versteck + Vector3.UP * 2.0)
		art = E.NICHTS

@rpc("authority", "call_local", "reliable")
func _versteck_gefunden() -> void:
	var o := versteck
	versteck = Vector3.INF
	gefunden += 1
	Klang.spiele("motte_huch", o, 1.1)
	welt.effekte.zeigen("muenzen", o + Vector3.UP)
	welt.hinweis.emit("Das Versteck der Motten! Euer Haufen ist noch da, und ihr Taschengeld auch.")
	if Spiel.bin_gastgeber():
		Spiel.bonus_geben(Spiel.fund_einnahmen() * float(_zahlen()["raubzug"].get("lohn_s", 15.0)))

# ---------- Festivalregen ----------

func _tropfen() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 900
	p.lifetime = 1.3
	p.preprocess = 1.3
	p.visibility_aabb = AABB(Vector3(-18, -26, -18), Vector3(36, 30, 36))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(16, 1, 16)
	m.direction = Vector3.DOWN
	m.spread = 2.0
	m.initial_velocity_min = 13.0
	m.initial_velocity_max = 17.0
	m.gravity = Vector3(0, -4, 0)
	m.particle_flag_align_y = true
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.62)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_color = Color(1.0, 0.86, 0.72, 0.5)
	s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.billboard_keep_scale = true
	q.material = s
	p.draw_pass_1 = q
	p.position.y = -welt.schichtwelt.thema.tiefe + 20.0
	return p

func _regnen() -> void:
	var dauer := float(_zahlen()["festivalregen"]["dauer_s"])
	Klang.schleife("regen_warm", smoothstep(0.0, 2.0, uhr) * (1.0 - smoothstep(dauer - 2.0, dauer, uhr)))
	if uhr > dauer - 1.0:
		_regen.emitting = false
	if uhr > dauer:
		Klang.schleife("regen_warm", 0.0)
		art = E.NICHTS

# ---------- Das verlorene Kind ----------

func _kind_platz() -> Vector2:
	var sw := welt.schichtwelt
	var im_weg: Array = sw.trichter.liste.map(func(t: Variant) -> Vector2: return Vector2(t.x, t.z))
	for f: Fahrzeug in [sw.boot, sw.mobil]:
		if f.da:
			im_weg.append(Vector2(f.ort.x, f.ort.z))
	var best := -1.0
	var wo: Vector2 = KIND_ORTE[0]
	for o: Vector2 in KIND_ORTE:
		var weit := 6.0 # weiter weg ist nicht besser
		for q: Vector2 in im_weg:
			weit = minf(weit, o.distance_to(q))
		if weit > best + 0.01:
			best = weit
			wo = o
	return wo

func _kind_stellen() -> void:
	if _kindbild:
		return
	_kindbild = FestivalPlatzhalter.bau("kopfhoererkind")
	add_child(_kindbild)
	_kindbild.position = Vector3(kind_ort.x, welt.gelaende.hoehe(kind_ort.x, kind_ort.y), kind_ort.y)

func _familie_stellen() -> void:
	var z := Festplatz.INFO * 0.78
	for k in 9: # eine sehr große Familie
		var m := Modelle.laden("milbenkind" if k > 4 else "milbe")
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["nuss", "party", "zylinder", "erbse", "nuss"][k % 5])
		for n: String in ["Koffer", "Klammer", "Zunge"]:
			for h: Node3D in m.find_children(n, "Node3D", true, false):
				h.visible = false
		add_child(m)
		m.scale = Vector3.ONE * [1.5, 1.3, 1.1, 1.2, 1.0, 1.0, 1.0, 1.0, 1.0][k]
		m.set_meta("ort", z + Vector2.from_angle(k * 0.7 - 2.6) * (1.5 + 0.35 * (k % 3)))
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		if ap:
			for a: String in (["winken", "jubeln", "tanzen", "ruhe"] if k % 2 else ["ruhe", "winken", "jubeln"]):
				if ap.has_animation(a):
					ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
					ap.play(a)
					break
		_familie.append(m)

func kind_nah(p: Vector3) -> bool:
	return kind == K.WARTET and p.distance_to(_kindbild.position) < 2.6

func aufforderung(s: Spieler) -> String:
	if kind_nah(s.ort):
		return "E: Das Kind auf die Schultern nehmen"
	if kind == K.GETRAGEN and _traeger == s.id:
		return "Bring das Kind zum Infozelt mit dem großen i"
	return ""

func benutzen(st: Steuerung) -> bool:
	if st.benutzen_neu and kind_nah(welt.ich.ort):
		kind_nehmen.rpc_id(1)
		return true
	return false

@rpc("any_peer", "call_local", "reliable")
func kind_nehmen() -> void:
	if Spiel.bin_gastgeber() and kind == K.WARTET:
		_kind_genommen.rpc(welt._absender())

@rpc("authority", "call_local", "reliable")
func _kind_genommen(wer: int) -> void:
	kind = K.GETRAGEN
	_traeger = wer
	_zeigt = 1.5
	Klang.spiele("kind_kopfhoerer", _kindbild.position)

@rpc("authority", "call_local", "reliable")
func _kind_daheim() -> void:
	kind = K.DAHEIM
	_familie_stellen()
	Klang.spiele("familie", Vector3(Festplatz.INFO.x, welt.gelaende.hoehe(Festplatz.INFO.x, Festplatz.INFO.y) + 1.0, Festplatz.INFO.y))
	welt.effekte.zeigen("konfetti", _kindbild.position + Vector3.UP)
	platz().jubeln(3.0)
	welt.hinweis.emit("„Da bist du ja!“ Eine sehr große Familie drückt euch alle nacheinander. Das Kind winkt euch ab jetzt immer.")
	Spiel.stand.rocko["kind"] = true
	if Spiel.bin_gastgeber():
		Spiel.bonus_geben(Spiel.fund_einnahmen() * float(_zahlen()["raubzug"].get("lohn_s", 15.0)))

func _kind_schritt(dt: float) -> void:
	if _kindbild == null:
		return
	var g := welt.gelaende
	match kind:
		K.WARTET:
			_kindbild.position = Vector3(kind_ort.x, g.hoehe(kind_ort.x, kind_ort.y) + g.versatz(kind_ort.x, kind_ort.y), kind_ort.y)
			_kindbild.rotation.y += dt * 0.4 * sin(Time.get_ticks_msec() * 0.0007)
		K.GETRAGEN:
			var s: Spieler = welt.spieler.get(_traeger)
			if s == null or not s.im_nabel(): # wer geht, setzt es wieder ab
				kind = K.WARTET
				return
			_zeigt -= dt
			_kindbild.visible = not s.lokal
			_kindbild.position = s.ort + Vector3.UP * (2.05 + g.versatz(s.ort.x, s.ort.z)) + Vector3(sin(s.gier), 0, cos(s.gier)) * 0.25
			_kindbild.rotation.y = s.gier + PI
			if s.lokal and _zeigt <= 0.0:
				_zeigt = KIND_ZEIGT_S
				Klang.spiele_flach("kind_kopfhoerer", 1.0, 0.8)
				var d := Festplatz.INFO - Vector2(s.ort.x, s.ort.z)
				var links := (Vector2(-cos(s.gier), sin(s.gier))).dot(d) > 0.0
				if randf() < 0.65: # meistens zeigt es in die falsche Richtung
					links = not links
				welt.hinweis.emit("Das Kind zeigt nach %s." % ("links" if links else "rechts"))
			if Spiel.bin_gastgeber() and Vector2(s.ort.x, s.ort.z).distance_to(Festplatz.INFO * 0.82) < DAHEIM_M:
				_kind_daheim.rpc()
		K.DAHEIM:
			var o := Festplatz.INFO * 0.70
			_kindbild.visible = true
			_kindbild.position = Vector3(o.x, g.hoehe(o.x, o.y) + g.versatz(o.x, o.y) + 0.12 * absf(sin(Time.get_ticks_msec() * 0.005)), o.y)
			if welt.ich:
				_kindbild.rotation.y = lerp_angle(_kindbild.rotation.y, atan2(welt.ich.ort.x - o.x, welt.ich.ort.z - o.y), minf(1.0, dt * 3.0))
	for m in _familie:
		var o: Vector2 = m.get_meta("ort")
		m.position = Vector3(o.x, g.hoehe(o.x, o.y) + g.versatz(o.x, o.y), o.y)
		m.rotation.y = atan2(Festplatz.INFO.x * 0.70 - o.x, Festplatz.INFO.y * 0.70 - o.y)

# ---------- Der Finger surft ----------

## Sechs volle Nester, der Reihe nach von links nach rechts, damit er sie auf seinem Weg streift
func _nester_suchen() -> PackedInt64Array:
	var br := welt.schichtwelt.brocken
	var l := []
	for k in br.liste.size():
		if br.liste[k].frei and br.liste[k].arbeit < 0.5:
			l.append(k)
	l.sort_custom(func(a: int, b: int) -> bool: return absf(br.liste[a].z - 1.0) < absf(br.liste[b].z - 1.0))
	l = l.slice(0, FINGER_NESTER)
	l.sort_custom(func(a: int, b: int) -> bool: return br.liste[a].x < br.liste[b].x)
	return PackedInt64Array(l)

func _surfen(dt: float) -> void:
	var g := welt.gelaende
	var vor := uhr - dt
	var t := clampf((uhr - FINGER_AB_S) / (FINGER_BIS_S - FINGER_AB_S), 0.0, 1.0)
	var x := lerpf(-13.0, 13.0, t)
	var z := 1.0 + 3.0 * sin(t * 5.0)
	var boden := g.hoehe(clampf(x, -14.0, 14.0), z)
	if vor < FINGER_AB_S * 0.55 and uhr >= FINGER_AB_S * 0.55:
		Klang.spiele_flach("finger_faellt")
		welt.ich.wackeln(0.7)
	if vor < FINGER_AB_S and uhr >= FINGER_AB_S:
		welt.hinweis.emit("Tausend Hände heben ihn hoch und reichen ihn einmal über das ganze Festival!")
		Klang.spiele_flach("menge_jubel_gross")
		platz().jubeln(FINGER_BIS_S - FINGER_AB_S)
	Klang.schleife("finger_getragen", 0.8 if t > 0.0 and t < 1.0 else 0.0)
	var faellt := smoothstep(0.0, FINGER_AB_S * 0.6, uhr)
	var weg := smoothstep(FINGER_BIS_S, FINGER_S, uhr)
	var lage := smoothstep(FINGER_AB_S * 0.3, FINGER_AB_S, uhr) * (1.0 - weg)
	_finger.position = Vector3(x, boden + lerpf(30.0, 3.4, faellt) + 0.35 * sin(uhr * 5.0) * lage + 40.0 * weg * weg, z)
	# Er liegt quer und wackelt vor Vergnügen
	_finger.rotation = Vector3(0.3 * sin(uhr * 2.3) * lage, 0.3 * sin(uhr * 1.1), PI * 0.46 * lage + 0.10 * sin(uhr * 7.0) * lage)
	if Spiel.bin_gastgeber() and _gestreift < _nester.size() and t > (_gestreift + 0.7) / (_nester.size() + 0.4):
		var br := welt.schichtwelt.brocken as Mottennester
		var k := _nester[_gestreift]
		_gestreift += 1
		if br.liste[k].frei: # zwei Schübe auf einmal
			br.arbeiten(k, br.voll * Spiel.bal.flocke(15) * br.haerte * 2.0 / Festival.SCHUEBE, 1.0, _finger.position)
	if uhr >= FINGER_S:
		_finger.visible = false
		Klang.schleife("finger_getragen", 0.0)
		art = E.NICHTS

# ---------- Die Ballade ----------

func _spielen() -> void:
	if uhr > 1.6 and not _musik:
		_musik = true
		Klang.spiele_flach("musik_15_ballade")
	if uhr > 1.0:
		welt.takt.stumm = true
	_spot.light_energy = 9.0 * _leise
	_spot.position = Vector3(Festplatz.BUEHNE.x, welt.gelaende.hoehe(0, -10) + 13.0, Festplatz.BUEHNE.y + 9.0)
	_spot.look_at(_spot.position + Vector3(0, -12.0, -9.0))
	platz().licht_hoch = maxf(platz().licht_hoch, 0.7 * _leise) if uhr < 40.0 else 0.7 * _leise
	if uhr >= float(_zahlen()["ballade_s"]):
		_spot.light_energy = 0.0
		platz().licht_hoch = 0.0
		welt.takt.stumm = false
		platz().jubeln(4.0)
		Klang.spiele_flach("menge_jubel_gross", 1.0, 0.7)
		art = E.NICHTS

func _exit_tree() -> void:
	for n: String in ["regen_warm", "finger_getragen"]:
		Klang.schleife(n, 0.0)
	if art == E.BALLADE:
		welt.takt.stumm = false
