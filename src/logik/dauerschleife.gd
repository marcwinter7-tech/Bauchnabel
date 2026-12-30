class_name Dauerschleife
extends RefCounted
## Was in die Mühle fällt, kommt zehn Sekunden später noch einmal, für 30 % des Werts. Nur Geld, nie Fortschritt.
## Eine Liste mit Zeit und Betrag, höchstens 64 Einträge: Was nah beieinander liegt, wird zusammengezählt.

const HOECHSTENS := 64

var liste: Array = []                 # [Zeit, Betrag]

func dazu(bal: Balancing, jetzt: float, betrag: float) -> void:
	var z: Dictionary = Ohrwurm.zahlen(bal)["dauerschleife"]
	var nach := float(z["nach_s"])
	var t := jetzt + nach
	if not liste.is_empty() and t - float(liste[-1][0]) < nach / (HOECHSTENS - 1):
		liste[-1][1] += betrag * float(z["anteil"])
	else:
		liste.append([t, betrag * float(z["anteil"])])

## Alles, was jetzt fällig ist, zusammen
func faellig(jetzt: float) -> float:
	var summe := 0.0
	while not liste.is_empty() and liste[0][0] <= jetzt:
		summe += float(liste.pop_front()[1])
	return summe
