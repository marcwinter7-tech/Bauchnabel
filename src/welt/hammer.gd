class_name Hammer
extends RefCounted
## Presslufthammer: linke Taste halten. Knackt Felsen und die Risse im Chip-Boden. Je länger er läuft, desto schneller.
## Breitmeißel trifft drei Felsen zugleich, Spitzmeißel lässt Risse weiterlaufen, wenn man den leuchtenden Punkt trifft.

signal schlag(ort: Vector3, trifft: bool)

const REICHWEITE := 4.6
const HOCHLAUF_S := 3.0
const TAKT_S := 0.085             # Zeit zwischen zwei Schlägen bei Tempo 1
const PUNKT_TREFFER := 0.75       # so genau muss man den leuchtenden Punkt treffen
const PUNKT_S := 2.6              # so lange bleibt er an einer Stelle

var sp: Spieler
var an := false
var ziel := -1                    # Nummer des Felsens
var riss := -1                    # Nummer des Risses im Chip-Boden
var lauf := 0.0                   # 0 bis 1, Hochlauf
var punkt := Vector3.INF          # leuchtende Schwachstelle (Spitzmeißel)
var punkt_getroffen := false
var _punkt_uhr := 0.0
var _takt := 0.0
var _schlaege := 0
var _uhr := 0.0
var _puffer := 0.0
var _riss_puffer := 0.0

func _init(s: Spieler) -> void:
	sp = s

## 0,6 bis 1,4
func tempo() -> float:
	return lerpf(0.6, 1.4, lauf)

## Wie weit der letzte Schlag das Gerät gerade zurückwirft, 1 = eben getroffen, 0 = wieder vorn
func prall() -> float:
	return pow(clampf(_takt / TAKT_S, 0.0, 1.0), 2.0) if an else 0.0

func meissel() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "hammer")

func schritt(dt: float) -> void:
	var sw := sp.welt.schichtwelt
	var dran := sp.werkzeug == "hammer"
	an = dran and sp.steuerung.saugen
	lauf = move_toward(lauf, 1.0 if an else 0.0, dt / (HOCHLAUF_S if an else 0.8))
	if not dran or sw == null:
		ziel = -1
		riss = -1
		punkt = Vector3.INF
		return
	riss = sw.chip.im_blick(sp.auge(), sp.blick(), REICHWEITE) if sw.chip else -1
	var neu := sw.brocken.im_blick(sp.auge(), sp.blick(), REICHWEITE) if riss < 0 else -1
	if neu != ziel:
		if an and ziel >= 0 and ziel < sw.brocken.liste.size() and sw.brocken.liste[ziel].rest <= 0.0: # er ist durch: Der Widerstand ist weg, man sackt nach vorn
			sp.ansicht.rueckstoss(Vector3(0, -0.7, -1.9), Vector3(-1.1, 0, 0.3))
		ziel = neu
		_punkt_uhr = 0.0
	_punkt_setzen(sw, dt)
	if not an:
		return
	_takt -= dt * tempo()
	if _takt <= 0.0:
		_takt += TAKT_S
		_schlagen(sw)
	# In der Luft nach unten gehalten, trägt der Rückstoß einen Moment
	if not sp.am_boden and sp.blick().y < -0.5:
		sp.tempo.y = minf(sp.tempo.y + 10.0 * tempo() * dt, 3.0)
	_uhr -= dt
	if riss >= 0:
		_riss_puffer += dt * tempo()
	elif ziel >= 0:
		_puffer += (1.0 / Pupsschlote.OHNE_GAS if sw.thema.schlote else 1.0) * Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * tempo() * dt
	if _uhr <= 0.0:
		_uhr = 0.1
		_melden(sw)

func _melden(sw: Schichtwelt) -> void:
	if _riss_puffer > 0.0 and riss >= 0:
		sw.chip_hauen(riss, _riss_puffer)
	_riss_puffer = 0.0
	if _puffer > 0.0 and ziel >= 0:
		var kraft := _puffer / 0.1
		match meissel():
			"breitmeissel":
				for k in _nachbarn(sw, 3):
					sw.arbeit_melden(k, _puffer * 0.5, kraft * 0.5)
			"spitzmeissel":
				sw.arbeit_melden(ziel, _puffer, kraft)
				if punkt_getroffen:
					for k in _nachbarn(sw, 2):
						if k != ziel:
							sw.arbeit_melden(k, _puffer * 0.6, kraft * 0.6)
							sw.brocken.liste[k].glut = maxf(sw.brocken.liste[k].glut, 0.5)
			_:
				sw.arbeit_melden(ziel, _puffer, kraft)
	_puffer = 0.0

## Der angesehene Felsen und die nächsten freien daneben.
func _nachbarn(sw: Schichtwelt, n: int) -> Array[int]:
	var o := sw.brocken.ort(ziel)
	var alle: Array[int] = []
	for k in sw.brocken.liste.size():
		if sw.brocken.liste[k].frei and sw.brocken.ort(k).distance_to(o) < 6.5:
			alle.append(k)
	alle.sort_custom(func(a: int, b: int) -> bool: return sw.brocken.ort(a).distance_squared_to(o) < sw.brocken.ort(b).distance_squared_to(o))
	return alle.slice(0, n)

## Die Schwachstelle sitzt auf der Seite des Felsens, die man sieht, und springt nach einer Weile weiter.
func _punkt_setzen(sw: Schichtwelt, dt: float) -> void:
	if ziel < 0 or meissel() != "spitzmeissel":
		punkt = Vector3.INF
		punkt_getroffen = false
		return
	_punkt_uhr -= dt
	var b := sw.brocken.liste[ziel]
	var o := sw.brocken.ort(ziel)
	if _punkt_uhr <= 0.0 or punkt == Vector3.INF:
		_punkt_uhr = PUNKT_S
		var hin := (sp.auge() - o).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
		var g := sw.brocken.groesse(b)
		punkt = Vector3(hin.x * g, maxf(0.1, hin.y) * g * b.sorte.dicke + randf_range(0.0, 0.4) * g * b.sorte.dicke, hin.z * g) * 0.92
	var d := o + punkt - sp.auge()
	punkt_getroffen = an and (d - sp.blick() * d.dot(sp.blick())).length() < PUNKT_TREFFER

func punkt_ort() -> Vector3:
	return sp.welt.schichtwelt.brocken.ort(ziel) + punkt if punkt != Vector3.INF and ziel >= 0 else Vector3.INF

func _schlagen(sw: Schichtwelt) -> void:
	var trifft := ziel >= 0 or riss >= 0
	var o := sp.muendung()["ort"] as Vector3
	if ziel >= 0:
		var m := sw.brocken.ort(ziel)
		o = m + (sp.auge() - m).normalized() * sw.brocken.groesse(sw.brocken.liste[ziel]) * 0.8
	elif riss >= 0:
		o = sw.chip.riss_ort(riss)
	if sp.am_boden and trifft: # der Rückstoß schiebt leicht nach hinten
		sp.tempo -= Vector3(sp.blick().x, 0, sp.blick().z) * 0.16
	_schlaege += 1
	if trifft and _schlaege % 7 == 0: # ab und zu verkantet der Meißel und bockt
		sp.ansicht.rueckstoss(Vector3(randf_range(-0.5, 0.5), 0.35, 0.7), Vector3(0.5, randf_range(-0.4, 0.4), randf_range(-0.7, 0.7)))
	schlag.emit(o, trifft)
