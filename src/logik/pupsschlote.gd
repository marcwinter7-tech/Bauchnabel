class_name Pupsschlote
extends RefCounted
## Regeln der Schicht 8: Takt der Schlote, Ballon, Knall, Kette, Hochdruck, Orgelakkord. Nur Rechnung, kein Bild.
## Zahlen stehen in balancing.json, Block "pupsschlote".

const ERSTER_PUFF := [4.0, 6.5, 8.2, 10.6, 12.4] # so begrüßen einen die Schlote nacheinander
const SCHUEBE := 8                    # eine Platte bricht in acht Schüben vom Rand her
const AUSSEN_M := 14.2                # dort ziehen die Milben die Schnur zwischen Schlot und Wand entlang
const OHNE_GAS := 3.0                 # Hammer und Harke: dreimal so zäh

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["pupsschlote"]

## Um so viel stärker saugt der Nachbrenner, solange Gas da ist (steckt fest in der Wirkung des Kaufs)
static func nachbrenner_mal(bal: Balancing) -> float:
	for w: Dictionary in bal.nach_id["nachbrenner"]["wirkung"]:
		if w["wert"] == "groesse":
			return float(w["je_stufe"])
	return 1.0

## Lauteste Stelle des Puffs: 0 = still, bis 1. zeit = Uhr der Schicht
static func puff(z: Dictionary, nr: int, zeit: float) -> float:
	var p: Dictionary = z["puff"]
	var t := zeit - float(ERSTER_PUFF[nr])
	if t < 0.0:
		return 0.0
	t = fmod(t, float(p["alle_s"][nr]))
	var lang := float(p["dauer_s"])
	return 0.0 if t >= lang else smoothstep(0.0, 0.25, t) * smoothstep(lang, lang - 0.9, t)

## Sekunden bis zum nächsten Puff dieses Schlots, 0 = er pufft gerade
static func bis_puff(z: Dictionary, nr: int, zeit: float) -> float:
	var p: Dictionary = z["puff"]
	var t := zeit - float(ERSTER_PUFF[nr])
	if t < 0.0:
		return -t
	t = fmod(t, float(p["alle_s"][nr]))
	return 0.0 if t < float(p["dauer_s"]) else float(p["alle_s"][nr]) - t

## So viele Puffs hat dieser Schlot bis jetzt begonnen
static func puffs(z: Dictionary, nr: int, zeit: float) -> int:
	var t := zeit - float(ERSTER_PUFF[nr])
	return 0 if t < 0.0 else int(t / float(z["puff"]["alle_s"][nr])) + 1

## Radius einer Wolke aus ihrem Rauminhalt
static func radius(m3: float) -> float:
	return pow(m3 * 3.0 / (4.0 * PI), 1.0 / 3.0)

## So viel Arbeit (in Sekunden voller Kraft) fasst ein Ballon
static func speicher(z: Dictionary, wahl: String) -> float:
	return float(z["knall"]["rums_speicher_s"]) if wahl == "der_grosse_rums" else float(z["ballon"]["arbeit_speicher_s"])

static func reisst_um(z: Dictionary, wahl: String) -> float:
	return float(z["knall"]["radius_rums_m"]) if wahl == "der_grosse_rums" else float(z["knall"]["radius_m"])

## Die Arbeit eines Knalls auf die Platten im Umkreis verteilt, die nächsten bekommen am meisten.
## orte = Mitten der Platten, rest = Arbeit, die jede noch braucht. Was eine nicht mehr braucht, geht an die anderen.
## Liefert je Platte ihren Teil. Ist keine nahe genug, verpufft nichts: dann bekommt sie die nächste.
static func verteilen(arbeit: float, mitte: Vector3, weit: float, orte: PackedVector3Array, rest: PackedFloat32Array) -> PackedFloat32Array:
	var aus := PackedFloat32Array()
	aus.resize(orte.size())
	var gewicht := PackedFloat32Array()
	gewicht.resize(orte.size())
	var naechste := -1
	var nah := INF
	for k in orte.size():
		if rest[k] <= 0.0:
			continue
		var d := Vector2(orte[k].x - mitte.x, orte[k].z - mitte.z).length()
		if d < nah:
			nah = d
			naechste = k
		gewicht[k] = pow(maxf(0.0, 1.0 - d / weit), 1.5)
	if naechste < 0:
		return aus
	if gewicht[naechste] <= 0.0:
		gewicht[naechste] = 1.0
	var offen := arbeit
	for runde in 8:
		var summe := 0.0
		for k in orte.size():
			if gewicht[k] > 0.0 and aus[k] < rest[k]:
				summe += gewicht[k]
		if summe <= 0.0 or offen <= arbeit * 0.0001:
			break
		var verteilt := offen
		for k in orte.size():
			if gewicht[k] > 0.0 and aus[k] < rest[k]:
				var teil := minf(verteilt * gewicht[k] / summe, rest[k] - aus[k])
				aus[k] += teil
				offen -= teil
	return aus

## Welche Wolken nacheinander zünden: immer die nächste, höchstens "sprung" Meter weiter. Liefert Nummern in "orte".
static func kette(von: Vector3, orte: PackedVector3Array, sprung: float, hoechstens: int) -> PackedInt32Array:
	var aus := PackedInt32Array()
	var hier := von
	while aus.size() < hoechstens - 1:
		var bestes := -1
		var nah := sprung
		for k in orte.size():
			if not aus.has(k) and orte[k].distance_to(hier) <= nah:
				nah = orte[k].distance_to(hier)
				bestes = k
		if bestes < 0:
			break
		aus.append(bestes)
		hier = orte[bestes]
	return aus

## Anteile der Arbeit an einer Kette aus n Knallen. Zusammen immer genau 1, jeder nach dem ersten stärker als der vorige.
static func anteile(n: int, anteil_wolken: float) -> PackedFloat32Array:
	var a := PackedFloat32Array([1.0])
	if n <= 1:
		return a
	a[0] = 1.0 / (1.0 + anteil_wolken)
	var summe := 0.0
	for i in range(1, n):
		summe += i
	for i in range(1, n):
		a.append((1.0 - a[0]) * i / summe)
	return a

## So stark hebt Hochdruck die Kraft im Mittel, wenn jede Bohne sofort verschossen wird
static func hochdruck_mittel(z: Dictionary) -> float:
	var b: Dictionary = z["bohne"]
	return 1.0 + (float(b["loesekraft_mal"]) - 1.0) * float(b["hochdruck_s"]) / float(b["alle_s"])

## Zündschnur: Um so viele Schlote ist sie außen herum. Es zählt, wo sie zwischen Schlot und Wand entlangläuft,
## egal in welcher Richtung und ob mit einem oder zwei Enden.
static func umrundet(reihen: Array, schlote: Array[Vector3]) -> int:
	var n := 0
	for s in schlote:
		var hin := Vector2(s.x, s.z)
		var drum := false
		for r: PackedVector3Array in reihen:
			for i in range(1, r.size()):
				var a := Vector2(r[i - 1].x, r[i - 1].z)
				var b := Vector2(r[i].x, r[i].z)
				# schneidet dieses Stück den Strahl von der Mitte durch den Schlot, und zwar dahinter?
				var qa := hin.cross(a)
				var qb := hin.cross(b)
				if qa * qb > 0.0 or qa == qb:
					continue
				var p := a.lerp(b, qa / (qa - qb))
				if p.dot(hin) > hin.length_squared():
					drum = true
					break
			if drum:
				break
		n += 1 if drum else 0
	return n
