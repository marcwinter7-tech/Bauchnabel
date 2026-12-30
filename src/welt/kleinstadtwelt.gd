class_name Kleinstadtwelt
extends Node3D
## Schicht 18: Eine ganze Stadt zieht um. Hält Juckpulver, Riesenhand, Straßen, Achterbahn, Stadtleben, Ereignisse und Rathaus
## zusammen. Alles, was über das Netz geht, läuft über diesen Knoten. Der Gastgeber entscheidet.

const RATHAUS := Vector2.ZERO
const RATHAUS_FREI := 4.9              # so weit steht kein Haus
const RATHAUS_WEIT := 2.9              # so dick ist es für Spieler
const RATHAUS_HOCH := 8.3
const UHR_NAH := 5.4

var welt: Welt
var pulver := Juckpulver.new()
var hand := Riesenhand.new()
var strassen := Stadtstrassen.new()
var bahn := Achterbahn.new()
var fenster := Stadtfenster.new()
var leben := Stadtleben.new()
var ereignisse := Kleinstadtereignisse.new()
var flug := Rathausflug.new()
var _suedhang_uhr := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Kleinstadt"
	for n: Node in [pulver, hand, strassen, bahn, fenster, leben, ereignisse, flug]:
		add_child(n)
	pulver.aufbauen(w)
	hand.aufbauen(w)
	strassen.aufbauen(w, d.get("strassen", []))
	bahn.aufbauen(w, d.get("bahn", []))
	fenster.aufbauen(w, d.get("fenster", []))
	leben.aufbauen(w, d.get("leben", {}))
	ereignisse.aufbauen(w, d.get("ereignisse", {}))
	flug.aufbauen(w, d.get("rathaus", {}))
	if Spiel.bin_gastgeber():
		_suedhang_plan.call_deferred()

func packen() -> Dictionary:
	return {"strassen": strassen.packen(), "bahn": bahn.packen(), "fenster": fenster.packen(), "leben": leben.packen(), "ereignisse": ereignisse.packen(), "rathaus": flug.packen()}

## Hier steht nie ein Haus: am Marktplatz und auf der Baustelle davor
static func freier_platz(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(RATHAUS) < RATHAUS_FREI or Vector2(x, z).distance_to(Kleinstadtereignisse.BAUSTELLE) < 2.6

func haeuser() -> Haeuser:
	return welt.schichtwelt.brocken as Haeuser

func laeuft() -> bool:
	return ereignisse.laeuft() or flug.laeuft()

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if flug.steht() and p.y < rathaus_y() + RATHAUS_HOCH - 0.6:
		p = welt._raus(p, RATHAUS.x, RATHAUS.y, RATHAUS_WEIT + r)
	return ereignisse.hindernis_weg(p, r)

func standhoehe(x: float, z: float, h: float) -> float:
	var d := Vector2(x, z).distance_to(RATHAUS)
	return maxf(h, rathaus_y() + RATHAUS_HOCH - 0.9 * d) if flug.steht() and d < RATHAUS_WEIT - 0.4 else h

func rathaus_y() -> float:
	return welt.schichtwelt.masse.hoehe(RATHAUS.x, RATHAUS.y) - 0.3 + flug.hoch

## Steht man vor der Uhr?
func an_der_uhr(p: Vector3) -> bool:
	return flug.steht() and not flug.laeuft() and Vector2(p.x, p.z).distance_to(RATHAUS) < UHR_NAH and p.y < rathaus_y() + 5.0 and p.y > rathaus_y() - 4.0

func aufforderung(s: Spieler) -> String:
	var t := flug.aufforderung()
	if t != "" or not s.im_nabel() or flug.laeuft():
		return t
	for q: Node in [ereignisse, bahn, fenster, leben]:
		t = q.aufforderung()
		if t != "":
			return t
	if Spiel.frei("riesenhand") and s.werkzeug == "juckstreuer" and pulver.wirkt.is_empty() and Spiel.stand.anteil(Spiel.bal) < 0.04:
		return "Linke Maustaste: Juckpulver streuen, gehalten ein ganzer Streifen"
	return ""

## Der eigene Spieler drückt oder hält E. true = gilt hier
func benutzen(neu: bool) -> bool:
	return flug.benutzen(neu) or not flug.laeuft() and (ereignisse.benutzen(neu) or bahn.benutzen(neu) or fenster.benutzen() or leben.benutzen(neu))

func _process(dt: float) -> void:
	pulver.klingen()
	_suedhang_uhr -= dt
	if _suedhang_uhr <= 0.0 and Spiel.bin_gastgeber():
		_suedhang_uhr = 3.0
		_suedhang_melden()

# ---------- Juckpulver ----------

func streuen(von: Vector3, bis: Vector3) -> void:
	_gestreut.rpc(von, bis)

@rpc("any_peer", "call_local", "reliable")
func _gestreut(von: Vector3, bis: Vector3) -> void:
	if not von.is_finite() or not bis.is_finite() or not Spiel.frei("riesenhand"):
		return
	bis = Kleinstadt.streifen_ende(Spiel.bal, von, bis)
	var wer := welt._absender()
	pulver.streuen(wer, von, bis)
	flug.gestreut(bis)
	if _harmlos(wer, bis):
		return
	hand.juckt(wer, von, bis)

var _boing_uhr := 0.0

## Auf Mitspieler und Trichter tippt sie nur einmal vorsichtig.
func _harmlos(wer: int, o: Vector3) -> bool:
	var da := false
	for q: int in welt.spieler:
		da = da or q != wer and (welt.spieler[q] as Spieler).ort.distance_to(o) < 1.3
	for t in welt.schichtwelt.trichter.liste:
		da = da or Vector2(t.x - o.x, t.z - o.z).length() < 1.8
	if da and Spiel.stand.spielzeit - _boing_uhr > 1.0:
		_boing_uhr = Spiel.stand.spielzeit
		hand.boing(o)
	return da

@rpc("authority", "call_local", "reliable")
func haus_schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int, weise: String) -> void:
	haeuser().schub_mit(k, flocken, letzter, von, basis, teile, weise)

@rpc("authority", "call_remote", "reliable")
func haus_stand(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	var br := haeuser()
	for q in mini(ks.size(), werte.size()):
		if ks[q] >= 0 and ks[q] < br.liste.size():
			br.liste[ks[q]].arbeit = werte[q]
			br.liste[ks[q]].zug_uhr = 0.5

# ---------- Südhang ----------

## Die neue Stadt oben hat dieselben Straßen. Ihr Plan wird einmal gemerkt und gilt für immer.
func _suedhang_plan() -> void:
	if Spiel.stand.groesster.has("suedhang_plan"):
		return
	var br := haeuser()
	var plan := []
	for k in br.liste.size():
		plan.append([snappedf(br.liste[k].x, 0.1), snappedf(br.liste[k].z, 0.1), snappedf(br.gier[k], 0.01), br.strasse[k]])
	Spiel.groesster_merken("suedhang_plan", plan)

## Was unten fehlt, steht oben. Was einmal steht, bleibt.
func _suedhang_melden() -> void:
	var br := haeuser()
	var jetzt := Array(Kleinstadt.suedhang(br.strasse, br.reste(), br.voll)).map(func(x: float) -> float: return snappedf(x, 0.01))
	var alt: Array = Spiel.stand.groesster.get("suedhang", [])
	var anders := alt.size() < jetzt.size()
	for k in mini(alt.size(), jetzt.size()):
		if float(alt[k]) >= float(jetzt[k]):
			jetzt[k] = float(alt[k])
		else:
			anders = true
	if anders:
		Spiel.groesster_merken("suedhang", jetzt)
