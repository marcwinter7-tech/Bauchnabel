class_name Kleinstadt
extends RefCounted
## Rechenregeln der Kleinstadt (Schicht 18): Juckpulver, Riesenhand, Häuser, Straßen, Südhang, Turmuhr, Gesetz, Rathaus.
## Zahlen stehen in balancing.json, Block "kleinstadt". Grundsatz: Die Kraft ist immer dieselbe, die Hand ist nur das Bild dazu.

const SCHUEBE := [0.2, 0.45, 0.7, 1.0]   # Dach, oberer Stock, unterer Stock, Keller: so viel ist nach jedem Schub weg
const STRASSE := [3, 8]                  # so viele Häuser stehen an einer Straße
const GESETZE := ["arbeit", "kinder", "feste"]
const STUNDEN := 12
const SCHLAG_KITZEL := 2.0               # so viel füllt ein selbst gedrehter Glockenschlag die Anzeige
const DREHT_STUNDEN_JE_S := 1.0          # eine Person am Zeiger, zu zweit doppelt so schnell
const MALEN_MAL := 1.4                   # Umbau Fingerfarben
const LANDET_VOR_TRICHTER_M := 5.5       # hierhin fliegt ein geschnipster Block, mindestens 5 m davor

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["kleinstadt"]

# ---------- Juckpulver ----------

## So lange löst eine Stelle, nachdem zuletzt gestreut wurde: Es rieselt, dann kratzt die Hand.
static func wirkt_s(bal: Balancing) -> float:
	var z: Dictionary = zahlen(bal)["juckpulver"]
	return float(z["hand_wartet_s"]) + float(z["hand_arbeitet_s"])

## Ein Streifen ist höchstens so lang wie erlaubt, gemessen von seinem Anfang.
static func streifen_ende(bal: Balancing, von: Vector3, bis: Vector3) -> Vector3:
	return von + (bis - von).limit_length(float(zahlen(bal)["juckpulver"]["streifen_m"]))

## Abstand eines Punktes vom Streifen, von oben gesehen
static func abstand(p: Vector3, von: Vector3, bis: Vector3) -> float:
	return Vector2(p.x, p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(von.x, von.z), Vector2(bis.x, bis.z)))

## Teilt die Arbeit gleichmäßig auf die Häuser unter dem Pulver. fehlt = Arbeit, die jedes noch braucht: Was eines übrig lässt,
## bekommen die anderen. Liegt nichts darunter, geht alles an das nächste Haus. Zusammen immer alles, was noch gebraucht wird.
static func kraft_teilen(arbeit: float, unter: PackedInt32Array, fehlt: PackedFloat64Array, naechstes: int) -> Dictionary:
	var aus := {}
	if arbeit <= 0.0:
		return aus
	if unter.is_empty():
		if naechstes >= 0:
			aus[naechstes] = arbeit
		return aus
	var reihe := range(unter.size())
	reihe.sort_custom(func(a: int, b: int) -> bool: return fehlt[a] < fehlt[b])
	var rest := arbeit
	for i in reihe.size():
		var k: int = reihe[i]
		var teil := minf(fehlt[k], rest / (reihe.size() - i))
		aus[unter[k]] = teil
		rest -= teil
	if rest > 0.0 and naechstes >= 0 and not aus.has(naechstes): # alles darunter ist fertig
		aus[naechstes] = rest
	return aus

## Anteil eines Hauses, der bei dieser Arbeit schon weg ist: Dach, Stock, Stock, Keller.
static func geloest(arbeit: float) -> float:
	var s := floori(clampf(arbeit, 0.0, 1.0) * SCHUEBE.size() + 0.0001)
	return 0.0 if s == 0 else float(SCHUEBE[s - 1])

## Wohin ein geschnipster Block fliegt: in die Nähe des Trichters, aber nie hinein. a = Zufall von 0 bis 1
static func landeplatz(haus: Vector2, trichter: Vector2, rand: float, a: float) -> Vector2:
	var hin := haus - trichter
	hin = (hin if hin.length() > 0.1 else -trichter).normalized()
	for k in 9: # liegt der Fleck hinter der Wand, dreht er sich zur Mitte
		var p := trichter + hin.rotated((a - 0.5) * 0.9 * (1.0 - k / 8.0)) * LANDET_VOR_TRICHTER_M
		if p.length() <= rand:
			return p
		hin = hin.slerp(-trichter.normalized(), 0.25) if hin.dot(trichter) < 0.99 * trichter.length() else hin.rotated(0.3)
	return trichter - trichter.normalized() * LANDET_VOR_TRICHTER_M

# ---------- Straßen und Südhang ----------

## Ordnet jedem Haus eine Straße zu: Wer nah beieinander steht, wohnt an derselben. 3 bis 8 Häuser je Straße, keines bleibt übrig.
static func strassen(orte: PackedVector2Array) -> PackedInt32Array:
	var aus := PackedInt32Array()
	aus.resize(orte.size())
	aus.fill(-1)
	var frei := range(orte.size())
	var nr := 0
	while not frei.is_empty():
		var gross: int = STRASSE[0] + nr * 5 % (STRASSE[1] - STRASSE[0] + 1)
		if frei.size() - gross < STRASSE[0]: # der Rest wäre zu klein für eine eigene Straße
			gross = frei.size() if frei.size() <= STRASSE[1] else frei.size() - STRASSE[0]
		var hier: int = frei.pop_front()
		aus[hier] = nr
		for q in mini(gross - 1, frei.size()):
			var best := 0
			for i in frei.size():
				if orte[frei[i]].distance_squared_to(orte[hier]) < orte[frei[best]].distance_squared_to(orte[hier]):
					best = i
			hier = frei.pop_at(best)
			aus[hier] = nr
		nr += 1
	return aus

## Wie weit jede Straße oben am Südhang schon wieder steht: genau so viel, wie unten fehlt.
static func suedhang(strasse: PackedInt32Array, reste: PackedFloat32Array, voll: float) -> PackedFloat32Array:
	var aus := PackedFloat32Array()
	var n := PackedInt32Array()
	for k in strasse.size():
		while aus.size() <= strasse[k]:
			aus.append(0.0)
			n.append(0)
		aus[strasse[k]] += 1.0 - clampf(reste[k] / voll, 0.0, 1.0)
		n[strasse[k]] += 1
	for s in aus.size():
		aus[s] /= maxf(1.0, n[s])
	return aus

# ---------- Kirchturmuhr ----------

## Dreht den Zeiger. Gibt [neue Stunde, schlägt sie jetzt zwölf?] zurück.
static func zeiger_drehen(stunde: float, dt: float, leute: int) -> Array:
	var neu := stunde + DREHT_STUNDEN_JE_S * dt * leute
	return [0.0, true] if neu >= STUNDEN else [neu, false]

# ---------- Milbenstaat ----------

## Welches Gesetz gewinnt? Das Volk hat eine Stimme weniger als alle Spieler zusammen. Bei Gleichstand entscheidet die Königin: Feste.
static func gewaehlt(spieler: Dictionary, volk: String) -> String:
	var n := {}
	for wer: int in spieler:
		if spieler[wer] in GESETZE:
			n[spieler[wer]] = int(n.get(spieler[wer], 0)) + 1
	if spieler.size() > 1 and volk in GESETZE:
		n[volk] = int(n.get(volk, 0)) + spieler.size() - 1
	var best := "feste"
	for g: String in GESETZE:
		if int(n.get(g, 0)) > int(n.get(best, 0)):
			best = g
	for g: String in GESETZE:
		if g != best and int(n.get(g, 0)) == int(n.get(best, 0)):
			return "feste"
	return best

## Alle drei Gesetze bringen genau dasselbe. Das ist der Witz.
static func gesetz_mal(_gesetz: String) -> float:
	return 1.0

# ---------- Achterbahn ----------

const STUETZEN := 80
const BAHN_FREI_M := 3.5                 # so weit bleibt die Bahn vom Trichter weg

## Hängt eine Schiene an. Weicht dem Trichter aus und hört nach 160 m auf.
static func schiene(bal: Balancing, bahn: PackedVector3Array, p: Vector3, trichter: Array) -> bool:
	for t: Vector2 in trichter:
		var weg := Vector2(p.x, p.z) - t
		if weg.length() < BAHN_FREI_M:
			weg = (weg if weg.length() > 0.05 else Vector2.RIGHT).normalized() * BAHN_FREI_M
			p = Vector3(t.x + weg.x, p.y, t.y + weg.y)
	if bahn.is_empty():
		bahn.append(p)
		return true
	var hoechstens := float(zahlen(bal)["achterbahn"]["schienen_m"])
	if bahn.size() >= STUETZEN or p.distance_to(bahn[-1]) < hoechstens / STUETZEN or bahn_lang(bahn) + p.distance_to(bahn[-1]) > hoechstens:
		return false
	bahn.append(p)
	return true

static func bahn_lang(bahn: PackedVector3Array) -> float:
	var s := 0.0
	for k in range(1, bahn.size()):
		s += bahn[k].distance_to(bahn[k - 1])
	return s

# ---------- Rathaus ----------

## Wie viele Seile die Milben inzwischen selbst festgebunden haben, wenn niemand kommt
static func helfen(bal: Balancing, wartet_s: float) -> bool:
	return wartet_s >= float(zahlen(bal)["rathaus"]["hilfe_nach_s"])
