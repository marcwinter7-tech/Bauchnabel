class_name Glitzermoor
extends RefCounted
## Rechenregeln des Glitzermoors (Schicht 12): Licht der Discokugeln, Stampfer, Tanz, Bühnenkugel.
## Zahlen stehen in balancing.json, Block "glitzermoor". Grundsatz: Die Kraft ist immer dieselbe, sie verteilt sich nur.

const SCHUEBE := 4                    # so oft springt die Schale eines Klumpens ab
const BOMBE_WEITER := 2.0             # in der Glitzerwolke reicht ein Strahl doppelt so weit
const BOGEN_RADIUS := 6.0             # Stampfer zweier Tänzer auf Nachbarplatten
const BOGEN_NAH := 5.0                # so nah müssen sie dafür beieinander tanzen
const PLATTEN := 8                    # Tanzplatten, acht Töne
const NETZ_LUFT := 0.75               # der Gastgeber lässt Meldungen etwas früher durch, das Netz zittert

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["glitzermoor"]

# ---------- Licht ----------

const LICHT_HOECHSTENS := 5           # so viele Klumpen trocknet eine Kugel zugleich, sonst platzt minutenlang keiner

## Teilt die Arbeit einer Kugel auf die nächsten Klumpen in ihrem Licht (im_licht: der nächste zuerst). Vorn gibt es am meisten,
## so platzen sie nacheinander und nicht alle im selben Augenblick. Ist keiner darin, bekommt sie der nächste. Zusammen immer alles.
static func licht_teilen(arbeit: float, im_licht: PackedInt32Array, naechster: int) -> Dictionary:
	var aus := {}
	if arbeit <= 0.0:
		return aus
	if im_licht.is_empty():
		if naechster >= 0:
			aus[naechster] = arbeit
		return aus
	var n := mini(im_licht.size(), LICHT_HOECHSTENS)
	for k in n:
		aus[im_licht[k]] = arbeit * (n - k) / (n * (n + 1) * 0.5)
	return aus

## Mit welchem Anteil der Kraft eine Kugel gerade leuchtet: angestrahlt ganz, allein gelassen halb, steht sie still, gar nicht.
static func kugel_kraft(bal: Balancing, dreht_noch: float, angestrahlt: bool) -> float:
	if angestrahlt:
		return 1.0
	return float(zahlen(bal)["kugel"]["ohne_zielen_kraft_mal"]) if dreht_noch > 0.0 else 0.0

## Discolaser: braucht weder Anstoß noch Zielen
static func laser_kraft(bal: Balancing) -> float:
	return float(zahlen(bal)["umbau"]["kraft_mal"])

static func reichweite(bal: Balancing, in_wolke: bool) -> float:
	return float(zahlen(bal)["kugel"]["reichweite_m"]) * (BOMBE_WEITER if in_wolke else 1.0)

## Richtung des Lichtpunkts nr von anzahl, wenn die Kugel um winkel gedreht ist. Bei allen Mitspielern gleich.
static func strahl(nr: int, anzahl: int, winkel: float) -> Vector3:
	var hoch := lerpf(0.25, -0.95, (nr + 0.5) / anzahl)       # die meisten zeigen nach unten
	var flach := sqrt(1.0 - hoch * hoch)
	var a := nr * 2.39996 + winkel * (1.0 if nr % 3 else -0.6)
	return Vector3(sin(a) * flach, hoch, cos(a) * flach)

# ---------- Stampfer ----------

static func stampfer_radius(bal: Balancing, bogen: bool) -> float:
	return BOGEN_RADIUS if bogen else float(zahlen(bal)["stampfer"]["radius_m"])

## So viel Arbeit teilen sich alle Klumpen ringsum
static func stampfer_arbeit(bal: Balancing, kraft_je_s: float, im_bassdrop := false) -> float:
	return kraft_je_s * float(zahlen(bal)["stampfer"]["arbeit_s"]) * (2.0 if im_bassdrop else 1.0)

## Höchstens einer je zwei Schläge. Beide Zeiten in Sekunden.
static func stampfer_erlaubt(bal: Balancing, letzter: float, jetzt: float, schlag_s: float) -> bool:
	return jetzt - letzter >= float(zahlen(bal)["stampfer"]["je_schlaege"]) * schlag_s * NETZ_LUFT

## Verbindet ein Lichtbogen zwei Tänzer? Nah beieinander und im selben Schlag.
static func bogen(a: Vector3, schlag_a: int, b: Vector3, schlag_b: int) -> bool:
	return schlag_a == schlag_b and Vector2(a.x - b.x, a.z - b.z).length() <= BOGEN_NAH

# ---------- Klumpen ----------

## Anteil eines Klumpens, der bei dieser Arbeit schon abgesprungen ist. Jede Schale ist etwas dicker als die vorige.
static func geloest(arbeit: float) -> float:
	var s := floorf(clampf(arbeit, 0.0, 1.0) * SCHUEBE + 0.0001)
	return s * (s + 3.0) / (SCHUEBE * (SCHUEBE + 3.0))

## Wie trocken er aussieht: Nach jedem Schub ist er darunter wieder nass.
static func trocken(arbeit: float) -> float:
	return 1.0 if arbeit >= 1.0 else fposmod(clampf(arbeit, 0.0, 1.0) * SCHUEBE, 1.0)

# ---------- Tanzwettbewerb ----------

## Acht Schritte, nie zweimal dieselbe Platte hintereinander
static func tanzfolge(bal: Balancing, saat: int) -> PackedInt32Array:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var aus := PackedInt32Array()
	for k in int(zahlen(bal)["tanzwettbewerb"]["schritte"]):
		var p := z.randi() % PLATTEN
		if k > 0 and p == aus[k - 1]:
			p = (p + 1 + z.randi() % (PLATTEN - 1)) % PLATTEN
		aus.append(p)
	return aus

# ---------- Finger und Bühnennebel ----------

## Rocko schnipst auf der Zwei und der Vier: Das wievielte Schnipsen fällt auf diesen Schlag? -1 = keins
static func schnipser(bal: Balancing, schlag_seit_start: int) -> int:
	if schlag_seit_start < 0 or schlag_seit_start % 2 == 0:
		return -1
	var nr := schlag_seit_start / 2
	return nr if nr < int(zahlen(bal)["schnipsen"]["anzahl"]) else -1

static func nebel_da(bal: Balancing, zeit: float) -> bool:
	var n: Dictionary = zahlen(bal)["buehnennebel"]
	return fposmod(zeit, float(n["alle_s"])) >= float(n["alle_s"]) - float(n["dauer_s"])

# ---------- Schunkeln ----------

## Was in dieser Zeit von selbst in den Trichter schwappt. leistung = Fusseln je Sekunde, die alle zusammen schaffen
static func schunkel_menge(bal: Balancing, leistung: float, dt: float) -> float:
	return leistung * float(zahlen(bal)["schunkeln"]["menge_je_s_mal"]) * dt

## Neigung des Bildes in Grad: eine Seite je Schlag, mit "Weniger Wackeln" kaum
static func neigung(bal: Balancing, schlag: float, ruhig: bool) -> float:
	return sin(schlag * PI) * (1.0 if ruhig else float(zahlen(bal)["schunkeln"]["neigung_grad"]))

# ---------- Bühnenkugel ----------

## Zählt dieser Schlag als Zug? Nur auf der Eins, nur wenn jemand zieht (oder die Roadies es müde sind zu warten).
static func zug_gelingt(bal: Balancing, schlag: int, zieher: int, wartet_s: float) -> bool:
	return posmod(schlag, 4) == 0 and (zieher > 0 or wartet_s >= float(zahlen(bal)["grosse_kugel"]["hoechstens_s"]))
