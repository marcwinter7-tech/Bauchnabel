class_name Moorereignisse
extends Node3D
## Was im Glitzermoor von selbst passiert: Glitzerregen, der Tanzwettbewerb der Milbe mit dem Stirnband, die Hand im Moor
## und Rockos schnipsende Finger. Nie zwei zugleich, der Gastgeber entscheidet.

enum E {NICHTS, REGEN, TANZ, HAND, SCHNIPSEN}
enum H {NEIN, STECKT, BEFREIT}

const ANFANG_S := [170.0, 330.0]      # erster Glitzerregen, erster Tanzwettbewerb
const SCHRITT_SCHLAEGE := 2           # so lange zeigt die Milbe jede Platte
const NACHTANZEN_S := 40.0
const HAND_ORT := Vector2(-6.4, 7.6)
const HAND_ZIEHT_S := 1.2
const AM_PULT := Vector3(1.2, 0, 0)    # oben auf dem Mischpult
const HANDSCHUH_M := 1.7              # so viel größer als eine Milbenhand
const HANDSCHUH_S := 9.0
const FINGER_AB_S := 3.0
const REGEN_TEILE := 30

var welt: Welt
var art := E.NICHTS
var uhr := 0.0
var regen_in: float = ANFANG_S[0]
var tanz_in: float = ANFANG_S[1]
var hand := H.NEIN
var geschnipst := false
var gewonnen := 0                     # nur zum Messen
var _start := 0                       # Schlag, mit dem es losgeht, immer eine Eins
var _folge := PackedInt32Array()      # Platten der Tanzfläche in der Reihenfolge des Wettbewerbs
var _schritt := 0                     # so weit habe ich nachgetanzt
var _daneben := 0
var _letzte_platte := -1
var _belohnt := false
var _milbe: Node3D
var _milbe_ort := Vector3.ZERO
var _regen: MeshInstance3D
var _regnet := 0.0
var _handbild: Node3D
var _zug := 0.0
var _plopp := -1.0                    # Zeit, seit der Handschuh heraus ist
var _finger: Hand
var _geschnippt := 0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Moorereignisse"
	regen_in = float(d.get("regen", regen_in))
	tanz_in = float(d.get("tanz", tanz_in))
	hand = int(d.get("hand", H.NEIN))
	geschnipst = d.get("geschnipst", false)
	_milbe = tanzmilbe(true)
	_milbe.scale = Vector3.ONE * 1.5
	add_child(_milbe)
	_milbe_ort = AM_PULT
	if hand == H.STECKT:
		_hand_stellen()

## Eine Milbe, die immerzu tanzt, mit oder ohne Stirnband
static func tanzmilbe(stirnband: bool) -> Node3D:
	var m := Modelle.laden("milbe")
	for n: String in ["Hut_*", "Koffer", "Klammer", "Zunge"] + (["Schopf*"] if not stirnband else []):
		for h: Node3D in m.find_children(n, "Node3D", true, false):
			h.visible = false
	if stirnband:
		Modelle.anziehen(m, "stirnband")
	else:
		Modelle.anziehen(m, "roadies")
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	var tanz := "tanzen_a" if stirnband and ap.has_animation("tanzen_a") else "tanzen_b" if ap.has_animation("tanzen_b") else "tanzen"
	ap.get_animation(tanz).loop_mode = Animation.LOOP_LINEAR
	ap.play(tanz)
	if tanz != "tanzen" and Klang.takt.laeuft(): # ein Tanz dauert vier Schläge
		ap.speed_scale = ap.get_animation(tanz).length / (4.0 * Klang.takt.schlag_s())
	return m

func packen() -> Dictionary:
	return {"regen": snappedf(regen_in, 1.0), "tanz": snappedf(tanz_in, 1.0), "hand": hand, "geschnipst": geschnipst}

func laeuft() -> bool:
	return art != E.NICHTS

func glitzert() -> bool:
	return art == E.REGEN

func _zahlen() -> Dictionary:
	return Glitzermoor.zahlen(Spiel.bal)

func _process(dt: float) -> void:
	_milbe_zeigen(dt)
	_regnet = move_toward(_regnet, 1.0 if art == E.REGEN else 0.0, dt / 1.5)
	if _regen and _regen.visible:
		_regen.set_instance_shader_parameter("dicht", 0.8 * _regnet)
		_regen.visible = _regnet > 0.0 or art == E.REGEN
	if hand == H.STECKT or _plopp >= 0.0:
		_hand_schritt(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen():
		regen_in -= dt
		tanz_in -= dt
		if welt.schichtwelt.ruhig() and not welt.kitzel.lacht() and not welt.anfall.laeuft and not Spiel.ist_bereit():
			_auswaehlen()
	if art == E.NICHTS:
		return
	var vor := uhr
	uhr += dt
	match art:
		E.REGEN: _regnen()
		E.TANZ: _wettbewerb()
		E.SCHNIPSEN: _schnipsen(vor)
		E.HAND:
			if uhr > 6.0: # sie steckt dann einfach da, bis jemand zieht
				art = E.NICHTS

func _auswaehlen() -> void:
	var z := _zahlen()
	var da := Spiel.stand.anteil(Spiel.bal)
	if hand == H.NEIN and da >= float(z["handschuh_ab"]):
		_starten.rpc(E.HAND, 0, PackedInt32Array())
	elif not geschnipst and da >= float(z["schnipsen_ab"]):
		_starten.rpc(E.SCHNIPSEN, _naechste_eins(4), PackedInt32Array())
	elif regen_in <= 0.0:
		regen_in = float(z["glitzerregen"]["alle_s"])
		_starten.rpc(E.REGEN, 0, PackedInt32Array())
		welt.schichtwelt._rieseln.rpc(roundi(REGEN_TEILE * Spiel.wert("ereignis_menge")), randi(), welt.fusselfeld.kennungen_holen(roundi(REGEN_TEILE * Spiel.wert("ereignis_menge"))))
	elif tanz_in <= 0.0:
		var f := _platten_suchen()
		if f.is_empty(): # noch zu nass zum Vortanzen
			tanz_in = 30.0
			return
		tanz_in = float(z["tanzwettbewerb"]["alle_s"])
		_starten.rpc(E.TANZ, _naechste_eins(4), f)

func _naechste_eins(mindestens: int) -> int:
	return ceili((Klang.takt.schlag() + mindestens) / 4.0) * 4

@rpc("authority", "call_local", "reliable")
func _starten(was: E, start: int, folge: PackedInt32Array) -> void:
	art = was
	uhr = 0.0
	_start = start
	match was:
		E.REGEN:
			welt.hinweis.emit("Rocko dreht sich um. Aus der Jacke rieselt Glitzer!")
			if _regen == null:
				_regen = Look.glitzerwolke_bauen(self, Vector3(0, -welt.schichtwelt.thema.tiefe + 10.5, 0), Vector3(17, 9, 17), 0.0, 1.0, 1.0)
			_regen.visible = true
		E.TANZ:
			_folge = folge
			_schritt = 0
			_daneben = 0
			_belohnt = false
			_letzte_platte = -1
			welt.hinweis.emit("Tanzwettbewerb! Die Milbe mit dem Stirnband macht es vor. Wer mag, tanzt nach.")
			Klang.spiele_flach("milben_hey", 1.0, 0.7)
		E.HAND:
			hand = H.STECKT
			_hand_stellen()
			Klang.spiele("moor_plopp", _hand_ort(), 0.7)
			welt.hinweis.emit("Da ragt eine Hand aus dem Moor. Sie rührt sich nicht.")
		E.SCHNIPSEN:
			geschnipst = true
			_geschnippt = 0
			welt.hinweis.emit("Rocko schnipst im Schlaf, auf der Zwei und auf der Vier!")
			Klang.spiele_flach("finger_kommt", 1.0, 0.7)
			if _finger == null:
				_finger = Hand.new(true)
				add_child(_finger)
			_finger.visible = true

# ---------- Glitzerregen ----------

func _regnen() -> void:
	if uhr > float(_zahlen()["glitzerregen"]["dauer_s"]):
		art = E.NICHTS

# ---------- Tanzwettbewerb ----------

## Acht trockene Platten nah an der Bühne. Zu wenige: noch nichts
func _platten_suchen() -> PackedInt32Array:
	var fl := welt.schichtwelt.moor.flaeche
	var da: Array[int] = []
	for k in fl.plaetze.size():
		if fl.ist_platte(k) and not welt.schichtwelt.brocken.im_weg(Vector3(fl.plaetze[k].x, welt.gelaende.hoehe(fl.plaetze[k].x, fl.plaetze[k].y) + 0.3, fl.plaetze[k].y), 0.3):
			da.append(k)
	if da.size() < Glitzermoor.PLATTEN:
		return PackedInt32Array()
	da.sort_custom(func(a: int, b: int) -> bool: return fl.plaetze[a].distance_squared_to(Moor.BUEHNE) < fl.plaetze[b].distance_squared_to(Moor.BUEHNE))
	var aus := PackedInt32Array()
	for p in Glitzermoor.tanzfolge(Spiel.bal, randi()):
		aus.append(da[p])
	return aus

## Welche Platte zeigt die Milbe gerade? -1 = sie ist fertig oder hat noch nicht angefangen
func _vorgetanzt() -> int:
	var s := floori((Klang.takt.schlag() - _start) / SCHRITT_SCHLAEGE)
	return s if s >= 0 and s < _folge.size() else -1

func _wettbewerb() -> void:
	var fl := welt.schichtwelt.moor.flaeche
	var vor := _vorgetanzt()
	if vor >= 0:
		fl.leuchten(_folge[vor], 0.15)
		return
	if Klang.takt.schlag() < _start:
		return
	var seit := (Klang.takt.schlag() - _start) * Klang.takt.schlag_s() - _folge.size() * SCHRITT_SCHLAEGE * Klang.takt.schlag_s()
	if _schritt < _folge.size():
		fl.leuchten(_folge[_schritt], 0.15) # die nächste leuchtet immer schon
		var ich := welt.ich
		var k := fl.platte_bei(ich.ort) if ich.im_nabel() and ich.am_boden else -1
		if k >= 0 and k != _letzte_platte:
			_letzte_platte = k
			if k == _folge[_schritt]:
				_schritt += 1
				Klang.spiele_flach("platte_%d" % fl.ton(k), 2.0, 0.5)
				if _schritt == _folge.size():
					_nachgetanzt.rpc(_daneben)
			elif _schritt > 0:
				_daneben += 1
	if seit > NACHTANZEN_S or _belohnt:
		art = E.NICHTS

@rpc("any_peer", "call_local", "reliable")
func _nachgetanzt(daneben: int) -> void:
	if art != E.TANZ or _belohnt:
		return
	_belohnt = true
	gewonnen += 1
	var s: Spieler = welt.spieler.get(welt._absender())
	Klang.spiele_flach("applaus_klein", 1.0, 1.0 if daneben > 2 else 0.7) # wer danebentritt, bekommt den größeren
	if s:
		welt.effekte.zeigen("konfetti", s.ort + Vector3.UP * 1.5)
	welt.hinweis.emit("Fünfzig Milben sind begeistert, vor allem von den Fehlern!" if daneben > 2 else "Nachgetanzt! Die Milben klatschen.")
	if Spiel.bin_gastgeber():
		Spiel.bonus_geben(Spiel.fund_einnahmen() * float(_zahlen()["tanzwettbewerb"]["lohn_s"]))

## Die Milbe mit dem Stirnband steht auf dem Bogen und tanzt. Beim Wettbewerb hüpft sie von Platte zu Platte.
func _milbe_zeigen(dt: float) -> void:
	var m := welt.schichtwelt.moor
	var hin := AM_PULT
	if art == E.TANZ and _vorgetanzt() >= 0:
		var p := m.flaeche.plaetze[_folge[_vorgetanzt()]]
		hin = Vector3(p.x, 0, p.y)
	elif welt.schichtwelt.moor.ball.laeuft():
		hin = Vector3(3.4, 0, 0)
	_milbe_ort = _milbe_ort.lerp(hin, 1.0 - exp(-dt * 7.0))
	var takt := Klang.takt.phase() if Klang.takt.laeuft() else 0.0
	var h := absf(sin(takt * PI)) * 0.55
	_milbe.position = Vector3(_milbe_ort.x, m.standhoehe(_milbe_ort.x, _milbe_ort.z) + h + welt.gelaende.versatz(_milbe_ort.x, _milbe_ort.z), _milbe_ort.z)
	_milbe.rotation = Vector3(0, atan2(welt.ich.ort.x - _milbe_ort.x, welt.ich.ort.z - _milbe_ort.z) if welt.ich else 0.0, 0.25 * sin(Klang.takt.schlag() * PI))

# ---------- Die Hand im Moor ----------

func _hand_ort() -> Vector3:
	return Vector3(HAND_ORT.x, welt.gelaende.hoehe(HAND_ORT.x, HAND_ORT.y), HAND_ORT.y)

func _hand_stellen() -> void:
	_handbild = Modelle.laden("gummihandschuh")
	add_child(_handbild)
	(_handbild.find_child("Signatur", true, false) as Node3D).visible = false # Rockos Unterschrift sieht man erst, wenn er sich aufbläst
	_handschuh_fuellen(0.25)

func _handschuh_fuellen(voll: float) -> void:
	for m: MeshInstance3D in _handbild.find_children("*", "MeshInstance3D", true, false):
		var k := m.find_blend_shape_by_name("Voll")
		if k >= 0:
			m.set_blend_shape_value(k, voll)

func hand_nah(p: Vector3) -> bool:
	return hand == H.STECKT and p.distance_to(_hand_ort()) < 3.2

@rpc("any_peer", "call_local", "unreliable_ordered")
func hand_ziehen() -> void:
	if hand == H.STECKT:
		_zug += 0.06
		if _zug >= HAND_ZIEHT_S and Spiel.bin_gastgeber():
			_hand_frei.rpc()

@rpc("authority", "call_local", "reliable")
func _hand_frei() -> void:
	if hand != H.STECKT:
		return
	hand = H.BEFREIT
	Spiel.stand.rocko["handschuh"] = true
	_plopp = 0.0
	Klang.spiele("moor_plopp", _hand_ort(), 0.6, 1.0)
	welt.effekte.zeigen("schlammspritzer", _hand_ort(), Color("6a3fa0"))
	welt.hinweis.emit("Plopp! Nur ein Gummihandschuh.")

func _hand_schritt(dt: float) -> void:
	_zug = maxf(0.0, _zug - dt * 0.25)
	var o := _hand_ort()
	if _plopp < 0.0:
		_handbild.position = o + Vector3.UP * (-0.75 + 0.6 * minf(1.0, _zug / HAND_ZIEHT_S))
		_handbild.scale = Vector3.ONE * HANDSCHUH_M
		_handbild.rotation.z = 0.12 * sin(_zug * 20.0)
		return
	var vor := _plopp
	_plopp += dt
	var voll := smoothstep(0.4, 1.8, _plopp)
	_handbild.scale = Vector3.ONE * HANDSCHUH_M * lerpf(1.0, 1.25, voll)
	_handschuh_fuellen(lerpf(0.25, 1.0, voll))
	if vor < 1.2 and _plopp >= 1.2:
		(_handbild.find_child("Signatur", true, false) as Node3D).visible = true
	if vor < 1.9 and _plopp >= 1.9:
		(_handbild.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("daumen_hoch")
	if vor < 2.2 and _plopp >= 2.2:
		Klang.spiele("handschuh", _handbild.position)
		welt.hinweis.emit("Der Handschuh zeigt euch den Daumen und fliegt davon.")
	# erst schwebt er, zeigt den Daumen, dann saust er in Schleifen hinaus
	var weg := maxf(0.0, _plopp - 2.6)
	_handbild.position = o + Vector3(sin(weg * 4.1) * 3.0, 1.4 * voll + weg * weg * 1.7, sin(weg * 5.3) * 2.2) * Vector3(minf(1.0, weg), 1, minf(1.0, weg))
	_handbild.rotation = Vector3(sin(weg * 7.0), weg * 5.0, cos(weg * 6.0)) * minf(1.0, weg * 0.6)
	if _plopp > HANDSCHUH_S:
		_plopp = -1.0
		_handbild.queue_free()
		_handbild = null

# ---------- Rocko schnipst ----------

func _schnipsen(vor: float) -> void:
	var da := minf(1.0, uhr / FINGER_AB_S)
	var seit := floori(Klang.takt.schlag()) - _start
	var nr := Glitzermoor.schnipser(Spiel.bal, seit)
	var anzahl := int(_zahlen()["schnipsen"]["anzahl"])
	if nr >= _geschnippt:
		_geschnippt = nr + 1
		_schnipp(nr)
	var weg := smoothstep(0.0, 1.0, (Klang.takt.schlag() - _start - anzahl * 2.0 - 1.0) / 4.0)
	# Zwei Schläge für einen Schnipser: Der Zeigefinger krümmt sich zum Daumen und drückt, auf der Zwei schnellt er heraus und federt nach
	var x := fposmod(Klang.takt.schlag() - _start - 1.0, 2.0)
	var an := float(da >= 0.75 and weg <= 0.0)
	var spannt := smoothstep(0.7, 1.35, x) * an * (1.0 - float(seit >= anzahl * 2 - 1))
	var los := exp(-x * 2.6) * cos(x * 13.0) * an * float(seit >= 1)
	var drueckt := smoothstep(1.35, 2.0, x) * spannt
	var zittert := sin(uhr * 70.0) * drueckt
	_finger.beuge = Vector3(0.10, 0.34, 0.14)
	var ziel := Vector3(-2.0, -welt.schichtwelt.thema.tiefe + 12.0 + 60.0 * pow(1.0 - da, 2.0) + 75.0 * weg * weg, -3.0)
	ziel += Vector3(0.8 * sin(Klang.takt.schlag() * PI * 0.5), 1.6 * spannt - 1.8 * los + zittert * 0.08, 0)
	_finger.greifen(ziel, Finger.ARM * (4.0 + maxf(0.0, ziel.y + welt.schichtwelt.thema.tiefe - 14.0) * 0.4), Finger.ARM)
	# erst jetzt der Finger: So bleibt die Hand ruhig, während er schnellt
	_finger.beuge = Vector3(0.10, 0.34, 0.14).lerp(Vector3(0.36, 1.34, 0.56), spannt) - Vector3(0.24, 0.30, 0.16) * los + Vector3(0.0, 0.05, 0.07) * drueckt + Vector3.ONE * 0.012 * zittert
	_finger.daumen = 0.10 * spannt + 0.05 * drueckt - 0.16 * los
	_finger.faust = 0.05 * spannt + 0.04 * los
	_finger.arm_zur(Vector3(Finger.ARM.x * 75.0, 42.0, Finger.ARM.y * 75.0), get_process_delta_time())
	_finger.setzen()
	if weg >= 1.0 and vor > 1.0:
		_finger.visible = false
		art = E.NICHTS

## Eine Druckwelle: Alles Angetrocknete teilt sich Arbeit wie von ein paar Sekunden eigener Kraft.
func _schnipp(nr: int) -> void:
	var o := Vector3(0, -welt.schichtwelt.thema.tiefe + 9.0, -6.0)
	Klang.spiele_flach("schnipsen_%d" % (nr % 2))
	welt.effekte.zeigen("funken", _finger.daumenspitze())
	welt.ich.wackeln(0.55)
	welt.fusselfeld.stossen(Vector3(0, welt.gelaende.hoehe(0, -6), -6), 16.0, Vector3.UP * 5.0)
	var br := welt.schichtwelt.brocken as Moorklumpen
	var ziele := br.im_kreis(o, 60.0, true)
	for k in ziele:
		br.liste[k].neig.stoss((br.ort(k) - o).normalized() * 2.0)
	if Spiel.bin_gastgeber():
		var kraft := 0.0
		for wer: int in welt.spieler:
			kraft += welt.schichtwelt.moor.kugeln.kraft_von(wer)
		for k in ziele:
			br.arbeiten(k, kraft * float(_zahlen()["schnipsen"]["arbeit_je_s"]) / ziele.size(), kraft, o)
