class_name Schneiden
extends RefCounted
## Schere (ein Büschel je Schnitt oder ein Baumhaar) und Rasierer (ganze Bahnen im Laufen).

signal schnitt(getroffen: bool, ort: Vector3)
signal gemaeht(menge: float, ort: Vector3)

const TREFFER := 0.35          # Anteil des Schnitts, nach dem die Klingen schließen
const RASIERER_FAKTOR := 4.0
const REICHWEITE := 2.8
const PLING_S := 0.6           # so oft rutscht der Rasierer an Lack ab

var sp: Spieler
var ziel: Haarfeld.Haar = null # markiertes Baumhaar
var laeuft := false            # Rasierer brummt
var anlauf := 0.0
var last := 0.0                # wie viel gerade vor der Klinge ist, für den Klang
var _uhr := 0.0
var _treffer_in := -1.0
var _rutscht := 0.0

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	var haare := sp.welt.haarfeld
	var neu: Haarfeld.Haar = null
	if sp.werkzeug == "schere" or sp.werkzeug == "rasierer":
		neu = haare.baum_vor(sp.ort, sp.blick(), REICHWEITE)
	if neu != ziel:
		if ziel and ziel.zustand == Haarfeld.Z.STEHT:
			haare.markieren(ziel, false)
		ziel = neu
		if ziel:
			haare.markieren(ziel, true)
	laeuft = sp.werkzeug == "rasierer" and sp.steuerung.saugen
	anlauf = move_toward(anlauf, 1.0 if laeuft else 0.0, dt / (0.2 if laeuft else 0.45))
	last = move_toward(last, 0.0, dt * 3.0)
	if sp.werkzeug == "schere":
		_schere(dt)
	elif laeuft and anlauf > 0.5:
		_rasierer(dt)

func _vorn(weite: float) -> Vector3:
	var b := sp.blick()
	return sp.ort + Vector3(b.x, 0, b.z).normalized() * weite

func _schere(dt: float) -> void:
	_uhr = maxf(0.0, _uhr - dt)
	if _treffer_in >= 0.0:
		_treffer_in -= dt
		if _treffer_in < 0.0:
			_zuschnappen()
	if sp.steuerung.saugen and _uhr <= 0.0:
		_uhr = Spiel.wert("schnitt_dauer_s")
		_treffer_in = _uhr * TREFFER
		sp.ansicht.schnippen()

func _zuschnappen() -> void:
	var ort := _vorn(1.3)
	var getroffen := false
	if ziel and ziel.zustand == Haarfeld.Z.STEHT:
		getroffen = true
		ort = ziel.wurzel + Vector3.UP * 0.5
		# loesekraft gilt je Sekunde
		sp.welt.haare_schneiden([ziel.nr], Spiel.wert("loesekraft") * Spiel.wert("schnitt_dauer_s"))
	else:
		var nrs := PackedInt32Array()
		for h in sp.welt.haarfeld.duenne_vor(sp.ort, sp.blick(), REICHWEITE, 2.0, int(Spiel.wert("schnitt_haare"))):
			nrs.append(h.nr)
			ort = h.wurzel
		if not nrs.is_empty():
			getroffen = true
			sp.welt.haare_schneiden(nrs, 1.0)
		else:
			var nest := sp.welt.nester.im_kegel(sp.auge(), sp.blick(), 3.4, 0.6)
			if nest >= 0:
				getroffen = true
				ort = sp.welt.nester.ort(nest)
				sp.welt.nest_zupfen(nest, 2)
	schnitt.emit(getroffen, ort)
	_abrutschen(Spiel.wert("schnitt_dauer_s"))
	_maehen(ort, 0.8)

func _rasierer(dt: float) -> void:
	var breite := Spiel.wert("mahd_breite")
	var nrs := PackedInt32Array()
	for h in sp.welt.haarfeld.duenne_vor(sp.ort, sp.blick(), 1.9, breite, 40):
		nrs.append(h.nr)
	if not nrs.is_empty():
		last = 1.0
		sp.welt.haare_schneiden(nrs, 1.0)
	if ziel and ziel.zustand == Haarfeld.Z.STEHT:
		last = 1.0
		sp.welt.haare_schneiden([ziel.nr], Spiel.wert("loesekraft") * RASIERER_FAKTOR * dt)
	_maehen(_vorn(1.0), breite * 0.5)
	_rutscht += dt
	if _rutscht >= PLING_S:
		_abrutschen(_rutscht)
		_rutscht = 0.0

## Rockos Haare sind steif vom Lack: Die Klinge rutscht mit einem Pling ab, löst aber so viel wie jedes Werkzeug.
func _abrutschen(sekunden: float) -> void:
	var sw := sp.welt.schichtwelt
	if sw == null or not sw.thema.lack or not sp.im_nabel():
		return
	var k := sw.brocken.im_blick(sp.auge(), sp.blick(), Harke.REICHWEITE)
	if k < 0:
		return
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	sw.arbeit_melden(k, kraft * sekunden, kraft)
	Klang.spiele("kamm_pling", sw.brocken.ort(k))
	sp.wackeln(0.1)

func _maehen(ort: Vector3, radius: float) -> void:
	var m := sp.welt.maehen(ort, radius)
	if m > 0.02:
		last = maxf(last, minf(1.0, m * 3.0))
		gemaeht.emit(m, ort)
