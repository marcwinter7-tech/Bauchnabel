class_name Blitzgabel
extends RefCounted
## Gabel mit Einmachglas. Rechte Taste auf eine Wolke halten: Ein Blitz springt ins Glas, drei passen hinein.
## Linke Taste lässt einen los. Er bündelt nur, WO die Kraft arbeitet: Sie läuft danach von allein in den getroffenen Wolken weiter.
## Ohne Blitz arbeitet dieselbe Kraft, solange man die linke Taste hält, bis 5 m vor der Gabel.

const FANG_WEIT := 20.0
const WURF_WEIT := 40.0
const TAKT_S := 0.4                   # so oft wird Arbeit gemeldet
const FREI_S := 0.15                  # Augenblick des Loslassens in der Bewegung

var sp: Spieler
var an := false                       # zieht oder arbeitet gerade
var glas: Array[int] = []             # je Blitz: so oft wurde er schon geworfen
var stellen: Array = []               # je losgelassenem Blitz eine Kette von Wolken
var ziel := -1
var fang := 0.0                       # 0 bis 1
var losgelassen := 0                  # nur zum Messen
var gefangen := 0
var _puffer := 0.0
var _uhr := 0.0
var _pause := 0.0
var _vorher := false
var _los := -1.0
var _gesperrt := false                # nach dem Fangen erst loslassen
var _geladen := false

func _init(s: Spieler) -> void:
	sp = s

func hub() -> Wolkenwolle:
	return sp.welt.schichtwelt.wolken if sp.welt.schichtwelt else null

static func kraft() -> float:
	return Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

func schritt(dt: float) -> void:
	if not _geladen: # was beim Speichern im Glas war
		_geladen = true
		for w: Variant in Spiel.stand.himmel.get("glas", {}).get(Spiel.profil, []):
			glas.append(int(w))
	var h := hub()
	_pause -= dt
	var dran := sp.werkzeug == "blitzgabel" and h != null and sp.im_nabel() and Spiel.frei("blitz")
	var arbeitet := false
	if h == null:
		stellen.clear()
	elif not stellen.is_empty() and Spiel.frei("blitz") and not h.amboss.laeuft(): # läuft auch mit dem Sauger in der Hand
		stellen = stellen.filter(func(s: PackedInt32Array) -> bool: return Array(s).any(func(k: int) -> bool: return h.berge.liste[k].rest > 0.0))
		arbeitet = not stellen.is_empty()
	Klang.schleife("blitz_im_glas", 0.25 + 0.15 * glas.size() if dran and not glas.is_empty() else 0.0, 0.9 + 0.1 * glas.size())
	if not dran:
		an = false
		ziel = -1
		fang = 0.0
		_los = -1.0
		_vorher = sp.steuerung.saugen
	else:
		ziel = h.berge.im_blick(sp.auge(), sp.blick(), FANG_WEIT)
		_fangen(h, dt)
		_loslassen(h, dt)
		var nah := h.berge.im_blick(sp.auge(), sp.blick(), float(Wolken.zahlen(Spiel.bal)["blitz"]["ohne_ladung_m"]))
		an = fang > 0.0 or sp.steuerung.saugen and nah >= 0 and glas.is_empty() and _pause <= 0.0
		if not arbeitet and an and fang <= 0.0:
			arbeitet = true
			_arbeiten(h, dt, [PackedInt32Array([nah])])
			return
	if arbeitet:
		_arbeiten(h, dt, stellen)
	else:
		_puffer = 0.0

func _arbeiten(h: Wolkenwolle, dt: float, wo: Array) -> void:
	_puffer += kraft() * dt
	_uhr += dt
	if _uhr < TAKT_S:
		return
	_uhr = 0.0
	var fehlt := {}
	for s: PackedInt32Array in wo:
		for k in s:
			fehlt[k] = h.berge.fehlt(k)
	var sonst := PackedInt32Array()
	var naechste := h.berge.naechster(h.berge.ort((wo[0] as PackedInt32Array)[0]))
	if naechste >= 0 and not fehlt.has(naechste):
		sonst.append(naechste)
		fehlt[naechste] = h.berge.fehlt(naechste)
	var teile := Wolken.verteilen(_puffer, wo, fehlt, sonst)
	_puffer = 0.0
	for k: int in teile:
		if teile[k] > 0.0:
			sp.welt.schichtwelt.arbeit_melden(k, teile[k], kraft())

func _fangen(h: Wolkenwolle, dt: float) -> void:
	var will := sp.steuerung.schiessen
	if not will:
		_gesperrt = false
	var quelle := ziel >= 0 or h.amboss.gibt_blitze(sp)
	if not will or _gesperrt or not quelle:
		fang = maxf(0.0, fang - dt * 3.0) if quelle and not _gesperrt else 0.0
		return
	fang += dt / float(Wolken.zahlen(Spiel.bal)["blitz"]["fangen_s"])
	if ziel >= 0:
		h.berge.zieht_an(ziel, sp.ort)
	if fang < 1.0:
		return
	fang = 0.0
	_gesperrt = false # weiterhalten fängt gleich den nächsten
	if not fangen(0):
		_gesperrt = true
		Klang.spiele_flach("blitz_wurf_0", 1.5, 0.4)
		sp.ansicht.rueckstoss(Vector3(0.1, 0.5, 0.7), Vector3(0.8, 0.3, 0))
		sp.welt.hinweis.emit("Das kitzelt! Der vierte springt zurück, drei passen ins Glas.")
		return
	if ziel >= 0:
		h.blitz_zeigen(h.berge.ort(ziel), sp.muendung()["ort"], 0.10)
		if Netz.verbunden:
			h.gefangen_zeigen.rpc(ziel)

## Kommt ein Blitz an? Auch von einem Mitspieler geworfen. false = das Glas ist voll oder nicht in der Hand
func fangen(wuerfe: int) -> bool:
	if not Wolken.passt(Spiel.bal, glas.size()) or wuerfe > 0 and sp.werkzeug != "blitzgabel":
		return false
	glas.append(wuerfe)
	gefangen += 1
	_merken()
	Klang.spiele_flach("blitz_faengt")
	sp.ansicht.rueckstoss(Vector3(0, 0.25, 0.6), Vector3(0.4, 0, 0))
	return true

func _merken() -> void:
	Spiel.himmel_glas(Spiel.profil, glas)

func _loslassen(h: Wolkenwolle, dt: float) -> void:
	if _los >= 0.0:
		_los += dt
		if _los >= FREI_S:
			_los = -1.0
			_abschicken(h)
	elif sp.steuerung.saugen and not _vorher and _pause <= 0.0 and not glas.is_empty():
		_los = 0.0
		_pause = 0.55
		sp.ansicht.schuss()
	_vorher = sp.steuerung.saugen

func _abschicken(h: Wolkenwolle) -> void:
	var wuerfe: int = glas.pop_back()
	_merken()
	sp.ansicht.rueckstoss(Vector3(0, 0.2, 1.0), Vector3(0.7, 0, 0))
	var wer := _mitspieler()
	if wer != 0:
		h.zuwerfen(wer, wuerfe)
		return
	losgelassen += 1
	var von: Vector3 = sp.muendung()["ort"]
	if h.amboss.nimmt(sp):
		h.amboss.blitz_bringen(von)
		return
	if h.ereignisse.blitz_schenken(sp, von):
		return
	var k := h.berge.im_blick(sp.auge(), sp.blick(), WURF_WEIT)
	if k < 0: # daneben gibt es nicht: Er sucht sich die nächste Wolke
		k = h.berge.naechster(sp.auge() + sp.blick() * 8.0)
	if k < 0:
		return
	var kette := Wolken.kette(Spiel.bal, h.berge.alle_orte(), k)
	stellen.append(kette)
	while stellen.size() > 6: # mehr merkt sich niemand, die älteste gibt ihre Kraft ab
		stellen.pop_front()
	h.blitz_los(von, kette)

func _mitspieler() -> int:
	for id: int in sp.welt.spieler:
		var s: Spieler = sp.welt.spieler[id]
		if s != sp and s.werkzeug == "blitzgabel": # wer gerade saugt, bekommt keinen an den Kopf
			var d := s.auge() - Vector3.UP * 0.6 - sp.auge()
			if d.length() < WURF_WEIT and d.angle_to(sp.blick()) < 0.03 + 0.6 / maxf(d.length(), 1.0):
				return id
	return 0

func aufforderung() -> String:
	if glas.is_empty() and stellen.is_empty() and ziel >= 0 and fang <= 0.0:
		return "Rechte Maustaste halten: Einen Blitz fangen"
	if not glas.is_empty() and stellen.is_empty() and ziel >= 0:
		return "Linke Maustaste: Blitz loslassen"
	return ""
