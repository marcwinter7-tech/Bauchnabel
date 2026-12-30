class_name Piercing
extends RefCounted
## Rechenregeln des Piercingrings (Schicht 13): wo ein Punkt auf dem Ring liegt, wo der Rost sitzt, welche Platten eine Stimmgabel
## erreicht, Buchstaben, Glocke und Läuten. Zahlen stehen in balancing.json, Block "piercingring".
##
## Ringkoordinaten: w = Winkel um den Ring (0 = Scheitel), v = Winkel um das Rohr (0 = außen, PI = innen). Der Ring steht in der
## Ebene z = 0. Dreht er sich (Riesenrad), kommt überall sein Winkel "dreh" zu w dazu, die Platten selbst bleiben, wo sie sind.

const ABSCHNITTE := 26                # Platten rund um den Ring
const REIHEN := 4                     # Platten rund um das Rohr
const SCHUEBE := 4
const BAUCH_M := 2.3                  # so nah an der Mitte eines Schwingungsbauchs gilt es als getroffen
const AKKORD_PLATTEN := 8             # so viele erreicht jede Gabel, wenn zwei in verschiedenen Bäuchen klingen
const BAUCH_ABSTAND := 5.0            # zwei Bäuche liegen möglichst so weit auseinander
const NETZ_LUFT := 0.12               # so viel später darf das Loslassen beim Gastgeber ankommen

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["piercingring"]

# ---------- Lage auf dem Ring ----------

static func mitte(bal: Balancing) -> Vector3:
	return Vector3(0.0, float(zahlen(bal)["ring"]["mitte_y_m"]), 0.0)

static func gross(bal: Balancing) -> float:
	return float(zahlen(bal)["ring"]["radius_m"])

static func rohr(bal: Balancing) -> float:
	return float(zahlen(bal)["ring"]["rohr_radius_m"])

## Vom Mittelpunkt des Rings weg, an der Stelle w
static func aussen(w: float) -> Vector3:
	return Vector3(sin(w), cos(w), 0.0)

## Den Ring entlang, in Richtung größerer w
static func entlang(w: float) -> Vector3:
	return Vector3(cos(w), -sin(w), 0.0)

## Weg vom Metall: Hier zeigen die Köpfe hin.
static func normale(w: float, v: float) -> Vector3:
	return aussen(w) * cos(v) + Vector3.BACK * sin(v)

static func punkt(bal: Balancing, w: float, v: float, hoch := 0.0) -> Vector3:
	return mitte(bal) + aussen(w) * gross(bal) + normale(w, v) * (rohr(bal) + hoch)

## Umkehrung: [w, v, Abstand vom Metall]
static func lage(bal: Balancing, p: Vector3) -> Array:
	var d := p - mitte(bal)
	var w := atan2(d.x, d.y)
	var q := d - aussen(w) * gross(bal)
	return [w, atan2(q.z, q.dot(aussen(w))), q.length() - rohr(bal)]

# ---------- Rostplatten ----------

## [w, v] jeder Platte. Jeder zweite Abschnitt ist um eine halbe Platte versetzt, wie Schuppen.
static func platten() -> Array:
	var l := []
	for i in ABSCHNITTE:
		for j in REIHEN:
			l.append(Vector2(i * TAU / ABSCHNITTE, wrapf((j + 0.5 * (i % 2)) * TAU / REIHEN, -PI, PI)))
	return l

## Unter dieser Höhe steckt eine Platte im Boden. So gewählt, dass anfangs genau so viele vergraben sind wie in der Datei.
static func bodenhoehe(bal: Balancing) -> float:
	var y := PackedFloat32Array()
	for p: Vector2 in platten():
		y.append(punkt(bal, p.x, p.y).y)
	y.sort()
	var n := int(zahlen(bal)["ring"]["davon_vergraben"])
	return (y[n - 1] + y[n]) * 0.5

static func vergraben(bal: Balancing, p: Vector2, dreh: float, grenze: float) -> bool:
	return punkt(bal, p.x + dreh, p.y).y < grenze

## Anteil einer Platte, der bei dieser Arbeit schon abgesprungen ist. Erst der Rand, dann immer mehr.
static func geloest(arbeit: float) -> float:
	var s := floorf(clampf(arbeit, 0.0, 1.0) * SCHUEBE + 0.0001)
	return s * (s + 3.0) / (SCHUEBE * (SCHUEBE + 3.0))

# ---------- Schwingungsbäuche ----------

## Wählt die Bäuche: jeder sitzt auf einer Platte, die noch da ist (orte), möglichst weit auseinander, und wenn es geht, zwei
## davon am unteren oder oberen Bogen. Gibt Nummern in orte zurück.
static func baeuche(bal: Balancing, orte: PackedVector3Array, saat: int) -> PackedInt32Array:
	var aus := PackedInt32Array()
	if orte.is_empty():
		return aus
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var m := mitte(bal)
	var g := gross(bal)
	var bogen := PackedInt32Array()
	for k in orte.size():
		if absf(orte[k].y - m.y) > g * 0.75:
			bogen.append(k)
	for runde in int(zahlen(bal)["gabel"]["baeuche"]):
		var wahl: PackedInt32Array = bogen if runde < 2 and not bogen.is_empty() else PackedInt32Array(range(orte.size()))
		var bester := -1
		var beste := 0.0
		for k in wahl:
			if k in aus:
				continue
			var note := BAUCH_ABSTAND * 1.6
			for q in aus:
				note = minf(note, orte[k].distance_to(orte[q]))
			note += z.randf() * 1.5
			if note > beste:
				beste = note
				bester = k
		if bester >= 0:
			aus.append(bester)
	return aus

## In welchem Bauch liegt dieser Punkt? -1 = in keinem
static func in_bauch(o: Vector3, mitten: PackedVector3Array, weit := BAUCH_M) -> int:
	var aus := -1
	var nah := weit
	for k in mitten.size():
		if mitten[k].distance_to(o) < nah:
			nah = mitten[k].distance_to(o)
			aus = k
	return aus

## So viele Platten teilen sich die Arbeit einer Gabel. bauch = -1: daneben, alles in eine. akkord: noch jemand in einem anderen
static func reicht(bal: Balancing, bauch: int, akkord: bool) -> int:
	if bauch < 0:
		return 1
	return AKKORD_PLATTEN if akkord else int(zahlen(bal)["gabel"]["platten_je_bauch"])

## Die nächsten n von orte um o
static func naechste(o: Vector3, orte: PackedVector3Array, n: int) -> PackedInt32Array:
	var l := range(orte.size())
	l.sort_custom(func(a: int, b: int) -> bool: return orte[a].distance_squared_to(o) < orte[b].distance_squared_to(o))
	return PackedInt32Array(l.slice(0, n))

## Rostregen: Was von der Arbeit dort bleibt, wo man ansetzt, und was sich über den übrigen Ring verteilt. Zusammen immer alles.
static func regen_teilen(bal: Balancing, arbeit: float, hat: bool) -> Vector2:
	if not hat:
		return Vector2(arbeit, 0.0)
	var a := float(zahlen(bal)["rostregen"]["anteil_verteilt"])
	return Vector2(arbeit / (1.0 + a), arbeit * a / (1.0 + a))

## Klangprisma: Arbeit je Treffer, der Ton springt so oft weiter.
static func prisma_teil(bal: Balancing, arbeit: float) -> float:
	var u: Dictionary = zahlen(bal)["umbau"]
	return arbeit * float(u["kraft_mal"]) / float(u["treffer"])

# ---------- Gravur ----------

## Zu jedem Buchstaben die Platte, die über seiner Mitte liegt. Wo sie stehen, sagt der Stoff des Rings.
static func buchstabenplatten(bal: Balancing) -> PackedInt32Array:
	var p := platten()
	var orte := PackedVector3Array()
	for q in p:
		orte.append(punkt(bal, q.x, q.y))
	var aus := PackedInt32Array()
	for u: float in Look.LAUT_ORTE:
		aus.append(naechste(punkt(bal, u * TAU, Look.LAUT_V * TAU), orte, 1)[0])
	return aus

## Buchstabe nr ohne die Wortlücken
static func buchstabe(bal: Balancing, nr: int) -> String:
	return str(zahlen(bal)["gravur"]["anzeige"]).replace(" ", "")[nr]

## FÜR IMMER LAUT mit Punkten für alles, was noch unter Rost liegt
static func spruch(bal: Balancing, frei: Array) -> String:
	var aus := ""
	var nr := 0
	for c in str(zahlen(bal)["gravur"]["anzeige"]):
		if c == " ":
			aus += "  "
		else:
			aus += c if nr in frei else "·"
			nr += 1
	return aus

## Nummern der Buchstaben, die für immer frei sind. Gemerkt wird je Buchstabe ein Bit.
static func freie(maske: int) -> Array:
	return range(12).filter(func(q: int) -> bool: return maske & (1 << q) != 0)

static func gravur_mal(bal: Balancing, anzahl: int) -> float:
	return 1.0 + float(zahlen(bal)["gravur"]["geld_plus_je"]) * clampi(anzahl, 0, int(zahlen(bal)["gravur"]["buchstaben"]))

# ---------- Glocke ----------

## Die Pause zählt ab dem Schlag.
static func glocke_bereit(bal: Balancing, letzter: float, jetzt: float) -> bool:
	return jetzt - letzter >= float(zahlen(bal)["glocke"]["pause_s"])

# ---------- Läuten ----------

const SCHWUNG := [0.10, 0.22, 0.34, 0.48, 0.70, 0.75] # Ausschlag nach so vielen Stößen, Bogenmaß. Ab etwa 0,63 berührt sie das Metall
const PENDEL_S := 4.0                 # eine ganze Schwingung

## Auslenkung der Kugel, t = Sekunden seit dem letzten Umkehrpunkt bei den Leuten
static func pendel(t: float, stoesse: int) -> float:
	return cos(t * TAU / PENDEL_S) * SCHWUNG[clampi(stoesse, 0, SCHWUNG.size() - 1)]

## Saß der Stoß? Der richtige Moment ist der Umkehrpunkt.
static func stoss_sitzt(bal: Balancing, t: float) -> bool:
	return absf(wrapf(t, -PENDEL_S * 0.5, PENDEL_S * 0.5)) <= float(zahlen(bal)["laeuten"]["fenster_s"]) + NETZ_LUFT

## Nach dieser Zeit schieben Roadies mit: Dann sitzt jeder Umkehrpunkt von selbst.
static func hilfe(bal: Balancing, wartet: float) -> bool:
	return wartet >= float(zahlen(bal)["laeuten"]["hilfe_nach_s"])
