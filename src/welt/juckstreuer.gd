class_name Juckstreuer
extends RefCounted
## Salzstreuer mit Juckpulver: linke Taste kurz ist ein Klecks, halten und ziehen ein Streifen. Rechte Taste legt Schienen,
## sobald es die Achterbahn gibt. Mit dem Umbau Fingerfarben malt dieselbe Hand Schaum.

const SENDEN_S := 0.15
const NAH_M := 1.2

var sp: Spieler
var an := false
var legt := false                     # legt gerade Schienen
var gestreut := 0
var _von := Vector3.INF
var _bis := Vector3.INF
var _senden := 0.0
var _schiene := 0.0

func _init(s: Spieler) -> void:
	sp = s

func stadt() -> Kleinstadtwelt:
	return sp.welt.schichtwelt.kleinstadt if sp.welt.schichtwelt else null

func schritt(dt: float) -> void:
	var st := stadt()
	_senden -= dt
	_schiene -= dt
	if st == null or not sp.werkzeug in ["juckstreuer", "fingerfarben"] or not sp.im_nabel():
		an = false
		legt = false
		return
	legt = sp.steuerung.schiessen and Spiel.frei("achterbahn")
	if legt and _schiene <= 0.0:
		_schiene = 0.1
		st.bahn.legen(sp)
	if not sp.steuerung.saugen or Spiel.stand.unten_offen():
		an = false
		return
	var ziel := zielpunkt()
	if not an: # neuer Klecks
		an = true
		_von = ziel
		_senden = 0.0
		sp.ansicht.anim("klecks")
		Klang.spiele("pulver_klecks", ziel)
	elif Vector2(ziel.x - _von.x, ziel.z - _von.z).length() > float(Kleinstadt.zahlen(Spiel.bal)["juckpulver"]["streifen_m"]):
		_von = _bis # der Streifen ist voll, hier beginnt der nächste
	_bis = Kleinstadt.streifen_ende(Spiel.bal, _von, ziel)
	if _senden <= 0.0:
		_senden = SENDEN_S
		gestreut += 1
		st.streuen(_von, _bis)

## Dorthin, wo der Blick auf Flaum oder ein Haus trifft
func zielpunkt() -> Vector3:
	var weit := float(Kleinstadt.zahlen(Spiel.bal)["juckpulver"]["reichweite_m"])
	var p := sp.auge() + sp.blick() * NAH_M
	var br := sp.welt.schichtwelt.brocken as Haeuser
	for k in 60:
		if p.y < sp.welt.gelaende.hoehe(p.x, p.z) or br.im_weg(p, 0.0):
			break
		var weiter := p + sp.blick() * (weit - NAH_M) / 60.0
		if Vector2(weiter.x, weiter.z).length() > sp.welt.schichtwelt.thema.rand - 0.5:
			break
		p = weiter
	p.y = sp.welt.standhoehe(p.x, p.z)
	return p
