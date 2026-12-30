class_name Kaufmodell
extends RefCounted
## Dieselbe Rechnung wie rate() in simulation.py, mit den echten Werten aus Kaeufe.werte().
## tests/durchspielen.gd zeigt damit jede Minute, wo das echte Spiel vom Rechenmodell abweicht.

## [Spieler, Helfer, Tank, saugen, lösen, schießen, Runde, pressen]: Fusseln je Sekunde, dann Sekunden je Tankfüllung
static func raten(bal: Balancing, stand: Spielstand) -> Array[float]:
	var w := Kaeufe.werte(bal, stand, "modell")
	var r: Dictionary = bal.roh["rechenmodell"]
	var l := bal.schicht(stand.schicht_nr)
	var tank := float(w["tank"])
	var k := mini(int(w["fusionsstufe"]), maxi(0, int(log(tank) / log(10.0) / 2.0)))
	var f := float(l.get("modell_tempo", 1.0))
	var teile: Array[float] = [
		tank / (float(w["saugkraft"]) * float(r["saug_nutzen"])) / f,
		tank * float(l["fest_anteil"]) * float(l["haerte"]) / (float(w["loesekraft"]) * float(r["loese_je_kraft"])),
		tank / (float(w["schussrate"]) * pow(1.3, k)) / f,
		(float(r["runde_fest_s"]) + float(l["weg_m"]) / float(w["lauftempo"])) / f,
		(0.0 if k == 0 or Kaeufe.stufe(stand, "selbstpresser") > 0 else float(r["press_s"])) / f]
	var zeit := 0.0
	for t in teile:
		zeit += t
	var spieler := tank * float(r["wirkzeit"]) / zeit
	var helfer := minf(float(w["helfer_anteil"]) * float(w["helfer_tempo"]) * float(w["saugkraft"]) * float(r["saug_nutzen"]), 3.0 * spieler)
	var aus: Array[float] = [spieler, helfer, tank]
	aus.append_array(teile)
	return aus
