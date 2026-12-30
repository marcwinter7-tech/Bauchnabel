class_name Kaufmodell
extends RefCounted
## Wie viel bringt eine Stufe? Dieselbe Rechnung wie rate() in simulation.py, mit den echten Werten aus Kaeufe.werte().
## Der automatische Spieler kauft damit ab Schicht 5 wie jemand, der überlegt: nur was sich bald bezahlt macht.

static func geld_je_s(bal: Balancing, stand: Spielstand) -> float:
	var w := Kaeufe.werte(bal, stand, "modell")
	var r: Dictionary = bal.roh["rechenmodell"]
	var l := bal.schicht(stand.schicht_nr)
	var tank := float(w["tank"])
	var k := mini(int(w["fusionsstufe"]), maxi(0, int(log(tank) / log(10.0) / 2.0)))
	var f := float(l.get("modell_tempo", 1.0))
	var zeit := 1.0 / (float(w["saugkraft"]) * float(r["saug_nutzen"])) / f
	zeit += float(l["fest_anteil"]) * float(l["haerte"]) / (float(w["loesekraft"]) * float(r["loese_je_kraft"]))
	zeit += 1.0 / (float(w["schussrate"]) * pow(1.3, k)) / f
	zeit += (float(r["runde_fest_s"]) + float(l["weg_m"]) / float(w["lauftempo"])) / tank / f
	zeit += (0.0 if k == 0 or Kaeufe.stufe(stand, "selbstpresser") > 0 else float(r["press_s"])) / tank / f
	var spieler := float(r["wirkzeit"]) / zeit
	var helfer := minf(float(w["helfer_anteil"]) * float(w["helfer_tempo"]) * float(w["saugkraft"]) * float(r["saug_nutzen"]), 3.0 * spieler)
	return (spieler * (1.0 + float(w.get("schwung_bonus_max", 0.0)) * 0.6) + helfer) * float(w["preis"])

## Die Stufe, die sich am schnellsten bezahlt macht, wenn sie das in der Zeit aus dem Rechenmodell schafft.
static func beste_stufe(bal: Balancing, stand: Spielstand, je_s: float) -> String:
	var jetzt := geld_je_s(bal, stand)
	var best := ""
	var schnell := float(bal.roh["rechenmodell"]["rueckzahl_s"])
	for u in bal.upgrades:
		var id: String = u["id"]
		if Kaeufe.ist_einmalig(u) or Kaeufe.status(bal, stand, id) != Kaeufe.Status.KAUFBAR:
			continue
		stand.stufen[id] = Kaeufe.stufe(stand, id) + 1
		var mehr := geld_je_s(bal, stand) / jetzt - 1.0
		stand.stufen[id] -= 1
		if stand.stufen[id] == 0:
			stand.stufen.erase(id)
		if mehr <= 0.0:
			continue
		var dauer := Kaeufe.preis(bal, stand, id) / maxf(1.0, mehr * je_s)
		if dauer < schnell:
			schnell = dauer
			best = id
	return best
