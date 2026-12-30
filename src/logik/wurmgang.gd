class_name Wurmgang
extends RefCounted
## Der Schneckengang und der Wurm darin. Er hat eine Lage auf der Mittellinie und je Glied eine Auslenkung, sonst nichts:
## keine Physik, kein Verheddern. Vorwärts folgt alles dem Kopf, rückwärts dem Hinterteil.

const MITTE_R := 9.2                  # die Linie läuft in zwei Schleifen um die Säule: r = MITTE_R + SCHWUNG_R * cos(w / 2)
const SCHWUNG_R := 2.9
const STUETZEN := 720
const ENG_R := 4.7                    # so nah kommt er der Säule
const WEIT_R := 14.9                  # und so nah der Wand
const SEITE_M := 4.5                  # so weit schwenkt das Hinterteil zur Seite
const HOCH_M := 7.0                   # und so hoch
const LENKT := [1.0, 0.82, 0.55, 0.28, 0.1] # Hinterteil zuerst: so stark macht jedes Glied mit
const VOR_M := 8.0                    # so weit fährt er noch einmal vor, wenn er am Ziel vorbei ist
const SCHLINGERN_M := 0.9
const BESCHLEUNIGT := 4.0             # m/s je Sekunde
const LENKT_JE_S := 1.9               # so schnell folgt ein Glied seiner Auslenkung

const DICKEN := [2.3, 2.12, 2.1, 2.12, 2.15, 2.18, 2.2, 2.2, 2.2, 2.18, 2.14, 2.08, 2.0, 1.88, 1.74, 1.5]

static var _punkte := PackedVector2Array()
static var _weg := PackedFloat32Array()

var lage := 0.0                       # so weit ist der Kopf auf der Linie, in Metern
var tempo := 0.0                      # m/s, rückwärts negativ
var seite := PackedFloat32Array()     # je Glied nach außen
var hoch := PackedFloat32Array()      # je Glied über dem Boden
var glieder := 16
var abstand := 2.25
var vor_m_s := 2.0
var rueck_m_s := 3.0
var leicht := 1.0                     # denkt er nach, lässt er sich leichter biegen
var schwung := 1.0                    # in der vierten Phase schlingert er doppelt

func _init(z: Dictionary = {}) -> void:
	if not z.is_empty():
		glieder = int(z["glieder"])
		abstand = float(z["laenge_m"]) / glieder
		vor_m_s = float(z["kriecht_m_s"])
		rueck_m_s = float(z["rueckwaerts_m_s"])
	seite.resize(glieder)
	hoch.resize(glieder)

# ---------- Die Linie ----------

static func _bauen() -> void:
	var summe := 0.0
	for k in STUETZEN + 1:
		var w := 2.0 * TAU * k / STUETZEN
		var r := MITTE_R + SCHWUNG_R * cos(w * 0.5)
		var p := Vector2(sin(w), cos(w)) * r
		if k > 0:
			summe += p.distance_to(_punkte[k - 1])
		_punkte.append(p)
		_weg.append(summe)

static func laenge() -> float:
	if _punkte.is_empty():
		_bauen()
	return _weg[STUETZEN]

static func punkt(s: float) -> Vector2:
	s = fposmod(s, laenge())
	var k := clampi(_weg.bsearch(s), 1, STUETZEN)
	return _punkte[k - 1].lerp(_punkte[k], (s - _weg[k - 1]) / maxf(0.0001, _weg[k] - _weg[k - 1]))

static func richtung(s: float) -> Vector2:
	return (punkt(s + 0.4) - punkt(s - 0.4)).normalized()

## Zur Seite, weg von der Säule
static func aussen(s: float) -> Vector2:
	var r := richtung(s)
	var q := Vector2(-r.y, r.x)
	return q if q.dot(punkt(s)) > 0.0 else -q

# ---------- Der Wurm ----------

## Halbmesser eines Glieds
static func dicke(glied: int) -> float:
	return DICKEN[glied]

func stelle(glied: int) -> float:
	return lage - glied * abstand

func ende() -> float:
	return stelle(glieder - 1)

## Mitte eines Glieds: x und z in der Höhle, y über dem Boden
func ort(glied: int) -> Vector3:
	var s := stelle(glied)
	var p := punkt(s) + aussen(s) * seite[glied]
	p = p.normalized() * clampf(p.length(), ENG_R, WEIT_R)
	return Vector3(p.x, hoch[glied], p.y)

## Wohin das Hinterteil muss, um dieses Ziel zu treffen: [Weg rückwärts in m, negativ = noch einmal vor, Seite, Höhe].
## Der Gang kommt an jeder Ecke zweimal vorbei, gewählt wird die Stelle, die er rückwärts zuerst erreicht.
func einparken(ziel: Vector3) -> Array:
	var z := Vector2(ziel.x, ziel.z)
	var l := laenge()
	var nah := INF
	for k in range(0, STUETZEN, 6):
		nah = minf(nah, _punkte[k].distance_to(z))
	var bester := INF
	var beste_s := 0.0
	for k in range(0, STUETZEN, 6):
		if _punkte[k].distance_to(z) > maxf(nah + 0.6, minf(nah + 2.5, SEITE_M)):
			continue
		var vor := _punkte[posmod(k - 6, STUETZEN)].distance_to(z)
		if vor < _punkte[k].distance_to(z) or _punkte[(k + 6) % STUETZEN].distance_to(z) < _punkte[k].distance_to(z):
			continue # nur die Stellen, an denen die Linie dem Ziel am nächsten kommt
		var d := fposmod(ende() - _weg[k], l)
		if d > l - VOR_M:
			d -= l
		if absf(d) < bester:
			bester = absf(d)
			beste_s = d
	var s := ende() - beste_s
	return [beste_s, clampf(aussen(s).dot(z - punkt(s)), -SEITE_M, SEITE_M), clampf(ziel.y, 0.0, HOCH_M)]

## ziel: wohin gelenkt wird, Höhe über dem Boden. INF = niemand kurbelt. still: Er liegt und denkt nach.
func schritt(dt: float, ziel: Vector3, still := false) -> void:
	var soll := 0.0 if still else vor_m_s
	var park := []
	if ziel != Vector3.INF:
		park = einparken(ziel)
		var d: float = park[0]
		soll = -clampf(d * 1.5, -vor_m_s, rueck_m_s)
		if absf(d) < 0.05:
			soll = 0.0
	tempo = move_toward(tempo, soll, BESCHLEUNIGT * dt)
	lage = fposmod(lage + tempo * dt, laenge())
	var folgt := 1.0 - exp(-LENKT_JE_S * leicht * dt)
	for k in glieder:
		var s := stelle(k)
		var u := SCHLINGERN_M * schwung * sin(s * TAU / laenge() * 9.0) # an derselben Stelle immer gleich, so folgt der Körper dem Kopf
		var h := 0.0
		var hinten := glieder - 1 - k
		if not park.is_empty() and hinten < LENKT.size():
			u = lerpf(u, park[1], LENKT[hinten])
			h = float(park[2]) * LENKT[hinten]
		seite[k] = lerpf(seite[k], u, folgt)
		hoch[k] = lerpf(hoch[k], h, folgt)

func packen() -> Array:
	var a := [snappedf(lage, 0.01), snappedf(tempo, 0.01)]
	for k in glieder:
		a.append(snappedf(seite[k], 0.01))
		a.append(snappedf(hoch[k], 0.01))
	return a

func auspacken(a: Array) -> void:
	if a.size() < 2 + 2 * glieder:
		return
	lage = fposmod(float(a[0]), laenge())
	tempo = float(a[1])
	for k in glieder:
		seite[k] = float(a[2 + 2 * k])
		hoch[k] = float(a[3 + 2 * k])
