class_name AufElf
extends Node3D
## Das Ende des Boxengrabens: Aus dem Boden fährt der Lautstärkeregler. Alle drehen, bei zehn klemmt er, daneben hat jemand mit
## Filzstift eine 11 gemalt. Klack. Stille. Eine Milbe hustet. Dann spielen hundert Boxen auf einmal, und der Boden reißt.

enum P {WARTET, STEIGT, DREHT, KLEMMT, STILL, DROP, SINKT, WEG}

const ORT := Vector2(0.0, -0.6)
const FREI_M := 5.4
const PLATZ_M := 4.5                  # so weit um die Mitte bleibt nichts Loses liegen
const RAEUMT_ALLE_S := 0.4
const STEIGT_S := 3.4
const KLEMMT_S := 4.2
const STILL_S := 3.4                  # vier Schläge Stille, dann hustet eine
const DROP_S := 6.6
const WUMM_S := 0.12
const REISST_S := 3.1
const SINKT_S := 4.6
const TIEF := 22.5                    # tiefer als die Festwiese, auf die man hinunterschaut
const NAH := 2.3
const LAUF_M := 3.95                  # so weit außen läuft man am Griff mit

var welt: Welt
var graben: Graben
var phase := P.WARTET
var uhr := 0.0
var schlaege := 0.0                   # so lange wurde schon gedreht
var _bild: Node3D
var _knopf: Node3D
var _winkel := 0.0
var _hoehe := 0.0
var _raste := 0
var _raeumt := 0.3
var _wartet := 0.0
var _haende: Dictionary = {}          # Spieler -> wann er zuletzt gedreht hat
var _griff := -1
var _milben: Array[Node3D] = []
var _boden0 := PackedFloat32Array()
var _membran := 0.0
var _sink_uhr := 0.0
var _welle := 0
var _blick: Node3D                    # das Festival unter dem Boden, unsichtbar vorbereitet

func aufbauen(w: Welt, g: Graben, d: Dictionary) -> void:
	welt = w
	graben = g
	name = "AufElf"
	schlaege = clampf(float(d.get("schlaege", 0.0)), 0.0, 40.0)
	if Spiel.stand.unten_offen():
		phase = P.WEG

func packen() -> Dictionary:
	return {"schlaege": snappedf(schlaege, 0.1)}

func welt_packen() -> Dictionary:
	return {"schlaege": schlaege, "phase": phase}

func auspacken(d: Dictionary) -> void:
	schlaege = float(d.get("schlaege", 0.0))
	if int(d.get("phase", P.WARTET)) in [P.STEIGT, P.DREHT, P.KLEMMT]:
		_beginnt()

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

func still() -> bool:
	return phase in [P.STILL, P.DROP, P.SINKT, P.WEG]

func _z() -> Dictionary:
	return Graben.zahlen()["elf"]

func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0

func _ort() -> Vector3:
	return Vector3(ORT.x, _hoehe, ORT.y)

func _process(dt: float) -> void:
	uhr += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and not Spiel.stand.unten_offen() and not Nieser.ist_alt(Spiel.stand, 14) and not welt.kitzel.lacht() and not welt.anfall.laeuft and welt.schichtwelt.ruhig():
				_beginnt.rpc()
		P.STEIGT: _steigen(dt)
		P.DREHT: _drehen(dt)
		P.KLEMMT:
			_mitlaufen(dt)
			if uhr > KLEMMT_S:
				_klack()
		P.STILL:
			if uhr > STILL_S - 1.5 and uhr - dt <= STILL_S - 1.5:
				Klang.spiele("husten_einzeln", Vector3(8.5, Boxengraben.TRIBUENE + 1.0, 3.0))
			if uhr > STILL_S:
				_wumm()
		P.DROP: _drop(dt)
		P.SINKT: _sinken(dt)
	if phase in [P.STEIGT, P.DREHT, P.KLEMMT] and Spiel.bin_gastgeber():
		_raeumt -= dt
		if _raeumt <= 0.0:
			_raeumt = RAEUMT_ALLE_S
			welt.schichtwelt.druck.platz_machen(ORT, PLATZ_M, phase == P.STEIGT)
	if _bild and phase != P.STEIGT:
		_bild.position = _ort() + Vector3.UP * welt.gelaende.versatz(ORT.x, ORT.y)

# ---------- Er kommt ----------

@rpc("authority", "call_local", "reliable")
func _beginnt() -> void:
	if phase != P.WARTET:
		return
	_weiter(P.STEIGT)
	_wartet = 0.0
	_bild = RockoPlatzhalter.modell("lautstaerkeregler")
	_knopf = _bild.find_child("Knopf", true, false)
	add_child(_bild)
	_raste = Boxengraben.raste(Spiel.bal, schlaege)
	_winkel = _soll()
	_knopf.rotation.y = _winkel
	_ebnen()
	_blick = Look.festivalblick(self)
	_blick.visible = false
	_bild.position = _ort() - Vector3.UP * 2.4
	Klang.spiele_flach("hebebuehne", 1.0, 0.7)
	welt.ich.wackeln(0.7)
	for k in 8:
		var a := k * TAU / 8.0
		welt.effekte.zeigen("staub", Vector3(ORT.x + sin(a) * 4.0, _hoehe, ORT.y + cos(a) * 4.0))
	if Spiel.bin_gastgeber(): # Türme, die im Weg stehen, reißt er auf dem Weg nach oben frei
		var tu := graben.tuerme
		for k in tu.liste.size():
			if Vector2(tu.liste[k].x, tu.liste[k].z).distance_to(ORT) < FREI_M and tu.liste[k].rest > 0.0:
				tu.arbeiten(k, tu.noetig() * 1.01, 0.0, _ort())

## Der Staub ringsum wird platt, sonst läge der Regler schief oder in der Luft.
func _ebnen() -> void:
	var m := welt.schichtwelt.masse
	var summe := 0.0
	var n := 0
	var felder := PackedInt32Array()
	for k in m.hoch.size():
		var l := Vector2((k % Masse.N) * Masse.M - Masse.HALB, (k / Masse.N) * Masse.M - Masse.HALB).distance_to(ORT)
		if l < FREI_M:
			felder.append(k)
			if l < 4.2:
				summe += m.hoch[k]
				n += 1
	_hoehe = summe / maxi(1, n)
	for k in felder:
		var l := Vector2((k % Masse.N) * Masse.M - Masse.HALB, (k / Masse.N) * Masse.M - Masse.HALB).distance_to(ORT)
		m.hoch[k] = maxf(m.boden[k], lerpf(_hoehe, m.hoch[k], smoothstep(4.3, FREI_M, l)))
		m.geaendert[k] = true

func _steigen(_dt: float) -> void:
	var t := smoothstep(0.0, 1.0, uhr / STEIGT_S)
	_bild.position = _ort() + Vector3.UP * (welt.gelaende.versatz(ORT.x, ORT.y) - 2.4 * (1.0 - t))
	_wegtragen()
	if uhr > STEIGT_S:
		_weiter(P.DREHT)
		welt.einblendung.emit("Lauter!", "Die Skala geht bis 10. Alle an die Griffe!")

## Wer genau darüber steht, fährt mit hoch und rutscht zum Rand.
func _wegtragen() -> void:
	var ich := welt.ich
	var d := Vector2(ich.ort.x, ich.ort.z) - ORT
	if ich.im_nabel() and d.length() < 4.3 and absf(ich.ort.y - _hoehe) < 2.0:
		var r := d.normalized() if d.length() > 0.05 else Vector2.RIGHT
		ich.ort += Vector3(r.x, 0, r.y) * get_process_delta_time() * 2.4

# ---------- Alle drehen ----------

func _soll() -> float:
	return GrabenPlatzhalter._winkel(minf(10.0, schlaege / float(_z()["schlaege_je_stufe"])))

func _griff_ort(k: int) -> Vector3:
	return (_bild.find_child("Griff_%d" % (k + 1), true, false) as Node3D).global_position

func _griff_nah(p: Vector3) -> int:
	if phase != P.DREHT or not welt.ich.im_nabel() or absf(p.y - _hoehe) > 2.2:
		return -1
	var best := -1
	for k in 4:
		var o := _griff_ort(k)
		var weit := Vector2(o.x - p.x, o.z - p.z).length()
		if weit < NAH and (best < 0 or weit < Vector2(_griff_ort(best).x - p.x, _griff_ort(best).z - p.z).length()):
			best = k
	return best

func aufforderung(ich: Spieler) -> String:
	if phase != P.DREHT:
		return ""
	if _griff >= 0:
		return "Drehen!  %d" % _raste
	return "E halten: Am Regler drehen" if _griff_nah(ich.ort) >= 0 else ""

func benutzen(st: Steuerung) -> bool:
	if phase != P.DREHT:
		return false
	if not st.benutzen:
		if _griff >= 0:
			_loslassen()
		return false
	if _griff < 0:
		_griff = _griff_nah(welt.ich.ort)
		if _griff < 0:
			return false
		welt.ich.gebunden = true
		welt._am_faden = true
	return true

func _loslassen() -> void:
	_griff = -1
	welt.ich.gebunden = false

@rpc("any_peer", "call_local", "unreliable_ordered")
func _dreht() -> void:
	_haende[welt._absender()] = uhr

func _drehen(dt: float) -> void:
	_mitlaufen(dt)
	if _griff >= 0:
		_dreht.rpc()
	var hilft := _wartet > float(_z()["hilfe_nach_s"])
	var zieht := false
	for wer: int in _haende:
		zieht = zieht or uhr - float(_haende[wer]) < 0.3
	if zieht or hilft:
		schlaege += dt / Klang.takt.schlag_s() * (1.0 if zieht else 0.8)
	else:
		_wartet += dt
	_milben_zeigen(zieht or hilft)
	var r := Boxengraben.raste(Spiel.bal, schlaege)
	if Spiel.bin_gastgeber():
		if _wartet > float(_z()["hoechstens_s"]):
			schlaege = 999.0
		if r != _raste:
			_gerastet.rpc(r, schlaege)

@rpc("authority", "call_local", "reliable")
func _gerastet(r: int, stand: float) -> void:
	if phase != P.DREHT:
		return
	schlaege = stand
	_raste = r
	Klang.spiele("regler_%d" % maxi(1, r), _ort())
	welt.hinweis.emit(["", "Eins …", "Zwei …", "Drei …", "Vier …", "Fünf …", "Sechs …", "Sieben!", "Acht!!", "Neun!!!", "ZEHN!"][clampi(r, 0, 10)])
	if r >= 7:
		welt.ich.wackeln(0.18 + 0.12 * (r - 6))
		graben.tuerme.bebt = 0.12 * (r - 6)
	if r >= 9:
		graben.buehne.jubeln(3.0)
	if r >= 10:
		_weiter(P.KLEMMT)
		schlaege = 10.0 * float(_z()["schlaege_je_stufe"])
		get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
			Klang.spiele("regler_klemmt", _ort())
			welt.hinweis.emit("Er klemmt. Alle sehen sich an."))
		get_tree().create_timer(2.6, false).timeout.connect(func() -> void: welt.hinweis.emit("Alle sehen auf die Elf."))

## Wer einen Griff hält, läuft mit ihm im Kreis.
func _mitlaufen(dt: float) -> void:
	_winkel = lerp_angle(_winkel, _soll() + (0.02 * sin(uhr * 38.0) if phase == P.KLEMMT and uhr > 0.8 and uhr < 2.0 else 0.0), 1.0 - exp(-dt * 9.0))
	_knopf.rotation.y = _winkel
	if _griff < 0:
		return
	var ich := welt.ich
	var o := _griff_ort(_griff)
	var d := Vector2(o.x, o.z) - ORT
	# man schiebt von hinten: ein kleines Stück gegen die Drehrichtung
	var p := ORT + d.normalized().rotated(0.24) * LAUF_M
	var ziel := Vector3(p.x, welt.standhoehe(p.x, p.y), p.y)
	var alt := ich.ort
	ich.ort = alt.lerp(ziel, 1.0 - exp(-dt * 10.0))
	ich.gebunden = true
	if fmod(uhr, 0.36) < dt and alt.distance_to(ich.ort) > dt * 0.4:
		ich.kopfstoss(Vector3(0, -0.35, 0))
		ich.schritt_getan.emit(ich.ort)

## An jedem freien Griff schieben zwei Milben in Westen.
func _milben_zeigen(laeuft_mit: bool) -> void:
	while _milben.size() < 4:
		var m := Moorereignisse.tanzmilbe(false)
		GrabenPlatzhalter.teil(m, RockoPlatzhalter.rolle(0.27, 0.31, 0.30, 18), "Orange", Vector3(0, 0.36, 0))
		m.scale = Vector3.ONE * 1.6
		add_child(m)
		_milben.append(m)
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		ap.get_animation("laufen").loop_mode = Animation.LOOP_LINEAR
	for k in 4:
		var o := _griff_ort(k)
		var belegt := false
		for s: Spieler in welt.spieler.values():
			belegt = belegt or _haende.has(s.id) and uhr - float(_haende[s.id]) < 0.4 and Vector2(s.ort.x - o.x, s.ort.z - o.z).length() < 2.0
		var d := (Vector2(o.x, o.z) - ORT).normalized().rotated(0.2) * (LAUF_M - 0.1)
		var m := _milben[k]
		m.visible = not belegt
		m.position = Vector3(ORT.x + d.x, welt.standhoehe(ORT.x + d.x, ORT.y + d.y) + welt.gelaende.versatz(ORT.x, ORT.y), ORT.y + d.y)
		m.rotation.y = atan2(-d.y, d.x) + PI
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		var tut := "laufen" if laeuft_mit else "winken"
		if ap.current_animation != tut:
			ap.get_animation(tut).loop_mode = Animation.LOOP_LINEAR
			ap.play(tut, 0.15)

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if phase in [P.STEIGT, P.DREHT, P.KLEMMT, P.STILL] and _griff < 0 and p.y < _hoehe + 1.0 and p.y > _hoehe - 3.0:
		p = welt._raus(p, ORT.x, ORT.y, GrabenPlatzhalter.REGLER_R + 0.05 + r)
	return p

# ---------- Klack ----------

func _klack() -> void:
	_weiter(P.STILL)
	if _griff >= 0:
		_loslassen()
	_knopf.rotation.y = GrabenPlatzhalter._winkel(11.0)
	for m in _milben:
		(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("ruhe")
	Klang.spiele_flach("regler_elf")
	graben.buehne.stufe_zeigen(11)
	graben.tuerme.bebt = 0.0
	graben.tuerme.lautlos = 1.0
	welt.takt.stumm = true

func _wumm() -> void:
	_weiter(P.DROP)
	_welle = 0
	_membran = 0.0
	_boden0 = welt.schichtwelt.masse.hoch.duplicate()
	Klang.spiele_flach("der_drop")
	graben.tuerme.lautlos = 0.0
	graben.tuerme.bebt = 1.0
	if Spiel.bin_gastgeber():
		Spiel.rocko_merken("auf_elf", true)
	if not Netz.verbunden and welt.autospieler == null: # alle heben ab, einen Atemzug lang in Zeitlupe
		Engine.time_scale = 0.45
		get_tree().create_timer(1.6, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)

func _drop(dt: float) -> void:
	var vor := uhr - dt
	if vor < WUMM_S and uhr >= WUMM_S:
		var ich := welt.ich
		ich.wackeln(1.6)
		if ich.im_nabel() and ich.ort.y < -60.0:
			ich.schleudern(Vector3(ich.tempo.x, 11.5, ich.tempo.z))
		welt.einblendung.emit("WUMMMMM", "")
		for k in 14:
			var a := k * TAU / 14.0
			var p := Vector3(sin(a) * 6.0, 0, cos(a) * 11.0)
			p.y = welt.gelaende.hoehe(p.x, p.z)
			welt.effekte.zeigen("staubrolle" if k % 2 else "filzfetzen", p)
	if _welle < 6 and uhr > WUMM_S + _welle * 0.28: # von jeder Wand eine Welle, alles Lose fliegt
		var links := _welle % 2 == 0
		var z := -9.0 + _welle * 3.6
		var o := Vector3(-6.4 if links else 6.4, welt.standhoehe(-6.0 if links else 6.0, z) + 1.4, z)
		welt.schichtwelt.druck.welle_zeigen(o, Vector3(1.0 if links else -1.0, 0, 0), 11.0, 0.7, 1.0)
		if Spiel.bin_gastgeber():
			welt.schichtwelt.druck.wegblasen(o, Vector3(1.0 if links else -1.0, 0, 0), 1.0, true, 150, 12.0)
		_welle += 1
	# der Boden wölbt sich wie eine Membran: einmal hinunter, einmal hinauf, dann reißt er
	_sink_uhr -= dt
	if uhr < REISST_S and _sink_uhr <= 0.0:
		_sink_uhr = 0.06
		_woelben()
	_membran_setzen(remap(uhr, WUMM_S, REISST_S, 0.0, 0.8))
	if uhr >= REISST_S:
		_absenken()

func _membran_setzen(m: float) -> void:
	_membran = clampf(m, 0.0, 1.0)
	graben.tuerme.membran = _membran
	(graben.buehne.boden.material_override as ShaderMaterial).set_shader_parameter("membran", _membran)
	if _membran > 0.7 and _blick:
		_blick.visible = true

## Der Staub macht die Bewegung des Bretterbodens mit.
func _woelben() -> void:
	var m := welt.schichtwelt.masse
	if _boden0.size() != m.hoch.size():
		return
	for k in m.hoch.size():
		var x := (k % Masse.N) * Masse.M - Masse.HALB
		var z := (k / Masse.N) * Masse.M - Masse.HALB
		if absf(x) < Boxengraben.HALB and absf(z) < 16.0:
			var h := Boxengraben.beule(x, z, _membran)
			m.boden[k] = Boxengraben.grund(x, z) + h
			m.hoch[k] = maxf(m.boden[k], _boden0[k] + h)
			m.geaendert[k] = true

# ---------- Hinab ----------

func _absenken() -> void:
	_weiter(P.SINKT)
	var sw := welt.schichtwelt
	graben.tuerme.bebt = 0.6
	if _blick == null:
		_blick = Look.festivalblick(self)
	sw.decke.leeren()
	sw.brocken.abstuerzen()
	sw.bild.visible = false # der Grund sinkt unsichtbar weiter und trägt alle hinunter, zu sehen ist das Festival
	sw.raum.tiefer(-sw.thema.tiefe - TIEF - 8.0)
	Klang.spiele_flach("hebebuehne")
	for k in 8:
		var a := k * TAU / 8.0
		welt.effekte.zeigen("staub", Vector3(sin(a) * 6.0, sw.masse.hoehe(sin(a) * 6.0, cos(a) * 10.0), cos(a) * 10.0))
	for m in _milben:
		m.queue_free()
	_milben.clear()
	_sink_uhr = 0.0

## Nur die Schlucht fällt, Bühne und Tribüne bleiben stehen.
func _sinken(dt: float) -> void:
	_sink_uhr -= dt
	if _bild:
		_hoehe -= dt * minf(uhr, 2.0) * 6.0
	_membran_setzen(0.8 + 0.2 * smoothstep(0.0, 1.2, uhr))
	if _sink_uhr <= 0.0 or uhr >= SINKT_S:
		_sink_uhr = 0.08
		var t := pow(clampf(uhr / SINKT_S, 0.0, 1.0), 1.6)
		var m := welt.schichtwelt.masse
		var tief := -welt.schichtwelt.thema.tiefe - 0.1 - TIEF * t
		for k in m.hoch.size():
			var x := absf((k % Masse.N) * Masse.M - Masse.HALB)
			var z := absf((k / Masse.N) * Masse.M - Masse.HALB)
			if x < Boxengraben.HALB and Vector2(x, z).length() < 17.4:
				m.boden[k] = minf(m.boden[k], tief)
				m.hoch[k] = minf(m.hoch[k], lerpf(m.hoch[k], tief, 0.35 + 0.65 * t))
				m.geaendert[k] = true
		welt.schichtwelt.bild.alles_neu()
	if uhr >= SINKT_S:
		_durch()

## Die Schlucht ist weg, da steht man auf nichts mehr.
func offen() -> bool:
	return phase == P.SINKT or phase == P.WEG

func _durch() -> void:
	_weiter(P.WEG)
	welt.takt.stumm = false
	graben.tuerme.bebt = 0.0
	if _bild:
		_bild.queue_free()
		_bild = null
	if _blick:
		_blick.queue_free()
		_blick = null
	Klang.schleife("zugabe", 0.0)
	if Spiel.bin_gastgeber():
		welt.durchbruch()
	if not Riese.geht_tiefer(Spiel.bal, 14): # Schicht 15 gibt es noch nicht: Die Fans reichen alle wieder nach oben
		welt.einblendung.emit("ZUGABE!", "Hier unten beginnt bald das Milben-Festival.")
		Klang.spiele_flach("jubel_300")
		get_tree().create_timer(4.0, false).timeout.connect(_hinaus)

func _hinaus() -> void:
	if welt.ich.im_nabel() and welt.ich.ort.y < -welt.schichtwelt.thema.tiefe + 8.0:
		Klang.spiele_flach("milben_zugabe", 1.0, 0.8)
		welt.hinweis.emit("Tausend Hände reichen euch wieder nach oben.")
		welt.ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
		welt.ich.ort.y = welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z) + 7.0
		welt.ich.schleudern(Vector3(0, 2, 0))

## In einer späteren Runde steht der Regler schon auf elf: Der Boden geht gleich auf.
func von_selbst() -> void:
	if phase == P.WARTET:
		_absenken()

func _exit_tree() -> void:
	if laeuft():
		welt.takt.stumm = false
