class_name Sternspieler
extends RefCounted
## Der automatische Spieler in Schicht 20: fliegt zu Staubwolken und saugt, bringt die Beute zum Trichter, hängt Planeten ans Lasso
## und zieht sie an andere, zündet die Supernova und stellt am Ende die sieben in eine Reihe.

enum T { SAUGEN, LEEREN, LASSO, PARADE }
var a: Autospieler
var tut := T.SAUGEN
var zeiten := {}
var runden := PackedFloat32Array()    # nur zum Messen
var _uhr := 0.0
var _seit_leer := 0.0
var _ziel := Vector3.INF
var _such := 0.0
var _leer := 0.0
var _alt := 0.0
var _haelt := 0.0
var _wurf := 0.0
var _lasso_pause := 0.0
var _an := -1                         # dagegen wird gerieben
var _druck := 0.0

func _init(auto: Autospieler) -> void:
	a = auto

func _wechsel(t: T) -> void:
	tut = t
	_uhr = 0.0
	_ziel = Vector3.INF
	_such = 0.0
	_leer = 0.0

func schritt(dt: float) -> void:
	var sp := a.welt.ich
	var st := sp.steuerung
	var r := a.welt.schichtwelt.sterne
	_uhr += dt
	_seit_leer += dt
	_lasso_pause -= dt
	_druck -= dt
	zeiten[T.keys()[tut]] = float(zeiten.get(T.keys()[tut], 0.0)) + dt
	if r.parade.laeuft():
		tut = T.PARADE
		_parade(r.parade, dt)
		return
	if tut == T.PARADE:
		_wechsel(T.SAUGEN)
	if sp.mond.auf >= 0 and _druck <= 0.0 and tut != T.LASSO: # zum Weiterfliegen zweimal Leertaste
		_druck = 0.2
		st.springen = true
	match tut:
		T.SAUGEN: _saugen(dt)
		T.LEEREN: _leeren(r, dt)
		T.LASSO: _lasso(r, dt)

## Eine Zeile je Minute für durchspielen.gd
func bericht() -> String:
	var sp := a.welt.ich
	var p := a.welt.schichtwelt.sterne.planeten
	var m := 0.0
	for x in runden: m += x
	var am := 0.0
	for b in p.liste: am = maxf(am, b.arbeit if b.frei else 0.0)
	var flocke := Spiel.bal.flocke(20)
	var l := "Planeten übrig %d, einer allein %.0f s, am weitesten %d %%, Runde %.0f s (%d), Tank %.1f Flocken, gefangen %d (jetzt %d von %d, Pause %.0f), %s, Stern %s" % [p.uebrig(), p.voll * flocke * p.haerte / sp.lasso.kraft(), 100 * am, m / maxi(1, runden.size()), runden.size(), sp.saugen.tankgroesse() / flocke, sp.lasso.gefangen, sp.lasso.am_seil().size(), Sternstaub.hoechstens(Spiel.bal, sp.lasso.wahl() == "umlaufbahn"), _lasso_pause, zeiten, Spiel.stand.sterne]
	runden.clear()
	return l

func _fliegen(ziel: Vector3, dt: float, bis: float) -> bool:
	var sp := a.welt.ich
	var weg := ziel - sp.auge()
	if weg.length() < bis:
		a._schau(ziel, dt)
		return true
	var p := a.welt.schichtwelt.sterne.planeten # um den Planeten herum, der im Weg ist
	var vor := sp.auge() + weg.normalized() * minf(7.0, weg.length())
	var k := p.naechster(vor)
	if k >= 0 and p.abstand(k, vor) < 1.6 and p.abstand(k, ziel) > 0.5:
		var raus := (vor - p.ort(k))
		raus -= weg.normalized() * raus.dot(weg.normalized())
		if raus.length() < 0.2: raus = weg.cross(Vector3.UP)
		ziel = p.ort(k) + raus.normalized() * (p.groesse(p.liste[k]) + 3.0)
		weg = ziel - sp.auge()
	if a._schau(ziel, dt) < 0.7:
		sp.steuerung.laufen = Vector2(0, 1)
		sp.steuerung.rutschen = weg.length() > 16.0
	return false

func _waffe(name: String, platz: int) -> bool:
	if a.welt.ich.werkzeug == name:
		return true
	if _druck <= 0.0:
		_druck = 0.3
		a.welt.ich.steuerung.werkzeug = platz
	return false

func _saugen(dt: float) -> void:
	var sp := a.welt.ich
	if a._voll() >= 0.96:
		_wechsel(T.LEEREN)
		return
	var hat := sp.lasso.am_seil().size()
	var soll := int(Sternstaub.hoechstens(Spiel.bal, sp.lasso.wahl() == "umlaufbahn"))
	if Spiel.frei("lasso") and _lasso_pause <= 0.0 and hat < soll and a.welt.schichtwelt.sterne.planeten.uebrig() > 1:
		_wechsel(T.LASSO)
		return
	if not _waffe("rucksacksauger", 1) and sp.werkzeug != "sauger":
		return
	sp.steuerung.saugen = true
	_such -= dt
	if _such <= 0.0 or _ziel == Vector3.INF or sp.auge().distance_to(_ziel) < 1.5:
		_such = 1.6
		_ziel = _wolke()
	if sp.tank.menge > _alt:
		_leer = 0.0
	_alt = sp.tank.menge
	_leer += dt
	if _leer > 4.0: # hier kommt nichts
		_leer = 0.0
		_such = 4.0
		var k := a.welt.schichtwelt.sterne.planeten.naechster(sp.ort + Vector3(randf_range(-30, 30), randf_range(-20, 20), randf_range(-30, 30)))
		_ziel = a.welt.schichtwelt.sterne.planeten.ort(k) if k >= 0 else Gelaende.ALL_MITTE + Vector3(randf_range(-25, 25), randf_range(-10, 20), randf_range(-25, 25))
	if _ziel != Vector3.INF:
		_fliegen(_ziel, dt, maxf(1.6, Spiel.wert("saug_reichweite") * 0.45))

## Lohnendster Fleck ringsum
func _wolke() -> Vector3:
	var sp := a.welt.ich
	var f := a.welt.fusselfeld
	var l := f.im_kegel(sp.ort, Vector3.UP, 26.0, -1.0)
	var zellen := {}
	for i in l:
		var c := Vector3i((f.ort_von(i) / 4.0).floor())
		var z: Array = zellen.get(c, [0.0, Vector3.ZERO, 0])
		z[0] += f._menge[i]
		z[1] += f.ort_von(i)
		z[2] += 1
		zellen[c] = z
	var best := 0.0
	var aus := Vector3.INF
	for c: Vector3i in zellen:
		var z: Array = zellen[c]
		var o: Vector3 = z[1] / z[2]
		var note := float(z[0]) / (o.distance_to(sp.auge()) + 5.0)
		if note > best:
			best = note
			aus = o
	return aus

func _leeren(r: Sternenraum, dt: float) -> void:
	var sp := a.welt.ich
	if sp.tank.menge <= 0.0 or _uhr > 60.0:
		runden.append(_seit_leer)
		a.runden += 1
		_seit_leer = 0.0
		_wechsel(T.SAUGEN)
		return
	if not _waffe("rucksacksauger", 1) and sp.werkzeug != "sauger":
		return
	var t := a.welt.fusselfeld.trichter[1]
	if Spiel.frei("supernova") and Sternstaub.supernova_wartet(Spiel.bal, Spiel.stand) <= 0.0 and r.nova.fehlt(sp) == "":
		if _fliegen(t + Vector3.UP * 0.5, dt, 3.6) and _druck <= 0.0:
			_druck = 0.5
			sp.steuerung.benutzen_neu = true
		return
	var weit := sp.auge().distance_to(t)
	if Spiel.frei("fusionsstufe") and sp.tank.pressbar(int(Spiel.wert("fusionsstufe")), 100.0) >= 1:
		sp.steuerung.pressen = not sp.presse._gesperrt
		_fliegen(t, dt, Spiel.wert("schussweite") - 1.0) # im Flug pressen
		return
	if weit > Spiel.wert("schussweite") - 1.0:
		_fliegen(t, dt, Spiel.wert("schussweite") - 1.5)
		return
	var frei := not r.planeten.im_weg((sp.auge() + t) * 0.5, 0.2)
	if a._schau(t, dt) < 0.15 and frei:
		sp.steuerung.schiessen = true
	elif not frei:
		_fliegen(t, dt, 3.0)

## Fangen, dann an den nächsten anderen heranziehen. Danach arbeitet es allein, während gesaugt wird.
func _lasso(r: Sternenraum, dt: float) -> void:
	var sp := a.welt.ich
	var p := r.planeten
	var hat := sp.lasso.am_seil()
	if _uhr > 25.0:
		_lasso_pause = 6.0
		_wechsel(T.SAUGEN)
		return
	if not _waffe("schwerkraftlasso", 2):
		return
	if _wurf > 0.0:
		_wurf -= dt
		return
	var soll := int(Sternstaub.hoechstens(Spiel.bal, sp.lasso.wahl() == "umlaufbahn"))
	if hat.size() < soll:
		var k := -1
		var best := INF
		for j in p.liste.size():
			if p.liste[j].frei and j not in hat and p.planet(j).halter.is_empty():
				var w := p.abstand(j, sp.auge()) - 14.0 * p.liste[j].arbeit
				if w < best:
					best = w
					k = j
		if k < 0:
			_wechsel(T.SAUGEN)
			return
		if _fliegen(p.ort(k), dt, p.groesse(p.liste[k]) + 13.0) or _haelt > 0.0:
			_haelt += dt
			var gut := a._schau(p.ort(k), dt) < 0.1 and sp.lasso.ziel == k
			if _haelt < 0.5 or not gut and _haelt < 2.0:
				sp.steuerung.saugen = true
			else:
				_haelt = 0.0
				_wurf = 0.7
		return
	_haelt = 0.0
	if soll == 1: # daneben parken
		if _an < 0 or not p.liste[_an].frei or _an in hat:
			_an = p.naechster(p.ort(hat[0]), hat[0])
		if _an >= 0 and p.beruehrte(hat[0]).is_empty() and _uhr < 12.0:
			var raus := (p.ort(_an) - p.ort(hat[0])).normalized()
			_fliegen(p.ort(_an) + raus * (p.groesse(p.liste[_an]) + 6.0), dt, 2.0)
			return
	_an = -1
	_lasso_pause = 1.0
	_wechsel(T.SAUGEN)

func _parade(q: Parade, dt: float) -> void:
	var sp := a.welt.ich
	if q.phase == Parade.P.SAMMELN:
		if not _waffe("schwerkraftlasso", 2):
			return
		var k := -1
		var best := INF
		for j in Parade.N:
			if q.sitzt[j] == 0 and q._orte[j].distance_to(sp.auge()) < best:
				best = q._orte[j].distance_to(sp.auge())
				k = j
		if k >= 0:
			_fliegen(q._orte[k], dt, 18.0)
			sp.steuerung.saugen = q.im_blick(sp) >= 0
	elif q.phase == Parade.P.BEREIT:
		if _fliegen(Parade.platz(0) - Parade.achse() * 7.0, dt, 5.0) and _druck <= 0.0:
			_druck = 0.5
			sp.steuerung.benutzen_neu = true
