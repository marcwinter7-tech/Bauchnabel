class_name Schichtwelt
extends Node3D
## Alles, was ab Schicht 2 im offenen Nabel passiert: Masse, Decke, Brocken, Trichter, Knoten, Funde, Ereignisse.
## Welche Schicht das ist, bestimmen Thema (Aussehen) und balancing.json (Mengen). Der Gastgeber entscheidet.

const MASSE_ABGLEICH_S := 20.0
const FINGER_AB := 0.45
const RESERVE := 1.15

var welt: Welt
var thema: Thema
var masse := Masse.new()
var bild := MasseBild.new()
var decke := Decke.new()
var brocken := Brocken.new()
var trichter := Fangtrichter.new()
var knoten := Knoten.new()
var funde := Fundstuecke.new()
var finger := Finger.new()
var raum := Nabelraum.new()

var _abgleich := 0.0
var _magen := 240.0
var _muerbe := 1.0

func aufbauen(w: Welt, nr: int) -> void:
	welt = w
	thema = Thema.fuer(nr)
	var g := w.gelaende
	var d: Dictionary = Spiel.stand.lagen[nr]["welt"]
	var l := Spiel.bal.schicht(nr)
	var koop := Spiel.bal.koop_menge(int(Spiel.stand.lagen[nr]["spieler"]))
	# Lose liegt nur so viel, dass man für den Durchbruch auch große Brocken lösen muss (Anteil "fest_anteil")
	var lose := float(l["masse"]) / Spiel.bal.flocke(nr) * (1.0 - float(l["fest_anteil"])) * RESERVE
	masse.anlegen(g.haut, thema.oberflaeche, lose * koop)
	if d.has("masse"):
		masse.auspacken(d["masse"])
	masse.beruhigen(60)
	g.masse = masse
	bild.aufbauen(masse, thema)
	add_child(raum)
	raum.aufbauen(w, thema)
	add_child(bild)
	add_child(decke)
	add_child(brocken)
	add_child(trichter)
	brocken.aufbauen(w, masse, thema, roundi(float(l["brocken"][2]["anzahl"]) * koop), d.get("brocken", []))
	decke.aufbauen(w, masse, thema)
	decke.fuellen()
	trichter.aufbauen(w, d.get("trichter", []))
	knoten.welt = w
	funde.welt = w
	finger.welt = w
	for n: Node in [knoten, funde, finger]:
		add_child(n)
	knoten.aufbauen(d.get("faeden", []))
	finger.vorbei = d.get("finger", false)
	_magen = float(d.get("magen", 200.0))

func packen() -> Dictionary:
	# Herumliegendes wird beim Speichern der Masse zugeschlagen, damit nichts verloren geht
	var m := masse.packen()
	var feld := welt.fusselfeld
	var flocke := Spiel.bal.flocke(thema.nr)
	var lose := []
	for i in Fusselfeld.MAX:
		if feld._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT] and Tank.schicht_von(feld._art[i]) == thema.nr:
			lose.append([snappedf(feld._ort[i].x, 0.1), snappedf(feld._ort[i].z, 0.1), snappedf(feld._menge[i] / flocke, 0.01)])
	return {"masse": m, "lose": lose, "brocken": brocken.packen(), "trichter": trichter.packen(), "faeden": knoten.packen(), "finger": finger.vorbei, "magen": _magen}

## Nach dem Laden: was lose herumlag, liegt wieder auf der Masse.
func lose_zurueck() -> void:
	for a: Array in Spiel.stand.lagen[thema.nr]["welt"].get("lose", []):
		masse.schuetten(a[0], a[1], a[2])

func _process(dt: float) -> void:
	if not Spiel.laeuft or not Spiel.bin_gastgeber() or Spiel.stand.unten_offen():
		return
	_abgleich += dt
	if Netz.verbunden and _abgleich > MASSE_ABGLEICH_S:
		_abgleich = 0.0
		_masse_setzen.rpc(masse.packen())
	var m := Kaeufe.muerbe(Spiel.bal, Spiel.stand)
	if m > _muerbe * 1.9:
		_muerbe = m
		_muerbe_werden.rpc(m, randi())
	elif m <= 1.0:
		_muerbe = 1.0
	# mit "Hungriger Bauch" knurrt er öfter
	_magen -= dt * (1.4 if Spiel.stand.stufen.has("hungriger_bauch") else 1.0)
	if _magen <= 0.0 and not finger.laeuft():
		_magen = randf_range(240.0, 360.0)
		_magenknurren.rpc(randi())
	if not finger.vorbei and Spiel.stand.anteil(Spiel.bal) > FINGER_AB:
		_finger.rpc()

@rpc("authority", "call_remote", "reliable")
func _masse_setzen(t: String) -> void:
	masse.auspacken(t)

# ---------- Brocken lösen ----------

func arbeit_melden(k: int, geleistet: float, kraft: float) -> void:
	if Spiel.bin_gastgeber():
		brocken.arbeiten(k, geleistet, kraft, welt.ich.ort)
	else:
		_arbeit.rpc_id(1, k, geleistet, kraft)
	if Netz.verbunden:
		_zieht_an.rpc(k)

@rpc("any_peer", "call_remote", "reliable")
func _arbeit(k: int, geleistet: float, kraft: float) -> void:
	var s: Spieler = welt.spieler.get(multiplayer.get_remote_sender_id())
	if Spiel.bin_gastgeber() and s and k >= 0 and k < brocken.liste.size() and geleistet > 0.0 and is_finite(geleistet) and is_finite(kraft):
		brocken.arbeiten(k, minf(geleistet, Spiel.wert("loesekraft") * 3.0), kraft, s.ort)

@rpc("any_peer", "call_remote", "unreliable")
func _zieht_an(k: int) -> void:
	var s: Spieler = welt.spieler.get(multiplayer.get_remote_sender_id())
	if s and k >= 0 and k < brocken.liste.size():
		brocken.zieht_an(k, s.ort)

func schub_senden(k: int, flocken: float, letzter: bool, von: Vector3) -> void:
	var mittel := 3.0 if Spiel.frei("lawinenspalter") else 12.0
	var teile := clampi(roundi(flocken * 0.45 / mittel), 1, 26 if Spiel.frei("lawinenspalter") else 12)
	_schub.rpc(k, flocken, letzter, von, welt.fusselfeld.kennungen_holen(teile), teile)

@rpc("authority", "call_local", "reliable")
func _schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	brocken.schub(k, flocken, letzter, von, basis, teile)

# ---------- Ereignisse ----------

## Alles gekauft und trotzdem noch nicht durch: die Schicht gibt von selbst nach.
@rpc("authority", "call_local", "reliable")
func _muerbe_werden(mal: float, saat: int) -> void:
	welt.hinweis.emit("Es knirscht im Boden: Die Schicht wird mürbe. Alles zählt %d-fach!" % roundi(mal))
	Klang.spiele_flach("geroell_klein", 0.7)
	welt.ich.wackeln(0.5)
	var z := RandomNumberGenerator.new()
	z.seed = saat
	for k in 5:
		var a := z.randf() * TAU
		var r := z.randf_range(4.0, 15.0)
		masse.lockern(sin(a) * r, cos(a) * r, 4.5, 2.0)
		welt.effekte.zeigen("staub", Vector3(sin(a) * r, masse.hoehe(sin(a) * r, cos(a) * r) + 0.5, cos(a) * r))

@rpc("authority", "call_local", "reliable")
func _magenknurren(saat: int) -> void:
	var hungrig := Spiel.stand.stufen.has("hungriger_bauch")
	if hungrig:
		welt.hinweis.emit("Bruno hat Hunger. Gleich knurrt es …")
		welt.vorwarnung = 10.0
		await get_tree().create_timer(10.0, false).timeout
	welt.knurren(8.0)
	welt.hinweis.emit("Brunos Magen knurrt! Es rieselt.")
	var z := RandomNumberGenerator.new()
	z.seed = saat
	for k in 2: # zwei Hänge rutschen von selbst
		var a := z.randf() * TAU
		masse.lockern(sin(a) * 12.0, cos(a) * 12.0, 6.0, 3.0)
	Klang.spiele(thema.klang_rutsch, Vector3(0, masse.hoehe(0, 0), 0), 0.9, 0.7)
	if Spiel.bin_gastgeber():
		var n := roundi(30.0 * Spiel.wert("ereignis_menge"))
		_rieseln.rpc(n, saat, welt.fusselfeld.kennungen_holen(n))

@rpc("authority", "call_local", "reliable")
func _rieseln(n: int, saat: int, basis: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for k in n:
		var a := z.randf() * TAU
		var r := 17.0 * sqrt(z.randf())
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		p.y = welt.gelaende.hoehe(p.x, p.z) + 7.0 + z.randf() * 14.0
		var menge := flocke * z.randf_range(1.0, 6.0)
		welt.fusselfeld.anlegen(p, Vector3(z.randf_range(-1, 1), 0, z.randf_range(-1, 1)), menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + k)

@rpc("authority", "call_local", "reliable")
func _finger() -> void:
	finger.starten()

@rpc("authority", "call_local", "reliable")
func furche(basis: int) -> void:
	finger.furche(basis)

# ---------- Trichter ----------

func trichter_setzen(x: float, z: float) -> void:
	_trichter.rpc(1, x, z)

@rpc("any_peer", "call_local", "reliable")
func _trichter(nr: int, x: float, z: float) -> void:
	if nr == 1 and Spiel.wert("fangtrichter") >= 2.0 and Masse.liegt_drin(x, z):
		trichter.setzen(nr, x, z)
		Klang.spiele("trichter_stellen", Vector3(x, welt.gelaende.hoehe(x, z), z))

func fahren(nr: int) -> void:
	_fahrt.rpc(nr)

@rpc("any_peer", "call_local", "reliable")
func _fahrt(nr: int) -> void:
	var s: Spieler = welt.spieler.get(welt._absender())
	if s and nr >= 0 and nr < trichter.liste.size():
		trichter.einsteigen(s, nr)

# ---------- Knoten und Funde ----------

@rpc("any_peer", "call_local", "unreliable_ordered")
func faden_zieht(k: int) -> void:
	if k >= 0 and k < 3:
		knoten.zieher[k] = [welt._absender(), 0.3]

@rpc("authority", "call_local", "reliable")
func faden_los(k: int) -> void:
	knoten.los(k)

@rpc("authority", "call_local", "reliable")
func knoten_rollt() -> void:
	knoten.rollen()

@rpc("authority", "call_local", "reliable")
func fund_legen(id: String, x: float, z: float) -> void:
	funde.legen(id, x, z)

@rpc("any_peer", "call_local", "reliable")
func fund_nehmen() -> void:
	funde.nehmen()

# ---------- Beitritt ----------

func welt_packen() -> Dictionary:
	return {"masse": masse.packen(), "decke": decke.packen()}

func welt_auspacken(d: Dictionary) -> void:
	masse.auspacken(d["masse"])
	masse.geaendert.clear()
	bild.alles_neu()
	decke.auspacken(d["decke"])
