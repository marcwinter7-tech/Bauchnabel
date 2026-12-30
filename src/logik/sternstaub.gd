class_name Sternstaub
extends RefCounted
## Rechenregeln der Schicht 20: Planeten an der Leine, Umlaufbahn, Schleuder, Supernova, Parade. Zahlen stehen in balancing.json,
## Block "sternstaub". Grundsatz wie bei den Blitzen: Lasso und Schleuder sagen nur, WO die Kraft arbeitet, nie wie viel.

const SCHALEN := 4                       # so viele Schalen hat ein Planet
const SORTEN := ["haar", "keks", "schlamm", "kaugummi", "muenzen", "laternen", "kohle", "salz", "watte", "haarspray", "glitzer", "tapete"]
const NAMEN := ["Haarkugel", "Keks", "Schlamm", "Kaugummi", "Münzen", "Laternenstadt", "Kohle", "Salz", "Watte", "Haarspray", "Glitzer", "Tapete"]
const TREIBT_M := 6.0                    # weiter fliegt nichts Loses, dann bleibt es stehen
const BREMSE := 1.5                      # je Sekunde. Höchsttempo / Bremse = Weg bis zum Stillstand
const SCHLEUDER_VOLL_S := 1.6            # so lange dreht man für vollen Schwung
const NACHSCHUB := 8                     # weniger Planeten sind nie da, bis die Schicht geschafft ist

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["sternstaub"]

static func radius(bal: Balancing) -> float:
	return float(zahlen(bal)["feld_radius_m"])

# ---------- Kraft ----------

## Verteilt die Arbeit eines Spielers: jeder Planet, den er hält oder geschleudert hat, und alles, was einer davon berührt, bekommt
## gleich viel. Ist keiner dabei, der Nächste in Reichweite. Zusammen immer genau die ganze Arbeit.
static func verteilen(arbeit: float, gehalten: PackedInt32Array, beruehrt: PackedInt32Array, naechster: int, fehlt: Dictionary) -> Dictionary:
	var alle := gehalten.duplicate()
	for k in beruehrt:
		if k not in alle:
			alle.append(k)
	var stelle := PackedInt32Array(Array(alle).filter(func(k: int) -> bool: return float(fehlt.get(k, 0.0)) > 0.0))
	var sonst := PackedInt32Array([naechster]) if naechster >= 0 and naechster not in stelle else PackedInt32Array()
	return Wolken.verteilen(arbeit, [stelle] if not stelle.is_empty() else [], fehlt, sonst)

## Die Wahl am Lasso
static func hoechstens(bal: Balancing, umlauf: bool) -> int:
	return int(zahlen(bal)["umlaufbahn"]["planeten"]) if umlauf else 1

## Anteil eines Planeten, der bei dieser Arbeit schon gelöst ist: vier Schalen, jede etwas größer als die vorige.
static func geloest(arbeit: float) -> float:
	return Wolken.geloest(arbeit)

# ---------- Bewegung ----------

## Weiche Feder am Seil: zieht erst, wenn es straff ist, und schluckt das Pendeln in Seilrichtung.
static func seilzug(von: Vector3, tempo: Vector3, zu: Vector3, zu_tempo: Vector3, lang: float) -> Vector3:
	var weg := zu - von
	var l := weg.length()
	if l <= lang or l < 0.01:
		return Vector3.ZERO
	var hin := weg / l
	return hin * maxf(0.0, (l - lang) * 2.6 + (zu_tempo - tempo).dot(hin) * 1.5)

## Zwei Kugeln stoßen zusammen. Liefert beide neuen Tempi. Schwere geben mehr weiter, ein Fünftel des Schwungs schluckt der Staub.
static func stoss(a: Vector3, va: Vector3, ma: float, b: Vector3, vb: Vector3, mb: float) -> Array[Vector3]:
	var n := (b - a).normalized() if a != b else Vector3.UP
	var nah := (va - vb).dot(n)
	if nah <= 0.0:
		return [va, vb]
	var j := 1.8 * nah / (1.0 / ma + 1.0 / mb)
	return [va - n * j / ma, vb + n * j / mb]

## Am Rand des Raums prallt alles weich nach innen.
static func rand_prall(ort: Vector3, tempo: Vector3, r: float) -> Array[Vector3]:
	var l := ort.length()
	if l <= r or l < 0.01:
		return [ort, tempo]
	var n := ort / l
	var raus := tempo.dot(n)
	return [n * r, tempo - n * raus * 1.5 if raus > 0.0 else tempo]

## Wohin die Schleuder zielt: der Planet, der dem Blick am nächsten liegt, höchstens zielhilfe_grad daneben. -1 = keiner
static func schleuderziel(bal: Balancing, von: Vector3, blick: Vector3, orte: PackedVector3Array, ausser: int) -> int:
	var z: Dictionary = zahlen(bal)["schleuder"]
	var best := deg_to_rad(float(z["zielhilfe_grad"]))
	var aus := -1
	for k in orte.size():
		if k == ausser:
			continue
		var d := orte[k] - von
		if d.length() > float(z["reichweite_m"]):
			continue
		var w := d.angle_to(blick)
		if w < best:
			best = w
			aus = k
	return aus

## Loses im All: kommt nach höchstens sechs Metern zum Stehen.
static func treiben(tempo: Vector3, dt: float) -> Vector3:
	return tempo.limit_length(TREIBT_M * BREMSE) * exp(-BREMSE * dt)

# ---------- Supernova ----------

## Sekunden bis zur nächsten. bis = Spielzeit, zu der die letzte ausgeht
static func supernova_wartet(bal: Balancing, stand: Spielstand) -> float:
	var z: Dictionary = zahlen(bal)["supernova"]
	var los := float(stand.sterne.get("supernova", -INF))
	return maxf(0.0, los + float(z["alle_s"]) - stand.spielzeit) if los > -1e18 else 0.0

static func supernova_rest(bal: Balancing, stand: Spielstand) -> float:
	var los := float(stand.sterne.get("supernova", -INF))
	return maxf(0.0, los + float(zahlen(bal)["supernova"]["dauer_s"]) - stand.spielzeit) if los > -1e18 else 0.0

## Es zählt der Augenblick des Schusses. seit = so viele Sekunden war es unterwegs
static func supernova_mal(bal: Balancing, stand: Spielstand, seit := 0.0) -> float:
	var rest := supernova_rest(bal, stand) + seit
	return float(zahlen(bal)["supernova"]["mal"]) if rest > 0.0 and rest <= float(zahlen(bal)["supernova"]["dauer_s"]) + 0.001 and stand.sterne.has("supernova") else 1.0

# ---------- Parade ----------

## So viele stehen von selbst schon in der Reihe: Die Milben helfen nach hilfe_nach_s, nach hoechstens_s stehen alle.
static func parade_hilfe(bal: Balancing, wartet: float) -> int:
	var z: Dictionary = zahlen(bal)["parade"]
	var von := float(z["hilfe_nach_s"])
	return floori(clampf((wartet - von) / (float(z["hoechstens_s"]) - von), 0.0, 1.0) * int(z["planeten"]) + 0.0001)

# ---------- Orte ----------

## Feste Lage aller Planeten: gleichmäßig im Raum, nie zu nah an der Mühle, nie über ihrem Trichter und nie ineinander.
static func planeten_legen(anzahl: int, r: float, dicke: Vector2) -> Array:
	var z := RandomNumberGenerator.new()
	z.seed = 2020
	var l := []
	for k in anzahl:
		var g := lerpf(dicke.x, dicke.y, pow(z.randf(), 1.5)) * 0.5
		var o := Vector3.ZERO
		for versuch in 90:
			var hin := Vector3(z.randfn(), z.randfn(), z.randfn()).normalized()
			o = hin * lerpf(17.0, r - 8.0, pow(z.randf(), 0.6))
			if Vector2(o.x, o.z).length() < 7.0 + g and o.y > 0.0: # der Trichter bleibt frei
				continue
			var eng := false
			for q: Array in l:
				eng = eng or o.distance_to(q[0]) < (g + q[1] + 2.2) * (1.0 - versuch / 200.0)
			if not eng:
				break
		l.append([o, g])
	return l

## Bahn des Staubs: neun lange Ströme, die sich zwischen den Planeten durch den Raum winden. t = 0 bis 1
static func strom(nr: int, t: float, r: float) -> Vector3:
	var a := t * TAU
	var b := Basis.from_euler(Vector3(nr * 1.7, nr * 2.9, nr * 0.8))
	var weit := lerpf(0.26, 0.88, fmod(nr * 0.618, 1.0)) * r
	return b * Vector3(cos(a) * weit, sin(a * 2.0 + nr) * weit * 0.16, sin(a) * weit * 0.86)
