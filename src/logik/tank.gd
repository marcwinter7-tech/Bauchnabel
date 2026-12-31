class_name Tank
extends RefCounted
## Inhalt von Hand oder Sauger. Ein Eintrag: {"menge", "wert", "farbe", "art"}. Zuerst rein, zuerst raus.

## art = Form (0 bis 9) + 10 × (Schicht - 1) + 1000 × Fusionsstufe. So reisen Herkunft und Pressung überall mit.
const LADUNG := 9                  # Stufe der Riesenkugel aus einem vollen Tank. Wieder eingesaugt ist sie ein gewöhnliches Knäuel
const HOECHSTENS := 300            # mehr Stücke macht keine Pressung, und mehr je Sorte lädt kein Spielstand
const ROELLCHEN := -1              # art eines Schaumröllchens: zählt nicht als Fussel, lässt sich nicht pressen, Wert steht fest
static var flocke: Dictionary = {}  # Schicht -> Fusseln je sichtbarer Flocke, gefüllt aus balancing.json

var inhalt: Array[Dictionary] = []
var menge := 0.0

func platz_frei(groesse: float) -> bool:
	return menge < groesse - 0.001

## Große Teile passen hinein, solange noch mindestens ein Platz frei ist.
func fuellen(teil: Dictionary) -> void:
	# Haare und Nester werden im Tank zu einzelnen Knäueln, damit sie sich gut verschießen lassen
	var n := maxi(1, int(roundf(teil["menge"] / float(flocke.get(schicht_von(teil["art"]), 1.0)))))
	if stufe_von(teil["art"]) > 0 or teil["art"] == ROELLCHEN:
		n = 1
	if stufe_von(teil["art"]) == LADUNG:
		teil["art"] = teil["art"] % 1000 + 1000
	for i in n:
		inhalt.append({"menge": teil["menge"] / n, "wert": teil["wert"] / n, "farbe": teil["farbe"], "art": teil["art"]})
	menge += teil["menge"]

## Volle Ladung: Alles aus der Schicht, die den größten Teil ausmacht, wird eine Kugel. Röllchen und Reste anderer Schichten bleiben.
func ballen() -> Dictionary:
	var beste := hauptschicht(inhalt)
	if beste == 0:
		return {}
	var rest: Array[Dictionary] = []
	var kugel := {"menge": 0.0, "wert": 0.0, "farbe": Color.TRANSPARENT, "art": art_fuer(0, beste, LADUNG)}
	for t in inhalt:
		if t["art"] == ROELLCHEN or schicht_von(t["art"]) != beste:
			rest.append(t)
			continue
		kugel["menge"] += t["menge"]
		kugel["wert"] += t["wert"]
		kugel["farbe"] = t["farbe"]
	inhalt = rest
	menge = maxf(0.0, menge - kugel["menge"]) if not rest.is_empty() else 0.0
	return kugel

## Die Schicht, aus der das meiste stammt. 0 = nur Röllchen
static func hauptschicht(liste: Array[Dictionary]) -> int:
	var je: Dictionary = {}
	for t in liste:
		if t["art"] != ROELLCHEN:
			var s := schicht_von(t["art"])
			je[s] = float(je.get(s, 0.0)) + t["menge"]
	var beste := 0
	for s: int in je:
		if beste == 0 or je[s] > je[beste]:
			beste = s
	return beste

static func art_fuer(form: int, schicht: int, stufe := 0) -> int:
	return form + 10 * (schicht - 1) + 1000 * stufe

static func form_von(art: int) -> int:
	return art % 10

static func schicht_von(art: int) -> int:
	return art % 1000 / 10 + 1

static func stufe_von(art: int) -> int:
	return art / 1000

## Die höchste Fusionsstufe, für die der Inhalt reicht. 0 = zu wenig zum Pressen.
func pressbar(hoechste: int, je_stufe: float) -> int:
	for s in range(hoechste, 0, -1):
		var lose := 0.0
		for t in inhalt:
			if stufe_von(t["art"]) < s and t["art"] != ROELLCHEN: # was schon so fest ist, zählt nicht noch einmal
				lose += t["menge"]
		if lose >= pow(je_stufe, s) * 0.9999:
			return s
	return 0

## Presst alles, was niedriger ist, zu Stücken der Stufe s. Der Rest darunter wird so weit wie möglich mitgepresst.
## Nichts geht verloren: Summe der Menge bleibt gleich, der Wert steigt je gewonnener Stufe um den Faktor.
func pressen(hoechste: int, je_stufe: float, faktor: float) -> int:
	var fertig := 0
	for s in range(pressbar(hoechste, je_stufe), 0, -1):
		var stueck := pow(je_stufe, s)
		var lose: Array[Dictionary] = []
		var rest: Array[Dictionary] = []
		var summe := 0.0
		for t in inhalt:
			if stufe_von(t["art"]) < s and t["art"] != ROELLCHEN:
				lose.append(t)
				summe += t["menge"]
			else:
				rest.append(t)
		if summe < stueck * 0.9999:
			continue
		# Ein Knäuel fasst mindestens eine ganze Flocke der Schicht, sonst würden aus 30 Teilen hunderte. Es zählt die Schicht mit
		# der größten Menge: Ein einzelner Fussel von oben machte sonst aus einem vollen Tank Millionen Krümel.
		var schicht := hauptschicht(lose)
		var gross := stueck * maxf(maxf(1.0, ceilf(float(flocke.get(schicht, 1.0)) / stueck)), ceilf(summe / stueck / HOECHSTENS))
		var anzahl := int(floorf(summe / gross + 0.0001))
		if anzahl == 0:
			anzahl = 1
			gross = stueck * floorf(summe / stueck + 0.0001)
		var offen := anzahl * gross
		var wert := 0.0
		var neu: Array[Dictionary] = []
		for t in lose:
			var nimm := minf(offen, t["menge"])
			var teil: float = nimm / maxf(t["menge"], 0.000001)
			wert += t["wert"] * teil * pow(faktor, s - stufe_von(t["art"]))
			offen -= nimm
			if teil < 0.9999:
				neu.append({"menge": t["menge"] * (1.0 - teil), "wert": t["wert"] * (1.0 - teil), "farbe": t["farbe"], "art": t["art"]})
		for k in anzahl:
			rest.append({"menge": gross, "wert": wert / anzahl, "farbe": lose[k * lose.size() / anzahl]["farbe"], "art": art_fuer(0, schicht, s)})
		fertig += anzahl
		inhalt.assign(rest + neu)
	return fertig

## hoechstens = größere Stücke werden geteilt, der Rest bleibt vorn liegen. Menge und Wert bleiben dabei genau gleich.
func entnehmen(hoechstens := INF) -> Dictionary:
	if inhalt.is_empty():
		return {}
	var vorn := inhalt[0]
	if vorn["menge"] > hoechstens * 1.5 and vorn["art"] != ROELLCHEN:
		var a: float = hoechstens / vorn["menge"]
		var ab := {"menge": hoechstens, "wert": vorn["wert"] * a, "farbe": vorn["farbe"], "art": vorn["art"]}
		vorn["menge"] -= ab["menge"]
		vorn["wert"] -= ab["wert"]
		menge = maxf(0.0, menge - hoechstens)
		return ab
	var t: Dictionary = inhalt.pop_front()
	menge = maxf(0.0, menge - t["menge"])
	if inhalt.is_empty():
		menge = 0.0
	return t

## Wolkenwolle: Alles Lose einer Schicht fliegt als ein einziger Bausch. Gepresstes, Gold und Röllchen bleiben für danach.
func bausch() -> Dictionary:
	var vorn := inhalt[0]
	if vorn["art"] == ROELLCHEN or stufe_von(vorn["art"]) > 0:
		return entnehmen()
	var aus := vorn.duplicate()
	aus["menge"] = 0.0
	aus["wert"] = 0.0
	var rest: Array[Dictionary] = []
	for t in inhalt:
		if t["art"] != ROELLCHEN and stufe_von(t["art"]) == 0 and schicht_von(t["art"]) == schicht_von(vorn["art"]):
			aus["menge"] += t["menge"]
			aus["wert"] += t["wert"]
		else:
			rest.append(t)
	inhalt = rest
	menge = maxf(0.0, menge - aus["menge"]) if not rest.is_empty() else 0.0
	return aus

func anteil(groesse: float) -> float:
	return clampf(menge / maxf(groesse, 1.0), 0.0, 1.0)

func als_liste() -> Array:
	var aus := []
	for t in inhalt:
		aus.append([t["menge"], t["wert"], (t["farbe"] as Color).to_html(false), t["art"]])
	return aus

func aus_liste(liste: Array) -> void:
	inhalt.clear()
	menge = 0.0
	for t: Array in liste:
		inhalt.append({"menge": float(t[0]), "wert": float(t[1]), "farbe": Color.html(str(t[2])), "art": int(t[3])})
		menge += float(t[0])
	_buendeln()

## Spielstände von vor dem 31.12.2026 können Millionen Krümel im Tank haben. Jede Sorte davon wird zu wenigen Knäueln, Menge und Wert bleiben.
func _buendeln() -> void:
	var je: Dictionary = {} # art -> [Zahl, Menge, Wert]
	for t in inhalt:
		var z: Array = je.get_or_add(t["art"], [0, 0.0, 0.0])
		z[0] += 1
		z[1] += t["menge"]
		z[2] += t["wert"]
	var neu: Array[Dictionary] = []
	for t in inhalt:
		var z: Array = je[t["art"]]
		if t["art"] != ROELLCHEN and z[0] > HOECHSTENS:
			if z.size() == 3:
				z.append(0)
			if z[3] >= HOECHSTENS / 5:
				continue
			z[3] += 1
			t["menge"] = z[1] / (HOECHSTENS / 5)
			t["wert"] = z[2] / (HOECHSTENS / 5)
		neu.append(t)
	inhalt = neu
