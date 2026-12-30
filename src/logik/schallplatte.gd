class_name Schallplatte
extends RefCounted
## Goldene Schallplatte im Lager: Solange sie läuft, gibt es mehr Geld. Eine Seite dauert acht Minuten, dann muss sie jemand umdrehen.
## Vergisst man es, dreht nach zwei Minuten eine Milbe um. Der Stand ist eine Zahl: Restzeit der Seite, unter null = steht seit so vielen Sekunden.

const MILBE_NACH_S := 120.0
const SCHLUESSEL := "platte"          # in Spielstand.rocko

static func seite_s(bal: Balancing) -> float:
	return float(Ohrwurm.zahlen(bal)["schallplatte"]["laeuft_s"])

static func rest(stand: Spielstand) -> float:
	return float(stand.rocko.get(SCHLUESSEL, 0.0))

static func laeuft(stand: Spielstand) -> bool:
	return rest(stand) > 0.0

static func geld_mal(bal: Balancing, stand: Spielstand, werte: Dictionary) -> float:
	return float(Ohrwurm.zahlen(bal)["schallplatte"]["geld_mal"]) if float(werte.get("schallplatte", 0.0)) > 0.0 and laeuft(stand) else 1.0

static func umdrehen(bal: Balancing, stand: Spielstand) -> void:
	stand.rocko[SCHLUESSEL] = seite_s(bal)

## Läuft weiter. Gibt true zurück, wenn die Milbe jetzt umdrehen muss.
static func altern(stand: Spielstand, dt: float) -> bool:
	var r := rest(stand) - dt
	stand.rocko[SCHLUESSEL] = r
	return r <= -MILBE_NACH_S
