class_name Versteigerung
extends RefCounted
## Fundstücke versteigern: kurz überlegen, dann zahlt der Fund wie immer, oder er kommt für 90 s unter den Hammer.
## Der Ausgang wird beim Einliefern gezogen und mitgespeichert, neu laden ändert nichts.

const BEDENKEN_S := 7.0               # so lange kann man H drücken, danach wird normal verkauft
const PLAETZE := 6                    # so viele Zettel passen an die Leine im Fundbüro
const SCHRITTE := 6                   # so oft steigt oder fällt das Gebot

static func warten_s(bal: Balancing) -> float:
	return float(Fundgrube.zahlen(bal)["versteigerung"]["warten_s"])

## Ausgang ziehen: wurf 0 bis 1 -> Vielfaches des normalen Preises
static func ausgang(bal: Balancing, wurf: float) -> float:
	var l: Array = Fundgrube.zahlen(bal)["versteigerung"]["ausgang"]
	for a: Array in l:
		wurf -= float(a[0])
		if wurf < 0.0:
			return float(a[1])
	return float(l[-1][1])

## Das Gebot auf dem Zettel, als Vielfaches des normalen Preises. Bis zum letzten Schritt verrät es nichts:
## Alle Versteigerungen klettern gleich, erst der Hammer entscheidet.
static func gebot(schritt: int) -> float:
	return lerpf(0.3, 0.95, clampf(schritt / float(SCHRITTE - 1), 0.0, 1.0))

static func schritt(bal: Balancing, rest: float) -> int:
	return clampi(int((1.0 - rest / warten_s(bal)) * SCHRITTE), 0, SCHRITTE - 1)
