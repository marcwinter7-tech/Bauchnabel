class_name Brett
extends Node3D
## Das Schwarze Brett der Milbenstadt: drei Zettel mit Wünschen, zwölf Arten. Der Gastgeber zieht, zählt und zahlt.
## Jeder darf überall mithelfen. Was ein Mitspieler dazutut, kommt über mitmachen() beim Gastgeber an.

const ORT := Vector3(3.7, -98.0, -4.6)
const NAH := 2.6
const GRUND := -98.0
const RENNEN_S := 45.0
const GEGNER := 0.3                   # so viel seiner Saugkraft schafft die Feuerwehr je Spieler
const LATERNEN_S := 75.0
const SCHLAG_S := 0.48                # 125 Schläge je Minute
const UMHAENGEN_S := 20.0
const SENDEN_S := 0.12

class Bild:
	var wurzel: Node3D
	var ding: Node3D                  # was sich bewegt: Berta, Klavier, Goldfussel
	var ap: AnimationPlayer
	var wimpel: Node3D
	var ort := Vector3.INF            # geglätteter Ort von ding
	var kugeln: Array[Node3D] = []

var welt: Welt
var zettel: Array = []                # {"nr", "art", "ort": Vector3, "ziel": Vector3, "fort", ...}
var neu_in := 0.0
var fertig := 0
var _nummer := 0
var _zuletzt: Array = []
var _bilder: Dictionary = {}          # nr -> Bild
var _senden := 0.0
var _umhaengen := 0.0
var _takt_uhr := 0.0
var _papier: Array[Label3D] = []
var _tafel: Node3D
var _schuss_vorher := false
var _gezaehlt: Dictionary = {}        # Kennungen, die schon als Konfetti geplatzt sind
var _genervt := 0.0
var _zufall := RandomNumberGenerator.new()
var _puffer: Dictionary = {}          # nr -> eigene Beiträge, die noch nicht verschickt sind

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	_zufall.randomize()
	neu_in = float(d.get("neu_in", 0.0))
	fertig = int(d.get("fertig", 0))
	_zuletzt = d.get("zuletzt", [])
	for t: String in d.get("zettel", []):
		var z: Dictionary = str_to_var(t)
		_nummer = maxi(_nummer, int(z["nr"]) + 1)
		zettel.append(z)
	welt.fusselfeld.angekommen.connect(_eingesaugt)
	_brett_bauen()
	_zeigen()

func packen() -> Dictionary:
	return {"neu_in": snappedf(neu_in, 1.0), "fertig": fertig, "zuletzt": _zuletzt, "zettel": zettel.map(func(z: Dictionary) -> String: return var_to_str(z))}

func offen() -> bool:
	return Spiel.frei("auftraege") and not Spiel.stand.unten_offen() and not welt.schichtwelt.fest.laeuft()

func stadt() -> Stadt:
	return welt.schichtwelt.stadt

func kruste() -> Kruste:
	return welt.schichtwelt.brocken as Kruste

## An diesem Haus will jemand selbst arbeiten, das Volk lässt es in Ruhe.
func vergeben(k: int) -> bool:
	return zettel.any(func(z: Dictionary) -> bool: return int(z.get("kruste", -1)) == k)

# ---------- Ziehen und aufhängen (Gastgeber) ----------

func _moegliche() -> Array:
	var kr := kruste()
	var verschuettet := 0
	for k in kr.liste.size():
		verschuettet += 1 if kr.platten(kr.haus[k]) == 4 else 0
	var hell := 0
	for b in stadt().bauten:
		hell += 1 if b.licht > 0.9 else 0
	var l := ["ausreisser", "hochzeit", "laterne", "foto", "wettsaugen", "konzert"]
	if Spiel.frei("rueckspuelung"):
		l.append("brunnen")
	if verschuettet > 3:
		l.append_array(["oma", "schlafende"])
	if hell > 3:
		l.append_array(["schule", "umzug"])
	if Spiel.frei("schleimrutsche"):
		l.append("bruecke")
	return l

func _nachhaengen(dt: float) -> void:
	neu_in -= dt
	var voll := int(Auftraege.zahlen(Spiel.bal)["gleichzeitig"])
	if zettel.size() >= voll:
		return
	if fertig + zettel.size() < voll or neu_in <= 0.0: # die ersten drei hängen gleich
		if neu_in <= 0.0:
			neu_in = float(Auftraege.zahlen(Spiel.bal)["neu_nach_s"])
		_ziehen()

func _ziehen() -> void:
	var art := Auftraege.ziehen(_moegliche(), zettel.map(func(z: Dictionary) -> String: return z["art"]), _zuletzt, _zufall)
	if art != "":
		aufhaengen(art)

func aufhaengen(art: String) -> void:
	var z := {"nr": _nummer, "art": art, "fort": 0.0, "ort": Vector3.ZERO, "ziel": Vector3.ZERO}
	_nummer += 1
	match art:
		"brunnen": z["ort"] = Vector3(0, GRUND, 0)
		"oma", "schlafende": _haus_waehlen(z)
		"ausreisser": z["ort"] = _freier_ort(10.6, 12.6)
		"hochzeit", "foto": z["ort"] = _freier_ort(3.6, 6.6)
		"wettsaugen": z["ort"] = _freier_ort(4.0, 7.0)
		"schule", "umzug":
			z["ort"] = _freier_ort(15.0, 16.4) if art == "schule" else _freier_ort(4.0, 6.6)
			z["ziel"] = _helle_tuer(z["ort"])
		"laterne":
			z["reihe"] = _laternen_reihe()
			z["ort"] = z["reihe"][0]
		"bruecke":
			var r: Array = Look.RAMPEN[_zufall.randi_range(3, 8)]
			var w: float = r[1] + 0.35
			z["ort"] = _auf(Vector3(sin(w), 0, cos(w)) * (float(r[0]) + 1.0))
		"konzert":
			var t := welt.schichtwelt.trichter.liste[0]
			z["ort"] = Vector3(t.x, _hoch(t.x, t.z), t.z)
	_dazu.rpc(var_to_str(z))

@rpc("authority", "call_local", "reliable")
func _dazu(t: String) -> void:
	var z: Dictionary = str_to_var(t)
	zettel.append(z)
	_nummer = maxi(_nummer, int(z["nr"]) + 1)
	_zeigen()
	Klang.spiele("milbe_murmelt", ORT + Vector3.UP * 1.5)

@rpc("authority", "call_local", "reliable")
func _weg(nr: int, geschafft: bool) -> void:
	var z := _von(nr)
	if z.is_empty():
		return
	zettel.erase(z)
	_puffer.erase(nr)
	if geschafft:
		fertig += 1
		_zuletzt.append(z["art"])
		if _zuletzt.size() > 24:
			_zuletzt.pop_front()
		_feiern(z)
	_zeigen()

func _hoch(x: float, z: float) -> float:
	return welt.gelaende.hoehe(x, z)

func _auf(p: Vector3) -> Vector3:
	return Vector3(p.x, _hoch(p.x, p.z), p.z)

func _luft(p: Vector3) -> float:
	var luft := 9.0
	for s: Array in stadt().sperren:
		luft = minf(luft, Vector2(p.x - s[0].x, p.z - s[0].z).length() - float(s[1]))
	for t in welt.schichtwelt.trichter.liste:
		luft = minf(luft, Vector2(p.x - t.x, p.z - t.z).length() - 2.8)
	return minf(luft, Vector2(p.x - ORT.x, p.z - ORT.z).length() - 1.4)

func _freier_ort(von: float, bis: float) -> Vector3:
	var best := Vector3.ZERO
	var frei := -INF
	for k in 40:
		var w := _zufall.randf() * TAU
		var r := _zufall.randf_range(von, bis)
		var p := Vector3(sin(w) * r, 0, cos(w) * r)
		var l := minf(_luft(p), 1.1) + _zufall.randf() * 0.2
		for z: Dictionary in zettel: # nicht zwei Wünsche auf einem Fleck
			l -= maxf(0.0, 3.0 - Vector2(p.x - z["ort"].x, p.z - z["ort"].z).length())
		if l > frei:
			frei = l
			best = p
	return _auf(best)

func _haus_waehlen(z: Dictionary) -> void:
	var kr := kruste()
	var alle: Array = []
	for k in kr.liste.size():
		if kr.platten(kr.haus[k]) == 4 and kr.liste[k].arbeit < 0.02 and not vergeben(k):
			alle.append(k)
	if alle.is_empty():
		return
	alle.sort_custom(func(a: int, b: int) -> bool: return absf(kr.liste[a].y0 - GRUND) * 3.0 + kr.ort(a).length() < absf(kr.liste[b].y0 - GRUND) * 3.0 + kr.ort(b).length())
	var k: int = alle[_zufall.randi() % mini(12, alle.size())]
	z["kruste"] = k
	z["richtig"] = 0.0
	z["falsch"] = 0.0
	z["werkzeug"] = "hammer" if _zufall.randf() < 0.5 and Spiel.frei("hammer") else "harke"
	z["ort"] = _auf((stadt().plan[kr.haus[k]][0] as Transform3D) * Vector3(0, 0, 2.0))

## Ein bewohntes Haus, weit weg vom Anfang
func _helle_tuer(von: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var weit := -INF
	var s := stadt()
	for nr in s.plan.size():
		if s.bauten[nr].licht > 0.9:
			var o := _auf((s.plan[nr][0] as Transform3D) * Vector3(0, 0, 1.9))
			var d := minf(o.distance_to(von), 17.0) + _zufall.randf() * 5.0 - absf(o.y - GRUND) * 0.4
			if d > weit:
				weit = d
				best = o
	return best

## Zwölf Laternen, möglichst alle auf derselben Terrasse, immer die nächste neben der letzten
func _laternen_reihe() -> Array:
	var je_stufe := {}
	for l: Array in stadt()._teile["laternen"]:
		var o := (l[0] as Transform3D).origin
		var stufe := roundi((o.y - GRUND) / 4.0)
		je_stufe[stufe] = (je_stufe.get(stufe, []) as Array) + [o]
	var gut := je_stufe.keys().filter(func(k: int) -> bool: return k < 3 and je_stufe[k].size() >= 12) # ganz oben wäre die Runde zu lang
	var alle: Array = []
	if gut.is_empty():
		for k: int in je_stufe:
			alle.append_array(je_stufe[k])
	else:
		alle = je_stufe[gut[_zufall.randi() % gut.size()]]
	alle.sort_custom(func(p: Vector3, q: Vector3) -> bool: return atan2(p.x, p.z) < atan2(q.x, q.z))
	var ab := _zufall.randi() % alle.size()
	return range(12).map(func(k: int) -> Vector3: return alle[(ab + k) % alle.size()])

# ---------- Mithelfen ----------

func _von(nr: int) -> Dictionary:
	for z: Dictionary in zettel:
		if int(z["nr"]) == nr:
			return z
	return {}

func _tun(z: Dictionary, wert: float) -> void:
	_puffer[z["nr"]] = float(_puffer.get(z["nr"], 0.0)) + wert

@rpc("any_peer", "call_local", "reliable")
func mitmachen(nr: int, wert: float) -> void:
	var z := _von(nr)
	if not Spiel.bin_gastgeber() or z.is_empty() or not is_finite(wert):
		return
	wert = clampf(wert, -2.0, 2.0)
	var wer: int = welt._absender()
	match z["art"]:
		"wettsaugen":
			if not z.has("uhr"):
				z["uhr"] = RENNEN_S
				z["wir"] = 0.0
				z["gegner"] = 0.0
				_geaendert(z)
				Klang.spiele_flach("pfiff_triller")
		"ausreisser":
			var s: Spieler = welt.spieler.get(wer)
			if s and s.ort.distance_to(z["ort"]) < 3.6:
				z["fort"] = 1.0
		_:
			z["fort"] = clampf(float(z["fort"]) + wert, 0.0, Auftraege.ziel(z["art"]))

## Gastgeber: Jemand löst an einem Haus mit Zettel.
func haus_arbeit(k: int, geleistet: float, werkzeug: String) -> void:
	for z: Dictionary in zettel:
		if int(z.get("kruste", -1)) == k:
			if Auftraege.erlaubt(z, werkzeug):
				z["richtig"] += geleistet
			else:
				z["falsch"] += geleistet
				if _genervt <= 0.0:
					_genervt = 2.5
					_nein.rpc(int(z["nr"]))

@rpc("authority", "call_local", "reliable")
func _nein(nr: int) -> void:
	var z := _von(nr)
	if z.is_empty():
		return
	Klang.spiele("milbe_nein", z["ort"] + Vector3.UP)
	welt.hinweis.emit("Nt-nt! Das Baby wacht auf. Ohne Hammer, bitte." if z["art"] == "schlafende" else "Nt-nt! Oma Krümel wünscht sich: %s" % Auftraege.WERKZEUG[z["werkzeug"]])

func _eingesaugt(_wer: int, teil: Dictionary, _ort: Vector3) -> void:
	if Spiel.bin_gastgeber():
		for z: Dictionary in zettel:
			if z["art"] == "wettsaugen" and z.has("uhr"):
				z["wir"] += float(teil["menge"])

func umhaengen_nah(ort: Vector3) -> bool:
	return offen() and not zettel.is_empty() and _umhaengen <= 0.0 and Vector2(ort.x - ORT.x, ort.z - ORT.z).length() < NAH and ort.y < GRUND + 2.0

## Den obersten Zettel gegen einen anderen tauschen
@rpc("any_peer", "call_local", "reliable")
func umhaengen() -> void:
	_umhaengen = UMHAENGEN_S
	if Spiel.bin_gastgeber() and not zettel.is_empty():
		_zuletzt.append(zettel[0]["art"])
		_weg.rpc(int(zettel[0]["nr"]), false)
		_ziehen()

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	position.y = welt.gelaende.versatz(0, 9)
	_umhaengen -= dt
	_takt_uhr += dt
	_genervt -= dt
	var an := offen()
	_tafel.visible = Spiel.frei("auftraege")
	if not an:
		if not _bilder.is_empty():
			_bilder_weg()
		return
	if _bilder.is_empty() and not zettel.is_empty():
		_zeigen()
	for z: Dictionary in zettel:
		_eigenes(z, dt)
	_puffer_senden(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft:
		_nachhaengen(dt)
		for z: Dictionary in zettel.duplicate():
			_pruefen(z, dt)
	for z: Dictionary in zettel:
		_bewegen(z, dt)

func _puffer_senden(dt: float) -> void:
	_senden -= dt
	if _senden > 0.0:
		return
	_senden = SENDEN_S
	for nr: int in _puffer.keys():
		if _puffer[nr] != 0.0:
			mitmachen.rpc_id(1, nr, _puffer[nr])
	_puffer.clear()
	if Spiel.bin_gastgeber() and Netz.verbunden:
		for z: Dictionary in zettel:
			_stand.rpc(int(z["nr"]), z["fort"], z["ort"], z.get("uhr", -1.0), z.get("wir", 0.0), z.get("gegner", 0.0))

@rpc("authority", "call_remote", "unreliable_ordered")
func _stand(nr: int, fort: float, ort: Vector3, uhr: float, wir: float, gegner: float) -> void:
	var z := _von(nr)
	if z.is_empty():
		return
	z["fort"] = fort
	z["ort"] = ort
	if uhr >= 0.0:
		z["uhr"] = uhr; z["wir"] = wir; z["gegner"] = gegner
	else:
		z.erase("uhr")

func _geaendert(z: Dictionary) -> void:
	if Netz.verbunden:
		_ersetzen.rpc(var_to_str(z))

@rpc("authority", "call_remote", "reliable")
func _ersetzen(t: String) -> void:
	var neu: Dictionary = str_to_var(t)
	for k in zettel.size():
		if zettel[k]["nr"] == neu["nr"]:
			zettel[k] = neu

## Was ich hier vor meinem Bildschirm dazutue
func _eigenes(z: Dictionary, dt: float) -> void:
	var ich := welt.ich
	if not ich.im_nabel():
		return
	var weg := Vector2(ich.ort.x - z["ort"].x, ich.ort.z - z["ort"].z).length()
	match z["art"]:
		"brunnen":
			if ich.spuelung.an and weg < 5.2 and ich.ort.y < GRUND + 3.0:
				_tun(z, dt)
				if randf() < dt * 7.0:
					welt.effekte.zeigen("seife", Vector3(randf_range(-0.8, 0.8), GRUND + 1.2, randf_range(-0.8, 0.8)))
		"konzert":
			var drueckt := ich.steuerung.schiessen
			if drueckt and not _schuss_vorher and ich.tank.menge > 0.0 and weg < 15.0:
				var gut := Auftraege.im_takt(takt(), SCHLAG_S * 2.0)
				_tun(z, 1.0 if gut else -1.0)
				Klang.spiele_flach("haus_licht" if gut else "milbe_nein", Milben.tonhoehe(int(z["fort"]) + 1) if gut else 1.0, 0.7)
	_schuss_vorher = ich.steuerung.schiessen

## Wo die Band gerade ist, in Sekunden. Ohne Band zählt die Uhr.
func takt() -> float:
	var s := Klang.stelle("band_0")
	return s if s >= 0.0 else _takt_uhr

## E an etwas, das zu einem Zettel gehört. Leer = hier gibt es nichts zu drücken.
func aufforderung() -> String:
	if not offen():
		return ""
	var o := welt.ich.ort
	for z: Dictionary in zettel:
		var d := o.distance_to(z["ort"])
		match z["art"]:
			"ausreisser":
				if d < 2.4: return "E: Berta fangen"
			"wettsaugen":
				if d < 3.2 and not z.has("uhr"): return "E: Startpfiff geben"
	return "E: Obersten Zettel umhängen" if umhaengen_nah(o) else ""

func benutzen() -> bool:
	if aufforderung() == "":
		return false
	var o := welt.ich.ort
	for z: Dictionary in zettel:
		var d := o.distance_to(z["ort"])
		if z["art"] == "ausreisser" and d < 2.4 or z["art"] == "wettsaugen" and d < 3.2 and not z.has("uhr"):
			mitmachen.rpc_id(1, z["nr"], 1.0)
			return true
	umhaengen.rpc()
	return true

# ---------- Der Gastgeber schaut nach ----------

func _pruefen(z: Dictionary, dt: float) -> void:
	var ziel := Auftraege.ziel(z["art"])
	match z["art"]:
		"oma", "schlafende": _haus_pruefen(z)
		"ausreisser": _berta(z, dt)
		"hochzeit": _konfetti_zaehlen(z)
		"schule": _goldfussel(z)
		"wettsaugen": _rennen(z, dt)
		"laterne": _laternen(z, dt)
		"umzug": _klavier(z, dt)
		"foto": _stillhalten(z, dt)
		"bruecke":
			for r in welt.schichtwelt.rutschen.liste:
				for p: Vector3 in [r.von, r.bis]:
					if r.alter < 60.0 and Vector2(p.x - z["ort"].x, p.z - z["ort"].z).length() < 4.5:
						z["fort"] = 1.0
	if float(z["fort"]) >= ziel - 0.001:
		_weg.rpc(int(z["nr"]), true)
		Spiel.auftrag_belohnen()

func _haus_pruefen(z: Dictionary) -> void:
	var kr := kruste()
	var k := int(z.get("kruste", -1))
	if k < 0 or k >= kr.liste.size():
		_weg.rpc(int(z["nr"]), false)
		return
	z["fort"] = minf(kr.liste[k].arbeit, 0.99)
	if kr.liste[k].rest > 0.0:
		return
	if float(z["falsch"]) <= float(z["richtig"]) * 0.12 and float(z["richtig"]) > 0.0:
		z["fort"] = 1.0
		return
	var n := z.duplicate() # mit dem falschen Werkzeug: Es findet sich ein anderes Haus
	_weg.rpc(int(z["nr"]), false)
	if "oma" in _moegliche():
		aufhaengen(n["art"])

func _naechster(ort: Vector3) -> Spieler:
	var best: Spieler = null
	for s: Spieler in welt.spieler.values():
		if best == null or s.ort.distance_to(ort) < best.ort.distance_to(ort):
			best = s
	return best

## Berta hockt still, bis jemand zu schnell kommt. Dann rennt sie ein Stück und muss verschnaufen.
func _berta(z: Dictionary, dt: float) -> void:
	var s := _naechster(z["ort"])
	var o: Vector3 = z["ort"]
	var d := s.ort.distance_to(o)
	z["puste"] = clampf(float(z.get("puste", 2.4)) + dt * (0.5 if not z.get("rennt", false) else -1.0), 0.0, 2.4)
	if z.get("rennt", false):
		if z["puste"] <= 0.0 or d > 9.0:
			z["rennt"] = false
			_geaendert(z)
			return
		var weg := ((o - s.ort) * Vector3(1, 0, 1)).normalized()
		var best := o
		var gut := -INF
		for k in 7:
			var p := o + weg.rotated(Vector3.UP, (k - 3) * 0.5) * 0.8
			if Vector2(p.x, p.z).length() < 17.6:
				var l := minf(_luft(p), 0.6) * 3.0 - absf(k - 3) * 0.2 - absf(_hoch(p.x, p.z) - o.y) * 0.6
				if l > gut:
					gut = l
					best = p
		var hin := ((best - o) * Vector3(1, 0, 1)).normalized()
		z["ort"] = _auf(o + hin * 5.4 * dt)
	elif d < 5.0 and Vector2(s.tempo.x, s.tempo.z).length() > 3.4 and z["puste"] > 1.6: # wer schleicht, kommt heran
		z["rennt"] = true
		_geaendert(z)
		_quiekt.rpc(o)

@rpc("authority", "call_local", "reliable")
func _quiekt(o: Vector3) -> void:
	Klang.spiele("milbe_kichert", o, 1.5)
	welt.effekte.zeigen("staub", o)

func _konfetti_zaehlen(z: Dictionary) -> void:
	var feld := welt.fusselfeld
	var mitte: Vector3 = z["ort"] + Vector3.UP * 3.4
	for i in feld._aktiv:
		if feld._z[i] == Fusselfeld.Z.SCHUSS and feld._ort[i].distance_squared_to(mitte) < 9.0 and not _gezaehlt.has(feld._schl[i]):
			_gezaehlt[feld._schl[i]] = true
			z["fort"] = minf(Auftraege.ziel("hochzeit"), z["fort"] + 2.0)
			_platzt.rpc(feld._ort[i])
	if _gezaehlt.size() > 400:
		_gezaehlt.clear()

@rpc("authority", "call_local", "unreliable")
func _platzt(o: Vector3) -> void:
	welt.effekte.zeigen("konfetti", o)
	Klang.spiele("milbe_kichert", o, 1.3, 0.5)

func _goldfussel(z: Dictionary) -> void:
	var t: int = z.get("traegt", 0)
	if t == 0 or not welt.spieler.has(t):
		for s: Spieler in welt.spieler.values():
			if s.ort.distance_to(z["ort"]) < 2.2:
				z["traegt"] = s.id
				_geaendert(z)
				_quiekt.rpc(z["ort"])
		return
	var s: Spieler = welt.spieler[t]
	z["ort"] = s.ort
	if s.ort.distance_to(z["ziel"]) < 2.8:
		z["fort"] = 1.0

func _rennen(z: Dictionary, dt: float) -> void:
	if not z.has("uhr"):
		return
	z["uhr"] -= dt
	z["gegner"] += Spiel.wert("saugkraft") * GEGNER * dt * pow(welt.spieler.size(), 0.9) * (1.0 + 0.5 * sin(z["uhr"] * 0.9))
	z["fort"] = minf(0.99, 1.0 - float(z["uhr"]) / RENNEN_S)
	if z["uhr"] <= 0.0:
		if z["wir"] > z["gegner"]:
			z["fort"] = 1.0
		else:
			z.erase("uhr")
			z["fort"] = 0.0
			_geaendert(z)
			_verloren.rpc()

@rpc("authority", "call_local", "reliable")
func _verloren() -> void:
	welt.hinweis.emit("Knapp! Die Feuerwehr war schneller. Noch einmal?")
	Klang.spiele_flach("milbe_kichert")

func _laternen(z: Dictionary, dt: float) -> void:
	var reihe: Array = z["reihe"]
	var n := int(z["fort"])
	if n > 0:
		z["uhr"] = float(z.get("uhr", LATERNEN_S)) - dt
		if z["uhr"] <= 0.0:
			z["fort"] = 0.0
			z["ort"] = reihe[0]
			z.erase("uhr")
			_geaendert(z)
			_ausgegangen.rpc()
			return
	var o: Vector3 = reihe[mini(n, reihe.size() - 1)]
	for s: Spieler in welt.spieler.values():
		if Vector2(s.ort.x - o.x, s.ort.z - o.z).length() < 2.7 and absf(s.ort.y - o.y) < 5.0:
			z["fort"] = float(n + 1) if n + 1 < reihe.size() else Auftraege.ziel("laterne")
			z["ort"] = reihe[mini(n + 1, reihe.size() - 1)]
			_angezuendet.rpc(o, n)
			return

@rpc("authority", "call_local", "reliable")
func _angezuendet(o: Vector3, n: int) -> void:
	Klang.spiele("haus_tuer", o + Vector3.UP * 1.6, Milben.tonhoehe(n + 1))
	welt.effekte.zeigen("funken", o + Vector3.UP * 1.7)
	Look.stadt_licht_dazu(o + Vector3(0, 1.6, 0), 0.8)

@rpc("authority", "call_local", "reliable")
func _ausgegangen() -> void:
	welt.hinweis.emit("Zu langsam, die Laternen sind wieder aus. Noch einmal von vorn!")

## Das Klavier läuft dem nach, der vorausgeht. Ist er zu weit weg, setzen sie es ab.
func _klavier(z: Dictionary, dt: float) -> void:
	var s := _naechster(z["ort"])
	var o: Vector3 = z["ort"]
	var d := ((s.ort - o) * Vector3(1, 0, 1))
	z["traegt"] = 1 if d.length() < 9.0 and d.length() > 2.6 and absf(s.ort.y - o.y) < 6.0 else 0
	if z["traegt"] == 1:
		if Vector2(o.x, o.z).distance_to(z.get("war", Vector2.INF)) > 1.8:
			z["war"] = Vector2(o.x, o.z)
			z["haengt"] = 0.0
		z["haengt"] = float(z.get("haengt", 0.0)) + dt
		if float(z["haengt"]) > 2.0: # kein Durchkommen: Sie heben es übers Dach
			z["haengt"] = 0.0
			z["hebt"] = 3.0
		z["hebt"] = float(z.get("hebt", 0.0)) - dt
		var p := o + d.normalized() * 3.4 * dt
		var dach := -INF
		for q: Array in stadt().sperren: # um die Häuser herum
			if absf(q[0].y - o.y) < 2.8:
				var ab := Vector3(p.x - q[0].x, 0, p.z - q[0].z)
				var r := float(q[1]) + 0.7
				if ab.length() < r:
					dach = maxf(dach, q[0].y + float(q[2]) + 0.2)
					if float(z["hebt"]) <= 0.0:
						p = Vector3(q[0].x, 0, q[0].z) + ab.normalized() * r + ab.normalized().cross(Vector3.UP) * (3.0 * dt * (1.0 if ab.cross(d).y < 0.0 else -1.0))
		if float(z["hebt"]) <= 0.0:
			dach = -INF
		elif dach > -INF:
			z["hebt"] = maxf(float(z["hebt"]), 0.3) # nicht mitten auf dem Dach loslassen
		var h := maxf(_hoch(p.x, p.z), dach)
		z["ort"] = Vector3(p.x, move_toward(o.y, h, dt * 4.0), p.z) if absf(h - o.y) < 0.5 else Vector3(o.x, move_toward(o.y, h, dt * 4.0), o.z) if h > o.y else Vector3(p.x, move_toward(o.y, h, dt * 6.0), p.z)
	else: # abgesetzt wird auf dem Boden, nicht auf halber Höhe an der Stufe
		z["ort"] = Vector3(o.x, move_toward(o.y, _hoch(o.x, o.z), dt * 6.0), o.z)
	if Vector2(z["ort"].x - z["ziel"].x, z["ort"].z - z["ziel"].z).length() < 3.4: # sie halten 2,6 m Abstand zu dem, der vor der Tür wartet
		z["fort"] = 1.0

func _stillhalten(z: Dictionary, dt: float) -> void:
	var alle := true
	for s: Spieler in welt.spieler.values():
		alle = alle and s.ort.distance_to(z["ort"]) < 3.4 and Vector2(s.tempo.x, s.tempo.z).length() < 0.4
	z["fort"] = float(z["fort"]) + dt if alle else maxf(0.0, float(z["fort"]) - dt * 2.0)

# ---------- Feiern ----------

func _feiern(z: Dictionary) -> void:
	var o: Vector3 = z["ort"]
	for k in 3:
		welt.effekte.zeigen("konfetti", o + Vector3(randf_range(-1, 1), 1.5 + 0.5 * k, randf_range(-1, 1)))
	Klang.spiele("chor_jubel", o, 1.05)
	Klang.spiele_flach("handschlag")
	welt.hinweis.emit("Geschafft: %s. Dafür gibt es einen Perlmuttknopf!" % Auftraege.ueberschrift(z["art"]))
	match z["art"]:
		"brunnen": _fontaene()
		"foto": _foto(z)
		"ausreisser":
			var b: Bild = _bilder.get(z["nr"])
			if b and b.ap:
				b.ap.play("zusammenrollen")

## Der Brunnen spuckt eine Fontäne: Wer drin steht, fliegt mit.
var _spritzt := 0.0

func _fontaene() -> void:
	_spritzt = 5.0
	Klang.spiele("plopp", Vector3(0, GRUND + 1.0, 0), 0.6)
	var s := Effekte.saeule(Vector3(0, GRUND + 1.0, 0), Color(0.75, 0.93, 1.0, 0.6), Color(0.9, 0.98, 1.0, 0.0), 0.8, 15.0)
	add_child(s)
	var tw := s.create_tween()
	tw.tween_interval(_spritzt)
	tw.tween_property(s, "emitting", false, 0.0)
	tw.tween_interval(2.4)
	tw.tween_callback(s.queue_free)

func _physics_process(dt: float) -> void:
	if _spritzt <= 0.0:
		return
	_spritzt -= dt
	var ich := welt.ich
	if ich.im_nabel() and Vector2(ich.ort.x, ich.ort.z).length() < 3.6 and ich.ort.y < GRUND + 9.0:
		ich.tempo.y = maxf(ich.tempo.y, 7.0)

## Ein echtes Foto: Eine zweite Kamera nimmt ein einziges Bild auf und hängt es neben das Brett.
func _foto(z: Dictionary) -> void:
	Klang.spiele("schloss_klick", z["ort"], 1.6)
	var bild := SubViewport.new()
	bild.size = Vector2i(640, 440)
	bild.render_target_update_mode = SubViewport.UPDATE_ONCE
	bild.world_3d = get_world_3d()
	var k := Camera3D.new()
	k.fov = 52.0
	k.cull_mask = 1 | Kulisse.TIEF
	bild.add_child(k)
	add_child(bild)
	var o: Vector3 = z["ort"]
	var von := o + (Vector3(-o.x, 0, -o.z).normalized() if Vector2(o.x, o.z).length() > 1.0 else Vector3.BACK) * -3.9 + Vector3.UP * 1.7
	k.global_position = von
	k.look_at(o + Vector3.UP * 0.95)
	var ich := Modelle.laden("mitspieler")
	ich.position = Vector3(welt.ich.ort.x, _hoch(welt.ich.ort.x, welt.ich.ort.z), welt.ich.ort.z)
	add_child(ich)
	ich.rotation.y = atan2(von.x - o.x, von.z - o.z)
	(ich.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("winken")
	(ich.find_child("AnimationPlayer", true, false) as AnimationPlayer).seek(0.5, true)
	welt.volk.jubeln(1.5)
	await RenderingServer.frame_post_draw
	ich.queue_free()
	if DisplayServer.get_name() != "headless":
		var b := bild.get_texture().get_image()
		if b and not b.is_empty():
			DirAccess.make_dir_recursive_absolute("user://fotos")
			b.save_webp("user://fotos/platz%02d_%d.webp" % [Spiel.platz, posmod(fertig, 3)], true, 0.85)
			_fotos_zeigen()
	bild.queue_free()

# ---------- Bilder ----------

func _brett_bauen() -> void:
	_tafel = Node3D.new()
	_tafel.position = ORT
	_tafel.rotation.y = atan2(-ORT.x, -ORT.z)
	add_child(_tafel)
	for q: Array in [[Vector3(-0.95, 0.95, 0), Vector3(0.09, 1.9, 0.09), "Holz"], [Vector3(0.95, 0.95, 0), Vector3(0.09, 1.9, 0.09), "Holz"], [Vector3(0, 1.32, 0.02), Vector3(1.85, 1.05, 0.06), "HolzHell"], [Vector3(0, 1.9, 0.04), Vector3(2.1, 0.09, 0.2), "Koralle"]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[1]
		m.mesh = b
		m.position = q[0]
		m.material_override = Look.stoff(q[2])
		_tafel.add_child(m)
	for k in 3:
		var p := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.52, 0.66, 0.012)
		p.mesh = b
		p.material_override = Look.stoff("Creme")
		p.position = Vector3((k - 1) * 0.58, 1.33 + 0.04 * sin(k * 2.3), 0.06)
		p.rotation.z = (k - 1) * 0.05 + 0.03
		_tafel.add_child(p)
		var l := Label3D.new()
		l.font = Stil.anzeige()
		l.font_size = 40
		l.outline_size = 0
		l.pixel_size = 0.0019
		l.width = 240
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Stil.TINTE
		l.position.z = 0.012
		l.visibility_range_end = 14.0
		p.add_child(l)
		_papier.append(l)
		var nadel := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.028; s.height = 0.056
		nadel.mesh = s
		nadel.material_override = Look.stoff("Koralle")
		nadel.position = Vector3(0, 0.27, 0.02)
		p.add_child(nadel)
	_fotos_zeigen()

var _rahmen: Array[Node3D] = []

func _fotos_zeigen() -> void:
	for n in _rahmen:
		n.queue_free()
	_rahmen.clear()
	for k in 3:
		var pfad := "user://fotos/platz%02d_%d.webp" % [Spiel.platz, k]
		if not FileAccess.file_exists(pfad):
			continue
		var b := Image.load_from_file(pfad)
		if b == null:
			continue
		var s := Sprite3D.new()
		s.texture = ImageTexture.create_from_image(b)
		s.pixel_size = 0.0009
		s.position = Vector3((k - 1) * 0.62, 2.2 + 0.03 * k, 0.02)
		s.rotation.z = (k - 1) * -0.07
		_tafel.add_child(s)
		_rahmen.append(s)

func _bilder_weg() -> void:
	for b: Bild in _bilder.values():
		b.wurzel.queue_free()
	_bilder.clear()

## Was zu den Zetteln in der Stadt steht: neu anlegen, was fehlt, wegräumen, was erledigt ist.
func _zeigen() -> void:
	if _tafel == null:
		return
	for k in 3:
		(_papier[k].get_parent() as Node3D).visible = k < zettel.size()
		if k < zettel.size():
			_papier[k].text = Auftraege.ueberschrift(zettel[k]["art"])
	for nr: int in _bilder.keys():
		if _von(nr).is_empty():
			var b: Bild = _bilder[nr]
			_bilder.erase(nr)
			var tw := b.wurzel.create_tween()
			tw.tween_interval(1.2)
			tw.tween_property(b.wurzel, "scale", Vector3.ONE * 0.01, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			tw.tween_callback(b.wurzel.queue_free)
	if offen():
		for z: Dictionary in zettel:
			if not _bilder.has(z["nr"]):
				_bilder[z["nr"]] = _bild_bauen(z)

func _milbe(eltern: Node3D, o: Vector3, gier: float, hut: String, was: String) -> AnimationPlayer:
	var m := Modelle.laden("milbe")
	for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
		h.visible = hut != "" and h.name.begins_with("Hut_" + hut)
	for h: String in ["Koffer", "Klammer", "Zunge"]:
		(m.find_child(h, true, false) as Node3D).visible = false
	m.position = o
	m.rotation.y = gier
	eltern.add_child(m)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	ap.get_animation(was).loop_mode = Animation.LOOP_LINEAR
	ap.play(was)
	ap.seek(randf() * 0.5)
	return ap

func _bild_bauen(z: Dictionary) -> Bild:
	var b := Bild.new()
	b.wurzel = Node3D.new()
	add_child(b.wurzel)
	b.wimpel = _wimpel()
	b.wurzel.add_child(b.wimpel)
	var o: Vector3 = z["ort"]
	var innen := atan2(-o.x, -o.z)
	match z["art"]:
		"ausreisser":
			b.ding = Modelle.laden("assel")
			b.ding.scale = Vector3.ONE * 1.5
			var fluse := MeshInstance3D.new()
			fluse.name = "Tarnung"
			fluse.mesh = Look.netz("staubfluse", "FluseMittel1")
			fluse.material_override = Look.material("fluse")
			fluse.scale = Vector3.ONE * 0.62
			fluse.position.y = 0.34
			b.ding.add_child(fluse)
			b.wimpel.visible = false # suchen gehört dazu
		"hochzeit":
			_milbe(b.wurzel, o + Vector3(cos(innen), 0, -sin(innen)) * 0.36, innen, "zylinder", "winken")
			_milbe(b.wurzel, o - Vector3(cos(innen), 0, -sin(innen)) * 0.36, innen, "schirm", "winken")
		"schule":
			b.ding = _gold()
		"wettsaugen":
			for k in 3:
				_milbe(b.wurzel, o + Vector3(cos(innen), 0, -sin(innen)) * (k - 1) * 0.8, innen, "erbse", "jubeln")
		"umzug":
			b.ding = Node3D.new()
			var kl := Modelle.laden("klavier")
			kl.scale = Vector3.ONE * 0.62 # ein Milbenklavier
			(kl.find_child("Hocker", true, false) as Node3D).visible = false
			b.ding.add_child(kl)
			for k in 14:
				_milbe(b.ding, Vector3((k % 7 - 3) * 0.2, -0.42, -0.2 if k < 7 else 0.24), 0.0, "nuss" if k % 3 == 0 else "", "tragen")
		"foto":
			var p := o + Vector3(-sin(innen), 0, -cos(innen)) * 3.9
			_kamera_bauen(b.wurzel, _auf(p), innen)
		"schlafende":
			_milbe(b.wurzel, _auf(o + Vector3(1.2, 0, 0.4)), innen, "", "winken")
		"oma":
			_milbe(b.wurzel, _auf(o + Vector3(0.9, 0, 0.3)), innen, "schirm", "winken")
		"laterne":
			for q: Vector3 in z["reihe"]:
				var k := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = 0.16; s.height = 0.32
				k.mesh = s
				var m := StandardMaterial3D.new()
				m.albedo_color = Color("ffb347")
				m.emission_enabled = true
				m.emission = Color("ff9a30")
				m.emission_energy_multiplier = 2.4
				k.material_override = m
				k.position = q + Vector3.UP * 2.75
				b.wurzel.add_child(k)
				b.kugeln.append(k)
	if b.ding:
		b.wurzel.add_child(b.ding)
		b.ap = b.ding.find_child("AnimationPlayer", true, false) if z["art"] == "ausreisser" else null
	b.ort = o
	return b

## Ein kleiner Wimpel zeigt, wo der Wunsch ist.
func _wimpel() -> Node3D:
	var n := Node3D.new()
	var stab := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.025; c.bottom_radius = 0.035; c.height = 2.4
	stab.mesh = c
	stab.position.y = 1.2
	stab.material_override = Look.stoff("HolzHell")
	n.add_child(stab)
	var tuch := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(0.5, 0.75, 0.03)
	tuch.mesh = p
	tuch.name = "Tuch"
	tuch.rotation.z = -PI * 0.5
	tuch.position = Vector3(0.38, 2.08, 0)
	tuch.material_override = Look.stoff("Koralle")
	n.add_child(tuch)
	return n

func _gold() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = Look.netz("staubfluse", "FluseMittel0")
	m.material_override = Look.stoff("Gold")
	m.scale = Vector3.ONE * 0.55
	n.add_child(m)
	var l := OmniLight3D.new()
	l.light_color = Color("ffc35a")
	l.omni_range = 5.0
	l.light_energy = 1.4
	n.add_child(l)
	return n

func _kamera_bauen(eltern: Node3D, o: Vector3, gier: float) -> void:
	var n := Node3D.new()
	n.position = o
	n.rotation.y = gier
	eltern.add_child(n)
	for k in 3:
		var b := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.03; c.bottom_radius = 0.02; c.height = 1.35
		b.mesh = c
		b.material_override = Look.stoff("HolzHell")
		b.position = Vector3(sin(k * TAU / 3.0) * 0.24, 0.64, cos(k * TAU / 3.0) * 0.24)
		b.rotation = Vector3(-cos(k * TAU / 3.0) * 0.32, 0, sin(k * TAU / 3.0) * 0.32)
		n.add_child(b)
	var kasten := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.52, 0.4, 0.34)
	kasten.mesh = q
	kasten.position.y = 1.45
	kasten.material_override = Look.stoff("Petrol")
	n.add_child(kasten)
	var rohr := MeshInstance3D.new()
	var r := CylinderMesh.new()
	r.top_radius = 0.15; r.bottom_radius = 0.12; r.height = 0.24
	rohr.mesh = r
	rohr.rotation.x = PI * 0.5
	rohr.position = Vector3(0, 1.45, 0.27)
	rohr.material_override = Look.stoff("Messing")
	n.add_child(rohr)
	_milbe(n, Vector3(0.62, 0, -0.1), 0.0, "zylinder", "winken")

func _bewegen(z: Dictionary, dt: float) -> void:
	var b: Bild = _bilder.get(z["nr"])
	if b == null:
		return
	var o: Vector3 = z["ort"]
	var uhr := Time.get_ticks_msec() * 0.001
	var tuch := b.wimpel.get_node("Tuch") as Node3D
	tuch.rotation.y = 0.35 * sin(uhr * 3.0 + z["nr"])
	var wo := o
	match z["art"]:
		"schule", "umzug":
			wo = z["ziel"]
		"laterne":
			for k in b.kugeln.size():
				b.kugeln[k].visible = k >= int(z["fort"])
				b.kugeln[k].scale = Vector3.ONE * (1.0 + (0.5 + 0.4 * sin(uhr * 6.0) if k == int(z["fort"]) else 0.0))
		"hochzeit", "foto", "wettsaugen":
			wo = o + Vector3(1.3, 0, -0.3)
		"brunnen":
			wo = Vector3(1.75, GRUND, 1.75)
	b.wimpel.position = Vector3(wo.x, welt.gelaende.hoehe(wo.x, wo.z), wo.z)
	if z["art"] == "konzert": # wippt im Takt
		var f := fposmod(takt(), SCHLAG_S * 2.0) / (SCHLAG_S * 2.0)
		b.wimpel.position += Vector3(2.9, 0, 0.6)
		b.wimpel.scale = Vector3.ONE * (1.0 + 0.45 * exp(-f * 6.0))
	if b.ding == null:
		return
	var vorher := b.ort
	b.ort = b.ort.lerp(o, 1.0 - exp(-dt * 14.0)) if b.ort.distance_to(o) < 8.0 else o
	var lauf := (b.ort - vorher) * Vector3(1, 0, 1)
	match z["art"]:
		"ausreisser":
			b.ding.position = b.ort
			var rennt := lauf.length() > dt * 0.6
			if lauf.length() > 0.004:
				b.ding.rotation.y = lerp_angle(b.ding.rotation.y, atan2(lauf.x, lauf.z), 1.0 - exp(-dt * 12.0))
			Nachlauf.spiele(b.ap, "laufen" if rennt else "ruhe", 0.1)
			if b.ap.current_animation == "laufen" and not b.ap.is_playing():
				b.ap.play("laufen")
			var t := b.ding.get_node("Tarnung") as Node3D # der Schwanzwackler verrät sie
			t.rotation.y = 0.3 * sin(uhr * 9.0) * maxf(0.0, sin(uhr * 0.9)) if not rennt else 0.5 * sin(uhr * 22.0)
			t.position.y = 0.34 + (0.08 * absf(sin(uhr * 20.0)) if rennt else 0.0)
		"schule":
			var getragen: bool = int(z.get("traegt", 0)) != 0
			b.ding.position = b.ort + (Vector3(0, 2.25, 0) + (welt.ich.blick() * Vector3(1, 0, 1)).normalized() * 1.2 if getragen else Vector3(0, 0.55 + 0.1 * sin(uhr * 2.0), 0))
			b.ding.rotate_y(dt * 1.4)
		"umzug":
			var traegt: bool = int(z.get("traegt", 0)) == 1
			b.ding.position = b.ort + Vector3.UP * (0.42 + (0.035 * absf(sin(uhr * 12.0)) if traegt else 0.0))
			if lauf.length() > 0.004:
				b.ding.rotation.y = lerp_angle(b.ding.rotation.y, atan2(lauf.x, lauf.z), 1.0 - exp(-dt * 3.0))
			b.ding.rotation.z = 0.03 * sin(uhr * 6.0) if traegt else 0.0
			if traegt and fmod(uhr, 1.92) < dt:
				Klang.spiele("hauruck", b.ort, 1.15, 0.5)
