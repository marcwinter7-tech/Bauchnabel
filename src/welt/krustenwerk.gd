class_name Krustenwerk
extends RefCounted
## Schicht 10: Die Werkzeuge der früheren Schichten wirken an den Krusten des Urfussels. Linke Taste halten, hinschauen.
## Harke, Hammer und Wirbel können das schon selbst, hier stehen die, die sonst etwas anderes brauchen (Haare, Schlamm, Kaugummi, Metall).

const MIT := ["rasierer", "schaum", "frost", "magnet", "laserpointer"]
const WEITE := {"rasierer": 5.0, "schaum": 12.0, "frost": 9.0, "magnet": 10.0, "laserpointer": 16.0}
const WIRKT := {"rasierer": "schnipsel", "schaum": "seife", "frost": "eisstaub", "magnet": "funken", "laserpointer": "funken"}

var sp: Spieler
var ziel := -1
var _puffer := 0.0
var _uhr := 0.0
var _zeig := 0.0

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	ziel = -1
	var sw := sp.welt.schichtwelt
	if sw == null or not sw.thema.urnest or sp.werkzeug not in MIT:
		return
	var weite: float = WEITE[sp.werkzeug]
	ziel = sw.brocken.im_blick(sp.auge(), sp.blick(), weite)
	var an := sp.steuerung.saugen
	match sp.werkzeug:
		"schaum": sp.schaum.an = an
		"frost":
			sp.frost.ziel = ziel
			sp.frost.gemerkt = clampf(sw.brocken.liste[ziel].arbeit, 0.0, 1.0) if ziel >= 0 else 0.0
		"magnet": sp.magnet.an = an
		"laserpointer":
			if an != sp.laser.an:
				Klang.spiele_flach("laser_an" if an else "laser_aus")
			sp.laser.an = an
		"rasierer": sp.schneiden.last = maxf(sp.schneiden.last, 0.7) if an and ziel >= 0 else sp.schneiden.last
	if not an or ziel < 0:
		_puffer = 0.0
		return
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	sw.brocken.zieht_an(ziel, sp.ort)
	sp.wackeln(0.05)
	_puffer += kraft * dt
	_uhr -= dt
	_zeig -= dt
	if _uhr <= 0.0:
		_uhr = 0.1
		sw.arbeit_melden(ziel, _puffer, kraft)
		_puffer = 0.0
	if _zeig <= 0.0:
		_zeig = 0.3
		var o := sw.brocken.ort(ziel)
		sp.welt.effekte.zeigen(WIRKT[sp.werkzeug], o.lerp(sp.auge(), minf(0.9, sw.brocken.groesse(sw.brocken.liste[ziel]) / maxf(o.distance_to(sp.auge()), 0.1))))
