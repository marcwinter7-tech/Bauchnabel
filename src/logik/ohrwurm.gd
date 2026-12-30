class_name Ohrwurm
extends RefCounted
## Rechenregeln der Höhle des Ohrwurms (Schicht 16): Phasen, Gegenmelodie, Solo und Duett, wo die Klangwaben hängen.
## Zahlen stehen in balancing.json, Block "ohrwurm". Grundsatz: Die Kraft ist immer dieselbe, sie verteilt sich nur.

const SCHUEBE := 4                    # so oft brechen Sechsecke aus einer Wabe
const WABEN := 127                    # so viele passen in die Höhle. Zu mehreren sind sie dicker, nicht enger
const TOENE := 8
const SCHUB_HOECHSTENS_S := 2.0       # mehr Kurbelzeit steckt in keiner Meldung, auch wenn eine das behauptet
enum ORT {BODEN, WAND, SAEULE}
const SAEULE_R := 3.0                 # die Säule in der Mitte
const REIHEN := [1.7, 4.4, 7.1]       # Höhen der Waben an Wand und Säule über dem Boden

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["ohrwurm"]

# ---------- Phasen ----------

## 1 Stimme, 2 Tamburin, 3 Trompete, 4 die ganze Band
static func phase(bal: Balancing, anteil: float) -> int:
	var ab: Array = zahlen(bal)["phasen_ab"]
	var p := 1
	for k in ab.size():
		if anteil >= float(ab[k]):
			p = k + 1
	return p

## So viel einer Wabe ist nach dieser Arbeit schon herausgebrochen: vier gleiche Schübe
static func geloest(arbeit: float) -> float:
	return floorf(clampf(arbeit, 0.0, 1.0) * SCHUEBE + 0.0001) / SCHUEBE

# ---------- Gegenmelodie ----------

## Teilt Arbeit auf alles, was der Wurm berührt. Berührt er nichts, bekommt sie die nächste Wabe. Zusammen immer alles,
## auch wenn eine Wabe gleich fertig ist: Was ihr zu viel wird, bekommen die anderen. offen: Wabe -> wie viel ihr noch fehlt.
static func verteilen(menge: float, beruehrt: PackedInt32Array, naechste: int, offen: Callable) -> Dictionary:
	var aus := {}
	var ziele := beruehrt
	if ziele.is_empty():
		if naechste < 0:
			return aus
		ziele = PackedInt32Array([naechste])
	var fehlt := PackedFloat32Array()
	for k in ziele:
		fehlt.append(offen.call(k))
	var teile := Haarspray.verteilen(fehlt, menge)
	var rest := menge
	for q in ziele.size():
		aus[ziele[q]] = teile[q]
		rest -= teile[q]
	if rest > 0.0 and naechste >= 0 and not ziele.has(naechste): # alles Berührte ist fertig
		aus[naechste] = rest
	return aus

## Solo: Jeder kommt alle 40 Sekunden für 5 Sekunden dran, zu mehreren wandert die Rolle reihum.
static func hat_solo(bal: Balancing, zeit: float, platz: int, spieler: int) -> bool:
	var s: Dictionary = zahlen(bal)["solo"]
	var alle := float(s["alle_s"])
	var in_runde := fposmod(zeit - alle * platz / maxi(1, spieler), alle)
	return absf(in_runde - alle * 0.5) < float(s["dauer_s"]) * 0.5

static func solo_mal(bal: Balancing, zeit: float, platz: int, spieler: int) -> float:
	return float(zahlen(bal)["solo"]["mal"]) if hat_solo(bal, zeit, platz, spieler) else 1.0

## Duett: Dieselbe Arbeit noch einmal, einen halben Schlag später und halb so stark.
static func duett_arbeit(bal: Balancing, arbeit: float) -> float:
	return arbeit * float(zahlen(bal)["duett"]["anteil"])

# ---------- Melodie ----------

const NAMEN := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "H": 11}
const FARBEN := [Color("ff6b6b"), Color("ffa94d"), Color("ffe066"), Color("8ce99a"), Color("4dd4e6"), Color("74a0ff"), Color("c08bff"), Color("ff8fd8")]

## Welcher der acht Töne auf diesen Schlag fällt. Rückwärts läuft dieselbe Reihe von hinten.
static func ton(schlag: int, rueckwaerts: bool) -> int:
	var k := posmod(schlag, TOENE)
	return TOENE - 1 - k if rueckwaerts else k

## Tonhöhe in Halbtönen über C4
static func hoehe(bal: Balancing, nr: int) -> int:
	var name := str(zahlen(bal)["melodie"][posmod(nr, TOENE)])
	return int(NAMEN[name[0]]) + 12 * (int(name[-1]) - 4)

# ---------- Wo die Waben hängen ----------

## Alle Plätze: [ORT, Vector3 über dem Höhlenboden]. Am Boden lose verteilt, an Wand und Säule in Reihen, immer gleich.
## Reihenfolge gemischt, damit nach einem Nieser überall ein Teil fehlt. frei: Hier darf am Boden etwas liegen.
static func plaetze(anzahl: int, frei: Callable, wandradius: Callable) -> Array:
	var z := RandomNumberGenerator.new()
	z.seed = 1616
	var wand := []
	for reihe in REIHEN.size():
		var n := 22
		for k in n:
			var a := TAU * (k + 0.5 * (reihe % 2) + z.randf_range(-0.12, 0.12)) / n
			var h: float = REIHEN[reihe] + z.randf_range(-0.35, 0.35)
			var r: float = minf(17.4, wandradius.call(Vector3(sin(a) * 17.0, h, cos(a) * 17.0)))
			wand.append([ORT.WAND, Vector3(sin(a) * r, h, cos(a) * r)])
	for reihe in REIHEN.size():
		for k in 5:
			var a := TAU * (k + 0.5 * (reihe % 2)) / 5.0
			wand.append([ORT.SAEULE, Vector3(sin(a) * SAEULE_R, REIHEN[reihe] + z.randf_range(-0.3, 0.3), cos(a) * SAEULE_R)])
	var boden := []
	for versuch in 6000:
		if boden.size() >= WABEN - wand.size():
			break
		var r := sqrt(z.randf_range(30.0, 235.0))
		var a := z.randf() * TAU
		var p := Vector2(sin(a), cos(a)) * r
		if not frei.call(p.x, p.y):
			continue
		var eng := 2.9 - versuch / 3500.0
		if boden.all(func(b: Array) -> bool: return Vector2(b[1].x, b[1].z).distance_to(p) > eng):
			boden.append([ORT.BODEN, Vector3(p.x, 0.0, p.y)])
	var alle := wand + boden
	var aus := []
	for k in alle.size():
		aus.append(alle[(k * 53) % alle.size()])
	return aus.slice(0, anzahl)
