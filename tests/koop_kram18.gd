class_name KoopKram18
extends RefCounted
## Schicht 18 zu zweit: Der Gast streut Juckpulver, dreht an der Uhr, putzt ein Fenster, legt Schienen, wählt, fragt die Strickmilbe und bindet Seile fest.
## Beide schreiben nach jedem Schritt eine Zeile. Bis auf die Hand, die der Gastgeber führt, muss alles gleich sein.

const KNOEPFE: Array[String] = ["riesenhand", "kratzen", "postmilben", "strassenspaghetti", "kirchturmuhr", "fusselstern", "fensterputzer", "milbenstaat", "achterbahn", "dachlawine", "echoantwort"]
const PLAN: Array[float] = [3.0, 5.0, 17.0, 21.0, 32.0, 37.0, 44.0, 48.0, 52.0, 56.0, 72.0, 120.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _haus := -1

func _hier(x: float, z: float) -> void:
	welt.ich.ort = Vector3(x, welt.gelaende.hoehe(x, z), z)
	welt.ich.tempo = Vector3.ZERO

func schritt(dt: float) -> bool:
	var sw := welt.schichtwelt
	var kl := sw.kleinstadt
	var br := sw.brocken as Haeuser
	var ich := welt.ich
	var vor := _uhr
	_uhr += dt
	var takt := floori(_uhr) != floori(vor)
	if stufe == 2 and takt: # beide streuen, weit auseinander
		if _haus < 0 or br.liste[_haus].rest <= 0.0:
			_haus = br.naechstes(Vector3(-9.0 if chef else 9.0, 0, 4.0))
		var o := br.ort(_haus)
		kl.streuen(o, o + Vector3(2.0, 0, 0))
	if stufe == 4 and not chef:
		_hier(0.0, 4.2)
		kl.leben.dreht.rpc_id(1)
	if stufe == 6 and not chef and takt:
		kl.bahn._wunsch.rpc_id(1, Vector3(8.0 - 2.4 * (_uhr - PLAN[5]), -41.0, 7.0))
	if stufe >= 11 and kl != null: # nach dem Durchbruch stehen beide in Schicht 19
		var f := kl.flug
		if f.phase == Rathausflug.P.SEILE and takt:
			for q in 6:
				if f.gebunden[q] == 0 and q % 2 == int(chef):
					f.binden.rpc_id(1, q)
					break
		elif f.phase == Rathausflug.P.PULVER and not chef and takt:
			kl.streuen(Vector3(0, kl.rathaus_y(), 3.0), Vector3(1.0, kl.rathaus_y(), 3.0))
		elif f.phase in [Rathausflug.P.OFFEN, Rathausflug.P.WEG] and Vector2(ich.ort.x, ich.ort.z).length() > 2.0 and ich.im_nabel():
			ich.ort.x *= 0.98; ich.ort.z *= 0.98
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1:
				_hier(-6.0 if chef else 6.0, 9.0)
				return true
			2: _melden("gekauft")
			3: _melden("gestreut")
			4: pass
			5:
				_melden("Uhr")
				if not chef: kl.fenster._putzen.rpc(3)
			6: _melden("Fenster")
			7:
				_melden("Schienen")
				if chef: kl.leben.wahl_in = 0.0
			8:
				if not chef: kl.leben._stimme.rpc("kinder")
			9:
				_melden("gewählt")
				if chef:
					kl.leben.wahl_uhr = Stadtleben.WAHL_S - 1.0
					kl.ereignisse._starten.rpc("strick")
			10:
				if not chef: kl.ereignisse._fragen.rpc()
			11:
				_melden("Strickmilbe")
				if chef: Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
			12: _melden("Rathaus")
	return false

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	var kl := sw.kleinstadt
	if kl == null:
		print("KRAM %-9s: %.0fs %s | Schicht %d" % ["gastgeber" if chef else "gast", _uhr, was, Spiel.stand.schicht_nr])
		return
	var br := sw.brocken as Haeuser
	var rest := 0.0
	var arbeit := 0.0
	for b in br.liste:
		rest += b.rest
		arbeit += b.arbeit
	print("KRAM %-9s: %.0fs %s | Häuser %.0f Arbeit %.1f lose %.0f | Hand %s Pulver %s | Uhr %d frei %s | Fenster %d | Schienen %d | Gesetz %s | Strick %d | Straßen weg %d | Südhang %s | Rathaus %d Seile %d | unten %s, ich %.0f" % ["gastgeber" if chef else "gast", _uhr, was, rest, arbeit, sw.masse.flocken(), Handliste.P.keys()[kl.hand.phase], kl.pulver.wirkt.keys(), int(kl.leben.stunde), kl.leben.selbst_frei, kl.fenster.geputzt.count(1), kl.bahn.punkte.size(), kl.leben.gesetz, kl.ereignisse.strick, kl.strassen.liste.filter(func(s: Stadtstrassen.Strasse) -> bool: return s.z == Stadtstrassen.Z.WEG).size(), str(Spiel.stand.groesster.get("suedhang", [])).sha1_text().left(6), kl.flug.phase, kl.flug.gebunden.count(1), Spiel.stand.unten_offen(), welt.ich.ort.y])
