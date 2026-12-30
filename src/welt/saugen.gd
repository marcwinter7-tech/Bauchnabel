class_name Saugen
extends RefCounted
## Linke Taste: aufheben oder saugen. Rechte Taste: werfen oder schießen.
## Wirkt nur mit Hand oder Sauger in der Hand; schießen geht immer mit dem, was im Tank ist.

signal geschluckt(teil: Dictionary)
signal tank_voll
signal geschossen
signal salve(auf_dem_schlag: bool)
signal nest_zittert(nr: int, anteil: float)

const SALVE_JE_BILD := 6
const FELS_S := 0.55            # so lange zerrt der Sauger an einem Felsen

const STROM_JE_S := 5.0         # so viele Stücke fliegen mindestens je Sekunde, große werden dafür geteilt
const VERLOREN_S := 4.0         # länger fliegt nichts
const FLOCKEN_JE_S := 40.0             # Flöckchen, die niemandem gehören, zählen nichts und gehen nebenbei mit

var sp: Spieler
var an := false                 # Sauger läuft gerade
var anlauf := 0.0               # 0 aus, 1 volle Drehzahl
var schiesst := false
var _schweif_vorrat := 0.0
var _vorrat := 0.0              # angesammelte Saugkraft in Fusseln
var _schuss_uhr := 0.0
var _griff_uhr := 0.0
var _unterwegs := 0.0           # Menge, die schon fliegt, aber noch nicht im Tank ist
var _angefragt: Dictionary = {}
var _wie_viel: Dictionary = {}   # Kennung -> Menge, solange die Antwort aussteht
var _still := 0.0                # so lange kam nichts mehr an, obwohl noch etwas unterwegs sein soll
var _nest_nr := -1
var _fels_uhr := 0.0
var _nest_uhr := 0.0
var _flocken := 0.0                    # so viele herumliegende Flöckchen darf der Sog gerade holen
var _voll_gemeldet := false
var stopfen: Verstopfung
var brenner := 1.0              # Nachbrenner: 1 = voll Gas, 0 = leer, dann saugt er wieder wie vorher
var _brenner_leer := false
var takt := Salventakt.new()    # Taktmühle
var puls := 1.0                 # Bassgetriebe: So stark zieht es gerade, im Mittel genau 1

func _init(s: Spieler) -> void:
	sp = s
	stopfen = Verstopfung.new(s)

func tankgroesse() -> float:
	return Spiel.wert("tank") if sp.werkzeug != "hand" and Spiel.frei("handsauger") else Spiel.wert("hand_tragen")

func fuellung() -> float:
	return sp.tank.anteil(tankgroesse())

## Saugkraft, wie sie gerade wirkt: Ist das Gas im Nachbrenner alle, fehlt sein Anteil, bis er wieder voll ist.
func kraft_jetzt() -> float:
	var k := Spiel.wert("saugkraft")
	return k / Pupsschlote.nachbrenner_mal(Spiel.bal) if _brenner_leer else k

## Taktmühle und Bassgetriebe laufen mit der Musik mit. Wo keine ist, tickt das eigene Metronom.
func _schlag() -> float:
	return Klang.takt.klingt() if Klang.takt.laeuft() else Time.get_ticks_msec() / 1000.0 / 0.46875

func _schlag_s() -> float:
	return Klang.takt.schlag_s() if Klang.takt.laeuft() else 0.46875

func _pumpen() -> void:
	puls = Boxengraben.pumpe(fposmod(_schlag(), 1.0)) if Spiel.frei("bassgetriebe") else 1.0
	Klang.schleife("getriebe", 0.5 * anlauf if Spiel.frei("bassgetriebe") else 0.0, 0.46875 / _schlag_s())

func _brennen(dt: float) -> void:
	if not Spiel.frei("nachbrenner"):
		return
	var z: Dictionary = Pupsschlote.zahlen(Spiel.bal)["nachbrenner"]
	if an and not _brenner_leer:
		brenner = maxf(0.0, brenner - dt / float(z["brennt_s"]))
		_brenner_leer = brenner <= 0.0
	else:
		brenner = minf(1.0, brenner + dt / float(z["fuellt_nach_s"]))
		if brenner >= 1.0 and _brenner_leer:
			_brenner_leer = false
			if an:
				Klang.spiele_flach("gas_faengt", 1.2, 0.5)

func brennt() -> bool:
	return an and Spiel.frei("nachbrenner") and not _brenner_leer

func schritt(dt: float) -> void:
	_brennen(dt)
	_pumpen()
	var st := sp.steuerung
	for k: int in _angefragt.keys():
		_angefragt[k] -= dt
		if _angefragt[k] <= 0.0:
			_angefragt.erase(k)
			_wie_viel.erase(k)
	# Was unterwegs verloren geht (Schicht bricht durch, Mitspieler war schneller), darf den Tank nicht auf Dauer verstopfen
	_still = _still + dt if _unterwegs > 0.0 and _angefragt.is_empty() else 0.0
	if _still > VERLOREN_S:
		_unterwegs = 0.0
	var eigene := _schwarm()
	an = (st.saugen or not eigene.is_empty()) and (sp.werkzeug == "sauger" or sp.beutel.aussen and st.saugen) and not sp.spuelung.an and (st.saugen or _platz())
	anlauf = move_toward(anlauf, 1.0 if an else 0.0, dt / (0.25 if an else 0.5))
	stopfen.schritt(dt, an and anlauf > 0.35 and _platz())
	_schiessen(dt)
	_schweif(dt)
	if stopfen.klemmt():
		_nest_loslassen()
		return
	if schiesst and not Spiel.frei("gegenstrom"):
		_nest_loslassen()
		return
	if sp.werkzeug == "sauger" or sp.beutel.aussen:
		if anlauf > 0.35 and an:
			_sog(dt)
		else:
			_nest_loslassen()
	elif sp.werkzeug == "hand":
		_greifen(dt)

## Sogschweif: Im Laufen zieht man alles Lose in 3 m Umkreis hinter sich her, es wandert von selbst in den Tank.
func _schweif(dt: float) -> void:
	if Andenken.hat(Spiel.stand, "bartlocke") and not an and sp.werkzeug != "hand" and _platz(): # Alles Lose kommt von selbst
		einholen(sp.ort + Vector3.UP * 0.6, 7.0, 0.5, dt)
	if not Spiel.frei("sogschweif") or Vector2(sp.tempo.x, sp.tempo.z).length() < 2.0 or an or sp.werkzeug == "hand" or not _platz():
		return
	einholen(sp.ort + Vector3.UP * 0.6, 3.0, 0.35, dt, -0.2) # nicht, was vor einem liegt

## Alles Lose rund um einen Ort wandert von selbst in den Tank: Sogschweif und Reitmilbe. anteil = Teil der Saugkraft.
## Liefert, wie viele Teile gerade losgeflogen sind.
func einholen(ort: Vector3, weit: float, anteil: float, dt: float, wohin := -1.0) -> int:
	if not _platz():
		return 0
	var kraft := kraft_jetzt() * anteil
	_schweif_vorrat = minf(_schweif_vorrat + kraft * dt, maxf(1.0, kraft * 0.15))
	var feld := sp.welt.fusselfeld
	var n := 0
	for i in feld.im_kegel(ort, -sp.blick(), weit, wohin):
		var teil := feld.teil(i)
		var nr := feld.kennung(i)
		if _schweif_vorrat < minf(teil["menge"], maxf(1.0, kraft * 0.1)) or not _platz():
			break
		if _angefragt.has(nr) or (Tank.form_von(teil["art"]) == 5 and Spiel.wert("schluckgroesse") < 2.0):
			continue
		_schweif_vorrat -= teil["menge"]
		_unterwegs += teil["menge"]
		_angefragt[nr] = 0.8
		_wie_viel[nr] = teil["menge"]
		sp.welt.teil_ansaugen(nr)
		n += 1
	return n

func voll() -> bool:
	return not _platz()

## Überdruck: Loses im ganzen Umkreis, das Nächste zuerst, bis so viel unterwegs ist. Liefert die Zahl der Teile.
func alles_holen(ort: Vector3, weit: float, hoechstens: float) -> int:
	var feld := sp.welt.fusselfeld
	var n := 0
	var menge := 0.0
	for i in feld.im_kegel(ort, sp.blick(), weit, -1.0):
		if menge >= hoechstens or not _platz():
			break
		var teil := feld.teil(i)
		var nr := feld.kennung(i)
		if _angefragt.has(nr) or (Tank.form_von(teil["art"]) == 5 and Spiel.wert("schluckgroesse") < 2.0):
			continue
		menge += teil["menge"]
		_unterwegs += teil["menge"]
		_angefragt[nr] = 0.8
		_wie_viel[nr] = teil["menge"]
		sp.welt.teil_ansaugen(nr)
		n += 1
	return n

## Der eigene Münzschwarm zieht von selbst in die Düse, sobald man den Sauger in der Hand hat, das nächste Teil zuerst.
func _schwarm() -> Array:
	var s := sp.magnet.schwarm()
	if s == null or sp.werkzeug != "sauger" or s.von(sp.id).is_empty():
		return []
	var m: Vector3 = sp.muendung()["ort"]
	var l := s.von(sp.id).duplicate()
	l.sort_custom(func(a: int, b: int) -> bool: return s.welt.fusselfeld._ort[a].distance_squared_to(m) < s.welt.fusselfeld._ort[b].distance_squared_to(m))
	return l

## Ist gerade etwas auf dem Weg in die Düse?
func zieht() -> bool:
	return _unterwegs > 0.0 or _nest_nr >= 0 or _fels_uhr > 0.0

func _platz() -> bool:
	return sp.tank.menge + _unterwegs < tankgroesse() - 0.001

func _platz_rest() -> float:
	return tankgroesse() - sp.tank.menge - _unterwegs

func _sog(dt: float) -> void:
	var m := sp.muendung()
	var weite := Spiel.wert("saug_reichweite")
	var kraft := kraft_jetzt() * puls
	var c := cos(deg_to_rad(minf(Spiel.wert("saug_winkel_grad") * (float(Haarspray.zahlen(Spiel.bal)["schlucker"]["kegel_mal"]) if Spiel.frei("stachelschlucker") else 1.0), 85.0)))
	var feld := sp.welt.fusselfeld
	# Der Kegel beginnt am Auge, damit genau das kommt, was man ansieht
	var von: Vector3 = sp.auge() + sp.blick() * 0.3
	var hin := sp.blick()
	var andere := sp.welt.schichtwelt.sogquelle(sp.id) if sp.welt.schichtwelt else {}
	var taucht := not andere.is_empty()
	if sp.beutel.aussen: # dort ist jetzt die Düse, auch für das Zappeln
		m = andere
	if taucht: # der Sog kommt aus der Tauchpumpe oder dem Rüssel des Saugmobils
		von = andere["ort"]
		hin = andere["richtung"]
		weite = andere["weite"]
		c = andere["cos"]
	var funde := feld.im_kegel(von, hin, weite + (0.0 if taucht else 1.2), c, 1.6)
	if not taucht:
		_fels_schlucken(dt, weite)
	if not _platz():
		if not _voll_gemeldet and (not funde.is_empty()):
			_voll_gemeldet = true
			tank_voll.emit()
		_nest_loslassen()
		return
	if not taucht and funde.is_empty():
		_verschlucken(dt, weite)
	_voll_gemeldet = false
	_vorrat = minf(_vorrat + kraft * dt, maxf(1.0, kraft * 0.12))
	if not taucht:
		_flocken = minf(_flocken + dt * FLOCKEN_JE_S, 4.0)
		_flocken -= sp.welt.beifussel.im_sog(von, hin, weite + 0.6, c, sp.id, int(_flocken))
	var maul := Spiel.wert("schluckgroesse")
	var alle := PackedInt32Array(_schwarm())
	var schwarm := alle.size()
	alle.append_array(funde)
	if Spiel.frei("baendchen"):
		alle = _einlass(alle, schwarm)
	for k in mini(alle.size(), 60):
		var i := alle[k]
		var teil := feld.teil(i)
		# Große Teile machen Schulden: danach dauert es entsprechend länger bis zum nächsten
		if _vorrat >= minf(teil["menge"], maxf(1.0, kraft * 0.1)) and _platz() and (Tank.form_von(teil["art"]) != 5 or maul >= 2.0):
			var nr := feld.kennung(i)
			if _angefragt.has(nr):
				continue
			_vorrat -= teil["menge"]
			_unterwegs += teil["menge"]
			_angefragt[nr] = 0.6
			_wie_viel[nr] = teil["menge"]
			sp.welt.teil_ansaugen(nr)
		elif k >= schwarm:
			# Was noch nicht dran ist, zappelt schon in Richtung Düse
			var d: Vector3 = (m["ort"] as Vector3) - feld.ort_von(i)
			var l := maxf(d.length(), 0.6)
			feld.zupfen(i, (d / l * 9.0 + Vector3(randf_range(-1, 1), randf_range(0.2, 1.8), randf_range(-1, 1)) * 5.0) * dt * minf(1.6, 2.4 / l))
	if _platz() and not taucht:
		var offen := _platz_rest()
		for h in sp.welt.haarfeld.liegende_im_kegel(von, sp.blick(), weite + 1.2, c, 6):
			if _vorrat < 1.0 or offen <= 0.0:
				break
			if _angefragt.has(-1 - h.nr):
				continue
			_angefragt[-1 - h.nr] = 0.6
			var menge := float(Spiel.bal.objekt("haar_dick" if h.dick else "haar_duenn")["fussel"])
			_unterwegs += menge
			offen -= menge
			_vorrat -= menge # ein dickes Haar macht Schulden und braucht dadurch länger
			sp.welt.haar_ansaugen(h.nr, clampf(menge / kraft, 0.34, 2.4) + h.zufall * 0.08)
	if _platz() and not taucht:
		_unterwegs += sp.welt.glatthaut.ansaugen(von, hin, weite + 1.2, c, _platz_rest(), dt)
	if not taucht:
		_nest_ziehen(dt, von, weite, c, kraft)

## Bändchenkontrolle: Goldenes und Großes darf vor, Staub stellt sich hinten an. Der eigene Schwarm kommt trotzdem zuerst.
var _kontrolle := 0.0

func _einlass(alle: PackedInt32Array, schwarm: int) -> PackedInt32Array:
	var feld := sp.welt.fusselfeld
	var schlange := Array(alle.slice(schwarm, schwarm + 160))
	if schlange.size() < 2:
		return alle
	schlange.sort_custom(func(a: int, b: int) -> bool: return feld._wert[a] > feld._wert[b])
	if feld._wert[schlange[0]] > feld._wert[schlange[-1]] * 6.0 and Time.get_ticks_msec() * 0.001 > _kontrolle:
		_kontrolle = Time.get_ticks_msec() * 0.001 + 14.0
		Klang.spiele_flach("bitte_sehr", 1.0, 0.6)
	var aus := alle.slice(0, schwarm)
	aus.append_array(PackedInt32Array(schlange))
	return aus

## Trockener Schlamm bleibt im Hals stecken: "Blörb". Kostet nichts, erklärt aber, wozu man Schaum braucht.
var _bloerb := 0.0
var _bloerbs := 0

func _verschlucken(dt: float, weite: float) -> void:
	var sw := sp.welt.schichtwelt
	if sw == null or sw.see == null:
		return
	var k := sw.brocken.im_blick(sp.auge(), sp.blick(), weite)
	if k < 0 or sw.brocken.liste[k].schaum > 0.2 or sw.brocken.schluckbar(k):
		_bloerb = 0.0
		return
	_bloerb += dt
	if _bloerb < 0.7:
		return
	_bloerb = -1.3
	_bloerbs += 1
	Klang.spiele_flach("sauger_verschluckt")
	sp.ansicht.rueckstoss(Vector3(0.2, 0.5, 2.2), Vector3(1.8, 0.4, 0))
	sp.wackeln(0.25)
	var m: Vector3 = sp.muendung()["ort"]
	sp.welt.effekte.zeigen("schlammspritzer", m + sp.blick() * 0.8)
	if _bloerbs in [1, 4]:
		sp.welt.hinweis.emit("Blörb! Zu zäh für den Sauger. Schaum macht den Schlamm flüssig.")

## Hamsterbacken: Ein angeknackster Felsen im Blick zittert, dann verschwindet er am Stück.
func _fels_schlucken(dt: float, weite: float) -> void:
	var sw := sp.welt.schichtwelt
	var k := sw.brocken.im_blick(sp.auge(), sp.blick(), weite) if sw and (Spiel.wert("schluckgroesse") >= 3.0 or Ueberraschung.hat("maul")) and _platz() else -1
	if k < 0 or not sw.brocken.schluckbar(k):
		_fels_uhr = 0.0
		return
	sw.brocken.zieht_an(k, sp.ort)
	_fels_uhr += dt
	if _fels_uhr > FELS_S:
		_fels_uhr = 0.0
		sw.schlucken_melden(k)

## Ein ganzes Nest sträubt sich kurz und verschwindet dann mit einem Schluck.
func _nest_ziehen(dt: float, von: Vector3, weite: float, c: float, kraft: float) -> void:
	if Spiel.wert("schluckgroesse") < float(Spiel.bal.objekt("fusselnest")["groesse"]) or not _platz():
		_nest_loslassen()
		return
	var nr := sp.welt.nester.im_kegel(von, sp.blick(), weite + 2.0, c)
	if nr != _nest_nr:
		_nest_loslassen()
		_nest_nr = nr
	if nr < 0:
		return
	_nest_uhr += dt
	var dauer := clampf(sp.welt.nester.menge(nr) / kraft * 0.4, 0.35, 2.2)
	sp.welt.nester.zittern(nr, _nest_uhr / dauer)
	nest_zittert.emit(nr, _nest_uhr / dauer)
	if _nest_uhr >= dauer:
		_unterwegs += sp.welt.nester.menge(nr)
		_nest_nr = -1
		_nest_uhr = 0.0
		sp.welt.nest_schlucken(nr)

func _nest_loslassen() -> void:
	if _nest_nr >= 0:
		sp.welt.nester.zittern(_nest_nr, 0.0)
	_nest_nr = -1
	_nest_uhr = 0.0

func _greifen(dt: float) -> void:
	_griff_uhr = maxf(0.0, _griff_uhr - dt)
	if not sp.steuerung.saugen or _griff_uhr > 0.0:
		return
	if not _platz():
		if not _voll_gemeldet:
			_voll_gemeldet = true
			tank_voll.emit()
		return
	_voll_gemeldet = false
	var feld := sp.welt.fusselfeld
	var i := feld.naechstes(sp.auge() - Vector3.UP * 0.5, sp.blick(), 3.0)
	if i >= 0 and not _angefragt.has(feld.kennung(i)):
		_griff_uhr = Spiel.wert("hand_aufheben_s")
		_unterwegs += feld.teil(i)["menge"]
		_angefragt[feld.kennung(i)] = 0.8
		_wie_viel[feld.kennung(i)] = feld.teil(i)["menge"]
		sp.ansicht.greifen()
		sp.welt.teil_ansaugen(feld.kennung(i))
		return
	if sp.welt.beifussel.im_sog(sp.auge() - Vector3.UP * 0.5, sp.blick(), 3.0, 0.8, sp.id, 10) > 0: # liegen gebliebene Flöckchen
		_griff_uhr = Spiel.wert("hand_aufheben_s")
		sp.ansicht.greifen()
		return
	var nr := sp.welt.nester.im_kegel(sp.auge(), sp.blick(), 3.4, 0.6)
	if nr >= 0:
		_griff_uhr = 0.2
		sp.ansicht.greifen()
		sp.welt.nest_zupfen(nr, 1)

## Von der Welt gerufen, sobald ein Teil in der Düse verschwunden ist.
func angekommen(teil: Dictionary) -> void:
	_still = 0.0
	_unterwegs = maxf(0.0, _unterwegs - teil["menge"])
	sp.tank.fuellen(teil)
	geschluckt.emit(teil)

## Anfrage wurde abgelehnt, weil jemand anders schneller war.
func abgelehnt(kennung: int) -> void:
	_unterwegs = maxf(0.0, _unterwegs - float(_wie_viel.get(kennung, 0.0)))
	_wie_viel.erase(kennung)

func _schiessen(dt: float) -> void:
	if sp.werkzeug == "frost" and sp.frost.klumpen() and sp.frost.glas_im_blick(sp.frost.klumpen()) >= 0:
		return # die rechte Taste schnippt jetzt einen Eiswürfel
	if stopfen.sperrt():
		schiesst = false
		return
	schiesst = sp.steuerung.schiessen and sp.tank.menge > 0.0 and (sp.werkzeug in ["hand", "sauger"] or sp.beutel.in_der_hand())
	if schiesst and sp.im_nabel() and sp.welt.schichtwelt.zimmer and sp.welt.schichtwelt.zimmer.kissen.haelt():
		schiesst = false # erst fliegt das Kissen
		return
	if sp.werkzeug == "magnet" and sp.magnet.schwarm() and (sp.magnet._wurf >= 0.0 or not sp.magnet.schwarm().von(sp.id).is_empty()):
		return # die rechte Taste wirft jetzt den Schwarm
	if sp.werkzeug in ["gasballon", "zuender"] and sp.im_nabel():
		return # die rechte Taste setzt den Ballon ab oder wirft den Funken
	if sp.werkzeug in ["taschenspiegel", "peitsche"] and sp.im_nabel():
		return # die rechte Taste nimmt den Spiegel zurück oder zieht am Haar
	if Basskanone.in_der_hand(sp) and sp.im_nabel() and Spiel.frei("rueckkopplung"):
		return # die rechte Taste stellt eine Monitorbox hin
	if sp.werkzeug == "blitzgabel" and sp.im_nabel():
		return # die rechte Taste fängt jetzt einen Blitz
	if sp.werkzeug == "pfeife":
		return # die rechte Taste trillert oder schwenkt die Fahne
	if sp.steuerung.schiessen and sp.tank.menge > 0.0 and not schiesst:
		sp.werkzeug_waehlen(1) # wer schießen will, bekommt von selbst den Sauger in die Hand
	_schuss_uhr = maxf(-0.1, _schuss_uhr - dt)
	var in_salven := Spiel.frei("taktmuehle") and sp.werkzeug == "sauger"
	if in_salven and takt.schritt(_schlag(), _schlag_s(), schiesst, not Klang.takt.laeuft() and absf(wrapf(_schlag(), -0.5, 0.5)) < 0.2 or Klang.takt.laeuft() and Klang.takt.treffer() > 0, dt):
		salve.emit(takt.auf_dem_schlag())
	if _laden(dt):
		return
	if not schiesst:
		return
	var rate := Spiel.wert("schussrate") if sp.werkzeug != "hand" else 5.0
	var platz := SALVE_JE_BILD if in_salven else 999 # eine Salve verteilt sich auf drei Bilder, das sieht man nicht und nichts hakt
	while (takt.hat_noch() if in_salven else _schuss_uhr <= 0.0) and sp.tank.menge > 0.0 and platz > 0:
		platz -= 1
		var am_stueck := sp.windhose.am_stueck()
		var teil := sp.tank.bausch() if am_stueck else sp.tank.entnehmen(rate / STROM_JE_S)
		if am_stueck:
			sp.windhose.abgeschossen()
		# Gleiche Menge je Sekunde, egal wie groß die Stücke sind. Gepresstes fliegt etwas schneller heraus.
		var stufe := Tank.stufe_von(teil["art"])
		var dauer := maxf(1.0, teil["menge"]) / rate / pow(float(Spiel.bal.roh["fusion"]["schuss_faktor"]), stufe)
		if in_salven:
			teil["wert"] *= takt.stueck(dauer * Salventakt.JE_SCHLAG / _schlag_s(), float(Boxengraben.zahlen(Spiel.bal)["taktmuehle"]["mal"]))
			_schuss_uhr = 0.0
		else:
			_schuss_uhr += dauer
		var ort: Vector3 = sp.muendung()["ort"]
		if teil["art"] == Tank.ROELLCHEN:
			sp.welt.glatthaut.schiessen(ort, flugbahn(ort), teil["wert"])
		else:
			sp.welt.teil_schiessen(ort, flugbahn(ort), teil)
		if sp.sitzt and sp.welt.schichtwelt.mobil.da and sp.welt.schichtwelt.mobil.sitze[0] == sp.id:
			sp.welt.schichtwelt.mobil.schuss()
		geschossen.emit()

## Volle Ladung: Ein fast voller Tank ballt sich beim Halten zu einer einzigen Riesenkugel. true = es wird noch geballt.
var ladung := 0.0                     # 0 bis 1
var _ladung_vorbei := false           # erst loslassen, dann die nächste

func _laden(dt: float) -> bool:
	if not sp.steuerung.schiessen:
		_ladung_vorbei = false
		ladung = 0.0
		return false
	var z: Dictionary = Urnest.zahlen(Spiel.bal)["volle_ladung"]
	if ladung <= 0.0 and (_ladung_vorbei or not schiesst or sp.werkzeug != "sauger" or not Spiel.frei("volle_ladung") or fuellung() < float(z["ab_fuellung"])):
		_ladung_vorbei = _ladung_vorbei or schiesst # wer schon mitten im Schießen ist, ballt nicht mehr
		return false
	if ladung <= 0.0:
		Klang.spiele_flach("volle_ladung")
	schiesst = false
	ladung += dt / float(z["schuss_s"])
	sp.wackeln(0.25 * ladung)
	if ladung < 1.0:
		return true
	ladung = 0.0
	_ladung_vorbei = true
	var teil := sp.tank.ballen()
	if teil.is_empty():
		return false
	var ort: Vector3 = sp.muendung()["ort"]
	sp.welt.teil_schiessen(ort, flugbahn(ort, true), teil)
	sp.welt.effekte.zeigen("staub", ort + sp.blick())
	sp.ansicht.rueckstoss(Vector3(0.1, 0.4, 3.0), Vector3(2.2, 0, 0))
	sp.wackeln(0.9)
	if not sp.sitzt and not sp.schlitten.an: # der Rückstoß schiebt einen ein paar Meter zurück
		var weg := Vector3(sin(sp.gier), 0, cos(sp.gier))
		sp.schleudern(weg * 7.0 + Vector3.UP * 2.6)
	geschossen.emit()
	return false

## genau = ohne Streuung mitten hinein. Wer den Trichter mit den Hochzeitsglocken wirklich ansieht, trifft auch genauer.
func flugbahn(ort: Vector3, genau := false) -> Vector3:
	var g := Fusselfeld.SCHWERKRAFT
	var weite := Spiel.wert("schussweite")
	var feld := sp.welt.fusselfeld
	var b := sp.blick()
	var kl := sp.welt.schichtwelt.brocken as Klumpen if sp.welt.schichtwelt else null
	var glas := sp.frost.glas_im_blick(kl) if kl else -1
	if glas >= 0 and (kl.ort(glas) - sp.auge()).angle_to(b) < 0.2: # auf Gefrorenes fliegt es geradeaus
		var hin := kl.ort(glas) - ort
		var zeit := maxf(0.12, hin.length() / 24.0)
		return hin / zeit + Vector3.UP * g * zeit * 0.5
	for tr in feld.trichter:
		var d := tr - ort
		var l := Vector2(d.x, d.z).length()
		var schief := absf(wrapf(atan2(-d.x, -d.z) - atan2(-b.x, -b.z), -PI, PI))
		if l < weite and absf(d.y) < weite and schief < 0.24 + 1.2 / maxf(l, 1.0) and b.y > sin(-0.75):
			# Blick zum Trichter genügt: schöner Bogen genau hinein
			var oben := maxf(d.y, 0.0) + 1.3 + l * 0.11 + randf() * 0.5
			var vy := sqrt(2.0 * g * oben)
			var t := (vy + sqrt(maxf(vy * vy - 2.0 * g * d.y, 0.0))) / g
			var streut := 0.05 if genau else 0.5
			if not genau and schief < 0.09 and Spiel.frei("hochzeitsglocken"):
				streut = 0.3
			var in_radius := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * feld.trichter_radius * streut
			return Vector3((d.x + in_radius.x) / t, vy, (d.z + in_radius.y) / t)
	var v := (b + Vector3.UP * 0.28).normalized() * sqrt(weite * g) * randf_range(0.95, 1.05)
	v += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.35
	return feld.zielen(ort, v)
