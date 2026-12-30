class_name Lochbeutel
extends RefCounted
## Schwarzes Loch im Teebeutel. Linke Taste halten: Der Beutel fliegt an der Schnur hinaus, und wo er hängt, ist die Düse.
## Loses im Umkreis flutscht in den normalen Tank, Festes faltet sich. Er verschiebt nur den Ort, die Leistung bleibt dieselbe.
## Mausrad gibt Schnur nach, loslassen holt ihn zurück. Der Umbau Zuckerwattenmaschine arbeitet genauso, nur 1,4-mal so stark.

signal gegluckst

const NAMEN := ["beutel", "zuckerwattenmaschine"]
const AB_BODEN := 0.75
const WANDERT := 7.0
const SCHNELL := 17.0
const MELDEN_S := 0.1
const SCHLUCK_S := 0.5
const TUNKEN_M := 5.0                  # so viel Auf und Ab, bis es gluckst

var sp: Spieler
var aussen := false                    # hängt gerade draußen, auch auf dem Rückweg
var ort := Vector3.ZERO
var laenge := 8.0
var ziel := -1                         # Möbel, das sich gerade faltet
var draussen_s := 0.0                  # nur zum Messen
var _tempo := Vector3.ZERO
var _puffer := 0.0
var _uhr := 0.0
var _schluck := 0.0
var _auf_ab := 0.0

func _init(s: Spieler) -> void:
	sp = s

func zahlen() -> Dictionary:
	return Schlafzimmer.zahlen(Spiel.bal)["beutel"]

func in_der_hand() -> bool:
	return sp.werkzeug in NAMEN

func watte() -> bool:
	return sp.werkzeug == "zuckerwattenmaschine"

## Hängt er draußen, gehört ihm das Mausrad. true = nicht das Werkzeug wechseln
func rad(platz: int) -> bool:
	if not aussen or platz not in [3, 4]:
		return false
	laenge = Schlafzimmer.schnur(Spiel.bal, laenge, 1 if platz == 4 else -1)
	Klang.spiele_flach("schalter_klick", 1.7 if platz == 4 else 1.4, 0.25)
	return true

## Woher der Sog kommt, solange er hängt
func quelle() -> Dictionary:
	return {"ort": ort, "richtung": Vector3.UP, "weite": float(zahlen()["greift_m"]), "cos": -1.0}

func schritt(dt: float) -> void:
	var sw := sp.welt.schichtwelt
	var werk := sw.beutelwerk if sw else null
	var haelt := werk != null and in_der_hand() and sp.im_nabel() and sp.steuerung.saugen and not werk.gesperrt
	if haelt and not aussen:
		aussen = true
		ort = sp.muendung()["ort"]
		_tempo = sp.blick() * 9.0
		sp.ansicht.schuss()
		Klang.spiele_flach("loch_schluckt_%d" % (randi() % 4), 1.3, 0.5)
	if not aussen:
		ziel = -1
		return
	if not haelt:
		_heim(dt)
		return
	draussen_s += dt
	_fliegen(dt)
	_falten(dt, sw)
	_schlucken(dt, sw)
	werk.melden(ort, true, watte(), dt)

func _heim(dt: float) -> void:
	ziel = -1
	var hand: Vector3 = sp.muendung()["ort"]
	ort = ort.move_toward(hand, float(zahlen()["rueckholen_m_s"]) * dt)
	var da := ort.distance_to(hand) < 0.4 or not sp.im_nabel()
	var sw := sp.welt.schichtwelt
	if da:
		aussen = false
		Klang.spiele_flach("loch_schluckt_0", 0.8, 0.4)
	if sw and sw.beutelwerk:
		sw.beutelwerk.melden(ort, not da, watte(), INF if da else dt)

## Dorthin, wohin man schaut, aber nicht in den Boden
func wunschort() -> Vector3:
	var p := sp.auge()
	for k in 24:
		var q := p + sp.blick() * laenge / 24.0
		if q.y < sp.welt.gelaende.hoehe(q.x, q.z) + AB_BODEN or Vector2(q.x, q.z).length() > sp.welt.schichtwelt.thema.rand - 0.8:
			break
		p = q
	return p

func _fliegen(dt: float) -> void:
	var weg := wunschort() - ort
	_tempo = _tempo.lerp((weg * WANDERT).limit_length(SCHNELL), 1.0 - exp(-dt * 9.0))
	ort += _tempo * dt
	_auf_ab += absf(_tempo.y) * dt if absf(_tempo.y) > 3.0 else -_auf_ab * dt
	if _auf_ab > TUNKEN_M: # bringt nichts, tun aber alle
		_auf_ab = 0.0
		Klang.spiele("loch_gluckst_%d" % (randi() % 5), ort)
		gegluckst.emit()

func _falten(dt: float, sw: Schichtwelt) -> void:
	var br := sw.brocken
	var weit := float(zahlen()["falten_m"])
	if ziel < 0 or ziel >= br.liste.size() or not br.liste[ziel].frei or br.ort(ziel).distance_to(ort) > weit + 4.0 or _uhr <= 0.0:
		ziel = br.im_umkreis(ort, weit)
	var kraft := Schlafzimmer.beutel_kraft(Spiel.bal, Spiel.wert("loesekraft"), watte())
	_uhr -= dt
	if ziel < 0:
		_puffer = 0.0
		return
	_puffer += kraft * dt
	br.zieht_an(ziel, ort)
	if watte():
		br.liste[ziel].nach = 0.4
	if _uhr <= 0.0:
		_uhr = MELDEN_S
		sw.arbeit_melden(ziel, _puffer, kraft)
		_puffer = 0.0

## Möbelschlucker: Was einen Knick hat, verschwindet am Stück.
func _schlucken(dt: float, sw: Schichtwelt) -> void:
	if ziel < 0 or not Spiel.stand.stufen.has("moebelschlucker") or not sw.brocken.schluckbar(ziel) or sp.saugen.fuellung() >= 0.999:
		_schluck = 0.0
		return
	_schluck += dt
	if _schluck > SCHLUCK_S:
		_schluck = 0.0
		sw.schlucken_melden(ziel)
