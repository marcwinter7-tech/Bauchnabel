class_name Gasballon
extends RefCounted
## Gasballon: linke Taste an einem Schlot oder einer Wolke halten, loslassen lässt ihn treiben, rechte Taste setzt ihn ab.
## Mit dem Zünder wirft die rechte Taste danach einen Funken. Taste 2 wechselt zwischen beiden.

const LOS_S := 0.12                   # in der Animation gibt die Hand die Schnur frei
const FUNKE_S := 0.16
const FUNKE_PAUSE := 0.55
const MINDESTENS := 0.05
const QUIETSCHT := [0.3, 0.55, 0.78, 0.95]

var sp: Spieler
var an := false                       # füllt gerade
var ladung := 0.0                     # 0 bis 1
var arbeit := 0.0
var kein_gas := 0.0                   # gerade vergeblich gedrückt
var gefuellt_s := 0.0                 # für die Messung
var _los := -1.0
var _funke := -1.0
var _pause := 0.0
var _rechts := false
var _links := false
var _quelle := []
var _voll := false

func _init(s: Spieler) -> void:
	sp = s

func gas() -> Gas:
	return sp.welt.schichtwelt.gas if sp.welt.schichtwelt else null

func wahl() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "gas")

func quelle() -> Array:
	return _quelle

## Mit vollem Ballon in der Hand wird man leichter und springt höher.
func leichter() -> float:
	return 1.0 - 0.45 * ladung if sp.werkzeug == "gasballon" else 1.0

func schritt(dt: float) -> void:
	var g := gas()
	var st := sp.steuerung
	_pause = maxf(0.0, _pause - dt)
	kein_gas = maxf(0.0, kein_gas - dt)
	var rechts_neu := st.schiessen and not _rechts
	_rechts = st.schiessen
	var links_neu := st.saugen and not _links
	_links = st.saugen
	if g == null or not sp.im_nabel():
		_aus()
		return
	if _funke >= 0.0:
		_funke += dt
		if _funke >= FUNKE_S:
			_funke = -1.0
			g.funke_werfen(sp.muendung()["ort"], sp.blick())
	if sp.werkzeug == "zuender":
		if (links_neu or rechts_neu) and _pause <= 0.0:
			_zuenden()
		return
	if sp.werkzeug != "gasballon":
		_aus()
		return
	if _los >= 0.0:
		_los += dt
		if _los >= LOS_S:
			_los = -1.0
			g.loslassen(sp.muendung()["ort"] + sp.blick() * 0.6, arbeit, ladung)
			sp.wackeln(0.2)
			ladung = 0.0
			arbeit = 0.0
			_voll = false
		return
	_quelle = g.quelle(sp.auge(), sp.blick())
	an = st.saugen and not _quelle.is_empty()
	if links_neu and _quelle.is_empty() and ladung <= 0.0:
		kein_gas = 2.5
		Klang.spiele_flach("ui_nein")
	if an and ladung < 1.0:
		var lang := Pupsschlote.speicher(Pupsschlote.zahlen(Spiel.bal), wahl())
		var war := ladung
		ladung = minf(1.0, ladung + dt / lang)
		gefuellt_s += dt
		arbeit += Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * (ladung - war) * lang
		for k in QUIETSCHT.size():
			if war < QUIETSCHT[k] and ladung >= QUIETSCHT[k]:
				Klang.spiele_flach("ballon_quietscht", 0.85 + 0.16 * k)
				sp.ansicht.rueckstoss(Vector3(0, 0.25, 0.3), Vector3(0.2, 0.1, 0))
		if int(_quelle[1]) > 0 and war < 0.55 and ladung >= 0.55: # die Wolke steckt jetzt im Ballon
			g.wolke_verbraucht(int(_quelle[1]))
	if ladung >= 1.0 and not _voll:
		_voll = true
		sp.ansicht.anim("stopp")
	if not st.saugen and ladung > 0.0:
		if ladung >= MINDESTENS:
			_los = 0.0
			sp.ansicht.anim("loslassen")
		else:
			ladung = 0.0
			arbeit = 0.0
	elif rechts_neu:
		var b := g.an_der_schnur(sp.id)
		if b:
			g.absetzen(b)
		elif Spiel.frei("zuender") and _pause <= 0.0:
			_zuenden()

func _zuenden() -> void:
	if not Spiel.frei("zuender"):
		return
	_pause = FUNKE_PAUSE
	_funke = 0.0
	if sp.werkzeug == "zuender":
		sp.ansicht.anim("benutzen")
	else:
		sp.ansicht.rueckstoss(Vector3(0, 0.2, 0.8), Vector3(0.5, 0, 0))

func _aus() -> void:
	an = false
	if ladung > 0.0: # Werkzeug gewechselt: Was drin ist, geht nicht verloren
		if ladung >= MINDESTENS and gas() and sp.im_nabel():
			gas().loslassen(sp.auge() + sp.blick() * 1.4, arbeit, ladung)
		ladung = 0.0
		arbeit = 0.0
		_voll = false
	_los = -1.0
