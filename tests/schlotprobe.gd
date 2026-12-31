extends Node
## Alles aus Schicht 8 einmal im laufenden Spiel: Ballon, Funke, Kette, Umbau, Surfen, Laufsauger, Bohne, Diamant, Finger, Laden, Orgel.
## godot --headless --path . --fixed-fps 30 res://tests/schlotprobe.tscn -- [ab=10] [bis=12]

const ALLES := ["milbenpfeife", "rucksacksauger", "gasballon", "zuender", "schlotsurfen", "laufsauger", "kettenreaktion", "glutpresse", "der_grosse_rums", "knallfroesche", "bohnenkanone", "nachbrenner", "gasmasken", "lachgas", "russdiamanten"]

var welt: Welt
var _szene: Node
var _teil := 0
var _seit := 0.0
var _fehler := 0
var _ohr := Klangpruefung.new()
var _m := 0.0
var _n := 0
var _o := Vector3.ZERO
var _stand := ""
var _bis := 99

func _ready() -> void:
	add_child(_ohr)
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(8)
	for id: String in ALLES:
		Spiel.stand.stufen[id] = maxi(1, int(Spiel.stand.stufen.get(id, 0)))
	Spiel.stand.milben = 80.0
	Spiel.stand.umbauten.append("blubberbombe")
	Spiel._werte_puffer.clear()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="):
			_teil = int(a.trim_prefix("ab="))
		if a.begins_with("bis="):
			_bis = int(a.trim_prefix("bis="))
	_bauen()

func _bauen() -> void:
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)

func _wahr(b: bool, was: String) -> void:
	print("%s  %2d %s (%.1f s)" % ["ok    " if b else "FEHLER", _teil, was, _seit])
	if not b:
		_fehler += 1
	_teil = _teil + 1 if _teil < _bis else 99
	_seit = 0.0
	_m = 0.0
	_n = 0

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

## Neben den Schlot k, zur Mitte hin
func _neben(k: int, weit := 4.0) -> Vector3:
	var m := welt.schichtwelt.schlote.muendung[k]
	var r := Vector2(m.x, m.z)
	r = r.normalized() * (r.length() - weit) if r.length() > weit else r + Vector2(weit, 0)
	return _boden(r.x, r.y)

func _process(dt: float) -> void:
	if not is_instance_valid(welt) or not welt.is_inside_tree():
		return
	_seit += dt
	var ich := welt.ich
	var st := ich.steuerung
	var sw := welt.schichtwelt
	var bei0 := _seit <= dt + 0.0001
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO
	st.saugen = false; st.schiessen = false; st.benutzen = false; st.benutzen_neu = false; st.springen = false; st.springen_halten = false; st.werkzeug = 0; st.pressen = false; st.kitzeln_neu = false
	match _teil:
		0:
			if bei0:
				ich.ort = _neben(0)
			if _seit > 1.0:
				_wahr(ich.im_nabel() and sw.schlote.muendung.size() == 5 and sw.brocken.liste.size() > 100 and sw.gas != null, "Schicht 8 steht, %d Platten, Boden %.1f" % [sw.brocken.liste.size(), ich.ort.y])
		1: # die Schlote puffen, Wolken entstehen
			_m = maxf(_m, sw.schlote.wolken.size())
			if _seit > 32.0:
				_wahr(_m >= 4, "nach 32 s waren höchstens %d Wolken da" % _m)
		2: # Ballon füllen und treiben lassen
			ich.blicke_zu(sw.schlote.muendung[0])
			if bei0:
				ich.ort = _neben(0)
				st.werkzeug = 2
			if _seit > 0.5 and _seit < 32.0 and _n == 0:
				st.saugen = true
				_m = maxf(_m, ich.ballon.ladung)
				if ich.ballon.ladung >= 1.0:
					_n = 1
			if _n == 1 and sw.gas.ballons.size() > 0:
				var b := sw.gas.ballons[0]
				_wahr(b.arbeit > 0.0 and ich.werkzeug == "gasballon", "Ballon voll, treibt mit Arbeit %.0f davon (%d da)" % [b.arbeit, sw.gas.ballons.size()])
			elif _seit > 40.0:
				_wahr(false, "Ballon: Werkzeug %s, Ladung %.2f, Quelle %s" % [ich.werkzeug, _m, ich.ballon.quelle()])
		3: # absetzen
			if _seit > 3.0 and _n == 0:
				st.schiessen = true
				_n = 1
			if _seit > 5.5:
				var b: Variant = sw.gas.ballons[0] if sw.gas.ballons.size() > 0 else null
				_wahr(b != null and b.zustand == Gas.Z.LIEGT, "rechts setzt ihn ab: %s" % [[b.zustand, b.ort] if b else "weg"])
		4: # Funke auf den Ballon
			if bei0 and sw.gas.ballons.size() > 0:
				_o = sw.gas.ballons[0].ort
				var ab := Vector3(-_o.x, 0, -_o.z).normalized() * 9.0
				ich.ort = _boden(_o.x + ab.x, _o.z + ab.z)
				_m = 0.0
				for q in sw.brocken.liste: _m += q.rest
			ich.blicke_zu(_o + Vector3.UP * 0.6)
			if _seit > 0.4 + 1.2 * _n and _n < 3 and sw.gas.ballons.size() > 0: # fängt eine Wolke den Funken ab, wirft man eben noch einen
				st.schiessen = true
				_n += 1
			if _seit > 5.0:
				var rest := 0.0
				var arbeit := 0.0
				for q in sw.brocken.liste:
					rest += q.rest; arbeit += q.arbeit
				_wahr(sw.gas.ballons.is_empty() and (rest < _m or arbeit > 0.0), "KNALL: Rest %.0f auf %.0f, angefangen %.2f, offen %d Ballons" % [_m, rest, arbeit, sw.gas.ballons.size()])
		5: # Kette: drei Ballons in einer Reihe
			if bei0:
				for k in 3:
					sw.gas._los(9000 + k, _boden(-3.0 + 5.0 * k, 5.0) + Vector3.UP, 1.0e6, 1.0)
					sw.gas._ab(9000 + k, _boden(-3.0 + 5.0 * k, 5.0))
				ich.ort = _boden(-3.0, 12.0)
			if _seit > 2.5 and _n == 0:
				_n = 1
				sw.gas._zuenden("ballon", 9000)
			if _seit > 8.0:
				_wahr(sw.gas.ballons.is_empty(), "die Kette nimmt alle mit, %d übrig" % sw.gas.ballons.size())
		6, 7: # Der große Rums und die Knallfrösche
			var was := "der_grosse_rums" if _teil == 6 else "knallfroesche"
			if bei0:
				Spiel.waehlen("gas", was)
				ich.ort = _boden(0.0, 10.0)
				sw.gas._los(9100 + _teil, _boden(0.0, 2.0) + Vector3.UP, 1.0e6, 1.0)
				sw.gas._ab(9100 + _teil, _boden(0.0, 2.0))
			if _seit > 2.0 and _n == 0:
				_n = 1
				sw.gas._zuenden("ballon", 9100 + _teil)
			if _seit > 8.0:
				_wahr(sw.gas.ballons.is_empty(), "%s, gewählt %s" % [was, sw.gas.wahl(ich.id)])
		8: # Umbau
			if bei0:
				ich.ort = _boden(0.0, 8.0)
				st.werkzeug = 7
			ich.blicke_zu(_boden(0.0, -8.0))
			if _seit > 1.0 and _seit < 1.5:
				st.saugen = true
			if _seit > 1.0 and _seit < 1.8:
				_m = maxf(_m, 1.0 if ich.blubber.laedt() else 0.0)
			if _seit > 12.0:
				_wahr(ich.werkzeug == "blubberbombe" and _m > 0.0, "Blubberbombe (%s)" % ich.werkzeug)
		9: # auf einem Schlot stehen und mit gehaltener Leertaste hochfliegen
			var m := sw.schlote.muendung[1]
			if bei0:
				ich.ort = m + Vector3.UP * 0.1
			if not sw.schlote.surft and _m == 0.0:
				st.springen_halten = true
			st.laufen.y = 1.0 if sw.schlote.surft else 0.0
			if sw.schlote.surft:
				_m = maxf(_m, ich.ort.y - m.y)
				_n += 1
			elif _n > 0 or _seit > 70.0:
				_wahr(_m > 4.0, "Schlotsurfen: %.1f m über dem Schlot, %.1f s in der Luft" % [_m, _n * dt])
		10: # Laufsauger: einsteigen, laufen, saugen, aussteigen
			var l := sw.laeufer
			if bei0:
				ich.ort = _boden(0, 8.0)
			if _seit > 1.0 and _n == 0:
				if l.da:
					ich.ort = _boden(l.ort.x + 1.6, l.ort.z)
					_n = 1
					_seit = 1.1
				elif _seit > 10.0:
					_wahr(false, "kein Laufsauger da")
			elif _n == 1 and _seit > 5.0:
				st.benutzen_neu = true
				_n = 2
				_o = l.ort
			elif _n == 2 and _seit > 6.0:
				st.laufen.y = 1.0
				st.saugen = true
				ich.gier += 0.004
				_m = maxf(_m, l.ort.distance_to(_o))
				if _seit > 16.0:
					_n = 3
					_stand = "sitzt %s auf %s, Kopf %.1f m über dem Boden, Tank %d" % [ich.sitzt, l.sitze, ich.ort.y - welt.gelaende.hoehe(ich.ort.x, ich.ort.z), ich.tank.menge]
					st.benutzen_neu = true
			elif _n == 3 and _seit > 18.0:
				_wahr(_m > 3.0 and not ich.sitzt, "Laufsauger lief %.1f m, %s, danach draußen %s, Plätze %s, Haltung %d" % [_m, _stand, not ich.sitzt, l.sitze, l.haltung])
		11: # Bohne
			if bei0:
				ich.ort = _boden(sw.bohnen._platz.x * 0.9, sw.bohnen._platz.z * 0.9)
			if _seit > 1.0 and _n == 0:
				_stand = sw.bohnen.aufforderung()
				sw.bohnen.benutzen()
				_n = 1
			_m = maxf(_m, sw.schlote.hochdruck)
			if _seit > 24.0:
				_wahr(_m > 30.0, "%s: Hochdruck %.0f s, rumpelt %s" % [_stand, _m, sw.bohnen.laeuft()])
		12: # Rußdiamant
			if bei0:
				ich.ort = _boden(3.0, 8.0)
				sw.gas._diamant_faellt(_boden(3.0, 6.0))
				_m = Spiel.stand.geld
			if _seit > 3.0:
				ich.ort = _boden(3.0, 6.0)
			if _seit > 6.0:
				_wahr(Spiel.stand.geld > _m, "Rußdiamant bringt %s" % Zahlen.geld(Spiel.stand.geld - _m))
		13: # Lachgas im Kitzelrausch
			if bei0:
				ich.ort = _neben(2)
				Spiel.stand.stufen["kitzelrausch"] = 1
				Spiel._werte_puffer.clear()
				welt.kitzel.regel.anzeige = 1000.0
			if _seit > 0.5 and _n == 0:
				_n = 1
				st.kitzeln_neu = true
			if welt.kitzel.lacht():
				_m = 1.0
			if _seit > 8.0:
				_wahr(_m > 0.0, "Kitzelrausch läuft in Schicht 8")
		14: # Finger hält einen Schlot zu
			if bei0:
				ich.ort = _boden(0.0, 9.0)
				if sw.finger and not sw.finger.vorbei:
					sw.finger.starten()
			if _seit > 16.0:
				_wahr(sw.finger != null, "Finger lief, vorbei %s" % sw.finger.vorbei)
		15: # T-Shirt-Nacht und Furzkonzert
			if bei0:
				welt.nacht._los()
				sw.schlote._konzert_an()
			if _seit > 20.0:
				_wahr(true, "Nacht und Konzert")
		16: # speichern, abbauen, laden
			if bei0:
				sw.gas._los(9200, _boden(2.0, 5.0) + Vector3.UP, 5.0e5, 1.0)
				sw.gas._ab(9200, _boden(2.0, 5.0))
			if _seit > 2.0:
				_stand = _abdruck()
				var lose: float = sw.masse.flocken()
				Spiel.speichern_erlaubt = true
				Spiel.sichern()
				Spiel.speichern_erlaubt = false
				remove_child(_szene)
				_szene.free()
				Spiel.spiel_laden(97)
				_bauen()
				var neu := _abdruck()
				var jetzt := welt.schichtwelt.masse.flocken() # die Höhen werden gerundet gespeichert, das sind ein, zwei Flocken
				_wahr(neu == _stand and absf(jetzt - lose) < 5.0, "Laden: %s, lose %.1f\n              %s, lose %.1f" % [_stand, lose, neu, jetzt])
		17: # Orgel: Korken kommen
			if bei0:
				ich.ort = _boden(0.0, 9.0)
				Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
			if sw.orgel.phase == Orgel.P.KORKEN and sw.orgel.uhr > Orgel.ABSEILEN_S + 1.0:
				_wahr(sw.orgel.korken.size() == 5, "fünf Korken liegen da")
			elif _seit > 40.0:
				_wahr(false, "Orgel beginnt nicht, Phase %s, bereit %s" % [sw.orgel.phase, Spiel.ist_bereit()])
		18: # packen und hineinschlagen
			var o := sw.orgel
			if o.phase == Orgel.P.SCHNUR:
				_wahr(true, "alle Korken stecken, %d Mal E" % _n)
			elif _seit > 90.0:
				_wahr(false, "Korken: %d stecken, %s" % [o.stecken(), o.aufforderung()])
			else:
				var hat := o.traegt(ich.id)
				if hat < 0:
					for c in o.korken:
						if c.art == Orgel.K.LIEGT:
							ich.ort = _boden(c.ort.x * 0.75, c.ort.z * 0.75)
							break
				else:
					for k in 5:
						if sw.schlote.korken & (1 << k) == 0 and sw.schlote.seit_puff(k) == INF:
							ich.ort = sw.schlote.muendung[k]
							break
				_m += dt
				if _m > 0.5:
					_m = 0.0
					_n += 1
					st.benutzen_neu = true
		19: # Zündschnur nehmen, ringsherum, zünden
			var o := sw.orgel
			if o.phase >= Orgel.P.BRENNT:
				_wahr(true, "Schnur liegt um alle, der Funke läuft")
			elif _seit > 60.0:
				_wahr(false, "Schnur: %d umrundet, hält %d" % [o.umrundet(), o.haelt_ende(ich.id)])
			elif o.fertig():
				ich.ort = _boden(o.trichter().x * 0.85, o.trichter().z * 0.85)
				st.benutzen_neu = Engine.get_process_frames() % 10 == 0
			elif o.haelt_ende(ich.id) < 0:
				ich.ort = o.straenge[0].punkte[-1]
				st.benutzen_neu = Engine.get_process_frames() % 10 == 0
				_m = atan2(ich.ort.z, ich.ort.x)
			else:
				_m += dt * 0.45
				ich.ort = _boden(cos(_m) * Pupsschlote.AUSSEN_M, sin(_m) * Pupsschlote.AUSSEN_M)
		20: # Akkord, Fahrt, Weiß
			_o.y = maxf(_o.y if _n else -INF, ich.ort.y)
			_n = 1
			if sw.orgel == null: # der Akkord hat alle schon in die nächste Schicht getragen
				_wahr(_o.y > 5.0 and Spiel.stand.schicht_nr == 9 and sw.thema.nr == 9, "Akkord: höchster Punkt %.1f, danach in Schicht %d" % [_o.y, sw.thema.nr])
			elif sw.orgel.phase == Orgel.P.VORBEI and _seit > 34.0:
				_wahr(_o.y > 5.0 and Spiel.stand.unten_offen() and not ich.gebunden, "Akkord: höchster Punkt %.1f, danach bei %s, gebunden %s, offen %s, Weißblende noch %s" % [_o.y, ich.ort.snappedf(0.1), [ich.gebunden, welt._am_faden, sw.trichter.faehrt(ich.id), welt.lianen.haengt(), welt.anfall.haelt, welt.kanone.zielt(), sw.orgel.phase, sw.orgel.kino()], Spiel.stand.unten_offen(), get_tree().root.find_children("*", "Weissblende", true, false).size()])
			elif _seit > 60.0:
				_wahr(false, "Akkord hängt in Phase %d bei %.1f" % [sw.orgel.phase, sw.orgel.uhr])
		21: # die Laternen im Lager
			var g := welt.lager.find_children("Gaslaternen", "", true, false) if welt.get("lager") else []
			if bei0:
				ich.ort = Vector3(17.0, welt.gelaende.hoehe(17.0, 29.0), 29.0)
			if _seit > 4.0:
				_wahr(true, "Laternen %d" % g.size())
		_:
			_fehler += _ohr.bericht()
			print("SCHLOTPROBE fertig, %d Fehler" % _fehler)
			get_tree().quit()

func _abdruck() -> String:
	var sw := welt.schichtwelt
	var rest := 0.0
	var arbeit := 0.0
	for b in sw.brocken.liste:
		rest += b.rest; arbeit += b.arbeit
	return str([roundi(rest), snappedf(arbeit, 0.1), sw.gas.ballons.size(), sw.gas.ballons.map(func(b: Variant) -> float: return b.arbeit), sw.finger.vorbei, roundi(sw.bohnen.wartet), sw.orgel.phase, sw.laeufer.packen().size(), roundf(Spiel.stand.lage()["geraeumt"])])
