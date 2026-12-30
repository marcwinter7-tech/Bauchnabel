class_name Amboss
extends Node3D
## Das Ende der Wolkenwolle: Alle übrigen Gewitter ziehen zu einem einzigen Amboss zusammen, der nicht anfangen kann zu regnen.
## Zwölf Blitze helfen ihm. Dann regnet er sich aus, es wird vollkommen still, und unter einem liegt ein Spiegel.

enum P {WARTET, SAMMELN, PAUSE, REGEN, STILLE, SPIEGEL, HINEIN, WEG}

const MITTE := Vector3(0, -57, -66)
const GROSS := Vector3(62, 46, 50)
const KOMMT_S := 7.0
const PAUSE_S := 3.2
const REGEN_S := 20.0
const STILLE_S := 7.0
const HINEIN_S := 5.0
const SPIEGEL_S := 25.0               # ab hier geht es weiter, sobald alle dabei waren, sonst höchstens
const SPIEGEL_HOECHSTENS_S := 60.0
const RESTE: Array[Vector3] = [Vector3(-9, -79, -8), Vector3(9, -80, 6), Vector3(-26, -70, 10), Vector3(25, -72, -8), Vector3(0, -68, 28), Vector3(-15, -62, -26)] # hier holt man die Blitze
const KETTE_DUNKEL := 0.8

var welt: Welt
var phase := P.WARTET
var uhr := 0.0
var ladungen := 0                     # von Spielern gebracht
var wartet := 0.0
var hilft := 0
var _bild: Node3D
var _teile: Array[Node3D] = []
var _reste: Array[Node3D] = []
var _regen: MeshInstance3D
var _regenstoff: ShaderMaterial
var _wasser: MeshInstance3D
var _wasser_y := -80.0
var _da := 0.0
var _hell := 0.0
var _ringe: Array = []                # Vector4 je Ring
var _drin: Dictionary = {}
var _schaf_war := false
var _dreh := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Amboss"
	ladungen = int(d.get("ladungen", 0))
	if Spiel.stand.unten_offen():
		phase = P.WEG
		_wasser_bauen()
		_da = 1.0
	for k in 6:
		_ringe.append(Vector4.ZERO)

func packen() -> Dictionary:
	return {"ladungen": ladungen, "phase": phase, "uhr": uhr if laeuft() else 0.0}

func auspacken(d: Dictionary) -> void:
	ladungen = int(d["ladungen"])
	if int(d["phase"]) > P.WARTET and phase == P.WARTET:
		_beginnt()
		_weiter(int(d["phase"]) as P)
		uhr = float(d["uhr"])

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

func gespiegelt() -> bool:
	return phase in [P.SPIEGEL, P.HINEIN, P.WEG] or _da > 0.4

## 1 = kein Laut mehr
func still() -> float:
	if phase == P.WARTET:
		return 0.0
	return {P.SAMMELN: 0.3, P.PAUSE: 1.0, P.REGEN: 0.8}.get(phase, 1.0)

func schleier() -> float:
	return smoothstep(0.55, 0.95, uhr / HINEIN_S) if phase == P.HINEIN else 1.0 - smoothstep(0.0, 1.6, uhr) if phase == P.WEG and uhr < 1.6 and _dreh > 0.0 else 0.0

func nacht() -> float:
	return 1.0 if phase == P.HINEIN or phase == P.WEG else 0.0

func zusammen() -> int:
	return mini(Wolken.amboss_voll(Spiel.bal), ladungen + hilft)

func standhoehe() -> float:
	return _wasser_y if gespiegelt() else -INF

func aufforderung(s: Spieler) -> String:
	if phase == P.SAMMELN and uhr > KOMMT_S:
		if not Spiel.frei("blitz"):
			return "Der Amboss kann nicht anfangen. Gleich helfen die Milben.  %d von 12" % zusammen()
		if s.werkzeug != "blitzgabel":
			return "2 drücken: Blitzgabel nehmen. Der Amboss braucht zwölf Blitze!  %d von 12" % zusammen()
		if s.blitzgabel.glas.is_empty():
			return "Fangt Blitze aus den kleinen grauen Wolken!  %d von 12" % zusammen()
		return "Linke Maustaste: Blitz zum Amboss schicken!  %d von 12" % zusammen()
	if phase == P.SPIEGEL and uhr > 3.0:
		return "E: Hineinfallen lassen" if not _drin.has(s.id) else "Warten auf die anderen …"
	return ""

# ---------- Ablauf ----------

func _process(dt: float) -> void:
	uhr += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and not Spiel.stand.unten_offen() and not Nieser.ist_alt(Spiel.stand, 19) and not welt.kitzel.lacht() and not welt.schichtwelt.wolken.ereignisse.laeuft() and not welt.traeume.laeuft():
				_beginnt_melden.rpc()
		P.SAMMELN: _sammeln(dt)
		P.PAUSE:
			if uhr > PAUSE_S:
				_weiter(P.REGEN)
				Klang.spiele_flach("amboss_aaah")
				_regen_bauen()
		P.REGEN: _regnen(dt)
		P.STILLE: _still_sein(dt)
		P.SPIEGEL: _spiegeln(dt)
		P.HINEIN: _hinein(dt)
		P.WEG:
			if uhr < 3.0 and _dreh > 0.0:
				welt.ich.schunkeln = 0.0
	if _bild and phase in [P.SAMMELN, P.PAUSE, P.REGEN]:
		_bild_zeigen(dt)
	if _wasser:
		_wasser_zeigen(dt)

func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0

@rpc("authority", "call_local", "reliable")
func _beginnt_melden() -> void:
	_beginnt()

func _beginnt() -> void:
	if phase != P.WARTET:
		return
	_weiter(P.SAMMELN)
	wartet = 0.0
	hilft = 0
	_bild_bauen()
	var b := welt.schichtwelt.brocken as Gewitterberge
	b.laeuft_zum = MITTE
	for k in RESTE.size():
		var m := WolkenPlatzhalter.woelkchen("GewitterNah%d" % (k % 5))
		add_child(m)
		m.position = RESTE[k]
		m.scale = Vector3.ONE * 3.2
		WolkenPlatzhalter.laune_setzen(m, 0.15, 0.4)
		_reste.append(m)
	Klang.spiele_flach("amboss_luft_1", 0.8, 0.8)
	welt.hinweis.emit("Alle Gewitter ziehen zusammen. Der Amboss möchte regnen, aber er kann nicht anfangen.")

## Geht von selbst auf, wenn man das Ende schon kennt
func von_selbst() -> void:
	if phase == P.WARTET:
		_beginnt()
	ladungen = Wolken.amboss_voll(Spiel.bal)

func _bild_bauen() -> void:
	_bild = Node3D.new()
	add_child(_bild)
	_bild.position = MITTE
	for d: Array in [[Vector3(0, -0.12, 0), Vector3(0.62, 0.9, 0.7), 0], [Vector3(0.0, 0.33, 0.0), Vector3(1.15, 0.30, 0.95), 2], [Vector3(-0.30, 0.28, 0.05), Vector3(0.62, 0.34, 0.7), 1], [Vector3(0.32, 0.26, -0.05), Vector3(0.62, 0.36, 0.7), 3], [Vector3(0.05, -0.40, 0.08), Vector3(0.85, 0.30, 0.8), 4]]:
		var m := WolkenPlatzhalter.woelkchen("GewitterNah%d" % d[2])
		_bild.add_child(m)
		m.position = d[0] * GROSS
		m.scale = d[1] * GROSS
		WolkenPlatzhalter.laune_setzen(m, 0.02)
		(m.material_override as ShaderMaterial).set_shader_parameter("ader_mass", 0.022) # großes, weiches Leuchten, keine Flecken
		(m.material_override as ShaderMaterial).set_shader_parameter("ader_weich", 0.22)
		(m.material_override as ShaderMaterial).set_shader_parameter("dunst", 0.35) # schwarzblau, auch auf die Entfernung
		_teile.append(m)
	_bild.scale = Vector3.ONE * 0.02

func _bild_zeigen(dt: float) -> void:
	var da := smoothstep(0.5, KOMMT_S, uhr) if phase == P.SAMMELN else 1.0
	var atmet := 0.0
	if phase == P.SAMMELN:
		atmet = 0.02 * sin(uhr * 0.9) + 0.012 * zusammen()
	elif phase == P.PAUSE:
		atmet = 0.17
	elif phase == P.REGEN:
		da = 1.0 - smoothstep(0.35, 0.95, uhr / REGEN_S)
	else:
		da = 0.0
	_bild.scale = Vector3.ONE * maxf(0.001, da * (1.0 + atmet))
	_bild.visible = da > 0.0
	_hell = lerpf(_hell, float(zusammen()) / Wolken.amboss_voll(Spiel.bal), 1.0 - exp(-dt * 1.2))
	var laune := 0.02 + 0.22 * _hell + (0.7 * smoothstep(0.0, 0.6, uhr / REGEN_S) if phase == P.REGEN else 0.0)
	for m in _teile:
		WolkenPlatzhalter.laune_setzen(m, laune, 0.05 + 0.62 * _hell + 0.04 * sin(uhr * 1.7 + m.position.x))
	var dunkel := 0.0
	if phase in [P.SAMMELN, P.PAUSE]:
		dunkel = KETTE_DUNKEL * da * (1.0 - 0.25 * _hell)
	elif phase == P.REGEN:
		dunkel = KETTE_DUNKEL * 0.75 * (1.0 - smoothstep(0.05, 0.7, uhr / REGEN_S))
	welt.schichtwelt.wolken.blick.dunkel = dunkel
	if phase == P.SAMMELN:
		Klang.schleife("gewitter_grummelt", 0.9 * da, 0.6)
		welt.vorwarnung = maxf(welt.vorwarnung, 0.2) # so tief, dass die Anzeige zittert

func _sammeln(dt: float) -> void:
	for k in _reste.size():
		_reste[k].position.y = RESTE[k].y + 0.5 * sin(uhr * 0.6 + k)
		_reste[k].rotation.y += dt * 0.1
	if not Spiel.bin_gastgeber() or uhr < KOMMT_S:
		return
	wartet += dt
	var h := Wolken.amboss_hilfe(Spiel.bal, wartet)
	if h > hilft:
		_stand.rpc(ladungen, h, Vector3(randf_range(-10, 10), -84, randf_range(-10, 10)))
	if not _schaf_war and zusammen() >= 6 and welt.schichtwelt.wolken.ereignisse.schaf_position() != Vector3.INF:
		_schaf_war = true # die kleine schwarze Wolke bringt auch einen
		_stand.rpc(ladungen + 1, hilft, welt.schichtwelt.wolken.ereignisse.schaf_position())
	if zusammen() >= Wolken.amboss_voll(Spiel.bal):
		_voll.rpc()

## Kann man hier einen Blitz aus einem der grauen Reste fangen?
func gibt_blitze(s: Spieler) -> bool:
	if phase != P.SAMMELN:
		return false
	for m in _reste:
		var d := m.position - s.auge()
		if d.length() < Blitzgabel.FANG_WEIT + 6.0 and d.angle_to(s.blick()) < 0.08 + 1.7 / maxf(d.length(), 1.0):
			return true
	return false

## Trifft ein losgelassener Blitz jetzt den Amboss?
func nimmt(s: Spieler) -> bool:
	return phase == P.SAMMELN and (MITTE - s.auge()).angle_to(s.blick()) < 0.65

func blitz_bringen(von: Vector3) -> void:
	_gebracht.rpc_id(1, von)

@rpc("any_peer", "call_local", "reliable")
func _gebracht(von: Vector3) -> void:
	if Spiel.bin_gastgeber() and phase == P.SAMMELN and von.is_finite() and zusammen() < Wolken.amboss_voll(Spiel.bal):
		_stand.rpc(ladungen + 1, hilft, von)

@rpc("authority", "call_local", "reliable")
func _stand(l: int, h: int, von: Vector3) -> void:
	if h > hilft and hilft == 0:
		welt.hinweis.emit("Die Milben helfen mit und bringen auch Blitze.")
	ladungen = l
	hilft = h
	welt.schichtwelt.wolken.blitz_zeigen(von, MITTE + (von - MITTE).limit_length(16.0), 0.5)
	Klang.spiele_flach("amboss_luft_%d" % clampi(zusammen(), 1, 12))

@rpc("authority", "call_local", "reliable")
func _voll() -> void:
	_weiter(P.PAUSE)
	for m in _reste:
		m.queue_free()
	_reste.clear()

func _regen_bauen() -> void:
	_regen = MeshInstance3D.new()
	_regen.mesh = Wolkenwolle.regennetz(420, 0.12, 12)
	_regenstoff = WolkenPlatzhalter.flugstoff(Color(1.0, 0.84, 0.58, 0.42), true)
	_regen.material_override = _regenstoff
	_regen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_regen.scale = Vector3(60, 60, 60)
	add_child(_regen)

func _regnen(_dt: float) -> void:
	var t := uhr / REGEN_S
	_regen.position = Vector3(welt.ich.ort.x, -92.0, welt.ich.ort.z)
	_regenstoff.set_shader_parameter("glut", smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.8, t))
	if fmod(uhr, 0.5) < _dt: # alles Lose wird zu Bächen und läuft zur Mitte
		for k in 8:
			var a := k * TAU / 8.0 + uhr
			var r := 4.0 + 1.5 * (k % 5)
			var o := Vector3(sin(a) * r, 0, cos(a) * r)
			o.y = welt.gelaende.hoehe(o.x, o.z)
			welt.fusselfeld.stossen(o, 2.5, -Vector3(o.x, 0, o.z).normalized() * 5.0 + Vector3.UP)
	if t >= 1.0:
		_regen.queue_free()
		_regen = null
		_bild.visible = false
		welt.schichtwelt.wolken.blick.dunkel = 0.0
		_wasser_bauen()
		_weiter(P.STILLE)

func _wasser_bauen() -> void:
	_wasser_y = -96.0
	for k in 24:
		var a := k * TAU / 24.0
		for r: float in [0.0, 7.0, 12.0, 16.0]:
			_wasser_y = maxf(_wasser_y, welt.gelaende.hoehe(sin(a) * r, cos(a) * r))
	_wasser_y += 0.25
	_wasser = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * 900.0
	_wasser.mesh = p
	_wasser.material_override = WolkenPlatzhalter.pfuetzenstoff()
	_wasser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wasser.position.y = _wasser_y
	add_child(_wasser)

func _still_sein(dt: float) -> void:
	Klang.schleife("tropfen_danach", 0.5 * smoothstep(0.0, 1.5, uhr) * smoothstep(STILLE_S, STILLE_S - 2.0, uhr))
	_da = smoothstep(1.0, 5.5, uhr)
	for s: Spieler in [welt.ich]: # wer tiefer steht, wird sanft gehoben
		if s.im_nabel() and s.ort.y < _wasser_y and _da > 0.2:
			s.ort.y = move_toward(s.ort.y, _wasser_y, dt * 4.0)
			s.tempo.y = 0.0
			s.am_boden = true
	if uhr > STILLE_S:
		_weiter(P.SPIEGEL)
		welt.hinweis.emit("Unter euch spiegeln sich Sterne. Oben ist kein einziger.")

func ring(o: Vector3) -> void:
	_ringe.pop_front()
	_ringe.append(Vector4(o.x, o.z, 0.0, 1.0))
	Klang.spiele("spiegel_ring", o, 1.0, 0.7)

func _spiegeln(_dt: float) -> void:
	var ich := welt.ich
	if ich.am_boden and ich.tempo.length() > 1.0 and fmod(uhr, 1.1) < _dt:
		ring(ich.ort)
	if ich.steuerung.benutzen_neu and uhr > 3.0 and not _drin.has(ich.id):
		_hineinfallen.rpc()
	if Spiel.bin_gastgeber():
		var alle: bool = welt.spieler.keys().all(func(id: int) -> bool: return _drin.has(id))
		if alle or uhr > (SPIEGEL_S if _drin.is_empty() else SPIEGEL_HOECHSTENS_S):
			_alle_hinein.rpc()

@rpc("any_peer", "call_local", "reliable")
func _hineinfallen() -> void:
	var s: Spieler = welt.spieler.get(welt._absender())
	if s and phase == P.SPIEGEL:
		_drin[s.id] = true
		ring(s.ort)

@rpc("authority", "call_local", "reliable")
func _alle_hinein() -> void:
	_weiter(P.HINEIN)
	_dreh = 0.001
	ring(welt.ich.ort)

## Einen Augenblick lang ist oben unten: Das Bild dreht sich um, dann wird es dunkel.
func _hinein(_dt: float) -> void:
	var t := uhr / HINEIN_S
	var ich := welt.ich
	if ich.im_nabel():
		ich.tempo = Vector3.ZERO
		if Einstellungen.hole("wackeln"):
			_dreh = PI * smoothstep(0.1, 0.8, t)
			ich.schunkeln = _dreh
		ich.nick = lerpf(ich.nick, -0.9, 0.03)
	if t >= 1.0:
		ich.schunkeln = 0.0
		_dreh = 1.0
		_weiter(P.WEG)
		if Spiel.bin_gastgeber():
			welt.durchbruch()

func _wasser_zeigen(dt: float) -> void:
	for k in _ringe.size():
		if _ringe[k].w > 0.0:
			_ringe[k].z += dt
			if _ringe[k].z > 9.0:
				_ringe[k] = Vector4.ZERO
	var s := _wasser.material_override as ShaderMaterial
	s.set_shader_parameter("da", _da)
	s.set_shader_parameter("sterne", smoothstep(0.5, 1.0, _da) if phase != P.STILLE else smoothstep(4.0, STILLE_S, uhr))
	s.set_shader_parameter("ringe", PackedVector4Array(_ringe))
	_wasser.visible = _da > 0.01 and welt.ich.ort.y < Gelaende.DECKE + 4.0

func _exit_tree() -> void:
	if welt and welt.ich:
		welt.ich.schunkeln = 0.0
	Klang.schleife("tropfen_danach", 0.0)
