class_name Salventakt
extends RefCounted
## Taktmühle: Aus dem Strom der Flocken werden Salven, zwei je Schlag. Die auf dem Schlag zählt doppelt, die dazwischen einfach.
## Wer hält, bekommt so genau das Anderthalbfache. Wer nur auf den Schlag tippt, bekommt das Doppelte und braucht länger.

const JE_SCHLAG := 2

var salven := 0                       # nur zum Messen und Hören
var _platz := -1                      # Nummer der letzten halben Zählzeit, in der geschossen wurde
var _seit := 9.0
var _hielt := false
var _rest := 0.0                      # so viel dieser Salve (in ganzen Salven) ist noch zu verschießen, unter 0 = Schulden
var _auf := false

## schlag = laufende Zeit in Schlägen, schlag_s = Länge. trifft: So nah am Schlag gilt ein Tippen als getroffen.
## Liefert true, wenn jetzt eine Salve losgeht.
func schritt(schlag: float, schlag_s: float, haelt: bool, trifft: bool, dt: float) -> bool:
	_seit += dt
	var neu := haelt and not _hielt
	_hielt = haelt
	if not haelt:
		_rest = minf(_rest, 0.0)
		return false
	var halb := floori(schlag * JE_SCHLAG)
	var los := false
	if neu:
		var naechste := roundi(schlag * JE_SCHLAG)
		if trifft: # genau auf dem Schlag getippt, auch ein wenig zu früh
			naechste = roundi(schlag) * JE_SCHLAG
		los = naechste > _platz
		_platz = maxi(_platz, naechste) if trifft else maxi(_platz, halb)
		_auf = trifft
	elif halb > _platz:
		_platz = halb
		_auf = posmod(halb, JE_SCHLAG) == 0
		los = true
	if los:
		_rest = minf(_rest, 0.0) + clampf(_seit * JE_SCHLAG / schlag_s, 0.0, 1.0) if neu else minf(_rest, 0.0) + 1.0
		_seit = 0.0
		salven += 1
	return los

func auf_dem_schlag() -> bool:
	return _auf

func hat_noch() -> bool:
	return _rest > 0.0001

## Ein Stück geht hinaus, das so viele Salven lang dauert. Liefert, wievielfach es zählt: Ragt es in die nächsten hinein, zählt
## es anteilig, sonst brächten große Stücke mehr oder weniger als kleine.
func stueck(dauer: float, mal: float) -> float:
	var von := 1.0 - _rest
	_rest -= dauer
	return 1.0 + (mal - 1.0) * (_doppelt(von + dauer) - _doppelt(von)) / maxf(dauer, 0.000001)

## So viel der Zeit bis hierher lag in Salven auf dem Schlag, gerechnet ab dem Anfang der jetzigen
func _doppelt(bis: float) -> float:
	var ganze := floorf(bis / 2.0)
	var in_paar := bis - ganze * 2.0
	return ganze + (minf(in_paar, 1.0) if _auf else maxf(0.0, in_paar - 1.0))
