class_name Sogmilbe
extends Node
## Milben lassen sich nicht einsaugen. Kommt eine der Düse zu nah, hängt sie mit den Beinen am Rand, wird lang gezogen,
## schnalzt zurück und schimpft. Jeder Rechner zeigt das nur für den eigenen Sauger, es zählt für nichts.

const WEITE := 3.4
const ENG := 0.86                     # so genau muss man sie anschauen (Kosinus)
const FLIEGT_S := 0.28
const HAENGT_S := 1.25
const PAUSE_S := 7.0                  # sonst wird es ein Sport

var volk: Milbenvolk
var haengt: Milbenvolk.Milbe
var _pause := 1.0
var _von := Vector3.ZERO

func _process(dt: float) -> void:
	_pause -= dt
	var ich := volk.welt.ich
	if haengt or _pause > 0.0 or ich == null or not ich.saugen.an or ich.saugen.anlauf < 0.8 or volk.fest or volk.versteckt:
		return
	var auge := ich.auge() - Vector3.UP * volk.position.y
	for m in volk.liste:
		if not m.tat in [Milbenvolk.T.BUMMELT, Milbenvolk.T.HIN, Milbenvolk.T.ARBEITET, Milbenvolk.T.BRINGT, Milbenvolk.T.WINKT, Milbenvolk.T.SCHAUT]:
			continue
		var ab := m.ort + Vector3.UP * 0.2 - auge
		if ab.length_squared() < WEITE * WEITE and ab.normalized().dot(ich.blick()) > ENG:
			haengt = m
			_von = m.ort
			m.trupp = null
			volk._wechsel(m, Milbenvolk.T.SOG, 9.0)
			Klang.spiele("milbe_murmelt", m.ort, 1.7)
			return

func _duese() -> Vector3:
	return volk.welt.ich.ansicht.muendung_welt() - Vector3.UP * volk.position.y

func schritt(m: Milbenvolk.Milbe) -> void:
	var ich := volk.welt.ich
	if m != haengt:
		volk._naechste_tat(m)
		return
	var hin := _duese() + ich.blick() * 0.34
	m.ort = _von.lerp(hin, smoothstep(0.0, 1.0, m.uhr / FLIEGT_S))
	m.gier = ich.gier
	if m.uhr < HAENGT_S and (ich.saugen.an or m.uhr < FLIEGT_S):
		return
	haengt = null
	_pause = PAUSE_S
	# loslassen: im Bogen zurück auf den Boden, dann schimpfen
	var weg := ich.blick() * Vector3(1, 0, 1)
	var ziel := volk.aus_dem_weg(volk._auf(m.ort + weg.normalized() * 1.8))
	m.hoch = maxf(0.0, m.ort.y - ziel.y)
	m.steigt = 2.4
	m.ort = ziel
	Klang.spiele("milbe_nein", m.ort)
	volk.welt.effekte.zeigen("staub", m.ort)
	volk._wechsel(m, Milbenvolk.T.WINKT, 2.6)

## Lang gezogen vom Boden zur Düse, zittert im Luftstrom
func lage(m: Milbenvolk.Milbe) -> Transform3D:
	var blick := volk.welt.ich.blick()
	var zug := smoothstep(0.0, FLIEGT_S, m.uhr)
	var lang := 1.0 + zug * (0.75 + 0.12 * sin(m.uhr * 47.0))
	var b := Basis.looking_at(blick, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5) # Kopf vom Sauger weg, Füße an der Düse
	return Transform3D(Basis(Vector3.UP, m.gier).slerp(b.orthonormalized(), zug).scaled_local(Vector3(1.0 / sqrt(lang), lang, 1.0 / sqrt(lang))), m.ort)
