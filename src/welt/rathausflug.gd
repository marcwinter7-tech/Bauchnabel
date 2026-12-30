class_name Rathausflug
extends Node3D
## Das Ende der Kleinstadt: Zweihundert Ballons heben das Rathaus. Sechs Seile anbinden, es sinkt wieder, und dann schiebt
## der Finger, der einen immer gejagt hat, ganz vorsichtig an. Wo es stand, geht es weiter hinunter, auf Wolken zu.

enum P {WARTET, SEILE, SINKT, PULVER, SCHIEBT, STEIGT, KLAPS, OFFEN, WEG}

const STELLE_R := 3.9                  # so weit vor der Wand stehen die Haken unten bereit
const NAH := 2.0
const SINKT_S := 9.0
const PULVER_S := 25.0                 # streut niemand, kommt die Hand von selbst
const SCHIEBT_S := 5.0
const STEIGT_S := 12.0
const HOCH_M := 34.0
const KLAPS_S := 9.0
const OFFEN_S := 4.5
const LOCH_R := 7.0
const TIEF := 34.0
const SEIL_HOCH := 13.0

var welt: Welt
var phase := P.WARTET
var uhr := 0.0
var hoch := 0.0
var gebunden := PackedByteArray([0, 0, 0, 0, 0, 0])
var haus: Node3D
var _seile: Array[Seil] = []
var _haken: Array[Node3D] = []
var _hilfe := 0.0
var _gekratzt := false
var _geklatscht := false
var _steine: Array = []                # [Bild, Ort, Tempo]
var _wolken: MultiMeshInstance3D
var _gezaehlt := 0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Rathausflug"
	for k in 6:
		gebunden[k] = int((d.get("seile", []) as Array)[k]) if k < (d.get("seile", []) as Array).size() else 0
	haus = Stadtnetz.rathaus()
	add_child(haus)
	if Spiel.stand.unten_offen():
		phase = P.WEG
		haus.visible = false
	_stellen()

func packen() -> Dictionary:
	return {"seile": Array(gebunden)}

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

## Steht das Rathaus noch auf dem Markt?
func steht() -> bool:
	return phase < P.STEIGT

func _zahlen() -> Dictionary:
	return Kleinstadt.zahlen(Spiel.bal)["rathaus"]

func _fehlen() -> int:
	return 6 - gebunden.count(1)

func _stelle(k: int) -> Vector3:
	var a := (k + 0.5) * TAU / 6.0
	var p := Vector3(sin(a) * STELLE_R, 0, cos(a) * STELLE_R)
	p.y = welt.gelaende.hoehe(p.x, p.z)
	return p

func _stellen() -> void:
	haus.position = Vector3(Kleinstadtwelt.RATHAUS.x, welt.schichtwelt.masse.hoehe(0, 0) - 0.3 + hoch, Kleinstadtwelt.RATHAUS.y) if steht() else Vector3(0, haus.position.y, 0)

func _process(dt: float) -> void:
	uhr += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and not Spiel.stand.unten_offen() and not Nieser.ist_alt(Spiel.stand, 18) and not welt.kitzel.lacht() and not welt.schichtwelt.kleinstadt.ereignisse.laeuft():
				_weiter.rpc(P.SEILE)
		P.SEILE: _anbinden(dt)
		P.SINKT:
			hoch = 1.3 * sin(clampf(uhr / 5.0, 0.0, 1.0) * PI) if uhr < 5.0 else 0.0
			if uhr > SINKT_S and Spiel.bin_gastgeber():
				_weiter.rpc(P.PULVER)
		P.PULVER:
			if Spiel.bin_gastgeber() and (_gekratzt or uhr > PULVER_S):
				_weiter.rpc(P.SCHIEBT)
		P.SCHIEBT:
			hoch = 2.6 * smoothstep(1.2, SCHIEBT_S, uhr)
			if uhr > SCHIEBT_S and Spiel.bin_gastgeber():
				_weiter.rpc(P.STEIGT)
		P.STEIGT:
			var t := clampf(uhr / STEIGT_S, 0.0, 1.0)
			hoch = 2.6 + HOCH_M * t * t
			if uhr > STEIGT_S and Spiel.bin_gastgeber():
				_weiter.rpc(P.KLAPS)
		P.KLAPS:
			_klatschen()
			if uhr > KLAPS_S and Spiel.bin_gastgeber():
				_weiter.rpc(P.OFFEN)
		P.OFFEN:
			if uhr > OFFEN_S:
				_durch()
	if welt.schichtwelt.kleinstadt == null: # gerade ging es hinunter in Schicht 19
		return
	if phase != P.WEG:
		haus.position.y = welt.schichtwelt.masse.hoehe(0, 0) - 0.3 + hoch if steht() else -50.3 + hoch
		haus.rotation.z = 0.02 * sin(uhr * 1.3) * clampf(hoch, 0.0, 1.0)
		haus.visible = hoch < HOCH_M
	_seile_spannen(dt)
	var ballons := welt.schichtwelt.kleinstadt.leben.ballons
	var soll := -6.0 if phase in [P.SEILE, P.SINKT, P.PULVER, P.SCHIEBT] else hoch if phase == P.STEIGT else 30.0 if phase >= P.KLAPS else 0.0
	ballons.position.y = lerpf(ballons.position.y, soll, 1.0 - exp(-dt * 0.8))
	ballons.visible = ballons.position.y < 26.0
	_steine_fallen(dt)

@rpc("authority", "call_local", "reliable")
func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0
	var sk := welt.schichtwelt.kleinstadt
	match p:
		P.SEILE:
			sk.ereignisse.mitnehmen()
			_hilfe = 0.0
			_seile_bauen()
			Klang.spiele_flach("lautsprecher_0")
			Klang.spiele_flach("bereit")
			welt.einblendung.emit("Nur noch das Rathaus", "Zweihundert Ballons kommen herunter. Bindet die sechs Seile fest!")
		P.SINKT:
			Klang.spiele_flach("rathaus_knirscht")
			welt.ich.wackeln(0.6)
			welt.hinweis.emit("Es knirscht. Es hebt sich!")
			get_tree().create_timer(5.6, false).timeout.connect(func() -> void: welt.hinweis.emit("Es sinkt wieder. Jemand hat das Wichtigste vergessen …"))
		P.PULVER:
			_gekratzt = false
			welt.hinweis.emit("Streut Juckpulver unter die Kellertreppe! Den Rest macht der Finger.")
		P.SCHIEBT:
			Klang.spiele_flach("finger_pfeifen")
			sk.hand.fuehrt = _hand_schiebt
		P.STEIGT:
			Klang.spiele_flach("rathaus_steigt")
			sk.leben.jubeln(Vector3(0, -40, 0))
			welt.ich.wackeln(0.8)
			welt.einblendung.emit("Es fliegt!", "Die ganze Stadt ist unterwegs zum Südhang.")
		P.KLAPS:
			sk.hand.fuehrt = _hand_oben
			welt.hinweis.emit("Die Hand bleibt noch einen Moment. Spring und klatsch ab!")
		P.OFFEN:
			sk.hand.fuehrt = _hand_schlaeft
			_oeffnen()

# ---------- Anbinden ----------

func _seile_bauen() -> void:
	if not _seile.is_empty():
		return
	for k in 6:
		var s := Seil.new()
		s.dicke = 0.07
		add_child(s)
		_seile.append(s)
		var h := Node3D.new()
		add_child(h)
		RockoPlatzhalter.teil(h, RockoPlatzhalter.reif(0.24, 0.06), "Messing", Vector3(0, 1.25, 0))
		RockoPlatzhalter.teil(h, RockoPlatzhalter.reif(0.55, 0.04), "Senf", Vector3(0, 0.08, 0))
		_haken.append(h)

func nah(p: Vector3) -> int:
	if phase != P.SEILE:
		return -1
	for k in 6:
		if gebunden[k] == 0 and Vector2(p.x, p.z).distance_to(Vector2(_stelle(k).x, _stelle(k).z)) < NAH:
			return k
	return -1

func _anbinden(dt: float) -> void:
	hoch = 0.08 * gebunden.count(1)
	_hilfe += dt
	if not Spiel.bin_gastgeber():
		return
	if _fehlen() == 0:
		if uhr > 1.6:
			_weiter.rpc(P.SINKT)
	elif Kleinstadt.helfen(Spiel.bal, _hilfe):
		_hilfe -= 1.5 # die Milben binden den Rest fest, eins nach dem anderen
		_binden(gebunden.find(0))

@rpc("any_peer", "call_local", "reliable")
func binden(k: int) -> void:
	if Spiel.bin_gastgeber() and phase == P.SEILE and k >= 0 and k < 6 and gebunden[k] == 0:
		_binden(k)

func _binden(k: int) -> void:
	_gebunden.rpc(k)

@rpc("authority", "call_local", "reliable")
func _gebunden(k: int) -> void:
	gebunden[k] = 1
	uhr = 0.0
	Klang.spiele("knoten_zieht" if Klang.kennt("knoten_zieht") else "plopp", _stelle(k))
	welt.effekte.zeigen("staub", haus.position + Vector3.UP * 7.0)
	welt.ich.wackeln(0.25)
	_gezaehlt += 1
	var zahl: Array = ["Eins!", "Zwei!", "Vier! … Nein. Drei!", "Vier, fünf … noch mal von vorn.", "Fünf. Glaube ich.", "Sechs! Alle dran!"]
	Klang.spiele_flach("lautsprecher_%d" % (2 if _gezaehlt == 4 else 3 if _gezaehlt == 6 else 4), 1.0, 0.7)
	welt.hinweis.emit("Aus dem Lautsprecher: „%s“" % zahl[clampi(gebunden.count(1) - 1, 0, 5)])

func _seile_spannen(dt: float) -> void:
	if _seile.is_empty():
		return
	var oben := welt.schichtwelt.kleinstadt.leben.ballons.position.y
	for k in 6:
		var da := phase <= P.STEIGT and haus.visible
		_seile[k].visible = da
		_haken[k].visible = phase == P.SEILE and gebunden[k] == 0
		if not da:
			continue
		var st := _stelle(k)
		var h := haus.find_child("Seil_%d" % (k + 1), true, false) as Node3D
		var a := (k + 0.5) * TAU / 6.0
		var auf := Vector3(sin(a) * 6.5, -50.0 + SEIL_HOCH + 3.0 + maxf(0.0, oben + 6.0) + sin(uhr * 0.8 + k) * 0.25, cos(a) * 6.5)
		_haken[k].position = st
		if gebunden[k]:
			_seile[k].spannen(h.global_position, auf, 0.9 if phase >= P.SINKT else 0.6, dt)
		else:
			_seile[k].spannen(st + Vector3.UP * 1.25, auf, 0.2, dt)

# ---------- Die Hand ----------

## Alle streuen unter die Kellertreppe: Ist die Stelle nah genug, geht es los.
func gestreut(o: Vector3) -> void:
	if phase == P.PULVER and uhr > 0.8 and Vector2(o.x, o.z).distance_to(Kleinstadtwelt.RATHAUS) < 6.5:
		_gekratzt = true

func _hand_schiebt(_dt: float) -> Vector3:
	var h := welt.schichtwelt.kleinstadt.hand
	h.fluglage = smoothstep(0.0, 1.2, uhr) if phase == P.SCHIEBT else 1.0
	if phase == P.SCHIEBT: # von oben, seitlich herein, dann unter den Keller
		var t := smoothstep(0.0, 1.4, uhr)
		return Vector3(lerpf(5.0, 0.0, t), lerpf(-20.0, haus.position.y - 1.4, t), lerpf(6.0, 1.0, t))
	return Vector3(0, minf(haus.position.y - 1.4, -40.0), 1.0)

func _hand_oben(_dt: float) -> Vector3:
	welt.schichtwelt.kleinstadt.hand.fluglage = 1.0
	return Vector3(0, lerpf(-40.0, welt.schichtwelt.masse.hoehe(0, 0) + 2.9, smoothstep(0.0, 2.0, uhr)) + 0.12 * sin(uhr * 2.0), 1.0)

func _hand_schlaeft(_dt: float) -> Vector3:
	var h := welt.schichtwelt.kleinstadt.hand
	h.fluglage = 1.0 - smoothstep(0.5, 2.5, uhr)
	return Vector3(lerpf(0.0, 13.0, smoothstep(0.0, 3.0, uhr)), lerpf(-46.0, -30.0, smoothstep(0.0, 1.8, uhr)) + 24.0 * smoothstep(2.5, 4.5, uhr), 1.0)

func _klatschen() -> void:
	var ich := welt.ich
	if _geklatscht or uhr < 2.0 or not ich.im_nabel() or ich.am_boden:
		return
	if Vector2(ich.ort.x, ich.ort.z).length() < 4.2 and ich.tempo.y > 0.0:
		_geklatscht = true
		_klaps.rpc()

@rpc("any_peer", "call_local", "reliable")
func _klaps() -> void:
	var s: Spieler = welt.spieler.get(welt._absender())
	if s == null:
		return
	Klang.spiele("hand_klatscht_ab", s.ort)
	welt.effekte.zeigen("konfetti", s.ort + Vector3.UP * 1.5)
	if s.lokal:
		s.schleudern(Vector3(0, 9.0, 0))
		s.kopfstoss(Vector3(0, 1.5, 0))
		welt.hinweis.emit("Abgeklatscht! Mit einer Hand, so groß wie ein Haus.")

# ---------- Das Loch ----------

func _oeffnen() -> void:
	phase = P.OFFEN
	uhr = 0.0
	haus.visible = false
	var sw := welt.schichtwelt
	Klang.spiele_flach("stein_faellt")
	welt.ich.wackeln(0.8)
	var z := RandomNumberGenerator.new()
	z.seed = 1819
	for k in 34: # Pflastersteine, der letzte fällt ganz allein
		var a := z.randf() * TAU
		var r := LOCH_R * sqrt(z.randf())
		var m := RockoPlatzhalter.teil(self, RockoPlatzhalter.kasten(0.8, 0.45, 0.8), "Creme" if k % 3 else "Petrol", Vector3(sin(a) * r, sw.masse.hoehe(sin(a) * r, cos(a) * r), cos(a) * r), Vector3(0, z.randf() * 3.0, 0))
		_steine.append([m, m.position, Vector3.ZERO, 0.2 + 1.6 * r / LOCH_R if k else 3.4])
	sw.masse.mulde(LOCH_R, -sw.thema.tiefe - TIEF)
	sw.decke.leeren()
	sw.raum.tiefer(-sw.thema.tiefe - TIEF - 6.0)
	sw.bild.alles_neu()
	_wolken_bauen()

func _steine_fallen(dt: float) -> void:
	for s: Array in _steine:
		s[3] -= dt
		if s[3] > 0.0:
			continue
		s[2].y = maxf(s[2].y - 9.0 * dt, -30.0)
		s[1] += s[2] * dt
		s[0].position = s[1]
		s[0].rotation += Vector3(0.9, 0.2, 0.6) * dt
		s[0].visible = s[1].y > -welt.schichtwelt.thema.tiefe - TIEF

## Man schaut durch das Loch hinunter auf Wolken, von oben.
func _wolken_bauen() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = RockoPlatzhalter.kugel(1.0)
	mm.instance_count = 160
	var z := RandomNumberGenerator.new()
	z.seed = 19
	for k in mm.instance_count:
		var a := z.randf() * TAU
		var r := 16.0 * sqrt(z.randf())
		var g := z.randf_range(1.2, 3.4)
		mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(g * 1.3, g * 0.7, g * 1.3)), Vector3(sin(a) * r, -50.0 - TIEF + z.randf_range(-1.0, 2.5), cos(a) * r)))
	_wolken = MultiMeshInstance3D.new()
	_wolken.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f4f6ff")
	m.emission_enabled = true
	m.emission = Color("aebfe6")
	m.emission_energy_multiplier = 0.55
	m.roughness = 1.0
	_wolken.material_override = m
	add_child(_wolken)

func _durch() -> void:
	phase = P.WEG
	uhr = 0.0
	welt.schichtwelt.kleinstadt.hand.fuehrt = Callable()
	if Spiel.bin_gastgeber():
		welt.durchbruch()
	if not Riese.geht_tiefer(Spiel.bal, 18): # Schicht 19 gibt es noch nicht: Der Wind trägt alle wieder hinauf
		welt.einblendung.emit("Wolken, von oben", "Hier unten beginnt bald die Wolkenwolle.")
		_hinaus_uhr = 5.0

var _hinaus_uhr := -1.0

func _physics_process(dt: float) -> void:
	if _hinaus_uhr <= 0.0:
		return
	var ich := welt.ich
	if ich.im_nabel() and ich.ort.y < -welt.schichtwelt.thema.tiefe - 6.0:
		_hinaus_uhr = 5.0
		Klang.spiele_flach("milben_husten", 0.5)
		welt.hinweis.emit("Ein warmer Wind trägt dich wieder ganz nach oben.")
		ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
		ich.ort.y = welt.gelaende.hoehe(ich.ort.x, ich.ort.z) + 7.0
		ich.schleudern(Vector3(0, 2, 0))

## In einer späteren Runde ist die Stadt nur eine Kulisse aus Pappe: Das Rathaus klappt um, und der Weg ist frei.
func von_selbst() -> void:
	if phase == P.WARTET:
		_oeffnen()

# ---------- E ----------

func aufforderung() -> String:
	if phase == P.SEILE:
		return "E: Seil festbinden" if nah(welt.ich.ort) >= 0 else "Noch %d Seile. Die Haken stehen rund ums Rathaus." % _fehlen() if _fehlen() > 0 else ""
	if phase == P.PULVER:
		return "Juckpulver ans Rathaus streuen (linke Maustaste)"
	if phase == P.KLAPS and uhr > 1.5 and not _geklatscht:
		return "Leertaste: abklatschen!"
	return ""

func benutzen(neu: bool) -> bool:
	var k := nah(welt.ich.ort)
	if neu and k >= 0:
		binden.rpc_id(1, k)
	return k >= 0 and neu
